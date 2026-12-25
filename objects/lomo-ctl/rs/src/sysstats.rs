//! On-demand hardware and systemd service telemetry for `lomo-shell`'s Monitor
//! tab (`{"type": "systemStats"}`).
//!
//! Reads `/proc` and `/sys` directly with zero extra crate dependencies. CPU
//! utilization is computed from the delta against the previous `/proc/stat`
//! jiffies sample held in daemon memory. Optional hardware sensors (GPU, CPU
//! temperature, cpufreq) degrade gracefully to `null` / `available: false`.
//!
//! Environment overrides for deterministic integration tests:
//! - `LOMO_SYSSTATS_ROOT`: synthetic root directory containing `proc/` and `sys/`.
//! - `LOMO_SYSTEMCTL_BIN`: replacement binary for `systemctl`.

use std::collections::HashMap;
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::sync::{Arc, Mutex, MutexGuard};
use std::time::{Duration, Instant};

use serde::{Deserialize, Serialize};

use crate::disk_index::{self, DiskIndex};
pub use crate::network::{NetStats, collect_network_detail};
use crate::proc_util::{page_size, read_parsed_file, run_with_timeout, terminate};
pub use crate::services::{ServiceStatus, collect_services_detail, run_service_action};

const CMD_TIMEOUT: Duration = Duration::from_secs(3);

