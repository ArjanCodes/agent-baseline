//! Hotspots: the files that are long and change often. A long file that
//! nobody touches costs little, and so does a short one that changes every
//! day. Where both meet, tidying pays most.

use crate::git;
use serde::Serialize;
use std::fs;
use std::path::Path;

#[derive(clap::Args)]
pub struct Args {
    /// Count the commits since this date, in any form git takes
    #[arg(long, default_value = "1 year ago")]
    since: String,

    /// Show at most this many files
    #[arg(long, default_value_t = 20)]
    top: usize,

    /// Print JSON, not a table
    #[arg(long)]
    json: bool,

    /// Look only at these files and folders
    paths: Vec<String>,
}

#[derive(Serialize)]
struct Hotspot {
    path: String,
    commits: u64,
    lines: u64,
    /// `commits` × `lines`
    score: u64,
}

/// Lockfiles are long and change often, but nobody writes or reads them.
const LOCKFILES: [&str; 14] = [
    "Cargo.lock",
    "Gemfile.lock",
    "Pipfile.lock",
    "bun.lock",
    "bun.lockb",
    "composer.lock",
    "flake.lock",
    "go.sum",
    "npm-shrinkwrap.json",
    "package-lock.json",
    "pnpm-lock.yaml",
    "poetry.lock",
    "uv.lock",
    "yarn.lock",
];

pub fn run(args: &Args) -> Result<(), String> {
    let mut hotspots = find(&args.since, &args.paths)?;
    hotspots.truncate(args.top);
    if args.json {
        let json = serde_json::to_string_pretty(&hotspots).map_err(|error| error.to_string())?;
        println!("{json}");
    } else if hotspots.is_empty() {
        println!("No file changed since {}.", args.since);
    } else {
        println!("{:>8} {:>8} {:>8}  path", "score", "commits", "lines");
        for h in &hotspots {
            println!("{:>8} {:>8} {:>8}  {}", h.score, h.commits, h.lines, h.path);
        }
    }
    Ok(())
}

/// Every hotspot, worst first.
fn find(since: &str, paths: &[String]) -> Result<Vec<Hotspot>, String> {
    let commits = git::commits_per_file(since, paths)?;
    let mut hotspots: Vec<Hotspot> = git::tracked_files(paths)?
        .into_iter()
        .filter(|path| !is_lockfile(path))
        .filter_map(|path| {
            let commits = *commits.get(&path)?;
            let lines = count_lines(Path::new(&path))?;
            let score = commits * lines;
            (score > 0).then_some(Hotspot {
                path,
                commits,
                lines,
                score,
            })
        })
        .collect();
    hotspots.sort_by(|a, b| b.score.cmp(&a.score).then_with(|| a.path.cmp(&b.path)));
    Ok(hotspots)
}

fn is_lockfile(path: &str) -> bool {
    let name = path.rsplit('/').next().unwrap_or(path);
    LOCKFILES.contains(&name)
}

/// The lines of a text file. None for anything else: a binary file (one
/// with a NUL in its first 8000 bytes, as git decides it), a symlink, a
/// submodule, or a tracked file that is gone from the folder.
fn count_lines(path: &Path) -> Option<u64> {
    if !fs::symlink_metadata(path).ok()?.is_file() {
        return None;
    }
    let bytes = fs::read(path).ok()?;
    if bytes.iter().take(8000).any(|&byte| byte == 0) {
        return None;
    }
    let newlines = bytes.iter().filter(|&&byte| byte == b'\n').count() as u64;
    let unfinished_line = bytes.last().is_some_and(|&last| last != b'\n');
    Some(newlines + u64::from(unfinished_line))
}
