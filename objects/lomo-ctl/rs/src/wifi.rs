//! `lomo-ctl` Wi-Fi management via `nmcli` for capabilities not exposed by
//! Quickshell's `Networking` module: WPA-Enterprise (802.1X / EAP) onboarding,
//! hidden SSID connections, and per-profile advanced NetworkManager settings.

use std::io::{self, Read, Write};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::thread;
use std::time::{Duration, Instant};

use anyhow::{Context, Result, bail};
use serde::{Deserialize, Serialize};

/// Timeout for read-only `nmcli` queries.
const T_QUERY: Duration = Duration::from_secs(5);
/// Timeout for profile add/modify/delete.
const T_MODIFY: Duration = Duration::from_secs(10);
/// Timeout for activations that may wait on association / authentication.
const T_CONNECT: Duration = Duration::from_secs(20);

/// Captured result of a finished child process.
#[derive(Debug)]
pub(crate) struct CmdOutput {
    pub success: bool,
    pub stdout: String,
    pub stderr: String,
}

impl CmdOutput {
    /// First non-empty line of stderr, then stdout, else `fallback`.
    pub(crate) fn error_line(&self, fallback: &str) -> String {
        first_error_line(&self.stderr, &self.stdout, fallback)
    }
}

/// Run `bin args...` with optional stdin data, killing the child when it does
/// not exit within `timeout`. Stdin is `/dev/null` when `stdin` is `None`, so
/// a child can never block waiting for input.
pub(crate) fn run_command(
    bin: &Path,
    args: &[&str],
    stdin: Option<&str>,
    timeout: Duration,
) -> io::Result<CmdOutput> {
    let mut child = Command::new(bin)
        .args(args)
        .stdin(if stdin.is_some() {
            Stdio::piped()
        } else {
            Stdio::null()
        })
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()?;

    if let (Some(data), Some(mut pipe)) = (stdin, child.stdin.take()) {
        let data = data.as_bytes().to_vec();
        thread::spawn(move || {
            let _ = pipe.write_all(&data);
        });
    }
    let mut out_pipe = child.stdout.take().expect("piped stdout");
    let mut err_pipe = child.stderr.take().expect("piped stderr");
    let out_thread = thread::spawn(move || {
        let mut buf = Vec::new();
        let _ = out_pipe.read_to_end(&mut buf);
        buf
    });
    let err_thread = thread::spawn(move || {
        let mut buf = Vec::new();
        let _ = err_pipe.read_to_end(&mut buf);
        buf
    });

    let deadline = Instant::now() + timeout;
    let status = loop {
        if let Some(status) = child.try_wait()? {
            break status;
        }
        if Instant::now() >= deadline {
            let _ = child.kill();
            let _ = child.wait();
            // Reader threads are detached: a surviving grandchild may keep the pipes open.
            return Err(io::Error::new(
                io::ErrorKind::TimedOut,
                format!("{} timed out after {}s", bin.display(), timeout.as_secs()),
            ));
        }
        thread::sleep(Duration::from_millis(20));
    };
    let stdout = out_thread.join().unwrap_or_default();
    let stderr = err_thread.join().unwrap_or_default();
    Ok(CmdOutput {
        success: status.success(),
        stdout: String::from_utf8_lossy(&stdout).into_owned(),
        stderr: String::from_utf8_lossy(&stderr).into_owned(),
    })
}

/// Saved NetworkManager Wi-Fi profile details for the notch inspector.
#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct WifiProfile {
    pub found: bool,
    pub name: String,
    pub uuid: String,
    pub ssid: String,
    pub autoconnect: bool,
    pub metered: String,
    pub mac_mode: String,
    pub ipv4_method: String,
    pub ipv4_dns: String,
    pub ipv4_address: String,
    pub ipv4_gateway: String,
    pub security: String,
    pub eap_method: String,
    pub eap_identity: String,
    pub error: String,
}

/// Generic result returned to the shell after an async Wi-Fi mutation.
#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct WifiActionResult {
    pub ok: bool,
    pub ssid: String,
    pub message: String,
}

