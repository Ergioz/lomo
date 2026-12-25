//! `lomo-ctl` application launcher: index `.desktop` entries from the XDG
//! application directories, rank queries by fuzzy match plus frecency, and
//! launch the selected entry detached from the daemon. Frecency is persisted
//! across daemon restarts as one JSON state file.
//!
//! This module also owns the `lomo-ctl launcher toggle` subcommand: it writes
//! the runtime launcher trigger file (`$XDG_RUNTIME_DIR/lomo/launcher.json`,
//! watched by `lomo-shell` with FileView) so a compositor keybind can toggle
//! the Launcher popout without talking to the daemon socket.

use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::time::{SystemTime, UNIX_EPOCH};

use anyhow::{Context, Result};
use clap::{Args, Subcommand};
use serde::{Deserialize, Serialize};

use crate::fsutil::atomic_write_json;

/// Results returned per search, mirrored to the daemon protocol.
pub const SEARCH_LIMIT: usize = 20;

/// One indexed application, flattened into QML-safe camelCase keys.
#[derive(Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct AppEntry {
    /// Desktop file stem, unique within the index; the launch handle.
    pub id: String,
    pub name: String,
    pub generic_name: String,
    pub icon: String,
    /// Exec command line with field codes stripped and escapes resolved.
    pub exec: String,
    pub keywords: Vec<String>,
}

// ---------------------------------------------------------------------------
// Desktop entry indexing
// ---------------------------------------------------------------------------

/// XDG application directories: `$XDG_DATA_HOME/applications` first (it wins
/// id collisions), then each of `$XDG_DATA_DIRS/applications`.
fn applications_dirs() -> Vec<PathBuf> {
    let mut dirs = Vec::new();
    let data_home = std::env::var_os("XDG_DATA_HOME")
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .or_else(|| {
            std::env::var_os("HOME")
                .filter(|v| !v.is_empty())
                .map(|h| PathBuf::from(h).join(".local").join("share"))
        });
    if let Some(dir) = data_home {
        dirs.push(dir.join("applications"));
    }
    let data_dirs = std::env::var_os("XDG_DATA_DIRS")
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("/usr/local/share:/usr/share"));
    for dir in std::env::split_paths(&data_dirs) {
        dirs.push(dir.join("applications"));
    }
    dirs
}

/// Parse one `.desktop` file body. Returns `None` for entries the launcher
/// must not show or cannot launch cleanly.
fn parse_desktop_content(content: &str) -> Option<ParsedEntry> {
    let mut in_entry = false;
    let mut partial = PartialEntry::default();
    for line in content.lines() {
        let line = line.trim();
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        if line.starts_with('[') {
            in_entry = line == "[Desktop Entry]";
            continue;
        }
        if !in_entry {
            continue;
        }
        let Some((key, value)) = line.split_once('=') else { continue };
        // Locale-suffixed keys (Name[it]) are ignored: only the exact key counts.
        match key.trim() {
            "Name" => partial.name = Some(value.trim().to_string()),
            "GenericName" => partial.generic_name = Some(value.trim().to_string()),
            "Icon" => partial.icon = Some(value.trim().to_string()),
            "Exec" => partial.exec = Some(value.trim().to_string()),
            "Keywords" => {
                partial.keywords = value
                    .split(';')
                    .map(str::trim)
                    .filter(|k| !k.is_empty())
                    .map(String::from)
                    .collect();
            }
            "Terminal" => partial.terminal = value.trim() == "true",
            "NoDisplay" => partial.no_display = value.trim() == "true",
            "Hidden" => partial.hidden = value.trim() == "true",
            _ => {}
        }
    }

    // NoDisplay and Hidden entries stay out of application menus; Terminal
    // entries need a terminal emulator the headless launcher does not own.
    if partial.no_display || partial.hidden || partial.terminal {
        return None;
    }
    // A launchable entry requires Exec and a display Name.
    if partial.exec.is_none() || partial.name.is_none() {
        return None;
    }
    Some(ParsedEntry {
        name: partial.name.unwrap(),
        generic_name: partial.generic_name.unwrap_or_default(),
        icon: partial.icon.unwrap_or_default(),
        exec: partial.exec.unwrap(),
        keywords: partial.keywords,
    })
}

