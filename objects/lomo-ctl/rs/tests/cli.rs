//! CLI integration tests: run the compiled `lomo-ctl` binary against an
//! isolated HOME/XDG_CONFIG_HOME/XDG_CACHE_HOME sandbox and assert on the
//! observable outputs (palette JSON, Active Theme JSON, rendered targets).
#![allow(clippy::disallowed_methods)] // tests wait on their own short-lived child processes

use std::path::{Path, PathBuf};
use std::process::{Command, Output};

use serde_json::Value;
use tempfile::TempDir;

const BIN: &str = env!("CARGO_BIN_EXE_lomo-ctl");

fn fixture_wallpaper() -> PathBuf {
    let path = Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../../../home/assets/wallpapers/scuro-1.jpg");
    assert!(path.is_file(), "fixture wallpaper missing: {}", path.display());
    path
}

struct Sandbox {
    #[allow(dead_code)]
    home: TempDir,
    home_path: PathBuf,
    palettes: PathBuf,
}

impl Sandbox {
    fn new() -> Self {
        let home = TempDir::new().expect("temp dir");
        let home_path = home.path().to_path_buf();
        let palettes = home_path.join("palettes");
        Sandbox { home, home_path, palettes }
    }

    fn command(&self) -> Command {
        let mut cmd = Command::new(BIN);
        // Isolated environment: nothing touches the real user's files or
        // session. DBUS points nowhere so dconf attempts fail harmlessly.
        cmd.env("HOME", &self.home_path)
            .env("XDG_CONFIG_HOME", self.home_path.join(".config"))
            .env("XDG_CACHE_HOME", self.home_path.join(".cache"))
            .env("XDG_DATA_HOME", self.home_path.join(".local/share"))
            .env("XDG_RUNTIME_DIR", self.home_path.join("runtime"))
            .env("DBUS_SESSION_BUS_ADDRESS", "unix:path=/nonexistent")
            .env_remove("LOMO_PALETTE_DIR")
            .env_remove("LOMO_BASE_ICONS_DIR")
            .env_remove("PAPIRUS_ICONS_DIR")
            .env_remove("LOMO_ICONS_DIR")
            .env_remove("LOMO_BACKLIGHT_DIR")
            .env_remove("LOMO_OSD_FILE")
            .env_remove("LOMO_THEME_SWITCHER_FILE");
        cmd
    }

    fn config(&self, rest: &str) -> PathBuf {
        self.home_path.join(".config").join(rest)
    }

    fn cache(&self, rest: &str) -> PathBuf {
        self.home_path.join(".cache").join(rest)
    }
}

fn run(cmd: &mut Command) -> Output {
    let output = cmd.output().expect("run lomo-ctl");
    if !output.status.success() {
        panic!(
            "lomo-ctl failed ({}):\nstdout: {}\nstderr: {}",
            output.status,
            String::from_utf8_lossy(&output.stdout),
            String::from_utf8_lossy(&output.stderr),
        );
    }
    output
}

fn read_json(path: &Path) -> Value {
    let raw = std::fs::read_to_string(path)
        .unwrap_or_else(|e| panic!("reading {}: {e}", path.display()));
    serde_json::from_str(&raw).unwrap_or_else(|e| panic!("parsing {}: {e}", path.display()))
}

const TOKENS: &[&str] = &[
    "bg", "surface", "surfaceHigh", "fg", "fgMuted", "accent", "accentFg",
    "secondary", "secondaryFg", "border", "borderMuted", "error", "errorFg",
];

fn assert_valid_mode_tokens(mode: &Value, polarity: &str) {
    let obj = mode
        .as_object()
        .unwrap_or_else(|| panic!("`{polarity}` must be an object"));
    for token in TOKENS {
        let value = obj
            .get(*token)
            .unwrap_or_else(|| panic!("`{polarity}.{token}` missing"))
            .as_str()
            .unwrap_or_else(|| panic!("`{polarity}.{token}` must be a string"));
        assert_eq!(
            value.len(),
            7,
            "`{polarity}.{token}` must be `#rrggbb`: {value}"
        );
        assert!(value.starts_with('#'), "`{polarity}.{token}`: {value}");
        assert!(
            value[1..].chars().all(|c| c.is_ascii_hexdigit()),
            "`{polarity}.{token}`: {value}"
        );
        assert_eq!(
            value,
            value.to_ascii_lowercase(),
            "`{polarity}.{token}` must be lowercase: {value}"
        );
    }
    let ansi = obj
        .get("ansi")
        .unwrap_or_else(|| panic!("`{polarity}.ansi` missing"))
        .as_array()
        .unwrap_or_else(|| panic!("`{polarity}.ansi` must be an array"));
    assert_eq!(ansi.len(), 16, "`{polarity}.ansi` must have 16 entries");
}

/// No key anywhere in the palette may match `on<Capital>`: QML `JsonAdapter`
/// parses those as signal handlers.
fn assert_no_on_capital_keys(value: &Value) {
    match value {
        Value::Object(map) => {
            for (key, child) in map {
                let mut chars = key.chars();
                let is_on_capital = key.starts_with("on")
                    && matches!(chars.nth(2), Some(c) if c.is_ascii_uppercase());
                assert!(!is_on_capital, "forbidden `on<Capital>` key: {key}");
                assert_no_on_capital_keys(child);
            }
        }
        Value::Array(items) => items.iter().for_each(assert_no_on_capital_keys),
        _ => {}
    }
}

