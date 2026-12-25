//! `lomo-ctl brightness`: read and set the display backlight, then broadcast
//! an OSD event to `lomo-shell` via the runtime OSD state file
//! (`$XDG_RUNTIME_DIR/lomo/osd.json`, watched by the shell with FileView).
//!
//! The backlight sysfs file is not writable by the user, so a failed direct
//! write falls back to logind's `Session.SetBrightness` over `busctl` (the
//! same unprivileged mechanism the legacy Dux shell uses). The OSD event is
//! written only after the new value has actually been applied.

use std::io::ErrorKind;
use std::path::PathBuf;

use anyhow::{Context, Result, bail};
use clap::{Args, Subcommand};
use serde::Serialize;

use crate::fsutil::atomic_write_json;

/// OSD event consumed by `lomo-shell` (FileView + JsonAdapter, camelCase keys).
#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct OsdEvent {
    kind: &'static str,
    value: f64,
}

#[derive(Args)]
pub struct BrightnessArgs {
    #[command(subcommand)]
    pub command: BrightnessCommand,
}

#[derive(Subcommand)]
pub enum BrightnessCommand {
    /// Print the current brightness as a percentage of the maximum (0-100).
    Get,
    /// Set brightness to an explicit percentage; 0 is allowed (backlight off).
    Set {
        /// Target percentage of the maximum brightness.
        percent: u32,
    },
    /// Raise brightness by a percentage-step of the maximum.
    Up {
        /// Percentage points of the maximum to add.
        step: u32,
    },
    /// Lower brightness by a percentage-step of the maximum, never below 1.
    Down {
        /// Percentage points of the maximum to subtract.
        step: u32,
    },
}

/// The first usable entry under the backlight sysfs directory.
pub struct Backlight {
    name: String,
    max: u32,
    current: u32,
    brightness_path: PathBuf,
}

impl Backlight {
    /// Current brightness as a rounded percentage of the maximum.
    fn percent(&self) -> u32 {
        (self.current * 100 + self.max / 2) / self.max.max(1)
    }

    /// Raw device value for a percentage-of-maximum target.
    fn raw_for_percent(&self, percent: u32) -> u32 {
        ((percent.min(100) as u64 * self.max as u64 + 50) / 100) as u32
    }
}

/// Backlight sysfs root: `LOMO_BACKLIGHT_DIR` override, then the kernel default.
fn backlight_dir() -> PathBuf {
    std::env::var_os("LOMO_BACKLIGHT_DIR")
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("/sys/class/backlight"))
}

fn read_u32(path: &std::path::Path) -> Result<u32> {
    let raw = std::fs::read_to_string(path)
        .with_context(|| format!("failed to read {}", path.display()))?;
    raw.trim()
        .parse::<u32>()
        .with_context(|| format!("not an integer in {}: {raw:?}" , path.display()))
}

fn open_backlight() -> Result<Backlight> {
    let dir = backlight_dir();
    let entries = std::fs::read_dir(&dir)
        .with_context(|| format!("no backlight devices: cannot read {}", dir.display()))?;

    let mut names: Vec<String> = entries
        .filter_map(|e| e.ok())
        // sysfs device entries are symlinks: follow them before checking
        // that they are directories.
        .filter(|e| std::fs::metadata(e.path()).map(|m| m.is_dir()).unwrap_or(false))
        .map(|e| e.file_name().to_string_lossy().into_owned())
        .filter(|name| {
            dir.join(name).join("max_brightness").is_file()
                && dir.join(name).join("brightness").is_file()
        })
        .collect();
    names.sort();
    let name = names
        .first()
        .ok_or_else(|| anyhow::anyhow!("no backlight devices under {}", dir.display()))?;

    let device = dir.join(name);
    let max = read_u32(&device.join("max_brightness"))?;
    if max == 0 {
        bail!("backlight device {name} reports max_brightness 0");
    }
    let brightness_path = device.join("brightness");
    let current = read_u32(&brightness_path)?;
    Ok(Backlight {
        name: name.clone(),
        max,
        current,
        brightness_path,
    })
}

/// OSD event path: `LOMO_OSD_FILE` override, then `$XDG_RUNTIME_DIR/lomo/osd.json`.
fn osd_path() -> Option<PathBuf> {
    if let Some(v) = std::env::var_os("LOMO_OSD_FILE") {
        if !v.is_empty() {
            return Some(PathBuf::from(v));
        }
    }
    std::env::var_os("XDG_RUNTIME_DIR")
        .filter(|v| !v.is_empty())
        .map(|r| PathBuf::from(r).join("lomo").join("osd.json"))
}

/// `busctl` argv for logind's `Session.SetBrightness` on the system bus.
/// Kept as a pure function so the wire signature (`ssu`) is unit-tested.
fn busctl_argv(name: &str, raw: u32) -> Vec<String> {
    vec![
        "busctl".to_string(),
        "call".to_string(),
        "org.freedesktop.login1".to_string(),
        "/org/freedesktop/login1/session/auto".to_string(),
        "org.freedesktop.login1.Session".to_string(),
        "SetBrightness".to_string(),
        "ssu".to_string(),
        "backlight".to_string(),
        name.to_string(),
        raw.to_string(),
    ]
}

