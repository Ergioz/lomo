//! The `lomo-ctl` command line: subcommands and their arguments (clap).

use clap::{Parser, Subcommand};

use crate::apply::{ApplyArgs, ListArgs};
use crate::brightness::BrightnessArgs;
use crate::daemon::DaemonArgs;
use crate::import::ImportArgs;
use crate::launcher::LauncherArgs;
use crate::notch::NotchArgs;
use crate::vpn::VpnArgs;
use crate::window::WindowCommand;

#[derive(Parser)]
#[command(
    name = "lomo-ctl",
    version,
    about = "Headless theme engine and companion CLI for lomo-shell"
)]
pub struct Cli {
    #[command(subcommand)]
    pub command: Command,
}

#[derive(Subcommand)]
pub enum Command {
    /// Theme engine: import wallpapers into palettes, apply active themes.
    #[command(subcommand)]
    Theme(ThemeCommand),
    /// Stream typed Niri compositor state as NDJSON snapshots for lomo-shell.
    Daemon(DaemonArgs),
    /// Read and set display backlight brightness, broadcasting OSD events.
    Brightness(BrightnessArgs),
    /// Toggle the lomo-shell Launcher popout; searches run inside the daemon.
    Launcher(LauncherArgs),
    /// Query and toggle NordVPN status as structured JSON.
    Vpn(VpnArgs),
    /// Toggle or open a lomo-shell Dynamic Island notch panel (and optional tab).
    Notch(NotchArgs),
    /// Lock the session via the lomo-shell WlSessionLock trigger file.
    Lock,
    /// Act on the focused window (tiled or floating) through Niri.
    #[command(subcommand)]
    Window(WindowCommand),
}

#[derive(Subcommand)]
pub enum ThemeCommand {
    /// Import a wallpaper into a versioned, hand-editable Palette JSON via Matugen.
    Import(ImportArgs),
    /// Apply a palette and polarity as the Active Theme, rendering all Theme Targets.
    Apply(ApplyArgs),
    /// List palettes as one JSON array (id, name, wallpaper, per-polarity swatches).
    List(ListArgs),
    /// Toggle the lomo-shell Theme Switcher popout via the runtime trigger file.
    Switcher,
}