fn import(sb: &Sandbox, name: &str) {
    run(sb.command().args([
        "theme", "import",
    ]).arg(fixture_wallpaper()).arg(name).arg("--dir").arg(&sb.palettes));
}

#[test]
fn import_writes_canonical_palette_json() {
    let sb = Sandbox::new();
    import(&sb, "test-import");

    let path = sb.palettes.join("test-import.json");
    let palette = read_json(&path);
    assert_no_on_capital_keys(&palette);

    assert_eq!(palette["name"], "test-import");
    assert_eq!(palette["scheme"], "tonal-spot");
    let wallpaper = palette["wallpaper"].as_str().unwrap();
    assert!(Path::new(wallpaper).is_file(), "wallpaper must be absolute and exist");

    assert_valid_mode_tokens(&palette["dark"], "dark");
    assert_valid_mode_tokens(&palette["light"], "light");
    assert_ne!(palette["dark"]["bg"], palette["light"]["bg"]);
}

#[test]
fn import_scheme_flag_lands_in_metadata() {
    let sb = Sandbox::new();
    run(sb
        .command()
        .args(["theme", "import"])
        .arg(fixture_wallpaper())
        .arg("content-palette")
        .args(["--scheme", "content"])
        .arg("--dir")
        .arg(&sb.palettes));

    let palette = read_json(&sb.palettes.join("content-palette.json"));
    assert_eq!(palette["scheme"], "content");
}

#[test]
fn import_rejects_unknown_scheme() {
    let sb = Sandbox::new();
    let out = sb
        .command()
        .args(["theme", "import"])
        .arg(fixture_wallpaper())
        .arg("bad")
        .args(["--scheme", "bogus"])
        .arg("--dir")
        .arg(&sb.palettes)
        .output()
        .unwrap();
    assert!(!out.status.success());
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(stderr.contains("tonal-spot"), "stderr should list schemes: {stderr}");
    assert!(!sb.palettes.join("bad.json").exists());
}

#[test]
fn import_rejects_missing_wallpaper() {
    let sb = Sandbox::new();
    let out = sb
        .command()
        .args(["theme", "import"])
        .arg("/nonexistent/wall.jpg")
        .arg("missing")
        .arg("--dir")
        .arg(&sb.palettes)
        .output()
        .unwrap();
    assert!(!out.status.success());
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(stderr.contains("wallpaper"), "stderr should mention the wallpaper: {stderr}");
}

#[test]
fn apply_renders_targets_and_active_theme() {
    let sb = Sandbox::new();
    import(&sb, "render-test");

    run(sb
        .command()
        .args(["theme", "apply", "render-test", "dark"])
        .arg("--dir")
        .arg(&sb.palettes)
        .arg("--skip-reloads"));

    // Active Theme JSON: metadata plus flattened tokens of the polarity.
    let current_path = sb.cache("theme/current.json");
    let current = read_json(&current_path);
    assert_eq!(current["name"], "render-test");
    assert_eq!(current["mode"], "dark");
    assert_eq!(current["scheme"], "tonal-spot");
    let wallpaper_path = current["wallpaperPath"].as_str().unwrap();
    assert!(Path::new(wallpaper_path).is_file());
    assert_eq!(current["wallpaper"], "scuro-1.jpg");

    let palette = read_json(&sb.palettes.join("render-test.json"));
    for token in TOKENS {
        assert_eq!(
            current[*token], palette["dark"][*token],
            "flattened `{token}` must match the palette's dark token"
        );
    }
    assert_eq!(current["ansi"][0], palette["dark"]["ansi"][0]);

    // Theme Targets.
    let niri = std::fs::read_to_string(sb.config("niri/lomo/colors.kdl")).unwrap();
    assert!(niri.contains(&format!("active-color   \"{}\"", palette["dark"]["accent"].as_str().unwrap())));
    assert!(niri.contains("include"));
    // Window box: a ring for every window (a rule with no `match`), in the notch surface
    // colour (pure black in dark).
    assert!(niri.contains("window-rule {\n    geometry-corner-radius"));
    assert!(niri.contains("active-color \"#000000\""));

    let ghostty = std::fs::read_to_string(sb.config("ghostty/themes/lomo")).unwrap();
    // Dark polarity follows the notch (pure AMOLED black) one card tone up, so a terminal
    // reads as a card inside the window box's black ring.
    let ghostty_bg = ghostty
        .lines()
        .find_map(|l| l.strip_prefix("background = "))
        .expect("ghostty background");
    assert_ne!(ghostty_bg, "#000000");
    assert!(ghostty_bg.starts_with('#'));
    assert!(ghostty.contains("palette = 15="));

    for gtk in ["gtk-3.0/lomo/colors.css", "gtk-4.0/lomo/colors.css"] {
        let css = std::fs::read_to_string(sb.config(gtk)).unwrap();
        assert!(css.contains("@define-color accent_bg_color @n_accent;"));
        assert!(css.contains("@define-color window_bg_color @n_window;"));
        assert!(
            css.contains(&format!("@define-color n_window {ghostty_bg};")),
            "GTK window body must equal the terminal background ({ghostty_bg}):\n{css}"
        );
        assert!(css.contains("@define-color n_block #"));
        assert!(css.contains("@define-color n_well #"));
    }
}

