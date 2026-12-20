//! Indentation: how deep each file is indented. Nested conditions and
//! loops push code to the right, so depth is a rough signal for
//! complexity. It needs no parser, so it works for any language.

use crate::files;
use serde::Serialize;

/// How many spaces a tab counts for.
const TAB: u64 = 4;

#[derive(clap::Args)]
pub struct Args {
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
struct Indentation {
    path: String,
    /// The indentation of the deepest line, in spaces
    deepest: u64,
    /// The average over the lines with code, to one decimal
    average: f64,
}

pub fn run(args: &Args) -> Result<(), String> {
    let mut files = find(&args.paths)?;
    files.truncate(args.top);
    if args.json {
        let json = serde_json::to_string_pretty(&files).map_err(|error| error.to_string())?;
        println!("{json}");
    } else if files.is_empty() {
        println!("No file is indented.");
    } else {
        println!("{:>8} {:>8}  path", "deepest", "average");
        for file in &files {
            println!("{:>8} {:>8.1}  {}", file.deepest, file.average, file.path);
        }
    }
    Ok(())
}

/// Every file with an indented line, the deepest first.
fn find(paths: &[String]) -> Result<Vec<Indentation>, String> {
    let mut files: Vec<Indentation> = files::tracked(paths)?
        .into_iter()
        .filter_map(|path| {
            let (deepest, average) = measure(&files::read_text(&path)?)?;
            Some(Indentation {
                path,
                deepest,
                average: (average * 10.0).round() / 10.0,
            })
        })
        .collect();
    files.sort_by(|a, b| {
        (b.deepest.cmp(&a.deepest))
            .then_with(|| b.average.total_cmp(&a.average))
            .then_with(|| a.path.cmp(&b.path))
    });
    Ok(files)
}

/// The deepest indentation and the average one, over the lines that hold
/// more than whitespace. None for a text without an indented line.
fn measure(text: &[u8]) -> Option<(u64, f64)> {
    let depths: Vec<u64> = text
        .split(|&byte| byte == b'\n')
        .filter_map(depth)
        .collect();
    let deepest = depths
        .iter()
        .copied()
        .max()
        .filter(|&deepest| deepest > 0)?;
    let total: u64 = depths.iter().sum();
    Some((deepest, total as f64 / depths.len() as f64))
}

/// The indentation of a line in spaces. None for a line without code.
fn depth(line: &[u8]) -> Option<u64> {
    let code = line.iter().position(|byte| !byte.is_ascii_whitespace())?;
    let tabs = line[..code].iter().filter(|&&byte| byte == b'\t').count() as u64;
    Some(code as u64 + tabs * (TAB - 1))
}
