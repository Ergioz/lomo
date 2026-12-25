//! VPN and Wi-Fi request handlers. Every handler runs off the client's
//! reader thread because the underlying CLIs (`nordvpn`, `nmcli`) are slow.

use serde::Serialize;

use super::Ctx;
use crate::vpn::{self, VpnLocationItem};
use crate::wifi::{self, EnterpriseConnectReq};

/// `vpnCountries` / `vpnCities` / `vpnGroups` reply body.
#[derive(Serialize)]
struct VpnListBody {
    #[serde(skip_serializing_if = "Option::is_none")]
    country: Option<String>,
    items: Vec<VpnLocationItem>,
}

pub(super) fn vpn_status(ctx: &Ctx) {
    ctx.spawn(|ctx| ctx.send("vpnStatus", &vpn::query_status()));
}

pub(super) fn vpn_toggle(ctx: &Ctx, target: Option<String>) {
    ctx.spawn(move |ctx| {
        let status = vpn::toggle(target.as_deref()).unwrap_or_else(|e| {
            eprintln!("lomo-ctl daemon: vpn toggle failed: {e}");
            let mut st = vpn::query_status();
            if st.error.is_empty() {
                st.error = e.to_string();
            }
            st
        });
        ctx.send("vpnStatus", &status);
    });
}

pub(super) fn vpn_connect(ctx: &Ctx, target: Option<String>) {
    ctx.spawn(move |ctx| {
        let status = vpn::connect(target.as_deref()).unwrap_or_else(|e| {
            eprintln!("lomo-ctl daemon: vpn connect failed: {e}");
            let mut st = vpn::query_status();
            if st.error.is_empty() {
                st.error = e.to_string();
            }
            st
        });
        ctx.send("vpnStatus", &status);
    });
}

pub(super) fn vpn_countries(ctx: &Ctx) {
    ctx.spawn(|ctx| {
        let items = vpn::list_countries();
        ctx.send("vpnCountries", &VpnListBody { country: None, items });
    });
}

pub(super) fn vpn_cities(ctx: &Ctx, country: String) {
    ctx.spawn(move |ctx| {
        let items = vpn::list_cities(&country);
        ctx.send(
            "vpnCities",
            &VpnListBody {
                country: Some(country),
                items,
            },
        );
    });
}

pub(super) fn vpn_groups(ctx: &Ctx) {
    ctx.spawn(|ctx| {
        let items = vpn::list_groups();
        ctx.send("vpnGroups", &VpnListBody { country: None, items });
    });
}

pub(super) fn vpn_settings(ctx: &Ctx) {
    ctx.spawn(|ctx| ctx.send("vpnSettings", &vpn::query_settings()));
}

pub(super) fn vpn_set(ctx: &Ctx, key: String, value: String) {
    ctx.spawn(move |ctx| {
        let settings = vpn::set_setting(&key, &value).unwrap_or_else(|e| {
            eprintln!("lomo-ctl daemon: vpn set {key}={value} failed: {e}");
            let mut s = vpn::query_settings();
            if s.error.is_empty() {
                s.error = e.to_string();
            }
            s
        });
        ctx.send("vpnSettings", &settings);
    });
}

pub(super) fn vpn_account(ctx: &Ctx) {
    ctx.spawn(|ctx| ctx.send("vpnAccount", &vpn::query_account()));
}

pub(super) fn vpn_login(ctx: &Ctx) {
    ctx.spawn(|ctx| ctx.send("vpnAccount", &vpn::login()));
}

pub(super) fn vpn_logout(ctx: &Ctx) {
    ctx.spawn(|ctx| {
        let acct = vpn::logout().unwrap_or_else(|e| {
            eprintln!("lomo-ctl daemon: vpn logout failed: {e}");
            let mut a = vpn::query_account();
            if a.error.is_empty() {
                a.error = e.to_string();
            }
            a
        });
        ctx.send("vpnAccount", &acct);
    });
}

pub(super) fn wifi_profile_get(ctx: &Ctx, ssid: String) {
    ctx.spawn(move |ctx| ctx.send("wifiProfile", &wifi::profile_get(&ssid)));
}

pub(super) fn wifi_profile_set(ctx: &Ctx, id: String, field: String, value: String) {
    ctx.spawn(move |ctx| {
        let profile = wifi::profile_set(&id, &field, &value).unwrap_or_else(|e| {
            let mut p = wifi::profile_get(&id);
            p.error = e.to_string();
            p
        });
        ctx.send("wifiProfile", &profile);
    });
}

pub(super) fn wifi_forget(ctx: &Ctx, id: String) {
    ctx.spawn(move |ctx| ctx.send("wifiActionResult", &wifi::profile_forget(&id)));
}

pub(super) fn wifi_connect_enterprise(ctx: &Ctx, req: EnterpriseConnectReq) {
    ctx.spawn(move |ctx| ctx.send("wifiActionResult", &wifi::connect_enterprise(&req)));
}

pub(super) fn wifi_connect_hidden(ctx: &Ctx, ssid: String, password: Option<String>) {
    ctx.spawn(move |ctx| {
        ctx.send(
            "wifiActionResult",
            &wifi::connect_hidden(&ssid, password.as_deref()),
        )
    });
}
