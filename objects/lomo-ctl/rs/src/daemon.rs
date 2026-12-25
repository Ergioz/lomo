//! `lomo-ctl daemon`: keep a typed Niri event-stream connection and broadcast
//! compact NDJSON state snapshots to `lomo-shell` over a per-user Unix socket.
//!
//! Clients receive the current snapshot on connect and a new line whenever the
//! snapshot actually changes; there is no polling in either direction. Clients
//! may send NDJSON commands (see [`Command`]): focus commands are forwarded to
//! Niri over a fresh short-lived IPC connection, launcher commands are
//! answered by the daemon's `.desktop` index (see [`crate::launcher`]), and the
//! remaining domains live in submodules: [`theme`] (palettes, display state,
//! brightness), [`monitor`] (system telemetry, process and service actions)
//! and [`connectivity`] (VPN and Wi-Fi).

mod clock;
mod connectivity;
mod input;
mod monitor;
mod theme;
mod wellbeing;

use std::io::{BufRead, BufReader, Write};
use std::os::unix::net::{UnixListener, UnixStream};
use std::path::PathBuf;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Arc, Mutex, MutexGuard};
use std::thread;

use anyhow::{Context, Result, bail};
use clap::Args;
use niri_ipc::state::{EventStreamState, EventStreamStatePart};
use niri_ipc::socket::Socket as NiriSocket;
use niri_ipc::{Action, Request, SizeChange, WorkspaceReferenceArg};
use serde::{Deserialize, Serialize};

use crate::calendar::{NewEvent, NewTask};
use crate::disk_index;
use crate::places::NewPlace;
use crate::import::StudioSaveRequest;
use crate::launcher::{AppEntry, Launcher};
use crate::proc_util::Limiter;
use crate::sysstats::{MonitorMetric, MonitorState};
use crate::wifi::EnterpriseConnectReq;
use crate::wellbeing::{FocusSession, Rules};

use theme::DisplayState;

/// Most request-handler threads running at once; beyond this a request runs
/// inline on its client's reader thread (back-pressure, not more threads).
const MAX_REQUEST_THREADS: usize = 16;

/// One workspace in a snapshot, flattened into QML-safe camelCase keys.
#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct WorkspaceOut {
    id: u64,
    idx: u8,
    name: Option<String>,
    output: Option<String>,
    active: bool,
    focused: bool,
    occupied: bool,
    urgent: bool,
    /// The window the workspace would focus; its column is the one Niri keeps in view.
    active_window_id: Option<u64>,
}

/// One open window in a snapshot, for the launcher's quick switcher.
#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct WindowOut {
    id: u64,
    title: Option<String>,
    app_id: Option<String>,
    workspace_id: Option<u64>,
    focused: bool,
    floating: bool,
    /// Where a floating window sits on its workspace's view; `None` for
    /// tiled windows, which Niri 26.04 does not place on screen.
    layout: Option<LayoutOut>,
    /// A tiled window's place in the scrolling layout; the shell derives its screen
    /// position from it (`WindowBoxes.qml`). `None` for floating windows.
    tile: Option<TileOut>,
}

/// A tiled window's slot in its workspace's scrolling layout: 1-based column and row, the
/// tile (window plus border) size, and the border width.
#[derive(Serialize, PartialEq)]
#[serde(rename_all = "camelCase")]
struct TileOut {
    col: usize,
    row: usize,
    w: f64,
    h: f64,
    ring: f64,
}

/// A floating window's geometry, in logical pixels of its output: the window itself
/// (inside Niri's border) and the border's width. The tile Niri reports is the window
/// grown by `ring` on every side.
#[derive(Serialize, PartialEq)]
#[serde(rename_all = "camelCase")]
struct LayoutOut {
    x: f64,
    y: f64,
    w: i32,
    h: i32,
    ring: f64,
}

/// The currently focused window, or `null` when nothing is focused.
#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct FocusedWindow {
    id: u64,
    title: Option<String>,
    app_id: Option<String>,
}