/// Parameters for connecting to a WPA2/WPA3-Enterprise (802.1X) network.
#[derive(Clone, Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct EnterpriseConnectReq {
    pub ssid: String,
    pub identity: String,
    pub password: String,
    #[serde(default)]
    pub eap: Option<String>,
    #[serde(default)]
    pub phase2: Option<String>,
    #[serde(default)]
    pub anonymous_identity: Option<String>,
    #[serde(default)]
    pub domain_suffix: Option<String>,
    #[serde(default)]
    pub ca_cert: Option<String>,
    #[serde(default)]
    pub hidden: Option<bool>,
}

fn nmcli_bin() -> PathBuf {
    std::env::var_os("LOMO_NMCLI_BIN")
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("nmcli"))
}

fn run_nmcli(args: &[&str], timeout: Duration) -> Result<CmdOutput> {
    run_nmcli_stdin(args, None, timeout)
}

/// Like [`run_nmcli`] but feeds `stdin` to the child (used with `--ask` so
/// secrets never appear on the command line).
fn run_nmcli_stdin(args: &[&str], stdin: Option<&str>, timeout: Duration) -> Result<CmdOutput> {
    let bin = nmcli_bin();
    run_command(&bin, args, stdin, timeout)
        .with_context(|| format!("failed to execute {}", bin.display()))
}

fn action(ok: bool, ssid: &str, message: impl Into<String>) -> WifiActionResult {
    WifiActionResult {
        ok,
        ssid: ssid.to_string(),
        message: message.into(),
    }
}

/// Fresh random UUID from the kernel, so a profile can be created with a known
/// identity and later addressed (or cleaned up) unambiguously.
fn new_uuid() -> Result<String> {
    let raw = std::fs::read_to_string("/proc/sys/kernel/random/uuid")
        .context("failed to generate a UUID")?;
    Ok(raw.trim().to_string())
}

fn first_error_line(stderr: &str, stdout: &str, fallback: &str) -> String {
    [stderr, stdout]
        .into_iter()
        .flat_map(|s| s.lines())
        .map(str::trim)
        .find(|l| !l.is_empty())
        .unwrap_or(fallback)
        .to_string()
}

/// Parse `nmcli -t -f NAME,UUID,TYPE connection show` output and find the first
/// Wi-Fi connection whose NAME equals `ssid` (handles nmcli's `\:` escaping).
fn split_nmcli_escaped(line: &str) -> Vec<String> {
    let mut fields = Vec::new();
    let mut current = String::new();
    let mut chars = line.chars().peekable();
    while let Some(c) = chars.next() {
        if c == '\\' {
            if let Some(&next) = chars.peek() {
                if next == ':' || next == '\\' {
                    current.push(next);
                    chars.next();
                    continue;
                }
            }
        }
        if c == ':' {
            fields.push(std::mem::take(&mut current));
        } else {
            current.push(c);
        }
    }
    fields.push(current);
    fields
}

/// Undo nmcli terse escaping (`\:` -> `:`, `\\` -> `\`); other backslashes are kept.
fn unescape_nmcli(value: &str) -> String {
    let mut out = String::with_capacity(value.len());
    let mut chars = value.chars().peekable();
    while let Some(c) = chars.next() {
        if c == '\\' && matches!(chars.peek(), Some(':' | '\\')) {
            out.push(chars.next().expect("peeked"));
        } else {
            out.push(c);
        }
    }
    out
}

