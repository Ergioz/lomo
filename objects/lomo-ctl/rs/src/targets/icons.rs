//! Theme Target: the `Lomo-Material` icon theme (Material 3 folders, Material Symbols Rounded UI icons, and custom Lomo app icons).

use std::os::unix::fs::symlink;
use std::path::{Path, PathBuf};

use anyhow::{Context, Result};

use super::color::{hex, mix, notch_surface_rgb, rgb};
use super::ghostty::{clamp, lift};
use crate::apply::Mode;
use crate::palette::ModeTokens;

/// Name of the generated freedesktop icon theme under `~/.local/share/icons/`.
pub const THEME_NAME: &str = "Lomo-Material";

/// Bump when the generated folder/MIME/symbolic SVG set or `lomo-app-*` alias set changes,
/// so the hash gate regenerates the theme even when accent and polarity are unchanged.
pub const THEME_VERSION: &str = "3";

/// Preferred parent icon themes per polarity (checked in order inside the base icons dir).
/// `Vimix` / `Vimix-dark` is the NixOS-installed Material Design base; the fallbacks keep
/// the generator working on hosts before their first rebuild or with another base installed.
const LIGHT_PARENTS: &[&str] = &["Vimix", "Tela", "Adwaita", "breeze", "Papirus"];
const DARK_PARENTS: &[&str] = &["Vimix-dark", "Tela-dark", "Adwaita", "breeze-dark", "Papirus-Dark"];

/// Custom minimal app icon templates and the desktop names they alias to.
const APP_ICON_ALIASES: &[(&str, &str)] = &[
    ("dev.duxlabs.files.svg", "lomo-app-files.svg"),
    ("thunar.svg", "lomo-app-files.svg"),
    ("org.xfce.thunar.svg", "lomo-app-files.svg"),
    ("system-file-manager.svg", "lomo-app-files.svg"),
    ("com.mitchellh.ghostty.svg", "lomo-app-terminal.svg"),
    ("zed.svg", "lomo-app-editor.svg"),
    ("dev.zed.Zed.svg", "lomo-app-editor.svg"),
    ("librewolf.svg", "lomo-app-browser.svg"),
    ("nordvpn.svg", "lomo-app-vpn.svg"),
    ("nordvpn-gui.svg", "lomo-app-vpn.svg"),
    ("tubehaus.svg", "lomo-app-video.svg"),
    ("spotube.svg", "lomo-app-music.svg"),
    ("obsidian.svg", "lomo-app-notes.svg"),
    ("org.gnome.Loupe.svg", "lomo-app-photos.svg"),
    ("org.gnome.Papers.svg", "lomo-app-documents.svg"),
];

/// Lighter, open Material Symbols Rounded 24x24 paths for folder badges so they read as
/// subtle engraved glyphs rather than heavy dark rectangles on pastel folders.
const BADGE_DOC: &str = "M7 7.5a1 1 0 0 1 1-1h8a1 1 0 1 1 0 2H8a1 1 0 0 1-1-1zm0 4.5a1 1 0 0 1 1-1h8a1 1 0 1 1 0 2H8a1 1 0 0 1-1-1zm0 4.5a1 1 0 0 1 1-1h5a1 1 0 1 1 0 2H8a1 1 0 0 1-1-1z";
const BADGE_IMAGE: &str = "M4.8 18h14.4a1 1 0 0 0 .8-1.6l-4.2-5.6a1 1 0 0 0-1.6 0l-2.6 3.47-1.6-2.13a1 1 0 0 0-1.6 0L4 16.4A1 1 0 0 0 4.8 18zM9 9.5a2 2 0 1 0 0-4 2 2 0 0 0 0 4z";
const BADGE_VIDEO: &str = "M8.5 17.2V6.8a1.1 1.1 0 0 1 1.68-.93l8.32 5.2a1.1 1.1 0 0 1 0 1.86l-8.32 5.2a1.1 1.1 0 0 1-1.68-.93z";

/// Outlined Material Symbols Rounded home icon for toolbar/sidebar optical-weight parity
/// with `go-up-symbolic`, `system-search-symbolic`, `view-dual-symbolic`, and `open-menu-symbolic`.
const PATH_HOME_OUTLINE: &str = "M6 19h3v-5a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v5h3v-9l-6-4.5L6 10v9zm-1 2a1 1 0 0 1-1-1V9.5a1 1 0 0 1 .4-.8l7-5.25a1 1 0 0 1 1.2 0l7 5.25a1 1 0 0 1 .4.8V20a1 1 0 0 1-1 1h-5a1 1 0 0 1-1-1v-5h-2v5a1 1 0 0 1-1 1H5z";