/// Compact snapshot broadcast as one NDJSON line. Keys stay camelCase and
/// never match `on<Capital>`, so QML `JsonAdapter` can bind them directly.
#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct Snapshot {
    workspaces: Vec<WorkspaceOut>,
    windows: Vec<WindowOut>,
    focused_window: Option<FocusedWindow>,
    overview_open: bool,
}

/// Envelope of every per-request reply (unlike snapshots, which are
/// broadcast): the `type` tag lets one client connection tell replies and
/// snapshots apart line by line, followed by the flattened body's fields.
#[derive(Serialize)]
struct Reply<'a, T: Serialize> {
    #[serde(rename = "type")]
    kind: &'static str,
    #[serde(flatten)]
    body: &'a T,
}

/// `searchResults` reply body.
#[derive(Serialize)]
struct SearchBody {
    query: String,
    results: Vec<AppEntry>,
}

/// Command sent by a client as one NDJSON line.
#[derive(Deserialize)]
#[serde(tag = "type", rename_all = "camelCase")]
enum Command {
    FocusWorkspace { id: u64 },
    FocusWindow { id: u64 },
    CloseWindow { id: u64 },
    /// Set a window's width as a percentage of the working area (the window
    /// band's resize line: 50 is half width, 100 is full width); the height stays.
    ResizeWindow { id: u64, width: f64 },
    FullscreenWindow { id: u64 },
    Search { query: String },
    Launch { id: String },
    ThemeList,
    ThemeApply { palette: String, mode: String },
    ThemeSave {
        #[serde(flatten)]
        req: StudioSaveRequest,
        mode: String,
    },
    ThemeDelete { id: String },
    ThemePickFiles,
    ThemePickFolder,
    DisplayStateGet,
    DisplayStateSet {
        #[serde(flatten)]
        state: DisplayState,
    },
    VpnStatus,
    VpnToggle { target: Option<String> },
    VpnConnect { target: Option<String> },
    VpnCountries,
    VpnCities { country: String },
    VpnGroups,
    VpnSettings,
    VpnSet { key: String, value: String },
    VpnAccount,
    VpnLogin,
    VpnLogout,
    WifiProfileGet { ssid: String },
    WifiProfileSet { id: String, field: String, value: String },
    WifiForget { id: String },
    WifiConnectEnterprise {
        #[serde(flatten)]
        req: EnterpriseConnectReq,
    },
    WifiConnectHidden {
        ssid: String,
        #[serde(default)]
        password: Option<String>,
    },
    BrightnessGet,
    BrightnessSet { percent: u32 },
    SystemStats,
    MonitorDetail {
        metric: MonitorMetric,
        #[serde(default)]
        grouped: Option<bool>,
        #[serde(default)]
        path: Option<String>,
        #[serde(default, rename = "forceRefresh")]
        force_refresh: Option<bool>,
    },
    NetworkDetail {
        #[serde(default)]
        ping: Option<bool>,
    },
    ServicesDetail,
    ServiceAction {
        unit: String,
        scope: String,
        action: String,
    },
    KillProcess {
        pid: u32,
    },

    PlacesGet,
    PlacesSearch { query: String },
    PlacesAdd {
        #[serde(flatten)]
        place: NewPlace,
    },
    PlacesRemove { id: String },
    PlacesSelect { id: String },
    WeatherGet {
        #[serde(default)]
        place: Option<String>,
        #[serde(default)]
        force: Option<bool>,
    },
    CalendarEvents { from: String, to: String },
    CalendarAdd {
        #[serde(flatten)]
        event: NewEvent,
    },
    CalendarDelete { uid: String },
    TasksGet,
    TaskAdd {
        #[serde(flatten)]
        task: NewTask,
    },
    TaskDone { uid: String, done: bool },

