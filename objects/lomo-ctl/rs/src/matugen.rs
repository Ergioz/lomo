//! Runs matugen in dry-run JSON mode and parses its colour output.

use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::process::Command;

use anyhow::{Context, Result, anyhow, bail};
use serde::Deserialize;

use crate::palette::{BASE16_KEYS, ModeTokens, ROLE_MAP};

/// One matugen `--old-json-output` color entry: per-mode variants.
#[derive(Debug, Deserialize)]
struct ModeVariant {
    dark: Option<String>,
    #[serde(default)]
    light: Option<String>,
    default: Option<String>,
}

#[derive(Debug, Deserialize)]
struct MatugenOutput {
    #[serde(default)]
    colors: HashMap<String, ModeVariant>,
    #[serde(default)]
    base16: HashMap<String, ModeVariant>,
}

impl MatugenOutput {
    fn pick(&self, table: &HashMap<String, ModeVariant>, role: &str, mode: &str) -> Result<String> {
        let variant = table
            .get(role)
            .ok_or_else(|| anyhow!("matugen output is missing the `{role}` role"))?;
        let raw = match mode {
            "dark" => variant.dark.as_deref().or(variant.default.as_deref()),
            "light" => variant.light.as_deref().or(variant.default.as_deref()),
            _ => bail!("unknown mode `{mode}`"),
        };
        let raw = raw.ok_or_else(|| anyhow!("matugen output has no `{role}` value for mode `{mode}`"))?;
        crate::palette::normalize_hex(raw)
    }

    /// Map a matugen dry-run payload into the canonical Palette tokens.
    fn tokens(&self, mode: &str) -> Result<ModeTokens> {
        let mut tokens = ModeTokens {
            bg: String::new(),
            surface: String::new(),
            surface_high: String::new(),
            fg: String::new(),
            fg_muted: String::new(),
            accent: String::new(),
            accent_fg: String::new(),
            secondary: String::new(),
            secondary_fg: String::new(),
            border: String::new(),
            border_muted: String::new(),
            error: String::new(),
            error_fg: String::new(),
            ansi: Vec::with_capacity(16),
        };
        for (role, token) in ROLE_MAP {
            let value = self.pick(&self.colors, role, mode)?;
            match *token {
                "bg" => tokens.bg = value,
                "surface" => tokens.surface = value,
                "surfaceHigh" => tokens.surface_high = value,
                "fg" => tokens.fg = value,
                "fgMuted" => tokens.fg_muted = value,
                "accent" => tokens.accent = value,
                "accentFg" => tokens.accent_fg = value,
                "secondary" => tokens.secondary = value,
                "secondaryFg" => tokens.secondary_fg = value,
                "border" => tokens.border = value,
                "borderMuted" => tokens.border_muted = value,
                "error" => tokens.error = value,
                "errorFg" => tokens.error_fg = value,
                other => bail!("unmapped token `{other}`"),
            }
        }
        for key in BASE16_KEYS {
            tokens.ansi.push(self.pick(&self.base16, key, mode)?);
        }
        Ok(tokens)
    }
}

/// Write the throwaway matugen config dry runs need (matugen refuses to
/// deserialize the user's template config, and without `-c` it reads it).
fn write_dry_run_config() -> Result<PathBuf> {
    let path = std::env::temp_dir().join(format!(
        "lomo-ctl-matugen-{}-{}.toml",
        std::process::id(),
        std::time::SystemTime::now()
            .duration_since(std::time::UNIX_EPOCH)
            .map(|d| d.as_nanos())
            .unwrap_or(0),
    ));
    std::fs::write(&path, "[config]\n\n[templates]\n")
        .with_context(|| format!("failed to write {}", path.display()))?;
    Ok(path)
}

/// Run matugen once in dry-run JSON mode for one polarity.
///
/// `--source-color-index 0` works around matugen 4.0.x failing image
/// source extraction ("IO error: not a terminal") when the dominant-color
/// path is left implicit; `--old-json-output` keeps the stable
/// `colors.<role>.{dark,light}` payload shape.
#[allow(clippy::disallowed_methods)] // one-shot step: waits for a short local tool by design
fn run_once(
    image: &Path,
    mode: &str,
    scheme_type: &str,
    source_color_index: u8,
    contrast: f32,
) -> Result<MatugenOutput> {
    let config = write_dry_run_config()?;
    let clamped_contrast = contrast.clamp(-1.0, 1.0);
    let contrast_arg = format!("--contrast={clamped_contrast:.2}");
    let idx_arg = source_color_index.to_string();
    let result = Command::new("matugen")
        .arg("image")
        .arg(image)
        .args(["-m", mode])
        .args(["-t", scheme_type])
        .arg("-c")
        .arg(&config)
        .args(["--json", "hex", "--dry-run", "--old-json-output"])
        .arg("--source-color-index")
        .arg(&idx_arg)
        .arg(&contrast_arg)
        .output();
    let _ = std::fs::remove_file(&config);

    let output = result.map_err(|e| {
        if e.kind() == std::io::ErrorKind::NotFound {
            anyhow!("`matugen` not found in PATH: `lomo-ctl theme import` requires matugen")
        } else {
            anyhow!("failed to run matugen: {e}")
        }
    })?;
    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr);
        bail!("matugen {mode} dry-run failed: {}", stderr.trim());
    }

    // Some matugen builds print a warning line ahead of the JSON payload;
    // the payload always opens with '{'.
    let stdout = String::from_utf8_lossy(&output.stdout);
    let json = match stdout.find('{') {
        Some(idx) => &stdout[idx..],
        None => bail!("matugen {mode} dry-run printed no JSON output"),
    };
    serde_json::from_str(json).with_context(|| format!("failed to parse matugen {mode} output"))
}

/// Generate the canonical tokens for one polarity from a wallpaper.
pub fn generate_tokens(
    image: &Path,
    mode: &str,
    scheme_type: &str,
    source_color_index: u8,
    contrast: f32,
) -> Result<ModeTokens> {
    let output = run_once(image, mode, scheme_type, source_color_index, contrast)?;
    let tokens = output.tokens(mode)?;
    tokens.validate()?;
    Ok(tokens)
}