/// Material Symbols Rounded 24x24 paths used both as folder badges and as symbolic UI icons.
const PATH_HOME: &str = "M10.8 19v-5.2h2.4V19c0 .55.45 1 1 1h3c.55 0 1-.45 1-1v-7h1.7c.46 0 .68-.57.33-.87L12.67 4.3a1 1 0 0 0-1.34 0l-7.56 6.83c-.34.3-.13.87.33.87H5.8v7c0 .55.45 1 1 1h3c.55 0 1-.45 1-1z";
const PATH_DOC: &str = "M8 16h8c.55 0 1-.45 1-1s-.45-1-1-1H8c-.55 0-1 .45-1 1s.45 1 1 1zm0-4h8c.55 0 1-.45 1-1s-.45-1-1-1H8c-.55 0-1 .45-1 1s.45 1 1 1zm-2 9c-.55 0-1.02-.2-1.41-.59A1.93 1.93 0 0 1 4 19V5c0-.55.2-1.02.59-1.41C4.98 3.2 5.45 3 6 3h7.17c.53 0 1.04.21 1.42.59l4.82 4.82c.38.38.59.89.59 1.42V19c0 .55-.2 1.02-.59 1.41-.39.39-.86.59-1.41.59H6zm7-12h5l-5-5v5z";
const PATH_DOWNLOAD: &str = "M12 15.575a1 1 0 0 1-.7-.275l-3.6-3.6a.98.98 0 0 1 0-1.4.98.98 0 0 1 1.4 0L11 12.2V5c0-.55.45-1 1-1s1 .45 1 1v7.2l1.9-1.9a.98.98 0 0 1 1.4 0 .98.98 0 0 1 0 1.4l-3.6 3.6a1 1 0 0 1-.7.275zM6 20c-.55 0-1.02-.2-1.41-.59A1.93 1.93 0 0 1 4 18v-2c0-.55.45-1 1-1s1 .45 1 1v2h12v-2c0-.55.45-1 1-1s1 .45 1 1v2c0 .55-.2 1.02-.59 1.41-.39.39-.86.59-1.41.59H6z";
const PATH_IMAGE: &str = "M5 21c-.55 0-1.02-.2-1.41-.59A1.93 1.93 0 0 1 3 19V5c0-.55.2-1.02.59-1.41C3.98 3.2 4.45 3 5 3h14c.55 0 1.02.2 1.41.59.39.39.59.86.59 1.41v14c0 .55-.2 1.02-.59 1.41-.39.39-.86.59-1.41.59H5zm1-4h12l-3.75-5-3 4L9 13l-3 4z";
const PATH_MUSIC: &str = "M10 21a4 4 0 1 1 2-7.46V5c0-.55.45-1 1-1h5c.55 0 1 .45 1 1v2c0 .55-.45 1-1 1h-4v9a4 4 0 0 1-4 4z";
const PATH_VIDEO: &str = "M9.5 15.65V8.35a.8.8 0 0 1 1.24-.67l5.76 3.65a.8.8 0 0 1 0 1.34l-5.76 3.65a.8.8 0 0 1-1.24-.67zM4 20c-.55 0-1.02-.2-1.41-.59A1.93 1.93 0 0 1 2 18V6c0-.55.2-1.02.59-1.41C2.98 4.2 3.45 4 4 4h16c.55 0 1.02.2 1.41.59.39.39.59.86.59 1.41v12c0 .55-.2 1.02-.59 1.41-.39.39-.86.59-1.41.59H4z";
const PATH_DESKTOP: &str = "M4 17c-.55 0-1.02-.2-1.41-.59A1.93 1.93 0 0 1 2 15V5c0-.55.2-1.02.59-1.41C2.98 3.2 3.45 3 4 3h16c.55 0 1.02.2 1.41.59.39.39.59.86.59 1.41v10c0 .55-.2 1.02-.59 1.41-.39.39-.86.59-1.41.59h-6v2h2c.55 0 1 .45 1 1s-.45 1-1 1H8c-.55 0-1-.45-1-1s.45-1 1-1h2v-2H4zm0-2h16V5H4v10z";
const PATH_CLOUD: &str = "M6.5 19A4.5 4.5 0 0 1 6 10.03 6.5 6.5 0 0 1 18.67 8.4 4.5 4.5 0 0 1 18.5 19h-12z";
const PATH_BOOKMARK: &str = "M6 20.2V5c0-.55.2-1.02.59-1.41C6.98 3.2 7.45 3 8 3h8c.55 0 1.02.2 1.41.59.39.39.59.86.59 1.41v15.2a.8.8 0 0 1-1.14.72L12 18.7l-4.86 2.22A.8.8 0 0 1 6 20.2z";
const PATH_GROUP: &str = "M9 12a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zm6.5-1a2.75 2.75 0 1 0 0-5.5 2.75 2.75 0 0 0 0 5.5zM3 18.5C3 16.01 5.69 14 9 14s6 2.01 6 4.5v.5c0 .55-.45 1-1 1H4c-.55 0-1-.45-1-1v-.5zm13.4-4.2c2.1.48 3.6 1.88 3.6 3.7v1c0 .55-.45 1-1 1h-2.5v-1.5c0-1.66-.68-3.16-1.78-4.2.53-.06 1.1-.04 1.68 0z";
const PATH_TEMPLATES: &str = "M12 16.54 4.55 10.75a.9.9 0 0 1 0-1.42L11.4 4a1 1 0 0 1 1.2 0l6.85 5.33a.9.9 0 0 1 0 1.42L12 16.54zm0 3.2-6.5-5.05 1.3-1.02L12 17.7l5.2-4.03 1.3 1.02L12 19.74z";
const PATH_CODE: &str = "M8.7 16.3a1 1 0 0 1-1.4 0L3.7 12.7a1 1 0 0 1 0-1.4l3.6-3.6a1 1 0 0 1 1.4 1.4L5.83 12l2.87 2.9a1 1 0 0 1 0 1.4zm6.6 0a1 1 0 0 1 0-1.4L18.17 12l-2.87-2.9a1 1 0 1 1 1.4-1.4l3.6 3.6a1 1 0 0 1 0 1.4l-3.6 3.6a1 1 0 0 1-1.4 0z";
const PATH_RECENT: &str = "M12 22a10 10 0 1 1 0-20 10 10 0 0 1 0 20zm0-2a8 8 0 1 0 0-16 8 8 0 0 0 0 16zm-.75-7.44V7.75a.75.75 0 0 1 1.5 0v4.14l3.1 1.79a.75.75 0 1 1-.75 1.3l-3.48-2.01a.75.75 0 0 1-.37-.41z";

/// Detect the parent icon theme name for the active polarity, or `None` when
/// no base icon theme is present on this host (headless server or empty test fixture).
pub fn detect_parent(mode: Mode) -> Option<String> {
    let base = base_icons_dir()?;
    let candidates = match mode {
        Mode::Light => LIGHT_PARENTS,
        Mode::Dark => DARK_PARENTS,
    };
    for name in candidates {
        if base.join(name).is_dir() {
            return Some((*name).to_string());
        }
    }
    None
}

/// Regenerate the `Lomo-Material` icon theme with the Active Theme palette.
///
/// Writes Material 3 tonal folder icons, Material Symbols Rounded symbolic UI icons,
/// custom recolored `lomo-app-*` icons, `index.theme`, and refreshes the GTK icon cache.
/// Returns `Ok(None)` when no base icon theme is available (nothing written), or
/// `Ok(Some(parent))` when regenerated.
pub fn regenerate(tokens: &ModeTokens, mode: Mode, data_dir: &Path) -> Result<Option<String>> {
    let Some(parent) = detect_parent(mode) else {
        return Ok(None);
    };
    let light = matches!(mode, Mode::Light);
    let accent_rgb = if light { clamp(rgb(&tokens.accent), 0.44) } else { lift(rgb(&tokens.accent), 0.58) };
    let notch_rgb = notch_surface_rgb(tokens, light);
    let fg_rgb = if light { clamp(rgb(&tokens.fg), 0.16) } else { lift(rgb(&tokens.fg), 0.90) };
    let window_rgb = mix(notch_rgb, fg_rgb, super::ghostty::CARD_TONE);
    let accent = hex(accent_rgb);
    // Material 3 two-tone folder: back tab sits one tonal step deeper than the front sheet.
    let folder_back = if light {
        hex(mix(accent_rgb, fg_rgb, 0.22))
    } else {
        hex(mix(accent_rgb, notch_rgb, 0.30))
    };
    let badge_fg = if light { "#ffffff" } else { "#141214" };
    let trash_body = hex(mix(notch_rgb, fg_rgb, if light { 0.16 } else { 0.26 }));
    let trash_lid = hex(mix(notch_rgb, fg_rgb, if light { 0.28 } else { 0.40 }));
    // Warm tonal palette for Material 3 file/MIME icons (harmonised with the active window body).
    let sheet_fill = if light {
        hex(mix(window_rgb, (1.0, 1.0, 1.0), 0.72))
    } else {
        hex(mix(window_rgb, fg_rgb, 0.16))
    };
    let sheet_fold = if light {
        hex(mix(window_rgb, fg_rgb, 0.14))
    } else {
        hex(mix(window_rgb, fg_rgb, 0.26))
    };
    let sheet_ink = if light {
        hex(mix(fg_rgb, window_rgb, 0.42))
    } else {
        hex(mix(fg_rgb, window_rgb, 0.36))
    };
    let danger_hex = hex(if light { clamp(rgb(&tokens.error), 0.48) } else { lift(rgb(&tokens.error), 0.66) });
    let emblem_bg = hex(mix(window_rgb, fg_rgb, if light { 0.10 } else { 0.22 }));
    let emblem_fg = hex(fg_rgb);

    let theme_dir = data_dir.join("icons").join(THEME_NAME);
    std::fs::remove_dir_all(&theme_dir).ok();
    std::fs::create_dir_all(&theme_dir)
        .with_context(|| format!("failed to create {}", theme_dir.display()))?;

    write_folder_icons(&theme_dir, &accent, &folder_back, badge_fg, &trash_body, &trash_lid)?;
    write_mime_and_emblem_icons(
        &theme_dir,
        &sheet_fill,
        &sheet_fold,
        &sheet_ink,
        &accent,
        &danger_hex,
        &emblem_bg,
        &emblem_fg,
    )?;
    write_symbolic_icons(&theme_dir)?;
    recolor_app_icons(&theme_dir, &accent)?;
    write_index_theme(&theme_dir, &parent)?;
    update_icon_cache(&theme_dir);
    Ok(Some(parent))
}

