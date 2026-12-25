//! `lomo-ctl theme apply`: render every enabled Theme Target in one pass, the Active Theme JSON last.

use std::path::PathBuf;

use anyhow::{Context, Result, bail};
use clap::Args;
use serde::Serialize;

use crate::fsutil;
use crate::gate;
use crate::import::load_palette;
use crate::palette::{ActiveTheme, ModeTokens, Palette};
use crate::paths;
use crate::targets;

#[derive(clap::ValueEnum, Clone, Copy, Debug)]
pub enum Mode {
    Dark,
    Light,
}

impl Mode {
    pub(crate) fn as_str(&self) -> &'static str {
        match self {
            Mode::Dark => "dark",
            Mode::Light => "light",
        }
    }
}

#[derive(Args)]
pub struct ApplyArgs {
    /// Palette name (without `.json`) or path to a palette file.
    pub palette: String,
    /// Active polarity.
    pub mode: Mode,
    /// Palette directory (default: $LOMO_PALETTE_DIR or $LOMO_ROOT/objects/theme/data/palettes).
    #[arg(long, value_name = "DIR")]
    pub dir: Option<PathBuf>,
    /// Skip targeted live reloads (dconf color-scheme, Ghostty SIGUSR2).
    #[arg(long)]
    pub skip_reloads: bool,
}

/// `lomo-ctl theme apply`: render all enabled Theme Targets in one pass and
/// persist the Active Theme JSON last, so `lomo-shell` repaints only after
/// every target is on disk.
pub fn run(args: ApplyArgs) -> Result<()> {
    let mode = args.mode.as_str();
    let palette_path = resolve_palette(&args.palette, args.dir.as_ref())?;
    let palette = load_palette(&palette_path)?;
    let tokens = match args.mode {
        Mode::Dark => &palette.dark,
        Mode::Light => &palette.light,
    };

    let wallpaper_path = resolve_wallpaper(&palette, &palette_path)?;
    let active = ActiveTheme {
        name: palette.name.clone(),
        palette_id: palette_path
            .file_stem()
            .map(|s| s.to_string_lossy().into_owned())
            .unwrap_or_default(),
        scheme: palette.scheme.clone(),
        source_color_index: palette.source_color_index,
        contrast: palette.contrast,
        mode: mode.to_string(),
        wallpaper: wallpaper_path
            .file_name()
            .map(|n| n.to_string_lossy().into_owned())
            .unwrap_or_default(),
        wallpaper_path: wallpaper_path.to_string_lossy().into_owned(),
        tokens: tokens.clone(),
    };

    let config = paths::config_dir()?;
    // The text and icon sizes the notch, the terminal and Obsidian share (`objects/theme/data/metrics.json`).
    let metrics = crate::metrics::load(&config);
    let cache = paths::cache_dir()?;
    let data = paths::data_dir()?;
    let current = cache.join("theme").join("current.json");

    // Render everything in memory, then land the whole pass in one atomic
    // multi-rename. `current.json` comes last in the list so `lomo-shell`
    // repaints only after every target is on disk.
    let gtk_css = targets::gtk_css(&active);
    let mut files = vec![
        (config.join("niri/lomo/colors.kdl"), targets::niri_kdl(tokens, matches!(args.mode, Mode::Light))),
        (config.join("gtk-3.0/lomo/colors.css"), gtk_css.clone()),
        (config.join("gtk-4.0/lomo/colors.css"), gtk_css),
        (config.join("ghostty/themes/lomo"), targets::ghostty::theme_with_font(tokens, matches!(args.mode, Mode::Light), metrics.terminal.font_size)),
        (config.join("fish/conf.d/lomo-colors.fish"), targets::fish::colors(tokens)),
        (current.clone(), serde_json::to_string_pretty(&active).context("failed to serialize the Active Theme")? + "\n"),
    ];

    // Configured-app targets render only when the app is present on this
    // host; a missing app is a clean skip, never an error.
    if config.join("zed").is_dir() {
        files.push((config.join("zed/themes/lomo.json"), targets::zed::theme(&palette)));
    }
    if let Some(chrome) = targets::librewolf::profile_chrome(&paths::home()?) {
        files.push((chrome.join("lomo-colors.css"), targets::librewolf::chrome_css(&palette, &metrics)));
    }
    if config.join("obsidian").is_dir() {
        let css = targets::obsidian::css(&palette, args.mode, &metrics)?;
        for snippets in targets::obsidian::snippet_targets(&config)? {
            files.push((snippets.join("lomo-colors.css"), css.clone()));
        }
    }
    if config.join("qt6ct").is_dir() {
        files.push((config.join("qt6ct/colors/lomo.conf"), targets::qt6::scheme_conf(tokens)));
    }

    fsutil::atomic_write_all(&files)
        .context("failed to render the Theme Targets")?;

    if !args.skip_reloads {
        reload_dconf(args.mode);
        reload_ghostty();
    }

    // Hash-gated expensive targets: the `Lomo-Material` icon theme and the
    // Spotube theme regenerate only when polarity, accent hex, parent base, or
    // template set version change.
    let gate_key = format!("{mode}:{}", tokens.accent);
    let gate_path = cache.join("theme/gate.json");
    let mut gate = gate::Gate::load(&gate_path);
    if let Some(parent) = targets::icons::detect_parent(args.mode) {
        let icons_key = format!("{gate_key}:{parent}:v{}", targets::icons::THEME_VERSION);
        if gate.is_current("icons", &icons_key) {
            eprintln!("Lomo-Material icons unchanged ({icons_key}); skipping icon regeneration");
        } else if targets::icons::regenerate(tokens, args.mode, &data)?.is_some() {
            gate.set("icons", &icons_key);
        } else {
            gate.unset("icons");
        }
    } else {
        gate.unset("icons");
    }
    if gate.is_current("spotube", &gate_key) {
        eprintln!("Spotube accent unchanged ({gate_key}); skipping theme regeneration");
    } else if data.join("Spotube").is_dir() {
        targets::spotube::write(&palette, &data)?;
        gate.set("spotube", &gate_key);
    } else {
        gate.unset("spotube");
    }
    gate.save(&gate_path)?;

    eprintln!(
        "Applied `{}` ({mode}); active theme: {}",
        active.name, current.display()
    );
    Ok(())
}

