//! Daemon integration tests: run the compiled `lomo-ctl daemon` against a
//! fake Niri IPC socket replaying scripted typed events, then assert on the
//! NDJSON snapshots a real Unix-socket client receives.
#![allow(clippy::disallowed_methods)] // tests wait on their own short-lived child processes

use std::io::{BufRead, BufReader, Write};
use std::os::unix::net::{UnixListener, UnixStream};
use std::process::{Child, Command, Stdio};
use std::sync::mpsc;
use std::thread;
use std::time::Duration;

use niri_ipc::{Action, Event, Reply, Request, Window, WindowLayout, Workspace, WorkspaceReferenceArg};
use tempfile::TempDir;

const BIN: &str = env!("CARGO_BIN_EXE_lomo-ctl");

fn workspace(id: u64, idx: u8, name: Option<&str>, active: bool, focused: bool, window: Option<u64>) -> Workspace {
    Workspace {
        id,
        idx,
        name: name.map(String::from),
        output: Some("DP-1".to_string()),
        is_urgent: false,
        is_active: active,
        is_focused: focused,
        active_window_id: window,
    }
}

fn window(id: u64, title: Option<&str>, app_id: Option<&str>, workspace_id: u64, focused: bool) -> Window {
    Window {
        id,
        title: title.map(String::from),
        app_id: app_id.map(String::from),
        pid: None,
        workspace_id: Some(workspace_id),
        is_focused: focused,
        is_floating: false,
        is_urgent: false,
        layout: WindowLayout {
            pos_in_scrolling_layout: Some((1, 1)),
            tile_size: (800.0, 600.0),
            window_size: (800, 600),
            tile_pos_in_workspace_view: None,
            window_offset_in_tile: (0.0, 0.0),
        },
        focus_timestamp: None,
    }
}

/// One scripted fake-Niri event-stream exchange.
struct FakeNiri {
    #[allow(dead_code)] // owns the temp dirs for the lifetime of the fixture
    dir: TempDir,
    daemon_socket: std::path::PathBuf,
    events: mpsc::Sender<Event>,
    requests: mpsc::Receiver<String>,
    first_request: Option<String>,
}

impl FakeNiri {
    fn start() -> (Self, Child) {
        Self::start_with_env(Vec::new())
    }

    /// Start the daemon with extra environment variables, for tests that
    /// exercise more than the compositor stream (e.g. the theme engine,
    /// which must only touch the sandbox's XDG directories).
    fn start_with_env(env: Vec<(&str, std::path::PathBuf)>) -> (Self, Child) {
        let dir = TempDir::new().expect("temp dir");
        let niri_path = dir.path().join("niri.sock");
        let daemon_socket = dir.path().join("lomo").join("daemon.sock");
        let runtime_dir = dir.path().to_path_buf();
        let listener = UnixListener::bind(&niri_path).expect("bind fake niri socket");

        let (events_tx, events_rx) = mpsc::channel::<Event>();
        let (requests_tx, requests_rx) = mpsc::channel::<String>();
        let (first_tx, first_rx) = mpsc::channel::<String>();

        // Fake compositor thread: handshake the daemon's event-stream
        // connection, then hand scripted events to a relay thread so this
        // thread stays free to accept the daemon's short-lived action
        // connections (which happen later, concurrently with the stream).
        thread::spawn(move || {
            let (stream, _) = listener.accept().expect("daemon connects to niri");
            let mut reader = BufReader::new(stream.try_clone().expect("clone niri stream"));
            let mut line = String::new();
            reader.read_line(&mut line).expect("read EventStream request");
            first_tx.send(line.trim().to_string()).expect("send request");

            let mut writer = stream;
            let reply = Reply::Ok(niri_ipc::Response::Handled);
            writer
                .write_all((serde_json::to_string(&reply).unwrap() + "\n").as_bytes())
                .expect("write reply");

            // Scripted events, one per line, as the real compositor sends them.
            // Dropping `writer` when the channel closes ends the daemon's stream.
            let relay = thread::spawn(move || {
                for event in events_rx {
                    writer
                        .write_all((serde_json::to_string(&event).unwrap() + "\n").as_bytes())
                        .expect("write event");
                }
            });

            // Action connections: read one request each and hand them to the test.
            for stream in listener.incoming() {
                let Ok(stream) = stream else { break };
                let mut reader = BufReader::new(stream);
                let mut line = String::new();
                if reader.read_line(&mut line).is_ok() {
                    let _ = requests_tx.send(line.trim().to_string());
                }
            }
            relay.join().expect("relay thread");
        });

        let mut daemon_cmd = Command::new(BIN);
        daemon_cmd
            .arg("daemon")
            .arg("--socket")
            .arg(&daemon_socket)
            .env("NIRI_SOCKET", &niri_path)
            .env("XDG_RUNTIME_DIR", &runtime_dir);
        for (key, value) in &env {
            daemon_cmd.env(key, value);
        }
        let daemon = daemon_cmd
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .spawn()
            .expect("spawn lomo-ctl daemon");

        let fixture = FakeNiri {
            dir,
            daemon_socket,
            events: events_tx,
            requests: requests_rx,
            first_request: first_rx.recv_timeout(Duration::from_secs(5)).ok(),
        };

        (fixture, daemon)
    }
}

/// Wait until the daemon socket accepts connections (the daemon binds only
/// after its Niri subscription is live).
fn wait_for_socket(path: &std::path::Path) -> UnixStream {
    let deadline = std::time::Instant::now() + Duration::from_secs(5);
    loop {
        if let Ok(stream) = UnixStream::connect(path) {
            return stream;
        }
        if std::time::Instant::now() > deadline {
            panic!("daemon socket {} never came up", path.display());
        }
        thread::sleep(Duration::from_millis(20));
    }
}

/// A client reading NDJSON snapshots with a hard timeout per line.
struct Client {
    reader: BufReader<UnixStream>,
    stream: UnixStream,
}

impl Client {
    fn connect(path: &std::path::Path) -> Self {
        let stream = wait_for_socket(path);
        stream.set_read_timeout(Some(Duration::from_secs(5))).expect("read timeout");
        Client {
            reader: BufReader::new(stream.try_clone().expect("clone client stream")),
            stream,
        }
    }

    fn snapshot(&mut self) -> serde_json::Value {
        let mut line = String::new();
        self.reader.read_line(&mut line).unwrap_or_else(|e| panic!("reading snapshot: {e}"));
        assert!(!line.is_empty(), "daemon closed the connection");
        serde_json::from_str(line.trim()).unwrap_or_else(|e| panic!("parsing snapshot `{line}`: {e}"))
    }

    /// Read snapshots until one satisfies `ok`. A client that connects while the state changes gets the
    /// replayed snapshot and then the same change broadcast once more (documented in `serve_client`), so a
    /// test that reads "the next line" can see the old state a second time, most often on a loaded machine.
    fn snapshot_where(&mut self, what: &str, ok: impl Fn(&serde_json::Value) -> bool) -> serde_json::Value {
        let mut last = serde_json::Value::Null;
        for _ in 0..10 {
            last = self.snapshot();
            if ok(&last) {
                return last;
            }
        }
        panic!("no snapshot with {what} in 10 reads; the last was {last}");
    }

