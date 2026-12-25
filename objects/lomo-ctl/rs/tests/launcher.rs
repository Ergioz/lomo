//! Launcher integration tests: run the compiled `lomo-ctl daemon` against a
//! fixture XDG application directory and a fake Niri IPC socket, then assert
//! on the search results, frecency promotion and window snapshots a real
//! Unix-socket client receives, plus the `lomo-ctl launcher toggle` trigger.
#![allow(clippy::disallowed_methods)] // tests wait on their own short-lived child processes

use std::io::{BufRead, BufReader, Write};
use std::os::unix::net::{UnixListener, UnixStream};
use std::process::{Child, Command, Stdio};
use std::sync::mpsc;
use std::thread;
use std::time::Duration;

use niri_ipc::{Action, Event, Reply, Request, Window, WindowLayout, Workspace};
use tempfile::TempDir;

const BIN: &str = env!("CARGO_BIN_EXE_lomo-ctl");

// ---------------------------------------------------------------------------
// Fake compositor + daemon fixture
// ---------------------------------------------------------------------------

/// A daemon under test: fake Niri socket, fixture XDG directories, one
/// instance of `lomo-ctl daemon`.
struct Fixture {
    #[allow(dead_code)] // owns the temp dirs for the lifetime of the fixture
    dir: TempDir,
    daemon_socket: std::path::PathBuf,
    /// Fixture applications directory (XDG_DATA_DIRS), reused across restarts.
    apps_dir: std::path::PathBuf,
    /// Frecency state directory (XDG_CACHE_HOME), reused across restarts.
    cache_dir: std::path::PathBuf,
    events: mpsc::Sender<Event>,
    niri_requests: mpsc::Receiver<String>,
    daemon: Child,
}

impl Drop for Fixture {
    fn drop(&mut self) {
        let _ = self.daemon.kill();
        let _ = self.daemon.wait();
    }
}

impl Fixture {
    /// Fake compositor thread: handshake the daemon's EventStream connection,
    /// replay scripted events on it, and capture typed requests from the
    /// daemon's short-lived action connections.
    fn spawn_niri(listener: UnixListener, events_rx: mpsc::Receiver<Event>) -> mpsc::Receiver<String> {
        let (requests_tx, requests_rx) = mpsc::channel::<String>();
        thread::spawn(move || {
            let (stream, _) = listener.accept().expect("daemon connects to niri");
            let mut reader = BufReader::new(stream.try_clone().expect("clone niri stream"));
            let mut line = String::new();
            reader.read_line(&mut line).expect("read EventStream request");
            assert_eq!(
                line.trim(),
                serde_json::to_string(&Request::EventStream).unwrap()
            );
            let mut writer = stream;
            let reply = serde_json::to_string(&Reply::Ok(niri_ipc::Response::Handled)).unwrap();
            writer
                .write_all((reply + "\n").as_bytes())
                .expect("write reply");

            let relay = thread::spawn(move || {
                for event in events_rx {
                    writer
                        .write_all((serde_json::to_string(&event).unwrap() + "\n").as_bytes())
                        .expect("write event");
                }
            });

            for stream in listener.incoming() {
                let Ok(stream) = stream else { break };
                let mut reader = BufReader::new(stream);
                let mut line = String::new();
                if reader.read_line(&mut line).is_ok() && !line.trim().is_empty() {
                    let _ = requests_tx.send(line.trim().to_string());
                }
            }
            relay.join().expect("relay thread");
        });
        requests_rx
    }

    fn start() -> Self {
        Self::start_with(None, None)
    }

    /// Start a daemon; `apps_dir` and `cache_dir` point the fixture at
    /// directories owned by another fixture, so desktop entries and frecency
    /// state survive daemon restarts (the persistence test).
    fn start_with(
        apps_dir: Option<std::path::PathBuf>,
        cache_dir: Option<std::path::PathBuf>,
    ) -> Self {
        let dir = TempDir::new().expect("temp dir");
        let niri_path = dir.path().join("niri.sock");
        let daemon_socket = dir.path().join("lomo").join("daemon.sock");
        let listener = UnixListener::bind(&niri_path).expect("bind fake niri socket");

        let (events_tx, events_rx) = mpsc::channel::<Event>();
        let niri_requests = Self::spawn_niri(listener, events_rx);

        let apps_dir = apps_dir.unwrap_or_else(|| dir.path().join("share"));
        let cache_dir = cache_dir.unwrap_or_else(|| dir.path().join("cache"));
        let daemon = Command::new(BIN)
            .arg("daemon")
            .arg("--socket")
            .arg(&daemon_socket)
            .env("NIRI_SOCKET", &niri_path)
            .env("XDG_RUNTIME_DIR", dir.path())
            .env("XDG_DATA_DIRS", &apps_dir)
            .env("XDG_DATA_HOME", dir.path().join("home-share"))
            .env("XDG_CACHE_HOME", &cache_dir)
            .env("HOME", dir.path())
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .spawn()
            .expect("spawn lomo-ctl daemon");

        Fixture {
            dir,
            daemon_socket,
            apps_dir,
            cache_dir,
            events: events_tx,
            niri_requests,
            daemon,
        }
    }