/// Accept a bare palette name (looked up in the palette directory) or a
/// path to a palette file.
fn resolve_palette(palette: &str, dir: Option<&PathBuf>) -> Result<PathBuf> {
    if palette.contains('/') {
        let path = PathBuf::from(palette);
        if !path.is_file() {
            bail!("palette file not found: {}", path.display());
        }
        return Ok(path);
    }
    let dir = paths::palette_dir(dir)?;
    let path = dir.join(format!("{palette}.json"));
    if !path.is_file() {
        bail!(
            "palette `{palette}` not found in {}",
            dir.display()
        );
    }
    Ok(path)
}

/// A palette path with a leading `~/` or `$LOMO_ROOT/` expanded, so a palette can name a wallpaper
/// without the user's home directory in it. Anything else is returned as written.
fn expand_palette_path(raw: &str) -> String {
    if let (Some(rest), Some(home)) = (raw.strip_prefix("~/"), std::env::var_os("HOME")) {
        return format!("{}/{rest}", home.to_string_lossy());
    }
    if let (Some(rest), Some(root)) = (raw.strip_prefix("$LOMO_ROOT/"), std::env::var_os("LOMO_ROOT")) {
        return format!("{}/{rest}", root.to_string_lossy());
    }
    raw.to_string()
}

/// Resolve the palette wallpaper to an existing absolute path. Palettes
/// are hand-editable, so a moved or missing wallpaper is a plain error.
fn resolve_wallpaper(palette: &Palette, palette_path: &std::path::Path) -> Result<PathBuf> {
    let raw = PathBuf::from(expand_palette_path(&palette.wallpaper));
    let candidate = if raw.is_absolute() {
        raw.clone()
    } else {
        palette_path
            .parent()
            .unwrap_or(std::path::Path::new("."))
            .join(raw)
    };
    if !candidate.is_file() {
        bail!(
            "wallpaper `{}` (palette `{}`) does not exist; edit the palette's `wallpaper` field",
            candidate.display(),
            palette.name
        );
    }
    // Absolute but with links unresolved: Home Manager links the wallpapers into the store, and the link is what stays.
    std::path::absolute(&candidate)
        .with_context(|| format!("failed to resolve {}", candidate.display()))
}

/// GVariant text for the `color-scheme` enum: one pair of single quotes and no
/// inner quotes (`'prefer-dark'`). Inner double quotes make dconf store a string
/// that is not a valid enum value, so every app silently falls back to `default`.
fn color_scheme_value(mode: Mode) -> String {
    let scheme = match mode {
        Mode::Dark => "prefer-dark",
        Mode::Light => "prefer-light",
    };
    format!("'{scheme}'")
}

