//! `lomo-ctl vpn`: thin NordVPN CLI wrapper (`status`, `connect`, `disconnect`,
//! `toggle`) that normalizes `nordvpn`'s spinner/ANSI output into a stable
//! camelCase JSON payload for `lomo-shell` and scripts.

use std::io::ErrorKind;
use std::path::PathBuf;
use std::time::Duration;

use anyhow::{Context, Result, bail};
use clap::{Args, Subcommand};
use serde::Serialize;

use crate::wifi::{CmdOutput, run_command};

/// Timeout for read-only `nordvpn` queries and quick setting changes.
const T_QUERY: Duration = Duration::from_secs(10);
/// Timeout for `nordvpn connect`, which waits for the tunnel to come up.
const T_CONNECT: Duration = Duration::from_secs(45);

#[derive(Args)]
pub struct VpnArgs {
    #[command(subcommand)]
    pub command: VpnCommand,
}

#[derive(Subcommand)]
pub enum VpnCommand {
    /// Print current NordVPN status as one compact JSON object.
    Status,
    /// Connect NordVPN (optionally to a country, city, or server) and print status JSON.
    Connect {
        /// Optional NordVPN target (e.g. "Italy", "Milan", "it123").
        target: Option<String>,
    },
    /// Disconnect NordVPN and print status JSON.
    Disconnect,
    /// Toggle NordVPN (disconnect when connected/connecting, otherwise connect) and print status JSON.
    Toggle {
        /// Optional NordVPN target used when connecting.
        target: Option<String>,
    },
}

/// One selectable NordVPN country, city, or specialty group.
#[derive(Clone, Debug, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct VpnLocationItem {
    pub label: String,
    pub target: String,
}

/// Structured NordVPN account / login state from `nordvpn account` or `nordvpn login`.
#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct VpnAccount {
    pub available: bool,
    pub logged_in: bool,
    pub email: String,
    pub service: String,
    pub login_url: String,
    pub message: String,
    pub error: String,
}

impl VpnAccount {
    fn unavailable(message: impl Into<String>) -> Self {
        VpnAccount {
            available: false,
            error: message.into(),
            ..Default::default()
        }
    }
}

/// Structured NordVPN settings parsed from `nordvpn settings`.
#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct VpnSettings {
    pub available: bool,
    pub technology: String,
    pub protocol: String,
    pub kill_switch: bool,
    pub auto_connect: bool,
    pub lan_discovery: bool,
    pub threat_protection_lite: bool,
    pub meshnet: bool,
    pub error: String,
}

impl VpnSettings {
    fn unavailable(message: impl Into<String>) -> Self {
        VpnSettings {
            available: false,
            error: message.into(),
            ..Default::default()
        }
    }
}

/// Structured NordVPN state, flattened into QML-safe camelCase keys.
#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct VpnStatus {
    pub available: bool,
    pub connected: bool,
    pub status: String,
    pub server: String,
    pub country: String,
    pub city: String,
    pub ip: String,
    pub technology: String,
    pub error: String,
}

impl VpnStatus {
    fn unavailable(message: impl Into<String>) -> Self {
        VpnStatus {
            available: false,
            connected: false,
            status: "Unavailable".to_string(),
            error: message.into(),
            ..Default::default()
        }
    }
}

/// Resolve the `nordvpn` binary: `LOMO_NORDVPN_BIN` override (for tests),
/// otherwise `nordvpn` from `$PATH`.
fn nordvpn_bin() -> PathBuf {
    std::env::var_os("LOMO_NORDVPN_BIN")
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("nordvpn"))
}

/// Strip ANSI CSI escape sequences (`ESC [ ... <final-byte>`) from terminal
/// output so field parsing is immune to colorized CLI output.
fn strip_ansi(input: &str) -> String {
    let mut out = String::with_capacity(input.len());
    let mut chars = input.chars().peekable();
    while let Some(c) = chars.next() {
        if c == '\x1b' && chars.peek() == Some(&'[') {
            chars.next();
            for next in chars.by_ref() {
                if ('@'..='~').contains(&next) {
                    break;
                }
            }
        } else {
            out.push(c);
        }
    }
    out
}