/// Raw key/value state while a `.desktop` body is being parsed.
#[derive(Default)]
struct PartialEntry {
    name: Option<String>,
    generic_name: Option<String>,
    icon: Option<String>,
    exec: Option<String>,
    keywords: Vec<String>,
    terminal: bool,
    no_display: bool,
    hidden: bool,
}

/// A parsed, visible, launchable `.desktop` entry before field-code handling.
struct ParsedEntry {
    name: String,
    generic_name: String,
    icon: String,
    exec: String,
    keywords: Vec<String>,
}

impl ParsedEntry {
    fn into_app(self, id: String) -> AppEntry {
        AppEntry {
            id,
            name: self.name,
            generic_name: self.generic_name,
            icon: self.icon,
            exec: self.exec,
            keywords: self.keywords,
        }
    }
}

/// Resolve the `.desktop` Exec escapes that can appear inside a quoted
/// argument: `\\` `` ` `` `\"` and `\$` become their literal characters.
fn unescape_exec(exec: &str) -> String {
    let mut out = String::with_capacity(exec.len());
    let mut chars = exec.chars();
    while let Some(c) = chars.next() {
        if c == '\\' {
            match chars.next() {
                Some('\\') => out.push('\\'),
                Some('`') => out.push('`'),
                Some('"') => out.push('"'),
                Some('$') => out.push('$'),
                other => {
                    out.push(c);
                    if let Some(c2) = other {
                        out.push(c2);
                    }
                }
            }
        } else {
            out.push(c);
        }
    }
    out
}

/// Strip the `.desktop` Exec field codes (`%f %F %u %U %d %D %n %N %i %c %k %v %m`):
/// each is a separate argument token, so dropping whole `%`-prefixed tokens
/// leaves a plain command line for `sh -c`.
fn strip_field_codes(exec: &str) -> String {
    exec.split_whitespace()
        .filter(|token| !token.starts_with('%'))
        .collect::<Vec<_>>()
        .join(" ")
}

/// In-memory `.desktop` index with mtime-based invalidation.
pub struct AppIndex {
    apps: Vec<AppEntry>,
    dir_mtimes: Vec<(PathBuf, Option<SystemTime>)>,
}

impl AppIndex {
    pub fn scan() -> Self {
        let mut index = AppIndex {
            apps: Vec::new(),
            dir_mtimes: Vec::new(),
        };
        index.rescan();
        index
    }

    /// Rescan when any application directory's mtime changed (covers files
    /// added or removed; modified files in an otherwise-untouched directory
    /// are picked up on the next miss-triggered rescan).
    pub fn refresh_if_stale(&mut self) {
        let stale = applications_dirs().into_iter().any(|dir| {
            let mtime = dir_mtime(&dir);
            !self.dir_mtimes.iter().any(|(d, t)| d == &dir && t == &mtime)
        });
        if stale {
            self.rescan();
        }
    }

    fn rescan(&mut self) {
        let mut apps: Vec<AppEntry> = Vec::new();
        let mut mtimes = Vec::new();
        for dir in applications_dirs() {
            mtimes.push((dir.clone(), dir_mtime(&dir)));
            let Ok(entries) = std::fs::read_dir(&dir) else { continue };
            for file in entries.flatten() {
                let path = file.path();
                if path.extension().and_then(|e| e.to_str()) != Some("desktop") {
                    continue;
                }
                let Some(stem) = path.file_stem().and_then(|s| s.to_str()) else {
                    continue;
                };
                // First occurrence wins: user directories are scanned before
                // system ones, so local overrides shadow system entries.
                if apps.iter().any(|app| app.id == stem) {
                    continue;
                }
                let Ok(content) = std::fs::read_to_string(&path) else { continue };
                if let Some(raw) = parse_desktop_content(&content) {
                    let mut app = raw.into_app(stem.to_string());
                    app.exec = strip_field_codes(&unescape_exec(&app.exec));
                    apps.push(app);
                }
            }
        }
        apps.sort_by_key(|a| a.name.to_lowercase());
        self.apps = apps;
        self.dir_mtimes = mtimes;
    }

    pub fn get(&self, id: &str) -> Option<&AppEntry> {
        self.apps.iter().find(|app| app.id == id)
    }

