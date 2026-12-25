//! `lomo-ctl notch`: open or toggle a `lomo-shell` Dynamic Island notch panel
//! (and optional tab index) via the runtime trigger file
//! (`$XDG_RUNTIME_DIR/lomo/notch-debug.json`).

use std::path::PathBuf;
use std::time::{SystemTime, UNIX_EPOCH};

use anyhow::Result;
use clap::Args;
use serde::Serialize;

use crate::fsutil::atomic_write_json;

#[derive(Args)]
pub struct NotchArgs {
    /// Target panel owner: `clock`, `media`, `theme`, `battery`, or `none` (close).
    pub panel: String,
    /// Optional tab index inside the panel (e.g. `0` Control, `1` Monitor, `2` Power).
    pub tab: Option<i32>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct NotchTriggerEvent {
    panel: String,
    tab: i32,
    toggle: bool,
    seq: u64,
}

fn trigger_path() -> Option<PathBuf> {
    if let Some(path) = std::env::var_os("LOMO_NOTCH_DEBUG_FILE") {
        if !path.is_empty() {
            return Some(PathBuf::from(path));
        }
    }
    let runtime = std::env::var_os("XDG_RUNTIME_DIR")?;
    if runtime.is_empty() {
        return None;
    }
    Some(PathBuf::from(runtime).join("lomo").join("notch-debug.json"))
}

fn unix_nanos() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_nanos() as u64)
        .unwrap_or(0)
}

/// Seed an idle trigger file at daemon startup (never over an existing one): a shell FileView
/// cannot watch a file that does not exist, so without it the first `notch` call after a boot
/// would go unseen. `seq` 0 is never a fresh event, so the shell ignores the seed.
pub fn seed_trigger_file() {
    let Some(path) = trigger_path() else { return };
    if path.exists() {
        return;
    }
    let idle = NotchTriggerEvent {
        panel: String::new(),
        tab: -1,
        toggle: false,
        seq: 0,
    };
    if let Err(e) = atomic_write_json(&path, &idle) {
        eprintln!("lomo-ctl daemon: could not seed the notch trigger file: {e}");
    }
}

pub fn run(args: NotchArgs) -> Result<()> {
    let path = trigger_path().ok_or_else(|| {
        anyhow::anyhow!("XDG_RUNTIME_DIR is not set and no LOMO_NOTCH_DEBUG_FILE given")
    })?;
    atomic_write_json(
        &path,
        &NotchTriggerEvent {
            panel: args.panel,
            tab: args.tab.unwrap_or(-1),
            toggle: true,
            seq: unix_nanos(),
        },
    )
}
