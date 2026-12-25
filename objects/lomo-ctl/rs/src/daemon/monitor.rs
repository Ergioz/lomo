//! Monitor tab request handlers: system telemetry, process and service
//! drill-downs, plus the (allowlisted) process-kill and service actions.

use serde::Serialize;

use super::Ctx;
use crate::sysstats::{self, MonitorDetailRequest, MonitorMetric};

/// `killProcessResult` reply body.
#[derive(Serialize)]
struct KillResultBody {
    pid: u32,
    ok: bool,
    error: String,
}

pub(super) fn system_stats(ctx: &Ctx) {
    ctx.spawn(|ctx| ctx.send("systemStats", &sysstats::collect()));
}

pub(super) fn monitor_detail(
    ctx: &Ctx,
    metric: MonitorMetric,
    grouped: Option<bool>,
    path: Option<String>,
    force_refresh: Option<bool>,
) {
    let req = MonitorDetailRequest {
        metric,
        grouped: grouped.unwrap_or(true),
        path,
        force_refresh: force_refresh.unwrap_or(false),
    };
    ctx.spawn(move |ctx| {
        let detail = ctx.shared.monitor.collect_detail(&req);
        ctx.send("monitorDetail", &detail);
    });
}

pub(super) fn network_detail(ctx: &Ctx, ping: bool) {
    ctx.spawn(move |ctx| ctx.send("networkDetail", &sysstats::collect_network_detail(ping)));
}

pub(super) fn services_detail(ctx: &Ctx) {
    ctx.spawn(|ctx| ctx.send("servicesDetail", &sysstats::collect_services_detail()));
}

/// Run a curated-unit action, then reply with the refreshed services list
/// carrying `actionOk` / `actionError` so the client sees the outcome.
pub(super) fn service_action(ctx: &Ctx, unit: String, scope: String, action: String) {
    ctx.spawn(move |ctx| {
        let outcome = sysstats::run_service_action(&unit, &scope, &action);
        if let Err(e) = &outcome {
            eprintln!("lomo-ctl daemon: service action {action} {unit} refused or failed: {e}");
        }
        let mut detail = sysstats::collect_services_detail();
        detail.action_ok = Some(outcome.is_ok());
        detail.action_error = outcome.err();
        ctx.send("servicesDetail", &detail);
    });
}

/// SIGTERM a process the client just saw in a listing; reply with the result.
pub(super) fn kill_process(ctx: &Ctx, pid: u32) {
    ctx.spawn(move |ctx| {
        let outcome = ctx.shared.monitor.kill_process(pid);
        if let Err(e) = &outcome {
            eprintln!("lomo-ctl daemon: kill of pid {pid} refused or failed: {e}");
        }
        ctx.send(
            "killProcessResult",
            &KillResultBody {
                pid,
                ok: outcome.is_ok(),
                error: outcome.err().unwrap_or_default(),
            },
        );
    });
}
