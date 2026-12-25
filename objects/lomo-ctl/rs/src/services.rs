//! On-demand systemd unit status, resource inspection, and start/stop/restart
//! actions for `lomo-shell`'s Monitor tab and Services Inspector.

use std::path::{Path, PathBuf};
use std::process::Command;
use std::time::Duration;

use serde::Serialize;

use crate::proc_util::{monotonic_now_us, run_with_timeout, status_with_timeout};
use crate::sysstats::{format_bytes, sysroot};

const QUERY_TIMEOUT: Duration = Duration::from_secs(3);
const ACTION_TIMEOUT: Duration = Duration::from_secs(20);

/// One systemd unit the Monitor Services view knows about.
#[derive(Clone, Copy, Debug)]
pub struct CuratedUnit {
    pub name: &'static str,
    pub unit: &'static str,
    pub user: bool,
}

/// The single list of units that are inspected and that `serviceAction` may
/// touch. Nothing outside this list can be started, stopped or restarted.
pub const CURATED: [CuratedUnit; 8] = [
    CuratedUnit { name: "lomo-ctl", unit: "lomo-ctl-daemon", user: true },
    CuratedUnit { name: "lomo-shell", unit: "lomo-shell", user: true },
    CuratedUnit { name: "NetworkMgr", unit: "NetworkManager", user: false },
    CuratedUnit { name: "pipewire", unit: "pipewire", user: true },
    CuratedUnit { name: "wireplumber", unit: "wireplumber", user: true },
    CuratedUnit { name: "docker", unit: "docker", user: false },
    CuratedUnit { name: "bluetooth", unit: "bluetooth", user: false },
    CuratedUnit { name: "nordvpnd", unit: "nordvpnd", user: false },
];

/// The daemon's own unit: stopping or restarting it from a client would kill
/// the very process that serves the request.
const OWN_UNIT: &str = "lomo-ctl-daemon";

