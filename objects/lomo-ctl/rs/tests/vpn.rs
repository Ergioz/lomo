//! Integration tests for `lomo-ctl vpn` (against a stateful stub `nordvpn` executable).
#![allow(clippy::disallowed_methods)] // tests wait on their own short-lived child processes

use std::os::unix::fs::PermissionsExt;
use std::path::{Path, PathBuf};
use std::process::Command;

use tempfile::TempDir;

const BIN: &str = env!("CARGO_BIN_EXE_lomo-ctl");

/// Create an executable stub script that mimics `nordvpn` using a state file
/// inside the temp directory.
fn write_nordvpn_stub(dir: &Path) -> (PathBuf, PathBuf) {
    let state_file = dir.join("vpn.state");
    let stub = dir.join("nordvpn-stub");
    let script = format!(
        r#"#!/bin/sh
STATE="{state}"
case "$1" in
  status)
    if [ -f "$STATE" ]; then
      TARGET="$(cat "$STATE")"
      printf '\r-\r  \rStatus: Connected\n'
      printf 'Server: %s #42\n' "$TARGET"
      printf 'Hostname: stub42.nordvpn.com\n'
      printf 'IP: 198.51.100.42\n'
      printf 'Country: %s\n' "$TARGET"
      printf 'City: Milan\n'
      printf 'Current technology: NORDLYNX\n'
    else
      printf '\r-\r  \rStatus: Disconnected\n'
    fi
    ;;
  connect)
    TARGET="${{2:-Italy}}"
    printf '%s' "$TARGET" > "$STATE"
    printf 'You are connected to %s!\n' "$TARGET"
    ;;
  disconnect)
    rm -f "$STATE"
    printf 'You are disconnected from NordVPN.\n'
    ;;
  *)
    echo "unexpected args: $*" >&2
    exit 2
    ;;
esac
"#,
        state = state_file.display()
    );
    std::fs::write(&stub, script).expect("write nordvpn stub");
    std::fs::set_permissions(&stub, std::fs::Permissions::from_mode(0o755))
        .expect("chmod nordvpn stub");
    (stub, state_file)
}

fn run_vpn(stub: &Path, args: &[&str]) -> (bool, serde_json::Value) {
    let output = Command::new(BIN)
        .arg("vpn")
        .args(args)
        .env("LOMO_NORDVPN_BIN", stub)
        .output()
        .expect("run lomo-ctl vpn");
    let stdout = String::from_utf8_lossy(&output.stdout);
    let json = if stdout.trim().is_empty() {
        serde_json::Value::Null
    } else {
        serde_json::from_str(stdout.trim())
            .unwrap_or_else(|e| panic!("invalid JSON `{stdout}`: {e}"))
    };
    (output.status.success(), json)
}

#[test]
fn vpn_status_connect_disconnect_and_toggle_work_against_stub() {
    let dir = TempDir::new().expect("temp dir");
    let (stub, _state) = write_nordvpn_stub(dir.path());

    // Initially disconnected.
    let (ok, st) = run_vpn(&stub, &["status"]);
    assert!(ok);
    assert_eq!(st["available"], true);
    assert_eq!(st["connected"], false);
    assert_eq!(st["status"], "Disconnected");

    // Toggle connects to default target.
    let (ok, st) = run_vpn(&stub, &["toggle"]);
    assert!(ok);
    assert_eq!(st["available"], true);
    assert_eq!(st["connected"], true);
    assert_eq!(st["status"], "Connected");
    assert_eq!(st["country"], "Italy");
    assert_eq!(st["city"], "Milan");
    assert_eq!(st["server"], "stub42.nordvpn.com");
    assert_eq!(st["technology"], "NORDLYNX");

    // Second toggle disconnects.
    let (ok, st) = run_vpn(&stub, &["toggle"]);
    assert!(ok);
    assert_eq!(st["connected"], false);
    assert_eq!(st["status"], "Disconnected");

    // Explicit connect with target, then explicit disconnect.
    let (ok, st) = run_vpn(&stub, &["connect", "Switzerland"]);
    assert!(ok);
    assert_eq!(st["connected"], true);
    assert_eq!(st["country"], "Switzerland");

    let (ok, st) = run_vpn(&stub, &["disconnect"]);
    assert!(ok);
    assert_eq!(st["connected"], false);
    assert_eq!(st["status"], "Disconnected");
}

#[test]
fn vpn_handles_missing_binary_and_daemon_down() {
    let dir = TempDir::new().expect("temp dir");
    let missing = dir.path().join("no-such-nordvpn");

    // `status` returns structured unavailable JSON and exits 0.
    let (ok, st) = run_vpn(&missing, &["status"]);
    assert!(ok);
    assert_eq!(st["available"], false);
    assert_eq!(st["connected"], false);
    assert_eq!(st["status"], "Unavailable");
    assert!(
        st["error"].as_str().unwrap_or("").contains("not found"),
        "unexpected error: {st}"
    );

    // `toggle` fails cleanly when unavailable.
    let (ok, _) = run_vpn(&missing, &["toggle"]);
    assert!(!ok, "toggle must fail when nordvpn is missing");

    // Daemon-down stub.
    let down_stub = dir.path().join("nordvpn-down");
    std::fs::write(
        &down_stub,
        "#!/bin/sh\necho 'Whoops! Cannot reach System Daemon.'\nexit 1\n",
    )
    .expect("write down stub");
    std::fs::set_permissions(&down_stub, std::fs::Permissions::from_mode(0o755))
        .expect("chmod down stub");

    let (ok, st) = run_vpn(&down_stub, &["status"]);
    assert!(ok);
    assert_eq!(st["available"], false);
    assert_eq!(st["error"], "Whoops! Cannot reach System Daemon.");
}
