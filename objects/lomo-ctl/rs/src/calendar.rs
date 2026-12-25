//! Local calendar for the clock panel, backed by plain `.ics` files.
//!
//! Layout: `~/.local/share/lomo/calendar/<calendar>/<uid>.ics` (override the
//! root with `LOMO_CALENDAR_DIR`). Each sub-directory is one calendar, the
//! same shape `vdirsyncer` writes, so a sync tool can fill it later; files
//! directly in the root form the `default` calendar. An optional
//! `displayname` file names a calendar.
//!
//! Times stay *wall-clock*: `DTSTART` values with `Z` are reported with
//! `utc: true` and every other form (floating or `TZID=...`) as local time.
//! The shell converts UTC values with Qt's local zone, so this module needs no
//! time-zone database. Recurrence supports DAILY/WEEKLY/MONTHLY/YEARLY with
//! INTERVAL, COUNT, UNTIL, BYDAY (and ordinal BYDAY for MONTHLY), BYMONTHDAY
//! and EXDATE; anything fancier shows only its first occurrence.

use std::collections::HashSet;
use std::path::{Path, PathBuf};

use anyhow::{anyhow, bail, Context, Result};
use serde::{Deserialize, Serialize};

use crate::civil::{self, add_months, civil_from_days, days_from_civil, fmt_date, parse_date, weekday};
use crate::{fsutil, paths};

const MAX_FILES: usize = 5000;
const MAX_FILE_BYTES: u64 = 1 << 20;
const MAX_ITERATIONS: i64 = 50_000;

#[derive(Clone, Debug, PartialEq, Serialize)]
pub struct CalendarInfo {
    pub id: String,
    pub name: String,
}

#[derive(Clone, Debug, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct Event {
    pub uid: String,
    pub calendar: String,
    pub title: String,
    pub location: String,
    pub all_day: bool,
    /// `YYYY-MM-DDTHH:MM`, or `YYYY-MM-DD` for all-day events.
    pub start: String,
    /// Same format; for all-day events the last day, inclusive.
    pub end: String,
    pub utc: bool,
    pub recurring: bool,
    /// True when the panel can delete it (one event in a `<uid>.ics` file).
    pub removable: bool,
}

#[derive(Clone, Debug, PartialEq, Serialize)]
pub struct Task {
    pub uid: String,
    pub calendar: String,
    pub title: String,
    /// `YYYY-MM-DD` or empty.
    pub due: String,
    pub done: bool,
}

/// Input of `calendarAdd`.
#[derive(Clone, Debug, Deserialize)]
pub struct NewEvent {
    #[serde(default)]
    pub calendar: String,
    pub title: String,
    /// `YYYY-MM-DD`.
    pub date: String,
    /// `HH:MM`; ignored for all-day events.
    #[serde(default)]
    pub start: String,
    #[serde(default)]
    pub end: String,
    #[serde(default, rename = "allDay")]
    pub all_day: bool,
    #[serde(default)]
    pub location: String,
}

/// Input of `taskAdd`.
#[derive(Clone, Debug, Deserialize)]
pub struct NewTask {
    #[serde(default)]
    pub calendar: String,
    pub title: String,
    /// `YYYY-MM-DD` or empty.
    #[serde(default)]
    pub due: String,
}

pub fn root() -> Result<PathBuf> {
    if let Some(v) = std::env::var_os("LOMO_CALENDAR_DIR").filter(|v| !v.is_empty()) {
        return Ok(PathBuf::from(v));
    }
    Ok(paths::data_dir()?.join("lomo").join("calendar"))
}

// ---------------------------------------------------------------------------
// iCalendar text parsing
// ---------------------------------------------------------------------------

#[derive(Debug, Clone)]
struct Prop {
    name: String,
    params: Vec<(String, String)>,
    value: String,
}

impl Prop {
    fn param(&self, key: &str) -> Option<&str> {
        self.params.iter().find(|(k, _)| k == key).map(|(_, v)| v.as_str())
    }
}

#[derive(Debug, Clone)]
struct Component {
    kind: String,
    props: Vec<Prop>,
}

impl Component {
    fn get(&self, name: &str) -> Option<&Prop> {
        self.props.iter().find(|p| p.name == name)
    }
    fn text(&self, name: &str) -> String {
        self.get(name).map(|p| unescape(&p.value)).unwrap_or_default()
    }
}

fn unescape(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    let mut chars = s.chars();
    while let Some(c) = chars.next() {
        if c != '\\' {
            out.push(c);
            continue;
        }
        match chars.next() {
            Some('n') | Some('N') => out.push('\n'),
            Some(o) => out.push(o),
            None => out.push('\\'),
        }
    }
    out
}

fn escape(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    for c in s.chars() {
        match c {
            '\\' => out.push_str("\\\\"),
            ';' => out.push_str("\\;"),
            ',' => out.push_str("\\,"),
            '\n' => out.push_str("\\n"),
            '\r' => {}
            c => out.push(c),
        }
    }
    out
}

/// Fold a content line at 75 octets, continuation lines start with a space.
fn fold(line: &str) -> String {
    let mut out = String::new();
    let mut len = 0;
    for c in line.chars() {
        let w = c.len_utf8();
        if len + w > 75 {
            out.push_str("\r\n ");
            len = 1;
        }
        out.push(c);
        len += w;
    }
    out
}

