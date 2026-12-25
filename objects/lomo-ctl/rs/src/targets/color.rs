//! Color helpers shared by the Theme Targets that derive colors from the palette tokens,
//! and the notch surface colour every window-box target is built on.

use crate::palette::ModeTokens;

use super::hex_rgb;

pub type Rgb = (f32, f32, f32);

pub fn rgb(hex: &str) -> Rgb {
    let (r, g, b) = hex_rgb(hex);
    (r as f32 / 255.0, g as f32 / 255.0, b as f32 / 255.0)
}

pub fn hex((r, g, b): Rgb) -> String {
    let byte = |v: f32| (v.clamp(0.0, 1.0) * 255.0).round() as u8;
    format!("#{:02x}{:02x}{:02x}", byte(r), byte(g), byte(b))
}

/// Linear mix of two colors, `t` in 0..1 (QML `mixColors`).
pub fn mix(a: Rgb, b: Rgb, t: f32) -> Rgb {
    let t = t.clamp(0.0, 1.0);
    (a.0 + (b.0 - a.0) * t, a.1 + (b.1 - a.1) * t, a.2 + (b.2 - a.2) * t)
}

/// The notch surface (`NotchTheme.bg`): pure AMOLED black in dark, a theme-tinted
/// off-white in light. It is also the colour of the window box's ring and band
/// (`niri_kdl`, `docs/notch-ui-kit.md`).
pub fn notch_surface_rgb(tokens: &ModeTokens, light: bool) -> Rgb {
    if light {
        mix(rgb("#f2f4f8"), rgb(&tokens.surface), 0.35)
    } else {
        (0.0, 0.0, 0.0)
    }
}

/// `notch_surface_rgb` as `#rrggbb`.
pub fn notch_surface(tokens: &ModeTokens, light: bool) -> String {
    hex(notch_surface_rgb(tokens, light))
}
