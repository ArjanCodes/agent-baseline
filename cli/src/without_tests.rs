//! Source that changes without tests: the files that often change in
//! commits where no test file changes. Either no test covers them, or
//! their tests don't follow what they do.

use crate::{files, git};
use serde::Serialize;
use std::collections::{HashMap, HashSet};

/// Where tests usually live, as git pathspecs that hold in every folder
/// of the repository.
const TESTS: [&str; 9] = [
    ":(top,glob)**/tests/**",
    ":(top,glob)**/test/**",
    ":(top,glob)**/__tests__/**",
    ":(top,glob)**/spec/**",
    ":(top,glob)**/tests.*",
    ":(top,glob)**/test_*",
    ":(top,glob)**/*_test.*",
    ":(top,glob)**/*.test.*",
    ":(top,glob)**/*.spec.*",
];

/// The extensions of documentation, configuration and data: files that
/// change without a test because no test is written for them.
const NOT_SOURCE: [&str; 23] = [
    "adoc",
    "cfg",
    "conf",
    "csv",
    "env",
    "ini",
    "json",
    "json5",
    "jsonc",
    "lock",
    "markdown",
    "md",
    "mdx",
    "mod",
    "properties",
    "rst",
    "svg",
    "toml",
    "tsv",
    "txt",
    "xml",
    "yaml",
    "yml",
];

#[derive(clap::Args)]
pub struct Args {
    /// Count the commits since this date, in any form git takes
    #[arg(long, default_value = "1 year ago")]
    since: String,

    /// Show at most this many files
    #[arg(long, default_value_t = 20)]
    top: usize,

    /// Take the files that match this git pathspec as the tests, in place
    /// of the usual names (tests/, test_*, *.spec.* and so on). Give it
    /// once per pattern
    #[arg(long, value_name = "PATTERN")]
    tests: Vec<String>,

    /// Print JSON, not a table
    #[arg(long)]
    json: bool,

    /// Look only at these files and folders
    paths: Vec<String>,
}

#[derive(Serialize)]
struct Source {
    path: String,
    /// The commits that changed this file and no test
    without_tests: u64,
    /// All the commits that changed this file
    commits: u64,
}

pub fn run(args: &Args) -> Result<(), String> {
    let mut sources = find(args)?;
    sources.truncate(args.top);
    if args.json {
        let json = serde_json::to_string_pretty(&sources).map_err(|error| error.to_string())?;
        println!("{json}");
    } else if sources.is_empty() {
        println!(
            "No source file changed without a test since {}.",
            args.since
        );
    } else {
        println!("{:>8} {:>8}  path", "without", "commits");
        for s in &sources {
            println!("{:>8} {:>8}  {}", s.without_tests, s.commits, s.path);
        }
    }
    Ok(())
}

/// Every source file that changed without a test, the one that did so
/// most often first.
fn find(args: &Args) -> Result<Vec<Source>, String> {
    let tests = if args.tests.is_empty() {
        TESTS.map(str::to_owned).to_vec()
    } else {
        args.tests.clone()
    };
    let test_files: HashSet<String> = git::tracked_files(&tests)?.into_iter().collect();
    let with_tests = git::commits_that_changed(&args.since, &tests)?;

    // Per file: all its commits, and those without a test.
    let mut commits: HashMap<String, (u64, u64)> = HashMap::new();
    for commit in git::commits(&args.since, &args.paths)? {
        let without_tests = u64::from(!with_tests.contains(&commit.hash));
        for file in commit.files {
            let count = commits.entry(file).or_default();
            count.0 += 1;
            count.1 += without_tests;
        }
    }

    let mut sources: Vec<Source> = files::tracked(&args.paths)?
        .into_iter()
        .filter(|path| is_source(path) && !test_files.contains(path))
        .filter_map(|path| {
            let &(commits, without_tests) = commits.get(&path)?;
            files::read_text(&path)?;
            (without_tests > 0).then_some(Source {
                path,
                without_tests,
                commits,
            })
        })
        .collect();
    // Of two files that as often changed without a test, the one that
    // less often changed with one comes first.
    sources.sort_by(|a, b| {
        (b.without_tests.cmp(&a.without_tests))
            .then_with(|| a.commits.cmp(&b.commits))
            .then_with(|| a.path.cmp(&b.path))
    });
    Ok(sources)
}

/// Whether a file is source by its name: it has an extension, and not one
/// of documentation, configuration or data. A name without an extension
/// (`Makefile`, `LICENSE`) or with a dot in front (`.gitignore`) is
/// configuration.
fn is_source(path: &str) -> bool {
    let name = path.rsplit('/').next().unwrap_or(path);
    match name.rsplit_once('.') {
        Some((stem, extension)) if !stem.is_empty() && !name.starts_with('.') => {
            !NOT_SOURCE.contains(&extension.to_ascii_lowercase().as_str())
        }
        _ => false,
    }
}