fn parse_prop(line: &str) -> Option<Prop> {
    // The name/params part ends at the first ':' outside double quotes.
    let mut in_quotes = false;
    let mut split = None;
    for (i, c) in line.char_indices() {
        match c {
            '"' => in_quotes = !in_quotes,
            ':' if !in_quotes => {
                split = Some(i);
                break;
            }
            _ => {}
        }
    }
    let i = split?;
    let (head, value) = (&line[..i], &line[i + 1..]);
    let mut parts = head.split(';');
    let name = parts.next()?.trim().to_ascii_uppercase();
    if name.is_empty() {
        return None;
    }
    let params = parts
        .filter_map(|p| {
            let (k, v) = p.split_once('=')?;
            Some((k.trim().to_ascii_uppercase(), v.trim().trim_matches('"').to_string()))
        })
        .collect();
    Some(Prop { name, params, value: value.to_string() })
}

/// Flatten an `.ics` document into its VEVENT / VTODO components. Properties
/// of nested components (VALARM) are dropped.
fn parse_components(text: &str) -> Vec<Component> {
    let mut logical: Vec<String> = Vec::new();
    for raw in text.lines() {
        if (raw.starts_with(' ') || raw.starts_with('\t')) && !logical.is_empty() {
            logical.last_mut().unwrap().push_str(&raw[1..]);
        } else {
            logical.push(raw.to_string());
        }
    }
    let mut out = Vec::new();
    let mut current: Option<Component> = None;
    let mut depth = 0;
    for line in logical {
        let Some(prop) = parse_prop(&line) else { continue };
        match (prop.name.as_str(), prop.value.to_ascii_uppercase().as_str()) {
            ("BEGIN", kind @ ("VEVENT" | "VTODO")) if current.is_none() => {
                current = Some(Component { kind: kind.to_string(), props: Vec::new() });
                depth = 0;
            }
            ("BEGIN", _) if current.is_some() => depth += 1,
            ("END", kind) if current.as_ref().is_some_and(|c| c.kind == kind) && depth == 0 => {
                out.extend(current.take());
            }
            ("END", _) if current.is_some() => depth -= 1,
            _ => {
                if let (Some(c), 0) = (current.as_mut(), depth) {
                    c.props.push(prop);
                }
            }
        }
    }
    out
}

/// A parsed `DTSTART` / `DTEND` / `DUE` value.
#[derive(Debug, Clone, Copy, PartialEq)]
struct Dt {
    day: i64,
    /// Minutes since midnight; `None` for date-only values.
    minute: Option<i64>,
    utc: bool,
}

fn parse_dt(p: &Prop) -> Option<Dt> {
    let v = p.value.trim();
    let date_only = p.param("VALUE") == Some("DATE") || v.len() == 8;
    if date_only {
        return Some(Dt { day: parse_date(v)?, minute: None, utc: false });
    }
    let utc = v.ends_with('Z');
    let v = v.trim_end_matches('Z');
    let (d, t) = v.split_once('T')?;
    if t.len() < 4 || !t.chars().all(|c| c.is_ascii_digit()) {
        return None;
    }
    let h: i64 = t[0..2].parse().ok()?;
    let m: i64 = t[2..4].parse().ok()?;
    if h > 23 || m > 59 {
        return None;
    }
    Some(Dt { day: parse_date(d)?, minute: Some(h * 60 + m), utc })
}

/// `P1D`, `PT1H30M`, `P2W` into minutes.
fn parse_duration(s: &str) -> Option<i64> {
    let s = s.trim();
    let neg = s.starts_with('-');
    let s = s.trim_start_matches(['+', '-']).strip_prefix('P')?;
    let mut total = 0i64;
    let mut num = String::new();
    let mut in_time = false;
    for c in s.chars() {
        match c {
            'T' => in_time = true,
            '0'..='9' => num.push(c),
            unit => {
                let n: i64 = num.parse().ok()?;
                num.clear();
                total += match (unit, in_time) {
                    ('W', false) => n * 7 * 1440,
                    ('D', false) => n * 1440,
                    ('H', true) => n * 60,
                    ('M', true) => n,
                    ('S', true) => n / 60,
                    _ => return None,
                };
            }
        }
    }
    Some(if neg { -total } else { total })
}

// ---------------------------------------------------------------------------
// Recurrence
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, Copy, PartialEq)]
enum Freq {
    Daily,
    Weekly,
    Monthly,
    Yearly,
}

#[derive(Debug, Clone)]
struct Rule {
    freq: Freq,
    interval: i64,
    count: Option<u32>,
    until: Option<i64>,
    /// (ordinal, weekday 0=Mon); ordinal 0 = every such weekday.
    byday: Vec<(i32, u32)>,
    bymonthday: Option<u32>,
}

