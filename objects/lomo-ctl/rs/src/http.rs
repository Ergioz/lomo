//! Minimal HTTPS GET through `curl`, the same way the daemon shells out to
//! `nmcli` and `nordvpn`: no HTTP crate in the dependency tree, and `curl`
//! reaches the daemon through the user service `PATH` (`objects/session/nix/module.nix`).

use std::process::Command;
use std::time::Duration;

use anyhow::{anyhow, bail, Context, Result};
use serde_json::Value;

use crate::proc_util::run_with_timeout;

const TIMEOUT: Duration = Duration::from_secs(15);

/// Percent-encode a query-string value (RFC 3986 unreserved characters stay).
pub fn encode(value: &str) -> String {
    let mut out = String::with_capacity(value.len());
    for b in value.bytes() {
        if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_' | b'.' | b'~') {
            out.push(b as char);
        } else {
            out.push_str(&format!("%{b:02X}"));
        }
    }
    out
}

/// GET `url` and parse the body as JSON. Fails on connection errors, HTTP
/// errors (`--fail`) and invalid JSON, with a short human-readable cause.
pub fn get_json(url: &str) -> Result<Value> {
    let output = run_with_timeout(
        Command::new("curl").args([
            "--silent",
            "--show-error",
            "--fail",
            "--location",
            "--max-time",
            "12",
            "--user-agent",
            "lomo-ctl",
            url,
        ]),
        TIMEOUT,
    )
    .context("curl is not available or timed out")?;
    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr);
        let reason = stderr.lines().next().unwrap_or("request failed").trim();
        bail!("{}", if reason.is_empty() { "request failed" } else { reason });
    }
    serde_json::from_slice(&output.stdout).map_err(|e| anyhow!("invalid JSON reply: {e}"))
}

#[cfg(test)]
mod tests {
    use super::encode;

    #[test]
    fn encodes_reserved_and_non_ascii() {
        assert_eq!(encode("Lisbon"), "Lisbon");
        assert_eq!(encode("New York"), "New%20York");
        assert_eq!(encode("São Paulo"), "S%C3%A3o%20Paulo");
        assert_eq!(encode("a&b=c"), "a%26b%3Dc");
    }
}
