//! Theme Target helper: the notch's colour levels and shared sizes as `--n-*` CSS custom properties.
//!
//! Obsidian is dressed in the same structure as the notch (window body, blocks, cards, wells, controls), so
//! any app themed this way writes the same variables from here: one place decides the tones, and a test pins them to the terminal.

use super::color::{hex, mix, notch_surface_rgb, rgb, Rgb};
use super::ghostty::{clamp, lift, CARD_TONE};
use crate::metrics::Metrics;
use crate::palette::ModeTokens;

/// The window's colour tokens for one polarity as `(name, value)` pairs. Shared by CSS
/// custom properties (`notch_vars`, `--n-<name>`) and GTK named colours (`gtk_define_colors`,
/// `@define-color n_<name>`), so Obsidian, LibreWolf, GTK 3/4 and Thunar never drift.
///
/// The text and accent colours use the `NotchTheme.qml` formulas (`liftForBlack`,
/// `clampForLight`). The surfaces start from the window body (the notch surface one `CARD_TONE`
/// toward the foreground, matching the terminal) and every level is a flat tone of that body,
/// so no block ever has the colour of the notch.
pub fn notch_palette(t: &ModeTokens, light: bool) -> [(&'static str, String); 21] {
    let fg = if light { clamp(rgb(&t.fg), 0.16) } else { lift(rgb(&t.fg), 0.90) };
    let notch = notch_surface_rgb(t, light);
    let accent = if light { clamp(rgb(&t.accent), 0.44) } else { lift(rgb(&t.accent), 0.58) };
    let secondary = if light { clamp(rgb(&t.secondary), 0.46) } else { lift(rgb(&t.secondary), 0.58) };
    let danger = if light { clamp(rgb(&t.error), 0.48) } else { lift(rgb(&t.error), 0.66) };
    let white = (1.0, 1.0, 1.0);
    let window = mix(notch, fg, CARD_TONE);

    // Raised levels move toward the foreground in dark and toward white in light; wells sink the other way.
    let raise_to = if light { white } else { fg };
    let sink_to = if light { fg } else { notch };
    let pick = |dark: f32, lit: f32| if light { lit } else { dark };
    let block = mix(window, raise_to, pick(0.06, 0.55));
    let card = mix(window, raise_to, pick(0.12, 0.85));
    // A well sits in a block, one step under it (never near the notch's black).
    let well = mix(block, sink_to, pick(0.22, 0.07));
    // Hover and selection are tones of whatever they sit on.
    let on = |base: Rgb| {
        (
            mix(base, fg, pick(0.07, 0.05)),
            mix(base, accent, pick(0.16, 0.14)),
        )
    };
    let (block_hover, block_accent) = on(block);
    let (card_hover, card_accent) = on(card);
    let (well_hover, well_accent) = on(well);
    let muted = if light { rgba(fg, 0.56) } else { hex(lift(rgb(&t.fg_muted), 0.62)) };
    [
        ("window", hex(window)),
        ("block", hex(block)),
        ("block-hover", hex(block_hover)),
        ("block-accent", hex(block_accent)),
        ("card", hex(card)),
        ("card-hover", hex(card_hover)),
        ("card-accent", hex(card_accent)),
        ("well", hex(well)),
        ("well-hover", hex(well_hover)),
        ("well-accent", hex(well_accent)),
        ("track", hex(mix(block, fg, pick(0.18, 0.11)))),
        ("fg", hex(fg)),
        ("muted", muted),
        ("accent", hex(accent)),
        ("accent-fg", if light { "#ffffff".into() } else { "#000000".into() }),
        ("secondary", hex(secondary)),
        ("danger", hex(danger)),
        ("border", rgba(fg, pick(0.16, 0.12))),
        ("border-muted", rgba(fg, pick(0.24, 0.18))),
        ("icon-well", rgba(fg, pick(0.12, 0.075))),
        ("knob", "#ffffff".into()),
    ]
}

/// The window's colour tokens for one polarity, emitted as `--n-*` CSS custom properties.
pub fn notch_vars(t: &ModeTokens, light: bool) -> String {
    notch_palette(t, light)
        .iter()
        .map(|(name, value)| format!("  --n-{name}: {value};"))
        .collect::<Vec<_>>()
        .join("\n")
}

/// The same Notch UI Kit tokens emitted as GTK `@define-color n_<name> <value>;` rules
/// (hyphens converted to underscores for GTK CSS identifiers).
pub fn gtk_define_colors(t: &ModeTokens, light: bool) -> String {
    notch_palette(t, light)
        .iter()
        .map(|(name, value)| format!("@define-color n_{} {value};", name.replace('-', "_")))
        .collect::<Vec<_>>()
        .join("\n")
}

/// The shared text and icon sizes (`objects/theme/data/metrics.json`) as `--n-text-*` and `--n-icon-*` custom properties,
/// the numbers `NotchMetrics.qml` gives the notch, text plus Obsidian's own `textBoost`.
pub fn metric_vars(m: &Metrics, text_boost: u32) -> String {
    let b = text_boost;
    let rows = [
        ("text-title", m.text.title + b),
        ("text-body", m.text.body + b),
        ("text-caption", m.text.caption + b),
        ("text-micro", m.text.micro + b),
        ("text-field", m.text.field + b),
        ("icon-large", m.icon.large),
        ("icon-tab", m.icon.tab),
        ("icon-medium", m.icon.medium),
        ("icon-button", m.icon.button),
        ("icon-small", m.icon.small),
        ("icon-tiny", m.icon.tiny),
        ("icon-bar", m.icon.bar),
        ("icon-bar-active", m.icon.bar_active),
    ];
    rows.iter().map(|(name, px)| format!("  --n-{name}: {px}px;")).collect::<Vec<_>>().join("\n")
}

/// `rgba(r, g, b, a)` for an opaque colour and an alpha.
fn rgba((r, g, b): Rgb, alpha: f32) -> String {
    let byte = |v: f32| (v.clamp(0.0, 1.0) * 255.0).round() as u8;
    format!("rgba({}, {}, {}, {alpha})", byte(r), byte(g), byte(b))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn tokens() -> ModeTokens {
        ModeTokens {
            bg: "#1a110e".into(),
            surface: "#271d1a".into(),
            surface_high: "#322824".into(),
            fg: "#f1dfd9".into(),
            fg_muted: "#d8c2bb".into(),
            accent: "#ffb59b".into(),
            accent_fg: "#55200a".into(),
            secondary: "#e7beaf".into(),
            secondary_fg: "#442a21".into(),
            border: "#a08d86".into(),
            border_muted: "#53433e".into(),
            error: "#ffb4ab".into(),
            error_fg: "#690005".into(),
            ansi: (0..16).map(|i| format!("#{0:02x}{0:02x}{0:02x}", 16 * i + 8)).collect(),
        }
    }

    fn token(css: &str, name: &str) -> String {
        let key = format!("--n-{name}: ");
        let line = css.lines().find(|l| l.trim_start().starts_with(&key)).expect(name);
        line.trim().trim_start_matches(&key).trim_end_matches(';').to_string()
    }

    #[test]
    fn window_body_is_the_terminal_background_in_both_polarities() {
        // The kit says the window body and the terminal share one number: keep them equal.
        for light in [false, true] {
            let t = tokens();
            let css = notch_vars(&t, light);
            let ghostty = super::super::ghostty::theme(&t, light);
            let bg = ghostty
                .lines()
                .find_map(|l| l.strip_prefix("background = "))
                .expect("ghostty background");
            assert_eq!(token(&css, "window"), bg, "light={light}");
        }
    }

    #[test]
    fn no_level_has_the_notch_colour_and_each_is_its_own_tone() {
        for light in [false, true] {
            let t = tokens();
            let css = notch_vars(&t, light);
            let notch = hex(notch_surface_rgb(&t, light));
            let levels = [
                "window", "block", "block-hover", "block-accent", "card", "card-hover", "card-accent", "well",
                "well-hover", "well-accent",
            ];
            let tones: Vec<_> = levels.iter().map(|n| token(&css, n)).collect();
            // The notch and the ring are this colour: a block of it would read as part of the notch.
            assert!(tones.iter().all(|c| *c != notch), "light={light} notch={notch} {tones:?}");
            for (i, a) in tones.iter().enumerate() {
                assert!(tones.iter().skip(i + 1).all(|b| a != b), "light={light} {tones:?}");
            }
            // Flat fills: no level is an rgba, a gradient or an outline.
            assert!(tones.iter().all(|c| c.starts_with('#')), "{tones:?}");
            assert_eq!(token(&css, "accent-fg"), if light { "#ffffff" } else { "#000000" });
        }
    }

    #[test]
    fn each_app_adds_its_own_text_boost_to_the_text_roles_only() {
        let m = Metrics::default();
        let plain = metric_vars(&m, 0);
        let boosted = metric_vars(&m, 3);
        assert!(plain.contains("--n-text-body: 11px;"), "{plain}");
        assert!(boosted.contains("--n-text-body: 14px;"), "{boosted}");
        // Icons keep the shared numbers whatever the boost.
        assert!(boosted.contains("--n-icon-large: 16px;"), "{boosted}");
    }
}