/// Locate the base icons directory: `LOMO_BASE_ICONS_DIR`, legacy `PAPIRUS_ICONS_DIR`,
/// the NixOS system profile, then the user profile.
fn base_icons_dir() -> Option<PathBuf> {
    for var in ["LOMO_BASE_ICONS_DIR", "PAPIRUS_ICONS_DIR"] {
        if let Some(dir) = std::env::var_os(var) {
            if !dir.is_empty() {
                let dir = PathBuf::from(dir);
                return dir.is_dir().then_some(dir);
            }
        }
    }
    let system = Path::new("/run/current-system/sw/share/icons");
    if system.is_dir() {
        return Some(system.to_path_buf());
    }
    let user = crate::paths::home().ok()?.join(".nix-profile/share/icons");
    user.is_dir().then_some(user)
}

/// Custom minimal app icon templates: `LOMO_ICONS_DIR`, then `~/.local/share/lomo-icons`.
fn app_icons_dir() -> Option<PathBuf> {
    if let Some(dir) = std::env::var_os("LOMO_ICONS_DIR") {
        if !dir.is_empty() {
            let dir = PathBuf::from(dir);
            if dir.is_dir() {
                return Some(dir);
            }
        }
    }
    crate::paths::data_dir()
        .ok()
        .map(|d| d.join("lomo-icons"))
        .filter(|d| d.is_dir())
}

/// Render a flat Material Design 3 two-tone rounded folder SVG (48x48 viewBox)
/// with an optional centered 24x24 Material Symbols Rounded glyph badge.
fn render_folder_svg(front: &str, back: &str, badge: Option<(&str, &str)>) -> String {
    let badge_markup = match badge {
        Some((path, color)) => format!(
            "\n  <g transform=\"translate(16.5 19.5) scale(0.625)\"><path d=\"{path}\" fill=\"{color}\" fill-opacity=\"0.60\"/></g>"
        ),
        None => String::new(),
    };
    format!(
        "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 48 48\" width=\"48\" height=\"48\">\n\
         \x20 <path d=\"M6 12C6 9.79 7.79 8 10 8H18.34C19.4 8 20.42 8.42 21.17 9.17L23.41 11.41C23.79 11.79 24.3 12 24.83 12H38C40.21 12 42 13.79 42 16V36C42 38.21 40.21 40 38 40H10C7.79 40 6 38.21 6 36V12Z\" fill=\"{back}\"/>\n\
         \x20 <path d=\"M6 18C6 15.79 7.79 14 10 14H38C40.21 14 42 15.79 42 18V36C42 38.21 40.21 40 38 40H10C7.79 40 6 38.21 6 36V18Z\" fill=\"{front}\"/>{badge_markup}\n\
         </svg>\n"
    )
}

/// Render an open Material Design 3 folder SVG (48x48 viewBox).
fn render_folder_open_svg(front: &str, back: &str) -> String {
    format!(
        "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 48 48\" width=\"48\" height=\"48\">\n\
         \x20 <path d=\"M6 12C6 9.79 7.79 8 10 8H18.34C19.4 8 20.42 8.42 21.17 9.17L23.41 11.41C23.79 11.79 24.3 12 24.83 12H38C40.21 12 42 13.79 42 16V36C42 38.21 40.21 40 38 40H10C7.79 40 6 38.21 6 36V12Z\" fill=\"{back}\"/>\n\
         \x20 <path d=\"M4.4 20.4C4.14 18.61 5.53 17 7.34 17H40.66C42.47 17 43.86 18.61 43.6 20.4L41.43 36.4C41.22 38.45 39.5 40 37.44 40H10.56C8.5 40 6.78 38.45 6.57 36.4L4.4 20.4Z\" fill=\"{front}\"/>\n\
         </svg>\n"
    )
}

/// Render a flat Material Design 3 rounded trash can SVG (48x48 viewBox).
fn render_trash_svg(body: &str, lid: &str, accent: &str, full: bool) -> String {
    let contents = if full {
        format!(
            "\n  <rect x=\"15\" y=\"11\" width=\"18\" height=\"7\" rx=\"3\" fill=\"{accent}\" fill-opacity=\"0.85\"/>"
        )
    } else {
        String::new()
    };
    let lid_fill = if full { accent } else { lid };
    format!(
        "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 48 48\" width=\"48\" height=\"48\">{contents}\n\
         \x20 <path d=\"M18 10C18 8.9 18.9 8 20 8H28C29.1 8 30 8.9 30 10V12H37C38.1 12 39 12.9 39 14C39 15.1 38.1 16 37 16H11C9.9 16 9 15.1 9 14C9 12.9 9.9 12 11 12H18V10Z\" fill=\"{lid_fill}\"/>\n\
         \x20 <path d=\"M12 18H36L34.3 36.6C34.12 38.53 32.5 40 30.56 40H17.44C15.5 40 13.88 38.53 13.7 36.6L12 18Z\" fill=\"{body}\"/>\n\
         </svg>\n"
    )
}

