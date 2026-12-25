//! Clock panel request handlers: saved places, Open-Meteo forecasts and the
//! local `.ics` calendar. Everything that touches the network or the disk
//! runs off the client's reader thread.

use std::sync::Mutex;
use std::time::Duration;

use serde::Serialize;

use super::Ctx;
use crate::calendar::{self, CalendarInfo, Event, NewEvent, NewTask, Task};
use crate::civil::parse_date;
use crate::places::{GeoResult, NewPlace, Place, PlacesFile};
use crate::weather::{self, WeatherBody};

/// Serializes read-modify-write cycles of `places.json`.
static PLACES_LOCK: Mutex<()> = Mutex::new(());

/// `places` reply body.
#[derive(Serialize)]
struct PlacesBody {
    places: Vec<Place>,
    selected: String,
    error: String,
}

impl PlacesBody {
    fn new(file: PlacesFile, error: String) -> Self {
        Self { places: file.places, selected: file.selected, error }
    }
}

/// `placesSearch` reply body.
#[derive(Serialize)]
struct SearchBody {
    query: String,
    results: Vec<GeoResult>,
    error: String,
}

/// `calendarEvents` reply body.
#[derive(Serialize)]
struct EventsBody {
    from: String,
    to: String,
    calendars: Vec<CalendarInfo>,
    events: Vec<Event>,
    error: String,
}

/// `tasks` reply body.
#[derive(Serialize)]
struct TasksBody {
    calendars: Vec<CalendarInfo>,
    tasks: Vec<Task>,
    error: String,
}

/// `calendarResult` reply body: the outcome of a write.
#[derive(Serialize)]
struct ResultBody {
    action: &'static str,
    ok: bool,
    error: String,
    uid: String,
}

fn result(action: &'static str, outcome: anyhow::Result<String>) -> ResultBody {
    match outcome {
        Ok(uid) => ResultBody { action, ok: true, error: String::new(), uid },
        Err(e) => {
            eprintln!("lomo-ctl daemon: calendar {action} failed: {e}");
            ResultBody { action, ok: false, error: e.to_string(), uid: String::new() }
        }
    }
}

fn locked<T>(f: impl FnOnce() -> T) -> T {
    let _g = PLACES_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    f()
}

pub(super) fn places_get(ctx: &Ctx) {
    ctx.spawn(|ctx| ctx.send("places", &PlacesBody::new(PlacesFile::load(), String::new())));
}

pub(super) fn places_search(ctx: &Ctx, query: String) {
    ctx.spawn(move |ctx| {
        let (results, error) = match crate::places::search(&query) {
            Ok(r) => (r, String::new()),
            Err(e) => (Vec::new(), e.to_string()),
        };
        ctx.send("placesSearch", &SearchBody { query, results, error });
    });
}

/// Apply `change` to the places file, persist it and reply with the result.
fn mutate_places(ctx: &Ctx, change: impl FnOnce(&mut PlacesFile) -> anyhow::Result<()> + Send + 'static) {
    ctx.spawn(move |ctx| {
        let body = locked(|| {
            let mut file = PlacesFile::load();
            let error = match change(&mut file).and_then(|_| file.save()) {
                Ok(()) => String::new(),
                Err(e) => {
                    file = PlacesFile::load();
                    e.to_string()
                }
            };
            PlacesBody::new(file, error)
        });
        ctx.send("places", &body);
    });
}

pub(super) fn places_add(ctx: &Ctx, place: NewPlace) {
    mutate_places(ctx, move |f| f.add(place).map(|_| ()));
}

pub(super) fn places_remove(ctx: &Ctx, id: String) {
    mutate_places(ctx, move |f| {
        f.remove(&id)?;
        weather::drop_cache(&id);
        Ok(())
    });
}

pub(super) fn places_select(ctx: &Ctx, id: String) {
    mutate_places(ctx, move |f| f.select(&id));
}

pub(super) fn weather_get(ctx: &Ctx, place: Option<String>, force: bool) {
    ctx.spawn(move |ctx| {
        let file = PlacesFile::load();
        let found = match place.as_deref() {
            Some(id) => file.find(id),
            None => file.selected_place(),
        };
        let body = match found {
            Some(p) => weather::get(p, force),
            None => WeatherBody {
                place: String::new(),
                stale: false,
                error: "no place selected".to_string(),
                forecast: None,
            },
        };
        ctx.send("weather", &body);
    });
}

/// Keep every saved place's forecast cache warm: refresh all places every
/// 30 minutes, so opening the panel (or a place chip) is instant.
pub(super) fn refresh_loop() {
    // Let the session settle (and the network come up) before the first pass.
    std::thread::sleep(Duration::from_secs(20));
    loop {
        for place in PlacesFile::load().places {
            let body = weather::get(&place, true);
            if !body.error.is_empty() {
                eprintln!("lomo-ctl daemon: weather refresh for {} failed: {}", place.id, body.error);
            }
        }
        std::thread::sleep(Duration::from_secs(weather::FRESH_SECS as u64));
    }
}

pub(super) fn calendar_events(ctx: &Ctx, from: String, to: String) {
    ctx.spawn(move |ctx| {
        let outcome = match (parse_date(&from), parse_date(&to)) {
            (Some(a), Some(b)) => calendar::events(a, b),
            _ => Err(anyhow::anyhow!("dates must be YYYY-MM-DD")),
        };
        let calendars = calendar::list_calendars().unwrap_or_default();
        let (events, error) = match outcome {
            Ok(e) => (e, String::new()),
            Err(e) => (Vec::new(), e.to_string()),
        };
        ctx.send("calendarEvents", &EventsBody { from, to, calendars, events, error });
    });
}

pub(super) fn calendar_add(ctx: &Ctx, event: NewEvent) {
    ctx.spawn(move |ctx| ctx.send("calendarResult", &result("add", calendar::add_event(&event))));
}

pub(super) fn calendar_delete(ctx: &Ctx, uid: String) {
    ctx.spawn(move |ctx| {
        let outcome = calendar::delete(&uid).map(|_| uid.clone());
        ctx.send("calendarResult", &result("delete", outcome));
    });
}

pub(super) fn tasks_get(ctx: &Ctx) {
    ctx.spawn(|ctx| {
        let calendars = calendar::list_calendars().unwrap_or_default();
        let (tasks, error) = match calendar::tasks() {
            Ok(t) => (t, String::new()),
            Err(e) => (Vec::new(), e.to_string()),
        };
        ctx.send("tasks", &TasksBody { calendars, tasks, error });
    });
}

pub(super) fn task_add(ctx: &Ctx, task: NewTask) {
    ctx.spawn(move |ctx| ctx.send("calendarResult", &result("taskAdd", calendar::add_task(&task))));
}

pub(super) fn task_done(ctx: &Ctx, uid: String, done: bool) {
    ctx.spawn(move |ctx| {
        let outcome = calendar::set_task_done(&uid, done).map(|_| uid.clone());
        ctx.send("calendarResult", &result("taskDone", outcome));
    });
}
