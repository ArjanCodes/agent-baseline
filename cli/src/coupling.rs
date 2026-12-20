//! Change coupling: the pairs of files that keep changing in the same
//! commits. Whoever changes one has to know about the other, whether the
//! code shows that they belong together or not.

use crate::{files, git};
use serde::Serialize;
use std::collections::{HashMap, HashSet};

#[derive(clap::Args)]
pub struct Args {
    /// Count the commits since this date, in any form git takes
    #[arg(long, default_value = "1 year ago")]
    since: String,

    /// Show at most this many pairs
    #[arg(long, default_value_t = 20)]
    top: usize,

    /// Leave out the commits that changed more files than this: a rename
    /// or a reformat says nothing about which files belong together
    #[arg(long, default_value_t = 30)]
    max_files: usize,

    /// Leave out the pairs that fewer commits than this changed together
    #[arg(long, default_value_t = 3)]
    min_shared: u64,

    /// Print JSON, not a table
    #[arg(long)]
    json: bool,

    /// Look only at these files and folders
    paths: Vec<String>,
}

#[derive(Serialize)]
struct Pair {
    /// The commits that changed both files
    shared: u64,
    files: [File; 2],
}

#[derive(Serialize)]
struct File {
    path: String,
    /// The commits that changed this file and not the other
    alone: u64,
}

pub fn run(args: &Args) -> Result<(), String> {
    let mut pairs = find(args)?;
    pairs.truncate(args.top);
    if args.json {
        let json = serde_json::to_string_pretty(&pairs).map_err(|error| error.to_string())?;
        println!("{json}");
    } else if pairs.is_empty() {
        println!(
            "No two files changed together in {} commits or more since {}.",
            args.min_shared, args.since
        );
    } else {
        println!("{:>8} {:>8}  path", "shared", "alone");
        for Pair { shared, files } in &pairs {
            println!("{:>8} {:>8}  {}", shared, files[0].alone, files[0].path);
            println!("{:>8} {:>8}  {}", "", files[1].alone, files[1].path);
        }
    }
    Ok(())
}

/// Every pair, the one with the most shared commits first.
fn find(args: &Args) -> Result<Vec<Pair>, String> {
    // A commit is as large as it is in the whole repository, also when
    // `paths` shows only a few of its files.
    let sizes = git::commit_sizes(&args.since)?;
    let mut commits = git::commits(&args.since, &args.paths)?;
    commits.retain(|commit| {
        sizes
            .get(&commit.hash)
            .is_none_or(|&size| size <= args.max_files)
    });

    let changed: HashSet<&str> = commits
        .iter()
        .flat_map(|commit| commit.files.iter().map(String::as_str))
        .collect();
    let mut files = files::tracked(&args.paths)?;
    files.retain(|path| changed.contains(path.as_str()) && files::read_text(path).is_some());
    let numbers: HashMap<&str, usize> = files
        .iter()
        .enumerate()
        .map(|(number, path)| (path.as_str(), number))
        .collect();

    let mut changes = vec![0; files.len()];
    let mut shared: HashMap<(usize, usize), u64> = HashMap::new();
    for commit in &commits {
        let mut files: Vec<usize> = commit
            .files
            .iter()
            .filter_map(|path| numbers.get(path.as_str()).copied())
            .collect();
        files.sort_unstable();
        for (position, &first) in files.iter().enumerate() {
            changes[first] += 1;
            for &second in &files[position + 1..] {
                *shared.entry((first, second)).or_insert(0) += 1;
            }
        }
    }

    let mut pairs: Vec<Pair> = shared
        .into_iter()
        .filter(|&(_, shared)| shared >= args.min_shared)
        .map(|((first, second), shared)| Pair {
            shared,
            files: [first, second].map(|file| File {
                path: files[file].clone(),
                alone: changes[file] - shared,
            }),
        })
        .collect();
    // Of two pairs with as many shared commits, the one that less often
    // changes apart comes first.
    pairs.sort_by(|a, b| {
        (b.shared.cmp(&a.shared))
            .then_with(|| a.apart().cmp(&b.apart()))
            .then_with(|| a.paths().cmp(&b.paths()))
    });
    Ok(pairs)
}

impl Pair {
    fn apart(&self) -> u64 {
        self.files[0].alone + self.files[1].alone
    }

    fn paths(&self) -> [&str; 2] {
        [&self.files[0].path, &self.files[1].path]
    }
}
