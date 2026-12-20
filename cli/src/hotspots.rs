//! Hotspots: the files that are long and change often. A long file that
//! nobody touches costs little, and so does a short one that changes every
//! day. Where both meet, tidying pays most.

use crate::{files, git};
use serde::Serialize;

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
    let mut hotspots: Vec<Hotspot> = files::tracked(paths)?
        .into_iter()
        .filter_map(|path| {
            let commits = *commits.get(&path)?;
            let lines = count_lines(&files::read_text(&path)?);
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

fn count_lines(text: &[u8]) -> u64 {
    let newlines = text.iter().filter(|&&byte| byte == b'\n').count() as u64;
    let unfinished_line = text.last().is_some_and(|&last| last != b'\n');
    newlines + u64::from(unfinished_line)
}