/// Subset of [`CURATED`] shown as compact status dots in `systemStats`.
const SUMMARY_UNITS: [&str; 4] = ["lomo-ctl-daemon", "NetworkManager", "pipewire", "docker"];

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ServiceStatus {
    pub name: &'static str,
    pub active: bool,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ServiceDetailItem {
    pub name: String,
    pub unit: String,
    pub scope: String,
    pub active: bool,
    pub state: String,
    pub pid: u32,
    pub mem_label: String,
    pub mem_bytes: u64,
    pub uptime: String,
    pub description: String,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ServicesDetail {
    pub total_mem_label: String,
    pub active_count: usize,
    pub services: Vec<ServiceDetailItem>,
    /// Present only on the reply to a `serviceAction`: whether it succeeded.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub action_ok: Option<bool>,
    /// Present only on a failed `serviceAction`: the reason.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub action_error: Option<String>,
}

fn systemctl_bin() -> PathBuf {
    std::env::var_os("LOMO_SYSTEMCTL_BIN")
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("systemctl"))
}

fn is_service_active(bin: &Path, unit: &str, user_unit: bool) -> bool {
    let mut cmd = Command::new(bin);
    if user_unit {
        cmd.arg("--user");
    }
    cmd.args(["is-active", "--quiet", unit]);
    status_with_timeout(&mut cmd, QUERY_TIMEOUT)
        .map(|s| s.success())
        .unwrap_or(false)
}

pub(crate) fn read_services() -> Vec<ServiceStatus> {
    let bin = systemctl_bin();
    SUMMARY_UNITS
        .iter()
        .filter_map(|u| CURATED.iter().find(|c| c.unit == *u))
        .map(|c| ServiceStatus {
            name: c.name,
            active: is_service_active(&bin, c.unit, c.user),
        })
        .collect()
}

/// Current `CLOCK_MONOTONIC` in microseconds. Under `LOMO_SYSSTATS_ROOT`
/// (tests) the synthetic `proc/uptime` stands in for the clock.
fn now_monotonic_us(root: &Path) -> u64 {
    if std::env::var_os("LOMO_SYSSTATS_ROOT").is_some() {
        return std::fs::read_to_string(root.join("proc/uptime"))
            .ok()
            .and_then(|s| s.split_whitespace().next()?.parse::<f64>().ok())
            .map(|v| (v.max(0.0) * 1_000_000.0) as u64)
            .unwrap_or(0);
    }
    monotonic_now_us()
}

/// Seconds a unit has been active, given the current `CLOCK_MONOTONIC` and
/// the unit's `ActiveEnterTimestampMonotonic` (same clock, both in
/// microseconds; `/proc/uptime` would include suspend and drift from it).
/// `None` when systemd reports no activation time.
fn service_uptime_secs(now_mono_us: u64, enter_mono_us: u64) -> Option<u64> {
    if enter_mono_us == 0 {
        return None;
    }
    Some(now_mono_us.saturating_sub(enter_mono_us) / 1_000_000)
}

pub(crate) fn format_uptime(secs: u64) -> String {
    if secs < 60 {
        return format!("{secs}s");
    }
    let mins = secs / 60;
    if mins < 60 {
        return format!("{mins}m");
    }
    let hours = mins / 60;
    let rem_m = mins % 60;
    if hours < 24 {
        return format!("{hours}h {rem_m:02}m");
    }
    let days = hours / 24;
    let rem_h = hours % 24;
    format!("{days}d {rem_h}h")
}

fn query_systemd_unit(
    bin: &Path,
    display_name: &str,
    unit: &str,
    is_user: bool,
    now_mono_us: u64,
) -> ServiceDetailItem {
    let mut cmd = Command::new(bin);
    if is_user {
        cmd.arg("--user");
    }
    cmd.args([
        "show",
        unit,
        "--property=Id,ActiveState,SubState,MainPID,MemoryCurrent,ActiveEnterTimestampMonotonic,Description",
    ]);
    let mut active = false;
    let mut state_str = "inactive".to_string();
    let mut pid: u32 = 0;
    let mut mem_bytes: u64 = 0;
    let mut enter_mono_us: u64 = 0;
    let mut desc = String::new();
    let mut resolved_unit = format!("{unit}.service");

    if let Ok(out) = run_with_timeout(&mut cmd, QUERY_TIMEOUT) {
        if out.status.success() {
            let text = String::from_utf8_lossy(&out.stdout);
            for line in text.lines() {
                let Some((k, v)) = line.split_once('=') else {
                    continue;
                };
                match k {
                    "Id" if !v.is_empty() => resolved_unit = v.to_string(),
                    "ActiveState" => {
                        active = v == "active";
                        state_str = v.to_string();
                    }
                    "MainPID" => pid = v.parse::<u32>().unwrap_or(0),
                    "MemoryCurrent" => {
                        if let Ok(b) = v.parse::<u64>() {
                            if b < u64::MAX / 2 {
                                mem_bytes = b;
                            }
                        }
                    }
                    "ActiveEnterTimestampMonotonic" => {
                        enter_mono_us = v.parse::<u64>().unwrap_or(0);
                    }
                    "Description" => desc = v.to_string(),
                    _ => {}
                }
            }
        }
    }

    let uptime = match service_uptime_secs(now_mono_us, enter_mono_us) {
        Some(secs) if active => format_uptime(secs),
        _ => state_str.clone(),
    };

    ServiceDetailItem {
        name: display_name.to_string(),
        unit: resolved_unit,
        scope: if is_user { "user" } else { "system" }.to_string(),
        active,
        state: state_str,
        pid,
        mem_label: if active && mem_bytes > 0 {
            format_bytes(mem_bytes)
        } else {
            "0 MB".to_string()
        },
        mem_bytes: if active { mem_bytes } else { 0 },
        uptime,
        description: desc,
    }
}

/// Collect full systemd service details for the Monitor Services view.
pub fn collect_services_detail() -> ServicesDetail {
    let bin = systemctl_bin();
    let root = sysroot();
    let now_mono_us = now_monotonic_us(&root);
    let services: Vec<ServiceDetailItem> = CURATED
        .iter()
        .map(|c| query_systemd_unit(&bin, c.name, c.unit, c.user, now_mono_us))
        .collect();
    let active_count = services.iter().filter(|s| s.active).count();
    let total_mem: u64 = services.iter().map(|s| s.mem_bytes).sum();
    ServicesDetail {
        total_mem_label: format_bytes(total_mem),
        active_count,
        services,
        action_ok: None,
        action_error: None,
    }
}

/// Validate a client-supplied service action against the curated allowlist.
/// Returns the matched unit and its full `.service` name. The unit must match
/// an entry exactly (an optional `.service` suffix is accepted), the scope
/// must be exactly `user` or `system` and agree with the entry, and nothing
/// that could stop the daemon itself is allowed.
fn validate_service_action(
    unit: &str,
    scope: &str,
    action: &str,
) -> Result<(&'static CuratedUnit, String), String> {
    if unit.starts_with('-') {
        return Err("invalid unit".to_string());
    }
    if !matches!(action, "start" | "stop" | "restart") {
        return Err(format!("unsupported action `{action}`"));
    }
    let user = match scope {
        "user" => true,
        "system" => false,
        _ => return Err(format!("invalid scope `{scope}`")),
    };
    let base = unit.strip_suffix(".service").unwrap_or(unit);
    let Some(entry) = CURATED.iter().find(|c| c.unit == base) else {
        return Err(format!("unit `{unit}` is not managed"));
    };
    if entry.user != user {
        return Err(format!("unit `{unit}` does not belong to scope `{scope}`"));
    }
    if entry.unit == OWN_UNIT && action != "start" {
        return Err("refusing to stop or restart the daemon's own unit".to_string());
    }
    Ok((entry, format!("{}.service", entry.unit)))
}

/// Execute `start`, `stop`, or `restart` on a curated systemd unit, with a
/// timeout. `Err` carries a client-presentable reason.
pub fn run_service_action(unit: &str, scope: &str, action: &str) -> Result<(), String> {
    let (entry, full_unit) = validate_service_action(unit, scope, action)?;
    let mut cmd = Command::new(systemctl_bin());
    if entry.user {
        cmd.arg("--user");
    }
    cmd.args([action, &full_unit]);
    match run_with_timeout(&mut cmd, ACTION_TIMEOUT) {
        Ok(out) if out.status.success() => Ok(()),
        Ok(out) => {
            let msg = String::from_utf8_lossy(&out.stderr).trim().to_string();
            Err(if msg.is_empty() {
                format!("systemctl {action} failed")
            } else {
                msg
            })
        }
        Err(e) => Err(format!("systemctl {action} failed: {e}")),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn format_uptime_buckets() {
        assert_eq!(format_uptime(5), "5s");
        assert_eq!(format_uptime(59), "59s");
        assert_eq!(format_uptime(60), "1m");
        assert_eq!(format_uptime(3599), "59m");
        assert_eq!(format_uptime(3600), "1h 00m");
        assert_eq!(format_uptime(3600 * 5 + 60 * 7), "5h 07m");
        assert_eq!(format_uptime(86_400 * 2 + 3600 * 3), "2d 3h");
    }

    #[test]
    fn uptime_uses_same_clock_difference() {
        assert_eq!(service_uptime_secs(3_660_500_000, 60_000_000), Some(3600));
        assert_eq!(service_uptime_secs(10_000_000, 60_000_000), Some(0));
        assert_eq!(service_uptime_secs(10_000_000, 0), None);
    }

    #[test]
    fn summary_units_all_exist_in_curated() {
        for u in SUMMARY_UNITS {
            assert!(CURATED.iter().any(|c| c.unit == u), "{u}");
        }
    }

    #[test]
    fn action_allowlist_accepts_curated_units() {
        let (e, full) = validate_service_action("docker.service", "system", "restart").unwrap();
        assert_eq!(e.unit, "docker");
        assert_eq!(full, "docker.service");
        assert!(validate_service_action("pipewire", "user", "stop").is_ok());
        assert!(validate_service_action("lomo-ctl-daemon", "user", "start").is_ok());
    }

    #[test]
    fn action_allowlist_rejects_everything_else() {
        for (u, s, a) in [
            ("--now", "system", "restart"),
            ("-h", "user", "start"),
            ("sshd", "system", "stop"),
            ("docker.socket", "system", "stop"),
            ("bad;rm -rf /", "system", "restart"),
            ("docker", "bogus", "restart"),
            ("docker", "user", "restart"),
            ("pipewire", "system", "restart"),
            ("docker", "system", "disable"),
            ("lomo-ctl-daemon", "user", "stop"),
            ("lomo-ctl-daemon.service", "user", "restart"),
        ] {
            assert!(validate_service_action(u, s, a).is_err(), "{u} {s} {a}");
        }
    }
}