/// GVariant text for the GTK3 `gtk-theme` key: `adw-gtk3-dark` in dark mode,
/// `adw-gtk3` in light mode, so GTK3 apps (Thunar, FileChooser) follow polarity.
fn gtk_theme_value(mode: Mode) -> String {
    let theme = match mode {
        Mode::Dark => "adw-gtk3-dark",
        Mode::Light => "adw-gtk3",
    };
    format!("'{theme}'")
}

/// Update the GTK/libadwaita color-scheme and GTK3 theme preferences. Never fatal:
/// hosts without dconf or without a DBus session keep a fully successful apply.
#[allow(clippy::disallowed_methods)] // one-shot step: waits for a short local tool by design
fn reload_dconf(mode: Mode) {
    let pairs = [
        ("/org/gnome/desktop/interface/color-scheme", color_scheme_value(mode)),
        ("/org/gnome/desktop/interface/gtk-theme", gtk_theme_value(mode)),
    ];
    for (key, value) in pairs {
        match std::process::Command::new("dconf")
            .args(["write", key])
            .arg(&value)
            .status()
        {
            Ok(status) if status.success() => {}
            Ok(status) => eprintln!(
                "warning: dconf update for {key} failed (exit {}); continuing",
                status.code().unwrap_or(-1)
            ),
            Err(e) => {
                eprintln!("warning: dconf not available ({e}); continuing");
                break;
            }
        }
    }
}

/// Signal running Ghostty processes to reload their config (SIGUSR2).
/// Never fatal: zero running instances is the normal headless case.
#[allow(clippy::disallowed_methods)] // one-shot step: waits for a short local tool by design
fn reload_ghostty() {
    let pids = ghostty_pids();
    if pids.is_empty() {
        return;
    }
    let mut reloaded = 0usize;
    for pid in pids {
        if std::process::Command::new("kill")
            .arg("-USR2")
            .arg(pid.to_string())
            .status()
            .map(|s| s.success())
            .unwrap_or(false)
        {
            reloaded += 1;
        }
    }
    eprintln!("Reloaded config in {reloaded} Ghostty process(es)");
}

/// PIDs of this user's Ghostty processes, found by scanning /proc.
fn ghostty_pids() -> Vec<u32> {
    let self_pid = std::process::id();
    let mut pids = Vec::new();
    let Ok(entries) = std::fs::read_dir("/proc") else {
        return pids;
    };
    for entry in entries.flatten() {
        let name = entry.file_name();
        let name = name.to_string_lossy();
        let Some(pid) = name.parse::<u32>().ok() else {
            continue;
        };
        if pid == self_pid {
            continue;
        }
        let Ok(comm) = std::fs::read_to_string(entry.path().join("comm")) else {
            continue;
        };
        if is_ghostty_comm(comm.trim()) {
            pids.push(pid);
        }
    }
    pids
}

/// Whether a `/proc/<pid>/comm` value is a Ghostty process. Under Nix the
/// binary is `.ghostty-wrapped`, which the kernel truncates to 15 characters.
fn is_ghostty_comm(comm: &str) -> bool {
    comm == "ghostty" || comm.starts_with(".ghostty-wrapp")
}

#[cfg(test)]
mod ghostty_tests {
    use super::is_ghostty_comm;

    #[test]
    fn matches_plain_and_nix_wrapped_names() {
        assert!(is_ghostty_comm("ghostty"));
        assert!(is_ghostty_comm(".ghostty-wrappe"));
        assert!(!is_ghostty_comm("fish"));
        assert!(!is_ghostty_comm("ghostty-helper"));
    }
}

#[cfg(test)]
mod palette_path_tests {
    use super::expand_palette_path;

    #[test]
    fn home_prefix_is_expanded_and_other_paths_are_kept() {
        let home = std::env::var("HOME").expect("HOME is set in the test environment");
        assert_eq!(expand_palette_path("~/lomo/w.jpg"), format!("{home}/lomo/w.jpg"));
        assert_eq!(expand_palette_path("/abs/w.jpg"), "/abs/w.jpg");
        assert_eq!(expand_palette_path("rel/w.jpg"), "rel/w.jpg");
        assert_eq!(expand_palette_path("~other/w.jpg"), "~other/w.jpg");
    }
}

#[cfg(test)]
mod color_scheme_tests {
    use super::{color_scheme_value, Mode};