/// Write Material 3 folders and places icons into `scalable/places` and `scalable/mimetypes`.
fn write_folder_icons(
    theme_dir: &Path,
    accent: &str,
    folder_back: &str,
    badge_fg: &str,
    trash_body: &str,
    trash_lid: &str,
) -> Result<()> {
    let places = theme_dir.join("scalable/places");
    let mimes = theme_dir.join("scalable/mimetypes");
    std::fs::create_dir_all(&places)?;
    std::fs::create_dir_all(&mimes)?;

    let plain = render_folder_svg(accent, folder_back, None);
    std::fs::write(places.join("folder.svg"), &plain)?;
    std::fs::write(mimes.join("inode-directory.svg"), &plain)?;
    std::fs::write(places.join("folder-open.svg"), render_folder_open_svg(accent, folder_back))?;

    for (alias, target) in [
        ("inode-directory.svg", "folder.svg"),
        ("folder-drag-accept.svg", "folder-open.svg"),
        ("folder-visiting.svg", "folder-open.svg"),
    ] {
        make_symlink(&places.join(alias), target)?;
    }

    let badged: &[(&str, &str, &[&str])] = &[
        ("user-home.svg", PATH_HOME, &["folder-home.svg"]),
        ("folder-documents.svg", BADGE_DOC, &["user-documents.svg"]),
        ("folder-download.svg", PATH_DOWNLOAD, &["folder-downloads.svg", "user-download.svg"]),
        ("folder-pictures.svg", BADGE_IMAGE, &["user-pictures.svg"]),
        ("folder-music.svg", PATH_MUSIC, &["user-music.svg"]),
        ("folder-videos.svg", BADGE_VIDEO, &["user-videos.svg"]),
        ("folder-desktop.svg", PATH_DESKTOP, &["user-desktop.svg"]),
        ("folder-remote.svg", PATH_CLOUD, &[]),
        ("user-bookmarks.svg", PATH_BOOKMARK, &["folder-bookmark.svg"]),
        ("folder-publicshare.svg", PATH_GROUP, &[]),
        ("folder-templates.svg", PATH_TEMPLATES, &[]),
        ("folder-development.svg", PATH_CODE, &["folder-git.svg", "folder-code.svg"]),
        ("folder-recent.svg", PATH_RECENT, &[]),
    ];

    for (file, glyph, aliases) in badged {
        std::fs::write(places.join(file), render_folder_svg(accent, folder_back, Some((glyph, badge_fg))))?;
        for alias in *aliases {
            make_symlink(&places.join(alias), file)?;
        }
    }

    std::fs::write(places.join("user-trash.svg"), render_trash_svg(trash_body, trash_lid, accent, false))?;
    std::fs::write(places.join("user-trash-full.svg"), render_trash_svg(trash_body, trash_lid, accent, true))?;
    Ok(())
}

/// Render a rounded Material Design 3 file sheet SVG (48x48 viewBox) with a subtle folded
/// corner and a centered 24x24 Material Symbols glyph.
fn render_file_svg(sheet: &str, fold: &str, glyph_path: &str, glyph_color: &str) -> String {
    format!(
        "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 48 48\" width=\"48\" height=\"48\">\n\
         \x20 <path d=\"M10 10C10 7.79 11.79 6 14 6H28.17C29.23 6 30.25 6.42 31 7.17L36.83 13C37.58 13.75 38 14.77 38 15.83V38C38 40.21 36.21 42 34 42H14C11.79 42 10 40.21 10 38V10Z\" fill=\"{sheet}\"/>\n\
         \x20 <path d=\"M28 6.4V12.5C28 13.88 29.12 15 30.5 15H37.6L28 6.4Z\" fill=\"{fold}\"/>\n\
         \x20 <g transform=\"translate(15 19) scale(0.75)\"><path d=\"{glyph_path}\" fill=\"{glyph_color}\"/></g>\n\
         </svg>\n"
    )
}

/// Write Material Design 3 rounded file/MIME icons and a tonal symlink emblem so files
/// match the warm, rounded Material 3 folders instead of falling back to sharp grey sheets.
#[allow(clippy::too_many_arguments)]
fn write_mime_and_emblem_icons(
    theme_dir: &Path,
    sheet: &str,
    fold: &str,
    ink: &str,
    accent: &str,
    danger: &str,
    emblem_bg: &str,
    emblem_fg: &str,
) -> Result<()> {
    let mimes = theme_dir.join("scalable/mimetypes");
    let emblems = theme_dir.join("scalable/emblems");
    std::fs::create_dir_all(&mimes)?;
    std::fs::create_dir_all(&emblems)?;

    let path_script = "M4.5 17.5a1 1 0 0 1 0-1.4l3.6-3.6-3.6-3.6a1 1 0 1 1 1.4-1.4l4.3 4.3a1 1 0 0 1 0 1.4l-4.3 4.3a1 1 0 0 1-1.4 0zM12 17a1 1 0 0 1 1-1h6a1 1 0 1 1 0 2h-6a1 1 0 0 1-1-1z";
    let path_archive = "M6 5h12a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V7a2 2 0 0 1 2-2zm5 2v2h2V7h-2zm0 4v2h2v-2h-2zm0 4v2h2v-2h-2z";
    let path_pdf = "M7 7h10a1 1 0 1 1 0 2H7a1 1 0 1 1 0-2zm0 4.5h10a1 1 0 1 1 0 2H7a1 1 0 1 1 0-2zm0 4.5h6a1 1 0 1 1 0 2H7a1 1 0 1 1 0-2z";

    let mime_specs: &[(&str, &str, &str, &[&str])] = &[
        (
            "text-x-generic.svg",
            BADGE_DOC,
            ink,
            &[
                "text-plain.svg",
                "application-x-generic.svg",
                "application-octet-stream.svg",
                "unknown.svg",
                "text-x-readme.svg",
                "text-x-log.svg",
            ],
        ),
        (
            "application-json.svg",
            PATH_CODE,
            accent,
            &[
                "text-x-nix.svg",
                "text-rust.svg",
                "text-x-rust.svg",
                "text-x-python.svg",
                "text-x-toml.svg",
                "application-toml.svg",
                "application-x-yaml.svg",
                "text-css.svg",
                "text-html.svg",
                "application-javascript.svg",
                "text-javascript.svg",
                "application-xml.svg",
                "text-xml.svg",
                "text-x-csrc.svg",
                "text-x-chdr.svg",
                "text-x-c++src.svg",
                "text-x-makefile.svg",
                "text-markdown.svg",
            ],
        ),
        (
            "text-x-script.svg",
            path_script,
            accent,
            &["application-x-shellscript.svg", "application-x-executable.svg"],
        ),
        ("application-pdf.svg", path_pdf, danger, &[]),
        (
            "image-x-generic.svg",
            BADGE_IMAGE,
            accent,
            &["image-png.svg", "image-jpeg.svg", "image-webp.svg", "image-svg+xml.svg", "image-gif.svg"],
        ),
        ("audio-x-generic.svg", PATH_MUSIC, accent, &["audio-mpeg.svg", "audio-flac.svg", "audio-ogg.svg"]),
        ("video-x-generic.svg", BADGE_VIDEO, accent, &["video-mp4.svg", "video-x-matroska.svg", "video-webm.svg"]),
        (
            "application-x-archive.svg",
            path_archive,
            accent,
            &[
                "package-x-generic.svg",
                "application-zip.svg",
                "application-x-tar.svg",
                "application-x-compressed-tar.svg",
                "application-x-gzip.svg",
                "application-x-xz-compressed-tar.svg",
                "application-x-7z-compressed.svg",
                "application-vnd.rar.svg",
                "application-zstd.svg",
            ],
        ),
    ];

    for (file, glyph, color, aliases) in mime_specs {
        std::fs::write(mimes.join(file), render_file_svg(sheet, fold, glyph, color))?;
        for alias in *aliases {
            make_symlink(&mimes.join(alias), file)?;
        }
    }

    // Subtle tonal symlink emblem (replaces sharp black-and-white Vimix badge).
    let symlink_emblem = format!(
        "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 24 24\" width=\"24\" height=\"24\">\n\
         \x20 <circle cx=\"12\" cy=\"12\" r=\"10\" fill=\"{emblem_bg}\"/>\n\
         \x20 <path d=\"M14.2 8.2a1 1 0 0 1 1.4 0l2.7 2.7a1 1 0 0 1 0 1.4l-2.7 2.7a1 1 0 0 1-1.4-1.4l1-1H11a2 2 0 0 0-2 2v1a1 1 0 1 1-2 0v-1a4 4 0 0 1 4-4h4.2l-1-1a1 1 0 0 1 0-1.4z\" fill=\"{emblem_fg}\" fill-opacity=\"0.88\"/>\n\
         </svg>\n"
    );
    std::fs::write(emblems.join("emblem-symbolic-link.svg"), symlink_emblem)?;
    Ok(())
}

