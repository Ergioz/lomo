//! XDG config, cache and data directories, and the managed wallpaper directory.

use std::path::PathBuf;

use anyhow::{Context, Result, anyhow, bail};

pub fn home() -> Result<PathBuf> {
    std::env::var_os("HOME")
        .map(PathBuf::from)
        .filter(|h| !h.as_os_str().is_empty())
        .ok_or_else(|| anyhow!("HOME is not set"))
}

/// The repo checkout: `$LOMO_ROOT` (exported by Home Manager from the one value in
/// `flake.nix`), else `~/lomo` for a session started before the switch.
pub fn repo_root() -> Result<PathBuf> {
    if let Some(v) = std::env::var_os("LOMO_ROOT") {
        if !v.is_empty() {
            return Ok(PathBuf::from(v));
        }
    }
    Ok(home()?.join("lomo"))
}

/// XDG base directory with the usual `$HOME` fallback.
fn xdg_dir(var: &str, default: &str) -> Result<PathBuf> {
    match std::env::var_os(var) {
        Some(v) if !v.is_empty() => Ok(PathBuf::from(v)),
        _ => Ok(home()?.join(default)),
    }
}

pub fn config_dir() -> Result<PathBuf> {
    xdg_dir("XDG_CONFIG_HOME", ".config")
}

pub fn cache_dir() -> Result<PathBuf> {
    xdg_dir("XDG_CACHE_HOME", ".cache")
}

pub fn data_dir() -> Result<PathBuf> {
    xdg_dir("XDG_DATA_HOME", ".local/share")
}

/// Managed directory where user-imported wallpaper assets are copied so saved
/// theme configurations remain self-contained even if the original file moves.
pub fn wallpaper_assets_dir() -> Result<PathBuf> {
    Ok(data_dir()?.join("lomo").join("wallpapers"))
}

/// Convert a human-readable theme name into a safe palette file stem.
pub fn slugify_palette_id(name: &str) -> String {
    let mut out = String::new();
    let mut prev_dash = false;
    for ch in name.trim().chars() {
        if ch.is_ascii_alphanumeric() {
            out.push(ch.to_ascii_lowercase());
            prev_dash = false;
        } else if (ch == '-' || ch == '_' || ch.is_whitespace()) && !out.is_empty() && !prev_dash {
            out.push('-');
            prev_dash = true;
        }
    }
    let trimmed = out.trim_matches('-').to_string();
    if trimmed.is_empty() {
        "custom-theme".to_string()
    } else {
        trimmed
    }
}

/// Resolve the palette directory: explicit flag, then `LOMO_PALETTE_DIR`,
/// then the repo checkout default (`$LOMO_ROOT/objects/theme/data/palettes`).
pub fn palette_dir(flag: Option<&PathBuf>) -> Result<PathBuf> {
    if let Some(dir) = flag {
        return Ok(dir.clone());
    }
    if let Some(v) = std::env::var_os("LOMO_PALETTE_DIR") {
        if !v.is_empty() {
            return Ok(PathBuf::from(v));
        }
    }
    Ok(repo_root()?.join("objects").join("theme").join("data").join("palettes"))
}

/// Validate a palette name: a single path component, safe as a file stem.
pub fn validate_palette_name(name: &str) -> Result<()> {
    if name.is_empty() {
        bail!("palette name must not be empty");
    }
    let ok = name
        .chars()
        .all(|c| c.is_ascii_alphanumeric() || c == '-' || c == '_' || c == '.');
    if !ok || name.starts_with('.') {
        bail!(
            "invalid palette name `{name}`: use letters, digits, `-`, `_` and `.` only"
        );
    }
    Ok(())
}

pub fn ensure_dir(path: &std::path::Path) -> Result<()> {
    if path.exists() {
        if !path.is_dir() {
            return Err(anyhow!("{} exists and is not a directory", path.display()))
                .with_context(|| format!("cannot use {}", path.display()));
        }
        return Ok(());
    }
    std::fs::create_dir_all(path)
        .with_context(|| format!("failed to create directory {}", path.display()))
}