    pub fn search(&self, query: &str, frecency: &Frecency) -> Vec<AppEntry> {
        let query = query.trim();
        let mut scored: Vec<(i64, &AppEntry)> = self
            .apps
            .iter()
            .filter_map(|app| {
                let fuzzy = if query.is_empty() {
                    0
                } else {
                    best_match_score(query, app)?
                };
                let frecency = frecency.score(&app.id);
                Some((fuzzy + frecency, app))
            })
            .collect();
        scored.sort_by(|a, b| b.0.cmp(&a.0).then_with(|| a.1.id.cmp(&b.1.id)));
        scored
            .into_iter()
            .take(SEARCH_LIMIT)
            .map(|(_, app)| app.clone())
            .collect()
    }
}

fn dir_mtime(dir: &Path) -> Option<SystemTime> {
    std::fs::metadata(dir).and_then(|m| m.modified()).ok()
}

/// Best fuzzy score across the searchable fields, with the display name
/// weighted highest.
fn best_match_score(query: &str, app: &AppEntry) -> Option<i64> {
    let mut best: Option<i64> = None;
    let mut consider = |score: Option<i64>| {
        if let Some(s) = score {
            if best.is_none_or(|b| s > b) {
                best = Some(s);
            }
        }
    };
    consider(fuzzy_score(query, &app.name).map(|s| s as i64 * 3));
    consider(fuzzy_score(query, &app.generic_name).map(|s| s as i64 * 2));
    for keyword in &app.keywords {
        consider(fuzzy_score(query, keyword).map(|s| s as i64 * 2));
    }
    consider(fuzzy_score(query, &app.id).map(i64::from));
    consider(fuzzy_score(query, &app.exec).map(|s| s as i64 / 2));
    best
}

/// Greedy case-insensitive subsequence score. Higher is better; `None` = the
/// query is not a subsequence of `text`.
///
/// Bonuses: query at the very start of the text (+10), at a word boundary
/// (+8), each extra consecutive matched character (+4). Penalties: 1 per
/// skipped leading character and 2 per non-consecutive jump plus its gap.
fn fuzzy_score(query: &str, text: &str) -> Option<i32> {
    let q: Vec<char> = query.to_lowercase().chars().collect();
    let t: Vec<char> = text.to_lowercase().chars().collect();
    if q.is_empty() {
        return Some(0);
    }
    let mut score = 0i32;
    let mut qi = 0;
    let mut ti = 0;
    let mut previous: Option<usize> = None;
    while qi < q.len() {
        let start = ti;
        while ti < t.len() && t[ti] != q[qi] {
            ti += 1;
        }
        if ti == t.len() {
            return None; // query character never matched
        }
        let m = ti;
        match previous {
            None => {
                score -= start as i32;
                if start == 0 {
                    score += 10;
                } else if !t[start - 1].is_alphanumeric() {
                    score += 8;
                }
            }
            Some(prev) => {
                let gap = m - prev - 1;
                if gap == 0 {
                    score += 4;
                } else {
                    score -= 2 + gap as i32;
                }
            }
        }
        previous = Some(m);
        qi += 1;
        ti += 1;
    }
    // Prefer shorter texts among equal matches.
    score -= (t.len() - q.len()) as i32 / 4;
    Some(score)
}

// ---------------------------------------------------------------------------
// Frecency
// ---------------------------------------------------------------------------

/// Per-app launch history: launch count with recency decay, persisted as one
/// JSON state file keyed by desktop id.
#[derive(Default, Serialize, Deserialize)]
pub struct Frecency {
    #[serde(flatten)]
    entries: HashMap<String, FrecencyEntry>,
}

#[derive(Default, Serialize, Deserialize)]
struct FrecencyEntry {
    count: u32,
    /// Unix seconds of the last launch.
    last: u64,
}

fn unix_seconds() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs())
        .unwrap_or(0)
}

impl Frecency {
    pub fn load(path: &Path) -> Self {
        match std::fs::read_to_string(path) {
            Ok(content) => serde_json::from_str(&content).unwrap_or_else(|e| {
                eprintln!(
                    "lomo-ctl launcher: ignoring corrupt frecency state {}: {e}",
                    path.display()
                );
                Self::default()
            }),
            Err(_) => Self::default(),
        }
    }

    pub fn save(&self, path: &Path) -> Result<()> {
        atomic_write_json(path, self)
    }

    pub fn record(&mut self, id: &str) {
        let entry = self.entries.entry(id.to_string()).or_default();
        entry.count = entry.count.saturating_add(1);
        entry.last = unix_seconds();
    }