    FocusLog {
        #[serde(flatten)]
        session: FocusSession,
    },
    FocusHistory { from: i64, to: i64 },
    ScreenTimeGet { from: i64, to: i64 },
    WellbeingRulesGet,
    WellbeingRulesSet { rules: Rules },
    WellbeingIdle {
        idle: bool,
        #[serde(default)]
        backdate: i64,
    },
}

#[derive(Default)]
struct State {
    niri: EventStreamState,
    last_line: String,
    launcher: Option<Launcher>,
}

impl State {
    /// The launcher lazily initializes on first use: a daemon started
    /// without a `HOME` (and hence without frecency state) still streams
    /// compositor snapshots.
    fn launcher(&mut self) -> &mut Launcher {
        self.launcher.get_or_insert_with(Launcher::new)
    }
}

/// Lock a daemon mutex, recovering the data if a handler thread panicked
/// while holding it (one failed request must not take the daemon down).
fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

/// Per-client writer handle, identified so its reader thread can remove it.
/// The `Arc<Mutex>` serializes writes to one client: broadcasts from the
/// Niri thread and per-request replies from a client's reader thread never
/// interleave mid-line.
struct Writer {
    id: u64,
    stream: Arc<Mutex<UnixStream>>,
}

/// Daemon-wide shared handles.
#[derive(Clone)]
struct Shared {
    state: Arc<Mutex<State>>,
    writers: Arc<Mutex<Vec<Writer>>>,
    monitor: Arc<MonitorState>,
    limiter: Arc<Limiter>,
    wellbeing: wellbeing::SharedTracker,
    /// Held Super / Shift / mouse buttons, for the window box (see [`input`]).
    input: input::SharedInput,
}

/// Everything a request handler needs: the requesting client's writer plus
/// the shared handles. Cheap to clone into a worker thread.
#[derive(Clone)]
struct Ctx {
    writer: Arc<Mutex<UnixStream>>,
    shared: Shared,
}

impl Ctx {
    /// Send one typed reply line to the requesting client. Serialization or
    /// write failures are logged; a vanished client is not a handler error.
    fn send<T: Serialize>(&self, kind: &'static str, body: &T) {
        match serde_json::to_string(&Reply { kind, body }) {
            Ok(line) => {
                if let Err(e) = respond(&self.writer, &line) {
                    eprintln!("lomo-ctl daemon: reply `{kind}` not delivered: {e}");
                }
            }
            Err(e) => eprintln!("lomo-ctl daemon: failed to serialize `{kind}` reply: {e}"),
        }
    }

    /// Run a slow handler off the reader thread, within the thread budget.
    fn spawn<F: FnOnce(&Ctx) + Send + 'static>(&self, task: F) {
        let ctx = self.clone();
        self.shared.limiter.spawn_or_inline(move || task(&ctx));
    }
}

static NEXT_ID: AtomicU64 = AtomicU64::new(1);

#[derive(Args)]
pub struct DaemonArgs {
    /// Daemon socket path (default: $XDG_RUNTIME_DIR/lomo/daemon.sock).
    #[arg(long, value_name = "PATH")]
    pub socket: Option<PathBuf>,
}

/// External tools the notch telemetry shells out to. The user service gets
/// them through `PATH` in `objects/session/nix/module.nix`; keep the two lists in sync.
const HELPER_TOOLS: &[&str] = &["ip", "ss", "iw", "ping", "nmcli", "zenity", "df", "kill", "curl"];

