//! Wellbeing data for the clock panel: the focus-session history, the
//! automation rules and the screen-time log.
//!
//! Layout (`~/.local/share/lomo/wellbeing/`):
//! - `focus.jsonl`: one JSON object per finished focus session (append only).
//! - `rules.json`: the Focus rules the shell reads at startup.
//! - `screentime.json`: seconds of focused-window time per app, bucketed by
//!   UTC quarter hour (`slot start (unix secs) -> app id -> seconds`).
//!
//! Time zones stay in the shell (see [`crate::civil`]): this module only deals
//! in Unix seconds, and the shell groups slots into local days and hours.

use std::collections::BTreeMap;
use std::io::Write;
use std::path::{Path, PathBuf};

use anyhow::{bail, Context, Result};
use serde::{Deserialize, Serialize};

use crate::{fsutil, paths};

/// Screen-time bucket length in seconds: quarter hours, so zones with a
/// half-hour or 45-minute offset still line up with local hours.
const SLOT: i64 = 900;
/// Screen-time buckets older than this are dropped on save.
pub const KEEP_DAYS: i64 = 120;
/// Longest session name kept.
const MAX_NAME: usize = 80;

/// The data directory, `~/.local/share/lomo/wellbeing`.
pub fn default_dir() -> Result<PathBuf> {
    Ok(paths::data_dir()?.join("lomo").join("wellbeing"))
}

// ---------------------------------------------------------------------------
// Focus sessions
// ---------------------------------------------------------------------------

/// One finished focus session (a stopped one has `completed: false`).
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
pub struct FocusSession {
    pub name: String,
    /// Unix seconds.
    pub start: i64,
    pub end: i64,
    /// Planned length in seconds.
    pub planned: i64,
    pub completed: bool,
    /// Seconds the timer actually ran: the span minus time paused for
    /// idleness. Older entries have none, then the whole span counts.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub active: Option<i64>,
}

impl FocusSession {
    /// Reject what the panel never sends, and trim the name.
    pub fn validated(mut self) -> Result<Self> {
        self.name = self.name.trim().chars().take(MAX_NAME).collect();
        if self.name.is_empty() {
            bail!("a focus session needs a name");
        }
        if self.end <= self.start {
            bail!("a focus session must end after it starts");
        }
        if self.planned <= 0 {
            bail!("a focus session needs a planned length");
        }
        self.active = self.active.map(|a| a.clamp(0, self.end - self.start));
        Ok(self)
    }
}

/// Append one session to the history.
pub fn log_session(dir: &Path, session: FocusSession) -> Result<()> {
    let session = session.validated()?;
    std::fs::create_dir_all(dir).with_context(|| format!("failed to create {}", dir.display()))?;
    let path = dir.join("focus.jsonl");
    let mut line = serde_json::to_string(&session).context("failed to serialize the session")?;
    line.push('\n');
    let mut file = std::fs::OpenOptions::new()
        .create(true)
        .append(true)
        .open(&path)
        .with_context(|| format!("failed to open {}", path.display()))?;
    file.write_all(line.as_bytes())
        .with_context(|| format!("failed to write {}", path.display()))
}

/// Sessions that started in `[from, to)`, newest first. Unreadable lines are
/// skipped so one bad write never hides the rest of the history.
pub fn sessions(dir: &Path, from: i64, to: i64) -> Vec<FocusSession> {
    let text = std::fs::read_to_string(dir.join("focus.jsonl")).unwrap_or_default();
    let mut out: Vec<FocusSession> = text
        .lines()
        .filter_map(|l| serde_json::from_str::<FocusSession>(l).ok())
        .filter(|s| s.start >= from && s.start < to)
        .collect();
    out.sort_by_key(|s| std::cmp::Reverse(s.start));
    out
}

// ---------------------------------------------------------------------------
// Rules
// ---------------------------------------------------------------------------

/// Days the schedule runs on, Monday first (`[true; 5] + [false; 2]` default).
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase", default)]
pub struct Schedule {
    pub enabled: bool,
    /// Minutes after midnight, local time.
    pub minute_of_day: u32,
    pub days: [bool; 7],
    pub name: String,
    pub minutes: u32,
}

