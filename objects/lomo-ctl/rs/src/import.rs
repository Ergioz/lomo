//! `lomo-ctl theme import` and the Studio's `themeSave`: run matugen per polarity, write the Palette JSON.

use std::path::{Path, PathBuf};

use anyhow::{Context, Result, bail};
use clap::Args;
use serde::Deserialize;

use crate::paths;
use crate::palette::{Palette, validate_scheme};

#[derive(Args)]
pub struct ImportArgs {
    /// Path to the source wallpaper image.
    pub wallpaper: PathBuf,
    /// Palette name (written as `<name>.json` in the palette directory).
    pub name: String,
    /// Matugen color scheme: content, expressive, fidelity, fruit-salad,
    /// monochrome, neutral, rainbow, tonal-spot or vibrant.
    #[arg(long, default_value = "tonal-spot")]
    pub scheme: String,
    /// Matugen source color candidate index (0..=3).
    #[arg(long, default_value_t = 0)]
    pub source_color_index: u8,
    /// Matugen contrast adjustment (-1.0..=1.0; 0.0 = standard).
    #[arg(long, default_value_t = 0.0, allow_hyphen_values = true)]
    pub contrast: f32,
    /// Palette directory (default: $LOMO_PALETTE_DIR or $LOMO_ROOT/objects/theme/data/palettes).
    #[arg(long, value_name = "DIR")]
    pub dir: Option<PathBuf>,
}

/// `lomo-ctl theme import`: run matugen once per polarity and write the
/// canonical, hand-editable Palette JSON.
pub fn run(args: ImportArgs) -> Result<()> {
    validate_scheme(&args.scheme)?;
    paths::validate_palette_name(&args.name)?;

    if !args.wallpaper.is_file() {
        bail!("wallpaper not found: {}", args.wallpaper.display());
    }
    let wallpaper = std::fs::canonicalize(&args.wallpaper)
        .with_context(|| format!("failed to resolve {}", args.wallpaper.display()))?;

    let dir = paths::palette_dir(args.dir.as_ref())?;
    paths::ensure_dir(&dir)?;

    let scheme_type = format!("scheme-{}", args.scheme);
    eprintln!("Running matugen for `{}` (dark + light)...", args.name);
    let dark = crate::matugen::generate_tokens(
        &wallpaper,
        "dark",
        &scheme_type,
        args.source_color_index,
        args.contrast,
    )?;
    let light = crate::matugen::generate_tokens(
        &wallpaper,
        "light",
        &scheme_type,
        args.source_color_index,
        args.contrast,
    )?;

    let palette = Palette {
        name: args.name.clone(),
        wallpaper: wallpaper.to_string_lossy().into_owned(),
        scheme: args.scheme,
        source_color_index: args.source_color_index,
        contrast: args.contrast,
        light_scheme: None,
        light_source_color_index: None,
        light_contrast: None,
        dark,
        light,
    };

    let path = dir.join(format!("{}.json", args.name));
    crate::fsutil::atomic_write_json(&path, &palette)?;
    eprintln!("Wrote palette {}", path.display());
    Ok(())
}

/// Largest wallpaper file `themeSave` accepts.
const MAX_WALLPAPER_BYTES: u64 = 64 * 1024 * 1024;

/// A `themeSave` request from the Studio panel.
#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct StudioSaveRequest {
    #[serde(default)]
    pub id: Option<String>,
    pub name: String,
    pub wallpaper_path: String,
    pub scheme: String,
    #[serde(default)]
    pub source_color_index: u8,
    #[serde(default)]
    pub contrast: f32,
    #[serde(default)]
    pub light_scheme: Option<String>,
    #[serde(default)]
    pub light_source_color_index: Option<u8>,
    #[serde(default)]
    pub light_contrast: Option<f32>,
}

/// Whether `head` starts like a supported wallpaper image format.
fn looks_like_image(head: &[u8]) -> bool {
    head.starts_with(&[0xFF, 0xD8, 0xFF])
        || head.starts_with(b"\x89PNG\r\n\x1a\n")
        || head.starts_with(b"BM")
        || (head.len() >= 12 && &head[0..4] == b"RIFF" && &head[8..12] == b"WEBP")
        || (head.len() >= 12 && &head[4..8] == b"ftyp")
}