/// Parse `nmcli -t connection show <id>` key:value lines into a [`WifiProfile`].
pub fn parse_profile_output(stdout: &str) -> WifiProfile {
    let mut profile = WifiProfile {
        found: false,
        metered: "unknown".to_string(),
        mac_mode: "preserve".to_string(),
        ipv4_method: "auto".to_string(),
        ..Default::default()
    };

    for line in stdout.lines() {
        let Some((raw_key, raw_val)) = line.split_once(':') else {
            continue;
        };
        let key = raw_key.trim();
        // Terse mode escapes `:` and `\` inside values (`\:`, `\\`).
        let unescaped = unescape_nmcli(raw_val.trim());
        let val = unescaped.as_str();
        let val = if val == "--" { "" } else { val };

        match key {
            "connection.id" => {
                profile.found = true;
                profile.name = val.to_string();
            }
            "connection.uuid" => {
                profile.found = true;
                profile.uuid = val.to_string();
            }
            "connection.autoconnect" => {
                profile.autoconnect = val.eq_ignore_ascii_case("yes") || val == "true";
            }
            "connection.metered" => {
                let lower = val.to_ascii_lowercase();
                if lower.starts_with("yes") {
                    profile.metered = "yes".to_string();
                } else if lower.starts_with("no") {
                    profile.metered = "no".to_string();
                } else {
                    profile.metered = "unknown".to_string();
                }
            }
            "802-11-wireless.ssid" => {
                profile.ssid = val.to_string();
            }
            "802-11-wireless.cloned-mac-address" => {
                profile.mac_mode = if val.is_empty() {
                    "preserve".to_string()
                } else {
                    val.to_ascii_lowercase()
                };
            }
            "802-11-wireless-security.key-mgmt" => {
                profile.security = if val.is_empty() {
                    "open".to_string()
                } else {
                    val.to_string()
                };
            }
            "802-1x.eap" => {
                profile.eap_method = val.to_string();
            }
            "802-1x.identity" => {
                profile.eap_identity = val.to_string();
            }
            "ipv4.method"
                if !val.is_empty() => {
                    profile.ipv4_method = val.to_string();
                }
            "ipv4.dns" => {
                profile.ipv4_dns = val.to_string();
            }
            k if k.starts_with("IP4.ADDRESS")
                && profile.ipv4_address.is_empty() && !val.is_empty() => {
                    profile.ipv4_address = val.to_string();
                }
            "IP4.GATEWAY"
                if !val.is_empty() => {
                    profile.ipv4_gateway = val.to_string();
                }
            _ => {}
        }
    }

    if profile.security.is_empty() && profile.found {
        profile.security = "open".to_string();
    }
    profile
}

/// Resolve a saved Wi-Fi profile to its UUID. `target` may be a profile UUID,
/// a profile name, or an SSID (checked via `802-11-wireless.ssid`). Only
/// `802-11-wireless` profiles are ever considered.
fn find_wifi_uuid(target: &str) -> Option<String> {
    let output = run_nmcli(&["-t", "-f", "NAME,UUID,TYPE", "connection", "show"], T_QUERY).ok()?;
    if !output.success {
        return None;
    }
    let mut by_name = None;
    let mut wifi_uuids = Vec::new();
    for line in output.stdout.lines() {
        let parts = split_nmcli_escaped(line);
        if parts.len() < 3 {
            continue;
        }
        let (name, uuid, conn_type) = (&parts[0], &parts[1], &parts[2]);
        if conn_type != "802-11-wireless" {
            continue;
        }
        if uuid == target {
            return Some(uuid.clone());
        }
        if by_name.is_none() && name == target {
            by_name = Some(uuid.clone());
        }
        wifi_uuids.push(uuid.clone());
    }
    if by_name.is_some() {
        return by_name;
    }

    // Fallback: inspect `802-11-wireless.ssid` for profiles whose name differs from SSID.
    for uuid in wifi_uuids {
        if let Ok(out) = run_nmcli(
            &["-g", "802-11-wireless.ssid", "connection", "show", "uuid", &uuid],
            T_QUERY,
        ) {
            let got = out.stdout.trim();
            if out.success && (got == target || unescape_nmcli(got) == target) {
                return Some(uuid);
            }
        }
    }
    None
}

/// Fetch detailed NetworkManager profile settings for `ssid` (or UUID).
pub fn profile_get(ssid_or_uuid: &str) -> WifiProfile {
    let target = ssid_or_uuid.trim();
    if target.is_empty() {
        return WifiProfile {
            error: "empty network identifier".to_string(),
            ..Default::default()
        };
    }
    let not_found = |error: String| WifiProfile {
        found: false,
        ssid: target.to_string(),
        error,
        ..Default::default()
    };

    let Some(uuid) = find_wifi_uuid(target) else {
        return not_found("profile not found".to_string());
    };
    let fields = "connection.id,connection.uuid,connection.autoconnect,connection.metered,\
        802-11-wireless.ssid,802-11-wireless.cloned-mac-address,\
        802-11-wireless-security.key-mgmt,802-1x.eap,802-1x.identity,\
        ipv4.method,ipv4.dns,IP4.ADDRESS,IP4.GATEWAY";

    match run_nmcli(&["-t", "-f", fields, "connection", "show", "uuid", &uuid], T_QUERY) {
        Ok(output) if output.success => {
            let mut p = parse_profile_output(&output.stdout);
            if p.ssid.is_empty() {
                p.ssid = target.to_string();
            }
            p
        }
        Ok(output) => not_found(output.error_line("profile not found")),
        Err(e) => not_found(e.to_string()),
    }
}

