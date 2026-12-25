//! Wellbeing request handlers: focus history, Focus rules and screen time,
//! plus the tracker thread that turns compositor focus into screen time.

use std::path::PathBuf;
use std::sync::{Arc, Mutex};
use std::time::Duration;

use serde::Serialize;

use super::{lock, Ctx};
use crate::civil::unix_now;
use crate::wellbeing::{self, Bucket, FocusSession, Rules, ScreenLog, Tracker};

/// How often the tracker credits time and saves the log.
const FLUSH_SECS: u64 = 30;

/// The screen-time tracker shared between the Niri loop, the flush thread and
/// request handlers.
pub(super) type SharedTracker = Arc<Mutex<Tracker>>;

pub(super) fn new_tracker() -> SharedTracker {
    let log = wellbeing::default_dir().map(|d| ScreenLog::load(&d)).unwrap_or_default();
    Arc::new(Mutex::new(Tracker::new(log, unix_now())))
}

/// Credit the running span and save when something changed, every 30 s.
pub(super) fn flush_loop(tracker: SharedTracker) {
    loop {
        std::thread::sleep(Duration::from_secs(FLUSH_SECS));
        let now = unix_now();
        let mut t = lock(&tracker);
        t.tick(now);
        if t.take_dirty() {
            if let Ok(dir) = wellbeing::default_dir() {
                if let Err(e) = t.log.save(&dir, now) {
                    eprintln!("lomo-ctl daemon: saving screen time failed: {e}");
                }
            }
        }
    }
}

fn dir() -> anyhow::Result<PathBuf> {
    wellbeing::default_dir()
}

#[derive(Serialize)]
struct LoggedBody {
    ok: bool,
    error: String,
}

#[derive(Serialize)]
struct HistoryBody {
    from: i64,
    to: i64,
    sessions: Vec<FocusSession>,
}

#[derive(Serialize)]
struct ScreenTimeBody {
    from: i64,
    to: i64,
    idle: bool,
    buckets: Vec<Bucket>,
}

#[derive(Serialize)]
struct RulesBody {
    ok: bool,
    error: String,
    rules: Rules,
}

pub(super) fn focus_log(ctx: &Ctx, session: FocusSession) {
    ctx.spawn(move |ctx| {
        let outcome = dir().and_then(|d| wellbeing::log_session(&d, session));
        let body = match outcome {
            Ok(()) => LoggedBody { ok: true, error: String::new() },
            Err(e) => {
                eprintln!("lomo-ctl daemon: logging a focus session failed: {e}");
                LoggedBody { ok: false, error: e.to_string() }
            }
        };
        ctx.send("focusLogged", &body);
    });
}

pub(super) fn focus_history(ctx: &Ctx, from: i64, to: i64) {
    ctx.spawn(move |ctx| {
        let sessions = dir().map(|d| wellbeing::sessions(&d, from, to)).unwrap_or_default();
        ctx.send("focusHistory", &HistoryBody { from, to, sessions });
    });
}

pub(super) fn screen_time(ctx: &Ctx, from: i64, to: i64) {
    let tracker = Arc::clone(&ctx.shared.wellbeing);
    ctx.spawn(move |ctx| {
        let mut t = lock(&tracker);
        t.tick(unix_now());
        let body = ScreenTimeBody { from, to, idle: t.is_idle(), buckets: t.log.range(from, to) };
        drop(t);
        ctx.send("screenTime", &body);
    });
}

pub(super) fn rules_get(ctx: &Ctx) {
    ctx.spawn(|ctx| {
        let rules = dir().map(|d| wellbeing::load_rules(&d)).unwrap_or_default();
        ctx.send("wellbeingRules", &RulesBody { ok: true, error: String::new(), rules });
    });
}

pub(super) fn rules_set(ctx: &Ctx, rules: Rules) {
    ctx.spawn(move |ctx| {
        let body = match dir().and_then(|d| wellbeing::save_rules(&d, rules)) {
            Ok(rules) => RulesBody { ok: true, error: String::new(), rules },
            Err(e) => {
                eprintln!("lomo-ctl daemon: saving the Focus rules failed: {e}");
                let rules = dir().map(|d| wellbeing::load_rules(&d)).unwrap_or_default();
                RulesBody { ok: false, error: e.to_string(), rules }
            }
        };
        ctx.send("wellbeingRules", &body);
    });
}

pub(super) fn idle(ctx: &Ctx, idle: bool, backdate: i64) {
    lock(&ctx.shared.wellbeing).set_idle(idle, unix_now(), backdate);
}