#[test]
fn apply_light_mode_flips_active_theme() {
    let sb = Sandbox::new();
    import(&sb, "light-test");

    run(sb
        .command()
        .args(["theme", "apply", "light-test", "light"])
        .arg("--dir")
        .arg(&sb.palettes)
        .arg("--skip-reloads"));

    let current = read_json(&sb.cache("theme/current.json"));
    assert_eq!(current["mode"], "light");
    let palette = read_json(&sb.palettes.join("light-test.json"));
    assert_eq!(current["bg"], palette["light"]["bg"]);
    assert_eq!(current["fg"], palette["light"]["fg"]);
}

#[test]
fn apply_tolerates_missing_optional_tools() {
    // No --skip-reloads, but PATH is empty: dconf and kill are unavailable.
    // Applying must still succeed (optional targets never fail the pass).
    let sb = Sandbox::new();
    import(&sb, "no-tools");

    let mut cmd = sb.command();
    cmd.args(["theme", "apply", "no-tools", "dark"])
        .arg("--dir")
        .arg(&sb.palettes)
        .env("PATH", "");
    let out = cmd.output().unwrap();
    assert!(
        out.status.success(),
        "apply must tolerate missing dconf/ghostty:\n{}",
        String::from_utf8_lossy(&out.stderr)
    );
    assert!(sb.cache("theme/current.json").is_file());
}

#[test]
fn apply_is_idempotent() {
    let sb = Sandbox::new();
    import(&sb, "idempotent");

    for _ in 0..2 {
        run(sb
            .command()
            .args(["theme", "apply", "idempotent", "dark"])
            .arg("--dir")
            .arg(&sb.palettes)
            .arg("--skip-reloads"));
    }

    let current_raw = std::fs::read_to_string(sb.cache("theme/current.json")).unwrap();
    let current: Value = serde_json::from_str(&current_raw).unwrap();
    assert_eq!(current["name"], "idempotent");
    let palette = read_json(&sb.palettes.join("idempotent.json"));
    assert_eq!(palette["name"], "idempotent");
}

#[test]
fn apply_missing_palette_leaves_state_untouched() {
    let sb = Sandbox::new();
    // A pre-existing Active Theme must survive a failed apply untouched:
    // the palette is parsed and validated before anything is written.
    let current_path = sb.cache("theme/current.json");
    std::fs::create_dir_all(current_path.parent().unwrap()).unwrap();
    std::fs::write(&current_path, "sentinel").unwrap();

    let out = sb
        .command()
        .args(["theme", "apply", "does-not-exist", "dark"])
        .arg("--dir")
        .arg(&sb.palettes)
        .arg("--skip-reloads")
        .output()
        .unwrap();
    assert!(!out.status.success());
    assert_eq!(std::fs::read_to_string(&current_path).unwrap(), "sentinel");
    assert!(!sb.config("niri/lomo/colors.kdl").exists());
}

#[test]
fn apply_missing_wallpaper_aborts_before_writes() {
    // Valid tokens but a wallpaper that does not exist: nothing may be
    // written, including the Active Theme JSON.
    let sb = Sandbox::new();
    std::fs::create_dir_all(&sb.palettes).unwrap();
    let palette_json = serde_json::json!({
        "name": "missing-wallpaper",
        "wallpaper": "/nonexistent/wall.jpg",
        "scheme": "tonal-spot",
        "dark": valid_tokens(),
        "light": valid_tokens(),
    });
    std::fs::write(
        sb.palettes.join("missing-wallpaper.json"),
        serde_json::to_string_pretty(&palette_json).unwrap(),
    )
    .unwrap();

    let current_path = sb.cache("theme/current.json");
    std::fs::create_dir_all(current_path.parent().unwrap()).unwrap();
    std::fs::write(&current_path, "sentinel").unwrap();

    let out = sb
        .command()
        .args(["theme", "apply", "missing-wallpaper", "dark"])
        .arg("--dir")
        .arg(&sb.palettes)
        .arg("--skip-reloads")
        .output()
        .unwrap();
    assert!(!out.status.success());
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(stderr.contains("wallpaper"), "stderr should name the wallpaper: {stderr}");
    assert_eq!(std::fs::read_to_string(&current_path).unwrap(), "sentinel");
    assert!(!sb.config("niri/lomo/colors.kdl").exists());
}

/// A valid `ModeTokens` object for hand-built palettes in tests.
fn valid_tokens() -> Value {
    serde_json::json!({
        "bg": "#101417", "surface": "#1c2024", "surfaceHigh": "#262a2e",
        "fg": "#e0e3e8", "fgMuted": "#9aa4b2", "accent": "#7aa2f7", "accentFg": "#0f1115",
        "secondary": "#bb9af7", "secondaryFg": "#0f1115", "border": "#2d3545",
        "borderMuted": "#1f2532", "error": "#f7768e", "errorFg": "#0f1115",
        "ansi": ["#15161e", "#f7768e", "#c0caf5", "#ff9e64", "#db4b4b", "#bb9af7",
                 "#7dcfff", "#a9b1d6", "#414868", "#ff7a93", "#9ece6a", "#e0af68",
                 "#7aa2f7", "#bb9af7", "#89ddff", "#c0caf5"]
    })
}