/// Update one allowlisted setting on a saved NetworkManager Wi-Fi profile and
/// return the refreshed [`WifiProfile`]. Fails when no Wi-Fi profile matches.
pub fn profile_set(uuid_or_ssid: &str, field: &str, value: &str) -> Result<WifiProfile> {
    let target = uuid_or_ssid.trim();
    if target.is_empty() {
        bail!("empty profile identifier");
    }
    let val = value.trim();

    let props: Vec<&str> = match field {
        "autoconnect" => {
            let v = match val.to_ascii_lowercase().as_str() {
                "yes" | "true" | "1" => "yes",
                "no" | "false" | "0" => "no",
                other => bail!("invalid autoconnect value: {other}"),
            };
            vec!["connection.autoconnect", v]
        }
        "metered" => {
            let v = match val.to_ascii_lowercase().as_str() {
                "unknown" | "auto" => "unknown",
                "yes" => "yes",
                "no" => "no",
                other => bail!("invalid metered value: {other}"),
            };
            vec!["connection.metered", v]
        }
        "macMode" => {
            let v = match val.to_ascii_lowercase().as_str() {
                "preserve" | "default" => "preserve",
                "random" => "random",
                "stable" => "stable",
                "permanent" => "permanent",
                other => bail!("invalid MAC mode: {other}"),
            };
            vec!["802-11-wireless.cloned-mac-address", v]
        }
        "dns" => {
            if val.is_empty() {
                vec!["ipv4.dns", "", "ipv4.ignore-auto-dns", "no"]
            } else {
                vec!["ipv4.dns", val, "ipv4.ignore-auto-dns", "yes"]
            }
        }
        other => bail!("unsupported wifi profile field: {other}"),
    };

    let Some(uuid) = find_wifi_uuid(target) else {
        bail!("no saved Wi-Fi profile matches {target}");
    };
    let mut args = vec!["connection", "modify", "uuid", uuid.as_str()];
    args.extend(props);
    let output = run_nmcli(&args, T_MODIFY)?;
    if !output.success {
        bail!("{}", output.error_line("nmcli modify failed"));
    }

    Ok(profile_get(&uuid))
}

/// Delete a saved NetworkManager Wi-Fi profile by UUID or SSID. Refuses when
/// no Wi-Fi profile matches, so VPN/Ethernet profiles can never be removed.
pub fn profile_forget(uuid_or_ssid: &str) -> WifiActionResult {
    let target = uuid_or_ssid.trim();
    if target.is_empty() {
        return action(false, "", "Empty network identifier");
    }
    let Some(uuid) = find_wifi_uuid(target) else {
        return action(false, target, "No saved Wi-Fi network matches");
    };
    match run_nmcli(&["connection", "delete", "uuid", &uuid], T_MODIFY) {
        Ok(out) if out.success => action(true, target, "Network forgotten"),
        Ok(out) => action(false, target, out.error_line("Failed to forget network")),
        Err(e) => action(false, target, e.to_string()),
    }
}

/// Best-effort removal of a profile this call created, addressed by UUID.
fn delete_created(uuid: &str) {
    let _ = run_nmcli(&["connection", "delete", "uuid", uuid], T_MODIFY);
}

