//! Ghostty theme renderer (`ghostty/themes/lomo`).
//!
//! Mirrors the notch (`objects/uikit/qml/NotchTheme.qml`): pure AMOLED black in dark,
//! a theme-tinted off-white in light, one card tone toward the foreground so a
//! terminal reads as a card inside the window box's ring (see `CARD_TONE`),
//! with foreground, accent and ANSI colors
//! lifted or clamped so they stay legible on that background. The semantic
//! ANSI slots (red, green, yellow) use the notch's status colors instead of
//! the wallpaper hues, which are often all blue.

use crate::palette::ModeTokens;

use super::color::{hex, mix, notch_surface_rgb, rgb, Rgb};

/// Hue (degrees, `None` for greys), HSL saturation and lightness.
fn to_hsl((r, g, b): Rgb) -> (Option<f32>, f32, f32) {
    let max = r.max(g).max(b);
    let min = r.min(g).min(b);
    let l = (max + min) / 2.0;
    let d = max - min;
    if d < 1e-6 {
        return (None, 0.0, l);
    }
    let s = d / (1.0 - (2.0 * l - 1.0).abs());
    let h = if max == r {
        ((g - b) / d).rem_euclid(6.0)
    } else if max == g {
        (b - r) / d + 2.0
    } else {
        (r - g) / d + 4.0
    } * 60.0;
    (Some(h), s, l)
}

fn from_hsl(h: f32, s: f32, l: f32) -> Rgb {
    let c = (1.0 - (2.0 * l - 1.0).abs()) * s;
    let x = c * (1.0 - ((h / 60.0).rem_euclid(2.0) - 1.0).abs());
    let m = l - c / 2.0;
    let (r, g, b) = match (h.rem_euclid(360.0) / 60.0) as u32 {
        0 => (c, x, 0.0),
        1 => (x, c, 0.0),
        2 => (0.0, c, x),
        3 => (0.0, x, c),
        4 => (x, 0.0, c),
        _ => (c, 0.0, x),
    };
    (r + m, g + m, b + m)
}

/// `liftForBlack`: raise lightness to at least `min`, keeping hue.
pub(super) fn lift(color: Rgb, min: f32) -> Rgb {
    let (h, s, l) = to_hsl(color);
    if l >= min {
        return color;
    }
    match h {
        None => (min, min, min),
        Some(h) => from_hsl(h, s.max(0.35), min),
    }
}

/// `clampForLight`: lower lightness to at most `max`, keeping hue.
pub(super) fn clamp(color: Rgb, max: f32) -> Rgb {
    let (h, s, l) = to_hsl(color);
    if l <= max {
        return color;
    }
    match h {
        None => (max, max, max),
        Some(h) => from_hsl(h, s.max(0.42), max),
    }
}

/// How far a terminal's background sits from the notch surface toward the
/// foreground. The window box frames a window in the notch surface colour; a
/// terminal one tone off it reads as a card inside that frame, like an L1 card
/// on the notch body. The gallery window uses the same number for its background
/// (`UiKitGallery.qml`, `UiKitComponentsFoundations.qml`): keep them equal.
pub(super) const CARD_TONE: f32 = 0.16;

/// `theme` plus the terminal's font size from `objects/theme/data/metrics.json`. A theme file is an ordinary Ghostty config
/// file, so the size lives here (and not in `ghostty/config`) and follows the shared metrics.
pub fn theme_with_font(tokens: &ModeTokens, light: bool, font_size: u32) -> String {
    let mut out = theme(tokens, light);
    out.push_str(&format!("font-size = {font_size}\n"));
    out
}