/// A distinct light polarity so tests can tell the two apart.
fn valid_light_tokens() -> Value {
    serde_json::json!({
        "bg": "#f5f7fa", "surface": "#ffffff", "surfaceHigh": "#e9edf4",
        "fg": "#1a1f29", "fgMuted": "#596373", "accent": "#2e64d8", "accentFg": "#ffffff",
        "secondary": "#7847c7", "secondaryFg": "#ffffff", "border": "#cbd3e1",
        "borderMuted": "#dde3ee", "error": "#c9344c", "errorFg": "#ffffff",
        "ansi": ["#1a1f29", "#c9344c", "#76ce93", "#b64517", "#2e64d8", "#7847c7",
                 "#1f6f8b", "#10121a", "#52606d", "#e19292", "#757d74", "#a38e51",
                 "#1c2c76", "#53397e", "#1f665f", "#e6eefc"]
    })
}

/// Write a hand-built palette with known, distinct dark and light accents.
fn write_hand_palette(sb: &Sandbox, name: &str) {
    std::fs::create_dir_all(&sb.palettes).unwrap();
    let palette = serde_json::json!({
        "name": name,
        "wallpaper": fixture_wallpaper(),
        "scheme": "tonal-spot",
        "dark": valid_tokens(),
        "light": valid_light_tokens(),
    });
    std::fs::write(
        sb.palettes.join(format!("{name}.json")),
        serde_json::to_string_pretty(&palette).unwrap(),
    )
    .unwrap();
}

#[test]
fn apply_rejects_invalid_palette_tokens() {
    let sb = Sandbox::new();
    std::fs::create_dir_all(&sb.palettes).unwrap();
    std::fs::write(
        sb.palettes.join("broken.json"),
        r##"{
  "name": "broken",
  "wallpaper": "/nonexistent.jpg",
  "scheme": "tonal-spot",
  "dark": { "bg": "not-a-color", "surface": "#161920", "surfaceHigh": "#1e232d",
            "fg": "#e6edf3", "fgMuted": "#9aa4b2", "accent": "#7aa2f7", "accentFg": "#0f1115",
            "secondary": "#bb9af7", "secondaryFg": "#0f1115", "border": "#2d3545",
            "borderMuted": "#1f2532", "error": "#f7768e", "errorFg": "#0f1115",
            "ansi": ["#15161e", "#f7768e", "#c0caf5", "#ff9e64", "#db4b4b", "#bb9af7",
                     "#7dcfff", "#a9b1d6", "#414868", "#ff7a93", "#9ece6a", "#e0af68",
                     "#7aa2f7", "#bb9af7", "#89ddff", "#c0caf5"] },
  "light": { "bg": "#f5f7fa", "surface": "#ffffff", "surfaceHigh": "#e9edf4",
             "fg": "#1a1f29", "fgMuted": "#596373", "accent": "#2e64d8", "accentFg": "#ffffff",
             "secondary": "#7847c7", "secondaryFg": "#ffffff", "border": "#cbd3e1",
             "borderMuted": "#dde3ee", "error": "#c9344c", "errorFg": "#ffffff",
             "ansi": ["#1a1f29", "#c9344c", "#76ce93", "#b64517", "#2e64d8", "#7847c7",
                      "#1f6f8b", "#10121a", "#52606d", "#e19292", "#757d74", "#a38e51",
                      "#1c2c76", "#53397e", "#1f665f", "#e6eefc"] }
}"##,
    )
    .unwrap();

    let out = sb
        .command()
        .args(["theme", "apply", "broken", "dark"])
        .arg("--dir")
        .arg(&sb.palettes)
        .arg("--skip-reloads")
        .output()
        .unwrap();
    assert!(!out.status.success());
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(stderr.contains("bg"), "stderr should name the bad token: {stderr}");
    assert!(!sb.cache("theme/current.json").exists());
}