pub fn run(args: DaemonArgs) -> Result<()> {
    let socket_path = resolve_socket_path(args.socket.as_ref())?;
    let shared = Shared {
        state: Arc::new(Mutex::new(State::default())),
        writers: Arc::new(Mutex::new(Vec::new())),
        monitor: Arc::new(MonitorState::default()),
        limiter: Limiter::new(MAX_REQUEST_THREADS),
        wellbeing: wellbeing::new_tracker(),
        input: input::SharedInput::default(),
    };
    if std::env::var_os("LOMO_SYSSTATS_ROOT").is_none() {
        disk_index::trigger_scan(Arc::clone(&shared.monitor.disk_index));
        if let Some(path_var) = std::env::var_os("PATH") {
            let missing = crate::proc_util::missing_tools(HELPER_TOOLS, &path_var);
            if !missing.is_empty() {
                eprintln!(
                    "lomo-ctl daemon: warning: helper tools missing from PATH ({}); related notch fields stay empty",
                    missing.join(", ")
                );
            }
        }
    }

    // Bind before subscribing: a second daemon instance must fail fast on
    // the occupied socket, without touching the compositor.
    let listener = bind_socket(&socket_path)?;
    eprintln!("lomo-ctl daemon: listening on {}", socket_path.display());
    theme::reset_night_mode_after_boot();

    // Held modifiers go to every client the moment they change, not with the
    // next compositor event. Hermetic test runs (LOMO_SYSSTATS_ROOT) skip the
    // real input devices, unless LOMO_INPUT_DEVICE points the reader at a file or
    // FIFO of events instead (see `input::spawn`).
    if std::env::var_os("LOMO_SYSSTATS_ROOT").is_none() || std::env::var_os("LOMO_INPUT_DEVICE").is_some() {
        let writers = Arc::clone(&shared.writers);
        input::spawn(Arc::clone(&shared.input), move |held| {
            broadcast(&writers, &modifiers_line(held));
        });
    }

    // Seed the runtime OSD state file so lomo-shell's FileView has something
    // to watch from the very first connection, and likewise the Active
    // Theme state file: a FileView cannot watch a file that does not exist
    // yet, so without seeds the first live theme apply would never repaint
    // the shell on a fresh machine.
    crate::brightness::seed_osd_file();
    crate::apply::seed_current_file();
    // The shell's trigger FileViews (launcher, lock, notch) need their files to exist as well.
    crate::launcher::seed_trigger_file();
    crate::lock::seed_trigger_file();
    crate::notch::seed_trigger_file();
    // Heartbeat: the shell reconnects after 120 s without a line, and an idle desktop sends none.
    // The shell ignores tagged lines it does not know, so older shells simply skip the ping.
    {
        let writers = Arc::clone(&shared.writers);
        thread::spawn(move || loop {
            thread::sleep(std::time::Duration::from_secs(30));
            broadcast(&writers, "{\"type\":\"ping\"}\n");
        });
    }
    thread::spawn(clock::refresh_loop);
    {
        let tracker = Arc::clone(&shared.wellbeing);
        thread::spawn(move || wellbeing::flush_loop(tracker));
    }

    // Index the launcher eagerly: the first search query then answers from
    // memory. A scan failure is not fatal; searches just come back empty.
    lock(&shared.state).launcher = Some(Launcher::new());

    {
        let shared = shared.clone();
        thread::spawn(move || listen_for_clients(listener, &shared));
    }

    // Subscribe to the compositor event stream; niri always sends the full
    // current state up front, so the first broadcast is a complete snapshot.
    let mut niri = NiriSocket::connect()
        .context("failed to connect to the Niri IPC socket ($NIRI_SOCKET)")?;
    match niri.send(Request::EventStream)? {
        Ok(niri_ipc::Response::Handled) => {}
        other => bail!("unexpected reply to the EventStream request: {other:?}"),
    }
    let mut read_events = niri.read_events();

    loop {
        let event = read_events().context("Niri event stream ended; is the compositor still running?")?;

        let line = {
            let mut state = lock(&shared.state);
            state.niri.apply(event);
            let focused_app = state
                .niri
                .windows
                .windows
                .values()
                .find(|w| w.is_focused)
                .and_then(|w| w.app_id.clone());
            lock(&shared.wellbeing).set_focus(focused_app, crate::civil::unix_now());
            let snapshot = snapshot(&state.niri);
            match serde_json::to_string(&snapshot) {
                Ok(line) => {
                    if line == state.last_line {
                        continue;
                    }
                    state.last_line = line.clone();
                    line
                }
                Err(e) => bail!("failed to serialize snapshot: {e}"),
            }
        };

        broadcast(&shared.writers, &(line + "\n"));
    }
}

