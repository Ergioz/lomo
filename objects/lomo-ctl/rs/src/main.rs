// The Zed theme family nests one deeply nested `json!` literal.
#![recursion_limit = "512"]

mod apply;
mod brightness;
mod calendar;
mod civil;
mod cli;
mod daemon;
mod disk_index;
mod fsutil;
mod gate;
mod http;
mod import;
mod launcher;
mod lock;
mod matugen;
mod metrics;
mod network;
mod notch;
mod palette;
mod paths;
mod places;
mod proc_util;
mod services;
mod sysstats;
mod targets;
mod vpn;
mod weather;
mod wellbeing;
mod wifi;
mod window;

use anyhow::Result;
use clap::Parser;

use cli::{Cli, Command, ThemeCommand};

fn main() -> Result<()> {
    let cli = Cli::parse();
    match cli.command {
        Command::Theme(ThemeCommand::Import(args)) => import::run(args),
        Command::Theme(ThemeCommand::Apply(args)) => apply::run(args),
        Command::Theme(ThemeCommand::List(args)) => apply::run_list(args),
        Command::Theme(ThemeCommand::Switcher) => apply::run_switcher(),
        Command::Daemon(args) => daemon::run(args),
        Command::Brightness(args) => brightness::run(args),
        Command::Launcher(args) => launcher::run(args),
        Command::Vpn(args) => vpn::run(args),
        Command::Notch(args) => notch::run(args),
        Command::Lock => lock::run(),
        Command::Window(command) => window::run(command),
    }
}