#[test]
fn apply_renders_remaining_targets_when_configured() {
    let sb = Sandbox::new();
    write_hand_palette(&sb, "full-stack");

    // Configured apps: Zed, qt6ct, LibreWolf, Obsidian (with one vault).
    std::fs::create_dir_all(sb.config("zed")).unwrap();
    std::fs::create_dir_all(sb.config("qt6ct")).unwrap();
    std::fs::create_dir_all(sb.home_path.join(".librewolf/default")).unwrap();
    let vault = sb.home_path.join("vault");
    std::fs::create_dir_all(vault.join(".obsidian/snippets")).unwrap();
    std::fs::create_dir_all(sb.config("obsidian/snippets")).unwrap();
    let obsidian_json = serde_json::json!({
        "vaults": { "abc123": { "path": vault.to_str().unwrap(), "open": true } }
    });
    std::fs::write(
        sb.config("obsidian/obsidian.json"),
        serde_json::to_string(&obsidian_json).unwrap(),
    )
    .unwrap();

    run(sb
        .command()
        .args(["theme", "apply", "full-stack", "dark"])
        .arg("--dir")
        .arg(&sb.palettes)
        .arg("--skip-reloads"));

    // Fish: prompt and syntax colors follow the active tokens.
    let fish = std::fs::read_to_string(sb.config("fish/conf.d/lomo-colors.fish")).unwrap();
    assert!(fish.contains("set -g lomo_accent '#7aa2f7'"));
    assert!(fish.contains("set -g fish_color_command '#7aa2f7'"));
    assert!(fish.contains("set -g fish_color_normal '#e0e3e8'"));

    // Zed: one family file with both polarities.
    let zed = read_json(&sb.config("zed/themes/lomo.json"));
    let themes = zed["themes"].as_array().unwrap();
    assert_eq!(themes.len(), 2);
    assert_eq!(themes[0]["appearance"], "dark");
    assert_eq!(themes[0]["style"]["background"], "#101417");
    assert_eq!(themes[1]["appearance"], "light");
    assert_eq!(themes[1]["style"]["background"], "#f5f7fa");
    assert_no_on_capital_keys(&zed);

    // LibreWolf: the `--n-*` tokens, light on :root, dark under prefers-color-scheme, sizes on :root.
    let chrome = std::fs::read_to_string(
        sb.home_path.join(".librewolf/default/chrome/lomo-colors.css"),
    )
    .unwrap();
    assert!(chrome.contains("--n-window:"));
    assert!(chrome.contains("--n-accent:"));
    assert!(chrome.contains("--n-text-body:"));
    assert!(chrome.contains("prefers-color-scheme: dark"));
    assert!(!chrome.contains("--lomo-"));

    // Obsidian: config snippet plus the registered vault copy.
    for snippet in [
        sb.config("obsidian/snippets/lomo-colors.css"),
        vault.join(".obsidian/snippets/lomo-colors.css"),
    ] {
        let css = std::fs::read_to_string(&snippet).unwrap();
        assert!(css.contains("--lomo-accent: #7aa2f7;"), "{}", snippet.display());
        assert!(css.contains("--lomo-bg: #101417;"));
        assert!(css.contains(".theme-light"));
        assert!(css.contains("--lomo-bg: #f5f7fa;"));
    }

    // qt6ct: scheme conf with the accent as decoration color.
    let qt = std::fs::read_to_string(sb.config("qt6ct/colors/lomo.conf")).unwrap();
    assert!(qt.contains("[ColorScheme]"));
    assert!(qt.contains("DecorationFocus=122,162,247"));
    assert!(qt.contains("[WM]"));
}

#[test]
fn apply_skips_targets_for_unconfigured_apps() {
    let sb = Sandbox::new();
    write_hand_palette(&sb, "bare");

    // Empty fixture so the icon theme generator skips even on hosts that really
    // have Vimix/Papirus installed under /run/current-system.
    let empty_icons = sb.home_path.join("no-icons");
    std::fs::create_dir_all(&empty_icons).unwrap();

    let mut cmd = sb.command();
    cmd.args(["theme", "apply", "bare", "dark"])
        .arg("--dir")
        .arg(&sb.palettes)
        .arg("--skip-reloads")
        .env("LOMO_BASE_ICONS_DIR", &empty_icons);
    run(&mut cmd);

    // Config-only targets are skipped cleanly when the app is absent.
    assert!(!sb.config("zed/themes/lomo.json").exists());
    assert!(!sb.config("qt6ct/colors/lomo.conf").exists());
    assert!(!sb.home_path.join(".librewolf/default/chrome/lomo-colors.css").exists());
    assert!(!sb.config("obsidian/snippets/lomo-colors.css").exists());
    // Fish is part of the core shell on every host and always renders.
    assert!(sb.config("fish/conf.d/lomo-colors.fish").is_file());
    // Expensive targets are skipped without leaving a gate behind.
    assert!(!sb.home_path.join(".local/share/icons/Lomo-Material").exists());
    assert!(!sb.home_path.join(".local/share/Spotube/themes/lomo/theme.zip").exists());
    let gate = read_json(&sb.cache("theme/gate.json"));
    assert!(gate.get("icons").is_none());
    assert!(gate.get("spotube").is_none());
}