impl Default for Schedule {
    fn default() -> Self {
        Self {
            enabled: false,
            minute_of_day: 9 * 60,
            days: [true, true, true, true, true, false, false],
            name: String::new(),
            minutes: 25,
        }
    }
}

/// The Focus rules and session lengths (minutes).
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase", default)]
pub struct Rules {
    pub focus_minutes: u32,
    pub break_minutes: u32,
    pub long_break_minutes: u32,
    pub long_break_every: u32,
    pub mute_notifications: bool,
    pub pause_when_idle: bool,
    pub idle_minutes: u32,
    pub look_away: bool,
    pub auto_start_break: bool,
    pub auto_start_focus: bool,
    pub schedule: Schedule,
}

impl Default for Rules {
    fn default() -> Self {
        Self {
            focus_minutes: 25,
            break_minutes: 5,
            long_break_minutes: 20,
            long_break_every: 4,
            mute_notifications: true,
            pause_when_idle: true,
            idle_minutes: 2,
            look_away: false,
            auto_start_break: true,
            auto_start_focus: false,
            schedule: Schedule::default(),
        }
    }
}

impl Rules {
    /// Pull every number back into the range the panel offers.
    pub fn clamped(mut self) -> Self {
        self.focus_minutes = self.focus_minutes.clamp(1, 180);
        self.break_minutes = self.break_minutes.clamp(1, 60);
        self.long_break_minutes = self.long_break_minutes.clamp(1, 90);
        self.long_break_every = self.long_break_every.clamp(2, 8);
        self.idle_minutes = self.idle_minutes.clamp(1, 30);
        self.schedule.minute_of_day = self.schedule.minute_of_day.min(24 * 60 - 1);
        self.schedule.minutes = self.schedule.minutes.clamp(1, 180);
        self.schedule.name = self.schedule.name.trim().chars().take(MAX_NAME).collect();
        self
    }
}

pub fn load_rules(dir: &Path) -> Rules {
    std::fs::read_to_string(dir.join("rules.json"))
        .ok()
        .and_then(|s| serde_json::from_str::<Rules>(&s).ok())
        .unwrap_or_default()
        .clamped()
}

pub fn save_rules(dir: &Path, rules: Rules) -> Result<Rules> {
    let rules = rules.clamped();
    fsutil::atomic_write_json(&dir.join("rules.json"), &rules)?;
    Ok(rules)
}

// ---------------------------------------------------------------------------
// Screen time
// ---------------------------------------------------------------------------

/// One slot of screen time: app id -> seconds.
#[derive(Clone, Debug, PartialEq, Serialize)]
pub struct Bucket {
    pub start: i64,
    pub apps: BTreeMap<String, u64>,
}

/// The persisted log: `slot start -> app -> seconds`.
#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
pub struct ScreenLog {
    buckets: BTreeMap<i64, BTreeMap<String, u64>>,
}

impl ScreenLog {
    pub fn load(dir: &Path) -> Self {
        std::fs::read_to_string(dir.join("screentime.json"))
            .ok()
            .and_then(|s| serde_json::from_str(&s).ok())
            .unwrap_or_default()
    }

    pub fn save(&mut self, dir: &Path, now: i64) -> Result<()> {
        let cutoff = now - KEEP_DAYS * 24 * 3600;
        self.buckets.retain(|h, _| *h >= cutoff);
        fsutil::atomic_write_json(&dir.join("screentime.json"), self)
    }

    /// Credit `app` with the span `[from, to)`, split at slot boundaries.
    pub fn add(&mut self, app: &str, from: i64, to: i64) {
        let mut t = from;
        while t < to {
            let slot = t - t.rem_euclid(SLOT);
            let end = (slot + SLOT).min(to);
            *self.buckets.entry(slot).or_default().entry(app.to_string()).or_insert(0) +=
                (end - t) as u64;
            t = end;
        }
    }

    /// Take back the span `[from, to)` from `app` (saturating).
    pub fn subtract(&mut self, app: &str, from: i64, to: i64) {
        let mut t = from;
        while t < to {
            let slot = t - t.rem_euclid(SLOT);
            let end = (slot + SLOT).min(to);
            if let Some(secs) = self.buckets.get_mut(&slot).and_then(|b| b.get_mut(app)) {
                *secs = secs.saturating_sub((end - t) as u64);
            }
            t = end;
        }
    }

