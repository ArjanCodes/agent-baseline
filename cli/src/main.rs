//! The command line: one subcommand per report.

mod coupling;
mod files;
mod git;
mod hotspots;
mod indentation;
mod without_tests;

use clap::{Parser, Subcommand};
use std::process::ExitCode;

/// Measures code quality from a repository's files and git history.
///
/// Every command only reads, and prints its list worst first. Run it
/// inside a git repository: it looks at the current folder and below.
#[derive(Parser)]
#[command(version)]
struct Cli {
    #[command(subcommand)]
    command: Command,
}

#[derive(Subcommand)]
enum Command {
    /// Lists the files that are long and change often
    Hotspots(hotspots::Args),
    /// Lists the pairs of files that change in the same commits
    Coupling(coupling::Args),
    /// Lists the files with the deepest indentation
    Indentation(indentation::Args),
    /// Lists the source files that change in commits where no test changes
    WithoutTests(without_tests::Args),
}

fn main() -> ExitCode {
    let result = match Cli::parse().command {
        Command::Hotspots(args) => hotspots::run(&args),
        Command::Coupling(args) => coupling::run(&args),
        Command::Indentation(args) => indentation::run(&args),
        Command::WithoutTests(args) => without_tests::run(&args),
    };
    match result {
        Ok(()) => ExitCode::SUCCESS,
        Err(message) => {
            eprintln!("code-metrics: {message}");
            ExitCode::FAILURE
        }
    }
}