    /// The next line of the given `type`, skipping the snapshots the daemon broadcasts meanwhile (a request's reply
    /// is not guaranteed to be the very next line: a state change can be broadcast between the two).
    fn reply(&mut self, kind: &str) -> serde_json::Value {
        self.snapshot_where(&format!("type {kind}"), |v| v["type"] == kind)
    }

    fn send(&mut self, line: &str) {
        self.stream
            .write_all((line.to_string() + "\n").as_bytes())
            .expect("write command");
    }
}

#[test]
fn daemon_streams_snapshots_and_forwards_focus() {
    let (niri, mut daemon) = FakeNiri::start();

    // The daemon must subscribe with the typed EventStream request.
    assert_eq!(
        niri.first_request.as_deref(),
        Some(serde_json::to_string(&Request::EventStream).unwrap().as_str())
    );

    // Initial compositor state dump.
    niri.events
        .send(Event::WorkspacesChanged {
            workspaces: vec![
                workspace(1, 1, Some("web"), true, true, Some(10)),
                workspace(2, 2, None, false, false, None),
                workspace(3, 3, Some("code"), false, false, None),
            ],
        })
        .expect("send WorkspacesChanged");
    let mut client = Client::connect(&niri.daemon_socket);

    // Workspaces arrive sorted by (output, idx) with compact camelCase keys.
    let snap = client.snapshot();
    let workspaces = snap["workspaces"].as_array().expect("workspaces array");
    assert_eq!(workspaces.len(), 3);
    assert_eq!(workspaces[0]["id"], 1);
    assert_eq!(workspaces[0]["idx"], 1);
    assert_eq!(workspaces[0]["name"], "web");
    assert_eq!(workspaces[0]["active"], true);
    assert_eq!(workspaces[0]["focused"], true);
    assert_eq!(workspaces[0]["occupied"], true);
    assert_eq!(workspaces[1]["occupied"], false);
    // No window is known yet at this point.
    assert_eq!(snap["focusedWindow"], serde_json::Value::Null);
    assert_eq!(snap["overviewOpen"], false);

    // Only now open the window (so the first snapshot cannot race it), then
    // send a same-value event: the daemon must dedupe and not broadcast it.
    niri.events
        .send(Event::WindowOpenedOrChanged {
            window: window(10, Some("Ticket 03"), Some("lomo"), 1, true),
        })
        .expect("send WindowOpenedOrChanged");
    niri.events
        .send(Event::OverviewOpenedOrClosed { is_open: false })
        .expect("send OverviewOpenedOrClosed");

    let snap = client.snapshot_where("the opened window focused", |s| s["focusedWindow"]["id"] == 10);
    let focused = &snap["focusedWindow"];
    assert_eq!(focused["id"], 10);
    assert_eq!(focused["title"], "Ticket 03");
    assert_eq!(focused["appId"], "lomo");

    // A live workspace switch produces exactly one new snapshot.
    niri.events
        .send(Event::WorkspaceActivated { id: 3, focused: true })
        .expect("send WorkspaceActivated");
    let snap = client.snapshot_where("workspace 3 active", |s| s["workspaces"][2]["active"] == true);
    let workspaces = snap["workspaces"].as_array().expect("workspaces array");
    assert_eq!(workspaces[0]["active"], false);
    assert_eq!(workspaces[0]["focused"], false);
    assert_eq!(workspaces[2]["active"], true);
    assert_eq!(workspaces[2]["focused"], true);

    // A late client gets the current snapshot replayed on connect, unprompted.
    let mut late = Client::connect(&niri.daemon_socket);
    let replay = late.snapshot();
    assert_eq!(replay["workspaces"][2]["focused"], true);
    assert_eq!(replay["focusedWindow"]["id"], 10);

    // Client commands: garbage lines are ignored, focus is forwarded to Niri
    // as a typed request on a fresh connection.
    client.send("this is not json");
    client.send(r#"{"type":"focusWorkspace","id":2}"#);
    let expected = serde_json::to_string(&Request::Action(Action::FocusWorkspace {
        reference: WorkspaceReferenceArg::Id(2),
    }))
    .unwrap();
    let received = niri.requests.recv_timeout(Duration::from_secs(5)).expect("focus request");
    assert_eq!(received, expected);

    daemon.kill().expect("kill daemon");
    let _ = daemon.wait();
}

#[test]
fn daemon_reports_floating_layout_and_forwards_window_box_actions() {
    let (niri, mut daemon) = FakeNiri::start();

    niri.events
        .send(Event::WorkspacesChanged {
            workspaces: vec![workspace(1, 1, None, true, true, Some(20))],
        })
        .expect("send WorkspacesChanged");
    let mut client = Client::connect(&niri.daemon_socket);
    client.snapshot();

    // A tiled window has no position; a floating one reports its tile and
    // the window inside it (here a 4px Niri border).
    let tiled = window(10, Some("tiled"), Some("a"), 1, false);
    let mut floating = window(20, Some("floating"), Some("b"), 1, true);
    floating.is_floating = true;
    floating.layout = WindowLayout {
        pos_in_scrolling_layout: None,
        tile_size: (768.0, 492.8),
        window_size: (760, 485),
        tile_pos_in_workspace_view: Some((600.0, 182.4)),
        window_offset_in_tile: (4.0, 4.0),
    };
    niri.events.send(Event::WindowOpenedOrChanged { window: tiled }).expect("send tiled");
    niri.events.send(Event::WindowOpenedOrChanged { window: floating }).expect("send floating");
    let mut snap = client.snapshot();
    while snap["windows"].as_array().map_or(0, Vec::len) < 2 {
        snap = client.snapshot();
    }
    let windows = snap["windows"].as_array().expect("windows array");
    let find = |id: u64| windows.iter().find(|w| w["id"] == id).expect("window in snapshot");
    assert_eq!(find(10)["floating"], false);
    assert!(find(10)["layout"].is_null(), "tiled windows carry no layout");
    assert_eq!(find(10)["tile"]["col"], 1, "a tiled window reports its slot in the scrolling layout");
    assert_eq!(find(10)["tile"]["row"], 1);
    assert_eq!(find(10)["tile"]["w"], 800.0);
    assert_eq!(find(10)["tile"]["h"], 600.0);
    assert!(find(20)["tile"].is_null(), "floating windows carry no tile");
    assert_eq!(snap["workspaces"][0]["activeWindowId"], 20);
    let w = find(20);
    assert_eq!(w["floating"], true);
    assert_eq!(w["layout"]["x"], 604.0, "the window rect: tile position plus the border offset");
    assert_eq!(w["layout"]["y"], 186.4);
    assert_eq!(w["layout"]["w"], 760);
    assert_eq!(w["layout"]["h"], 485);
    assert_eq!(w["layout"]["ring"], 4.0);

    // The band's resize line: one typed request, the width in percent; the height stays.
    client.send(r#"{"type":"resizeWindow","id":20,"width":50}"#);
    let received = niri.requests.recv_timeout(Duration::from_secs(5)).expect("resize request");
    assert_eq!(
        received,
        serde_json::to_string(&Request::Action(Action::SetWindowWidth {
            id: Some(20),
            change: niri_ipc::SizeChange::SetProportion(50.0),
        }))
        .unwrap()
    );

    // The fullscreen line.
    client.send(r#"{"type":"fullscreenWindow","id":20}"#);
    let received = niri.requests.recv_timeout(Duration::from_secs(5)).expect("fullscreen request");
    assert_eq!(
        received,
        serde_json::to_string(&Request::Action(Action::FullscreenWindow { id: Some(20) })).unwrap()
    );

    daemon.kill().expect("kill daemon");
    let _ = daemon.wait();
}

/// One evdev `input_event` (64-bit layout: 16 bytes of time, type, code, value).
fn key_event(code: u16, value: i32) -> Vec<u8> {
    let mut event = vec![0u8; 16];
    event.extend_from_slice(&1u16.to_le_bytes()); // EV_KEY
    event.extend_from_slice(&code.to_le_bytes());
    event.extend_from_slice(&value.to_le_bytes());
    event
}

#[test]
fn daemon_broadcasts_held_modifiers_from_the_input_hook() {
    // A FIFO stands in for the evdev devices: the window box's Super+Shift hiding can be
    // driven end to end, which no agent can do with real keys.
    let fifo_dir = TempDir::new().expect("temp dir");
    let fifo = fifo_dir.path().join("input");
    assert!(Command::new("mkfifo").arg(&fifo).status().expect("run mkfifo").success());

    let (niri, mut daemon) = FakeNiri::start_with_env(vec![
        ("LOMO_INPUT_DEVICE", fifo.clone()),
        ("LOMO_SYSSTATS_ROOT", fifo_dir.path().to_path_buf()),
    ]);
    let mut client = Client::connect(&niri.daemon_socket);

    let mut writer = std::fs::OpenOptions::new().write(true).open(&fifo).expect("open fifo");
    writer.write_all(&key_event(125, 1)).unwrap(); // Super down
    writer.write_all(&key_event(42, 1)).unwrap(); // Shift down
    writer.flush().unwrap();

    let mut held = serde_json::Value::Null;
    for _ in 0..4 {
        let line = client.snapshot();
        if line["type"] == "modifiers" && line["super"] == true && line["shift"] == true {
            held = line;
            break;
        }
    }
    assert_eq!(held["type"], "modifiers", "no modifiers line with Super and Shift held");
    assert_eq!(held["mouseLeft"], false);

    writer.write_all(&key_event(125, 0)).unwrap(); // Super up
    writer.flush().unwrap();
    let mut released = serde_json::Value::Null;
    for _ in 0..4 {
        let line = client.snapshot();
        if line["type"] == "modifiers" && line["super"] == false {
            released = line;
            break;
        }
    }
    assert_eq!(released["shift"], true, "Shift is still held after Super goes up");

    daemon.kill().expect("kill daemon");
    let _ = daemon.wait();
}

/// Wait until the Active Theme file exists and carries the expected palette
/// and polarity; returns the parsed JSON. The daemon seeds a fallback file,
/// so a bare existence check cannot detect that an apply happened.
/// The curated palettes name their wallpapers under `~/Pictures/Walls`, where Home Manager links them.
fn deploy_wallpapers(home: &std::path::Path) {
    let walls = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../../home/assets/wallpapers");
    std::fs::create_dir_all(home.join("Pictures")).unwrap();
    std::os::unix::fs::symlink(walls, home.join("Pictures/Walls")).unwrap();
}

fn wait_for_active_theme(
    path: &std::path::Path,
    name: &str,
    mode: &str,
) -> serde_json::Value {
    let deadline = std::time::Instant::now() + Duration::from_secs(10);
    loop {
        if let Ok(raw) = std::fs::read_to_string(path) {
            if let Ok(current) = serde_json::from_str::<serde_json::Value>(&raw) {
                if current["name"] == name && current["mode"] == mode {
                    return current;
                }
            }
        }
        if std::time::Instant::now() > deadline {
            panic!("Active Theme {} never became `{name}` ({mode})", path.display());
        }
        thread::sleep(Duration::from_millis(20));
    }
}

#[test]
fn daemon_refuses_to_steal_a_live_socket() {
    // Occupy a socket with a plain listener, then try to start the daemon on
    // it. Binding happens before the Niri connection, so this fails fast with
    // the "already listening" error even with no compositor socket at all.
    let dir = TempDir::new().expect("temp dir");
    let path = dir.path().join("busy.sock");
    let _holder = UnixListener::bind(&path).expect("bind holder");

    let output = Command::new(BIN)
        .arg("daemon")
        .arg("--socket")
        .arg(&path)
        .env("NIRI_SOCKET", dir.path().join("missing.sock"))
        .env("XDG_RUNTIME_DIR", dir.path())
        .output()
        .expect("run lomo-ctl daemon");

    let stderr = String::from_utf8_lossy(&output.stderr);
    assert!(!output.status.success(), "daemon must fail on an occupied socket");
    assert!(stderr.contains("already listening"), "unexpected stderr: {stderr}");
    assert!(path.exists(), "the daemon must not remove a live socket it does not own");
}

#[test]
fn daemon_serves_theme_list_and_spawns_detached_apply() {
    // Sandbox the whole theme engine: the daemon (and the `theme apply`
    // child it spawns) must only touch this tree, and an empty PATH keeps
    // dconf/kill attempts harmless.
    let sandbox = TempDir::new().expect("temp dir");
    let cache = sandbox.path().join("cache");
    deploy_wallpapers(&sandbox.path().join("home"));
    let palettes = std::path::Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../../theme/data/palettes");

    let (niri, mut daemon) = FakeNiri::start_with_env(vec![
        ("HOME", sandbox.path().join("home")),
        ("XDG_CONFIG_HOME", sandbox.path().join("config")),
        ("XDG_CACHE_HOME", cache.clone()),
        ("XDG_DATA_HOME", sandbox.path().join("data")),
        ("LOMO_PALETTE_DIR", palettes),
        ("DBUS_SESSION_BUS_ADDRESS", std::path::PathBuf::from("unix:path=/nonexistent")),
        ("PATH", std::path::PathBuf::new()),
    ]);

    let mut client = Client::connect(&niri.daemon_socket);

    // The daemon seeds the fallback Active Theme (empty name, dark) so
    // lomo-shell's FileView can watch it from the very first login.
    let seeded_path = cache.join("theme").join("current.json");
    let seeded: serde_json::Value = serde_json::from_str(
        &std::fs::read_to_string(&seeded_path).expect("seeded Active Theme file"),
    )
    .expect("seeded Active Theme JSON");
    assert_eq!(seeded["name"], "");
    assert_eq!(seeded["mode"], "dark");
    assert_eq!(seeded["accent"], "#7aa2f7");

    // themeList: one summary per curated palette, id-sorted, with the
    // resolved wallpaper and per-polarity swatches.
    client.send(r#"{"type":"themeList"}"#);
    let reply = client.snapshot();
    assert_eq!(reply["type"], "themeList");
    let palettes = reply["palettes"].as_array().expect("palettes array");
    assert!(palettes.len() >= 2, "curated palettes must be listed");
    assert_eq!(palettes[0]["id"], "chiaro-1");
    assert_eq!(palettes[0]["name"], "chiaro-1");
    assert!(std::path::Path::new(palettes[0]["wallpaperPath"].as_str().unwrap()).is_file());
    for mode in ["dark", "light"] {
        for token in ["bg", "accent", "secondary"] {
            let value = palettes[0][mode][token].as_str().expect("swatch token");
            assert!(value.starts_with('#') && value.len() == 7, "bad swatch `{token}`: {value}");
        }
        let colors = palettes[0][mode]["colors"].as_array().expect("swatch colors array");
        assert_eq!(colors.len(), 8, "expected 8 characteristic colors for `{mode}`");
        for color in colors {
            let value = color.as_str().expect("swatch color hex");
            assert!(value.starts_with('#') && value.len() == 7, "bad swatch color: {value}");
        }
    }

    // themeApply: the daemon spawns `lomo-ctl theme apply` detached; the
    // Active Theme JSON flips exactly as the CLI writes it. The file already
    // exists as the daemon's seeded fallback, so wait for the content.
    client.send(r#"{"type":"themeApply","palette":"scuro-1","mode":"light"}"#);
    let current_path = cache.join("theme").join("current.json");
    let current = wait_for_active_theme(&current_path, "scuro-1", "light");
    assert_eq!(current["mode"], "light");

    // An unknown polarity is rejected without dropping the connection.
    client.send(r#"{"type":"themeApply","palette":"scuro-1","mode":"sepia"}"#);
    client.send(r#"{"type":"themeList"}"#);
    let reply = client.snapshot();
    assert_eq!(reply["type"], "themeList");

    daemon.kill().expect("kill daemon");
    let _ = daemon.wait();
}

#[test]
fn daemon_processes_commands_from_a_client_that_closes_fast() {
    // Regression: a client that connects, sends one command and closes
    // immediately used to lose the command, because the failed snapshot
    // replay aborted serving before the reader thread started. Drive a
    // themeApply through such a client and require the Active Theme JSON.
    let sandbox = TempDir::new().expect("temp dir");
    let cache = sandbox.path().join("cache");
    deploy_wallpapers(&sandbox.path().join("home"));
    let palettes = std::path::Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../../theme/data/palettes");

    let (niri, mut daemon) = FakeNiri::start_with_env(vec![
        ("HOME", sandbox.path().join("home")),
        ("XDG_CONFIG_HOME", sandbox.path().join("config")),
        ("XDG_CACHE_HOME", cache.clone()),
        ("XDG_DATA_HOME", sandbox.path().join("data")),
        ("LOMO_PALETTE_DIR", palettes),
        ("DBUS_SESSION_BUS_ADDRESS", std::path::PathBuf::from("unix:path=/nonexistent")),
        ("PATH", std::path::PathBuf::new()),
    ]);

    // One event first, so a snapshot replay is pending for the new client.
    niri.events
        .send(Event::WorkspacesChanged {
            workspaces: vec![workspace(1, 1, None, true, true, None)],
        })
        .expect("send WorkspacesChanged");

    let mut stream = wait_for_socket(&niri.daemon_socket);
    stream
        .set_read_timeout(Some(Duration::from_secs(5)))
        .expect("read timeout");
    stream
        .write_all(b"{\"type\":\"themeApply\",\"palette\":\"scuro-1\",\"mode\":\"dark\"}\n")
        .expect("write command");
    drop(stream); // close before the daemon can finish its replay write

    wait_for_active_theme(&cache.join("theme").join("current.json"), "scuro-1", "dark");

    daemon.kill().expect("kill daemon");
    let _ = daemon.wait();
}

#[test]
fn daemon_reports_system_stats_with_cpu_delta_and_services() {
    use std::os::unix::fs::PermissionsExt;

    let sandbox = TempDir::new().expect("temp dir");
    let root = sandbox.path().join("sysroot");

    // Populate synthetic /proc and /sys files.
    let proc_dir = root.join("proc");
    std::fs::create_dir_all(&proc_dir).expect("proc dir");
    std::fs::write(
        proc_dir.join("stat"),
        "cpu  100 0 100 800 0 0 0 0 0 0\n\
         cpu0 25 0 25 200 0 0 0 0 0 0\n\
         cpu1 25 0 25 200 0 0 0 0 0 0\n\
         cpu2 25 0 25 200 0 0 0 0 0 0\n\
         cpu3 25 0 25 200 0 0 0 0 0 0\n",
    )
    .expect("write proc/stat");
    std::fs::write(proc_dir.join("loadavg"), "1.24 0.90 0.80 1/200 1234\n")
        .expect("write proc/loadavg");
    std::fs::write(
        proc_dir.join("meminfo"),
        "MemTotal:       16777216 kB\n\
         MemFree:         2097152 kB\n\
         MemAvailable:    6291456 kB\n\
         SwapTotal:       2097152 kB\n\
         SwapFree:        1887436 kB\n",
    )
    .expect("write proc/meminfo");

    let cpufreq = root.join("sys/devices/system/cpu/cpu0/cpufreq");
    std::fs::create_dir_all(&cpufreq).expect("cpufreq dir");
    std::fs::write(cpufreq.join("scaling_cur_freq"), "3400000\n").expect("write freq");

    let hwmon = root.join("sys/class/hwmon/hwmon0");
    std::fs::create_dir_all(&hwmon).expect("hwmon dir");
    std::fs::write(hwmon.join("name"), "coretemp\n").expect("write hwmon name");
    std::fs::write(hwmon.join("temp1_input"), "58000\n").expect("write hwmon temp");

    let gpu_card = root.join("sys/class/drm/card1");
    let gpu_hwmon = gpu_card.join("device/hwmon/hwmon1");
    std::fs::create_dir_all(&gpu_hwmon).expect("gpu hwmon dir");
    std::fs::write(gpu_card.join("device/vendor"), "0x8086\n").expect("write vendor");
    std::fs::write(gpu_card.join("gt_act_freq_mhz"), "1100\n").expect("write gt_act");
    std::fs::write(gpu_card.join("gt_max_freq_mhz"), "2200\n").expect("write gt_max");
    std::fs::write(gpu_hwmon.join("temp1_input"), "46000\n").expect("write gpu temp");

    // Fake systemctl returning active for lomo-ctl-daemon, NetworkManager, pipewire; inactive for docker.
    let fake_systemctl = sandbox.path().join("fake-systemctl");
    std::fs::write(
        &fake_systemctl,
        "#!/bin/sh\n\
         for arg in \"$@\"; do last=\"$arg\"; done\n\
         case \"$last\" in\n\
           lomo-ctl-daemon|NetworkManager|pipewire) exit 0 ;;\n\
           *) exit 3 ;;\n\
         esac\n",
    )
    .expect("write fake systemctl");
    let mut perms = std::fs::metadata(&fake_systemctl).unwrap().permissions();
    perms.set_mode(0o755);
    std::fs::set_permissions(&fake_systemctl, perms).expect("chmod fake systemctl");

    let (niri, mut daemon) = FakeNiri::start_with_env(vec![
        ("LOMO_SYSSTATS_ROOT", root.clone()),
        ("LOMO_SYSTEMCTL_BIN", fake_systemctl),
    ]);
    let mut client = Client::connect(&niri.daemon_socket);

    // First sample: validates full schema and fixture readings.
    client.send(r#"{"type":"systemStats"}"#);
    let reply = client.snapshot();
    assert_eq!(reply["type"], "systemStats");
    assert_eq!(reply["cpu"]["cores"], 4);
    assert_eq!(reply["cpu"]["freqGhz"], 3.4);
    assert_eq!(reply["cpu"]["load1"], 1.2);
    assert_eq!(reply["cpu"]["tempC"], 58);

    assert_eq!(reply["gpu"]["available"], true);
    assert_eq!(reply["gpu"]["percent"], 50);
    assert_eq!(reply["gpu"]["freqGhz"], 1.1);
    assert_eq!(reply["gpu"]["tempC"], 46);
    assert!(reply["gpu"]["name"].as_str().unwrap().contains("Intel"));

    assert_eq!(reply["ram"]["totalGb"], 16.0);
    assert_eq!(reply["ram"]["usedGb"], 10.0);
    assert_eq!(reply["ram"]["swapUsedGb"], 0.2);
    assert_eq!(reply["ram"]["percent"], 63);

    assert!(reply["disk"]["totalGb"].as_f64().unwrap() > 0.0);
    assert!(reply["disk"]["percent"].as_u64().unwrap() <= 100);

    let services = reply["services"].as_array().expect("services array");
    assert_eq!(services.len(), 4);
    assert_eq!(services[0]["name"], "lomo-ctl");
    assert_eq!(services[0]["active"], true);
    assert_eq!(services[1]["name"], "NetworkMgr");
    assert_eq!(services[1]["active"], true);
    assert_eq!(services[2]["name"], "pipewire");
    assert_eq!(services[2]["active"], true);
    assert_eq!(services[3]["name"], "docker");
    assert_eq!(services[3]["active"], false);

    // Second sample: busy delta = 100, total delta = 200 => 50% CPU.
    std::fs::write(
        proc_dir.join("stat"),
        "cpu  150 0 150 900 0 0 0 0 0 0\n\
         cpu0 38 0 38 225 0 0 0 0 0 0\n\
         cpu1 38 0 38 225 0 0 0 0 0 0\n\
         cpu2 37 0 37 225 0 0 0 0 0 0\n\
         cpu3 37 0 37 225 0 0 0 0 0 0\n",
    )
    .expect("update proc/stat");

    client.send(r#"{"type":"systemStats"}"#);
    let reply2 = client.snapshot();
    assert_eq!(reply2["type"], "systemStats");
    assert_eq!(reply2["cpu"]["percent"], 50);

    daemon.kill().expect("kill daemon");
    let _ = daemon.wait();
}

#[test]
fn daemon_system_stats_degrades_gracefully_without_optional_sensors() {
    let sandbox = TempDir::new().expect("temp dir");
    let root = sandbox.path().join("empty-sysroot");
    let proc_dir = root.join("proc");
    std::fs::create_dir_all(&proc_dir).expect("proc dir");
    std::fs::write(proc_dir.join("stat"), "cpu  10 0 10 80 0 0 0 0 0 0\ncpu0 10 0 10 80 0 0 0 0 0 0\n")
        .expect("write proc/stat");
    std::fs::write(proc_dir.join("loadavg"), "0.10 0.20 0.30 1/50 100\n")
        .expect("write proc/loadavg");
    std::fs::write(
        proc_dir.join("meminfo"),
        "MemTotal:        8388608 kB\nMemAvailable:    4194304 kB\n",
    )
    .expect("write proc/meminfo");

    let (niri, mut daemon) = FakeNiri::start_with_env(vec![
        ("LOMO_SYSSTATS_ROOT", root),
        ("LOMO_SYSTEMCTL_BIN", sandbox.path().join("missing-systemctl")),
    ]);
    let mut client = Client::connect(&niri.daemon_socket);

    client.send(r#"{"type":"systemStats"}"#);
    let reply = client.snapshot();
    assert_eq!(reply["type"], "systemStats");
    assert_eq!(reply["cpu"]["tempC"], serde_json::Value::Null);
    assert_eq!(reply["cpu"]["freqGhz"], serde_json::Value::Null);
    assert_eq!(reply["gpu"]["available"], false);
    assert_eq!(reply["gpu"]["percent"], serde_json::Value::Null);
    assert_eq!(reply["gpu"]["tempC"], serde_json::Value::Null);
    assert_eq!(reply["ram"]["totalGb"], 8.0);
    assert_eq!(reply["ram"]["usedGb"], 4.0);
    assert_eq!(reply["ram"]["percent"], 50);

    let services = reply["services"].as_array().expect("services array");
    assert_eq!(services.len(), 4);
    for svc in services {
        assert_eq!(svc["active"], false);
    }

    daemon.kill().expect("kill daemon");
    let _ = daemon.wait();
}

#[test]
fn notch_cli_writes_toggle_trigger_json() {
    let dir = TempDir::new().expect("temp dir");
    let trigger = dir.path().join("notch-debug.json");

    let status = Command::new(BIN)
        .args(["notch", "battery", "2"])
        .env("LOMO_NOTCH_DEBUG_FILE", &trigger)
        .status()
        .expect("run lomo-ctl notch");
    assert!(status.success(), "lomo-ctl notch must succeed");

    let payload: serde_json::Value = serde_json::from_str(
        &std::fs::read_to_string(&trigger).expect("read notch trigger"),
    )
    .expect("parse notch trigger JSON");
    assert_eq!(payload["panel"], "battery");
    assert_eq!(payload["tab"], 2);
    assert_eq!(payload["toggle"], true);
    assert!(payload["seq"].as_u64().unwrap_or(0) > 0);
}

#[test]
fn daemon_reports_network_and_services_detail_and_runs_actions() {
    use std::os::unix::fs::PermissionsExt;

    let sandbox = TempDir::new().expect("temp dir");
    let root = sandbox.path().join("sysroot");
    let proc_net = root.join("proc/net");
    let sys_wlan = root.join("sys/class/net/wlan0");
    std::fs::create_dir_all(&proc_net).expect("proc/net dir");
    std::fs::create_dir_all(&sys_wlan).expect("sys wlan dir");

    std::fs::write(root.join("proc/uptime"), "3660.50 1000.00\n").expect("write uptime");
    std::fs::write(sys_wlan.join("operstate"), "up\n").expect("write operstate");
    std::fs::write(
        proc_net.join("dev"),
        "Inter-|   Receive | Transmit\n\
         face |bytes packets errs drop fifo frame compressed multicast|bytes packets errs drop fifo colls carrier compressed\n\
         lo: 100 1 0 0 0 0 0 0 100 1 0 0 0 0 0 0\n\
         wlan0: 1048576 100 0 0 0 0 0 0 524288 50 0 0 0 0 0 0\n",
    )
    .expect("write proc/net/dev");
    std::fs::write(
        proc_net.join("wireless"),
        "Inter-| sta-|   Quality        |   Discarded packets\n\
         face | tus | link level noise |  nwid  crypt   frag  retry   misc | beacon | 22\n\
         wlan0: 0000   60.  -54.  -256        0      0      0      0      0        0\n",
    )
    .expect("write proc/net/wireless");

    let action_log = sandbox.path().join("systemctl.log");
    let stub_systemctl = sandbox.path().join("stub-systemctl");
    std::fs::write(
        &stub_systemctl,
        format!(
            "#!/bin/sh\n\
             if [ \"$1\" = \"--user\" ]; then shift; fi\n\
             cmd=\"$1\"; shift\n\
             if [ \"$cmd\" = \"show\" ]; then\n\
               unit=\"$1\"\n\
               printf 'Id=%s.service\\nActiveState=active\\nMainPID=4242\\nMemoryCurrent=10485760\\nActiveEnterTimestampMonotonic=60000000\\nDescription=Stub %s\\n' \"$unit\" \"$unit\"\n\
               exit 0\n\
             fi\n\
             echo \"$cmd $1\" >> \"{}\"\n\
             exit 0\n",
            action_log.display()
        ),
    )
    .expect("write stub systemctl");
    std::fs::set_permissions(&stub_systemctl, std::fs::Permissions::from_mode(0o755))
        .expect("chmod stub systemctl");

    let (niri, mut daemon) = FakeNiri::start_with_env(vec![
        ("LOMO_SYSSTATS_ROOT", root),
        ("LOMO_SYSTEMCTL_BIN", stub_systemctl),
    ]);
    let mut client = Client::connect(&niri.daemon_socket);

    // 1. networkDetail
    client.send(r#"{"type":"networkDetail","ping":false}"#);
    let net_reply = client.snapshot();
    assert_eq!(net_reply["type"], "networkDetail");
    assert_eq!(net_reply["iface"], "wlan0");
    assert_eq!(net_reply["dbm"], -54);
    assert_eq!(net_reply["rxTotalLabel"], "1 MB");
    let ifaces = net_reply["interfaces"].as_array().expect("interfaces array");
    assert_eq!(ifaces.len(), 1);
    assert_eq!(ifaces[0]["name"], "wlan0");
    assert_eq!(ifaces[0]["up"], true);

    // 2. servicesDetail
    client.send(r#"{"type":"servicesDetail"}"#);
    let svc_reply = client.snapshot();
    assert_eq!(svc_reply["type"], "servicesDetail");
    assert_eq!(svc_reply["activeCount"], 8);
    let svcs = svc_reply["services"].as_array().expect("services array");
    assert_eq!(svcs[0]["name"], "lomo-ctl");
    assert_eq!(svcs[0]["pid"], 4242);
    assert_eq!(svcs[0]["memLabel"], "10 MB");

    // 3. serviceAction (valid restart + rejected unsafe unit)
    client.send(r#"{"type":"serviceAction","unit":"docker.service","scope":"system","action":"restart"}"#);
    let act_reply = client.snapshot();
    assert_eq!(act_reply["type"], "servicesDetail");

    client.send(r#"{"type":"serviceAction","unit":"bad;rm -rf /","scope":"system","action":"restart"}"#);
    let _ = client.snapshot();

    let logged = std::fs::read_to_string(&action_log).expect("read action log");
    assert_eq!(logged.trim(), "restart docker.service");

    daemon.kill().expect("kill daemon");
    let _ = daemon.wait();
}

/// Write one synthetic `/proc/<pid>` entry for the RAM/CPU listings.
fn fake_proc_entry(root: &std::path::Path, pid: u32, comm: &str, rss_pages: u64) {
    let dir = root.join("proc").join(pid.to_string());
    std::fs::create_dir_all(&dir).expect("fake proc dir");
    std::fs::write(dir.join("comm"), format!("{comm}\n")).expect("write comm");
    std::fs::write(dir.join("statm"), format!("{} {rss_pages} 0 0 0 0 0\n", rss_pages * 2))
        .expect("write statm");
    std::fs::write(
        dir.join("stat"),
        format!("{pid} ({comm}) S 1 1 1 0 -1 0 0 0 0 0 5 5 0 0 20\n"),
    )
    .expect("write stat");
}

fn spawn_sleeper() -> Child {
    Command::new("sleep")
        .arg("60")
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn()
        .expect("spawn sleep")
}

fn wait_exit(child: &mut Child, within: Duration) -> bool {
    let deadline = std::time::Instant::now() + within;
    while std::time::Instant::now() < deadline {
        if child.try_wait().expect("try_wait").is_some() {
            return true;
        }
        thread::sleep(Duration::from_millis(20));
    }
    false
}

#[test]
fn daemon_monitor_detail_lists_processes_and_kill_is_restricted_to_the_listing() {
    let sandbox = TempDir::new().expect("temp dir");
    let root = sandbox.path().join("sysroot");
    let proc_dir = root.join("proc");
    std::fs::create_dir_all(&proc_dir).expect("proc dir");
    std::fs::write(proc_dir.join("meminfo"), "MemTotal: 8388608 kB\nMemAvailable: 4194304 kB\n")
        .expect("meminfo");
    std::fs::write(proc_dir.join("stat"), "cpu  100 0 100 800 0 0 0 0 0 0\n").expect("stat");

    let mut listed = spawn_sleeper();
    let mut unlisted = spawn_sleeper();
    let listed_pid = listed.id();
    let unlisted_pid = unlisted.id();
    // pid 2 (kthreadd) is owned by root and pid 1 is init; the test process
    // is the daemon's parent. All are *listed*, and must still be refused.
    fake_proc_entry(&root, listed_pid, "target-sleep", 5000);
    fake_proc_entry(&root, 1, "init", 4000);
    fake_proc_entry(&root, 2, "kthreadd", 3000);
    fake_proc_entry(&root, std::process::id(), "test-parent", 2000);

    let (niri, mut daemon) = FakeNiri::start_with_env(vec![("LOMO_SYSSTATS_ROOT", root)]);
    let mut client = Client::connect(&niri.daemon_socket);

    let kill = |client: &mut Client, pid: u32| -> serde_json::Value {
        client.send(&format!(r#"{{"type":"killProcess","pid":{pid}}}"#));
        let reply = client.snapshot();
        assert_eq!(reply["type"], "killProcessResult");
        assert_eq!(reply["pid"], pid);
        reply
    };

    // Before any listing nothing is killable.
    assert_eq!(kill(&mut client, listed_pid)["ok"], false);
    assert!(listed.try_wait().unwrap().is_none(), "unlisted pid must survive");

    client.send(r#"{"type":"monitorDetail","metric":"ram","grouped":false}"#);
    let detail = client.snapshot();
    assert_eq!(detail["type"], "monitorDetail");
    assert_eq!(detail["metric"], "ram");
    let items = detail["items"].as_array().expect("items");
    assert_eq!(items[0]["name"], "target-sleep");
    assert_eq!(items[0]["pid"], listed_pid);
    assert_eq!(items.len(), 4);

    // The second sleeper never appeared in a listing.
    let denied = kill(&mut client, unlisted_pid);
    assert_eq!(denied["ok"], false);
    assert!(!denied["error"].as_str().unwrap().is_empty());
    assert!(unlisted.try_wait().unwrap().is_none(), "unlisted pid must survive");

    // Listed but protected or foreign.
    assert_eq!(kill(&mut client, 1)["ok"], false);
    assert_eq!(kill(&mut client, 2)["ok"], false);
    assert_eq!(kill(&mut client, std::process::id())["ok"], false);

    // Listed, own uid: allowed.
    assert_eq!(kill(&mut client, listed_pid)["ok"], true);
    assert!(wait_exit(&mut listed, Duration::from_secs(5)), "listed pid should be terminated");

    let _ = unlisted.kill();
    let _ = unlisted.wait();
    daemon.kill().expect("kill daemon");
    let _ = daemon.wait();
}

#[test]
fn daemon_service_action_only_accepts_curated_units() {
    use std::os::unix::fs::PermissionsExt;

    let sandbox = TempDir::new().expect("temp dir");
    let root = sandbox.path().join("sysroot");
    std::fs::create_dir_all(root.join("proc")).expect("proc dir");
    std::fs::write(root.join("proc/uptime"), "100.0 100.0\n").expect("uptime");

    let action_log = sandbox.path().join("systemctl.log");
    let stub = sandbox.path().join("stub-systemctl");
    std::fs::write(
        &stub,
        format!(
            "#!/bin/sh\n\
             if [ \"$1\" = \"--user\" ]; then shift; fi\n\
             cmd=\"$1\"; shift\n\
             if [ \"$cmd\" = \"show\" ]; then printf 'Id=%s.service\\nActiveState=active\\n' \"$1\"; exit 0; fi\n\
             echo \"$cmd $*\" >> \"{}\"\n\
             exit 0\n",
            action_log.display()
        ),
    )
    .expect("write stub");
    std::fs::set_permissions(&stub, std::fs::Permissions::from_mode(0o755)).expect("chmod");

    let (niri, mut daemon) = FakeNiri::start_with_env(vec![
        ("LOMO_SYSSTATS_ROOT", root),
        ("LOMO_SYSTEMCTL_BIN", stub),
    ]);
    let mut client = Client::connect(&niri.daemon_socket);

    let mut act = |unit: &str, scope: &str, action: &str| -> serde_json::Value {
        client.send(&format!(
            r#"{{"type":"serviceAction","unit":{},"scope":"{scope}","action":"{action}"}}"#,
            serde_json::to_string(unit).unwrap()
        ));
        let reply = client.snapshot();
        assert_eq!(reply["type"], "servicesDetail");
        reply
    };

    let ok = act("docker.service", "system", "restart");
    assert_eq!(ok["actionOk"], true);
    assert!(ok.get("actionError").is_none());

    for (unit, scope, action) in [
        ("--now", "system", "restart"),
        ("sshd.service", "system", "stop"),
        ("docker.service", "bogus", "restart"),
        ("docker.service", "user", "restart"),
        ("lomo-ctl-daemon.service", "user", "stop"),
        ("lomo-ctl-daemon", "user", "restart"),
        ("docker.service", "system", "disable"),
    ] {
        let reply = act(unit, scope, action);
        assert_eq!(reply["actionOk"], false, "{unit} {scope} {action}");
        assert!(!reply["actionError"].as_str().unwrap().is_empty());
    }

    // A plain servicesDetail request carries no action fields.
    client.send(r#"{"type":"servicesDetail"}"#);
    let plain = client.snapshot();
    assert!(plain.get("actionOk").is_none());

    let logged = std::fs::read_to_string(&action_log).expect("read action log");
    assert_eq!(logged.trim(), "restart docker.service");

    daemon.kill().expect("kill daemon");
    let _ = daemon.wait();
}

#[test]
fn daemon_monitor_detail_cpu_and_gpu_use_synthetic_proc() {
    let sandbox = TempDir::new().expect("temp dir");
    let root = sandbox.path().join("sysroot");
    let proc_dir = root.join("proc");
    std::fs::create_dir_all(&proc_dir).expect("proc dir");
    std::fs::write(proc_dir.join("stat"), "cpu  100 0 100 800 0 0 0 0 0 0\n").expect("stat");
    fake_proc_entry(&root, 321, "busyproc", 10);
    let fdinfo = proc_dir.join("321/fdinfo");
    std::fs::create_dir_all(&fdinfo).expect("fdinfo");
    std::fs::write(fdinfo.join("5"), "drm-driver:\ti915\ndrm-resident-memory:\t2048 KiB\n")
        .expect("fdinfo file");

    let (niri, mut daemon) = FakeNiri::start_with_env(vec![("LOMO_SYSSTATS_ROOT", root)]);
    let mut client = Client::connect(&niri.daemon_socket);

    client.send(r#"{"type":"monitorDetail","metric":"cpu"}"#);
    let cpu = client.snapshot();
    assert_eq!(cpu["metric"], "cpu");
    assert_eq!(cpu["items"][0]["name"], "busyproc");
    assert_eq!(cpu["items"][0]["pid"], 321);

    client.send(r#"{"type":"monitorDetail","metric":"gpu"}"#);
    let gpu = client.snapshot();
    assert_eq!(gpu["metric"], "gpu");
    assert_eq!(gpu["items"][0]["pid"], 321);
    assert_eq!(gpu["items"][0]["value"], "2 MB");

    daemon.kill().expect("kill daemon");
    let _ = daemon.wait();
}

#[test]
fn daemon_serves_places_weather_calendar_and_tasks() {
    // Sandboxed XDG tree and an empty PATH: no `curl`, so the network paths
    // must fail cleanly (no invented forecast) while the local ones work.
    let sandbox = TempDir::new().expect("temp dir");
    let (niri, mut daemon) = FakeNiri::start_with_env(vec![
        ("HOME", sandbox.path().join("home")),
        ("XDG_CONFIG_HOME", sandbox.path().join("config")),
        ("XDG_CACHE_HOME", sandbox.path().join("cache")),
        ("XDG_DATA_HOME", sandbox.path().join("data")),
        ("PATH", std::path::PathBuf::new()),
    ]);
    let mut client = Client::connect(&niri.daemon_socket);

    // Nothing saved yet: empty list, and weather refuses instead of guessing.
    client.send(r#"{"type":"placesGet"}"#);
    let reply = client.snapshot();
    assert_eq!(reply["type"], "places");
    assert_eq!(reply["places"].as_array().unwrap().len(), 0);
    client.send(r#"{"type":"weatherGet"}"#);
    let reply = client.snapshot();
    assert_eq!(reply["type"], "weather");
    assert_eq!(reply["error"], "no place selected");
    assert!(reply["forecast"].is_null());

    // Add two places: the first is selected, the second can be selected.
    client.send(r#"{"type":"placesAdd","name":"Milan","country":"Italy","lat":45.46,"lon":9.19,"timezone":"Europe/Rome"}"#);
    let reply = client.snapshot();
    assert_eq!(reply["selected"], "milan");
    client.send(r#"{"type":"placesAdd","name":"Tokyo","lat":35.68,"lon":139.69,"timezone":"Asia/Tokyo"}"#);
    assert_eq!(client.snapshot()["places"].as_array().unwrap().len(), 2);
    client.send(r#"{"type":"placesSelect","id":"tokyo"}"#);
    assert_eq!(client.snapshot()["selected"], "tokyo");
    client.send(r#"{"type":"placesSelect","id":"nowhere"}"#);
    let reply = client.snapshot();
    assert_eq!(reply["selected"], "tokyo");
    assert!(!reply["error"].as_str().unwrap().is_empty());

    // Offline weather for a saved place: an error and no forecast.
    client.send(r#"{"type":"weatherGet","place":"milan"}"#);
    let reply = client.snapshot();
    assert_eq!(reply["place"], "milan");
    assert!(!reply["error"].as_str().unwrap().is_empty());
    assert!(reply["forecast"].is_null());

    client.send(r#"{"type":"placesRemove","id":"tokyo"}"#);
    let reply = client.snapshot();
    assert_eq!(reply["selected"], "milan");
    assert_eq!(reply["places"].as_array().unwrap().len(), 1);

    // Calendar: add an event, read it back, delete it.
    client.send(r#"{"type":"calendarAdd","calendar":"work","title":"Team sync","date":"2026-12-16","start":"09:30","end":"10:30","allDay":false}"#);
    let reply = client.snapshot();
    assert_eq!(reply["type"], "calendarResult");
    assert_eq!(reply["ok"], true, "{reply}");
    let uid = reply["uid"].as_str().unwrap().to_string();
    client.send(r#"{"type":"calendarEvents","from":"2026-12-14","to":"2026-12-20"}"#);
    let reply = client.snapshot();
    assert_eq!(reply["type"], "calendarEvents");
    let events = reply["events"].as_array().unwrap();
    assert_eq!(events.len(), 1);
    assert_eq!(events[0]["title"], "Team sync");
    assert_eq!(events[0]["start"], "2026-12-16T09:30");
    assert_eq!(events[0]["removable"], true);
    assert_eq!(reply["calendars"][0]["id"], "work");
    client.send(r#"{"type":"calendarEvents","from":"nope","to":"2026-12-20"}"#);
    assert!(!client.snapshot()["error"].as_str().unwrap().is_empty());
    client.send(&format!(r#"{{"type":"calendarDelete","uid":"{uid}"}}"#));
    assert_eq!(client.snapshot()["ok"], true);
    client.send(r#"{"type":"calendarDelete","uid":"../etc/passwd"}"#);
    assert_eq!(client.snapshot()["ok"], false);

    // Tasks: add, complete.
    client.send(r#"{"type":"taskAdd","title":"Renew train card","due":"2026-12-18"}"#);
    let reply = client.snapshot();
    assert_eq!(reply["ok"], true, "{reply}");
    let task = reply["uid"].as_str().unwrap().to_string();
    client.send(&format!(r#"{{"type":"taskDone","uid":"{task}","done":true}}"#));
    assert_eq!(client.snapshot()["ok"], true);
    client.send(r#"{"type":"tasksGet"}"#);
    let reply = client.snapshot();
    assert_eq!(reply["type"], "tasks");
    assert_eq!(reply["tasks"][0]["title"], "Renew train card");
    assert_eq!(reply["tasks"][0]["done"], true);

    daemon.kill().expect("kill daemon");
    let _ = daemon.wait();
}

#[test]
fn daemon_serves_focus_history_rules_and_screen_time() {
    let sandbox = TempDir::new().expect("temp dir");
    let (niri, mut daemon) = FakeNiri::start_with_env(vec![
        ("HOME", sandbox.path().join("home")),
        ("XDG_CONFIG_HOME", sandbox.path().join("config")),
        ("XDG_CACHE_HOME", sandbox.path().join("cache")),
        ("XDG_DATA_HOME", sandbox.path().join("data")),
    ]);
    let mut client = Client::connect(&niri.daemon_socket);

    // A finished session is logged and comes back in range, newest first.
    // Every reply is read by its type: a snapshot broadcast can land between a request and its reply.
    client.send(r#"{"type":"focusLog","name":"  Write docs ","start":1000,"end":2500,"planned":1500,"completed":true}"#);
    let reply = client.reply("focusLogged");
    assert_eq!(reply["ok"], true, "{reply}");
    client.send(r#"{"type":"focusLog","name":"Later","start":5000,"end":5100,"planned":1500,"completed":false}"#);
    assert_eq!(client.reply("focusLogged")["ok"], true);
    client.send(r#"{"type":"focusHistory","from":0,"to":10000}"#);
    let reply = client.reply("focusHistory");
    let sessions = reply["sessions"].as_array().unwrap();
    assert_eq!(sessions.len(), 2);
    assert_eq!(sessions[0]["name"], "Later");
    assert_eq!(sessions[0]["completed"], false);
    assert_eq!(sessions[1]["name"], "Write docs");

    // A session without a name is refused and not stored.
    client.send(r#"{"type":"focusLog","name":" ","start":1,"end":2,"planned":60,"completed":true}"#);
    let reply = client.reply("focusLogged");
    assert_eq!(reply["ok"], false);
    assert!(!reply["error"].as_str().unwrap().is_empty());
    client.send(r#"{"type":"focusHistory","from":0,"to":10}"#);
    assert_eq!(client.reply("focusHistory")["sessions"].as_array().unwrap().len(), 0);

    // Rules: defaults first, then a change is clamped and persisted.
    client.send(r#"{"type":"wellbeingRulesGet"}"#);
    let reply = client.reply("wellbeingRules");
    assert_eq!(reply["rules"]["focusMinutes"], 25);
    assert_eq!(reply["rules"]["muteNotifications"], true);
    client.send(r#"{"type":"wellbeingRulesSet","rules":{"focusMinutes":999,"lookAway":true,"schedule":{"enabled":true,"minuteOfDay":540,"name":"Deep work"}}}"#);
    let reply = client.reply("wellbeingRules");
    assert_eq!(reply["ok"], true, "{reply}");
    assert_eq!(reply["rules"]["focusMinutes"], 180);
    client.send(r#"{"type":"wellbeingRulesGet"}"#);
    let reply = client.reply("wellbeingRules");
    assert_eq!(reply["rules"]["lookAway"], true);
    assert_eq!(reply["rules"]["schedule"]["name"], "Deep work");
    assert_eq!(reply["rules"]["breakMinutes"], 5);

    // Screen time: nothing recorded yet; the idle report is reflected.
    client.send(r#"{"type":"screenTimeGet","from":0,"to":4102444800}"#);
    let reply = client.reply("screenTime");
    assert_eq!(reply["idle"], false);
    assert_eq!(reply["buckets"].as_array().unwrap().len(), 0);
    client.send(r#"{"type":"wellbeingIdle","idle":true,"backdate":60}"#);
    client.send(r#"{"type":"screenTimeGet","from":0,"to":4102444800}"#);
    assert_eq!(client.reply("screenTime")["idle"], true);

    daemon.kill().expect("kill daemon");
    let _ = daemon.wait();
}