/// Clean one line of `nordvpn` output: resolve carriage-return spinner
/// overwrites (`\r-\r  \rStatus: Disconnected`) by taking the last non-empty
/// `\r`-delimited segment, then trim whitespace.
fn clean_line(line: &str) -> String {
    let stripped = strip_ansi(line);
    stripped
        .rsplit('\r')
        .map(str::trim)
        .find(|seg| !seg.is_empty())
        .unwrap_or("")
        .to_string()
}

/// Parse `nordvpn status` stdout/stderr into a [`VpnStatus`].
/// Pure function so every real and error output shape is unit-tested.
pub fn parse_status_output(stdout: &str, stderr: &str, success: bool) -> VpnStatus {
    let mut status = VpnStatus {
        available: true,
        ..Default::default()
    };
    let mut found_status_line = false;

    for raw_line in stdout.lines() {
        let line = clean_line(raw_line);
        if line.is_empty() {
            continue;
        }
        if let Some((key, value)) = line.split_once(':') {
            let key = key.trim().to_ascii_lowercase();
            let value = value.trim();
            match key.as_str() {
                "status" => {
                    found_status_line = true;
                    status.status = value.to_string();
                    status.connected = value.eq_ignore_ascii_case("connected");
                }
                "server" | "hostname" | "current server" => {
                    status.server = value.to_string();
                }
                "country" => {
                    status.country = value.to_string();
                }
                "city" => {
                    status.city = value.to_string();
                }
                "ip" | "server ip" => {
                    status.ip = value.to_string();
                }
                "current technology" | "technology" => {
                    status.technology = value.to_string();
                }
                _ => {}
            }
        }
    }

    if found_status_line {
        return status;
    }

    // No `Status:` line: extract the first meaningful diagnostic line from
    // stderr or stdout (e.g. "Whoops! Cannot reach System Daemon.").
    let combined = [stderr, stdout]
        .into_iter()
        .flat_map(|text| text.lines())
        .map(clean_line)
        .find(|l| !l.is_empty())
        .unwrap_or_else(|| {
            if success {
                "unexpected empty output from nordvpn status".to_string()
            } else {
                "nordvpn status failed".to_string()
            }
        });

    VpnStatus::unavailable(combined)
}

/// Query current NordVPN status by running `nordvpn status`. Never returns Err
/// for missing binary or daemon-down states: those are encoded in `VpnStatus`
/// (`available: false`, `error: ...`) so the shell can render a clean state.
pub fn query_status() -> VpnStatus {
    match run_nordvpn(&["status"], T_QUERY) {
        Ok(out) => parse_status_output(&out.stdout, &out.stderr, out.success),
        Err(e) if e.kind() == ErrorKind::NotFound => {
            VpnStatus::unavailable("nordvpn binary not found")
        }
        Err(e) => VpnStatus::unavailable(format!("failed to execute nordvpn: {e}")),
    }
}

/// Run the NordVPN CLI with a timeout (child is killed when it expires).
fn run_nordvpn(args: &[&str], timeout: Duration) -> std::io::Result<CmdOutput> {
    run_command(&nordvpn_bin(), args, None, timeout)
}

/// Validate a client-supplied positional argument before it reaches
/// `nordvpn`: non-empty, `[A-Za-z0-9_-]` only (the same alphabet
/// `parse_list_output` accepts for countries, cities and groups), and never
/// starting with `-`, so it cannot be parsed as a flag. Returns the trimmed value.
fn validate_arg<'a>(what: &str, raw: &'a str) -> Result<&'a str> {
    let v = raw.trim();
    if v.is_empty() {
        bail!("empty {what}");
    }
    if v.starts_with('-') {
        bail!("invalid {what}: must not start with '-'");
    }
    if !v
        .chars()
        .all(|c| c.is_ascii_alphanumeric() || c == '_' || c == '-')
    {
        bail!("invalid {what}: only letters, digits, '_' and '-' are allowed");
    }
    Ok(v)
}

fn run_action(args: &[&str], timeout: Duration) -> Result<()> {
    let bin = nordvpn_bin();
    let output = run_nordvpn(args, timeout)
        .with_context(|| format!("failed to execute {}", bin.display()))?;
    if !output.success {
        let detail = [output.stderr.as_str(), output.stdout.as_str()]
            .into_iter()
            .flat_map(|text| text.lines())
            .map(clean_line)
            .find(|l| !l.is_empty())
            .unwrap_or_else(|| "non-zero exit".to_string());
        bail!("nordvpn {} failed: {detail}", args.join(" "));
    }
    Ok(())
}

