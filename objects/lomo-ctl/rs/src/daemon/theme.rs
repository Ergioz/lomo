//! Theme, display-state and brightness request handlers.

use std::os::unix::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::Stdio;
use std::time::Duration;

use anyhow::{Context, Result, bail};
use serde::{Deserialize, Serialize};

use super::Ctx;
use crate::apply::{PaletteSummary, list_palettes};
use crate::import::StudioSaveRequest;
use crate::paths;
use crate::proc_util::run_with_timeout;

/// A file dialog stays open until the person answers; cap it anyway.
const PICKER_TIMEOUT: Duration = Duration::from_secs(300);

/// `themeList` reply body: one summary per parseable palette, in id order.
#[derive(Serialize)]
struct ThemeListBody {
    palettes: Vec<PaletteSummary>,
}

/// `themeActionResult` reply body (`themeSave` / `themeDelete`).
#[derive(Serialize)]
struct ThemeActionBody {
    ok: bool,
    id: String,
    error: String,
}

/// `themePickedFiles` reply body (`themePickFiles` / `themePickFolder`).
#[derive(Serialize)]
struct PickedFilesBody {
    paths: Vec<String>,
    error: String,
}

/// `brightness` reply body: current backlight state for the Control Center.
#[derive(Serialize)]
struct BrightnessBody {
    available: bool,
    percent: u32,
}

/// Persisted Night Mode + Auto Schedule + Paper Filter display preferences
/// stored in `~/.cache/theme/display.json`.
#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub(super) struct DisplayState {
    #[serde(default)]
    night_mode: bool,
    #[serde(default = "default_kelvin")]
    kelvin: u32,
    #[serde(default = "default_gamma")]
    gamma: f32,
    #[serde(default)]
    schedule_auto: bool,
    #[serde(default = "default_start_time")]
    start_time: String,
    #[serde(default = "default_end_time")]
    end_time: String,
    #[serde(default)]
    paper_mode: bool,
    #[serde(default = "default_paper_style")]
    paper_style: String,
    #[serde(default = "default_paper_strength")]
    paper_strength: f32,
}

fn default_kelvin() -> u32 { 3800 }
fn default_gamma() -> f32 { 0.92 }
fn default_start_time() -> String { "18:30".to_string() }
fn default_end_time() -> String { "07:00".to_string() }
fn default_paper_style() -> String { "warm".to_string() }
fn default_paper_strength() -> f32 { 0.65 }

impl Default for DisplayState {
    fn default() -> Self {
        Self {
            night_mode: false,
            kelvin: default_kelvin(),
            gamma: default_gamma(),
            schedule_auto: false,
            start_time: default_start_time(),
            end_time: default_end_time(),
            paper_mode: false,
            paper_style: default_paper_style(),
            paper_strength: default_paper_strength(),
        }
    }
}

fn send_theme_list(ctx: &Ctx) {
    let palettes = list_palettes(None).unwrap_or_else(|e| {
        eprintln!("lomo-ctl daemon: theme list failed: {e}");
        Vec::new()
    });
    ctx.send("themeList", &ThemeListBody { palettes });
}

pub(super) fn list(ctx: &Ctx) {
    send_theme_list(ctx);
}

pub(super) fn apply(palette: &str, mode: &str) {
    if let Err(e) = apply_theme_detached(palette, mode) {
        eprintln!("lomo-ctl daemon: theme apply of `{palette}` failed: {e}");
    }
}

pub(super) fn save(ctx: &Ctx, req: StudioSaveRequest, mode: String) {
    ctx.spawn(move |ctx| match crate::import::save_studio_palette(&req, None) {
        Ok(saved_id) => {
            eprintln!("lomo-ctl daemon: themeSave wrote palette `{saved_id}`");
            let apply_err = apply_theme_detached(&saved_id, &mode).err();
            send_theme_list(ctx);
            ctx.send(
                "themeActionResult",
                &ThemeActionBody {
                    ok: apply_err.is_none(),
                    id: saved_id,
                    error: apply_err.map(|e| e.to_string()).unwrap_or_default(),
                },
            );
        }
        Err(e) => {
            eprintln!("lomo-ctl daemon: themeSave failed: {e}");
            ctx.send(
                "themeActionResult",
                &ThemeActionBody {
                    ok: false,
                    id: req.id.unwrap_or_default(),
                    error: e.to_string(),
                },
            );
        }
    });
}