/// Default daemon socket: `$XDG_RUNTIME_DIR/lomo/daemon.sock`.
fn resolve_socket_path(flag: Option<&PathBuf>) -> Result<PathBuf> {
    if let Some(path) = flag {
        return Ok(path.clone());
    }
    let runtime = std::env::var_os("XDG_RUNTIME_DIR")
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .ok_or_else(|| anyhow::anyhow!("XDG_RUNTIME_DIR is not set; pass --socket"))?;
    Ok(runtime.join("lomo").join("daemon.sock"))
}

/// Bind the daemon socket, refusing to steal it from a running daemon and
/// cleaning up a stale socket file left by a crashed one.
fn bind_socket(path: &std::path::Path) -> Result<UnixListener> {
    if path.exists() {
        match UnixStream::connect(path) {
            Ok(_) => bail!("another lomo-ctl daemon is already listening on {}", path.display()),
            Err(_) => {
                std::fs::remove_file(path)
                    .with_context(|| format!("failed to remove stale socket {}", path.display()))?;
            }
        }
    }
    if let Some(parent) = path.parent() {
        std::fs::create_dir_all(parent)
            .with_context(|| format!("failed to create {}", parent.display()))?;
    }
    UnixListener::bind(path).with_context(|| format!("failed to bind {}", path.display()))
}


/// Accept clients forever; each client gets the current snapshot, a reader
/// thread for its commands, and a registered writer for broadcasts.
fn listen_for_clients(listener: UnixListener, shared: &Shared) {
    loop {
        match listener.accept() {
            Ok((stream, _)) => {
                eprintln!("lomo-ctl daemon: client connected");
                if let Err(e) = serve_client(stream, shared) {
                    eprintln!("lomo-ctl daemon: {e}");
                }
            }
            Err(e) => eprintln!("lomo-ctl daemon: accept failed: {e}"),
        }
    }
}

/// Register a client: replay the current snapshot to it, then serve commands.
/// Command replies go only to the requesting client, through the same
/// per-client mutex the broadcast path uses, so lines never interleave.
fn serve_client(stream: UnixStream, shared: &Shared) -> Result<()> {
    let id = NEXT_ID.fetch_add(1, Ordering::Relaxed);
    let writer = Arc::new(Mutex::new(stream.try_clone().context("failed to clone client stream")?));

    // Hold the writer list from the replay until the client is in it: `broadcast` takes the same
    // lock, so a snapshot or modifier change cannot fall between the replayed state and the
    // registration (the client would miss it until the next change). A change that lands just
    // before is replayed and then broadcast once more, which is harmless. Nothing that holds the
    // state or input lock waits for this one, so the order writers -> state -> input is safe.
    let mut writers = lock(&shared.writers);

    // Replay: a client that connects between events still sees current state.
    // A failed replay (the client already closed) must not abort serving:
    // its commands are still buffered in the socket and get processed.
    let replay = lock(&shared.state).last_line.clone();
    if !replay.is_empty() {
        if let Err(e) = respond(&writer, &replay) {
            eprintln!("lomo-ctl daemon: replay to client {id} failed: {e}");
        }
    }

    // Nothing held is the clients' default, so only a held state is replayed.
    let held = lock(&shared.input).current();
    if held != input::Modifiers::default() {
        if let Err(e) = respond(&writer, &modifiers_line(held)) {
            eprintln!("lomo-ctl daemon: modifiers replay to client {id} failed: {e}");
        }
    }

    writers.push(Writer {
        id,
        stream: Arc::clone(&writer),
    });
    drop(writers);

    let shared = shared.clone();
    thread::spawn(move || {
        let ctx = Ctx {
            writer,
            shared: shared.clone(),
        };
        let result = read_commands(stream, &ctx);
        remove_writer(&shared.writers, id);
        eprintln!("lomo-ctl daemon: client disconnected ({result:?})");
    });
    Ok(())
}