#[test]
fn lomo_material_icons_are_hash_gated() {
    let sb = Sandbox::new();
    write_hand_palette(&sb, "gated");

    // Fixture Vimix base with both polarity parents.
    let base = sb.home_path.join("icon-base");
    for parent in ["Vimix", "Vimix-dark"] {
        std::fs::create_dir_all(base.join(parent)).unwrap();
    }
    let lomo_icons = sb.home_path.join("lomo-icons");
    std::fs::create_dir_all(&lomo_icons).unwrap();
    std::fs::write(lomo_icons.join("lomo-app-files.svg"), "fill=\"__ACCENT__\"").unwrap();

    let mut cmd = sb.command();
    cmd.args(["theme", "apply", "gated", "dark"])
        .arg("--dir")
        .arg(&sb.palettes)
        .arg("--skip-reloads")
        .env("LOMO_BASE_ICONS_DIR", &base)
        .env("LOMO_ICONS_DIR", &lomo_icons);
    let out = run(&mut cmd);

    let theme_dir = sb.home_path.join(".local/share/icons/Lomo-Material");
    let folder = std::fs::read_to_string(theme_dir.join("scalable/places/folder.svg")).unwrap();
    assert!(folder.contains("viewBox=\"0 0 48 48\""), "material folder: {folder}");
    assert!(folder.contains("fill=\"#"), "accent fill: {folder}");
    let symbolic = std::fs::read_to_string(theme_dir.join("scalable/actions/view-dual-symbolic.svg")).unwrap();
    assert!(symbolic.contains("fill=\"#bebebe\""), "gtk symbolic tint: {symbolic}");
    let mime = std::fs::read_to_string(theme_dir.join("scalable/mimetypes/application-json.svg")).unwrap();
    assert!(mime.contains("viewBox=\"0 0 48 48\""), "material file icon: {mime}");
    assert!(theme_dir.join("scalable/emblems/emblem-symbolic-link.svg").is_file());
    let index = std::fs::read_to_string(theme_dir.join("index.theme")).unwrap();
    assert!(index.contains("Name=Lomo-Material"));
    assert!(index.contains("Inherits=Vimix-dark,Adwaita,hicolor"));
    let app_icon = std::fs::read_to_string(theme_dir.join("scalable/apps/lomo-app-files.svg")).unwrap();
    assert!(!app_icon.contains("__ACCENT__"));
    assert!(theme_dir.join("scalable/apps/thunar.svg").is_symlink());
    assert!(theme_dir.join("scalable/apps/zed.svg").is_symlink());
    assert!(!String::from_utf8_lossy(&out.stderr).contains("Lomo-Material icons unchanged"));

    // Second apply with the same accent and polarity: the icon theme is
    // untouched (a sentinel placed inside survives) and the gate holds.
    let sentinel = theme_dir.join("sentinel");
    std::fs::write(&sentinel, "keep me").unwrap();
    let mut cmd = sb.command();
    cmd.args(["theme", "apply", "gated", "dark"])
        .arg("--dir")
        .arg(&sb.palettes)
        .arg("--skip-reloads")
        .env("LOMO_BASE_ICONS_DIR", &base)
        .env("LOMO_ICONS_DIR", &lomo_icons);
    let out = run(&mut cmd);
    assert!(sentinel.is_file(), "unchanged accent must skip icon regeneration");
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(stderr.contains("Lomo-Material icons unchanged"), "{stderr}");
    let gate = read_json(&sb.cache("theme/gate.json"));
    assert_eq!(gate["icons"], "dark:#7aa2f7:Vimix-dark:v3");

    // A different polarity regenerates the whole theme and switches to the light parent.
    let mut cmd = sb.command();
    cmd.args(["theme", "apply", "gated", "light"])
        .arg("--dir")
        .arg(&sb.palettes)
        .arg("--skip-reloads")
        .env("LOMO_BASE_ICONS_DIR", &base)
        .env("LOMO_ICONS_DIR", &lomo_icons);
    let out = run(&mut cmd);
    assert!(!sentinel.exists(), "changed polarity must regenerate the icons");
    assert!(!String::from_utf8_lossy(&out.stderr).contains("Lomo-Material icons unchanged"));
    let index = std::fs::read_to_string(theme_dir.join("index.theme")).unwrap();
    assert!(index.contains("Inherits=Vimix,Adwaita,hicolor"));
    let gate = read_json(&sb.cache("theme/gate.json"));
    assert_eq!(gate["icons"], "light:#2e64d8:Vimix:v3");
}

#[test]
fn spotube_theme_is_hash_gated() {
    let sb = Sandbox::new();
    write_hand_palette(&sb, "spotube");
    std::fs::create_dir_all(sb.home_path.join(".local/share/Spotube")).unwrap();

    let mut cmd = sb.command();
    cmd.args(["theme", "apply", "spotube", "dark"])
        .arg("--dir")
        .arg(&sb.palettes)
        .arg("--skip-reloads");
    let out = run(&mut cmd);

    let zip_path = sb.home_path.join(".local/share/Spotube/themes/lomo/theme.zip");
    let zip = std::fs::read(&zip_path).unwrap();
    assert_eq!(&zip[..4], &[0x50, 0x4b, 0x03, 0x04], "stored ZIP local header");
    let zip_str = String::from_utf8_lossy(&zip);
    assert!(zip_str.contains("theme.json"));
    assert!(zip_str.contains("\"id\": \"lomo\""));
    assert!(zip_str.contains("#7aa2f7"));
    assert!(zip_str.contains("#2e64d8"));
    assert!(!String::from_utf8_lossy(&out.stderr).contains("Spotube accent unchanged"));
    let gate = read_json(&sb.cache("theme/gate.json"));
    assert_eq!(gate["spotube"], "dark:#7aa2f7");

    // Second apply with identical accent and polarity: skipped.
    let mut cmd = sb.command();
    cmd.args(["theme", "apply", "spotube", "dark"])
        .arg("--dir")
        .arg(&sb.palettes)
        .arg("--skip-reloads");
    let out = run(&mut cmd);
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(stderr.contains("Spotube accent unchanged"), "{stderr}");
    assert_eq!(std::fs::read(&zip_path).unwrap(), zip, "zip must be untouched when skipped");
}