/// Connect NordVPN (optionally to `target`) and return the updated status.
/// `target` must be a plain country/city/group/server token.
pub fn connect(target: Option<&str>) -> Result<VpnStatus> {
    match target.map(str::trim).filter(|t| !t.is_empty()) {
        Some(t) => {
            let t = validate_arg("connect target", t)?;
            run_action(&["connect", t], T_CONNECT)?
        }
        None => run_action(&["connect"], T_CONNECT)?,
    }
    Ok(query_status())
}

/// Disconnect NordVPN and return the updated status.
pub fn disconnect() -> Result<VpnStatus> {
    run_action(&["disconnect"], T_QUERY)?;
    Ok(query_status())
}

/// Parse `nordvpn countries`, `nordvpn cities <country>`, or `nordvpn groups`
/// stdout into sorted, deduplicated [`VpnLocationItem`] entries.
/// Handles both comma-separated and multi-column whitespace/tab output.
pub fn parse_list_output(stdout: &str) -> Vec<VpnLocationItem> {
    let mut targets: Vec<String> = Vec::new();
    for raw_line in stdout.lines() {
        let line = clean_line(raw_line);
        if line.is_empty() {
            continue;
        }
        // Skip informational headers/notices if any (e.g. "A new version...")
        if line.contains(':') || line.starts_with("Whoops") || line.starts_with("A new version") {
            continue;
        }
        for token in line.split(|c: char| c == ',' || c.is_whitespace()) {
            let trimmed = token.trim();
            if trimmed.is_empty() {
                continue;
            }
            // Targets are ASCII letters, digits, underscores, or hyphens.
            if !trimmed
                .chars()
                .all(|c| c.is_ascii_alphanumeric() || c == '_' || c == '-')
            {
                continue;
            }
            if !targets.iter().any(|existing| existing == trimmed) {
                targets.push(trimmed.to_string());
            }
        }
    }
    targets.sort_by_key(|t| t.to_ascii_lowercase());
    targets
        .into_iter()
        .map(|target| VpnLocationItem {
            label: target.replace('_', " "),
            target,
        })
        .collect()
}

fn parse_enabled_flag(value: &str) -> bool {
    matches!(
        value.trim().to_ascii_lowercase().as_str(),
        "enabled" | "on" | "true" | "1"
    )
}

/// Parse `nordvpn settings` stdout/stderr into [`VpnSettings`].
pub fn parse_settings_output(stdout: &str, stderr: &str, success: bool) -> VpnSettings {
    let mut settings = VpnSettings {
        available: true,
        ..Default::default()
    };
    let mut found_any = false;

    for raw_line in stdout.lines() {
        let line = clean_line(raw_line);
        if line.is_empty() {
            continue;
        }
        if let Some((key, value)) = line.split_once(':') {
            let key = key.trim().to_ascii_lowercase();
            let value = value.trim();
            match key.as_str() {
                "technology" => {
                    found_any = true;
                    settings.technology = value.to_string();
                }
                "protocol" => {
                    found_any = true;
                    settings.protocol = value.to_string();
                }
                "kill switch" => {
                    found_any = true;
                    settings.kill_switch = parse_enabled_flag(value);
                }
                "auto-connect" | "autoconnect" => {
                    found_any = true;
                    settings.auto_connect = parse_enabled_flag(value);
                }
                "lan discovery" => {
                    found_any = true;
                    settings.lan_discovery = parse_enabled_flag(value);
                }
                "threat protection lite" | "real-time protection" | "cybersec" => {
                    found_any = true;
                    settings.threat_protection_lite = parse_enabled_flag(value);
                }
                "meshnet" => {
                    found_any = true;
                    settings.meshnet = parse_enabled_flag(value);
                }
                _ => {}
            }
        }
    }

    if found_any {
        return settings;
    }

    let detail = [stderr, stdout]
        .into_iter()
        .flat_map(|text| text.lines())
        .map(clean_line)
        .find(|l| !l.is_empty())
        .unwrap_or_else(|| {
            if success {
                "unexpected empty output from nordvpn settings".to_string()
            } else {
                "nordvpn settings failed".to_string()
            }
        });
    VpnSettings::unavailable(detail)
}

