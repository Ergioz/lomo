//! The text and icon sizes shared by every themed surface, read from `objects/theme/data/metrics.json`.
//!
//! One file sets the sizes of the notch (`objects/uikit/qml/NotchMetrics.qml` reads it and repaints live), of the
//! terminal (`font-size` in the generated Ghostty theme) and of Obsidian (`--n-text-*` / `--n-icon-*` in its
//! snippet), so a change there is general. The file is linked at `~/.config/lomo/metrics.json`
//! (`objects/session/nix/module.nix`); a missing or broken file falls back to the built-in sizes, which equal the shipped
//! file (a test keeps them equal).

use std::path::{Path, PathBuf};

use serde::Deserialize;

/// Text roles in px: the panel title, row / button / tab text, a secondary line, details and section labels,
/// and text fields.
#[derive(Debug, Clone, PartialEq, Deserialize)]
#[serde(default)]
pub struct Text {
    pub title: u32,
    pub body: u32,
    pub caption: u32,
    pub micro: u32,
    pub field: u32,
}

/// Icon roles in px: header buttons, header tabs, tiles / rows / fields, buttons, segments, pills, icon bar.
#[derive(Debug, Clone, PartialEq, Deserialize)]
#[serde(default)]
pub struct Icon {
    pub large: u32,
    pub tab: u32,
    pub medium: u32,
    pub button: u32,
    pub small: u32,
    pub tiny: u32,
    pub bar: u32,
    #[serde(rename = "barActive")]
    pub bar_active: u32,
}

/// Obsidian-only tuning: its chrome reads small at the shared sizes, so `textBoost` px are added to every text role
/// in its snippet (the notch and the terminal keep the shared numbers).
#[derive(Debug, Clone, PartialEq, Deserialize)]
#[serde(default)]
pub struct ObsidianTuning {
    #[serde(rename = "textBoost")]
    pub text_boost: u32,
}

/// The terminal's font size in points (Ghostty's unit).
#[derive(Debug, Clone, PartialEq, Deserialize)]
#[serde(default)]
pub struct Terminal {
    #[serde(rename = "fontSize")]
    pub font_size: u32,
}

#[derive(Debug, Clone, PartialEq, Default, Deserialize)]
#[serde(default)]
pub struct Metrics {
    pub text: Text,
    pub icon: Icon,
    pub terminal: Terminal,
    pub obsidian: ObsidianTuning,
}

impl Default for Text {
    fn default() -> Self {
        Self { title: 14, body: 11, caption: 10, micro: 9, field: 12 }
    }
}

impl Default for Icon {
    fn default() -> Self {
        Self { large: 16, tab: 15, medium: 14, button: 13, small: 12, tiny: 11, bar: 18, bar_active: 20 }
    }
}

impl Default for ObsidianTuning {
    fn default() -> Self {
        Self { text_boost: 2 }
    }
}

impl Default for Terminal {
    fn default() -> Self {
        Self { font_size: 12 }
    }
}

/// The sizes in force: `$LOMO_METRICS_FILE`, else `<config>/lomo/metrics.json`. A missing file is the normal
/// state of a fresh machine; a malformed one is reported and ignored, never fatal.
pub fn load(config_dir: &Path) -> Metrics {
    let path = std::env::var_os("LOMO_METRICS_FILE")
        .map(PathBuf::from)
        .unwrap_or_else(|| config_dir.join("lomo/metrics.json"));
    let Ok(raw) = std::fs::read_to_string(&path) else {
        return Metrics::default();
    };
    match serde_json::from_str(&raw) {
        Ok(metrics) => metrics,
        Err(e) => {
            eprintln!("warning: ignoring malformed {}: {e}; using the built-in sizes", path.display());
            Metrics::default()
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn built_in_sizes_equal_the_shipped_file() {
        // The shell's defaults (`NotchMetrics.qml`) and these must equal `objects/theme/data/metrics.json`.
        let shipped: Metrics =
            serde_json::from_str(include_str!("../../../theme/data/metrics.json")).unwrap();
        assert_eq!(shipped, Metrics::default());
    }

    #[test]
    fn the_qml_singleton_defaults_equal_the_shipped_file() {
        let qml = include_str!("../../../uikit/qml/NotchMetrics.qml");
        let m = Metrics::default();
        for (name, value) in [
            ("title", m.text.title),
            ("body", m.text.body),
            ("caption", m.text.caption),
            ("micro", m.text.micro),
            ("field", m.text.field),
            ("large", m.icon.large),
            ("tab", m.icon.tab),
            ("medium", m.icon.medium),
            ("button", m.icon.button),
            ("small", m.icon.small),
            ("tiny", m.icon.tiny),
            ("bar", m.icon.bar),
            ("barActive", m.icon.bar_active),
        ] {
            assert!(
                qml.contains(&format!("property int {name}: {value}\n")),
                "NotchMetrics.qml default for {name} is not {value}"
            );
        }
    }

    #[test]
    fn a_partial_file_keeps_the_other_defaults() {
        let m: Metrics = serde_json::from_str(r#"{ "text": { "body": 13 }, "terminal": {} }"#).unwrap();
        assert_eq!(m.text.body, 13);
        assert_eq!(m.text.title, Text::default().title);
        assert_eq!(m.icon, Icon::default());
    }
}
