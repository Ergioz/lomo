//! `lomo-ctl lock`: trigger the `lomo-shell` `WlSessionLock` lockscreen via
//! the runtime trigger file (`$XDG_RUNTIME_DIR/lomo/lock.json`), using the
//! same armed FileView + `seq` pattern as the Launcher, Theme Switcher, and
//! Control Center.

use std::path::PathBuf;
use std::time::{SystemTime, UNIX_EPOCH};

use anyhow::Result;
use serde::Serialize;

use crate::fsutil::atomic_write_json;

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct TriggerEvent {
    action: &'static str,
    seq: u64,
}

fn trigger_path() -> Option<PathBuf> {
    if let Some(path) = std::env::var_os("LOMO_LOCK_FILE") {
        if !path.is_empty() {
            return Some(PathBuf::from(path));
        }
    }
    let runtime = std::env::var_os("XDG_RUNTIME_DIR")?;
    if runtime.is_empty() {
        return None;
    }
    Some(PathBuf::from(runtime).join("lomo").join("lock.json"))
}

fn unix_millis() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_millis() as u64)
        .unwrap_or(0)
}

/// Seed an idle trigger file at daemon startup (never over an existing one): a shell FileView
/// cannot watch a file that does not exist, so without it the first `lock` after a boot would go
/// unseen. `seq` 0 is never a fresh event, so the shell ignores the seed.
pub fn seed_trigger_file() {
    let Some(path) = trigger_path() else { return };
    if path.exists() {
        return;
    }
    if let Err(e) = atomic_write_json(&path, &TriggerEvent { action: "", seq: 0 }) {
        eprintln!("lomo-ctl daemon: could not seed the lock trigger file: {e}");
    }
}

pub fn run() -> Result<()> {
    let path = trigger_path().ok_or_else(|| {
        anyhow::anyhow!("XDG_RUNTIME_DIR is not set and no LOMO_LOCK_FILE given")
    })?;
    write_lock_trigger(&path)
}

fn write_lock_trigger(path: &std::path::Path) -> Result<()> {
    atomic_write_json(
        path,
        &TriggerEvent {
            action: "lock",
            seq: unix_millis(),
        },
    )
}

#[cfg(test)]
mod tests {
    use super::*;
    use tempfile::tempdir;

    #[test]
    fn writes_lock_trigger_json() {
        let dir = tempdir().unwrap();
        let path = dir.path().join("lomo").join("lock.json");
        write_lock_trigger(&path).unwrap();

        let raw = std::fs::read_to_string(&path).unwrap();
        let parsed: serde_json::Value = serde_json::from_str(&raw).unwrap();
        assert_eq!(parsed["action"], "lock");
        assert!(parsed["seq"].as_u64().unwrap_or(0) > 0);
    }
}