/// Reject anything that is not a plausible image before it is copied into
/// the managed asset store: regular file, image extension, bounded size and
/// recognised magic bytes.
fn validate_wallpaper_file(path: &Path) -> Result<()> {
    use std::io::Read;

    let ext_ok = path
        .extension()
        .and_then(|e| e.to_str())
        .map(|e| e.to_ascii_lowercase())
        .is_some_and(|e| matches!(e.as_str(), "jpg" | "jpeg" | "png" | "webp" | "avif" | "bmp"));
    if !ext_ok {
        bail!("not a supported wallpaper image: {}", path.display());
    }
    let meta = std::fs::metadata(path)
        .with_context(|| format!("failed to read {}", path.display()))?;
    if !meta.is_file() {
        bail!("wallpaper is not a regular file: {}", path.display());
    }
    if meta.len() == 0 || meta.len() > MAX_WALLPAPER_BYTES {
        bail!("wallpaper has an unsupported size: {}", path.display());
    }
    let mut head = [0u8; 12];
    let n = std::fs::File::open(path)
        .and_then(|mut f| f.read(&mut head))
        .with_context(|| format!("failed to read {}", path.display()))?;
    if !looks_like_image(&head[..n]) {
        bail!("file content is not a recognised image: {}", path.display());
    }
    Ok(())
}

/// Removes a freshly copied wallpaper asset again unless disarmed, so a failed
/// save does not leave an orphan in the asset store.
struct AssetCleanup(Option<PathBuf>);

impl AssetCleanup {
    fn disarm(&mut self) {
        self.0 = None;
    }
}

impl Drop for AssetCleanup {
    fn drop(&mut self) {
        if let Some(path) = self.0.take() {
            let _ = std::fs::remove_file(path);
        }
    }
}

/// Persist a theme configuration from the Studio panel: validates the named
/// wallpaper, copies external wallpaper files into the managed wallpaper
/// asset store if needed, runs Matugen for both polarities, and writes
/// `<id>.json`. A copied asset is removed again when a later step fails.
pub fn save_studio_palette(req: &StudioSaveRequest, dir_override: Option<&PathBuf>) -> Result<String> {
    validate_scheme(&req.scheme)?;
    let eff_light_scheme = req.light_scheme.as_deref().unwrap_or(&req.scheme);
    validate_scheme(eff_light_scheme)?;
    let eff_light_idx = req.light_source_color_index.unwrap_or(req.source_color_index);
    let eff_light_contrast = req.light_contrast.unwrap_or(req.contrast);

    let wallpaper_src = Path::new(&req.wallpaper_path);
    if !wallpaper_src.is_file() {
        bail!("wallpaper not found: {}", wallpaper_src.display());
    }
    let canonical_src = std::fs::canonicalize(wallpaper_src)
        .with_context(|| format!("failed to resolve {}", wallpaper_src.display()))?;
    validate_wallpaper_file(&canonical_src)?;

    let dir = paths::palette_dir(dir_override)?;
    paths::ensure_dir(&dir)?;

    let id = match req.id.as_deref() {
        Some(id) if !id.trim().is_empty() => {
            paths::validate_palette_name(id)?;
            id.to_string()
        }
        _ => {
            let base = paths::slugify_palette_id(&req.name);
            let mut candidate = base.clone();
            let mut suffix = 2u32;
            while dir.join(format!("{candidate}.json")).exists() {
                candidate = format!("{base}-{suffix}");
                suffix += 1;
            }
            candidate
        }
    };

    // Copy external wallpapers into `~/.local/share/lomo/wallpapers/` so saved
    // themes own their asset even if the original file is moved or deleted.
    let (final_wallpaper, created) = maybe_store_wallpaper_asset(&canonical_src, &id)?;
    let mut cleanup = AssetCleanup(created.then(|| final_wallpaper.clone()));

    let dark_scheme_type = format!("scheme-{}", req.scheme);
    let light_scheme_type = format!("scheme-{eff_light_scheme}");
    let dark = crate::matugen::generate_tokens(
        &final_wallpaper,
        "dark",
        &dark_scheme_type,
        req.source_color_index,
        req.contrast,
    )?;
    let light = crate::matugen::generate_tokens(
        &final_wallpaper,
        "light",
        &light_scheme_type,
        eff_light_idx,
        eff_light_contrast,
    )?;

    let clean_name = req.name.trim();
    let palette = Palette {
        name: if clean_name.is_empty() {
            id.clone()
        } else {
            clean_name.to_string()
        },
        wallpaper: final_wallpaper.to_string_lossy().into_owned(),
        scheme: req.scheme.clone(),
        source_color_index: req.source_color_index,
        contrast: req.contrast.clamp(-1.0, 1.0),
        light_scheme: Some(eff_light_scheme.to_string()),
        light_source_color_index: Some(eff_light_idx),
        light_contrast: Some(eff_light_contrast.clamp(-1.0, 1.0)),
        dark,
        light,
    };

    let path = dir.join(format!("{id}.json"));
    crate::fsutil::atomic_write_json(&path, &palette)?;
    cleanup.disarm();
    Ok(id)
}