/// Render the Ghostty theme file for one polarity. `light` selects the
/// polarity; the tokens carry that polarity's Matugen colors.
pub fn theme(tokens: &ModeTokens, light: bool) -> String {
    let adjust = |c: Rgb, dark_min: f32, light_max: f32| {
        if light { clamp(c, light_max) } else { lift(c, dark_min) }
    };

    let fg = adjust(rgb(&tokens.fg), 0.90, 0.16);
    let bg = mix(notch_surface_rgb(tokens, light), fg, CARD_TONE);
    let accent = adjust(rgb(&tokens.accent), 0.58, 0.44);
    let secondary = adjust(rgb(&tokens.secondary), 0.58, 0.46);

    // Neutrals are derived from bg/fg so "black" stays dark and "white" stays
    // light in both polarities (the wallpaper base16 inverts them in light).
    let neutral = |t: f32| mix(bg, fg, t);
    let (black, bright_black, white, bright_white) = if light {
        (neutral(0.90), neutral(0.58), neutral(0.28), neutral(0.10))
    } else {
        (neutral(0.22), neutral(0.42), neutral(0.80), fg)
    };

    // Semantic slots: red, green, yellow use the notch status colors.
    let danger = adjust(rgb(&tokens.error), 0.66, 0.48);
    let (success, warning) = if light {
        (rgb("#2e854e"), rgb("#d9622b"))
    } else {
        (rgb("#6ec98a"), rgb("#ff8a65"))
    };
    let semantic = [None, Some(danger), Some(success), Some(warning)];

    let mut palette: Vec<Rgb> = Vec::with_capacity(16);
    for i in 0..16 {
        let base = i % 8;
        let bright = i >= 8;
        let color = match base {
            0 => if bright { bright_black } else { black },
            7 => if bright { bright_white } else { white },
            n => {
                let c = semantic
                    .get(n)
                    .copied()
                    .flatten()
                    .unwrap_or_else(|| rgb(&tokens.ansi[i]));
                let (dark_min, light_max) = if bright { (0.70, 0.34) } else { (0.58, 0.42) };
                adjust(c, dark_min, light_max)
            }
        };
        palette.push(color);
    }

    let mut out = format!(
        "# Auto-generated by `lomo-ctl theme apply`. Do not edit directly.\n\
         background = {bg}\n\
         foreground = {fg}\n\
         cursor-color = {accent}\n\
         cursor-text = {bg}\n\
         selection-background = {sel}\n\
         selection-foreground = {fg}\n\
         split-divider-color = {divider}\n\
         unfocused-split-fill = {bg}\n",
        bg = hex(bg),
        fg = hex(fg),
        accent = hex(accent),
        sel = hex(mix(bg, secondary, if light { 0.30 } else { 0.40 })),
        divider = hex(mix(bg, fg, if light { 0.16 } else { 0.20 })),
    );
    for (i, color) in palette.iter().enumerate() {
        out.push_str(&format!("palette = {i}={}\n", hex(*color)));
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::targets::color::notch_surface;

    fn tokens() -> ModeTokens {
        ModeTokens {
            bg: "#f7f9ff".into(),
            surface: "#ebeef3".into(),
            surface_high: "#e5e8ed".into(),
            fg: "#181c20".into(),
            fg_muted: "#41474d".into(),
            accent: "#276389".into(),
            accent_fg: "#ffffff".into(),
            secondary: "#50606e".into(),
            secondary_fg: "#ffffff".into(),
            border: "#72787e".into(),
            border_muted: "#c1c7ce".into(),
            error: "#ba1a1a".into(),
            error_fg: "#ffffff".into(),
            ansi: (0..16).map(|_| "#3482bd".to_string()).collect(),
        }
    }

    #[test]
    fn the_font_size_comes_from_the_shared_metrics() {
        let out = theme_with_font(&tokens(), false, 13);
        assert!(out.lines().any(|l| l == "font-size = 13"), "{out}");
        assert!(!theme(&tokens(), false).contains("font-size"), "colours only, size added by the caller");
    }

    #[test]
    fn dark_is_one_card_tone_off_pure_black_with_16_colors() {
        let out = theme(&tokens(), false);
        // The notch surface stays pure black; the terminal sits one tone above it.
        assert_eq!(notch_surface(&tokens(), false), "#000000");
        let bg = out.lines().find_map(|l| l.strip_prefix("background = ")).unwrap();
        assert_ne!(bg, "#000000");
        assert!(to_hsl(rgb(bg)).2 < 0.25, "{bg} is not close to black");
        assert_eq!(out.matches("palette = ").count(), 16);
    }

    #[test]
    fn terminal_background_differs_from_the_notch_surface_in_both_polarities() {
        for light in [false, true] {
            let out = theme(&tokens(), light);
            let bg = out.lines().find_map(|l| l.strip_prefix("background = ")).unwrap();
            assert_ne!(bg, notch_surface(&tokens(), light), "no card tone (light = {light})");
        }
    }

    #[test]
    fn light_keeps_black_dark_and_white_light() {
        let out = theme(&tokens(), true);
        let slot = |n: usize| -> String {
            out.lines()
                .find_map(|l| l.strip_prefix(&format!("palette = {n}=")))
                .unwrap()
                .to_string()
        };
        assert!(to_hsl(rgb(&slot(0))).2 < 0.3);
        assert!(to_hsl(rgb(&slot(7))).2 > 0.5);
        assert!(!out.contains("background = #000000"));
    }

    #[test]
    fn hsl_round_trip_is_stable() {
        let c = rgb("#3482bd");
        let (h, s, l) = to_hsl(c);
        let back = hex(from_hsl(h.unwrap(), s, l));
        assert_eq!(back, "#3482bd");
    }
}