    #[test]
    fn color_scheme_is_a_plain_gvariant_string() {
        assert_eq!(color_scheme_value(Mode::Dark), "'prefer-dark'");
        assert_eq!(color_scheme_value(Mode::Light), "'prefer-light'");
        assert_eq!(super::gtk_theme_value(Mode::Dark), "'adw-gtk3-dark'");
        assert_eq!(super::gtk_theme_value(Mode::Light), "'adw-gtk3'");
    }
}

// ---------------------------------------------------------------------------
// `lomo-ctl theme list`: palette summaries for the Theme Switcher
// ---------------------------------------------------------------------------

/// Preview swatch of one polarity, flattened into QML-safe camelCase keys.
/// `colors` holds the theme's characteristic hues (UI accent + secondary plus
/// the six chromatic ANSI accents `ansi[1..7]`), omitting neutral dark/light
/// surface ramps.
#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
pub struct Swatch {
    pub bg: String,
    pub accent: String,
    pub secondary: String,
    pub colors: Vec<String>,
}

impl Swatch {
    fn of(tokens: &ModeTokens) -> Self {
        let mut colors = Vec::with_capacity(8);
        colors.push(tokens.accent.clone());
        colors.push(tokens.secondary.clone());
        for hex in tokens.ansi.iter().skip(1).take(6) {
            colors.push(hex.clone());
        }
        Swatch {
            bg: tokens.bg.clone(),
            accent: tokens.accent.clone(),
            secondary: tokens.secondary.clone(),
            colors,
        }
    }
}

/// One palette as shown by the Theme Switcher: metadata plus per-polarity
/// swatches, flattened into QML-safe camelCase keys.
#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PaletteSummary {
    /// Palette file stem: the id `theme apply` accepts.
    pub id: String,
    pub name: String,
    pub scheme: String,
    pub source_color_index: u8,
    pub contrast: f32,
    pub light_scheme: String,
    pub light_source_color_index: u8,
    pub light_contrast: f32,
    /// Resolved absolute wallpaper path; empty when the palette's wallpaper
    /// has gone missing (the switcher still shows the swatches).
    pub wallpaper_path: String,
    pub dark: Swatch,
    pub light: Swatch,
}

/// Load every parseable palette in the directory, sorted by id. Unparseable
/// files are skipped with a warning: palettes are hand-editable, so a
/// mid-edit file must never break the switcher.
pub fn list_palettes(dir: Option<&PathBuf>) -> Result<Vec<PaletteSummary>> {
    let dir = paths::palette_dir(dir)?;
    let mut paths: Vec<PathBuf> = std::fs::read_dir(&dir)
        .with_context(|| format!("failed to read palette directory {}", dir.display()))?
        .flatten()
        .map(|entry| entry.path())
        .filter(|path| path.extension().and_then(|e| e.to_str()) == Some("json"))
        .collect();
    paths.sort();

    let mut palettes = Vec::new();
    for path in paths {
        let Some(id) = path.file_stem().map(|s| s.to_string_lossy().into_owned()) else {
            continue;
        };
        match load_palette(&path) {
            Ok(palette) => palettes.push(PaletteSummary {
                id,
                name: palette.name.clone(),
                scheme: palette.scheme.clone(),
                source_color_index: palette.source_color_index,
                contrast: palette.contrast,
                light_scheme: palette
                    .light_scheme
                    .clone()
                    .unwrap_or_else(|| palette.scheme.clone()),
                light_source_color_index: palette
                    .light_source_color_index
                    .unwrap_or(palette.source_color_index),
                light_contrast: palette.light_contrast.unwrap_or(palette.contrast),
                wallpaper_path: resolve_wallpaper(&palette, &path)
                    .map(|p| p.to_string_lossy().into_owned())
                    .unwrap_or_default(),
                dark: Swatch::of(&palette.dark),
                light: Swatch::of(&palette.light),
            }),
            Err(e) => eprintln!(
                "lomo-ctl theme list: skipping unparseable {}: {e}",
                path.display()
            ),
        }
    }
    Ok(palettes)
}

#[derive(Args)]
pub struct ListArgs {
    /// Palette directory (default: $LOMO_PALETTE_DIR or $LOMO_ROOT/objects/theme/data/palettes).
    #[arg(long, value_name = "DIR")]
    pub dir: Option<PathBuf>,
}