    fn write_desktop(&self, id: &str, content: &str) {
        let dir = self.apps_dir.join("applications");
        std::fs::create_dir_all(&dir).expect("create applications dir");
        std::fs::write(dir.join(format!("{id}.desktop")), content).expect("write desktop file");
    }

    fn frecency_path(&self) -> std::path::PathBuf {
        self.cache_dir.join("lomo").join("launcher-frecency.json")
    }
}

/// Wait until the daemon socket accepts connections (the daemon binds before
/// its Niri subscription, but after its launcher index scan).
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

/// A client reading NDJSON lines with a hard timeout per line. When only
/// search replies are expected, `line()` reads them directly; when snapshots
/// may interleave, `until()` filters by `type`.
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

    fn line(&mut self) -> serde_json::Value {
        let mut line = String::new();
        self.reader.read_line(&mut line).unwrap_or_else(|e| panic!("reading line: {e}"));
        assert!(!line.is_empty(), "daemon closed the connection");
        serde_json::from_str(line.trim()).unwrap_or_else(|e| panic!("parsing line `{line}`: {e}"))
    }

    /// Read lines until one matches the given `type` tag, failing if a
    /// snapshot was expected instead.
    fn until(&mut self, kind: &str) -> serde_json::Value {
        for _ in 0..10 {
            let value = self.line();
            let actual = value["type"].as_str().unwrap_or("snapshot");
            if actual == kind {
                return value;
            }
        }
        panic!("no `{kind}` line arrived within 10 lines");
    }

    fn send(&mut self, line: &str) {
        self.stream
            .write_all((line.to_string() + "\n").as_bytes())
            .expect("write command");
    }

    fn search(&mut self, query: &str) -> Vec<serde_json::Value> {
        self.send(&format!(r#"{{"type":"search","query":{}}}"#, serde_json::json!(query)));
        let reply = self.until("searchResults");
        assert_eq!(reply["query"], query, "reply echoes the query");
        reply["results"].as_array().expect("results array").clone()
    }
}

// ---------------------------------------------------------------------------
// Compositor event helpers
// ---------------------------------------------------------------------------

fn workspace(id: u64, idx: u8, window: Option<u64>) -> Workspace {
    Workspace {
        id,
        idx,
        name: None,
        output: Some("DP-1".to_string()),
        is_urgent: false,
        is_active: id == 1,
        is_focused: id == 1,
        active_window_id: window,
    }
}

fn window(id: u64, title: &str, app_id: &str, focused: bool, timestamp: Option<u64>) -> Window {
    Window {
        id,
        title: Some(title.to_string()),
        app_id: Some(app_id.to_string()),
        pid: None,
        workspace_id: Some(1),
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
        focus_timestamp: timestamp.map(|secs| niri_ipc::Timestamp { secs, nanos: 0 }),
    }
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

/// The fixture desktop set shared by the search tests.
fn install_fixture_apps(fixture: &Fixture) {
    fixture.write_desktop(
        "org.mozilla.firefox",
        "[Desktop Entry]\nType=Application\nName=Firefox\nGenericName=Web Browser\nIcon=firefox\nExec=/bin/true %u\n",
    );
    fixture.write_desktop(
        "code",
        "[Desktop Entry]\nType=Application\nName=Visual Studio Code\nGenericName=Text Editor\nIcon=code\nExec=/bin/true\nKeywords=vscode;editor;\n",
    );
    fixture.write_desktop(
        "files",
        "[Desktop Entry]\nType=Application\nName=Files\nGenericName=File Manager\nIcon=system-file-manager\nExec=/bin/true\n",
    );
    // Skipped entries: menus never show these and the headless launcher
    // cannot own a terminal.
    fixture.write_desktop(
        "hidden-app",
        "[Desktop Entry]\nType=Application\nName=Hidden App\nExec=/bin/true\nNoDisplay=true\n",
    );
    fixture.write_desktop(
        "terminal-app",
        "[Desktop Entry]\nType=Application\nName=Terminal App\nExec=/bin/true\nTerminal=true\n",
    );
}

#[test]
fn daemon_indexes_desktop_entries_and_ranks_searches() {
    let fixture = Fixture::start();
    install_fixture_apps(&fixture);
    let mut client = Client::connect(&fixture.daemon_socket);

    // Prefix + consecutive match on the display name, weighted highest.
    let results = client.search("fire");
    assert_eq!(results.len(), 1, "one match for `fire`: {results:?}");
    assert_eq!(results[0]["id"], "org.mozilla.firefox");
    assert_eq!(results[0]["name"], "Firefox");
    assert_eq!(results[0]["genericName"], "Web Browser");
    assert_eq!(results[0]["icon"], "firefox");

    // Keywords match too: `vsc` hits the vscode keyword, not just the name.
    let results = client.search("vsc");
    assert_eq!(results[0]["id"], "code", "keyword match: {results:?}");

    // A fresh index is scanned when a desktop file appears after startup.
    fixture.write_desktop(
        "latecomer",
        "[Desktop Entry]\nType=Application\nName=Latecomer App\nExec=/bin/true\n",
    );
    let results = client.search("late");
    assert_eq!(results[0]["id"], "latecomer", "stale-index rescan: {results:?}");

    // NoDisplay and Terminal entries are never returned.
    let results = client.search("app");
    let ids: Vec<&str> = results
        .iter()
        .map(|r| r["id"].as_str().expect("id string"))
        .collect();
    assert!(!ids.contains(&"hidden-app"), "NoDisplay entry leaked: {ids:?}");
    assert!(!ids.contains(&"terminal-app"), "Terminal entry leaked: {ids:?}");

    // The empty query returns the frecency-ordered list (score zero, so id
    // order), capped at SEARCH_LIMIT, as the launcher's initial state.
    let results = client.search("");
    let ids: Vec<&str> = results
        .iter()
        .map(|r| r["id"].as_str().expect("id string"))
        .collect();
    assert_eq!(ids, ["code", "files", "latecomer", "org.mozilla.firefox"]);

    // Garbage commands are ignored without killing the connection.
    client.send("this is not json");
    let results = client.search("files");
    assert_eq!(results[0]["id"], "files");
}

#[test]
fn launches_promote_frecency_and_persist_across_restarts() {
    let mut fixture = Fixture::start();
    install_fixture_apps(&fixture);
    let mut client = Client::connect(&fixture.daemon_socket);

    // Both match `f` with equal fuzzy score (name prefix); the id tiebreak
    // puts Files first while frecency is still zero.
    let results = client.search("f");
    let ids: Vec<&str> = results
        .iter()
        .map(|r| r["id"].as_str().expect("id string"))
        .collect();
    assert_eq!(ids, ["files", "org.mozilla.firefox"]);

    // Commands from one client are handled in order, so the promotion is
    // visible to the very next search.
    client.send(r#"{"type":"launch","id":"org.mozilla.firefox"}"#);
    client.send(r#"{"type":"launch","id":"org.mozilla.firefox"}"#);
    let results = client.search("f");
    assert_eq!(results[0]["id"], "org.mozilla.firefox", "frecency promotion: {results:?}");
    assert_eq!(results[1]["id"], "files");

    // Launching an unknown id fails inside the daemon but keeps the stream.
    client.send(r#"{"type":"launch","id":"missing"}"#);
    let results = client.search("f");
    assert_eq!(results[0]["id"], "org.mozilla.firefox");

    // The frecency state is persisted as JSON keyed by desktop id.
    let state: serde_json::Value = serde_json::from_str(
        &std::fs::read_to_string(fixture.frecency_path()).expect("frecency file"),
    )
    .expect("frecency JSON");
    assert_eq!(state["org.mozilla.firefox"]["count"], 2);

    // ...and a fresh daemon instance loads it, so promotion survives
    // restarts. The restarted daemon shares the old fixture's applications
    // and cache directories; the old fixture stays alive to own them.
    let apps = fixture.apps_dir.clone();
    let cache = fixture.cache_dir.clone();
    let _ = fixture.daemon.kill();
    let _ = fixture.daemon.wait();

    let restarted = Fixture::start_with(Some(apps), Some(cache));
    let mut client = Client::connect(&restarted.daemon_socket);
    let results = client.search("f");
    assert_eq!(
        results[0]["id"], "org.mozilla.firefox",
        "frecency persisted across daemon restart: {results:?}"
    );
}

#[test]
fn snapshot_streams_windows_in_mru_order_and_switches_focus() {
    let fixture = Fixture::start();
    let mut client = Client::connect(&fixture.daemon_socket);

    fixture
        .events
        .send(Event::WorkspacesChanged {
            workspaces: vec![workspace(1, 1, Some(10))],
        })
        .expect("send WorkspacesChanged");
    let snap = client.line();
    assert_eq!(snap["workspaces"][0]["id"], 1);
    assert_eq!(snap["windows"].as_array().expect("windows array").len(), 0);

    fixture
        .events
        .send(Event::WindowOpenedOrChanged {
            window: window(10, "Ticket 05 - editor", "lomo", true, Some(100)),
        })
        .expect("send first window");
    let snap = client.line();
    let windows = snap["windows"].as_array().expect("windows array");
    assert_eq!(windows.len(), 1);
    assert_eq!(windows[0]["id"], 10);
    assert_eq!(windows[0]["title"], "Ticket 05 - editor");
    assert_eq!(windows[0]["appId"], "lomo");
    assert_eq!(windows[0]["workspaceId"], 1);
    assert_eq!(windows[0]["focused"], true);
    assert_eq!(snap["focusedWindow"]["id"], 10);

    // A second, unfocused window sorts after the focused one despite its
    // newer focus timestamp.
    fixture
        .events
        .send(Event::WindowOpenedOrChanged {
            window: window(11, "Docs", "viewer", false, Some(200)),
        })
        .expect("send second window");
    let snap = client.line();
    let windows = snap["windows"].as_array().expect("windows array");
    assert_eq!(windows.len(), 2);
    assert_eq!(windows[0]["id"], 10, "focused window must lead the switcher list");
    assert_eq!(windows[1]["id"], 11);

    // Focusing the other window reorders the list without restarting the
    // daemon, and the client command forwards a typed FocusWindow request.
    fixture
        .events
        .send(Event::WindowFocusChanged { id: Some(11) })
        .expect("send WindowFocusChanged");
    let snap = client.line();
    let windows = snap["windows"].as_array().expect("windows array");
    assert_eq!(windows[0]["id"], 11);
    assert_eq!(windows[1]["id"], 10);
    assert_eq!(snap["focusedWindow"]["id"], 11);

    client.send(r#"{"type":"focusWindow","id":10}"#);
    let expected = serde_json::to_string(&Request::Action(Action::FocusWindow { id: 10 })).unwrap();
    let received = fixture
        .niri_requests
        .recv_timeout(Duration::from_secs(5))
        .expect("focus-window request");
    assert_eq!(received, expected);
}

#[test]
fn launcher_toggle_writes_the_trigger_file() {
    // Default path: $XDG_RUNTIME_DIR/lomo/launcher.json.
    let dir = TempDir::new().expect("temp dir");
    let status = Command::new(BIN)
        .arg("launcher")
        .arg("toggle")
        .env("XDG_RUNTIME_DIR", dir.path())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status()
        .expect("run lomo-ctl launcher toggle");
    assert!(status.success());
    let trigger: serde_json::Value = serde_json::from_str(
        &std::fs::read_to_string(dir.path().join("lomo").join("launcher.json"))
            .expect("trigger file"),
    )
    .expect("trigger JSON");
    assert_eq!(trigger["action"], "toggle");
    assert!(trigger["seq"].as_u64().unwrap_or(0) > 0, "seq must change between toggles");

    // Explicit override: LOMO_LAUNCHER_FILE wins over the XDG default.
    let dir = TempDir::new().expect("temp dir");
    let custom = dir.path().join("custom-launcher.json");
    let status = Command::new(BIN)
        .arg("launcher")
        .arg("toggle")
        .env("XDG_RUNTIME_DIR", dir.path())
        .env("LOMO_LAUNCHER_FILE", &custom)
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status()
        .expect("run lomo-ctl launcher toggle with override");
    assert!(status.success());
    assert!(custom.exists(), "the override must win over the XDG default");
}