/// Render a 24x24 GTK symbolic icon SVG using the standard `#bebebe` neutral tint
/// that GTK3 and GTK4 automatically recolor to the widget's CSS foreground color.
fn render_symbolic_svg(path: &str) -> String {
    format!(
        "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 24 24\" width=\"16\" height=\"16\">\n\
         \x20 <path d=\"{path}\" fill=\"#bebebe\"/>\n\
         </svg>\n"
    )
}

/// Write Material Symbols Rounded symbolic icons for Thunar's toolbar, pathbar, sidebar,
/// and GTK FileChooser controls.
fn write_symbolic_icons(theme_dir: &Path) -> Result<()> {
    let actions = theme_dir.join("scalable/actions");
    let places = theme_dir.join("scalable/places");
    let devices = theme_dir.join("scalable/devices");
    for dir in [&actions, &places, &devices] {
        std::fs::create_dir_all(dir)?;
    }

    // Actions (toolbar, tabs, menus, dialogs).
    let action_icons: &[(&str, &str, &[&str])] = &[
        (
            "go-previous-symbolic.svg",
            "M19 11H7.83l4.88-4.88a1 1 0 1 0-1.42-1.42l-6.59 6.59a1 1 0 0 0 0 1.42l6.59 6.59a1 1 0 0 0 1.42-1.42L7.83 13H19a1 1 0 1 0 0-2z",
            &[],
        ),
        (
            "go-next-symbolic.svg",
            "M5 13h11.17l-4.88 4.88a1 1 0 0 0 1.42 1.42l6.59-6.59a1 1 0 0 0 0-1.42l-6.59-6.59a1 1 0 1 0-1.42 1.42L16.17 11H5a1 1 0 1 0 0 2z",
            &[],
        ),
        (
            "go-up-symbolic.svg",
            "M13 19V7.83l4.88 4.88a1 1 0 0 0 1.42-1.42l-6.59-6.59a1 1 0 0 0-1.42 0L4.7 11.29a1 1 0 0 0 1.42 1.42L11 7.83V19a1 1 0 1 0 2 0z",
            &[],
        ),
        (
            "go-down-symbolic.svg",
            "M11 5v11.17l-4.88-4.88a1 1 0 0 0-1.42 1.42l6.59 6.59a1 1 0 0 0 1.42 0l6.59-6.59a1 1 0 0 0-1.42-1.42L13 16.17V5a1 1 0 1 0-2 0z",
            &[],
        ),
        ("go-home-symbolic.svg", PATH_HOME_OUTLINE, &[]),
        (
            "go-jump-symbolic.svg",
            "M19 14.3a1 1 0 0 1-.29.71l-4.3 4.29a1 1 0 0 1-1.41-1.41L15.59 15H7a3 3 0 0 1-3-3V6a1 1 0 1 1 2 0v6a1 1 0 0 0 1 1h8.59L13 10.41A1 1 0 1 1 14.41 9l4.3 4.29c.19.19.29.44.29.71z",
            &[],
        ),
        (
            "view-refresh-symbolic.svg",
            "M17.65 6.35A7.96 7.96 0 0 0 12 4a8 8 0 1 0 7.73 10.05 1 1 0 0 0-1.93-.52A6 6 0 1 1 12 6c1.66 0 3.14.69 4.22 1.78L14 10h6V4l-2.35 2.35z",
            &[],
        ),
        (
            "system-search-symbolic.svg",
            "M15.5 14h-.79l-.28-.27a6.5 6.5 0 1 0-.7.7l.27.28v.79l4.25 4.25a1.05 1.05 0 0 0 1.49-1.49L15.5 14zm-6 0a4.5 4.5 0 1 1 0-9 4.5 4.5 0 0 1 0 9z",
            &["edit-find-symbolic.svg"],
        ),
        (
            "open-menu-symbolic.svg",
            "M4 7a1 1 0 0 1 1-1h14a1 1 0 1 1 0 2H5a1 1 0 0 1-1-1zm0 5a1 1 0 0 1 1-1h14a1 1 0 1 1 0 2H5a1 1 0 0 1-1-1zm0 5a1 1 0 0 1 1-1h14a1 1 0 1 1 0 2H5a1 1 0 0 1-1-1z",
            &[],
        ),
        (
            "tab-new-symbolic.svg",
            "M12 5a1 1 0 0 1 1 1v5h5a1 1 0 1 1 0 2h-5v5a1 1 0 1 1-2 0v-5H6a1 1 0 1 1 0-2h5V6a1 1 0 0 1 1-1z",
            &["list-add-symbolic.svg"],
        ),
        (
            "list-remove-symbolic.svg",
            "M6 11h12a1 1 0 1 1 0 2H6a1 1 0 1 1 0-2z",
            &[],
        ),
        (
            "window-new-symbolic.svg",
            "M5 20a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h6a1 1 0 1 1 0 2H5v12h12v-6a1 1 0 1 1 2 0v6a2 2 0 0 1-2 2H5zm10-16h5a1 1 0 0 1 1 1v5a1 1 0 1 1-2 0V7.41l-7.29 7.3a1 1 0 0 1-1.42-1.42L17.59 6H15a1 1 0 1 1 0-2z",
            &[],
        ),
        (
            "window-close-symbolic.svg",
            "M18.3 5.71a1 1 0 0 0-1.41 0L12 10.59 7.11 5.7A1 1 0 0 0 5.7 7.11L10.59 12 5.7 16.89a1 1 0 1 0 1.41 1.41L12 13.41l4.89 4.89a1 1 0 0 0 1.41-1.41L13.41 12l4.89-4.89a1 1 0 0 0 0-1.4z",
            &[],
        ),
        (
            "view-dual-symbolic.svg",
            "M5 4h5a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2zm0 2v12h5V6H5zm9-2h5a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2zm0 2v12h5V6h-5z",
            &[],
        ),
        (
            "view-grid-symbolic.svg",
            "M4 4h6a1 1 0 0 1 1 1v5a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1zm10 0h6a1 1 0 0 1 1 1v5a1 1 0 0 1-1 1h-6a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1zM4 13h6a1 1 0 0 1 1 1v5a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1v-5a1 1 0 0 1 1-1zm10 0h6a1 1 0 0 1 1 1v5a1 1 0 0 1-1 1h-6a1 1 0 0 1-1-1v-5a1 1 0 0 1 1-1z",
            &["view-list-icons-symbolic.svg"],
        ),
        (
            "view-list-symbolic.svg",
            "M4 6a1 1 0 0 1 1-1h2a1 1 0 0 1 1 1v2a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V6zm6 1a1 1 0 0 1 1-1h8a1 1 0 1 1 0 2h-8a1 1 0 0 1-1-1zm-6 4a1 1 0 0 1 1-1h2a1 1 0 0 1 1 1v2a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1v-2zm6 1a1 1 0 0 1 1-1h8a1 1 0 1 1 0 2h-8a1 1 0 0 1-1-1zm-6 4a1 1 0 0 1 1-1h2a1 1 0 0 1 1 1v2a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1v-2zm6 1a1 1 0 0 1 1-1h8a1 1 0 1 1 0 2h-8a1 1 0 0 1-1-1z",
            &["view-list-details-symbolic.svg"],
        ),
        (
            "view-list-compact-symbolic.svg",
            "M4 5a1 1 0 0 1 1-1h5a1 1 0 0 1 1 1v3a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V5zm9 0a1 1 0 0 1 1-1h5a1 1 0 0 1 1 1v3a1 1 0 0 1-1 1h-5a1 1 0 0 1-1-1V5zM4 11a1 1 0 0 1 1-1h5a1 1 0 0 1 1 1v3a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1v-3zm9 0a1 1 0 0 1 1-1h5a1 1 0 0 1 1 1v3a1 1 0 0 1-1 1h-5a1 1 0 0 1-1-1v-3zM4 17a1 1 0 0 1 1-1h5a1 1 0 0 1 1 1v2a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1v-2zm9 0a1 1 0 0 1 1-1h5a1 1 0 0 1 1 1v2a1 1 0 0 1-1 1h-5a1 1 0 0 1-1-1v-2z",
            &["view-compact-symbolic.svg"],
        ),
        (
            "folder-new-symbolic.svg",
            "M4 6a2 2 0 0 1 2-2h4.17a2 2 0 0 1 1.42.59L13 6h5a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6zm8 4a1 1 0 0 0-1 1v2H9a1 1 0 1 0 0 2h2v2a1 1 0 1 0 2 0v-2h2a1 1 0 1 0 0-2h-2v-2a1 1 0 0 0-1-1z",
            &[],
        ),
        (
            "document-edit-symbolic.svg",
            "M4 17.25V20h2.75L17.81 8.94l-2.75-2.75L4 17.25zm16.71-9.54a1 1 0 0 0 0-1.41l-2-2a1 1 0 0 0-1.41 0l-1.54 1.54 3.41 3.41 1.54-1.54z",
            &[],
        ),
        ("document-new-symbolic.svg", PATH_DOC, &["document-properties-symbolic.svg"]),
        ("document-open-recent-symbolic.svg", PATH_RECENT, &[]),
        (
            "edit-undo-symbolic.svg",
            "M7.83 11H15a5 5 0 0 1 0 10h-3a1 1 0 1 1 0-2h3a3 3 0 1 0 0-6H7.83l2.88 2.88a1 1 0 0 1-1.42 1.42l-4.59-4.59a1 1 0 0 1 0-1.42l4.59-4.59a1 1 0 1 1 1.42 1.42L7.83 11z",
            &[],
        ),
        (
            "edit-redo-symbolic.svg",
            "M16.17 11H9a5 5 0 0 0 0 10h3a1 1 0 1 0 0-2H9a3 3 0 1 1 0-6h7.17l-2.88 2.88a1 1 0 0 0 1.42 1.42l4.59-4.59a1 1 0 0 0 0-1.42l-4.59-4.59a1 1 0 1 0-1.42 1.42L16.17 11z",
            &[],
        ),
        (
            "edit-copy-symbolic.svg",
            "M9 18a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H9zm0-2h9V4H9v12zm-4 6a2 2 0 0 1-2-2V7a1 1 0 1 1 2 0v13h10a1 1 0 1 1 0 2H5z",
            &[],
        ),
        (
            "edit-cut-symbolic.svg",
            "M6 19a3 3 0 1 1 2.24-5l1.76-1.76-1.76-1.76A3 3 0 1 1 9 8.24L12 11.24l6.29-6.3a1 1 0 1 1 1.42 1.42L13.41 12.66l6.3 6.29a1 1 0 0 1-1.42 1.42L12 14.07l-3 3A3 3 0 0 1 6 19zm0-10a1 1 0 1 0 0-2 1 1 0 0 0 0 2zm0 8a1 1 0 1 0 0-2 1 1 0 0 0 0 2z",
            &[],
        ),
        (
            "edit-paste-symbolic.svg",
            "M7 21a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h2.18A3 3 0 0 1 14.82 4H17a2 2 0 0 1 2 2v13a2 2 0 0 1-2 2H7zm0-2h10V6h-2v1a1 1 0 0 1-1 1h-4a1 1 0 0 1-1-1V6H7v13zm5-14a1 1 0 1 0 0-2 1 1 0 0 0 0 2z",
            &[],
        ),
        (
            "edit-delete-symbolic.svg",
            "M7 21a2 2 0 0 1-2-2V7H4a1 1 0 1 1 0-2h4V4a1 1 0 0 1 1-1h6a1 1 0 0 1 1 1v1h4a1 1 0 1 1 0 2h-1v12a2 2 0 0 1-2 2H7zm0-2h10V7H7v12zm3-2a1 1 0 0 1-1-1v-6a1 1 0 1 1 2 0v6a1 1 0 0 1-1 1zm4 0a1 1 0 0 1-1-1v-6a1 1 0 1 1 2 0v6a1 1 0 0 1-1 1z",
            &[],
        ),
        (
            "edit-clear-symbolic.svg",
            "M19 5a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H8.59a2 2 0 0 1-1.42-.59l-4.58-4.58a2.59 2.59 0 0 1 0-3.66l4.58-4.58A2 2 0 0 1 8.59 5H19zm-7.59 7 2.3 2.29a1 1 0 1 0 1.41-1.41L12.83 10.6l2.29-2.3a1 1 0 1 0-1.41-1.41L11.41 9.17 9.12 6.88a1 1 0 0 0-1.41 1.41L10 10.59l-2.29 2.29a1 1 0 1 0 1.41 1.41L11.41 12z",
            &[],
        ),
        (
            "zoom-in-symbolic.svg",
            "M15.5 14h-.79l-.28-.27a6.5 6.5 0 1 0-.7.7l.27.28v.79l4.25 4.25a1.05 1.05 0 0 0 1.49-1.49L15.5 14zm-6 0a4.5 4.5 0 1 1 0-9 4.5 4.5 0 0 1 0 9zm-.75-5.25H7a.75.75 0 0 0 0 1.5h1.75V12a.75.75 0 0 0 1.5 0v-1.75H12a.75.75 0 0 0 0-1.5h-1.75V7a.75.75 0 0 0-1.5 0v1.75z",
            &[],
        ),
        (
            "zoom-out-symbolic.svg",
            "M15.5 14h-.79l-.28-.27a6.5 6.5 0 1 0-.7.7l.27.28v.79l4.25 4.25a1.05 1.05 0 0 0 1.49-1.49L15.5 14zm-6 0a4.5 4.5 0 1 1 0-9 4.5 4.5 0 0 1 0 9zM7 9.5a.75.75 0 0 1 .75-.75h3.5a.75.75 0 0 1 0 1.5h-3.5A.75.75 0 0 1 7 9.5z",
            &[],
        ),
        (
            "zoom-original-symbolic.svg",
            "M5 5h3a1 1 0 1 1 0 2H7v1a1 1 0 1 1-2 0V5zm11 0h3v3a1 1 0 1 1-2 0V7h-1a1 1 0 1 1 0-2zM5 16a1 1 0 1 1 2 0v1h1a1 1 0 1 1 0 2H5v-3zm12 1v-1a1 1 0 1 1 2 0v3h-3a1 1 0 1 1 0-2h1zM9 11a3 3 0 1 1 6 0 3 3 0 0 1-6 0z",
            &[],
        ),
        (
            "pan-start-symbolic.svg",
            "M14.71 16.29a1 1 0 0 1-1.42 0l-3.59-3.59a1 1 0 0 1 0-1.41l3.59-3.59a1 1 0 0 1 1.42 1.41L11.83 12l2.88 2.88a1 1 0 0 1 0 1.41z",
            &[],
        ),
        (
            "pan-end-symbolic.svg",
            "M9.29 16.29a1 1 0 0 1 0-1.41L12.17 12 9.29 9.12a1 1 0 1 1 1.42-1.41l3.59 3.59a1 1 0 0 1 0 1.41l-3.59 3.59a1 1 0 0 1-1.42 0z",
            &[],
        ),
        (
            "pan-up-symbolic.svg",
            "M7.71 14.71a1 1 0 0 1 0-1.42l3.59-3.59a1 1 0 0 1 1.41 0l3.59 3.59a1 1 0 1 1-1.41 1.42L12 11.83l-2.88 2.88a1 1 0 0 1-1.41 0z",
            &[],
        ),
        (
            "pan-down-symbolic.svg",
            "M7.71 9.29a1 1 0 0 1 1.41 0L12 12.17l2.88-2.88a1 1 0 1 1 1.41 1.42l-3.59 3.59a1 1 0 0 1-1.41 0L7.71 10.7a1 1 0 0 1 0-1.41z",
            &[],
        ),
        (
            "media-eject-symbolic.svg",
            "M6 17h12a1 1 0 1 1 0 2H6a1 1 0 1 1 0-2zm6-11.5 5.4 7.2a1 1 0 0 1-.8 1.6H7.4a1 1 0 0 1-.8-1.6L12 5.5z",
            &[],
        ),
    ];

    for (file, path, aliases) in action_icons {
        std::fs::write(actions.join(file), render_symbolic_svg(path))?;
        for alias in *aliases {
            make_symlink(&actions.join(alias), file)?;
        }
    }

    // Sidebar places symbolic icons.
    let place_icons: &[(&str, &str, &[&str])] = &[
        ("user-home-symbolic.svg", PATH_HOME_OUTLINE, &[]),
        ("user-desktop-symbolic.svg", PATH_DESKTOP, &[]),
        (
            "folder-symbolic.svg",
            "M4 6a2 2 0 0 1 2-2h4.17a2 2 0 0 1 1.42.59L13 6h5a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6zm2 0v12h12V8h-5.83l-1.42-1.41L10.17 6H6z",
            &["inode-directory-symbolic.svg"],
        ),
        ("folder-documents-symbolic.svg", PATH_DOC, &[]),
        ("folder-download-symbolic.svg", PATH_DOWNLOAD, &[]),
        ("folder-pictures-symbolic.svg", PATH_IMAGE, &[]),
        ("folder-music-symbolic.svg", PATH_MUSIC, &[]),
        ("folder-videos-symbolic.svg", PATH_VIDEO, &[]),
        ("folder-templates-symbolic.svg", PATH_TEMPLATES, &[]),
        ("folder-publicshare-symbolic.svg", PATH_GROUP, &[]),
        ("folder-remote-symbolic.svg", PATH_CLOUD, &[]),
        ("user-bookmarks-symbolic.svg", PATH_BOOKMARK, &[]),
        (
            "user-trash-symbolic.svg",
            "M7 21a2 2 0 0 1-2-2V7H4a1 1 0 1 1 0-2h4V4a1 1 0 0 1 1-1h6a1 1 0 0 1 1 1v1h4a1 1 0 1 1 0 2h-1v12a2 2 0 0 1-2 2H7zm0-2h10V7H7v12z",
            &[],
        ),
        (
            "user-trash-full-symbolic.svg",
            "M7 21a2 2 0 0 1-2-2V7H4a1 1 0 1 1 0-2h4V4a1 1 0 0 1 1-1h6a1 1 0 0 1 1 1v1h4a1 1 0 1 1 0 2h-1v12a2 2 0 0 1-2 2H7z",
            &[],
        ),
        (
            "network-workgroup-symbolic.svg",
            "M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20zm6.93 9h-2.95a15.65 15.65 0 0 0-1.38-5.01A8.03 8.03 0 0 1 18.93 11zM12 4.04c.83 1.2 1.48 2.53 1.91 3.96h-3.82c.43-1.43 1.08-2.76 1.91-3.96zM5.07 13h2.95c.14 1.75.6 3.45 1.38 5.01A8.03 8.03 0 0 1 5.07 13zm2.95-2H5.07a8.03 8.03 0 0 1 4.33-5.01A15.65 15.65 0 0 0 8.02 11zM12 19.96c-.83-1.2-1.48-2.53-1.91-3.96h3.82c-.43 1.43-1.08 2.76-1.91 3.96zM14.34 14H9.66a13.6 13.6 0 0 1 0-4h4.68a13.6 13.6 0 0 1 0 4zm.26 4.01c.78-1.56 1.24-3.26 1.38-5.01h2.95a8.03 8.03 0 0 1-4.33 5.01z",
            &["network-server-symbolic.svg"],
        ),
    ];

    for (file, path, aliases) in place_icons {
        std::fs::write(places.join(file), render_symbolic_svg(path))?;
        for alias in *aliases {
            make_symlink(&places.join(alias), file)?;
        }
    }

    // Sidebar devices symbolic icons.
    let device_icons: &[(&str, &str, &[&str])] = &[
        (
            "drive-harddisk-symbolic.svg",
            "M4 17a2 2 0 0 1-2-2v-3a2 2 0 0 1 2-2h16a2 2 0 0 1 2 2v3a2 2 0 0 1-2 2H4zm2-2.5a1 1 0 1 0 0-2 1 1 0 0 0 0 2zm4 0h8a1 1 0 1 0 0-2h-8a1 1 0 1 0 0 2zM5.2 8 7.5 4.8A2 2 0 0 1 9.1 4h5.8a2 2 0 0 1 1.6.8L18.8 8H5.2z",
            &["drive-harddisk-solidstate-symbolic.svg", "drive-harddisk-system-symbolic.svg"],
        ),
        (
            "drive-removable-media-symbolic.svg",
            "M12 2a1 1 0 0 1 1 1v9.59l2.3-2.3V8.5a1.5 1.5 0 1 1 2 0v2.2a2 2 0 0 1-.59 1.42L13 15.83v1.34a2.5 2.5 0 1 1-2 0v-3.34l-3.71-3.71A2 2 0 0 1 6.7 8.7V7h-1V5h4v2h-1v1.7l2.3 2.3V3a1 1 0 0 1 1-1z",
            &["drive-removable-media-usb-symbolic.svg", "drive-harddisk-usb-symbolic.svg"],
        ),
        (
            "drive-optical-symbolic.svg",
            "M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20zm0 13a3 3 0 1 1 0-6 3 3 0 0 1 0 6z",
            &[],
        ),
        ("computer-symbolic.svg", PATH_DESKTOP, &[]),
    ];

    for (file, path, aliases) in device_icons {
        std::fs::write(devices.join(file), render_symbolic_svg(path))?;
        for alias in *aliases {
            make_symlink(&devices.join(alias), file)?;
        }
    }

    Ok(())
}