pub(super) fn delete(ctx: &Ctx, id: String) {
    let res = delete_palette(&id);
    match &res {
        Ok(()) => eprintln!("lomo-ctl daemon: themeDelete removed palette `{id}`"),
        Err(e) => eprintln!("lomo-ctl daemon: themeDelete `{id}` failed: {e}"),
    }
    send_theme_list(ctx);
    let (ok, error) = match res {
        Ok(()) => (true, String::new()),
        Err(e) => (false, e.to_string()),
    };
    ctx.send("themeActionResult", &ThemeActionBody { ok, id, error });
}

pub(super) fn pick_files(ctx: &Ctx) {
    ctx.spawn(|ctx| send_picked(ctx, pick_wallpaper_files()));
}

pub(super) fn pick_folder(ctx: &Ctx) {
    ctx.spawn(|ctx| send_picked(ctx, pick_wallpaper_folder()));
}

fn send_picked(ctx: &Ctx, picked: Result<Vec<String>>) {
    let (paths, error) = match picked {
        Ok(p) => (p, String::new()),
        Err(e) => (Vec::new(), e.to_string()),
    };
    ctx.send("themePickedFiles", &PickedFilesBody { paths, error });
}

pub(super) fn display_get(ctx: &Ctx) {
    ctx.send("displayState", &load_display_state());
}

pub(super) fn display_set(state: &DisplayState) {
    // Slider drags send a stream of updates: log only the on/off switches, so the
    // journal answers "who turned Paper on?" without drowning in kelvin steps.
    let before = load_display_state();
    if before.night_mode != state.night_mode
        || before.paper_mode != state.paper_mode
        || before.schedule_auto != state.schedule_auto
    {
        eprintln!(
            "lomo-ctl daemon: displayStateSet night {}→{} paper {}→{} schedule {}→{}",
            before.night_mode,
            state.night_mode,
            before.paper_mode,
            state.paper_mode,
            before.schedule_auto,
            state.schedule_auto
        );
    }
    if let Err(e) = save_display_state(state) {
        eprintln!("lomo-ctl daemon: displayStateSet failed: {e}");
    }
}

pub(super) fn brightness_get(ctx: &Ctx) {
    let current = crate::brightness::current_percent();
    ctx.send(
        "brightness",
        &BrightnessBody {
            available: current.is_some(),
            percent: current.unwrap_or(0),
        },
    );
}

pub(super) fn brightness_set(ctx: &Ctx, percent: u32) {
    match crate::brightness::set_percent_quiet(percent) {
        Ok(applied) => ctx.send(
            "brightness",
            &BrightnessBody {
                available: true,
                percent: applied,
            },
        ),
        Err(e) => eprintln!("lomo-ctl daemon: brightness set failed: {e}"),
    }
}

/// Spawn `lomo-ctl theme apply` detached (own process group, stdin and
/// stdout dropped, stderr inherited so apply errors reach the daemon's
/// journal). The full render pass runs outside the daemon loop and
/// `lomo-shell` repaints when the apply writes the Active Theme file.
fn apply_theme_detached(palette: &str, mode: &str) -> Result<()> {
    if mode != "dark" && mode != "light" {
        bail!("unknown mode `{mode}`; expected dark or light");
    }
    let exe = std::env::current_exe().context("failed to resolve the lomo-ctl executable")?;
    let mut child = std::process::Command::new(exe)
        .args(["theme", "apply", palette, mode])
        .process_group(0)
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::inherit())
        .spawn()
        .with_context(|| format!("failed to spawn theme apply for `{palette}` ({mode})"))?;
    // Reap the child asynchronously so repeated applies never accumulate zombies.
    std::thread::spawn(move || {
        let _ = child.wait();
    });
    Ok(())
}

