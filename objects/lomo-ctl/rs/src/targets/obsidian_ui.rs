//! Theme Target helper: the Obsidian window chrome, palette-tinted named colors and Material icons.
//!
//! Three parts of the Obsidian snippet that go beyond mapping palette tokens onto Obsidian's own
//! variables: (1) the named colors (`--color-red`, `--color-blue`, ...) that callouts, code tokens and
//! tags use, derived in OKLCH from the palette accent so they share its lightness and chroma but keep
//! a recognisable hue; (2) the layout rules (status bar on hover, compact properties, one sidebar row);
//! (3) the interface icons redrawn with the Material Symbols font the shell already uses.

use super::hex_rgb;
use crate::palette::ModeTokens;

/// Obsidian's named colors besides red, with the OKLCH hue (degrees) each one takes. Red is the palette
/// `error` token, so a warning looks like an error everywhere else on the desktop.
const HUES: [(&str, f32); 7] = [
    ("orange", 55.0),
    ("yellow", 95.0),
    ("green", 145.0),
    ("cyan", 200.0),
    ("blue", 255.0),
    ("purple", 305.0),
    ("pink", 350.0),
];

fn srgb_to_linear(c: f32) -> f32 {
    if c <= 0.04045 { c / 12.92 } else { ((c + 0.055) / 1.055).powf(2.4) }
}

fn linear_to_srgb(c: f32) -> f32 {
    if c <= 0.003_130_8 { c * 12.92 } else { 1.055 * c.powf(1.0 / 2.4) - 0.055 }
}

/// `#rrggbb` to OKLCH (lightness 0..1, chroma, hue in degrees).
fn hex_oklch(value: &str) -> (f32, f32, f32) {
    let (r, g, b) = hex_rgb(value);
    let (r, g, b) = (
        srgb_to_linear(r as f32 / 255.0),
        srgb_to_linear(g as f32 / 255.0),
        srgb_to_linear(b as f32 / 255.0),
    );
    let l = (0.412_221_47 * r + 0.536_332_55 * g + 0.051_445_995 * b).cbrt();
    let m = (0.211_903_5 * r + 0.680_699_5 * g + 0.107_396_96 * b).cbrt();
    let s = (0.088_302_46 * r + 0.281_718_85 * g + 0.629_978_7 * b).cbrt();
    let ll = 0.210_454_26 * l + 0.793_617_8 * m - 0.004_072_047 * s;
    let a = 1.977_998_5 * l - 2.428_592_2 * m + 0.450_593_7 * s;
    let bb = 0.025_904_037 * l + 0.782_771_77 * m - 0.808_675_77 * s;
    (ll, a.hypot(bb), bb.atan2(a).to_degrees().rem_euclid(360.0))
}

/// OKLCH to linear sRGB, unclamped.
fn oklch_linear(l: f32, c: f32, h: f32) -> (f32, f32, f32) {
    let (a, b) = (c * h.to_radians().cos(), c * h.to_radians().sin());
    let l_ = l + 0.396_337_78 * a + 0.215_803_76 * b;
    let m_ = l - 0.105_561_346 * a - 0.063_854_17 * b;
    let s_ = l - 0.089_484_18 * a - 1.291_485_5 * b;
    let (l3, m3, s3) = (l_ * l_ * l_, m_ * m_ * m_, s_ * s_ * s_);
    (
        4.076_741_7 * l3 - 3.307_711_6 * m3 + 0.230_969_94 * s3,
        -1.268_438 * l3 + 2.609_757_4 * m3 - 0.341_319_4 * s3,
        -0.004_196_086_3 * l3 - 0.703_418_6 * m3 + 1.707_614_7 * s3,
    )
}

/// OKLCH to an sRGB triple. A hue the display cannot show at this chroma loses chroma, not hue.
fn oklch_rgb(l: f32, c: f32, h: f32) -> (u8, u8, u8) {
    let in_gamut = |(r, g, b): (f32, f32, f32)| [r, g, b].iter().all(|v| (-0.0005..=1.0005).contains(v));
    let mut chroma = c;
    for _ in 0..24 {
        if in_gamut(oklch_linear(l, chroma, h)) {
            break;
        }
        chroma *= 0.92;
    }
    let (r, g, b) = oklch_linear(l, chroma, h);
    let byte = |v: f32| (linear_to_srgb(v.clamp(0.0, 1.0)) * 255.0).round() as u8;
    (byte(r), byte(g), byte(b))
}

/// `--lomo-<name>` and `--lomo-<name>-rgb` for red plus the seven tinted hues of one polarity.
pub fn color_vars(t: &ModeTokens) -> String {
    let (l, c, _) = hex_oklch(&t.accent);
    let mut out = Vec::new();
    let mut push = |name: &str, (r, g, b): (u8, u8, u8)| {
        out.push(format!("  --lomo-{name}: rgb({r}, {g}, {b});"));
        out.push(format!("  --lomo-{name}-rgb: {r}, {g}, {b};"));
    };
    push("red", hex_rgb(&t.error));
    for (name, hue) in HUES {
        push(name, oklch_rgb(l, c, hue));
    }
    out.join("\n")
}

