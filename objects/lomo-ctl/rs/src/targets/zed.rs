//! Theme Target: the Zed theme family (Lomo Dark and Light).

use serde_json::{Value, json};

use super::alpha;
use crate::palette::{ModeTokens, Palette};

/// Render the Zed theme family (`zed/themes/lomo.json`).
///
/// One family file exposing both palette polarities as `Lomo Dark` and
/// `Lomo Light`, so Zed follows the Active Theme by picking the matching
/// appearance; the file is human-editable like the palette itself.
pub fn theme(palette: &Palette) -> String {
    let family = json!({
        "$schema": "https://zed.dev/schema/themes/v0.2.0.json",
        "name": format!("Lomo ({})", palette.name),
        "author": "lomo-ctl",
        "themes": [
            zed_theme("Lomo Dark", "dark", &palette.dark),
            zed_theme("Lomo Light", "light", &palette.light),
        ],
    });
    serde_json::to_string_pretty(&family).expect("Zed family always serializes") + "\n"
}

fn zed_theme(name: &str, appearance: &str, t: &ModeTokens) -> Value {
    json!({
        "name": name,
        "appearance": appearance,
        "style": {
            "background": t.bg,
            "background.appearance": "opaque",
            "text": t.fg,
            "text.muted": t.fg_muted,
            "text.disabled": alpha(&t.fg, "60"),
            "text.accent": t.accent,
            "border": t.border,
            "border.variant": t.border_muted,
            "border.focused": t.accent,
            "border.selected": t.accent,
            "border.transparent": null,
            "border.disabled": alpha(&t.border_muted, "60"),
            "surface.background": t.surface,
            "elevated_surface.background": t.surface_high,
            "element.background": t.surface,
            "element.hover": t.surface_high,
            "element.active": t.surface_high,
            "element.selected": alpha(&t.accent, "26"),
            "element.disabled": t.surface_high,
            "ghost_element.background": null,
            "ghost_element.hover": alpha(&t.surface, "80"),
            "ghost_element.active": t.surface_high,
            "ghost_element.selected": alpha(&t.accent, "26"),
            "ghost_element.disabled": alpha(&t.surface_high, "60"),
            "panel.background": t.surface,
            "title_bar.background": t.bg,
            "title_bar.inactive_background": t.bg,
            "toolbar.background": t.surface,
            "status_bar.background": t.surface,
            "activity_bar.background": t.bg,
            "editors.background": t.bg,
            "editors.foreground": t.fg,
            "editors.gutter.background": t.bg,
            "line_number": t.fg_muted,
            "line_active_number": t.fg,
            "line_highlight": t.surface,
            "terminal.background": t.bg,
            "terminal.foreground": t.fg,
            "terminal.bright_foreground": t.fg,
            "terminal.dim_foreground": t.fg_muted,
            "terminal.ansi": t.ansi,
            "syntax": {
                "comment": t.fg_muted,
                "punctuation": t.fg,
                "string": t.ansi[2],
                "constant": t.ansi[3],
                "keyword": t.ansi[5],
                "function": t.ansi[4],
                "type": t.ansi[13],
                "variable": t.fg,
                "label": t.ansi[1],
                "tag": t.ansi[1],
                "special": t.ansi[6],
                "constructor": t.accent,
            },
            "players": (0..8).map(|i| {
                let color = t
                    .ansi
                    .get(8 + i)
                    .unwrap_or(&t.accent)
                    .clone();
                json!({
                    "cursor": color,
                    "selection": alpha(&color, "40"),
                    "background": color,
                })
            }).collect::<Vec<_>>(),
        },
    })
}