/// Recolor the custom minimal app icon templates and alias the desktop icon names.
fn recolor_app_icons(theme_dir: &Path, accent: &str) -> Result<()> {
    let Some(src_dir) = app_icons_dir() else {
        return Ok(());
    };
    let mut templates = Vec::new();
    for entry in std::fs::read_dir(&src_dir)
        .with_context(|| format!("failed to read {}", src_dir.display()))?
    {
        let entry = entry?;
        let name = entry.file_name().to_string_lossy().into_owned();
        if name.starts_with("lomo-app-") && name.ends_with(".svg") {
            templates.push(name);
        }
    }
    templates.sort();
    for size_dir in ["48x48/apps", "64x64/apps", "scalable/apps"] {
        let dest_dir = theme_dir.join(size_dir);
        std::fs::create_dir_all(&dest_dir)?;
        for template in &templates {
            let svg = std::fs::read_to_string(src_dir.join(template))?;
            std::fs::write(dest_dir.join(template), svg.replace("__ACCENT__", accent))?;
        }
        for (alias, target) in APP_ICON_ALIASES {
            make_symlink(&dest_dir.join(alias), target)?;
        }
    }
    Ok(())
}

/// Create or replace a relative symlink inside the generated icon theme.
fn make_symlink(link: &Path, target: &str) -> Result<()> {
    if link.exists() || link.is_symlink() {
        std::fs::remove_file(link).ok();
    }
    symlink(target, link)
        .with_context(|| format!("failed to symlink {} -> {}", link.display(), target))
}