/// Previous `/proc/stat` aggregate CPU jiffies snapshot for delta calculation.
#[derive(Clone, Copy, Debug, Default)]
pub struct CpuSample {
    busy: u64,
    total: u64,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct CpuStats {
    pub percent: u32,
    pub freq_ghz: Option<f64>,
    pub cores: u32,
    pub load1: f64,
    pub temp_c: Option<i32>,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct GpuStats {
    pub available: bool,
    pub name: String,
    pub percent: Option<u32>,
    pub freq_ghz: Option<f64>,
    pub temp_c: Option<i32>,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct RamStats {
    pub used_gb: f64,
    pub cache_gb: f64,
    pub total_gb: f64,
    pub swap_used_gb: f64,
    pub percent: u32,
}

#[derive(Clone, Debug, Default, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct DiskStats {
    pub used_gb: f64,
    pub total_gb: f64,
    pub percent: u32,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct SystemStats {
    pub cpu: CpuStats,
    pub gpu: GpuStats,
    pub ram: RamStats,
    pub disk: DiskStats,
    pub net: NetStats,
    pub services: Vec<ServiceStatus>,
}

/// CPU baseline of the compact `systemStats` poller (the detail drill-down
/// keeps its own, see [`DetailCache`]).
static CPU_BASELINE: Mutex<Option<CpuSample>> = Mutex::new(None);

/// Collect a complete system telemetry snapshot. CPU and network deltas are
/// computed against baselines private to this poller.
pub fn collect() -> SystemStats {
    let root = sysroot();
    let cpu = {
        let mut prev = CPU_BASELINE.lock().unwrap_or_else(|e| e.into_inner());
        read_cpu(&root, &mut prev)
    };
    let gpu = read_gpu(&root);
    let ram = read_ram(&root);
    let disk = read_disk();
    let net = crate::network::read_net_stats(&root);
    let services = crate::services::read_services();
    SystemStats {
        cpu,
        gpu,
        ram,
        disk,
        net,
        services,
    }
}

pub(crate) fn sysroot() -> PathBuf {
    std::env::var_os("LOMO_SYSSTATS_ROOT")
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("/"))
}

fn round1(v: f64) -> f64 {
    (v * 10.0).round() / 10.0
}

fn pct(part: u64, total: u64) -> u32 {
    if total == 0 {
        return 0;
    }
    (((part as u128) * 100 + (total as u128) / 2) / (total as u128)).min(100) as u32
}

fn read_cpu(root: &Path, prev_cpu: &mut Option<CpuSample>) -> CpuStats {
    let stat_raw = std::fs::read_to_string(root.join("proc/stat")).unwrap_or_default();
    let mut current_sample: Option<CpuSample> = None;
    let mut cores: u32 = 0;

    for line in stat_raw.lines() {
        if let Some(rest) = line.strip_prefix("cpu ") {
            let nums: Vec<u64> = rest
                .split_whitespace()
                .filter_map(|s| s.parse::<u64>().ok())
                .collect();
            if nums.len() >= 4 {
                let user = nums[0];
                let nice = nums[1];
                let system = nums[2];
                let idle = nums[3];
                let iowait = nums.get(4).copied().unwrap_or(0);
                let irq = nums.get(5).copied().unwrap_or(0);
                let softirq = nums.get(6).copied().unwrap_or(0);
                let steal = nums.get(7).copied().unwrap_or(0);
                let busy = user + nice + system + irq + softirq + steal;
                let total = busy + idle + iowait;
                current_sample = Some(CpuSample { busy, total });
            }
        } else if line.starts_with("cpu") {
            let first = line.split_whitespace().next().unwrap_or("");
            if first.len() > 3 && first[3..].bytes().all(|b| b.is_ascii_digit()) {
                cores += 1;
            }
        }
    }

    if cores == 0 {
        cores = std::thread::available_parallelism()
            .map(|n| n.get() as u32)
            .unwrap_or(1);
    }

    let percent = match (current_sample, *prev_cpu) {
        (Some(cur), Some(prev)) => {
            let d_total = cur.total.saturating_sub(prev.total);
            let d_busy = cur.busy.saturating_sub(prev.busy);
            *prev_cpu = Some(cur);
            if d_total > 0 {
                pct(d_busy, d_total)
            } else {
                pct(cur.busy, cur.total)
            }
        }
        (Some(cur), None) => {
            *prev_cpu = Some(cur);
            pct(cur.busy, cur.total)
        }
        (None, _) => 0,
    };

    let freq_ghz = read_cpu_freq_ghz(root);
    let load1 = read_load1(root);
    let temp_c = read_cpu_temp_c(root);

    CpuStats {
        percent,
        freq_ghz,
        cores,
        load1,
        temp_c,
    }
}

fn read_cpu_freq_ghz(root: &Path) -> Option<f64> {
    let cpu_dir = root.join("sys/devices/system/cpu");
    if let Ok(entries) = std::fs::read_dir(&cpu_dir) {
        let mut sum_khz: u64 = 0;
        let mut count: u64 = 0;
        for entry in entries.flatten() {
            let name = entry.file_name();
            let s = name.to_string_lossy();
            if s.starts_with("cpu") && s.len() > 3 && s[3..].bytes().all(|b| b.is_ascii_digit()) {
                let freq_path = entry.path().join("cpufreq/scaling_cur_freq");
                if let Some(khz) = read_parsed_file::<u64>(&freq_path) {
                    sum_khz += khz;
                    count += 1;
                }
            }
        }
        if count > 0 {
            let avg_ghz = (sum_khz as f64 / count as f64) / 1_000_000.0;
            return Some(round1(avg_ghz));
        }
    }

    // Fallback to /proc/cpuinfo `cpu MHz`.
    let cpuinfo = std::fs::read_to_string(root.join("proc/cpuinfo")).ok()?;
    let mut sum_mhz = 0.0;
    let mut count = 0u64;
    for line in cpuinfo.lines() {
        if line.starts_with("cpu MHz") {
            if let Some((_, val)) = line.split_once(':') {
                if let Ok(mhz) = val.trim().parse::<f64>() {
                    sum_mhz += mhz;
                    count += 1;
                }
            }
        }
    }
    if count > 0 {
        Some(round1((sum_mhz / count as f64) / 1000.0))
    } else {
        None
    }
}

fn read_load1(root: &Path) -> f64 {
    let raw = std::fs::read_to_string(root.join("proc/loadavg")).unwrap_or_default();
    raw.split_whitespace()
        .next()
        .and_then(|s| s.parse::<f64>().ok())
        .map(round1)
        .unwrap_or(0.0)
}

fn read_hwmon_temp_c(dir: &Path) -> Option<i32> {
    let millideg = read_parsed_file::<i64>(&dir.join("temp1_input"))?;
    Some(((millideg + 500) / 1000) as i32)
}

fn read_cpu_temp_c(root: &Path) -> Option<i32> {
    let hwmon_root = root.join("sys/class/hwmon");
    let entries = std::fs::read_dir(&hwmon_root).ok()?;
    let mut preferred: Option<i32> = None;
    let mut fallback: Option<i32> = None;

    for entry in entries.flatten() {
        let dir = entry.path();
        let Ok(name) = std::fs::read_to_string(dir.join("name")) else {
            continue;
        };
        let name = name.trim();
        match name {
            "coretemp" | "k10temp" | "zenpower" => {
                if let Some(t) = read_hwmon_temp_c(&dir) {
                    preferred = Some(t);
                    break;
                }
            }
            "acpitz" | "thinkpad"
                if fallback.is_none() => {
                    fallback = read_hwmon_temp_c(&dir);
                }
            _ => {}
        }
    }

    preferred.or(fallback)
}

fn read_gpu(root: &Path) -> GpuStats {
    let drm_dir = root.join("sys/class/drm");
    let mut cards: Vec<PathBuf> = std::fs::read_dir(&drm_dir)
        .ok()
        .into_iter()
        .flatten()
        .flatten()
        .filter_map(|e| {
            let name = e.file_name();
            let s = name.to_string_lossy();
            if s.starts_with("card") && s.len() > 4 && s[4..].bytes().all(|b| b.is_ascii_digit()) {
                Some(e.path())
            } else {
                None
            }
        })
        .collect();
    cards.sort();

    for card in cards {
        let device = card.join("device");
        let vendor = std::fs::read_to_string(device.join("vendor"))
            .unwrap_or_default()
            .trim()
            .to_ascii_lowercase();

        let name = match vendor.as_str() {
            "0x8086" => "Intel GPU".to_string(),
            "0x1002" => "AMD GPU".to_string(),
            "0x10de" => "NVIDIA GPU".to_string(),
            _ if device.exists() => "GPU".to_string(),
            _ => continue,
        };

        // Temperature from card*/device/hwmon/hwmon*/temp1_input
        let mut temp_c = read_nested_hwmon_temp(&device.join("hwmon"));
        if temp_c.is_none() {
            temp_c = read_gpu_hwmon_temp(root);
        }

        // AMD sysfs busy percent
        let mut percent = read_parsed_file::<u64>(&device.join("gpu_busy_percent")).map(|v| v.min(100) as u32);
        let mut freq_ghz: Option<f64> = None;

        // Intel i915 / Xe frequency & frequency-ratio activity
        let act_mhz = read_parsed_file::<u64>(&card.join("gt_act_freq_mhz"))
            .or_else(|| read_parsed_file::<u64>(&card.join("gt_cur_freq_mhz")))
            .or_else(|| read_parsed_file::<u64>(&card.join("gt/gt0/rps_act_freq_mhz")));
        let max_mhz = read_parsed_file::<u64>(&card.join("gt_max_freq_mhz"))
            .or_else(|| read_parsed_file::<u64>(&card.join("gt/gt0/rps_max_freq_mhz")));

        if let Some(mhz) = act_mhz {
            freq_ghz = Some(round1(mhz as f64 / 1000.0));
            if percent.is_none() {
                if let Some(max) = max_mhz.filter(|&m| m > 0) {
                    percent = Some(pct(mhz, max));
                }
            }
        }

        // AMD pp_dpm_sclk fallback for frequency
        if freq_ghz.is_none() {
            if let Ok(sclk) = std::fs::read_to_string(device.join("pp_dpm_sclk")) {
                for line in sclk.lines() {
                    if line.contains('*') {
                        if let Some(mhz_tok) = line.split_whitespace().nth(1) {
                            let digits = mhz_tok.trim_end_matches(|c: char| !c.is_ascii_digit());
                            if let Ok(mhz) = digits.parse::<f64>() {
                                freq_ghz = Some(round1(mhz / 1000.0));
                                break;
                            }
                        }
                    }
                }
            }
        }

        // NVIDIA fallback via nvidia-smi when running against real /sys
        let mut final_name = name;
        if vendor == "0x10de"
            && std::env::var_os("LOMO_SYSSTATS_ROOT").is_none()
            && (percent.is_none() || temp_c.is_none() || freq_ghz.is_none())
        {
            if let Some(nv) = query_nvidia_smi() {
                if !nv.name.is_empty() {
                    final_name = nv.name;
                }
                percent = percent.or(nv.percent);
                freq_ghz = freq_ghz.or(nv.freq_ghz);
                temp_c = temp_c.or(nv.temp_c);
            }
        }

        return GpuStats {
            available: true,
            name: final_name,
            percent,
            freq_ghz,
            temp_c,
        };
    }

    GpuStats {
        available: false,
        name: String::new(),
        percent: None,
        freq_ghz: None,
        temp_c: None,
    }
}

fn read_nested_hwmon_temp(hwmon_dir: &Path) -> Option<i32> {
    let entries = std::fs::read_dir(hwmon_dir).ok()?;
    for entry in entries.flatten() {
        if let Some(t) = read_hwmon_temp_c(&entry.path()) {
            return Some(t);
        }
    }
    None
}

fn read_gpu_hwmon_temp(root: &Path) -> Option<i32> {
    let entries = std::fs::read_dir(root.join("sys/class/hwmon")).ok()?;
    for entry in entries.flatten() {
        let dir = entry.path();
        let Ok(name) = std::fs::read_to_string(dir.join("name")) else {
            continue;
        };
        if matches!(name.trim(), "amdgpu" | "i915" | "xe" | "nouveau") {
            if let Some(t) = read_hwmon_temp_c(&dir) {
                return Some(t);
            }
        }
    }
    None
}

/// One `nvidia-smi --query-gpu` row, used to fill gaps left by sysfs.
struct NvidiaSmi {
    name: String,
    percent: Option<u32>,
    freq_ghz: Option<f64>,
    temp_c: Option<i32>,
}

fn query_nvidia_smi() -> Option<NvidiaSmi> {
    let out = run_with_timeout(
        Command::new("nvidia-smi").args([
            "--query-gpu=name,utilization.gpu,clocks.gr,temperature.gpu",
            "--format=csv,noheader,nounits",
        ]),
        CMD_TIMEOUT,
    )
    .ok()?;
    if !out.status.success() {
        return None;
    }
    let line = String::from_utf8_lossy(&out.stdout);
    let parts: Vec<&str> = line.lines().next()?.split(',').map(str::trim).collect();
    if parts.len() < 4 {
        return None;
    }
    Some(NvidiaSmi {
        name: parts[0].to_string(),
        percent: parts[1].parse::<u32>().ok().map(|v| v.min(100)),
        freq_ghz: parts[2].parse::<f64>().ok().map(|mhz| round1(mhz / 1000.0)),
        temp_c: parts[3].parse::<i32>().ok(),
    })
}

fn read_ram(root: &Path) -> RamStats {
    let raw = std::fs::read_to_string(root.join("proc/meminfo")).unwrap_or_default();
    let mut mem_total_kb: u64 = 0;
    let mut mem_avail_kb: Option<u64> = None;
    let mut mem_free_kb: u64 = 0;
    let mut buffers_kb: u64 = 0;
    let mut cached_kb: u64 = 0;
    let mut sreclaimable_kb: u64 = 0;
    let mut swap_total_kb: u64 = 0;
    let mut swap_free_kb: u64 = 0;

    for line in raw.lines() {
        let Some((key, rest)) = line.split_once(':') else {
            continue;
        };
        let Some(val) = rest.split_whitespace().next().and_then(|v| v.parse::<u64>().ok()) else {
            continue;
        };
        match key {
            "MemTotal" => mem_total_kb = val,
            "MemAvailable" => mem_avail_kb = Some(val),
            "MemFree" => mem_free_kb = val,
            "Buffers" => buffers_kb = val,
            "Cached" => cached_kb = val,
            "SReclaimable" => sreclaimable_kb = val,
            "SwapTotal" => swap_total_kb = val,
            "SwapFree" => swap_free_kb = val,
            _ => {}
        }
    }

    let avail_kb = mem_avail_kb.unwrap_or(mem_free_kb);
    let used_kb = mem_total_kb.saturating_sub(avail_kb);
    let cache_kb = buffers_kb
        .saturating_add(cached_kb)
        .saturating_add(sreclaimable_kb);
    let swap_used_kb = swap_total_kb.saturating_sub(swap_free_kb);
    let kb_per_gib = 1024.0 * 1024.0;

    RamStats {
        used_gb: round1(used_kb as f64 / kb_per_gib),
        cache_gb: round1(cache_kb as f64 / kb_per_gib),
        total_gb: round1(mem_total_kb as f64 / kb_per_gib),
        swap_used_gb: round1(swap_used_kb as f64 / kb_per_gib),
        percent: pct(used_kb, mem_total_kb),
    }
}

fn read_disk() -> DiskStats {
    let Ok(out) = run_with_timeout(Command::new("df").args(["-B1", "-P", "/"]), CMD_TIMEOUT) else {
        return DiskStats::default();
    };
    if !out.status.success() {
        return DiskStats::default();
    }
    let text = String::from_utf8_lossy(&out.stdout);
    if let Some(line) = text.lines().nth(1) {
        let cols: Vec<&str> = line.split_whitespace().collect();
        if cols.len() >= 4 {
            let total = cols[1].parse::<u64>().unwrap_or(0);
            let used = cols[2].parse::<u64>().unwrap_or(0);
            let bytes_per_gib = 1024.0 * 1024.0 * 1024.0;
            return DiskStats {
                used_gb: round1(used as f64 / bytes_per_gib),
                total_gb: round1(total as f64 / bytes_per_gib),
                percent: pct(used, total),
            };
        }
    }
    DiskStats::default()
}


/// A CPU baseline older than this is discarded and a fresh short sample is
/// taken, so a Monitor tab reopened after a pause does not show a long-term
/// average as "current" usage.
const CPU_BASELINE_MAX_AGE: Duration = Duration::from_secs(5);
/// Length of the short sampling window taken when there is no usable baseline.
const CPU_SAMPLE_WINDOW: Duration = Duration::from_millis(120);
/// How long a process listed by `monitorDetail` stays killable.
const RECENT_PID_TTL: Duration = Duration::from_secs(120);
/// Upper bound on remembered listed pids.
const RECENT_PID_CAP: usize = 256;
/// GPU client scans are cached this long (they walk every process's fdinfo).
const GPU_CACHE_TTL: Duration = Duration::from_secs(2);
/// Per-process fdinfo files inspected for DRM clients.
const GPU_MAX_FDS_PER_PROC: usize = 256;

/// Per-PID CPU jiffies baseline for live delta computation, with the time it
/// was taken.
#[derive(Debug, Default)]
pub struct DetailCache {
    at: Option<Instant>,
    prev_total_jiffies: Option<u64>,
    prev_proc_jiffies: HashMap<u32, u64>,
}

/// PIDs recently shown in a `monitorDetail` listing, with their start time
/// (to detect PID reuse). Only these may be killed through the daemon.
#[derive(Debug, Default)]
struct RecentPids {
    map: HashMap<u32, (Instant, Option<u64>)>,
}

impl RecentPids {
    fn record(&mut self, root: &Path, pids: impl IntoIterator<Item = u32>) {
        let now = Instant::now();
        self.map.retain(|_, (at, _)| now.duration_since(*at) <= RECENT_PID_TTL);
        for pid in pids {
            self.map.insert(pid, (now, proc_start_time(root, pid)));
        }
        while self.map.len() > RECENT_PID_CAP {
            let Some(oldest) = self.map.iter().min_by_key(|(_, (at, _))| *at).map(|(p, _)| *p)
            else {
                break;
            };
            self.map.remove(&oldest);
        }
    }

    /// `Some(start_time)` when `pid` was listed recently.
    fn lookup(&self, pid: u32) -> Option<Option<u64>> {
        self.map
            .get(&pid)
            .filter(|(at, _)| at.elapsed() <= RECENT_PID_TTL)
            .map(|(_, start)| *start)
    }
}

/// Shared state behind `monitorDetail` and `killProcess`.
#[derive(Debug, Default)]
pub struct MonitorState {
    cpu: Mutex<DetailCache>,
    recent: Mutex<RecentPids>,
    pub disk_index: Arc<Mutex<DiskIndex>>,
}

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

#[derive(Clone, Copy, Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum MonitorMetric {
    Cpu,
    Gpu,
    Ram,
    Disk,
}

/// Bundled parameters for a `monitorDetail` daemon request.
#[derive(Clone, Debug)]
pub struct MonitorDetailRequest {
    pub metric: MonitorMetric,
    pub grouped: bool,
    pub path: Option<String>,
    pub force_refresh: bool,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct MonitorItem {
    pub name: String,
    pub detail: String,
    pub value: String,
    pub bytes: u64,
    pub ratio: f64,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub pid: Option<u32>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub path: Option<String>,
    pub is_dir: bool,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct MonitorDetail {
    pub metric: String,
    pub path: String,
    pub total_label: String,
    pub scanning: bool,
    pub items: Vec<MonitorItem>,
    pub files: Vec<MonitorItem>,
}

/// `(ppid, starttime)` from the text of `/proc/<pid>/stat`.
fn parse_stat_ppid_start(stat: &str) -> Option<(u32, u64)> {
    let rest = &stat[stat.rfind(')')? + 1..];
    let fields: Vec<&str> = rest.split_whitespace().collect();
    // fields[0] is `state` (field 3), so ppid is field 4 and starttime field 22.
    let ppid = fields.get(1)?.parse().ok()?;
    let start = fields.get(19)?.parse().ok()?;
    Some((ppid, start))
}

fn proc_start_time(root: &Path, pid: u32) -> Option<u64> {
    let stat = std::fs::read_to_string(root.join(format!("proc/{pid}/stat"))).ok()?;
    parse_stat_ppid_start(&stat).map(|(_, start)| start)
}

/// The daemon's own pid and all of its ancestors (read from the real `/proc`).
fn protected_pids() -> Vec<u32> {
    let mut out = vec![std::process::id()];
    let mut cur = std::process::id();
    while out.len() < 64 {
        let Ok(stat) = std::fs::read_to_string(format!("/proc/{cur}/stat")) else {
            break;
        };
        let Some((ppid, _)) = parse_stat_ppid_start(&stat) else {
            break;
        };
        if ppid == 0 || out.contains(&ppid) {
            break;
        }
        out.push(ppid);
        cur = ppid;
    }
    out
}

/// What the kernel currently says about a pid.
#[derive(Clone, Copy, Debug)]
struct LiveProc {
    uid: u32,
    start: Option<u64>,
}

fn live_proc(pid: u32) -> Option<LiveProc> {
    let uid = std::fs::metadata(format!("/proc/{pid}")).ok()?.uid();
    let start = proc_start_time(Path::new("/"), pid);
    Some(LiveProc { uid, start })
}

/// Decide whether `pid` may be signalled. `listed` is the start time recorded
/// when the pid last appeared in a listing (`None` when it never did).
fn validate_kill_target(
    pid: u32,
    listed: Option<Option<u64>>,
    live: Option<LiveProc>,
    my_uid: u32,
    protected: &[u32],
) -> Result<(), String> {
    if pid <= 1 {
        return Err("refusing to signal pid 1 or lower".to_string());
    }
    if protected.contains(&pid) {
        return Err("refusing to signal the daemon or one of its ancestors".to_string());
    }
    let Some(listed_start) = listed else {
        return Err("pid is not in the latest process list".to_string());
    };
    let Some(live) = live else {
        return Err("process no longer exists".to_string());
    };
    if live.uid != my_uid {
        return Err("process belongs to another user".to_string());
    }
    if let (Some(then), Some(now)) = (listed_start, live.start) {
        if then != now {
            return Err("pid was reused by another process".to_string());
        }
    }
    Ok(())
}

impl MonitorState {
    /// Send `SIGTERM` to a process the user just saw in a listing. Refuses
    /// anything else (see [`validate_kill_target`]).
    pub fn kill_process(&self, pid: u32) -> Result<(), String> {
        let listed = lock(&self.recent).lookup(pid);
        let my_uid = std::fs::metadata("/proc/self")
            .map(|m| m.uid())
            .map_err(|e| format!("cannot determine own uid: {e}"))?;
        validate_kill_target(pid, listed, live_proc(pid), my_uid, &protected_pids())?;
        terminate(pid).map_err(|e| format!("kill failed: {e}"))
    }

    /// Collect on-demand drill-down telemetry for a single Monitor metric.
    pub fn collect_detail(&self, req: &MonitorDetailRequest) -> MonitorDetail {
        let root = sysroot();
        let (metric, items) = match req.metric {
            MonitorMetric::Cpu => ("cpu", read_top_cpu(&root, req.grouped, &self.cpu)),
            MonitorMetric::Ram => ("ram", read_top_ram(&root, req.grouped)),
            MonitorMetric::Gpu => ("gpu", read_top_gpu(&root)),
            MonitorMetric::Disk => {
                return disk_index::read_detail(
                    req.path.as_deref(),
                    req.force_refresh,
                    &self.disk_index,
                );
            }
        };
        lock(&self.recent).record(&root, items.iter().filter_map(|i| i.pid));
        MonitorDetail {
            metric: metric.to_string(),
            path: String::new(),
            total_label: String::new(),
            scanning: false,
            items,
            files: Vec::new(),
        }
    }
}

pub(crate) fn format_bytes(bytes: u64) -> String {
    const KIB: f64 = 1024.0;
    const MIB: f64 = 1024.0 * 1024.0;
    const GIB: f64 = 1024.0 * 1024.0 * 1024.0;
    let b = bytes as f64;
    if b >= GIB {
        format!("{:.1} GB", b / GIB)
    } else if b >= MIB {
        format!("{:.0} MB", b / MIB)
    } else if b >= KIB {
        format!("{:.0} KB", b / KIB)
    } else {
        format!("{bytes} B")
    }
}

struct ProcSample {
    pid: u32,
    name: String,
    score: f64,
    /// Part of `score` that is shared with other processes (shared/file
    /// pages). Grouped totals count it once per group, not once per process.
    shared: f64,
}

#[derive(Debug)]
struct RankedProc {
    lead_pid: u32,
    name: String,
    count: usize,
    total_score: f64,
}

/// Rank samples descending, optionally merged by process name. Grouped
/// totals are `sum(score - shared) + max(shared)`, so memory shared between
/// processes of one group is not counted once per process. (Pages shared
/// between *different* groups, or only partly between a group's members, are
/// still approximated: exact accounting would need per-process PSS.)
fn aggregate_and_rank(samples: Vec<ProcSample>, grouped: bool, cap: Option<f64>) -> Vec<RankedProc> {
    let mut ranked: Vec<RankedProc> = if grouped {
        struct Acc {
            lead_pid: u32,
            lead_score: f64,
            count: usize,
            private_sum: f64,
            max_shared: f64,
        }
        let mut by_name: HashMap<String, Acc> = HashMap::new();
        for s in samples {
            let acc = by_name.entry(s.name).or_insert(Acc {
                lead_pid: s.pid,
                lead_score: s.score,
                count: 0,
                private_sum: 0.0,
                max_shared: 0.0,
            });
            if s.score > acc.lead_score {
                acc.lead_pid = s.pid;
                acc.lead_score = s.score;
            }
            acc.count += 1;
            acc.private_sum += (s.score - s.shared).max(0.0);
            acc.max_shared = acc.max_shared.max(s.shared);
        }
        by_name
            .into_iter()
            .map(|(name, acc)| {
                let total = acc.private_sum + acc.max_shared;
                RankedProc {
                    lead_pid: acc.lead_pid,
                    name,
                    count: acc.count,
                    total_score: cap.map_or(total, |max_v| total.min(max_v)),
                }
            })
            .collect()
    } else {
        samples
            .into_iter()
            .map(|s| RankedProc {
                lead_pid: s.pid,
                name: s.name,
                count: 1,
                total_score: s.score,
            })
            .collect()
    };

    ranked.sort_by(|a, b| {
        b.total_score
            .total_cmp(&a.total_score)
            .then_with(|| a.lead_pid.cmp(&b.lead_pid))
    });
    ranked.truncate(15);
    ranked
}

fn read_total_jiffies(root: &Path) -> Option<u64> {
    let stat_raw = std::fs::read_to_string(root.join("proc/stat")).ok()?;
    let first = stat_raw.lines().find(|l| l.starts_with("cpu "))?;
    let rest = first.strip_prefix("cpu ")?;
    let sum: u64 = rest
        .split_whitespace()
        .filter_map(|s| s.parse::<u64>().ok())
        .sum();
    Some(sum)
}

fn scan_proc_cpu(root: &Path) -> HashMap<u32, (String, u64)> {
    let mut out = HashMap::new();
    let Ok(entries) = std::fs::read_dir(root.join("proc")) else {
        return out;
    };
    for entry in entries.flatten() {
        let name = entry.file_name();
        let Ok(pid) = name.to_string_lossy().parse::<u32>() else {
            continue;
        };
        let Ok(stat) = std::fs::read_to_string(entry.path().join("stat")) else {
            continue;
        };
        let Some(lparen) = stat.find('(') else {
            continue;
        };
        let Some(rparen) = stat.rfind(')') else {
            continue;
        };
        if rparen <= lparen {
            continue;
        }
        let comm = stat[lparen + 1..rparen].to_string();
        let rest = &stat[rparen + 1..];
        let fields: Vec<&str> = rest.split_whitespace().collect();
        if fields.len() > 12 {
            let utime = fields[11].parse::<u64>().unwrap_or(0);
            let stime = fields[12].parse::<u64>().unwrap_or(0);
            out.insert(pid, (comm, utime.saturating_add(stime)));
        }
    }
    out
}

fn read_top_cpu(root: &Path, grouped: bool, cache: &Mutex<DetailCache>) -> Vec<MonitorItem> {
    // One lock across the whole read-modify-write: concurrent requests are
    // serialized instead of overwriting each other's baseline.
    let mut cache = lock(cache);

    let fresh = cache.prev_total_jiffies.is_some()
        && cache
            .at
            .map(|t| t.elapsed() <= CPU_BASELINE_MAX_AGE)
            .unwrap_or(false);
    if !fresh {
        if let Some(t0) = read_total_jiffies(root) {
            let p0 = scan_proc_cpu(root);
            cache.prev_total_jiffies = Some(t0);
            cache.prev_proc_jiffies = p0.into_iter().map(|(pid, (_, j))| (pid, j)).collect();
            cache.at = Some(Instant::now());
            if std::env::var_os("LOMO_SYSSTATS_ROOT").is_none() {
                std::thread::sleep(CPU_SAMPLE_WINDOW);
            }
        }
    }

    let Some(t1) = read_total_jiffies(root) else {
        return Vec::new();
    };
    let p1 = scan_proc_cpu(root);
    let d_total = cache
        .prev_total_jiffies
        .map(|t0| t1.saturating_sub(t0))
        .unwrap_or(0);

    let mut samples: Vec<ProcSample> = Vec::new();
    for (pid, (comm, j1)) in &p1 {
        let pct_val = if d_total > 0 {
            let j0 = cache.prev_proc_jiffies.get(pid).copied().unwrap_or(*j1);
            let dj = j1.saturating_sub(j0);
            ((dj as f64 / d_total as f64) * 100.0).min(100.0)
        } else if t1 > 0 {
            ((*j1 as f64 / t1 as f64) * 100.0).min(100.0)
        } else {
            0.0
        };
        if pct_val >= 0.05 || d_total == 0 {
            samples.push(ProcSample {
                pid: *pid,
                name: comm.clone(),
                score: pct_val,
                shared: 0.0,
            });
        }
    }

    cache.prev_total_jiffies = Some(t1);
    cache.prev_proc_jiffies = p1.into_iter().map(|(pid, (_, j))| (pid, j)).collect();
    cache.at = Some(Instant::now());
    drop(cache);

    let ranked = aggregate_and_rank(samples, grouped, Some(100.0));
    let max_pct = ranked.first().map(|r| r.total_score).unwrap_or(1.0).max(1.0);
    ranked
        .into_iter()
        .map(|r| {
            let detail = if grouped && r.count > 1 {
                format!("{} procs · PID {}", r.count, r.lead_pid)
            } else {
                format!("PID {}", r.lead_pid)
            };
            MonitorItem {
                name: r.name,
                detail,
                value: format!("{:.1}%", round1(r.total_score)),
                bytes: (r.total_score * 10.0).round() as u64,
                ratio: (r.total_score / max_pct).clamp(0.04, 1.0),
                pid: Some(r.lead_pid),
                path: None,
                is_dir: false,
            }
        })
        .collect()
}

fn read_top_ram(root: &Path, grouped: bool) -> Vec<MonitorItem> {
    let meminfo = std::fs::read_to_string(root.join("proc/meminfo")).unwrap_or_default();
    let mut mem_total_kb: u64 = 0;
    for line in meminfo.lines() {
        if let Some(rest) = line.strip_prefix("MemTotal:") {
            mem_total_kb = rest
                .split_whitespace()
                .next()
                .and_then(|s| s.parse::<u64>().ok())
                .unwrap_or(0);
            break;
        }
    }
    let mem_total_bytes = mem_total_kb.saturating_mul(1024);
    let page = page_size();

    let Ok(entries) = std::fs::read_dir(root.join("proc")) else {
        return Vec::new();
    };
    let mut samples: Vec<ProcSample> = Vec::new();
    for entry in entries.flatten() {
        let name = entry.file_name();
        let Ok(pid) = name.to_string_lossy().parse::<u32>() else {
            continue;
        };
        let Ok(statm) = std::fs::read_to_string(entry.path().join("statm")) else {
            continue;
        };
        let mut cols = statm.split_whitespace().skip(1);
        let rss_pages = cols.next().and_then(|s| s.parse::<u64>().ok()).unwrap_or(0);
        let shared_pages = cols.next().and_then(|s| s.parse::<u64>().ok()).unwrap_or(0);
        if rss_pages == 0 {
            continue;
        }
        let rss_bytes = rss_pages.saturating_mul(page);
        let shared_bytes = shared_pages.min(rss_pages).saturating_mul(page);
        let comm = std::fs::read_to_string(entry.path().join("comm"))
            .map(|s| s.trim().to_string())
            .unwrap_or_else(|_| format!("pid-{pid}"));
        samples.push(ProcSample {
            pid,
            name: comm,
            score: rss_bytes as f64,
            shared: shared_bytes as f64,
        });
    }

    let ranked = aggregate_and_rank(samples, grouped, None);
    let max_bytes = ranked.first().map(|r| r.total_score as u64).unwrap_or(1).max(1);
    ranked
        .into_iter()
        .map(|r| {
            let bytes = r.total_score as u64;
            let share = if mem_total_bytes > 0 {
                if grouped && r.count > 1 {
                    format!("{} procs · {}% RAM", r.count, pct(bytes, mem_total_bytes))
                } else {
                    format!("PID {} · {}% RAM", r.lead_pid, pct(bytes, mem_total_bytes))
                }
            } else if grouped && r.count > 1 {
                format!("{} procs · PID {}", r.count, r.lead_pid)
            } else {
                format!("PID {}", r.lead_pid)
            };
            MonitorItem {
                name: r.name,
                detail: share,
                value: format_bytes(bytes),
                bytes,
                ratio: (bytes as f64 / max_bytes as f64).clamp(0.05, 1.0),
                pid: Some(r.lead_pid),
                path: None,
                is_dir: false,
            }
        })
        .collect()
}

fn parse_drm_mem_bytes(line: &str) -> Option<u64> {
    let (_, rest) = line.split_once(':')?;
    let mut parts = rest.split_whitespace();
    let num: u64 = parts.next()?.parse().ok()?;
    let unit = parts.next().unwrap_or("KiB");
    let mult = match unit {
        "B" => 1,
        "KiB" | "KB" | "kB" => 1024,
        "MiB" | "MB" => 1024 * 1024,
        "GiB" | "GB" => 1024 * 1024 * 1024,
        _ => 1024,
    };
    Some(num.saturating_mul(mult))
}

struct GpuClient {
    pid: u32,
    name: String,
    driver: String,
    mem_bytes: u64,
    drm_fds: u32,
}

type GpuCache = Option<(Instant, PathBuf, Vec<MonitorItem>)>;
static GPU_CACHE: Mutex<GpuCache> = Mutex::new(None);

/// Active DRM clients, cached for [`GPU_CACHE_TTL`]: building the list reads
/// the fdinfo of every process, which must not run once per poll tick.
fn read_top_gpu(root: &Path) -> Vec<MonitorItem> {
    let mut cache = lock(&GPU_CACHE);
    if let Some((at, cached_root, items)) = cache.as_ref() {
        if cached_root == root && at.elapsed() <= GPU_CACHE_TTL {
            return items.clone();
        }
    }
    let items = scan_top_gpu(root);
    *cache = Some((Instant::now(), root.to_path_buf(), items.clone()));
    items
}

fn scan_top_gpu(root: &Path) -> Vec<MonitorItem> {
    let Ok(entries) = std::fs::read_dir(root.join("proc")) else {
        return Vec::new();
    };
    let mut clients: Vec<GpuClient> = Vec::new();
    for entry in entries.flatten() {
        let name = entry.file_name();
        let Ok(pid) = name.to_string_lossy().parse::<u32>() else {
            continue;
        };
        let fdinfo_dir = entry.path().join("fdinfo");
        let Ok(fds) = std::fs::read_dir(&fdinfo_dir) else {
            continue;
        };
        let mut driver = String::new();
        let mut mem_bytes: u64 = 0;
        let mut drm_fds: u32 = 0;
        for fd in fds.flatten().take(GPU_MAX_FDS_PER_PROC) {
            let Ok(text) = std::fs::read_to_string(fd.path()) else {
                continue;
            };
            if !text.contains("drm-driver:") {
                continue;
            }
            drm_fds += 1;
            for line in text.lines() {
                if let Some(d) = line.strip_prefix("drm-driver:") {
                    if driver.is_empty() {
                        driver = d.trim().to_string();
                    }
                } else if line.starts_with("drm-resident-memory:")
                    || line.starts_with("drm-memory-resident:")
                    || line.starts_with("drm-total-memory:")
                {
                    if let Some(b) = parse_drm_mem_bytes(line) {
                        mem_bytes = mem_bytes.max(b);
                    }
                }
            }
        }
        if drm_fds == 0 {
            continue;
        }
        let comm = std::fs::read_to_string(entry.path().join("comm"))
            .map(|s| s.trim().to_string())
            .unwrap_or_else(|_| format!("pid-{pid}"));
        clients.push(GpuClient {
            pid,
            name: comm,
            driver,
            mem_bytes,
            drm_fds,
        });
    }

    clients.sort_by(|a, b| {
        b.mem_bytes
            .cmp(&a.mem_bytes)
            .then_with(|| b.drm_fds.cmp(&a.drm_fds))
            .then_with(|| a.pid.cmp(&b.pid))
    });
    clients.truncate(15);

    let max_mem = clients.first().map(|c| c.mem_bytes).unwrap_or(0);
    let max_fds = clients.first().map(|c| c.drm_fds).unwrap_or(1).max(1);
    clients
        .into_iter()
        .map(|c| {
            let detail = if c.driver.is_empty() {
                format!("PID {}", c.pid)
            } else {
                format!("PID {} · {}", c.pid, c.driver)
            };
            let (value, ratio, bytes) = if c.mem_bytes > 0 && max_mem > 0 {
                (
                    format_bytes(c.mem_bytes),
                    (c.mem_bytes as f64 / max_mem as f64).clamp(0.08, 1.0),
                    c.mem_bytes,
                )
            } else {
                (
                    format!("{} ctx", c.drm_fds),
                    (c.drm_fds as f64 / max_fds as f64).clamp(0.15, 1.0),
                    c.drm_fds as u64,
                )
            };
            MonitorItem {
                name: c.name,
                detail,
                value,
                bytes,
                ratio,
                pid: Some(c.pid),
                path: None,
                is_dir: false,
            }
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn sample(pid: u32, name: &str, score: f64, shared: f64) -> ProcSample {
        ProcSample {
            pid,
            name: name.to_string(),
            score,
            shared,
        }
    }

    #[test]
    fn aggregate_ungrouped_sorts_and_breaks_ties_by_pid() {
        let r = aggregate_and_rank(
            vec![
                sample(30, "a", 5.0, 0.0),
                sample(10, "b", 9.0, 0.0),
                sample(20, "c", 5.0, 0.0),
            ],
            false,
            None,
        );
        let pids: Vec<u32> = r.iter().map(|p| p.lead_pid).collect();
        assert_eq!(pids, [10, 20, 30]);
    }

    #[test]
    fn aggregate_grouped_merges_by_name_with_lead_pid_and_cap() {
        let r = aggregate_and_rank(
            vec![
                sample(1, "fox", 60.0, 0.0),
                sample(2, "fox", 70.0, 0.0),
                sample(3, "sh", 10.0, 0.0),
            ],
            true,
            Some(100.0),
        );
        assert_eq!(r.len(), 2);
        assert_eq!(r[0].name, "fox");
        assert_eq!(r[0].count, 2);
        assert_eq!(r[0].lead_pid, 2);
        assert_eq!(r[0].total_score, 100.0);
        assert_eq!(r[1].name, "sh");
    }

    #[test]
    fn aggregate_grouped_counts_shared_memory_once() {
        let r = aggregate_and_rank(
            vec![sample(1, "fox", 100.0, 80.0), sample(2, "fox", 90.0, 70.0)],
            true,
            None,
        );
        // private 20 + 20, shared counted once (max 80).
        assert_eq!(r[0].total_score, 120.0);
        let ungrouped = aggregate_and_rank(
            vec![sample(1, "fox", 100.0, 80.0), sample(2, "fox", 90.0, 70.0)],
            false,
            None,
        );
        assert_eq!(ungrouped[0].total_score, 100.0);
    }

    #[test]
    fn aggregate_truncates_to_fifteen() {
        let samples = (0..40).map(|i| sample(i, &format!("p{i}"), i as f64, 0.0)).collect();
        assert_eq!(aggregate_and_rank(samples, false, None).len(), 15);
    }

    #[test]
    fn drm_memory_lines_parse_units() {
        assert_eq!(parse_drm_mem_bytes("drm-total-memory: 2048 KiB"), Some(2 * 1024 * 1024));
        assert_eq!(parse_drm_mem_bytes("drm-resident-memory:\t3 MiB"), Some(3 * 1024 * 1024));
        assert_eq!(parse_drm_mem_bytes("drm-memory-vram: 1 GiB"), Some(1 << 30));
        assert_eq!(parse_drm_mem_bytes("drm-total-memory: 512 B"), Some(512));
        assert_eq!(parse_drm_mem_bytes("drm-total-memory: 7"), Some(7 * 1024));
        assert_eq!(parse_drm_mem_bytes("drm-total-memory: lots"), None);
        assert_eq!(parse_drm_mem_bytes("no colon"), None);
    }

    #[test]
    fn stat_parsing_survives_odd_comm() {
        let stat = "42 (a b) c) S 7 42 42 0 -1 4194560 100 0 0 0 1 2 0 0 20 0 1 0 987654 1000 100 18446744073709551615";
        assert_eq!(parse_stat_ppid_start(stat), Some((7, 987_654)));
        assert_eq!(parse_stat_ppid_start("garbage"), None);
    }

    #[test]
    fn kill_validation_rules() {
        let live = Some(LiveProc { uid: 1000, start: Some(5) });
        let listed = Some(Some(5));
        let prot = [500, 400];
        assert!(validate_kill_target(900, listed, live, 1000, &prot).is_ok());
        assert!(validate_kill_target(1, listed, live, 1000, &prot).is_err());
        assert!(validate_kill_target(0, listed, live, 1000, &prot).is_err());
        assert!(validate_kill_target(500, listed, live, 1000, &prot).is_err());
        assert!(validate_kill_target(900, None, live, 1000, &prot).is_err());
        assert!(validate_kill_target(900, listed, None, 1000, &prot).is_err());
        let foreign = Some(LiveProc { uid: 0, start: Some(5) });
        assert!(validate_kill_target(900, listed, foreign, 1000, &prot).is_err());
        let reused = Some(LiveProc { uid: 1000, start: Some(6) });
        assert!(validate_kill_target(900, listed, reused, 1000, &prot).is_err());
        // Unknown start time on either side skips only the reuse check.
        assert!(validate_kill_target(900, Some(None), live, 1000, &prot).is_ok());
    }

    #[test]
    fn protected_pids_include_self_and_parent() {
        let p = protected_pids();
        assert!(p.contains(&std::process::id()));
        assert!(p.len() >= 2);
    }

    #[test]
    fn recent_pids_are_bounded_and_looked_up() {
        let dir = tempfile::tempdir().unwrap();
        let mut r = RecentPids::default();
        r.record(dir.path(), 0..(RECENT_PID_CAP as u32 + 50));
        assert_eq!(r.map.len(), RECENT_PID_CAP);
        r.record(dir.path(), [999_999]);
        assert!(r.lookup(999_999).is_some());
        assert!(r.lookup(4_000_000).is_none());
    }

    #[test]
    fn cpu_baseline_is_rebuilt_when_stale() {
        let dir = tempfile::tempdir().unwrap();
        let root = dir.path();
        let p = root.join("proc");
        std::fs::create_dir_all(p.join("77")).unwrap();
        let write_stat = |total_busy: u64, pj: u64| {
            std::fs::write(p.join("stat"), format!("cpu  {total_busy} 0 0 {total_busy} 0 0 0 0\n")).unwrap();
            std::fs::write(
                p.join("77/stat"),
                format!("77 (busy) S 1 1 1 0 -1 0 0 0 0 0 {pj} 0 0 0 20 0 1 0 1 1 1"),
            )
            .unwrap();
        };
        let cache = Mutex::new(DetailCache::default());
        write_stat(100, 10);
        let _ = read_top_cpu(root, false, &cache);
        // Fresh baseline: second read yields a real delta (50 of 200 jiffies).
        write_stat(200, 60);
        let items = read_top_cpu(root, false, &cache);
        assert_eq!(items[0].value, "25.0%");

        // Stale baseline: it is replaced instead of diffed against.
        lock(&cache).at = Some(Instant::now() - CPU_BASELINE_MAX_AGE - Duration::from_secs(1));
        write_stat(1_000_000, 900_000);
        let items = read_top_cpu(root, false, &cache);
        // Rebased on a fresh sample (no bogus 800k-jiffy delta): with no
        // elapsed jiffies in the short window the since-boot share is shown.
        assert_eq!(items[0].value, "45.0%");
    }
}