    /// Buckets whose slot starts in `[from, to)`, oldest first.
    pub fn range(&self, from: i64, to: i64) -> Vec<Bucket> {
        self.buckets
            .range(from..to)
            .map(|(h, apps)| Bucket {
                start: *h,
                apps: apps.iter().filter(|(_, s)| **s > 0).map(|(a, s)| (a.clone(), *s)).collect(),
            })
            .filter(|b| !b.apps.is_empty())
            .collect()
    }
}

/// Follows the focused window and the idle state and feeds the log. All
/// methods take `now` (Unix seconds) so they are testable without a clock.
#[derive(Debug, Default)]
pub struct Tracker {
    pub log: ScreenLog,
    app: Option<String>,
    /// Time up to which the current app has been credited.
    last: i64,
    idle: bool,
    dirty: bool,
}

impl Tracker {
    pub fn new(log: ScreenLog, now: i64) -> Self {
        Self { log, last: now, ..Self::default() }
    }

    /// Credit the current app for the time since the last call.
    pub fn tick(&mut self, now: i64) {
        if now > self.last {
            if let (Some(app), false) = (&self.app, self.idle) {
                self.log.add(app, self.last, now);
                self.dirty = true;
            }
            self.last = now;
        }
    }

    /// The focused app changed (`None`: nothing is focused).
    pub fn set_focus(&mut self, app: Option<String>, now: i64) {
        if app == self.app {
            return;
        }
        self.tick(now);
        self.app = app;
    }

    /// The user went idle or came back. The shell reports idleness only after
    /// `backdate` seconds without input, so those seconds are taken back.
    pub fn set_idle(&mut self, idle: bool, now: i64, backdate: i64) {
        if idle == self.idle {
            return;
        }
        self.tick(now);
        if idle {
            if let Some(app) = &self.app {
                self.log.subtract(app, now - backdate.max(0), now);
                self.dirty = true;
            }
        }
        self.idle = idle;
    }

    pub fn is_idle(&self) -> bool {
        self.idle
    }