/// Create and activate a WPA2/WPA3-Enterprise (802.1X / EAP) Wi-Fi connection.
///
/// An existing profile for the same SSID is only removed after the new one
/// activated successfully; on failure only the new profile is cleaned up.
pub fn connect_enterprise(req: &EnterpriseConnectReq) -> WifiActionResult {
    let ssid = req.ssid.trim();
    let identity = req.identity.trim();
    if ssid.is_empty() || identity.is_empty() || req.password.is_empty() {
        return action(false, ssid, "SSID, username, and password are required");
    }
    if req.password.contains(['\n', '\r']) {
        return action(false, ssid, "Password must not contain line breaks");
    }

    let eap = match req
        .eap
        .as_deref()
        .unwrap_or("peap")
        .trim()
        .to_ascii_lowercase()
        .as_str()
    {
        "peap" => "peap",
        "ttls" => "ttls",
        "pwd" => "pwd",
        other => return action(false, ssid, format!("Unsupported EAP method: {other}")),
    };

    let phase2 = match req
        .phase2
        .as_deref()
        .unwrap_or("mschapv2")
        .trim()
        .to_ascii_lowercase()
        .as_str()
    {
        "mschapv2" => "mschapv2",
        "pap" => "pap",
        "gtc" => "gtc",
        "mschap" => "mschap",
        other => return action(false, ssid, format!("Unsupported Phase 2 auth: {other}")),
    };

    let old_uuid = find_wifi_uuid(ssid);
    let new_uuid = match new_uuid() {
        Ok(u) => u,
        Err(e) => return action(false, ssid, e.to_string()),
    };

    // `--ask` makes nmcli read the (value-less) trailing `802-1x.password`
    // from stdin, keeping the secret off the command line.
    let mut args: Vec<&str> = vec![
        "--ask",
        "connection",
        "add",
        "type",
        "wifi",
        "ifname",
        "*",
        "con-name",
        ssid,
        "connection.uuid",
        &new_uuid,
        "ssid",
        ssid,
        "wifi-sec.key-mgmt",
        "wpa-eap",
        "802-1x.eap",
        eap,
        "802-1x.identity",
        identity,
    ];
    if eap != "pwd" {
        args.extend(["802-1x.phase2-auth", phase2]);
    }
    if req.hidden.unwrap_or(false) {
        args.extend(["802-11-wireless.hidden", "yes"]);
    }
    let anon = req
        .anonymous_identity
        .as_deref()
        .map(str::trim)
        .unwrap_or("");
    if !anon.is_empty() {
        args.extend(["802-1x.anonymous-identity", anon]);
    }
    let domain = req.domain_suffix.as_deref().map(str::trim).unwrap_or("");
    if !domain.is_empty() {
        args.extend(["802-1x.domain-suffix-match", domain]);
    }
    let ca_cert = req.ca_cert.as_deref().map(str::trim).unwrap_or("");
    if !ca_cert.is_empty() {
        args.extend(["802-1x.ca-cert", ca_cert]);
    }
    args.push("802-1x.password");

    let stdin = format!("{}\n", req.password);
    match run_nmcli_stdin(&args, Some(&stdin), T_MODIFY) {
        Ok(out) if out.success => {}
        Ok(out) => {
            delete_created(&new_uuid);
            return action(
                false,
                ssid,
                out.error_line("Failed to create Enterprise profile"),
            );
        }
        Err(e) => {
            delete_created(&new_uuid);
            return action(false, ssid, e.to_string());
        }
    }

    match run_nmcli(&["connection", "up", "uuid", &new_uuid], T_CONNECT) {
        Ok(out) if out.success => {
            if let Some(old) = old_uuid.filter(|u| *u != new_uuid) {
                delete_created(&old);
            }
            action(true, ssid, format!("Connected to {ssid}"))
        }
        Ok(out) => {
            // Remove only the profile created by this call; the old one stays.
            delete_created(&new_uuid);
            action(false, ssid, out.error_line("Enterprise authentication failed"))
        }
        Err(e) => {
            delete_created(&new_uuid);
            action(false, ssid, e.to_string())
        }
    }
}