/// Returns the stored asset path and whether this call created the file
/// (as opposed to reusing an existing one, which must never be cleaned up).
fn maybe_store_wallpaper_asset(src: &Path, id: &str) -> Result<(PathBuf, bool)> {
    let assets_dir = paths::wallpaper_assets_dir()?;
    if src.starts_with(&assets_dir) {
        return Ok((src.to_path_buf(), false));
    }
    // Keep built-in repo wallpapers in place so they stay cleanly tracked.
    if let Ok(root) = paths::repo_root() {
        let repo_wallpapers = root
            .join("home")
            .join("assets")
            .join("wallpapers");
        if src.starts_with(&repo_wallpapers) {
            return Ok((src.to_path_buf(), false));
        }
    }
    paths::ensure_dir(&assets_dir)?;
    let ext = src
        .extension()
        .and_then(|e| e.to_str())
        .filter(|e| !e.is_empty())
        .unwrap_or("jpg");
    let dest = assets_dir.join(format!("{id}.{ext}"));
    if dest == src {
        return Ok((dest, false));
    }
    let existed = dest.exists();
    std::fs::copy(src, &dest).with_context(|| {
        format!(
            "failed to copy wallpaper asset {} -> {}",
            src.display(),
            dest.display()
        )
    })?;
    Ok((dest, !existed))
}

/// Load and validate a Palette file.
pub fn load_palette(path: &Path) -> Result<Palette> {
    let raw = std::fs::read_to_string(path)
        .with_context(|| format!("failed to read palette {}", path.display()))?;
    let palette: Palette =
        serde_json::from_str(&raw).with_context(|| format!("invalid palette {}", path.display()))?;
    palette.dark.validate().context(format!(
        "invalid `dark` tokens in palette {}",
        path.display()
    ))?;
    palette.light.validate().context(format!(
        "invalid `light` tokens in palette {}",
        path.display()
    ))?;
    Ok(palette)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn wallpaper_validation_checks_extension_size_and_magic() {
        let dir = tempfile::tempdir().unwrap();
        let png = dir.path().join("ok.png");
        std::fs::write(&png, b"\x89PNG\r\n\x1a\nrest").unwrap();
        assert!(validate_wallpaper_file(&png).is_ok());

        let fake = dir.path().join("fake.png");
        std::fs::write(&fake, b"#!/bin/sh\necho hi\n").unwrap();
        assert!(validate_wallpaper_file(&fake).is_err());

        let wrong_ext = dir.path().join("notes.txt");
        std::fs::write(&wrong_ext, b"\x89PNG\r\n\x1a\n").unwrap();
        assert!(validate_wallpaper_file(&wrong_ext).is_err());

        let empty = dir.path().join("empty.jpg");
        std::fs::write(&empty, b"").unwrap();
        assert!(validate_wallpaper_file(&empty).is_err());
        assert!(validate_wallpaper_file(dir.path()).is_err());
    }

    #[test]
    fn asset_cleanup_removes_unless_disarmed() {
        let dir = tempfile::tempdir().unwrap();
        let a = dir.path().join("a");
        let b = dir.path().join("b");
        std::fs::write(&a, b"x").unwrap();
        std::fs::write(&b, b"x").unwrap();
        drop(AssetCleanup(Some(a.clone())));
        let mut guard = AssetCleanup(Some(b.clone()));
        guard.disarm();
        drop(guard);
        assert!(!a.exists());
        assert!(b.exists());
    }
}
