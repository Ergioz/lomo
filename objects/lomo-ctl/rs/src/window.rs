//! `lomo-ctl window maximize`: the Super+F binding for every kind of window.
//!
//! Niri's `maximize-column` only knows columns of the scrolling layout; a floating window has
//! none, so the key did nothing there. This asks Niri what is focused and sends the matching
//! action: the column for a tiled window, the width for a floating one (the window band's
//! resize line does the same with its click).

use anyhow::{bail, Context, Result};
use clap::Subcommand;
use niri_ipc::socket::Socket;
use niri_ipc::{Action, Request, Response, SizeChange};

#[derive(Subcommand)]
pub enum WindowCommand {
    /// Maximize the focused window: its column when tiled; for a floating window,
    /// toggle between full width and half width.
    Maximize,
}

pub fn run(command: WindowCommand) -> Result<()> {
    match command {
        WindowCommand::Maximize => maximize(),
    }
}

/// One request on its own short-lived connection.
fn ask(request: Request) -> Result<Response> {
    let mut niri = Socket::connect().context("failed to connect to the Niri IPC socket ($NIRI_SOCKET)")?;
    match niri.send(request) {
        Ok(Ok(response)) => Ok(response),
        Ok(Err(message)) => bail!("niri rejected the request: {message}"),
        Err(e) => Err(e).context("failed to talk to niri"),
    }
}

/// Width, in percent of the working area, a floating window of `tile_w` goes to: back to
/// half when it already spans the output, otherwise out to the full width.
fn floating_width_target(tile_w: f64, output_w: f64) -> f64 {
    if tile_w >= output_w - 8.0 { 50.0 } else { 100.0 }
}

fn maximize() -> Result<()> {
    let Response::FocusedWindow(Some(window)) = ask(Request::FocusedWindow)? else {
        return Ok(()); // nothing focused: nothing to maximize
    };
    let action = if window.is_floating {
        let Response::FocusedOutput(Some(output)) = ask(Request::FocusedOutput)? else {
            bail!("niri reports no focused output");
        };
        let output_w = output.logical.map_or(f64::MAX, |l| f64::from(l.width));
        Action::SetWindowWidth {
            id: Some(window.id),
            change: SizeChange::SetProportion(floating_width_target(window.layout.tile_size.0, output_w)),
        }
    } else {
        Action::MaximizeColumn {}
    };
    ask(Request::Action(action)).map(|_| ())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_half_width_window_goes_to_full_and_a_full_one_back_to_half() {
        assert_eq!(floating_width_target(768.0, 1536.0), 100.0);
        assert_eq!(floating_width_target(1536.0, 1536.0), 50.0);
        assert_eq!(floating_width_target(1530.0, 1536.0), 50.0, "within a few pixels counts as full");
    }

    #[test]
    fn an_odd_width_goes_to_full() {
        assert_eq!(floating_width_target(1000.0, 1536.0), 100.0);
    }
}