/// Map Obsidian's `--color-*` (plain and `-rgb`) onto the `--lomo-*` colors above. Code tokens,
/// callouts, tags and the graph all read these.
pub fn color_map_css() -> String {
    let names = ["red", "orange", "yellow", "green", "cyan", "blue", "purple", "pink"];
    names
        .iter()
        .map(|n| {
            format!(
                "  --color-{n}: var(--lomo-{n}) !important;\n  --color-{n}-rgb: var(--lomo-{n}-rgb) !important;"
            )
        })
        .collect::<Vec<_>>()
        .join("\n")
}

/// Interface icons: Obsidian's Lucide class and the Material Symbols ligature that replaces it.
/// Only the window chrome; icons inside notes (callouts, properties) keep Obsidian's own.
const ICONS: &[(&str, &str)] = &[
    ("lucide-folder-closed", "folder"),
    ("lucide-search", "search"),
    ("lucide-bookmark", "bookmark"),
    ("sidebar-toggle-button-icon", "view_sidebar"),
    ("lucide-edit", "edit_square"),
    ("lucide-folder-plus", "create_new_folder"),
    ("lucide-sort-asc", "sort"),
    ("lucide-gallery-vertical", "my_location"),
    ("lucide-chevrons-up-down", "unfold_more"),
    ("lucide-plus", "add"),
    ("lucide-x", "close"),
    ("lucide-chevron-down", "expand_more"),
    ("help", "help"),
    ("lucide-settings", "settings"),
    ("lucide-arrow-left", "arrow_back"),
    ("lucide-arrow-right", "arrow_forward"),
    ("lucide-book-open", "menu_book"),
    ("lucide-more-vertical", "more_vert"),
    ("lucide-file", "description"),
    ("links-coming-in", "call_received"),
    ("links-going-out", "call_made"),
    ("lucide-tags", "sell"),
    ("lucide-list", "format_list_bulleted"),
    // Menus (tab, file, vault switcher, plugins).
    ("lucide-pin", "push_pin"),
    ("lucide-link", "link"),
    ("lucide-check", "check"),
    ("lucide-picture-in-picture", "open_in_new_down"),
    ("lucide-picture-in-picture-2", "open_in_new"),
    ("lucide-separator-vertical", "vertical_split"),
    ("lucide-separator-horizontal", "horizontal_split"),
    ("lucide-edit-3", "edit"),
    ("lucide-folder-tree", "drive_file_move"),
    ("lucide-git-merge", "merge"),
    ("lucide-plus-circle", "add_circle"),
    ("lucide-file-down", "download"),
    ("lucide-file-search", "find_in_page"),
    ("lucide-clipboard", "content_paste"),
    ("lucide-chevron-right", "chevron_right"),
    ("lucide-arrow-up-right", "north_east"),
    ("lucide-folder-open", "folder_open"),
    ("lucide-trash-2", "delete"),
    ("lucide-file-plus", "note_add"),
    ("lucide-files", "content_copy"),
    ("open-vault", "deployed_code"),
    ("lint-file", "rule"),
    ("lint-ignored-file", "block"),
    // Canvas controls, card bar and Bases toolbar.
    ("lucide-sticky-note", "sticky_note_2"),
    ("lucide-file-text", "description"),
    ("lucide-file-image", "image"),
    ("lucide-rotate-cw", "rotate_right"),
    ("lucide-maximize", "fit_screen"),
    ("lucide-minus", "remove"),
    ("lucide-undo-2", "undo"),
    ("lucide-redo-2", "redo"),
    ("lucide-help-circle", "help"),
    ("lucide-palette", "palette"),
    ("zoom-to-selection", "zoom_in_map"),
    ("lucide-table", "table_chart"),
    ("lucide-text-align-start", "format_align_left"),
    ("lucide-arrow-up-down", "swap_vert"),
    ("lucide-stretch-horizontal", "table_rows"),
    ("lucide-list-filter", "filter_list"),
    ("lucide-info", "info"),
    // The help window's options.
    ("discord", "forum"),
    ("lucide-message-circle", "chat_bubble"),
    ("experiment", "science"),
];

/// CSS that hides each Lucide svg and draws the Material glyph on its parent.
pub fn icons_css() -> String {
    let mut css = String::from("/* Interface icons: Material Symbols Rounded, like the shell */\n");
    let has = |class: &str| format!(":is(div, span, a):has(> svg.{class})");
    let all: Vec<String> = ICONS.iter().map(|(class, _)| has(class)).collect();
    // The suffix goes on every selector of the list: on the last one only, the others would hide
    // the icon's container instead of the icon.
    let svgs: Vec<String> = all.iter().map(|s| format!("{s} > svg.svg-icon")).collect();
    css.push_str(&format!("{} {{ display: none !important; }}\n", svgs.join(",\n")));
    css.push_str(&format!(
        "{}::before {{\n  font-family: \"Material Symbols Rounded\" !important;\n  font-size: var(--n-icon-large);\n  line-height: 1;\n  font-weight: 400;\n  font-style: normal;\n  font-feature-settings: \"liga\";\n  font-variation-settings: \"FILL\" 0, \"wght\" 400, \"opsz\" 24;\n  letter-spacing: normal;\n  text-transform: none;\n  white-space: nowrap;\n  color: inherit;\n  -webkit-font-smoothing: antialiased;\n}}\n",
        all.join(",\n")
    ));
    for (class, glyph) in ICONS {
        css.push_str(&format!("{}::before {{ content: \"{glyph}\"; }}\n", has(class)));
    }
    css
}