fn parse_rule(value: &str) -> Option<Rule> {
    let mut freq = None;
    let mut rule = Rule {
        freq: Freq::Daily,
        interval: 1,
        count: None,
        until: None,
        byday: Vec::new(),
        bymonthday: None,
    };
    for part in value.split(';') {
        let (k, v) = part.split_once('=')?;
        match k.to_ascii_uppercase().as_str() {
            "FREQ" => {
                freq = Some(match v.to_ascii_uppercase().as_str() {
                    "DAILY" => Freq::Daily,
                    "WEEKLY" => Freq::Weekly,
                    "MONTHLY" => Freq::Monthly,
                    "YEARLY" => Freq::Yearly,
                    _ => return None,
                })
            }
            "INTERVAL" => rule.interval = v.parse::<i64>().ok()?.max(1),
            "COUNT" => rule.count = Some(v.parse().ok()?),
            "UNTIL" => rule.until = Some(parse_date(v.split('T').next()?)?),
            "BYMONTHDAY" => rule.bymonthday = v.split(',').next()?.parse().ok().filter(|d| (1..=31).contains(d)),
            "BYDAY" => {
                for d in v.split(',') {
                    let d = d.trim();
                    if d.len() < 2 {
                        continue;
                    }
                    let (ord, wd) = d.split_at(d.len() - 2);
                    let wd = match wd.to_ascii_uppercase().as_str() {
                        "MO" => 0,
                        "TU" => 1,
                        "WE" => 2,
                        "TH" => 3,
                        "FR" => 4,
                        "SA" => 5,
                        "SU" => 6,
                        _ => continue,
                    };
                    let ord = if ord.is_empty() { 0 } else { ord.parse().ok()? };
                    rule.byday.push((ord, wd));
                }
            }
            _ => {}
        }
    }
    rule.freq = freq?;
    Some(rule)
}

/// The `n`th (1-based, or -1 for last) `wd` of a month.
fn nth_weekday(y: i64, m: u32, wd: u32, n: i32) -> Option<i64> {
    let first = days_from_civil(y, m, 1);
    let last = first + civil::days_in_month(y, m) as i64 - 1;
    if n > 0 {
        let offset = (wd as i64 - weekday(first) as i64).rem_euclid(7);
        let day = first + offset + (n as i64 - 1) * 7;
        (day <= last).then_some(day)
    } else if n == -1 {
        let offset = (weekday(last) as i64 - wd as i64).rem_euclid(7);
        Some(last - offset)
    } else {
        None
    }
}

/// Occurrence start days of a rule, at or after `from`, up to `to`.
fn occurrences(start: i64, rule: &Rule, from: i64, to: i64, exdates: &HashSet<i64>) -> Vec<i64> {
    let limit = rule.until.map_or(to, |u| u.min(to));
    let (sy, sm, sd) = civil_from_days(start);
    let mut out = Vec::new();
    let mut emitted = 0u32;
    // `false` stops the whole expansion (past the limit or the COUNT).
    let mut emit = |day: i64| -> bool {
        if day < start {
            return true;
        }
        if day > limit {
            return false;
        }
        emitted += 1;
        if rule.count.is_some_and(|c| emitted > c) {
            return false;
        }
        if day >= from && !exdates.contains(&day) {
            out.push(day);
        }
        true
    };
    'outer: for k in 0..MAX_ITERATIONS {
        let step = k * rule.interval;
        match rule.freq {
            Freq::Daily => {
                if !emit(start + step) {
                    break;
                }
            }
            Freq::Weekly => {
                let monday = start - weekday(start) as i64 + step * 7;
                let mut days: Vec<u32> = rule.byday.iter().map(|b| b.1).collect();
                if days.is_empty() {
                    days.push(weekday(start));
                }
                days.sort_unstable();
                days.dedup();
                if monday > limit {
                    break;
                }
                for wd in days {
                    if !emit(monday + wd as i64) {
                        break 'outer;
                    }
                }
            }
            Freq::Monthly => {
                let months = step;
                let total = sy * 12 + (sm as i64 - 1) + months;
                let (y, m) = (total.div_euclid(12), (total.rem_euclid(12) + 1) as u32);
                if days_from_civil(y, m, 1) > limit {
                    break;
                }
                let mut days: Vec<i64> = Vec::new();
                if !rule.byday.is_empty() {
                    for (ord, wd) in &rule.byday {
                        if *ord != 0 {
                            days.extend(nth_weekday(y, m, *wd, *ord));
                        } else {
                            let first = days_from_civil(y, m, 1);
                            days.extend((0..civil::days_in_month(y, m) as i64)
                                .map(|d| first + d)
                                .filter(|d| weekday(*d) == *wd));
                        }
                    }
                } else {
                    days.extend(add_months(sy, sm, rule.bymonthday.unwrap_or(sd), months));
                }
                days.sort_unstable();
                for d in days {
                    if !emit(d) {
                        break 'outer;
                    }
                }
            }
            Freq::Yearly => {
                let Some(day) = add_months(sy, sm, sd, step * 12) else { continue };
                if !emit(day) {
                    break;
                }
            }
        }
    }
    out
}

// ---------------------------------------------------------------------------
// Reading
// ---------------------------------------------------------------------------

struct CalDir {
    id: String,
    name: String,
    path: PathBuf,
}

fn title_case(s: &str) -> String {
    let mut c = s.chars();
    c.next().map(|f| f.to_uppercase().collect::<String>() + c.as_str()).unwrap_or_default()
}

