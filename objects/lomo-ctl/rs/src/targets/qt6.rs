//! Theme Target: the qt6ct colour scheme.

use super::hex_rgb;
use crate::palette::ModeTokens;

/// Render the qt6ct color scheme (`qt6ct/colors/lomo.conf`), matching the
/// format of the legacy `matugen.conf` so switching qt6ct's
/// `color_scheme_path` to this file is a drop-in change.
///
/// Written only when `~/.config/qt6ct` exists ("when configured"): hosts
/// without qt6ct never see the file.
pub fn scheme_conf(tokens: &ModeTokens) -> String {
    // QPalette slot order, ported from the legacy matugen qt6ct template.
    let active = [
        tokens.fg.as_str(),
        &tokens.bg,
        &tokens.surface,
        &tokens.border,
        &tokens.surface_high,
        &tokens.border_muted,
        &tokens.fg,
        &tokens.fg,
        &tokens.fg,
        &tokens.bg,
        &tokens.bg,
        "#000000",
        &tokens.accent,
        &tokens.accent_fg,
        &tokens.secondary,
        &tokens.secondary,
        &tokens.bg,
        &tokens.bg,
        &tokens.bg,
        &tokens.fg_muted,
        &tokens.fg_muted,
    ];
    let disabled = [
        &tokens.fg_muted,
        &tokens.surface_high,
        &tokens.surface,
        &tokens.border,
        &tokens.surface_high,
        &tokens.border_muted,
        &tokens.fg_muted,
        &tokens.fg_muted,
        &tokens.fg_muted,
        &tokens.surface_high,
        &tokens.surface_high,
        "#000000",
        &tokens.surface_high,
        &tokens.fg_muted,
        &tokens.fg_muted,
        &tokens.fg_muted,
        &tokens.surface_high,
        &tokens.surface_high,
        &tokens.surface_high,
        &tokens.fg_muted,
        &tokens.fg_muted,
    ];
    let inactive = [
        &tokens.fg_muted,
        &tokens.bg,
        &tokens.surface,
        &tokens.border,
        &tokens.surface_high,
        &tokens.border_muted,
        &tokens.fg_muted,
        &tokens.fg_muted,
        &tokens.fg_muted,
        &tokens.bg,
        &tokens.bg,
        "#000000",
        &tokens.secondary,
        &tokens.secondary_fg,
        &tokens.secondary,
        &tokens.secondary,
        &tokens.bg,
        &tokens.bg,
        &tokens.bg,
        &tokens.fg_muted,
        &tokens.fg_muted,
    ];

    format!(
        "[ColorScheme]\n\
         active_colors={active}\n\
         disabled_colors={disabled}\n\
         inactive_colors={inactive}\n\
         \n\
         [ColorEffects:Disabled]\n\
         Color={fg_muted_rgb}\n\
         ColorAmount=0\n\
         ColorEffect=0\n\
         ContrastAmount=0.65\n\
         ContrastEffect=1\n\
         IntensityAmount=0.1\n\
         IntensityEffect=2\n\
         \n\
         [ColorEffects:Inactive]\n\
         ChangeSelectionColor=true\n\
         Color={border_rgb}\n\
         ColorAmount=0.025\n\
         ColorEffect=2\n\
         ContrastAmount=0.1\n\
         ContrastEffect=2\n\
         Enable=false\n\
         IntensityAmount=0\n\
         IntensityEffect=0\n\
         \n{groups}\n\
         [WM]\n\
         activeBackground={bg_rgb}\n\
         activeBlend={fg_rgb}\n\
         activeForeground={fg_rgb}\n\
         inactiveBackground={bg_rgb}\n\
         inactiveBlend={fg_muted_rgb}\n\
         inactiveForeground={fg_muted_rgb}\n",
        active = slots(&active),
        disabled = slots(&disabled),
        inactive = slots(&inactive),
        groups = groups(tokens),
        bg_rgb = rgb(&tokens.bg),
        fg_rgb = rgb(&tokens.fg),
        fg_muted_rgb = rgb(&tokens.fg_muted),
        border_rgb = rgb(&tokens.border),
    )
}

fn slots(slots: &[&str]) -> String {
    slots
        .iter()
        .map(|s| s.to_string())
        .collect::<Vec<_>>()
        .join(", ")
}

fn rgb(color: &str) -> String {
    let (r, g, b) = hex_rgb(color);
    format!("{r},{g},{b}")
}

/// The per-role `[Colors:*]` groups, in the legacy file's group order.
fn groups(t: &ModeTokens) -> String {
    let mut out = String::new();
    let button_like = |background_alternate: &str, background_normal: &str| {
        format!(
            "BackgroundAlternate={}\n\
             BackgroundNormal={}\n\
             DecorationFocus={}\n\
             DecorationHover={}\n\
             ForegroundActive={}\n\
             ForegroundInactive={}\n\
             ForegroundLink={}\n\
             ForegroundNegative={}\n\
             ForegroundNeutral={}\n\
             ForegroundNormal={}\n\
             ForegroundPositive={}\n\
             ForegroundVisited={}\n",
            rgb(background_alternate),
            rgb(background_normal),
            rgb(&t.accent),
            rgb(&t.accent),
            rgb(&t.accent),
            rgb(&t.fg_muted),
            rgb(&t.ansi[3]),
            rgb(&t.error),
            rgb(&t.ansi[1]),
            rgb(&t.fg),
            rgb(&t.ansi[2]),
            rgb(&t.ansi[1]),
        )
    };
    for group in ["Button", "Complementary"] {
        out.push_str(&format!("\n[Colors:{group}]\n{}", button_like(&t.surface, &t.bg)));
    }
    for group in ["Header", "Header][Inactive"] {
        out.push_str(&format!("\n[Colors:{group}]\n{}", button_like(&t.bg, &t.bg)));
    }
    out.push_str(&format!(
        "\n[Colors:Selection]\n{}",
        button_like(&t.secondary, &t.accent)
    ));
    for group in ["Tooltip", "Window"] {
        out.push_str(&format!("\n[Colors:{group}]\n{}", button_like(&t.bg, &t.bg)));
    }
    out.push_str(&format!(
        "\n[Colors:View]\n{}",
        button_like(&t.surface_high, &t.bg)
    ));
    out
}
