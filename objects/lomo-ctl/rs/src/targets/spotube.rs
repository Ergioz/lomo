//! Theme Target: the Spotube theme archive.

use std::path::{Path, PathBuf};

use anyhow::{Result, bail};

use crate::palette::{ModeTokens, Palette};

/// The Spotube theme template, generated once from the hand-tuned legacy
/// `dux` theme with every dynamic color replaced by a `#light_<role>` /
/// `#dark_<role>` marker naming the source palette role.
const TEMPLATE: &str = include_str!("../../assets/spotube-theme.json");

/// Render `~/.local/share/Spotube/themes/lomo/theme.zip` from the palette.
///
/// The Spotube theme carries both polarities (`light` and `dark` adaptive
/// values), so one deterministic regeneration serves either Active Theme
/// polarity; Spotube picks the side by its own brightness setting.
pub fn write(palette: &Palette, data_dir: &Path) -> Result<()> {
    let theme = substitute(TEMPLATE, palette)?;
    let zip = zip_store(&theme);
    let dest = theme_dir(data_dir).join("theme.zip");
    crate::fsutil::atomic_write_bytes(&dest, &zip)
}

/// Where the Spotube theme lands, when Spotube is installed.
pub fn theme_dir(data_dir: &Path) -> PathBuf {
    data_dir.join("Spotube/themes/lomo")
}

/// Replace every template marker with the palette's canonical token values.
fn substitute(template: &str, palette: &Palette) -> Result<String> {
    let mut out = template.to_string();
    for (prefix, tokens) in [("light", &palette.light), ("dark", &palette.dark)] {
        for (role, value) in role_values(tokens) {
            let marker = format!("#{prefix}_{role}");
            out = out.replace(&marker, &value);
        }
    }
    if out.contains("#light_") || out.contains("#dark_") {
        bail!("Spotube theme template contains unsubstituted markers");
    }
    Ok(out)
}

/// Template role -> canonical token. The legacy theme's Matugen roles map
/// onto the canonical schema as follows (surface levels collapse onto
/// `surface` / `surfaceHigh`, `dank2` is the base16 green slot).
fn role_values(t: &ModeTokens) -> Vec<(&'static str, String)> {
    vec![
        ("background", t.bg.clone()),
        ("surface_container", t.surface.clone()),
        ("surface_container_low", t.surface.clone()),
        ("surface_container_high", t.surface_high.clone()),
        ("on_surface", t.fg.clone()),
        ("on_surface_variant", t.fg_muted.clone()),
        ("outline_variant", t.border_muted.clone()),
        ("primary", t.accent.clone()),
        ("on_primary", t.accent_fg.clone()),
        ("error", t.error.clone()),
        ("on_error", t.error_fg.clone()),
        ("dank2", t.ansi[2].clone()),
    ]
}