fn delete_palette(id: &str) -> Result<()> {
    paths::validate_palette_name(id)?;
    let palettes = list_palettes(None)?;
    if palettes.len() <= 1 {
        bail!("cannot delete the last remaining palette");
    }
    let dir = paths::palette_dir(None)?;
    let path = dir.join(format!("{id}.json"));
    if !path.is_file() {
        bail!("palette `{id}` not found");
    }
    std::fs::remove_file(&path)
        .with_context(|| format!("failed to remove {}", path.display()))?;
    Ok(())
}

fn is_image_path(path: &Path) -> bool {
    matches!(
        path.extension()
            .and_then(|e| e.to_str())
            .map(|e| e.to_ascii_lowercase())
            .as_deref(),
        Some("jpg" | "jpeg" | "png" | "webp" | "avif" | "bmp")
    )
}

fn pick_wallpaper_files() -> Result<Vec<String>> {
    let output = run_with_timeout(
        std::process::Command::new("zenity").args([
            "--file-selection",
            "--multiple",
            "--separator=\n",
            "--title=Select Wallpaper",
            "--file-filter=Images | *.jpg *.jpeg *.png *.webp *.avif *.bmp",
        ]),
        PICKER_TIMEOUT,
    )
    .context("zenity not available for file selection")?;
    if !output.status.success() {
        return Ok(Vec::new());
    }
    let stdout = String::from_utf8_lossy(&output.stdout);
    let paths = stdout
        .lines()
        .map(str::trim)
        .filter(|l| !l.is_empty() && Path::new(l).is_file())
        .map(ToOwned::to_owned)
        .collect();
    Ok(paths)
}

fn pick_wallpaper_folder() -> Result<Vec<String>> {
    let output = run_with_timeout(
        std::process::Command::new("zenity").args([
            "--file-selection",
            "--directory",
            "--title=Select Wallpaper Folder",
        ]),
        PICKER_TIMEOUT,
    )
    .context("zenity not available for folder selection")?;
    if !output.status.success() {
        return Ok(Vec::new());
    }
    let folder = String::from_utf8_lossy(&output.stdout).trim().to_string();
    if folder.is_empty() {
        return Ok(Vec::new());
    }
    let mut paths: Vec<String> = std::fs::read_dir(&folder)
        .with_context(|| format!("failed to read folder `{folder}`"))?
        .flatten()
        .map(|e| e.path())
        .filter(|p| p.is_file() && is_image_path(p))
        .map(|p| p.to_string_lossy().into_owned())
        .collect();
    paths.sort();
    Ok(paths)
}

fn display_state_path() -> Result<PathBuf> {
    Ok(paths::cache_dir()?.join("theme").join("display.json"))
}

fn load_display_state() -> DisplayState {
    let Ok(path) = display_state_path() else {
        return DisplayState::default();
    };
    let Ok(raw) = std::fs::read_to_string(&path) else {
        return DisplayState::default();
    };
    serde_json::from_str(&raw).unwrap_or_default()
}

/// Night Mode starts every boot from the same state: off, or armed when Auto Schedule is on (the
/// shell then decides from the clock whether the window is open). Preferences (kelvin, gamma,
/// schedule, Paper) are kept. A daemon restart within the same boot (a `switch`) leaves the
/// state alone: it only resets when the saved file predates the boot.
pub(super) fn reset_night_mode_after_boot() {
    let Ok(path) = display_state_path() else { return };
    let Some(saved_at) = std::fs::metadata(&path).ok().and_then(|m| m.modified().ok()) else {
        return;
    };
    let Some(uptime) = std::fs::read_to_string("/proc/uptime")
        .ok()
        .and_then(|s| s.split_whitespace().next().and_then(|v| v.parse::<f64>().ok()))
    else {
        return;
    };
    let booted_at = std::time::SystemTime::now() - Duration::from_secs_f64(uptime);
    if saved_at >= booted_at {
        return;
    }
    let mut state = load_display_state();
    let wanted = state.schedule_auto;
    if state.night_mode != wanted {
        state.night_mode = wanted;
        if let Err(e) = save_display_state(&state) {
            eprintln!("lomo-ctl daemon: night mode boot reset failed: {e}");
        }
    }
}

fn save_display_state(state: &DisplayState) -> Result<()> {
    let path = display_state_path()?;
    if let Some(parent) = path.parent() {
        paths::ensure_dir(parent)?;
    }
    crate::fsutil::atomic_write_json(&path, state)
}