/// Read NDJSON commands from a client until it disconnects.
fn read_commands(stream: UnixStream, ctx: &Ctx) -> Result<()> {
    let reader = BufReader::new(stream);
    for line in reader.lines() {
        let line = line.context("client read failed")?;
        let trimmed = line.trim();
        if trimmed.is_empty() {
            continue;
        }
        match serde_json::from_str::<Command>(trimmed) {
            Ok(command) => dispatch(command, ctx)?,
            Err(e) => eprintln!("lomo-ctl daemon: ignoring bad client command: {e}"),
        }
    }
    Ok(())
}

/// Route one parsed command to its domain handler.
fn dispatch(command: Command, ctx: &Ctx) -> Result<()> {
    match command {
        // Compositor and launcher.
        Command::FocusWorkspace { id } => focus_workspace(id)?,
        Command::FocusWindow { id } => focus_window(id)?,
        Command::CloseWindow { id } => {
            if let Err(e) = close_window(id) {
                eprintln!("lomo-ctl daemon: close window {id} failed: {e}");
            }
        }
        Command::ResizeWindow { id, width } => {
            if let Err(e) = resize_window(id, width) {
                eprintln!("lomo-ctl daemon: resize window {id} failed: {e}");
            }
        }
        Command::FullscreenWindow { id } => {
            if let Err(e) = niri_action(Action::FullscreenWindow { id: Some(id) }) {
                eprintln!("lomo-ctl daemon: fullscreen window {id} failed: {e}");
            }
        }
        Command::Search { query } => search(ctx, query),
        Command::Launch { id } => launch(ctx, &id),

        // Theme, display and brightness.
        Command::ThemeList => theme::list(ctx),
        Command::ThemeApply { palette, mode } => theme::apply(&palette, &mode),
        Command::ThemeSave { req, mode } => theme::save(ctx, req, mode),
        Command::ThemeDelete { id } => theme::delete(ctx, id),
        Command::ThemePickFiles => theme::pick_files(ctx),
        Command::ThemePickFolder => theme::pick_folder(ctx),
        Command::DisplayStateGet => theme::display_get(ctx),
        Command::DisplayStateSet { state } => theme::display_set(&state),
        Command::BrightnessGet => theme::brightness_get(ctx),
        Command::BrightnessSet { percent } => theme::brightness_set(ctx, percent),

        // VPN and Wi-Fi.
        Command::VpnStatus => connectivity::vpn_status(ctx),
        Command::VpnToggle { target } => connectivity::vpn_toggle(ctx, target),
        Command::VpnConnect { target } => connectivity::vpn_connect(ctx, target),
        Command::VpnCountries => connectivity::vpn_countries(ctx),
        Command::VpnCities { country } => connectivity::vpn_cities(ctx, country),
        Command::VpnGroups => connectivity::vpn_groups(ctx),
        Command::VpnSettings => connectivity::vpn_settings(ctx),
        Command::VpnSet { key, value } => connectivity::vpn_set(ctx, key, value),
        Command::VpnAccount => connectivity::vpn_account(ctx),
        Command::VpnLogin => connectivity::vpn_login(ctx),
        Command::VpnLogout => connectivity::vpn_logout(ctx),
        Command::WifiProfileGet { ssid } => connectivity::wifi_profile_get(ctx, ssid),
        Command::WifiProfileSet { id, field, value } => {
            connectivity::wifi_profile_set(ctx, id, field, value)
        }
        Command::WifiForget { id } => connectivity::wifi_forget(ctx, id),
        Command::WifiConnectEnterprise { req } => connectivity::wifi_connect_enterprise(ctx, req),
        Command::WifiConnectHidden { ssid, password } => {
            connectivity::wifi_connect_hidden(ctx, ssid, password)
        }

        // Monitor telemetry and actions.
        Command::SystemStats => monitor::system_stats(ctx),
        Command::MonitorDetail {
            metric,
            grouped,
            path,
            force_refresh,
        } => monitor::monitor_detail(ctx, metric, grouped, path, force_refresh),
        Command::NetworkDetail { ping } => monitor::network_detail(ctx, ping.unwrap_or(false)),
        Command::ServicesDetail => monitor::services_detail(ctx),
        Command::ServiceAction { unit, scope, action } => {
            monitor::service_action(ctx, unit, scope, action)
        }
        Command::KillProcess { pid } => monitor::kill_process(ctx, pid),

        // Clock panel: places, weather, calendar.
        Command::PlacesGet => clock::places_get(ctx),
        Command::PlacesSearch { query } => clock::places_search(ctx, query),
        Command::PlacesAdd { place } => clock::places_add(ctx, place),
        Command::PlacesRemove { id } => clock::places_remove(ctx, id),
        Command::PlacesSelect { id } => clock::places_select(ctx, id),
        Command::WeatherGet { place, force } => {
            clock::weather_get(ctx, place, force.unwrap_or(false))
        }
        Command::CalendarEvents { from, to } => clock::calendar_events(ctx, from, to),
        Command::CalendarAdd { event } => clock::calendar_add(ctx, event),
        Command::CalendarDelete { uid } => clock::calendar_delete(ctx, uid),
        Command::TasksGet => clock::tasks_get(ctx),
        Command::TaskAdd { task } => clock::task_add(ctx, task),
        Command::TaskDone { uid, done } => clock::task_done(ctx, uid, done),

        // Wellbeing: focus history, rules, screen time.
        Command::FocusLog { session } => wellbeing::focus_log(ctx, session),
        Command::FocusHistory { from, to } => wellbeing::focus_history(ctx, from, to),
        Command::ScreenTimeGet { from, to } => wellbeing::screen_time(ctx, from, to),
        Command::WellbeingRulesGet => wellbeing::rules_get(ctx),
        Command::WellbeingRulesSet { rules } => wellbeing::rules_set(ctx, rules),
        Command::WellbeingIdle { idle, backdate } => wellbeing::idle(ctx, idle, backdate),
    }
    Ok(())
}