fn query_list(args: &[&str]) -> Vec<VpnLocationItem> {
    match run_nordvpn(args, T_QUERY) {
        Ok(out) if out.success => parse_list_output(&out.stdout),
        _ => Vec::new(),
    }
}

/// List all NordVPN countries (`nordvpn countries`).
pub fn list_countries() -> Vec<VpnLocationItem> {
    query_list(&["countries"])
}

/// List cities for a given NordVPN country (`nordvpn cities <country>`).
/// Returns an error for an empty or flag-like/invalid `country`.
pub fn try_list_cities(country: &str) -> Result<Vec<VpnLocationItem>> {
    let country = validate_arg("country", country)?;
    Ok(query_list(&["cities", country]))
}

/// Infallible wrapper over [`try_list_cities`]: invalid input yields no items.
pub fn list_cities(country: &str) -> Vec<VpnLocationItem> {
    try_list_cities(country).unwrap_or_default()
}

/// List NordVPN specialty server groups (`nordvpn groups`).
pub fn list_groups() -> Vec<VpnLocationItem> {
    query_list(&["groups"])
}

/// Query current NordVPN settings (`nordvpn settings`).
pub fn query_settings() -> VpnSettings {
    match run_nordvpn(&["settings"], T_QUERY) {
        Ok(out) => parse_settings_output(&out.stdout, &out.stderr, out.success),
        Err(e) if e.kind() == ErrorKind::NotFound => {
            VpnSettings::unavailable("nordvpn binary not found")
        }
        Err(e) => VpnSettings::unavailable(format!("failed to execute nordvpn: {e}")),
    }
}

/// Update one allowlisted NordVPN setting (`nordvpn set <key> <value>`) and
/// return the refreshed [`VpnSettings`].
/// Maps both legacy and NordVPN 6.0.2 keys to valid CLI subcommands.
pub fn set_setting(key: &str, value: &str) -> Result<VpnSettings> {
    let cli_key = match key.trim().to_ascii_lowercase().as_str() {
        "killswitch" | "kill_switch" | "kill-switch" => "killswitch",
        "autoconnect" | "auto_connect" | "auto-connect" => "autoconnect",
        "landiscovery" | "lan_discovery" | "lan-discovery" => "lan-discovery",
        "protection"
        | "protect"
        | "threatprotectionlite"
        | "threat_protection_lite"
        | "threat-protection-lite" => "protection",
        "meshnet" => "meshnet",
        "technology" | "protocol" => "protocol",
        other => bail!("unsupported nordvpn setting key: {other}"),
    };
    let val = validate_arg("setting value", value)?;
    run_action(&["set", cli_key, val], T_QUERY)?;
    Ok(query_settings())
}

/// Extract the first `http://` or `https://` URL token from CLI output.
fn extract_url(text: &str) -> Option<String> {
    for line in text.lines() {
        let cleaned = clean_line(line);
        for tok in cleaned.split_whitespace() {
            if tok.starts_with("https://") || tok.starts_with("http://") {
                return Some(tok.trim_end_matches(['.', ',', ')']).to_string());
            }
        }
    }
    None
}

/// Parse `nordvpn account` stdout/stderr into [`VpnAccount`].
pub fn parse_account_output(stdout: &str, stderr: &str, success: bool) -> VpnAccount {
    let mut acct = VpnAccount {
        available: true,
        ..Default::default()
    };
    let mut not_logged_in = false;
    let mut found_info = false;

    for raw_line in stdout.lines().chain(stderr.lines()) {
        let line = clean_line(raw_line);
        if line.is_empty() {
            continue;
        }
        let lower = line.to_ascii_lowercase();
        if lower.contains("not logged in") {
            not_logged_in = true;
            acct.message = line;
            continue;
        }
        if let Some((key, value)) = line.split_once(':') {
            let k = key.trim().to_ascii_lowercase();
            let v = value.trim();
            match k.as_str() {
                "email address" | "email" => {
                    acct.email = v.to_string();
                    found_info = true;
                }
                "vpn service" | "service" => {
                    acct.service = v.to_string();
                    found_info = true;
                }
                _ => {}
            }
        }
    }

    if not_logged_in {
        acct.logged_in = false;
        return acct;
    }
    if found_info || success {
        acct.logged_in = found_info || !acct.email.is_empty();
        return acct;
    }

    let detail = [stderr, stdout]
        .into_iter()
        .flat_map(|t| t.lines())
        .map(clean_line)
        .find(|l| !l.is_empty())
        .unwrap_or_else(|| "nordvpn account failed".to_string());
    VpnAccount::unavailable(detail)
}