// --- brightness -----------------------------------------------------------

/// Fixture backlight device: a writable sysfs stand-in under the sandbox.
fn fixture_backlight(sb: &Sandbox, max: u32, current: u32) -> PathBuf {
    let dir = sb.home_path.join("sys/backlight/testd");
    std::fs::create_dir_all(&dir).unwrap();
    std::fs::write(dir.join("max_brightness"), max.to_string()).unwrap();
    std::fs::write(dir.join("brightness"), current.to_string()).unwrap();
    dir
}

fn brightness_cmd(sb: &Sandbox, backlight: &Path, args: &[&str]) -> Command {
    let mut cmd = sb.command();
    cmd.env("LOMO_BACKLIGHT_DIR", backlight.parent().unwrap())
        .env("LOMO_OSD_FILE", sb.home_path.join("runtime/lomo/osd.json"));
    cmd.args(["brightness"]).args(args);
    cmd
}

fn read_backlight(backlight: &Path) -> u32 {
    std::fs::read_to_string(backlight.join("brightness"))
        .unwrap()
        .trim()
        .parse()
        .unwrap()
}

#[test]
fn brightness_get_prints_percent() {
    let sb = Sandbox::new();
    let bl = fixture_backlight(&sb, 1000, 250);
    let out = run(&mut brightness_cmd(&sb, &bl, &["get"]));
    assert_eq!(String::from_utf8_lossy(&out.stdout).trim(), "25");
}

#[test]
fn brightness_set_writes_value_and_osd_event() {
    let sb = Sandbox::new();
    let bl = fixture_backlight(&sb, 1000, 250);
    run(&mut brightness_cmd(&sb, &bl, &["set", "50"]));

    assert_eq!(read_backlight(&bl), 500);
    let osd = read_json(&sb.home_path.join("runtime/lomo/osd.json"));
    assert_eq!(osd["kind"], "brightness");
    assert_eq!(osd["value"].as_f64().unwrap(), 0.5);
}

#[test]
fn brightness_up_and_down_step_and_clamp() {
    let sb = Sandbox::new();
    let bl = fixture_backlight(&sb, 1000, 250);

    run(&mut brightness_cmd(&sb, &bl, &["up", "10"]));
    assert_eq!(read_backlight(&bl), 350);

    run(&mut brightness_cmd(&sb, &bl, &["down", "10"]));
    assert_eq!(read_backlight(&bl), 250);

    // Clamped at both ends: never above max, never below 1% via Down.
    run(&mut brightness_cmd(&sb, &bl, &["up", "90"]));
    assert_eq!(read_backlight(&bl), 1000);
    run(&mut brightness_cmd(&sb, &bl, &["down", "99"]));
    assert_eq!(read_backlight(&bl), 10);

    // Explicit set 0 is allowed (backlight off) and Down never raises it.
    run(&mut brightness_cmd(&sb, &bl, &["set", "0"]));
    assert_eq!(read_backlight(&bl), 0);
    run(&mut brightness_cmd(&sb, &bl, &["down", "10"]));
    assert_eq!(read_backlight(&bl), 0);
    let osd = read_json(&sb.home_path.join("runtime/lomo/osd.json"));
    assert_eq!(osd["value"].as_f64().unwrap(), 0.0);
}

#[test]
fn brightness_failure_writes_no_osd_event() {
    let sb = Sandbox::new();
    let bl = fixture_backlight(&sb, 1000, 250);
    // Direct write refused, and busctl is unreachable (empty PATH).
    std::fs::set_permissions(bl.join("brightness"), std::os::unix::fs::PermissionsExt::from_mode(0o444)).unwrap();
    let mut cmd = brightness_cmd(&sb, &bl, &["set", "50"]);
    cmd.env("PATH", "/nonexistent");
    let out = cmd.output().unwrap();
    assert!(!out.status.success(), "apply must fail");
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(
        stderr.contains("busctl"),
        "the logind fallback failure must be surfaced: {stderr}"
    );
    assert!(
        !sb.home_path.join("runtime/lomo/osd.json").exists(),
        "no OSD event may be written when the apply fails"
    );
}

#[test]
fn brightness_missing_device_fails_cleanly() {
    let sb = Sandbox::new();
    let empty = sb.home_path.join("sys/empty");
    std::fs::create_dir_all(&empty).unwrap();
    let out = brightness_cmd(&sb, &empty, &["get"]).output().unwrap();
    assert!(!out.status.success());
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(stderr.contains("backlight"), "{stderr}");
}