    /// Whether something changed since the last [`Tracker::take_dirty`].
    pub fn take_dirty(&mut self) -> bool {
        std::mem::take(&mut self.dirty)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn session(name: &str, start: i64, end: i64) -> FocusSession {
        FocusSession { name: name.into(), start, end, planned: 1500, completed: true, active: None }
    }

    #[test]
    fn sessions_roundtrip_newest_first_in_range() {
        let dir = tempfile::tempdir().unwrap();
        log_session(dir.path(), session("a", 100, 200)).unwrap();
        log_session(dir.path(), session("  b  ", 300, 400)).unwrap();
        log_session(dir.path(), session("c", 900, 950)).unwrap();
        let got = sessions(dir.path(), 100, 900);
        assert_eq!(got.iter().map(|s| s.name.as_str()).collect::<Vec<_>>(), ["b", "a"]);
    }

    #[test]
    fn active_time_is_kept_and_clamped_to_the_span() {
        let dir = tempfile::tempdir().unwrap();
        let mut s = session("a", 0, 600);
        s.active = Some(450);
        log_session(dir.path(), s).unwrap();
        let mut over = session("b", 1000, 1100);
        over.active = Some(9999);
        log_session(dir.path(), over).unwrap();
        let got = sessions(dir.path(), 0, 5000);
        assert_eq!(got[0].active, Some(100));
        assert_eq!(got[1].active, Some(450));
        log_session(dir.path(), session("old", 2000, 2100)).unwrap();
        assert_eq!(sessions(dir.path(), 0, 5000)[0].active, None);
    }

    #[test]
    fn bad_sessions_are_rejected() {
        let dir = tempfile::tempdir().unwrap();
        assert!(log_session(dir.path(), session("  ", 1, 2)).is_err());
        assert!(log_session(dir.path(), session("x", 5, 5)).is_err());
        let mut s = session("x", 1, 2);
        s.planned = 0;
        assert!(log_session(dir.path(), s).is_err());
        assert!(sessions(dir.path(), 0, 10).is_empty());
    }

    #[test]
    fn corrupt_history_lines_are_skipped() {
        let dir = tempfile::tempdir().unwrap();
        log_session(dir.path(), session("ok", 10, 20)).unwrap();
        let mut f = std::fs::OpenOptions::new().append(true).open(dir.path().join("focus.jsonl")).unwrap();
        f.write_all(b"not json\n").unwrap();
        assert_eq!(sessions(dir.path(), 0, 100).len(), 1);
    }

    #[test]
    fn rules_default_roundtrip_and_clamp() {
        let dir = tempfile::tempdir().unwrap();
        assert_eq!(load_rules(dir.path()), Rules::default());
        let r = Rules {
            focus_minutes: 9999,
            schedule: Schedule { minute_of_day: 99999, name: "  deep work ".into(), ..Schedule::default() },
            ..Rules::default()
        };
        let saved = save_rules(dir.path(), r).unwrap();
        assert_eq!(saved.focus_minutes, 180);
        assert_eq!(saved.schedule.minute_of_day, 24 * 60 - 1);
        assert_eq!(load_rules(dir.path()), saved);
        assert_eq!(saved.schedule.name, "deep work");
    }

    #[test]
    fn partial_rules_file_fills_defaults() {
        let dir = tempfile::tempdir().unwrap();
        std::fs::write(dir.path().join("rules.json"), r#"{"focusMinutes": 40}"#).unwrap();
        let r = load_rules(dir.path());
        assert_eq!(r.focus_minutes, 40);
        assert_eq!(r.break_minutes, 5);
    }

    #[test]
    fn add_splits_at_slot_boundaries() {
        let mut log = ScreenLog::default();
        log.add("zed", 3500, 7300);
        let b = log.range(0, 10_000);
        let secs: Vec<u64> = b.iter().map(|x| x.apps["zed"]).collect();
        assert_eq!(secs, [100, 900, 900, 900, 900, 100]);
        assert_eq!(b[0].start, 2700);
    }

    #[test]
    fn range_is_half_open_and_hides_empty_buckets() {
        let mut log = ScreenLog::default();
        log.add("a", 0, 60);
        log.add("a", 3600, 3660);
        log.subtract("a", 3600, 3660);
        assert_eq!(log.range(0, 3600).len(), 1);
        assert!(log.range(3600, 7200).is_empty());
    }

    #[test]
    fn tracker_credits_the_focused_app_only() {
        let mut t = Tracker::new(ScreenLog::default(), 1000);
        t.set_focus(Some("zed".into()), 1000);
        t.set_focus(Some("ghostty".into()), 1100);
        t.set_focus(None, 1250);
        t.tick(2000);
        let b = t.log.range(0, 10_000);
        assert_eq!(b[0].apps["zed"], 100);
        assert_eq!(b[0].apps["ghostty"], 150);
    }

    #[test]
    fn tracker_idle_takes_back_the_wait_and_stops_counting() {
        let mut t = Tracker::new(ScreenLog::default(), 0);
        t.set_focus(Some("zed".into()), 0);
        t.set_idle(true, 600, 120);
        t.tick(1200);
        t.set_idle(false, 1200, 0);
        t.tick(1300);
        let total: u64 = t.log.range(0, 10_000).iter().map(|b| b.apps["zed"]).sum();
        assert_eq!(total, 480 + 100);
    }

    #[test]
    fn tracker_marks_dirty_once() {
        let mut t = Tracker::new(ScreenLog::default(), 0);
        t.set_focus(Some("a".into()), 0);
        assert!(!t.take_dirty());
        t.tick(10);
        assert!(t.take_dirty());
        assert!(!t.take_dirty());
    }

    #[test]
    fn save_prunes_old_buckets_and_reloads() {
        let dir = tempfile::tempdir().unwrap();
        let now = 200 * 24 * 3600;
        let mut log = ScreenLog::default();
        log.add("old", 0, 60);
        log.add("new", now - 60, now);
        log.save(dir.path(), now).unwrap();
        let loaded = ScreenLog::load(dir.path());
        assert_eq!(loaded.range(0, now + 1).len(), 1);
    }
}