/// Apply a raw device value: direct sysfs write, falling back to logind when
/// the kernel interface refuses the write (it is root-only for users).
fn apply(device: &Backlight, raw: u32) -> Result<()> {
    match std::fs::write(&device.brightness_path, raw.to_string()) {
        Ok(()) => Ok(()),
        Err(e) if e.kind() == ErrorKind::PermissionDenied => set_via_logind(device, raw),
        Err(e) => Err(e).with_context(|| {
            format!("failed to write {}", device.brightness_path.display())
        }),
    }
}

#[allow(clippy::disallowed_methods)] // one-shot step: waits for a short local tool by design
fn set_via_logind(device: &Backlight, raw: u32) -> Result<()> {
    let argv = busctl_argv(&device.name, raw);
    let status = std::process::Command::new(&argv[0])
        .args(&argv[1..])
        .status()
        .context("failed to spawn busctl for the logind SetBrightness fallback")?;
    if !status.success() {
        bail!(
            "busctl logind SetBrightness failed with {status} \
             (is this an active logind session?)"
        );
    }
    Ok(())
}

/// Broadcast the new brightness to `lomo-shell` as an OSD event.
fn broadcast_osd(device: &Backlight, raw: u32) -> Result<()> {
    match osd_path() {
        Some(path) => atomic_write_json(
            &path,
            &OsdEvent {
                kind: "brightness",
                value: raw as f64 / device.max as f64,
            },
        ),
        None => {
            eprintln!("lomo-ctl brightness: XDG_RUNTIME_DIR is not set; skipping the OSD event");
            Ok(())
        }
    }
}

/// Apply a new raw value and, only on success, broadcast the OSD event.
fn change(device: &Backlight, raw: u32) -> Result<()> {
    apply(device, raw)?;
    broadcast_osd(device, raw)
}

/// Best-effort seed of the runtime OSD state file at daemon startup, so
/// `lomo-shell`'s FileView always has a file to watch. The shell only arms
/// its OSD after the first successful load, so this initial content is
/// recorded but never displayed.
pub fn seed_osd_file() {
    let Some(path) = osd_path() else { return };
    if path.exists() {
        return;
    }
    let event = match open_backlight() {
        Ok(d) => OsdEvent {
            kind: "brightness",
            value: d.current as f64 / d.max as f64,
        },
        Err(_) => OsdEvent {
            kind: "",
            value: 0.0,
        },
    };
    if let Err(e) = atomic_write_json(&path, &event) {
        eprintln!("lomo-ctl daemon: could not seed the OSD state file: {e}");
    }
}

/// Current backlight brightness as a percentage (0..=100), or `None` when
/// no backlight hardware is present (e.g. desktop monitors without sysfs).
pub fn current_percent() -> Option<u32> {
    open_backlight().ok().map(|d| d.percent())
}

/// Set backlight brightness directly without broadcasting an OSD event
/// (used by the Control Center slider so dragging it does not pop a
/// redundant OSD on top of the panel). Returns the applied percentage.
pub fn set_percent_quiet(percent: u32) -> Result<u32> {
    let device = open_backlight()?;
    let clamped = percent.min(100);
    let raw = device.raw_for_percent(clamped);
    apply(&device, raw)?;
    Ok(clamped)
}

pub fn run(args: BrightnessArgs) -> Result<()> {
    let device = open_backlight()?;
    match args.command {
        BrightnessCommand::Get => {
            println!("{}", device.percent());
            Ok(())
        }
        BrightnessCommand::Set { percent } => {
            change(&device, device.raw_for_percent(percent))
        }
        BrightnessCommand::Up { step } => {
            let target = device
                .raw_for_percent(device.percent().saturating_add(step));
            change(&device, target.max(device.current).min(device.max))
        }
        BrightnessCommand::Down { step } => {
            let target = device.raw_for_percent(
                device.percent().saturating_sub(step).max(1),
            );
            // Never raise the backlight on a Down press: at or below the
            // floor the current value stays as it is.
            let clamped = if device.current <= target { device.current } else { target };
            change(&device, clamped)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn device(max: u32, current: u32) -> Backlight {
        Backlight {
            name: "testd".to_string(),
            max,
            current,
            brightness_path: PathBuf::from("/nonexistent/brightness"),
        }
    }

    #[test]
    fn percent_rounds_to_nearest_integer() {
        assert_eq!(device(1000, 250).percent(), 25);
        assert_eq!(device(1000, 254).percent(), 25);
        assert_eq!(device(1000, 255).percent(), 26);
        assert_eq!(device(19393, 7248).percent(), 37);
    }

    #[test]
    fn raw_for_percent_rounds_and_clamps() {
        assert_eq!(device(1000, 0).raw_for_percent(50), 500);
        assert_eq!(device(19393, 0).raw_for_percent(25), 4848);
        assert_eq!(device(1000, 0).raw_for_percent(0), 0);
        assert_eq!(device(1000, 0).raw_for_percent(200), 1000);
    }

    #[test]
    fn busctl_argv_uses_the_logind_session_signature() {
        let argv = busctl_argv("intel_backlight", 7248);
        assert_eq!(
            argv,
            vec![
                "busctl",
                "call",
                "org.freedesktop.login1",
                "/org/freedesktop/login1/session/auto",
                "org.freedesktop.login1.Session",
                "SetBrightness",
                "ssu",
                "backlight",
                "intel_backlight",
                "7248",
            ]
        );
        assert_eq!(argv[6], "ssu", "SetBrightness takes exactly (s, s, u)");
    }
}