/// Answer a launcher search from the daemon's `.desktop` index.
fn search(ctx: &Ctx, query: String) {
    let results = lock(&ctx.shared.state).launcher().search(&query);
    ctx.send("searchResults", &SearchBody { query, results });
}

fn launch(ctx: &Ctx, id: &str) {
    let launched = lock(&ctx.shared.state).launcher().launch(id);
    if let Err(e) = launched {
        eprintln!("lomo-ctl daemon: launch of `{id}` failed: {e}");
    }
}

/// Write one NDJSON line to a single client.
fn respond(writer: &Arc<Mutex<UnixStream>>, line: &str) -> Result<()> {
    let mut line = line.to_string();
    if !line.ends_with('\n') {
        line.push('\n');
    }
    lock(writer)
        .write_all(line.as_bytes())
        .context("failed to write to client")
}

/// Forward one action to Niri over a fresh short-lived connection.
fn niri_action(action: Action) -> Result<()> {
    let mut niri = NiriSocket::connect()
        .context("failed to connect to the Niri IPC socket ($NIRI_SOCKET)")?;
    match niri.send(Request::Action(action)) {
        Ok(Ok(_)) => Ok(()),
        Ok(Err(message)) => bail!("niri rejected the request: {message}"),
        Err(e) => Err(e).context("failed to send the request to niri"),
    }
}

fn focus_workspace(id: u64) -> Result<()> {
    niri_action(Action::FocusWorkspace {
        reference: WorkspaceReferenceArg::Id(id),
    })
}

fn focus_window(id: u64) -> Result<()> {
    niri_action(Action::FocusWindow { id })
}

fn close_window(id: u64) -> Result<()> {
    niri_action(Action::CloseWindow { id: Some(id) })
}