/// Generate `index.theme` per the freedesktop icon theme specification.
fn write_index_theme(theme_dir: &Path, parent: &str) -> Result<()> {
    let mut dirs: Vec<String> = Vec::new();
    for entry in std::fs::read_dir(theme_dir)? {
        let entry = entry?;
        if !entry.path().is_dir() {
            continue;
        }
        let size = entry.file_name().to_string_lossy().into_owned();
        for ctx in ["actions", "apps", "devices", "emblems", "mimetypes", "places"] {
            if theme_dir.join(&size).join(ctx).is_dir() {
                dirs.push(format!("{size}/{ctx}"));
            }
        }
    }
    dirs.sort();

    let inherits = if parent.eq_ignore_ascii_case("Adwaita") {
        format!("{parent},hicolor")
    } else {
        format!("{parent},Adwaita,hicolor")
    };

    let mut out = format!("[Icon Theme]\nName={THEME_NAME}\n");
    out.push_str("Comment=Material 3 folders, Material Symbols Rounded UI icons, and minimal Lomo app icons\n");
    out.push_str(&format!("Inherits={inherits}\n"));
    out.push_str(&format!("Directories={}\n", dirs.join(",")));
    for dir in &dirs {
        let (size, ctx) = dir.split_once('/').expect("dir is size/context");
        let context = match ctx {
            "apps" => "Applications",
            "actions" => "Actions",
            "devices" => "Devices",
            "emblems" => "Emblems",
            "mimetypes" => "MimeTypes",
            "places" => "Places",
            other => other,
        };
        out.push_str(&format!("\n[{dir}]\nContext={context}\n"));
        if size == "scalable" {
            out.push_str("Size=48\nMinSize=16\nMaxSize=512\nType=Scalable\n");
        } else {
            let width = size.split('x').next().unwrap_or(size);
            out.push_str(&format!("Size={width}\nType=Fixed\n"));
        }
    }
    std::fs::write(theme_dir.join("index.theme"), out)?;
    Ok(())
}