fn calendar_dirs(root: &Path) -> Vec<CalDir> {
    let mut dirs = Vec::new();
    let Ok(entries) = std::fs::read_dir(root) else { return dirs };
    let mut has_loose = false;
    let mut subs: Vec<(String, PathBuf)> = Vec::new();
    for e in entries.flatten() {
        let name = e.file_name().to_string_lossy().to_string();
        if name.starts_with('.') {
            continue;
        }
        let path = e.path();
        if path.is_dir() {
            subs.push((name, path));
        } else if name.ends_with(".ics") {
            has_loose = true;
        }
    }
    subs.sort();
    for (id, path) in subs {
        let name = std::fs::read_to_string(path.join("displayname"))
            .ok()
            .map(|s| s.trim().to_string())
            .filter(|s| !s.is_empty())
            .unwrap_or_else(|| title_case(&id));
        dirs.push(CalDir { id, name, path });
    }
    if has_loose && !dirs.iter().any(|d| d.id == "default") {
        dirs.insert(0, CalDir { id: "default".into(), name: "Default".into(), path: root.to_path_buf() });
    }
    dirs
}

fn ics_files(dir: &Path) -> Vec<PathBuf> {
    let Ok(entries) = std::fs::read_dir(dir) else { return Vec::new() };
    let mut files: Vec<PathBuf> = entries
        .flatten()
        .map(|e| e.path())
        .filter(|p| p.extension().is_some_and(|x| x == "ics") && p.is_file())
        .filter(|p| p.metadata().is_ok_and(|m| m.len() <= MAX_FILE_BYTES))
        .collect();
    files.sort();
    files.truncate(MAX_FILES);
    files
}

pub fn list_calendars() -> Result<Vec<CalendarInfo>> {
    Ok(calendar_dirs(&root()?)
        .into_iter()
        .map(|d| CalendarInfo { id: d.id, name: d.name })
        .collect())
}

fn exdate_days(c: &Component) -> HashSet<i64> {
    c.props
        .iter()
        .filter(|p| p.name == "EXDATE")
        .flat_map(|p| {
            p.value.split(',').filter_map(|v| {
                parse_dt(&Prop { name: p.name.clone(), params: p.params.clone(), value: v.to_string() })
                    .map(|d| d.day)
            })
        })
        .collect()
}

fn event_instances(c: &Component, calendar: &str, removable: bool, from: i64, to: i64) -> Vec<Event> {
    let Some(start) = c.get("DTSTART").and_then(parse_dt) else { return Vec::new() };
    let all_day = start.minute.is_none();
    let end = c.get("DTEND").and_then(parse_dt);
    // Duration in minutes (timed) or days (all-day).
    let duration = if let Some(d) = c.get("DURATION").and_then(|p| parse_duration(&p.value)) {
        if all_day { (d / 1440).max(1) } else { d.max(0) }
    } else if let Some(e) = end {
        if all_day {
            (e.day - start.day).max(1)
        } else {
            ((e.day - start.day) * 1440 + e.minute.unwrap_or(0) - start.minute.unwrap_or(0)).max(0)
        }
    } else if all_day {
        1
    } else {
        0
    };
    let span_days = if all_day { duration } else { duration / 1440 + 1 };

    let rule = c.get("RRULE").and_then(|p| parse_rule(&p.value));
    let starts: Vec<i64> = match &rule {
        Some(r) => occurrences(start.day, r, from - span_days, to, &exdate_days(c)),
        None => vec![start.day],
    };
    let uid = c.text("UID");
    let title = {
        let t = c.text("SUMMARY");
        if t.is_empty() { "(no title)".to_string() } else { t }
    };
    let location = c.text("LOCATION");
    starts
        .into_iter()
        .filter_map(|day| {
            let (s, e) = if all_day {
                (fmt_date(day), fmt_date(day + duration - 1))
            } else {
                let begin = start.minute.unwrap_or(0);
                let finish = day * 1440 + begin + duration;
                let (eday, emin) = (finish.div_euclid(1440), finish.rem_euclid(1440));
                (
                    format!("{}T{:02}:{:02}", fmt_date(day), begin / 60, begin % 60),
                    format!("{}T{:02}:{:02}", fmt_date(eday), emin / 60, emin % 60),
                )
            };
            let last_day = if all_day { day + duration - 1 } else { (day * 1440 + start.minute.unwrap_or(0) + duration).div_euclid(1440) };
            (day <= to && last_day >= from).then(|| Event {
                uid: uid.clone(),
                calendar: calendar.to_string(),
                title: title.clone(),
                location: location.clone(),
                all_day,
                start: s,
                end: e,
                utc: start.utc,
                recurring: rule.is_some(),
                removable,
            })
        })
        .collect()
}

fn events_in(root: &Path, from: i64, to: i64) -> Vec<Event> {
    let mut out = Vec::new();
    for cal in calendar_dirs(root) {
        for file in ics_files(&cal.path) {
            let Ok(text) = std::fs::read_to_string(&file) else { continue };
            let comps: Vec<Component> =
                parse_components(&text).into_iter().filter(|c| c.kind == "VEVENT").collect();
            let stem = file.file_stem().map(|s| s.to_string_lossy().to_string()).unwrap_or_default();
            let removable = comps.len() == 1 && comps[0].text("UID") == stem;
            for c in &comps {
                out.extend(event_instances(c, &cal.id, removable, from, to));
            }
        }
    }
    // All-day first within a day, then by start.
    out.sort_by(|a, b| (&a.start[..10], !a.all_day, &a.start).cmp(&(&b.start[..10], !b.all_day, &b.start)));
    out
}