/// Pack `theme.json` into a stored (uncompressed) ZIP archive, written by
/// hand to keep the crate graph free of a zip dependency.
pub fn zip_store(theme_json: &str) -> Vec<u8> {
    let name = b"theme.json";
    let data = theme_json.as_bytes();
    let crc = crc32(data);

    let mut out = Vec::with_capacity(data.len() + name.len() + 120);
    // Local file header.
    out.extend_from_slice(&[0x50, 0x4b, 0x03, 0x04]);
    out.extend_from_slice(&20u16.to_le_bytes()); // version needed
    out.extend_from_slice(&0u16.to_le_bytes()); // flags
    out.extend_from_slice(&0u16.to_le_bytes()); // method: stored
    out.extend_from_slice(&0u16.to_le_bytes()); // mod time
    out.extend_from_slice(&0u32.to_le_bytes()); // mod date (0 keeps output deterministic)
    out.extend_from_slice(&crc.to_le_bytes());
    out.extend_from_slice(&(data.len() as u32).to_le_bytes());
    out.extend_from_slice(&(data.len() as u32).to_le_bytes());
    out.extend_from_slice(&(name.len() as u16).to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes()); // extra len
    out.extend_from_slice(name);
    let cd_offset = out.len() as u32;
    out.extend_from_slice(data);

    // Central directory entry.
    out.extend_from_slice(&[0x50, 0x4b, 0x01, 0x02]);
    out.extend_from_slice(&20u16.to_le_bytes()); // version made by
    out.extend_from_slice(&20u16.to_le_bytes()); // version needed
    out.extend_from_slice(&0u16.to_le_bytes()); // flags
    out.extend_from_slice(&0u16.to_le_bytes()); // method: stored
    out.extend_from_slice(&0u16.to_le_bytes()); // mod time
    out.extend_from_slice(&0u32.to_le_bytes()); // mod date
    out.extend_from_slice(&crc.to_le_bytes());
    out.extend_from_slice(&(data.len() as u32).to_le_bytes());
    out.extend_from_slice(&(data.len() as u32).to_le_bytes());
    out.extend_from_slice(&(name.len() as u16).to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes()); // extra len
    out.extend_from_slice(&0u16.to_le_bytes()); // comment len
    out.extend_from_slice(&0u16.to_le_bytes()); // disk start
    out.extend_from_slice(&0u16.to_le_bytes()); // internal attrs
    out.extend_from_slice(&0u32.to_le_bytes()); // external attrs
    out.extend_from_slice(&cd_offset.to_le_bytes());
    out.extend_from_slice(name);
    let cd_size = (out.len() as u32) - cd_offset;

    // End of central directory.
    out.extend_from_slice(&[0x50, 0x4b, 0x05, 0x06]);
    out.extend_from_slice(&0u16.to_le_bytes()); // disk
    out.extend_from_slice(&0u16.to_le_bytes()); // cd disk
    out.extend_from_slice(&1u16.to_le_bytes()); // entries on disk
    out.extend_from_slice(&1u16.to_le_bytes()); // total entries
    out.extend_from_slice(&cd_size.to_le_bytes());
    out.extend_from_slice(&cd_offset.to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes()); // comment len
    out
}

/// CRC-32 (IEEE 802.3, reflected), table-driven.
fn crc32(data: &[u8]) -> u32 {
    let mut table = [0u32; 256];
    for (i, entry) in table.iter_mut().enumerate() {
        let mut c = i as u32;
        for _ in 0..8 {
            c = if c & 1 != 0 { 0xedb8_8320 ^ (c >> 1) } else { c >> 1 };
        }
        *entry = c;
    }
    let mut crc = 0xffff_ffffu32;
    for byte in data {
        crc = table[((crc ^ *byte as u32) & 0xff) as usize] ^ (crc >> 8);
    }
    crc ^ 0xffff_ffff
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn crc32_known_vector() {
        assert_eq!(crc32(b"123456789"), 0xcbf4_3926);
    }

    #[test]
    fn zip_is_valid_stored_archive() {
        let zip = zip_store("{}");
        assert_eq!(&zip[..4], &[0x50, 0x4b, 0x03, 0x04]);
        assert_eq!(&zip[zip.len() - 22..zip.len() - 18], &[0x50, 0x4b, 0x05, 0x06]);
        assert!(zip.windows(10).any(|w| w == b"theme.json"));
    }

    #[test]
    fn substitute_replaces_all_markers() {
        let palette = crate::palette::Palette {
            name: "t".into(),
            wallpaper: "/tmp/w.jpg".into(),
            scheme: "tonal-spot".into(),
            source_color_index: 0,
            contrast: 0.0,
            light_scheme: None,
            light_source_color_index: None,
            light_contrast: None,
            dark: test_tokens("#0f1115", "#7aa2f7"),
            light: test_tokens("#f5f7fa", "#2e64d8"),
        };
        let theme = substitute(TEMPLATE, &palette).unwrap();
        assert!(!theme.contains("#light_"));
        assert!(!theme.contains("#dark_"));
        assert!(theme.contains("#7aa2f7"));
        assert!(theme.contains("#2e64d8"));
        serde_json::from_str::<serde_json::Value>(&theme).expect("substituted theme is valid JSON");
    }

    fn test_tokens(bg: &str, accent: &str) -> ModeTokens {
        ModeTokens {
            bg: bg.into(),
            surface: "#161920".into(),
            surface_high: "#1e232d".into(),
            fg: "#e6edf3".into(),
            fg_muted: "#9aa4b2".into(),
            accent: accent.into(),
            accent_fg: "#0f1115".into(),
            secondary: "#bb9af7".into(),
            secondary_fg: "#0f1115".into(),
            border: "#2d3545".into(),
            border_muted: "#1f2532".into(),
            error: "#f7768e".into(),
            error_fg: "#0f1115".into(),
            ansi: vec!["#15161e".to_string(); 16],
        }
    }
}