/// The notch structure for Obsidian (`obsidian_notch.css`): window body, blocks, cards, tabs, rows, overlays,
/// controls, plus the chrome decisions (status bar on hover, no duplicate title, compact properties,
/// one sidebar row). Colours are the `--n-*` tokens of `notch_vars`.
const NOTCH: &str = include_str!("obsidian_notch.css");

/// Everything this module adds to the snippet body, in cascade order.
pub fn css() -> String {
    format!("\n{NOTCH}\n{}", icons_css())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn hex((r, g, b): (u8, u8, u8)) -> String {
        format!("#{r:02x}{g:02x}{b:02x}")
    }

    #[test]
    fn oklch_round_trips_a_palette_accent() {
        let (l, c, h) = hex_oklch("#ffb59b");
        let back = hex(oklch_rgb(l, c, h));
        let (r0, g0, b0) = hex_rgb("#ffb59b");
        let (r1, g1, b1) = hex_rgb(&back);
        assert!(r0.abs_diff(r1) <= 1 && g0.abs_diff(g1) <= 1 && b0.abs_diff(b1) <= 1, "{back}");
    }

    #[test]
    fn named_hues_look_like_their_names() {
        let (l, c) = (0.8, 0.09);
        let (r, g, b) = oklch_rgb(l, c, 145.0);
        assert!(g > r && g > b, "green: {r} {g} {b}");
        let (r, g, b) = oklch_rgb(l, c, 255.0);
        assert!(b > r && b > g, "blue: {r} {g} {b}");
        let (r, g, b) = oklch_rgb(l, c, 25.0);
        assert!(r > g && r > b, "red: {r} {g} {b}");
    }

    #[test]
    fn color_vars_follow_the_accent_and_use_the_error_token_for_red() {
        let t = ModeTokens {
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
            ansi: Vec::new(),
        };
        let css = color_vars(&t);
        assert!(css.contains("--lomo-red-rgb: 255, 180, 171;"), "{css}");
        for (name, _) in HUES {
            assert!(css.contains(&format!("--lomo-{name}: rgb(")), "{name}");
        }
        assert!(color_map_css().contains("--color-blue-rgb: var(--lomo-blue-rgb) !important;"));
    }

    #[test]
    fn icons_are_unique_and_use_the_shell_font() {
        let mut classes: Vec<_> = ICONS.iter().map(|(c, _)| *c).collect();
        classes.sort_unstable();
        classes.dedup();
        assert_eq!(classes.len(), ICONS.len(), "duplicate svg class");
        assert!(ICONS.iter().all(|(_, glyph)| !glyph.is_empty() && !glyph.contains(' ')));
        let css = icons_css();
        assert!(css.contains("font-family: \"Material Symbols Rounded\""));
        assert!(css.contains("svg.lucide-edit)::before { content: \"edit_square\"; }"));
    }

    #[test]
    fn only_the_svgs_are_hidden_never_their_containers() {
        let css = icons_css();
        let hide = css
            .split("{ display: none !important; }")
            .next()
            .expect("the hide rule comes first");
        let selectors: Vec<&str> = hide.lines().filter(|l| l.contains(":has(")).collect();
        assert_eq!(selectors.len(), ICONS.len());
        for line in selectors {
            assert!(line.trim().trim_end_matches(',').ends_with("> svg.svg-icon"), "{line}");
        }
    }

    #[test]
    fn sizes_come_from_the_shared_metrics_not_from_numbers() {
        let m = crate::metrics::Metrics { text: crate::metrics::Text { body: 13, ..Default::default() }, obsidian: crate::metrics::ObsidianTuning { text_boost: 0 }, ..Default::default() };
        let vars = crate::targets::notch_tokens::metric_vars(&m, m.obsidian.text_boost);
        assert!(vars.contains("--n-text-body: 13px;"), "{vars}");
        assert!(vars.contains("--n-icon-bar-active: 20px;"), "{vars}");
        // The generated CSS never states a pixel size for chrome text or icons itself.
        let css = css();
        for needle in ["font-size: 11px", "font-size: 12px", "font-size: 14px", "font-size: 16px", "font-size: 20px"] {
            assert!(!css.contains(needle), "hard-coded size in the Obsidian CSS: {needle}");
        }
        assert!(css.contains("font-size: var(--n-icon-large)"));
        assert!(css.contains("--font-ui-small: var(--n-text-body)"));
    }

    #[test]
    fn layout_hides_the_status_bar_until_hover() {
        let css = css();
        assert!(css.contains(".status-bar:hover"));
        assert!(css.contains(".inline-title"));
    }
}