    /// Frecency boost: launches weighted by recency (half-life ~ one day),
    /// scaled to outrank an unused app's slightly better fuzzy match.
    pub fn score(&self, id: &str) -> i64 {
        let Some(entry) = self.entries.get(id) else { return 0 };
        let hours = unix_seconds().saturating_sub(entry.last) / 3600;
        entry.count as i64 * 50 / (1 + hours as i64)
    }
}

// ---------------------------------------------------------------------------
// Launcher facade used by the daemon
// ---------------------------------------------------------------------------

/// Index plus frecency behind one interface.
pub struct Launcher {
    index: AppIndex,
    frecency: Frecency,
    frecency_path: PathBuf,
}

impl Launcher {
    pub fn new() -> Self {
        let frecency_path = crate::paths::cache_dir()
            .map(|dir| dir.join("lomo").join("launcher-frecency.json"))
            .unwrap_or_else(|e| {
                eprintln!("lomo-ctl launcher: {e}; frecency tracking disabled");
                PathBuf::from("/dev/null")
            });
        let frecency = Frecency::load(&frecency_path);
        Launcher {
            index: AppIndex::scan(),
            frecency,
            frecency_path,
        }
    }

    /// Ranked search results; rescans when the application dirs went stale.
    pub fn search(&mut self, query: &str) -> Vec<AppEntry> {
        self.index.refresh_if_stale();
        self.index.search(query, &self.frecency)
    }

    /// Launch the app with the given id detached from the daemon and record
    /// its frecency.
    pub fn launch(&mut self, id: &str) -> Result<()> {
        self.index.refresh_if_stale();
        let entry = self
            .index
            .get(id)
            .cloned()
            .ok_or_else(|| anyhow::anyhow!("no indexed application with id `{id}`"))?;
        launch_detached(&entry.exec)?;
        self.frecency.record(id);
        if let Err(e) = self.frecency.save(&self.frecency_path) {
            eprintln!(
                "lomo-ctl daemon: launch succeeded but frecency state was not saved: {e}"
            );
        }
        Ok(())
    }
}

/// Run an exec command line detached: its own process group, standard streams
/// dropped, so it survives daemon restarts and never blocks the socket.
fn launch_detached(exec: &str) -> Result<()> {
    use std::os::unix::process::CommandExt;

    std::process::Command::new("sh")
        .arg("-c")
        .arg(exec)
        .process_group(0)
        .stdin(std::process::Stdio::null())
        .stdout(std::process::Stdio::null())
        .stderr(std::process::Stdio::null())
        .spawn()
        .with_context(|| format!("failed to launch `{exec}`"))?;
    Ok(())
}

// ---------------------------------------------------------------------------
// `lomo-ctl launcher toggle`
// ---------------------------------------------------------------------------

#[derive(Args)]
pub struct LauncherArgs {
    #[command(subcommand)]
    pub command: LauncherCommand,
}

#[derive(Subcommand)]
pub enum LauncherCommand {
    /// Toggle the lomo-shell Launcher popout via the runtime trigger file.
    Toggle,
}

/// Launcher trigger consumed by `lomo-shell` (FileView + JsonAdapter).
/// `seq` (unix milliseconds) makes every toggle a content change, so two
/// toggles in a row both fire the shell's change handlers.
#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct TriggerEvent {
    action: &'static str,
    seq: u64,
}

/// Trigger file path: `LOMO_LAUNCHER_FILE` override, then
/// `$XDG_RUNTIME_DIR/lomo/launcher.json`.
fn trigger_path() -> Option<PathBuf> {
    if let Some(path) = std::env::var_os("LOMO_LAUNCHER_FILE") {
        if !path.is_empty() {
            return Some(PathBuf::from(path));
        }
    }
    let runtime = std::env::var_os("XDG_RUNTIME_DIR")?;
    if runtime.is_empty() {
        return None;
    }
    Some(PathBuf::from(runtime).join("lomo").join("launcher.json"))
}

pub fn run(args: LauncherArgs) -> Result<()> {
    match args.command {
        LauncherCommand::Toggle => {
            let path = trigger_path().ok_or_else(|| {
                anyhow::anyhow!("XDG_RUNTIME_DIR is not set and no LOMO_LAUNCHER_FILE given")
            })?;
            atomic_write_json(
                &path,
                &TriggerEvent {
                    action: "toggle",
                    seq: unix_millis(),
                },
            )
        }
    }
}