#[test]
fn theme_list_reports_switcher_summaries() {
    let sb = Sandbox::new();
    write_hand_palette(&sb, "alpha");
    write_hand_palette(&sb, "beta");
    // A non-palette JSON file must be skipped, not fatal.
    std::fs::write(sb.palettes.join("notes.json"), "{\"not\":\"a palette\"}").unwrap();

    let out = run(sb.command().args(["theme", "list"]).arg("--dir").arg(&sb.palettes));
    let list: Value = serde_json::from_slice(&out.stdout).expect("theme list is one JSON array");
    assert_no_on_capital_keys(&list);

    let palettes = list.as_array().expect("palette array");
    assert_eq!(palettes.len(), 2, "the non-palette JSON must be skipped");
    assert_eq!(palettes[0]["id"], "alpha");
    assert_eq!(palettes[0]["name"], "alpha");
    assert_eq!(palettes[1]["id"], "beta");

    // Resolved absolute wallpaper path plus per-polarity swatches.
    let expected_wallpaper =
        std::path::absolute(fixture_wallpaper()).expect("absolute fixture wallpaper");
    assert_eq!(palettes[0]["wallpaperPath"], expected_wallpaper.to_str().unwrap());
    assert_eq!(palettes[0]["dark"]["accent"], "#7aa2f7");
    assert_eq!(palettes[0]["dark"]["bg"], "#101417");
    assert_eq!(palettes[0]["dark"]["colors"].as_array().unwrap().len(), 8);
    assert_eq!(palettes[0]["dark"]["colors"][0], "#7aa2f7");
    assert_eq!(palettes[0]["dark"]["colors"][1], "#bb9af7");
    assert_eq!(palettes[0]["light"]["accent"], "#2e64d8");
    assert_eq!(palettes[0]["light"]["colors"].as_array().unwrap().len(), 8);
    assert_eq!(palettes[1]["light"]["bg"], "#f5f7fa");
}

#[test]
fn theme_list_keeps_a_linked_wallpaper_path() {
    let sb = Sandbox::new();
    std::fs::create_dir_all(&sb.palettes).unwrap();
    write_hand_palette(&sb, "linked");
    let link = sb.home_path.join("wall.jpg");
    std::os::unix::fs::symlink(std::path::absolute(fixture_wallpaper()).unwrap(), &link).unwrap();
    let file = sb.palettes.join("linked.json");
    let mut palette: Value = serde_json::from_slice(&std::fs::read(&file).unwrap()).unwrap();
    palette["wallpaper"] = link.to_str().unwrap().into();
    std::fs::write(&file, palette.to_string()).unwrap();

    let out = run(sb.command().args(["theme", "list"]).arg("--dir").arg(&sb.palettes));
    let list: Value = serde_json::from_slice(&out.stdout).unwrap();
    assert_eq!(list[0]["wallpaperPath"], link.to_str().unwrap());
}

#[test]
fn theme_list_marks_missing_wallpapers_without_failing() {
    let sb = Sandbox::new();
    std::fs::create_dir_all(&sb.palettes).unwrap();
    let palette = serde_json::json!({
        "name": "orphaned",
        "wallpaper": "/nonexistent/wall.jpg",
        "scheme": "tonal-spot",
        "dark": valid_tokens(),
        "light": valid_light_tokens(),
    });
    std::fs::write(
        sb.palettes.join("orphaned.json"),
        serde_json::to_string_pretty(&palette).unwrap(),
    )
    .unwrap();

    let out = run(sb.command().args(["theme", "list"]).arg("--dir").arg(&sb.palettes));
    let list: Value = serde_json::from_slice(&out.stdout).expect("theme list is one JSON array");
    assert_eq!(list[0]["id"], "orphaned");
    assert_eq!(list[0]["wallpaperPath"], "", "a missing wallpaper is an empty path");
    assert_eq!(list[0]["dark"]["accent"], "#7aa2f7", "swatches still render");
}

#[test]
fn theme_switcher_toggle_writes_the_trigger_file() {
    // Default path: $XDG_RUNTIME_DIR/lomo/theme-switcher.json.
    let sb = Sandbox::new();
    run(sb.command().args(["theme", "switcher"]));
    let trigger: Value = read_json(&sb.home_path.join("runtime/lomo/theme-switcher.json"));
    assert_eq!(trigger["action"], "toggle");
    assert!(trigger["seq"].as_u64().unwrap_or(0) > 0, "seq must be present");

    // Two toggles in a row rewrite the file (a fresh seq lands every time).
    run(sb.command().args(["theme", "switcher"]));
    let second: Value = read_json(&sb.home_path.join("runtime/lomo/theme-switcher.json"));
    assert_eq!(second["action"], "toggle");
    assert!(second["seq"].as_u64().unwrap_or(0) > 0);

    // Explicit override: LOMO_THEME_SWITCHER_FILE wins over the XDG default.
    let dir = TempDir::new().expect("temp dir");
    let custom = dir.path().join("custom-switcher.json");
    let status = Command::new(BIN)
        .arg("theme")
        .arg("switcher")
        .env("XDG_RUNTIME_DIR", dir.path())
        .env("LOMO_THEME_SWITCHER_FILE", &custom)
        .output()
        .expect("run lomo-ctl theme switcher with override");
    assert!(status.status.success());
    let trigger: Value = serde_json::from_str(
        &std::fs::read_to_string(&custom).expect("override trigger file"),
    )
    .expect("trigger JSON");
    assert_eq!(trigger["action"], "toggle");
    assert!(!dir.path().join("lomo/theme-switcher.json").exists());
}
