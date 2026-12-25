//! On-demand network throughput, Wi-Fi link quality, interface, and active
//! socket telemetry for `lomo-shell`'s Monitor tab and Network Inspector.

use std::collections::HashMap;
use std::path::Path;
use std::process::Command;
use std::sync::{Mutex, MutexGuard};
use std::time::{Duration, Instant};

use serde::Serialize;

use crate::proc_util::run_with_timeout;
use crate::sysstats::{format_bytes, sysroot};

const CMD_TIMEOUT: Duration = Duration::from_secs(3);
const PING_TIMEOUT: Duration = Duration::from_secs(4);

/// Previous `/proc/net/dev` byte counters for live throughput delta
/// calculation. Each poller (`systemStats`, `networkDetail`) owns its own
/// baseline so their different cadences never corrupt each other's deltas.
#[derive(Clone, Debug)]
pub struct NetSample {
    iface: String,
    rx_bytes: u64,
    tx_bytes: u64,
    at: Instant,
}

/// Throughput baseline of the compact `systemStats` poller.
static STATS_BASELINE: Mutex<Option<NetSample>> = Mutex::new(None);
/// Throughput baseline of the `networkDetail` poller.
static DETAIL_BASELINE: Mutex<Option<NetSample>> = Mutex::new(None);

fn lock_baseline(m: &'static Mutex<Option<NetSample>>) -> MutexGuard<'static, Option<NetSample>> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

#[derive(Clone, Debug, Default, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct NetStats {
    pub iface: String,
    pub down_bps: u64,
    pub up_bps: u64,
    pub down_label: String,
    pub up_label: String,
    pub rx_total_label: String,
    pub tx_total_label: String,
    pub dbm: Option<i32>,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct NetInterfaceItem {
    pub name: String,
    pub kind: String,
    pub ip: String,
    pub up: bool,
    pub rx_label: String,
    pub tx_label: String,
    pub speed: String,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct NetConnItem {
    pub app: String,
    pub proto: String,
    pub remote: String,
    pub count: u32,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct NetworkDetail {
    pub iface: String,
    pub down_bps: u64,
    pub up_bps: u64,
    pub down_label: String,
    pub up_label: String,
    pub rx_total_label: String,
    pub tx_total_label: String,
    pub ssid: String,
    pub dbm: Option<i32>,
    pub signal_pct: Option<u32>,
    pub band: String,
    pub channel: String,
    pub link_rate: String,
    pub local_ip: String,
    pub gateway: String,
    pub ping_ms: Option<u32>,
    pub interfaces: Vec<NetInterfaceItem>,
    pub connections: Vec<NetConnItem>,
}

pub(crate) fn format_rate(bps: u64) -> String {
    const KB: f64 = 1024.0;
    const MB: f64 = 1024.0 * 1024.0;
    let b = bps as f64;
    if b >= MB {
        format!("{:.1} MB/s", b / MB)
    } else if b >= KB {
        format!("{:.0} KB/s", b / KB)
    } else {
        format!("{bps} B/s")
    }
}

/// Parse `/proc/net/dev` text into `(iface, rx_bytes, tx_bytes)` tuples
/// (loopback skipped).
fn parse_proc_net_dev(raw: &str) -> Vec<(String, u64, u64)> {
    let mut out = Vec::new();
    for line in raw.lines().skip(2) {
        let Some((iface_part, rest)) = line.split_once(':') else {
            continue;
        };
        let iface = iface_part.trim().to_string();
        if iface.is_empty() || iface == "lo" {
            continue;
        }
        let cols: Vec<u64> = rest
            .split_whitespace()
            .filter_map(|s| s.parse::<u64>().ok())
            .collect();
        if cols.len() >= 9 {
            out.push((iface, cols[0], cols[8]));
        }
    }
    out
}

fn read_proc_net_dev(root: &Path) -> Vec<(String, u64, u64)> {
    parse_proc_net_dev(&std::fs::read_to_string(root.join("proc/net/dev")).unwrap_or_default())
}

fn read_wireless_dbm(root: &Path, iface: &str) -> Option<i32> {
    let raw = std::fs::read_to_string(root.join("proc/net/wireless")).ok()?;
    for line in raw.lines().skip(2) {
        let Some((name_part, rest)) = line.split_once(':') else {
            continue;
        };
        if name_part.trim() != iface {
            continue;
        }
        let cols: Vec<&str> = rest.split_whitespace().collect();
        if let Some(raw_lvl) = cols.get(2) {
            if let Ok(v) = raw_lvl.trim_end_matches('.').parse::<f64>() {
                let dbm = if v > 0.0 {
                    (v - 256.0).round() as i32
                } else {
                    v.round() as i32
                };
                if (-110..=-10).contains(&dbm) {
                    return Some(dbm);
                }
            }
        }
    }
    None
}

fn is_iface_up(root: &Path, iface: &str) -> bool {
    std::fs::read_to_string(root.join("sys/class/net").join(iface).join("operstate"))
        .map(|s| s.trim() == "up" || s.trim() == "unknown")
        .unwrap_or(false)
}

/// Interface carrying the default route (lowest metric) from the text of
/// `/proc/net/route`.
fn parse_default_route_iface(raw: &str) -> Option<String> {
    let mut best: Option<(u32, String)> = None;
    for line in raw.lines().skip(1) {
        let cols: Vec<&str> = line.split_whitespace().collect();
        if cols.len() < 8 {
            continue;
        }
        let (iface, dest, flags, metric, mask) = (cols[0], cols[1], cols[3], cols[6], cols[7]);
        let flags = u32::from_str_radix(flags, 16).unwrap_or(0);
        if dest != "00000000" || mask != "00000000" || flags & 1 == 0 {
            continue;
        }
        let metric = metric.parse::<u32>().unwrap_or(u32::MAX);
        if best.as_ref().map(|(m, _)| metric < *m).unwrap_or(true) {
            best = Some((metric, iface.to_string()));
        }
    }
    best.map(|(_, i)| i)
}

/// Name-based scoring, used only when no default route is known (offline,
/// or a synthetic test root).
fn pick_by_name_score<'a>(
    root: &Path,
    entries: &'a [(String, u64, u64)],
) -> Option<&'a (String, u64, u64)> {
    let mut best: Option<(i32, &(String, u64, u64))> = None;
    for e in entries {
        let name = e.0.as_str();
        let up = is_iface_up(root, name);
        let mut score = if up { 100 } else { 0 };
        if name.starts_with("wl") {
            score += 40;
        } else if name.starts_with("en") || name.starts_with("eth") {
            score += 35;
        } else if name.starts_with("nord") || name.starts_with("wg") || name.starts_with("tun") {
            score += 10;
        } else if name.starts_with("docker") || name.starts_with("br-") || name.starts_with("veth") {
            score -= 50;
        }
        if e.1 > 0 || e.2 > 0 {
            score += 5;
        }
        if best.map(|(bs, _)| score > bs).unwrap_or(true) {
            best = Some((score, e));
        }
    }
    best.map(|(_, e)| e)
}

fn pick_primary_iface(root: &Path, entries: &[(String, u64, u64)]) -> Option<(String, u64, u64)> {
    let by_route = std::fs::read_to_string(root.join("proc/net/route"))
        .ok()
        .and_then(|raw| parse_default_route_iface(&raw))
        .and_then(|name| entries.iter().find(|e| e.0 == name));
    by_route
        .or_else(|| pick_by_name_score(root, entries))
        .cloned()
}

fn read_net_stats_with(root: &Path, prev_net: &mut Option<NetSample>) -> NetStats {
    let entries = read_proc_net_dev(root);
    let Some((iface, rx, tx)) = pick_primary_iface(root, &entries) else {
        return NetStats {
            iface: String::new(),
            down_bps: 0,
            up_bps: 0,
            down_label: "0 B/s".to_string(),
            up_label: "0 B/s".to_string(),
            rx_total_label: "0 B".to_string(),
            tx_total_label: "0 B".to_string(),
            dbm: None,
        };
    };

    let now = Instant::now();
    let (down_bps, up_bps) = if let Some(prev) = prev_net.as_ref().filter(|p| p.iface == iface) {
        let elapsed = now.duration_since(prev.at).as_secs_f64();
        if elapsed >= 0.1 {
            let drx = rx.saturating_sub(prev.rx_bytes) as f64 / elapsed;
            let dtx = tx.saturating_sub(prev.tx_bytes) as f64 / elapsed;
            (drx.round() as u64, dtx.round() as u64)
        } else {
            (0, 0)
        }
    } else {
        (0, 0)
    };

    *prev_net = Some(NetSample {
        iface: iface.clone(),
        rx_bytes: rx,
        tx_bytes: tx,
        at: now,
    });

    let dbm = read_wireless_dbm(root, &iface);
    NetStats {
        iface,
        down_bps,
        up_bps,
        down_label: format_rate(down_bps),
        up_label: format_rate(up_bps),
        rx_total_label: format_bytes(rx),
        tx_total_label: format_bytes(tx),
        dbm,
    }
}

/// Throughput snapshot for the compact `systemStats` poller.
pub(crate) fn read_net_stats(root: &Path) -> NetStats {
    let mut guard = lock_baseline(&STATS_BASELINE);
    read_net_stats_with(root, &mut guard)
}

/// `iface -> first IPv4 address` from `ip -4 -o addr show` output.
fn parse_ipv4_addrs(text: &str) -> HashMap<String, String> {
    let mut out = HashMap::new();
    for line in text.lines() {
        let cols: Vec<&str> = line.split_whitespace().collect();
        let (Some(iface), Some(pos)) = (cols.get(1), cols.iter().position(|&c| c == "inet")) else {
            continue;
        };
        if let Some(cidr) = cols.get(pos + 1) {
            let ip = cidr.split('/').next().unwrap_or("").to_string();
            out.entry(iface.trim_end_matches(':').to_string()).or_insert(ip);
        }
    }
    out
}

fn read_ipv4_addrs() -> HashMap<String, String> {
    let Ok(out) = run_with_timeout(Command::new("ip").args(["-4", "-o", "addr", "show"]), CMD_TIMEOUT)
    else {
        return HashMap::new();
    };
    if !out.status.success() {
        return HashMap::new();
    }
    parse_ipv4_addrs(&String::from_utf8_lossy(&out.stdout))
}

fn read_default_gateway() -> String {
    let Ok(out) = run_with_timeout(Command::new("ip").args(["route", "show", "default"]), CMD_TIMEOUT)
    else {
        return String::new();
    };
    if !out.status.success() {
        return String::new();
    }
    let text = String::from_utf8_lossy(&out.stdout);
    for line in text.lines() {
        let cols: Vec<&str> = line.split_whitespace().collect();
        if let Some(pos) = cols.iter().position(|&c| c == "via") {
            if let Some(gw) = cols.get(pos + 1) {
                return (*gw).to_string();
            }
        }
    }
    String::new()
}

fn freq_to_band_channel(mhz: u32) -> (String, String) {
    if (2412..=2484).contains(&mhz) {
        let ch = if mhz == 2484 { 14 } else { (mhz - 2407) / 5 };
        ("2.4 GHz".to_string(), format!("Ch {ch}"))
    } else if (5160..=5885).contains(&mhz) {
        let ch = (mhz - 5000) / 5;
        ("5 GHz".to_string(), format!("Ch {ch}"))
    } else if (5955..=7115).contains(&mhz) {
        let ch = (mhz - 5950) / 5;
        ("6 GHz".to_string(), format!("Ch {ch}"))
    } else {
        (String::new(), String::new())
    }
}

/// Parsed `iw dev <iface> link` output; all empty when not associated.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
struct IwLink {
    ssid: String,
    dbm: Option<i32>,
    band: String,
    channel: String,
    link_rate: String,
}

fn parse_iw_link(text: &str) -> IwLink {
    let mut link = IwLink::default();
    for raw in text.lines() {
        let line = raw.trim();
        if let Some(rest) = line.strip_prefix("SSID:") {
            link.ssid = rest.trim().to_string();
        } else if let Some(rest) = line.strip_prefix("freq:") {
            if let Some(mhz) = rest
                .split_whitespace()
                .next()
                .and_then(|s| s.parse::<f64>().ok())
            {
                let (b, ch) = freq_to_band_channel(mhz.round() as u32);
                link.band = b;
                link.channel = ch;
            }
        } else if let Some(rest) = line.strip_prefix("signal:") {
            if let Some(v) = rest.split_whitespace().next().and_then(|s| s.parse::<i32>().ok()) {
                link.dbm = Some(v);
            }
        } else if let Some(rest) = line.strip_prefix("tx bitrate:") {
            let parts: Vec<&str> = rest.split_whitespace().collect();
            if parts.len() >= 2 {
                let speed = parts[0]
                    .parse::<f64>()
                    .ok()
                    .map(|v| format!("{v:.0}"))
                    .unwrap_or_else(|| parts[0].to_string());
                link.link_rate = format!("{speed} {}", parts[1]);
            }
        }
    }
    link
}

fn read_iw_link(iface: &str) -> IwLink {
    match run_with_timeout(Command::new("iw").args(["dev", iface, "link"]), CMD_TIMEOUT) {
        Ok(out) if out.status.success() => parse_iw_link(&String::from_utf8_lossy(&out.stdout)),
        _ => IwLink::default(),
    }
}

fn measure_ping_ms(target: &str) -> Option<u32> {
    if target.is_empty() {
        return None;
    }
    let out = run_with_timeout(
        Command::new("ping").args(["-c", "1", "-W", "1", target]),
        PING_TIMEOUT,
    )
    .ok()?;
    if !out.status.success() {
        return None;
    }
    let text = String::from_utf8_lossy(&out.stdout);
    for token in text.split_whitespace() {
        if let Some(ms) = token.strip_prefix("time=") {
            if let Ok(v) = ms.parse::<f64>() {
                return Some(v.round().max(1.0) as u32);
            }
        }
    }
    None
}

fn read_active_connections() -> Vec<NetConnItem> {
    let Ok(out) = run_with_timeout(
        Command::new("ss").args(["-tunp", "state", "established"]),
        CMD_TIMEOUT,
    ) else {
        return Vec::new();
    };
    if !out.status.success() {
        return Vec::new();
    }
    let text = String::from_utf8_lossy(&out.stdout);
    let mut by_app: HashMap<(String, String), (String, u32)> = HashMap::new();
    for line in text.lines().skip(1) {
        let cols: Vec<&str> = line.split_whitespace().collect();
        if cols.len() < 5 {
            continue;
        }
        let proto = cols[0].to_uppercase();
        let remote = cols[4].to_string();
        let app = line
            .split("users:((\"")
            .nth(1)
            .and_then(|s| s.split('"').next())
            .unwrap_or("system")
            .to_string();
        let entry = by_app.entry((app, proto)).or_insert_with(|| (remote.clone(), 0));
        entry.1 += 1;
    }
    let mut list: Vec<NetConnItem> = by_app
        .into_iter()
        .map(|((app, proto), (remote, count))| NetConnItem {
            app,
            proto,
            remote,
            count,
        })
        .collect();
    list.sort_by(|a, b| b.count.cmp(&a.count).then_with(|| a.app.cmp(&b.app)));
    list.truncate(12);
    list
}

fn interface_kind(name: &str) -> &'static str {
    if name.starts_with("wl") {
        "Wi-Fi"
    } else if name.starts_with("en") || name.starts_with("eth") {
        "Ethernet"
    } else if name.starts_with("nord") || name.starts_with("wg") || name.starts_with("tun") {
        "VPN Tunnel"
    } else if name.starts_with("docker") || name.starts_with("br-") {
        "Bridge"
    } else {
        "Interface"
    }
}