/// Events overlapping `[from, to]` (inclusive day numbers), recurrences expanded.
pub fn events(from: i64, to: i64) -> Result<Vec<Event>> {
    if to < from || to - from > 400 {
        bail!("invalid date range");
    }
    Ok(events_in(&root()?, from, to))
}

fn tasks_in(root: &Path) -> Vec<Task> {
    let mut out = Vec::new();
    for cal in calendar_dirs(root) {
        for file in ics_files(&cal.path) {
            let Ok(text) = std::fs::read_to_string(&file) else { continue };
            for c in parse_components(&text).into_iter().filter(|c| c.kind == "VTODO") {
                let done = c.text("STATUS").eq_ignore_ascii_case("COMPLETED")
                    || c.get("COMPLETED").is_some()
                    || c.text("PERCENT-COMPLETE") == "100";
                out.push(Task {
                    uid: c.text("UID"),
                    calendar: cal.id.clone(),
                    title: c.text("SUMMARY"),
                    due: c.get("DUE").and_then(parse_dt).map(|d| fmt_date(d.day)).unwrap_or_default(),
                    done,
                });
            }
        }
    }
    // Open tasks first, by due date (undated last), then done ones.
    out.sort_by(|a, b| {
        let key = |t: &Task| (t.done, t.due.is_empty(), t.due.clone(), t.title.clone());
        key(a).cmp(&key(b))
    });
    out
}

pub fn tasks() -> Result<Vec<Task>> {
    Ok(tasks_in(&root()?))
}

// ---------------------------------------------------------------------------
// Writing
// ---------------------------------------------------------------------------

fn valid_id(s: &str) -> bool {
    !s.is_empty()
        && s.len() <= 80
        && !s.starts_with('.')
        && s.chars().all(|c| c.is_ascii_alphanumeric() || matches!(c, '-' | '_' | '.' | '@'))
}

fn write_dir(root: &Path, calendar: &str) -> Result<PathBuf> {
    let id = if calendar.is_empty() { "personal" } else { calendar };
    if id == "default" {
        return Ok(root.to_path_buf());
    }
    if !valid_id(id) || id.contains('.') {
        bail!("invalid calendar `{id}`");
    }
    let dir = root.join(id);
    std::fs::create_dir_all(&dir).with_context(|| format!("failed to create {}", dir.display()))?;
    Ok(dir)
}

fn new_uid() -> String {
    format!("lomo-{}-{:x}", civil::unix_now(), civil::unix_nanos() % 0xFFFF_FFFF)
}

fn dtstamp() -> String {
    let now = civil::unix_now();
    let (y, m, d) = civil_from_days(now.div_euclid(86_400));
    let s = now.rem_euclid(86_400);
    format!("{y:04}{m:02}{d:02}T{:02}{:02}{:02}Z", s / 3600, s % 3600 / 60, s % 60)
}

fn clean_title(s: &str) -> Result<String> {
    let t = s.trim();
    if t.is_empty() || t.chars().count() > 200 {
        bail!("title must be 1 to 200 characters");
    }
    Ok(t.to_string())
}

fn parse_hhmm(s: &str) -> Result<i64> {
    let (h, m) = s.split_once(':').ok_or_else(|| anyhow!("time must be HH:MM"))?;
    let (h, m): (i64, i64) = (h.parse()?, m.parse()?);
    if !(0..24).contains(&h) || !(0..60).contains(&m) {
        bail!("time out of range");
    }
    Ok(h * 60 + m)
}

fn document(body: Vec<String>) -> String {
    let mut lines = vec![
        "BEGIN:VCALENDAR".to_string(),
        "VERSION:2.0".to_string(),
        "PRODID:-//lomo//lomo-ctl//EN".to_string(),
    ];
    lines.extend(body);
    lines.push("END:VCALENDAR".to_string());
    lines.iter().map(|l| fold(l) + "\r\n").collect()
}

fn compact(day: i64) -> String {
    fmt_date(day).replace('-', "")
}

fn add_event_in(root: &Path, ev: &NewEvent) -> Result<String> {
    let title = clean_title(&ev.title)?;
    let day = parse_date(&ev.date).ok_or_else(|| anyhow!("date must be YYYY-MM-DD"))?;
    let dir = write_dir(root, &ev.calendar)?;
    let uid = new_uid();
    let mut body = vec![
        "BEGIN:VEVENT".to_string(),
        format!("UID:{uid}"),
        format!("DTSTAMP:{}", dtstamp()),
    ];
    if ev.all_day {
        body.push(format!("DTSTART;VALUE=DATE:{}", compact(day)));
        body.push(format!("DTEND;VALUE=DATE:{}", compact(day + 1)));
    } else {
        let start = parse_hhmm(&ev.start)?;
        let mut end = if ev.end.trim().is_empty() { start + 60 } else { parse_hhmm(&ev.end)? };
        if end <= start && !ev.end.trim().is_empty() {
            end += 1440; // ends after midnight
        }
        let (eday, emin) = (day + end.div_euclid(1440), end.rem_euclid(1440));
        body.push(format!("DTSTART:{}T{:02}{:02}00", compact(day), start / 60, start % 60));
        body.push(format!("DTEND:{}T{:02}{:02}00", compact(eday), emin / 60, emin % 60));
    }
    body.push(format!("SUMMARY:{}", escape(&title)));
    if !ev.location.trim().is_empty() {
        body.push(format!("LOCATION:{}", escape(ev.location.trim())));
    }
    body.push("END:VEVENT".to_string());
    fsutil::atomic_write(&dir.join(format!("{uid}.ics")), &document(body))?;
    Ok(uid)
}