/// Set a window's width as a percentage of the working area; its height stays.
fn resize_window(id: u64, width: f64) -> Result<()> {
    niri_action(Action::SetWindowWidth {
        id: Some(id),
        change: SizeChange::SetProportion(width),
    })
}

/// One `{"type":"modifiers",...}` line (newline included) for the clients.
fn modifiers_line(held: input::Modifiers) -> String {
    match serde_json::to_string(&Reply { kind: "modifiers", body: &held }) {
        Ok(line) => line + "\n",
        Err(e) => {
            eprintln!("lomo-ctl daemon: failed to serialize modifiers: {e}");
            String::new()
        }
    }
}

fn remove_writer(writers: &Arc<Mutex<Vec<Writer>>>, id: u64) {
    lock(writers).retain(|w| w.id != id);
}

/// Write one line to every connected client, dropping broken writers.
fn broadcast(writers: &Arc<Mutex<Vec<Writer>>>, line: &str) {
    lock(writers).retain_mut(|w| lock(&w.stream).write_all(line.as_bytes()).is_ok());
}

/// Build the compact client-facing snapshot from the event-stream state.
fn snapshot(state: &EventStreamState) -> Snapshot {
    let mut workspaces: Vec<WorkspaceOut> = state
        .workspaces
        .workspaces
        .values()
        .map(|w| WorkspaceOut {
            id: w.id,
            idx: w.idx,
            name: w.name.clone(),
            output: w.output.clone(),
            active: w.is_active,
            focused: w.is_focused,
            occupied: w.active_window_id.is_some(),
            urgent: w.is_urgent,
            active_window_id: w.active_window_id,
        })
        .collect();
    workspaces.sort_by(|a, b| {
        (a.output.clone().unwrap_or_default(), a.idx, a.id)
            .cmp(&(b.output.clone().unwrap_or_default(), b.idx, b.id))
    });

    let focused_window = state
        .windows
        .windows
        .values()
        .find(|w| w.is_focused)
        .map(|w| FocusedWindow {
            id: w.id,
            title: w.title.clone(),
            app_id: w.app_id.clone(),
        });

    // All open windows for the launcher's quick switcher: the focused one
    // first, then most recently focused (Niri's focus_timestamp is meant
    // exactly for MRU switchers), so the list opens in Alt-Tab order.
    let mut ordered: Vec<&niri_ipc::Window> = state.windows.windows.values().collect();
    ordered.sort_by(|a, b| {
        b.is_focused.cmp(&a.is_focused).then_with(|| {
            // `Timestamp` is not `Ord`, so compare its parts as a tuple.
            let last = |w: &niri_ipc::Window| w.focus_timestamp.map(|t| (t.secs, t.nanos));
            last(b).cmp(&last(a))
        })
        .then_with(|| a.id.cmp(&b.id))
    });
    let windows: Vec<WindowOut> = ordered
        .into_iter()
        .map(|w| WindowOut {
            id: w.id,
            title: w.title.clone(),
            app_id: w.app_id.clone(),
            workspace_id: w.workspace_id,
            focused: w.is_focused,
            floating: w.is_floating,
            layout: w.layout.tile_pos_in_workspace_view.filter(|_| w.is_floating).map(|(x, y)| {
                let (off_x, off_y) = w.layout.window_offset_in_tile;
                LayoutOut {
                    x: x + off_x,
                    y: y + off_y,
                    w: w.layout.window_size.0,
                    h: w.layout.window_size.1,
                    ring: off_x,
                }
            }),
            tile: w
                .layout
                .pos_in_scrolling_layout
                .filter(|_| !w.is_floating)
                .map(|(col, row)| TileOut {
                    col,
                    row,
                    w: w.layout.tile_size.0,
                    h: w.layout.tile_size.1,
                    ring: w.layout.window_offset_in_tile.0,
                }),
        })
        .collect();

    Snapshot {
        workspaces,
        windows,
        focused_window,
        overview_open: state.overview.is_open,
    }
}