/// Refresh the GTK icon cache. Never fatal on headless hosts without `gtk-update-icon-cache`.
#[allow(clippy::disallowed_methods)] // one-shot step: waits for a short local tool by design
fn update_icon_cache(theme_dir: &Path) {
    match std::process::Command::new("gtk-update-icon-cache")
        .arg("-f")
        .arg(theme_dir)
        .status()
    {
        Ok(status) if status.success() => {}
        _ => eprintln!("warning: gtk-update-icon-cache failed; continuing"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn folder_svg_embeds_front_back_and_badge_colors() {
        let plain = render_folder_svg("#7aa2f7", "#486094", None);
        assert!(plain.contains("fill=\"#7aa2f7\""));
        assert!(plain.contains("fill=\"#486094\""));
        assert!(!plain.contains("<g "));

        let badged = render_folder_svg("#7aa2f7", "#486094", Some((PATH_DOC, "#0e0e10")));
        assert!(badged.contains("fill=\"#0e0e10\""));
        assert!(badged.contains(PATH_DOC));
    }

    #[test]
    fn symbolic_svg_uses_gtk_neutral_tint() {
        let svg = render_symbolic_svg(PATH_HOME);
        assert!(svg.contains("fill=\"#bebebe\""));
        assert!(svg.contains("viewBox=\"0 0 24 24\""));
    }
}