/// Collect full Network & Wi-Fi inspector telemetry for the Monitor Network view.
pub fn collect_network_detail(run_ping: bool) -> NetworkDetail {
    let root = sysroot();
    let stats = {
        let mut guard = lock_baseline(&DETAIL_BASELINE);
        read_net_stats_with(&root, &mut guard)
    };
    let entries = read_proc_net_dev(&root);

    let link = if stats.iface.starts_with("wl") {
        read_iw_link(&stats.iface)
    } else {
        IwLink::default()
    };
    let dbm = link.dbm.or(stats.dbm);
    let signal_pct = dbm.map(|d| ((d + 100) * 2).clamp(0, 100) as u32);
    let addrs = read_ipv4_addrs();
    let local_ip = addrs.get(&stats.iface).cloned().unwrap_or_default();
    let gateway = read_default_gateway();
    let ping_ms = if run_ping {
        measure_ping_ms(if gateway.is_empty() { "1.1.1.1" } else { &gateway })
    } else {
        None
    };

    let interfaces: Vec<NetInterfaceItem> = entries
        .into_iter()
        .filter(|(name, _, _)| !name.starts_with("veth"))
        .map(|(name, rx, tx)| {
            let up = is_iface_up(&root, &name);
            let kind = interface_kind(&name).to_string();
            let ip = addrs.get(&name).cloned().unwrap_or_default();
            let speed = if name == stats.iface && !link.link_rate.is_empty() {
                link.link_rate.clone()
            } else if !up {
                "Down".to_string()
            } else if kind == "VPN Tunnel" {
                "Tunnel".to_string()
            } else {
                "Up".to_string()
            };
            NetInterfaceItem {
                name,
                kind,
                ip,
                up,
                rx_label: format_bytes(rx),
                tx_label: format_bytes(tx),
                speed,
            }
        })
        .collect();

    let connections = read_active_connections();

    NetworkDetail {
        iface: stats.iface,
        down_bps: stats.down_bps,
        up_bps: stats.up_bps,
        down_label: stats.down_label,
        up_label: stats.up_label,
        rx_total_label: stats.rx_total_label,
        tx_total_label: stats.tx_total_label,
        ssid: link.ssid,
        dbm,
        signal_pct,
        band: link.band,
        channel: link.channel,
        link_rate: link.link_rate,
        local_ip,
        gateway,
        ping_ms,
        interfaces,
        connections,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn freq_bands_and_channels() {
        assert_eq!(freq_to_band_channel(2412), ("2.4 GHz".into(), "Ch 1".into()));
        assert_eq!(freq_to_band_channel(2437), ("2.4 GHz".into(), "Ch 6".into()));
        assert_eq!(freq_to_band_channel(2484), ("2.4 GHz".into(), "Ch 14".into()));
        assert_eq!(freq_to_band_channel(5180), ("5 GHz".into(), "Ch 36".into()));
        assert_eq!(freq_to_band_channel(5955), ("6 GHz".into(), "Ch 1".into()));
        assert_eq!(freq_to_band_channel(900), (String::new(), String::new()));
        assert_eq!(freq_to_band_channel(5000), (String::new(), String::new()));
    }

    #[test]
    fn iw_link_parsing() {
        let text = "Connected to aa:bb:cc:dd:ee:ff (on wlan0)\n\
            \tSSID: Home Net\n\
            \tfreq: 5180.0\n\
            \tsignal: -52 dBm\n\
            \trx bitrate: 866.7 MBit/s\n\
            \ttx bitrate: 780.0 MBit/s VHT-MCS 8\n";
        assert_eq!(
            parse_iw_link(text),
            IwLink {
                ssid: "Home Net".into(),
                dbm: Some(-52),
                band: "5 GHz".into(),
                channel: "Ch 36".into(),
                link_rate: "780 MBit/s".into(),
            }
        );
        assert_eq!(parse_iw_link("Not connected.\n"), IwLink::default());
    }

    #[test]
    fn proc_net_dev_skips_loopback_and_short_rows() {
        let raw = "Inter-|   Receive | Transmit\n\
            face |bytes packets errs drop fifo frame compressed multicast|bytes packets errs drop fifo colls carrier compressed\n\
            lo: 100 1 0 0 0 0 0 0 100 1 0 0 0 0 0 0\n\
            wlan0: 1048576 100 0 0 0 0 0 0 524288 50 0 0 0 0 0 0\n\
            eth0:12 1 0 0 0 0 0 0 34 1 0 0 0 0 0 0\n\
            bad: 1 2 3\n";
        assert_eq!(
            parse_proc_net_dev(raw),
            vec![
                ("wlan0".to_string(), 1_048_576, 524_288),
                ("eth0".to_string(), 12, 34)
            ]
        );
    }

    #[test]
    fn default_route_picks_lowest_metric_default() {
        let raw = "Iface\tDestination\tGateway \tFlags\tRefCnt\tUse\tMetric\tMask\tMTU\tWindow\tIRTT\n\
            docker0\t0000A8C0\t00000000\t0001\t0\t0\t0\t0000FFFF\t0\t0\t0\n\
            wlan0\t00000000\t0100A8C0\t0003\t0\t0\t600\t00000000\t0\t0\t0\n\
            eth0\t00000000\t0101A8C0\t0003\t0\t0\t100\t00000000\t0\t0\t0\n\
            down0\t00000000\t0101A8C0\t0002\t0\t0\t1\t00000000\t0\t0\t0\n";
        assert_eq!(parse_default_route_iface(raw).as_deref(), Some("eth0"));
        assert_eq!(parse_default_route_iface("Iface\tDestination\n"), None);
    }

    #[test]
    fn primary_iface_follows_default_route_over_name_score() {
        let dir = tempfile::tempdir().unwrap();
        let root = dir.path();
        std::fs::create_dir_all(root.join("proc/net")).unwrap();
        std::fs::write(
            root.join("proc/net/route"),
            "Iface\tDestination\tGateway \tFlags\tRefCnt\tUse\tMetric\tMask\tMTU\tWindow\tIRTT\n\
             nordlynx\t00000000\t0100A8C0\t0003\t0\t0\t50\t00000000\t0\t0\t0\n",
        )
        .unwrap();
        let entries = vec![
            ("wlan0".to_string(), 1, 1),
            ("nordlynx".to_string(), 2, 2),
        ];
        assert_eq!(pick_primary_iface(root, &entries).unwrap().0, "nordlynx");
        std::fs::remove_file(root.join("proc/net/route")).unwrap();
        assert_eq!(pick_primary_iface(root, &entries).unwrap().0, "wlan0");
    }

    #[test]
    fn ipv4_addr_table() {
        let text = "2: wlan0    inet 192.168.1.5/24 brd 192.168.1.255 scope global dynamic wlan0\\ valid_lft 1\n\
            3: docker0    inet 172.17.0.1/16 brd 172.17.255.255 scope global docker0\\ valid_lft forever\n";
        let m = parse_ipv4_addrs(text);
        assert_eq!(m["wlan0"], "192.168.1.5");
        assert_eq!(m["docker0"], "172.17.0.1");
    }

    #[test]
    fn throughput_baselines_are_independent() {
        let dir = tempfile::tempdir().unwrap();
        let root = dir.path();
        std::fs::create_dir_all(root.join("proc/net")).unwrap();
        let dev = |rx: u64| {
            format!(
                "h\nh\nwlan0: {rx} 1 0 0 0 0 0 0 {rx} 1 0 0 0 0 0 0\n"
            )
        };
        std::fs::write(root.join("proc/net/dev"), dev(1000)).unwrap();
        let mut a = None;
        let mut b = None;
        let first = read_net_stats_with(root, &mut a);
        assert_eq!(first.down_bps, 0);
        std::thread::sleep(Duration::from_millis(150));
        std::fs::write(root.join("proc/net/dev"), dev(1_000_000)).unwrap();
        // `b` has no baseline yet: no throughput, regardless of `a`.
        assert_eq!(read_net_stats_with(root, &mut b).down_bps, 0);
        assert!(read_net_stats_with(root, &mut a).down_bps > 0);
    }
}