/// Connect to a hidden Wi-Fi network (open or WPA-PSK).
pub fn connect_hidden(ssid: &str, password: Option<&str>) -> WifiActionResult {
    let ssid = ssid.trim();
    if ssid.is_empty() {
        return action(false, "", "SSID is required");
    }

    if ssid.starts_with('-') {
        return action(false, ssid, "SSID must not start with '-' for hidden connect");
    }

    let pw = password.map(str::trim).unwrap_or("");
    if pw.contains(['\n', '\r']) {
        return action(false, ssid, "Password must not contain line breaks");
    }
    // With a password, `--ask` makes nmcli read it from stdin instead of argv.
    let mut args = Vec::new();
    if !pw.is_empty() {
        args.push("--ask");
    }
    args.extend(["device", "wifi", "connect", ssid, "hidden", "yes"]);
    let stdin = (!pw.is_empty()).then(|| format!("{pw}\n"));

    match run_nmcli_stdin(&args, stdin.as_deref(), T_CONNECT) {
        Ok(out) if out.success => action(true, ssid, format!("Connected to {ssid}")),
        Ok(out) => action(
            false,
            ssid,
            out.error_line("Failed to connect to hidden network"),
        ),
        Err(e) => action(false, ssid, e.to_string()),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn splits_nmcli_escaped_colons() {
        let parts = split_nmcli_escaped(r"My\:WiFi:1111-2222:802-11-wireless");
        assert_eq!(parts, vec!["My:WiFi", "1111-2222", "802-11-wireless"]);
    }

    #[test]
    fn parses_saved_enterprise_profile() {
        let raw = "\
connection.id:eduroam
connection.uuid:aaaa-bbbb-cccc
connection.autoconnect:yes
connection.metered:no (guessed)
802-11-wireless.ssid:eduroam
802-11-wireless.cloned-mac-address:random
802-11-wireless-security.key-mgmt:wpa-eap
802-1x.eap:peap
802-1x.identity:student@university.example
ipv4.method:auto
ipv4.dns:1.1.1.1,9.9.9.9
IP4.ADDRESS[1]:10.20.30.40/24
IP4.GATEWAY:10.20.30.1
";
        let p = parse_profile_output(raw);
        assert!(p.found);
        assert_eq!(p.name, "eduroam");
        assert_eq!(p.uuid, "aaaa-bbbb-cccc");
        assert!(p.autoconnect);
        assert_eq!(p.metered, "no");
        assert_eq!(p.mac_mode, "random");
        assert_eq!(p.security, "wpa-eap");
        assert_eq!(p.eap_method, "peap");
        assert_eq!(p.eap_identity, "student@university.example");
        assert_eq!(p.ipv4_dns, "1.1.1.1,9.9.9.9");
        assert_eq!(p.ipv4_address, "10.20.30.40/24");
        assert_eq!(p.ipv4_gateway, "10.20.30.1");
    }

    #[test]
    fn unescapes_colons_and_backslashes() {
        assert_eq!(unescape_nmcli(r"a\:b\\c\x"), r"a:b\c\x");
    }

    #[test]
    fn profile_parse_roundtrips_escaped_values() {
        let raw = "\
connection.id:Cafe\\: Free
802-11-wireless.ssid:Cafe\\: Free
802-11-wireless.cloned-mac-address:AA\\:BB\\:CC\\:DD\\:EE\\:FF
connection.uuid:u-1
";
        let p = parse_profile_output(raw);
        assert_eq!(p.name, "Cafe: Free");
        assert_eq!(p.ssid, "Cafe: Free");
        assert_eq!(p.mac_mode, "aa:bb:cc:dd:ee:ff");
    }

    // The stub binary is selected through a process-global env var.
    static ENV_LOCK: std::sync::Mutex<()> = std::sync::Mutex::new(());

    /// Install a fake nmcli that logs argv and stdin. `up_fails` makes
    /// `connection up` fail. Returns (guard, tempdir, log path, stdin path).
    fn install_stub(
        up_fails: bool,
    ) -> (std::sync::MutexGuard<'static, ()>, tempfile::TempDir, PathBuf, PathBuf) {
        use std::os::unix::fs::PermissionsExt;
        let guard = ENV_LOCK.lock().unwrap_or_else(|e| e.into_inner());
        let dir = tempfile::tempdir().unwrap();
        let log = dir.path().join("argv.log");
        let stdin_log = dir.path().join("stdin.log");
        let script = format!(
            r#"#!/bin/sh
echo "$*" >> {log}
case "$*" in
  *"--ask"*) cat >> {stdin} ;;
esac
case "$*" in
  *"NAME,UUID,TYPE"*)
    printf 'Home:11111111-aaaa:802-11-wireless\nvpn0:22222222-bbbb:vpn\nOld:33333333-cccc:802-11-wireless\n' ;;
  *"connection up"*) {up} ;;
esac
exit 0
"#,
            log = log.display(),
            stdin = stdin_log.display(),
            up = if up_fails { "echo auth failed >&2; exit 4" } else { "true" },
        );
        let path = dir.path().join("nmcli");
        std::fs::write(&path, script).unwrap();
        std::fs::set_permissions(&path, std::fs::Permissions::from_mode(0o755)).unwrap();
        // SAFETY: serialized by ENV_LOCK; only these tests touch the variable.
        unsafe { std::env::set_var("LOMO_NMCLI_BIN", &path) };
        (guard, dir, log, stdin_log)
    }

    fn enterprise_req(ssid: &str) -> EnterpriseConnectReq {
        EnterpriseConnectReq {
            ssid: ssid.to_string(),
            identity: "user@uni.it".to_string(),
            password: "s3cr3t-pw".to_string(),
            eap: None,
            phase2: None,
            anonymous_identity: None,
            domain_suffix: None,
            ca_cert: None,
            hidden: None,
        }
    }

    #[test]
    fn enterprise_secret_goes_through_stdin_not_argv() {
        let (_g, _d, log, stdin_log) = install_stub(false);
        let res = connect_enterprise(&enterprise_req("Old"));
        assert!(res.ok, "{}", res.message);
        let argv = std::fs::read_to_string(&log).unwrap();
        assert!(!argv.contains("s3cr3t-pw"), "secret leaked to argv: {argv}");
        assert!(std::fs::read_to_string(&stdin_log).unwrap().contains("s3cr3t-pw"));
        // Old profile removed by UUID only after the new one came up.
        let up = argv.find("connection up uuid").expect("up called");
        let del = argv.find("connection delete uuid 33333333-cccc").expect("old deleted");
        assert!(up < del);
    }

    #[test]
    fn enterprise_failure_keeps_old_profile_and_deletes_only_new() {
        let (_g, _d, log, _s) = install_stub(true);
        let res = connect_enterprise(&enterprise_req("Old"));
        assert!(!res.ok);
        assert_eq!(res.message, "auth failed");
        let argv = std::fs::read_to_string(&log).unwrap();
        assert!(!argv.contains("delete uuid 33333333-cccc"));
        assert_eq!(argv.matches("connection delete uuid").count(), 1);
        assert!(!argv.contains("connection delete Old"));
    }

    #[test]
    fn hidden_password_goes_through_stdin() {
        let (_g, _d, log, stdin_log) = install_stub(false);
        let res = connect_hidden("Secret Net", Some("hunter2hunter2"));
        assert!(res.ok, "{}", res.message);
        assert!(!std::fs::read_to_string(&log).unwrap().contains("hunter2"));
        assert!(std::fs::read_to_string(&stdin_log).unwrap().contains("hunter2hunter2"));
        assert!(!connect_hidden("-evil", None).ok);
    }

    #[test]
    fn forget_refuses_unmatched_and_non_wifi_targets() {
        let (_g, _d, log, _s) = install_stub(false);
        for target in ["vpn0", "22222222-bbbb", "--help", "nonexistent"] {
            let res = profile_forget(target);
            assert!(!res.ok, "{target} must be refused");
        }
        assert!(!std::fs::read_to_string(&log).unwrap().contains("delete"));
        let res = profile_forget("Home");
        assert!(res.ok);
        assert!(
            std::fs::read_to_string(&log)
                .unwrap()
                .contains("connection delete uuid 11111111-aaaa")
        );
    }

    #[test]
    fn run_command_times_out_and_kills_child() {
        let started = Instant::now();
        let err = run_command(Path::new("sleep"), &["30"], None, Duration::from_millis(200))
            .unwrap_err();
        assert_eq!(err.kind(), io::ErrorKind::TimedOut);
        assert!(started.elapsed() < Duration::from_secs(5));
    }
}