pub fn add_event(ev: &NewEvent) -> Result<String> {
    add_event_in(&root()?, ev)
}

fn add_task_in(root: &Path, t: &NewTask) -> Result<String> {
    let title = clean_title(&t.title)?;
    let dir = write_dir(root, &t.calendar)?;
    let uid = new_uid();
    let mut body = vec![
        "BEGIN:VTODO".to_string(),
        format!("UID:{uid}"),
        format!("DTSTAMP:{}", dtstamp()),
        format!("SUMMARY:{}", escape(&title)),
        "STATUS:NEEDS-ACTION".to_string(),
    ];
    if !t.due.trim().is_empty() {
        let day = parse_date(&t.due).ok_or_else(|| anyhow!("due date must be YYYY-MM-DD"))?;
        body.push(format!("DUE;VALUE=DATE:{}", compact(day)));
    }
    body.push("END:VTODO".to_string());
    fsutil::atomic_write(&dir.join(format!("{uid}.ics")), &document(body))?;
    Ok(uid)
}

pub fn add_task(t: &NewTask) -> Result<String> {
    add_task_in(&root()?, t)
}

/// `<uid>.ics` in any calendar directory.
fn find_file(root: &Path, uid: &str) -> Result<PathBuf> {
    if !valid_id(uid) {
        bail!("invalid id");
    }
    calendar_dirs(root)
        .into_iter()
        .map(|d| d.path.join(format!("{uid}.ics")))
        .find(|p| p.is_file())
        .ok_or_else(|| anyhow!("no item `{uid}` that this panel can change"))
}

fn delete_in(root: &Path, uid: &str) -> Result<()> {
    let file = find_file(root, uid)?;
    std::fs::remove_file(&file).with_context(|| format!("failed to delete {}", file.display()))
}

pub fn delete(uid: &str) -> Result<()> {
    delete_in(&root()?, uid)
}

fn set_task_done_in(root: &Path, uid: &str, done: bool) -> Result<()> {
    let file = find_file(root, uid)?;
    let text = std::fs::read_to_string(&file)?;
    if !text.contains("BEGIN:VTODO") {
        bail!("`{uid}` is not a task");
    }
    let mut out: Vec<String> = Vec::new();
    for line in text.lines() {
        let upper = line.to_ascii_uppercase();
        if upper.starts_with("STATUS:") || upper.starts_with("COMPLETED:") || upper.starts_with("PERCENT-COMPLETE:") {
            continue;
        }
        if upper == "END:VTODO" {
            if done {
                out.push("STATUS:COMPLETED".to_string());
                out.push(format!("COMPLETED:{}", dtstamp()));
                out.push("PERCENT-COMPLETE:100".to_string());
            } else {
                out.push("STATUS:NEEDS-ACTION".to_string());
            }
        }
        out.push(line.to_string());
    }
    fsutil::atomic_write(&file, &(out.join("\r\n") + "\r\n"))
}