/// Query current NordVPN login/account state (`nordvpn account`).
pub fn query_account() -> VpnAccount {
    match run_nordvpn(&["account"], T_QUERY) {
        Ok(out) => parse_account_output(&out.stdout, &out.stderr, out.success),
        Err(e) if e.kind() == ErrorKind::NotFound => {
            VpnAccount::unavailable("nordvpn binary not found")
        }
        Err(e) => VpnAccount::unavailable(format!("failed to execute nordvpn: {e}")),
    }
}

/// Start NordVPN browser login (`nordvpn login`) and return the login URL if emitted.
pub fn login() -> VpnAccount {
    match run_nordvpn(&["login"], T_QUERY) {
        Ok(out) => {
            let combined = format!("{}\n{}", out.stdout, out.stderr);
            if let Some(url) = extract_url(&combined) {
                return VpnAccount {
                    available: true,
                    logged_in: false,
                    login_url: url,
                    message: "Complete sign-in in your browser".to_string(),
                    ..Default::default()
                };
            }
            let lower = combined.to_ascii_lowercase();
            if lower.contains("already logged in") {
                return query_account();
            }
            let mut acct = query_account();
            if !out.success && acct.error.is_empty() {
                acct.error = combined
                    .lines()
                    .map(clean_line)
                    .find(|l| !l.is_empty())
                    .unwrap_or_else(|| "nordvpn login failed".to_string());
            }
            acct
        }
        Err(e) if e.kind() == ErrorKind::NotFound => {
            VpnAccount::unavailable("nordvpn binary not found")
        }
        Err(e) => VpnAccount::unavailable(format!("failed to execute nordvpn: {e}")),
    }
}

/// Log out of NordVPN (`nordvpn logout`) and return the refreshed account state.
pub fn logout() -> Result<VpnAccount> {
    let _ = run_action(&["logout"], T_QUERY);
    Ok(query_account())
}

/// Toggle NordVPN: disconnect if connected or connecting, otherwise connect.
pub fn toggle(target: Option<&str>) -> Result<VpnStatus> {
    let current = query_status();
    if !current.available {
        bail!("nordvpn is unavailable: {}", current.error);
    }
    if current.connected
        || current.status.eq_ignore_ascii_case("connecting")
        || current.status.eq_ignore_ascii_case("reconnecting")
    {
        disconnect()
    } else {
        connect(target)
    }
}