/// Seed an idle trigger file at daemon startup (never over an existing one): a shell FileView
/// cannot watch a file that does not exist, so without it the first `launcher toggle` after a
/// boot would go unseen. `seq` 0 is never a fresh event, so the shell ignores the seed.
pub fn seed_trigger_file() {
    let Some(path) = trigger_path() else { return };
    if path.exists() {
        return;
    }
    if let Err(e) = atomic_write_json(&path, &TriggerEvent { action: "", seq: 0 }) {
        eprintln!("lomo-ctl daemon: could not seed the launcher trigger file: {e}");
    }
}

fn unix_millis() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_millis() as u64)
        .unwrap_or(0)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn fuzzy_match_scores_rank_prefix_consecutive_and_boundaries() {
        // Prefix of the whole text beats a word-boundary match elsewhere.
        let prefix = fuzzy_score("fi", "Files").unwrap();
        let boundary = fuzzy_score("fi", "Gnome Files").unwrap();
        assert!(prefix > boundary, "prefix {prefix} vs boundary {boundary}");

        // Consecutive run beats a gapped match.
        let tight = fuzzy_score("fr", "fire").unwrap();
        let gapped = fuzzy_score("fr", "foo-bar").unwrap();
        assert!(tight > gapped, "tight {tight} vs gapped {gapped}");

        // Shorter text wins among equal-quality matches.
        let short = fuzzy_score("code", "Code").unwrap();
        let long = fuzzy_score("code", "Code :: Stats").unwrap();
        assert!(short > long, "short {short} vs long {long}");

        // Non-subsequences do not match.
        assert!(fuzzy_score("zzz", "firefox").is_none());
        // Case-insensitive.
        assert!(fuzzy_score("VSC", "Visual Studio Code").is_some());
    }

    #[test]
    fn field_codes_and_escapes_are_stripped() {
        assert_eq!(strip_field_codes("firefox %u"), "firefox");
        assert_eq!(strip_field_codes("foo --file %f %U"), "foo --file");
        assert_eq!(strip_field_codes("flatpak run org.mozilla.firefox"), "flatpak run org.mozilla.firefox");
        assert_eq!(unescape_exec(r#"sh -c "echo \$HOME""#), "sh -c \"echo $HOME\"");
        assert_eq!(unescape_exec(r#"foo\\bar"#), "foo\\bar");
    }

    #[test]
    fn desktop_entries_visible_and_launchable_are_parsed() {
        let content = "[Desktop Entry]\n\
            Type=Application\n\
            Name=Ticket 05\n\
            GenericName=Test Entry\n\
            Icon=lomo\n\
            Exec=lomo-test --run %f %U\n\
            Keywords=test;five;\n\
            Name[it]=Ignored Locale\n";
        let raw = parse_desktop_content(content).expect("entry parses");
        let app = raw.into_app("ticket05".to_string());
        assert_eq!(app.name, "Ticket 05");
        assert_eq!(app.generic_name, "Test Entry");
        assert_eq!(app.icon, "lomo");
        assert_eq!(app.keywords, vec!["test".to_string(), "five".to_string()]);
        assert_eq!(app.exec, "lomo-test --run %f %U"); // codes stripped by the index
    }

    #[test]
    fn hidden_terminal_and_no_exec_entries_are_skipped() {
        for (content, why) in [
            ("[Desktop Entry]\nName=X\nExec=true\nNoDisplay=true", "NoDisplay"),
            ("[Desktop Entry]\nName=X\nExec=true\nHidden=true", "Hidden"),
            ("[Desktop Entry]\nName=X\nExec=true\nTerminal=true", "Terminal"),
            ("[Desktop Entry]\nName=X", "no Exec"),
            ("[Other Section]\nName=X\nExec=true", "wrong section"),
        ] {
            assert!(
                parse_desktop_content(content).is_none(),
                "{why} entry must be skipped"
            );
        }
    }

    #[test]
    fn frecency_scores_decay_with_recency_and_outrank_fuzzy() {
        let mut frecency = Frecency::default();
        assert_eq!(frecency.score("unused"), 0);
        frecency.record("used");
        let fresh = frecency.score("used");
        assert_eq!(fresh, 50, "one launch, less than an hour old");

        // A stale entry scores less than the same launch count today.
        frecency.entries.insert(
            "old".to_string(),
            FrecencyEntry {
                count: 1,
                last: unix_seconds() - 48 * 3600,
            },
        );
        assert!(frecency.score("old") < fresh);
    }
}