/// `lomo-ctl theme list`: one compact JSON array on stdout (NDJSON-friendly).
pub fn run_list(args: ListArgs) -> Result<()> {
    let palettes = list_palettes(args.dir.as_ref())?;
    println!(
        "{}",
        serde_json::to_string(&palettes).context("failed to serialize the palette list")?
    );
    Ok(())
}

// ---------------------------------------------------------------------------
// `lomo-ctl theme switcher` trigger
// ---------------------------------------------------------------------------

/// Switcher trigger consumed by `lomo-shell` (FileView + JsonAdapter), same
/// shape as the launcher trigger: `seq` (unix millis) makes every toggle a
/// content change, so two toggles in a row both fire the change handlers.
#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct SwitcherEvent {
    action: &'static str,
    seq: u64,
}

/// Trigger file path: `LOMO_THEME_SWITCHER_FILE` override, then
/// `$XDG_RUNTIME_DIR/lomo/theme-switcher.json`.
fn switcher_trigger_path() -> Option<PathBuf> {
    if let Some(path) = std::env::var_os("LOMO_THEME_SWITCHER_FILE") {
        if !path.is_empty() {
            return Some(PathBuf::from(path));
        }
    }
    let runtime = std::env::var_os("XDG_RUNTIME_DIR")?;
    if runtime.is_empty() {
        return None;
    }
    Some(PathBuf::from(runtime).join("lomo").join("theme-switcher.json"))
}

/// `lomo-ctl theme switcher`: toggle the Theme & Wallpaper Switcher popout
/// via the runtime trigger file, for a compositor keybind.
pub fn run_switcher() -> Result<()> {
    let path = switcher_trigger_path().ok_or_else(|| {
        anyhow::anyhow!("XDG_RUNTIME_DIR is not set and no LOMO_THEME_SWITCHER_FILE given")
    })?;
    fsutil::atomic_write_json(
        &path,
        &SwitcherEvent {
            action: "toggle",
            seq: unix_millis(),
        },
    )
}

fn unix_millis() -> u64 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_millis() as u64)
        .unwrap_or(0)
}

// ---------------------------------------------------------------------------
// Active Theme state seeding
// ---------------------------------------------------------------------------

/// The fallback token set mirrored from `lomo-shell`'s JsonAdapter defaults,
/// used to seed the Active Theme state file before any theme was ever applied.
fn fallback_tokens() -> ModeTokens {
    ModeTokens {
        bg: "#0f1115".into(),
        surface: "#161920".into(),
        surface_high: "#1e232d".into(),
        fg: "#e6edf3".into(),
        fg_muted: "#9aa4b2".into(),
        accent: "#7aa2f7".into(),
        accent_fg: "#0f1115".into(),
        secondary: "#bb9af7".into(),
        secondary_fg: "#0f1115".into(),
        border: "#2d3545".into(),
        border_muted: "#1f2532".into(),
        error: "#f7768e".into(),
        error_fg: "#0f1115".into(),
        ansi: [
            "#15161e", "#f7768e", "#c0caf5", "#ff9e64", "#db4b4b", "#bb9af7", "#7dcfff",
            "#a9b1d6", "#414868", "#ff7a93", "#9ece6a", "#e0af68", "#7aa2f7", "#bb9af7",
            "#89ddff", "#c0caf5",
        ]
        .into_iter()
        .map(String::from)
        .collect(),
    }
}

/// Best-effort seed of the Active Theme state file at daemon startup, so
/// `lomo-shell`'s FileView always has a file to watch: a FileView cannot
/// watch a file that does not exist yet, so without a seed the very first
/// `theme apply` on a fresh machine would never repaint the shell. Never
/// overwrites a real Active Theme.
pub fn seed_current_file() {
    let Ok(cache) = paths::cache_dir() else {
        eprintln!("lomo-ctl daemon: could not resolve the cache dir; theme seeding skipped");
        return;
    };
    let path = cache.join("theme").join("current.json");
    if path.exists() {
        return;
    }
    let fallback = ActiveTheme {
        name: String::new(),
        palette_id: String::new(),
        scheme: "tonal-spot".into(),
        source_color_index: 0,
        contrast: 0.0,
        mode: "dark".into(),
        wallpaper: String::new(),
        wallpaper_path: String::new(),
        tokens: fallback_tokens(),
    };
    if let Err(e) = fsutil::atomic_write_json(&path, &fallback) {
        eprintln!("lomo-ctl daemon: could not seed the Active Theme file: {e}");
    }
}