pub fn run(args: VpnArgs) -> Result<()> {
    let status = match args.command {
        VpnCommand::Status => query_status(),
        VpnCommand::Connect { target } => connect(target.as_deref())?,
        VpnCommand::Disconnect => disconnect()?,
        VpnCommand::Toggle { target } => toggle(target.as_deref())?,
    };
    println!(
        "{}",
        serde_json::to_string(&status).context("failed to serialize VPN status")?
    );
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_disconnected_with_spinner_artifacts() {
        let raw = "\r-\r  \r\r-\r  \rStatus: Disconnected\n";
        let st = parse_status_output(raw, "", true);
        assert!(st.available);
        assert!(!st.connected);
        assert_eq!(st.status, "Disconnected");
        assert!(st.server.is_empty());
        assert!(st.country.is_empty());
        assert!(st.error.is_empty());
    }

    #[test]
    fn parses_connected_nordvpn_v6_output() {
        let raw = "\r-\r  \rStatus: Connected\n\
            Server: Italy #241\n\
            Hostname: it241.nordvpn.com\n\
            IP: 185.217.118.42\n\
            Country: Italy\n\
            City: Milan\n\
            Current technology: NORDLYNX\n\
            Current protocol: UDP\n";
        let st = parse_status_output(raw, "", true);
        assert!(st.available);
        assert!(st.connected);
        assert_eq!(st.status, "Connected");
        assert_eq!(st.server, "it241.nordvpn.com");
        assert_eq!(st.country, "Italy");
        assert_eq!(st.city, "Milan");
        assert_eq!(st.ip, "185.217.118.42");
        assert_eq!(st.technology, "NORDLYNX");
    }

    #[test]
    fn parses_ansi_colored_connecting_state() {
        let raw = "\x1b[32mStatus:\x1b[0m Connecting\n";
        let st = parse_status_output(raw, "", true);
        assert!(st.available);
        assert!(!st.connected);
        assert_eq!(st.status, "Connecting");
    }

    #[test]
    fn reports_unavailable_when_daemon_is_down() {
        let raw = "Whoops! Cannot reach System Daemon.\n";
        let st = parse_status_output(raw, "", false);
        assert!(!st.available);
        assert!(!st.connected);
        assert_eq!(st.status, "Unavailable");
        assert_eq!(st.error, "Whoops! Cannot reach System Daemon.");
    }

    #[test]
    fn parses_countries_and_groups_lists() {
        let raw = "\r-\r  \rUnited_States\tItaly\tSwitzerland\nGermany, Netherlands, Italy\n";
        let list = parse_list_output(raw);
        let labels: Vec<&str> = list.iter().map(|i| i.label.as_str()).collect();
        assert_eq!(
            labels,
            vec!["Germany", "Italy", "Netherlands", "Switzerland", "United States"]
        );
        assert_eq!(list[4].target, "United_States");
    }

    #[test]
    fn parses_nordvpn_settings() {
        let raw = "\r-\r  \rTechnology: NORDLYNX\n\
            Firewall: enabled\n\
            Kill Switch: enabled\n\
            Threat Protection Lite: disabled\n\
            Auto-connect: enabled\n\
            LAN Discovery: enabled\n\
            Meshnet: disabled\n";
        let s = parse_settings_output(raw, "", true);
        assert!(s.available);
        assert_eq!(s.technology, "NORDLYNX");
        assert!(s.kill_switch);
        assert!(s.auto_connect);
        assert!(s.lan_discovery);
        assert!(!s.threat_protection_lite);
        assert!(!s.meshnet);
    }

    #[test]
    fn parses_nordvpn_v6_settings_and_account() {
        let raw = "\r-\r  \rProtocol: NordLynx\n\
            Kill Switch: disabled\n\
            Real-time protection: enabled\n\
            Auto-connect: disabled\n\
            LAN Discovery: disabled\n\
            Meshnet: disabled\n";
        let s = parse_settings_output(raw, "", true);
        assert!(s.available);
        assert_eq!(s.protocol, "NordLynx");
        assert!(s.threat_protection_lite);

        let logged_out = parse_account_output("\r-\r  \rYou're not logged in.\n", "", false);
        assert!(logged_out.available);
        assert!(!logged_out.logged_in);

        let logged_in = parse_account_output(
            "Account Information:\nEmail Address: user@example.com\nVPN Service: Active (Expires on Jan 1, 2027)\n",
            "",
            true,
        );
        assert!(logged_in.available);
        assert!(logged_in.logged_in);
        assert_eq!(logged_in.email, "user@example.com");
        assert_eq!(
            extract_url("Continue in the browser: https://api.nordvpn.com/v1/users/oauth/login-redirect?attempt=abc"),
            Some("https://api.nordvpn.com/v1/users/oauth/login-redirect?attempt=abc".to_string())
        );
    }

    #[test]
    fn validate_arg_accepts_real_targets() {
        for ok in ["Italy", "United_States", "it123", "Double_VPN", " Milan ", "P2P", "nordlynx"] {
            assert!(validate_arg("x", ok).is_ok(), "{ok}");
        }
        assert_eq!(validate_arg("x", " Milan ").unwrap(), "Milan");
    }

    #[test]
    fn validate_arg_rejects_injection() {
        for bad in ["--help", "-x", "", "   ", "a b", "a;b", "a$(x)", "it\n123", "-"] {
            assert!(validate_arg("x", bad).is_err(), "{bad:?}");
        }
    }

    #[test]
    fn client_values_are_validated_before_spawning() {
        // Validation fails first, so no binary is ever executed.
        assert!(connect(Some("--help")).is_err());
        assert!(connect(Some("a;b")).is_err());
        assert!(try_list_cities("-x").is_err());
        assert!(try_list_cities("").is_err());
        assert!(list_cities("a b").is_empty());
        assert!(set_setting("technology", "--help").is_err());
        assert!(set_setting("technology", "").is_err());
    }
}