pub fn set_task_done(uid: &str, done: bool) -> Result<()> {
    set_task_done_in(&root()?, uid, done)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn d(s: &str) -> i64 {
        parse_date(s).unwrap()
    }

    fn comp(text: &str) -> Component {
        parse_components(text).into_iter().next().unwrap()
    }

    fn ev(lines: &[&str]) -> String {
        format!("BEGIN:VCALENDAR\r\nBEGIN:VEVENT\r\n{}\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n", lines.join("\r\n"))
    }

    #[test]
    fn unfolds_and_unescapes() {
        let c = comp(&ev(&["UID:a", "SUMMARY:Lunch\\, with\\nMarta and a very long ti", " tle that was folded", "DTSTART:20261216T130000"]));
        assert_eq!(c.text("SUMMARY"), "Lunch, with\nMarta and a very long title that was folded");
    }

    #[test]
    fn ignores_valarm_properties() {
        let text = "BEGIN:VEVENT\nUID:a\nDTSTART:20261216T130000\nBEGIN:VALARM\nTRIGGER:-PT10M\nSUMMARY:alarm\nEND:VALARM\nSUMMARY:Real\nEND:VEVENT\n";
        let c = comp(text);
        assert_eq!(c.text("SUMMARY"), "Real");
        assert!(c.get("TRIGGER").is_none());
    }

    #[test]
    fn parses_date_forms_and_durations() {
        let p = |s: &str| parse_prop(s).unwrap();
        assert_eq!(parse_dt(&p("DTSTART;VALUE=DATE:20261218")).unwrap(), Dt { day: d("2026-12-18"), minute: None, utc: false });
        assert_eq!(parse_dt(&p("DTSTART:20261216T093000Z")).unwrap(), Dt { day: d("2026-12-16"), minute: Some(570), utc: true });
        assert!(!parse_dt(&p("DTSTART;TZID=Europe/Rome:20261216T093000")).unwrap().utc);
        assert!(parse_dt(&p("DTSTART:garbage")).is_none());
        assert_eq!(parse_duration("PT1H30M"), Some(90));
        assert_eq!(parse_duration("P1D"), Some(1440));
        assert_eq!(parse_duration("P2W"), Some(20160));
        assert_eq!(parse_duration("nonsense"), None);
    }

    #[test]
    fn timed_event_and_window() {
        let c = comp(&ev(&["UID:a", "SUMMARY:Team sync", "DTSTART:20261216T093000", "DTEND:20261216T103000"]));
        let hit = event_instances(&c, "work", true, d("2026-12-16"), d("2026-12-16"));
        assert_eq!(hit.len(), 1);
        assert_eq!(hit[0].start, "2026-12-16T09:30");
        assert_eq!(hit[0].end, "2026-12-16T10:30");
        assert!(event_instances(&c, "work", true, d("2026-12-17"), d("2026-12-20")).is_empty());
    }

    #[test]
    fn all_day_end_is_inclusive_and_multi_day_overlaps() {
        let c = comp(&ev(&["UID:a", "SUMMARY:Trip", "DTSTART;VALUE=DATE:20261224", "DTEND;VALUE=DATE:20261227"]));
        let hit = event_instances(&c, "p", true, d("2026-12-26"), d("2026-12-26"));
        assert_eq!(hit.len(), 1);
        assert!(hit[0].all_day);
        assert_eq!((hit[0].start.as_str(), hit[0].end.as_str()), ("2026-12-24", "2026-12-26"));
        assert!(event_instances(&c, "p", true, d("2026-12-27"), d("2026-12-28")).is_empty());
    }

    #[test]
    fn event_crossing_midnight_shows_on_both_days() {
        let c = comp(&ev(&["UID:a", "SUMMARY:Late", "DTSTART:20261216T230000", "DTEND:20261217T010000"]));
        assert_eq!(event_instances(&c, "p", true, d("2026-12-17"), d("2026-12-17")).len(), 1);
    }

    #[test]
    fn weekly_rule_with_byday_count_and_exdate() {
        // Mon+Wed, 3 occurrences starting Mon 2026-12-14, Wed 16th excluded.
        let c = comp(&ev(&[
            "UID:a", "SUMMARY:Gym", "DTSTART:20261214T180000", "DTEND:20261214T190000",
            "RRULE:FREQ=WEEKLY;BYDAY=MO,WE;COUNT=3", "EXDATE:20261216T180000",
        ]));
        let days: Vec<String> = event_instances(&c, "p", true, d("2026-12-01"), d("2027-01-31"))
            .into_iter()
            .map(|e| e.start[..10].to_string())
            .collect();
        // COUNT counts excluded ones too: 14th, 16th (excluded), 21st.
        assert_eq!(days, ["2026-12-14", "2026-12-21"]);
    }

    #[test]
    fn daily_until_and_interval() {
        let c = comp(&ev(&["UID:a", "SUMMARY:x", "DTSTART:20261201T080000", "RRULE:FREQ=DAILY;INTERVAL=3;UNTIL=20261212T000000Z"]));
        let days: Vec<String> = event_instances(&c, "p", true, d("2026-12-01"), d("2026-12-31"))
            .into_iter()
            .map(|e| e.start[..10].to_string())
            .collect();
        assert_eq!(days, ["2026-12-01", "2026-12-04", "2026-12-07", "2026-12-10"]);
    }

    #[test]
    fn monthly_ordinal_weekday_and_day_skipping() {
        // First Monday of each month.
        let c = comp(&ev(&["UID:a", "SUMMARY:x", "DTSTART:20261207T100000", "RRULE:FREQ=MONTHLY;BYDAY=1MO"]));
        let days: Vec<String> = event_instances(&c, "p", true, d("2026-12-01"), d("2027-03-31"))
            .into_iter()
            .map(|e| e.start[..10].to_string())
            .collect();
        assert_eq!(days, ["2026-12-07", "2027-01-04", "2027-02-01", "2027-03-01"]);
        // The 31st skips short months.
        let c = comp(&ev(&["UID:b", "SUMMARY:x", "DTSTART:20261031T100000", "RRULE:FREQ=MONTHLY"]));
        let days: Vec<String> = event_instances(&c, "p", true, d("2026-10-01"), d("2027-01-31"))
            .into_iter()
            .map(|e| e.start[..10].to_string())
            .collect();
        assert_eq!(days, ["2026-10-31", "2026-12-31", "2027-01-31"]);
    }

    #[test]
    fn yearly_birthday_all_day() {
        let c = comp(&ev(&["UID:a", "SUMMARY:Anna", "DTSTART;VALUE=DATE:20100318", "RRULE:FREQ=YEARLY"]));
        let hit = event_instances(&c, "b", true, d("2027-03-01"), d("2027-03-31"));
        assert_eq!(hit.len(), 1);
        assert_eq!(hit[0].start, "2027-03-18");
        assert!(hit[0].recurring);
    }

    #[test]
    fn unparsable_rrule_shows_first_occurrence_only() {
        let c = comp(&ev(&["UID:a", "SUMMARY:x", "DTSTART:20261201T080000", "RRULE:FREQ=SECONDLY"]));
        assert_eq!(event_instances(&c, "p", true, d("2026-12-01"), d("2026-12-31")).len(), 1);
    }

    #[test]
    fn add_event_round_trips_and_deletes() {
        let dir = tempfile::tempdir().unwrap();
        let uid = add_event_in(dir.path(), &NewEvent {
            calendar: "work".into(),
            title: "Plan; review, \\ and more".into(),
            date: "2026-12-16".into(),
            start: "09:30".into(),
            end: "10:15".into(),
            all_day: false,
            location: "Room 4".into(),
        })
        .unwrap();
        let found = events_in(dir.path(), d("2026-12-16"), d("2026-12-16"));
        assert_eq!(found.len(), 1);
        assert_eq!(found[0].uid, uid);
        assert_eq!(found[0].title, "Plan; review, \\ and more");
        assert_eq!(found[0].location, "Room 4");
        assert_eq!((found[0].start.as_str(), found[0].end.as_str()), ("2026-12-16T09:30", "2026-12-16T10:15"));
        assert_eq!(found[0].calendar, "work");
        assert!(found[0].removable);
        delete_in(dir.path(), &uid).unwrap();
        assert!(events_in(dir.path(), d("2026-12-16"), d("2026-12-16")).is_empty());
    }

    #[test]
    fn add_event_handles_all_day_overnight_and_validation() {
        let dir = tempfile::tempdir().unwrap();
        let base = NewEvent { calendar: String::new(), title: "x".into(), date: "2026-12-16".into(), start: "22:00".into(), end: "01:00".into(), all_day: false, location: String::new() };
        add_event_in(dir.path(), &base).unwrap();
        let found = events_in(dir.path(), d("2026-12-16"), d("2026-12-17"));
        assert_eq!(found[0].end, "2026-12-17T01:00");
        assert_eq!(found[0].calendar, "personal");
        add_event_in(dir.path(), &NewEvent { all_day: true, title: "Holiday".into(), ..base.clone() }).unwrap();
        assert!(events_in(dir.path(), d("2026-12-16"), d("2026-12-16")).iter().any(|e| e.all_day));
        assert!(add_event_in(dir.path(), &NewEvent { title: "  ".into(), ..base.clone() }).is_err());
        assert!(add_event_in(dir.path(), &NewEvent { date: "2026-02-31".into(), ..base.clone() }).is_err());
        assert!(add_event_in(dir.path(), &NewEvent { start: "25:00".into(), ..base.clone() }).is_err());
        assert!(add_event_in(dir.path(), &NewEvent { calendar: "../evil".into(), ..base }).is_err());
    }

    #[test]
    fn delete_refuses_path_tricks() {
        let dir = tempfile::tempdir().unwrap();
        assert!(delete_in(dir.path(), "../x").is_err());
        assert!(delete_in(dir.path(), ".hidden").is_err());
        assert!(delete_in(dir.path(), "missing").is_err());
    }

    #[test]
    fn tasks_add_toggle_and_sort() {
        let dir = tempfile::tempdir().unwrap();
        let a = add_task_in(dir.path(), &NewTask { calendar: String::new(), title: "Later".into(), due: String::new() }).unwrap();
        let b = add_task_in(dir.path(), &NewTask { calendar: String::new(), title: "Soon".into(), due: "2026-12-18".into() }).unwrap();
        let list = tasks_in(dir.path());
        assert_eq!(list[0].title, "Soon");
        assert_eq!(list[0].due, "2026-12-18");
        assert!(!list[0].done);
        set_task_done_in(dir.path(), &b, true).unwrap();
        let list = tasks_in(dir.path());
        assert_eq!(list.last().unwrap().title, "Soon");
        assert!(list.last().unwrap().done);
        set_task_done_in(dir.path(), &b, false).unwrap();
        assert!(!tasks_in(dir.path()).iter().find(|t| t.uid == b).unwrap().done);
        // Tasks never show up as events.
        assert!(events_in(dir.path(), d("2026-12-01"), d("2026-12-31")).is_empty());
        assert!(set_task_done_in(dir.path(), &a, true).is_ok());
    }

    #[test]
    fn calendars_come_from_subdirectories() {
        let dir = tempfile::tempdir().unwrap();
        std::fs::create_dir(dir.path().join("work")).unwrap();
        std::fs::create_dir(dir.path().join(".hidden")).unwrap();
        std::fs::create_dir(dir.path().join("home")).unwrap();
        std::fs::write(dir.path().join("home").join("displayname"), "Home sweet home\n").unwrap();
        std::fs::write(dir.path().join("loose.ics"), "BEGIN:VCALENDAR\nEND:VCALENDAR\n").unwrap();
        let names: Vec<(String, String)> = calendar_dirs(dir.path()).into_iter().map(|c| (c.id, c.name)).collect();
        assert_eq!(names, [
            ("default".into(), "Default".into()),
            ("home".into(), "Home sweet home".into()),
            ("work".into(), "Work".into()),
        ]);
    }

    #[test]
    fn folds_long_lines_without_splitting_characters() {
        let long = format!("SUMMARY:{}", "è".repeat(60));
        let folded = fold(&long);
        assert!(folded.split("\r\n").all(|l| l.len() <= 75));
        let unfolded = folded.replace("\r\n ", "");
        assert_eq!(unfolded, long);
    }
}
