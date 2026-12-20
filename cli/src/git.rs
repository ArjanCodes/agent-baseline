//! Reads the repository through the `git` program. Paths are relative to
//! the current folder, and each `paths` argument is a list of pathspecs
//! that limits the result (none: everything below the current folder).

use std::collections::{HashMap, HashSet};
use std::process::Command;

/// The files git tracks.
pub fn tracked_files(paths: &[String]) -> Result<Vec<String>, String> {
    let mut args = vec!["ls-files", "-z", "--"];
    args.extend(paths.iter().map(String::as_str));
    Ok(names(&git(&args)?).map(str::to_owned).collect())
}

/// The tracked files that a file with this name tells to skip. It works
/// as a `.gitignore` does: it can be in any folder, and its patterns hold
/// for that folder and below.
pub fn ignored_files(ignore_file: &str, paths: &[String]) -> Result<Vec<String>, String> {
    let ignore_file = format!("--exclude-per-directory={ignore_file}");
    let mut args = vec![
        "ls-files",
        "--cached",
        "--ignored",
        &ignore_file,
        "-z",
        "--",
    ];
    args.extend(paths.iter().map(String::as_str));
    Ok(names(&git(&args)?).map(str::to_owned).collect())
}

/// A commit, with the files it changed.
pub struct Commit {
    pub hash: String,
    pub files: Vec<String>,
}

/// The commits since `since`, each with the files it changed in `paths`.
/// Merge commits are left out: the commits they merge are in. A file has
/// the name it had in the commit, so the commits before a rename don't
/// name the file as it is called now.
pub fn commits(since: &str, paths: &[String]) -> Result<Vec<Commit>, String> {
    log(since, &["--relative"], paths)
}

/// How many files each commit since `since` changed in the whole
/// repository, by its hash.
pub fn commit_sizes(since: &str) -> Result<HashMap<String, usize>, String> {
    let commits = log(since, &[], &[])?;
    Ok(commits
        .into_iter()
        .map(|commit| (commit.hash, commit.files.len()))
        .collect())
}

/// The hashes of the commits since `since` that changed a file in `paths`.
pub fn commits_that_changed(since: &str, paths: &[String]) -> Result<HashSet<String>, String> {
    let commits = log(since, &[], paths)?;
    Ok(commits.into_iter().map(|commit| commit.hash).collect())
}

/// How many commits since `since` changed each file.
pub fn commits_per_file(since: &str, paths: &[String]) -> Result<HashMap<String, u64>, String> {
    let mut count = HashMap::new();
    for commit in commits(since, paths)? {
        for file in commit.files {
            *count.entry(file).or_insert(0) += 1;
        }
    }
    Ok(count)
}

fn log(since: &str, options: &[&str], paths: &[String]) -> Result<Vec<Commit>, String> {
    let since = format!("--since={since}");
    let mut args = vec![
        "log",
        &since,
        "--no-merges",
        // A user's log.showSignature would add lines that are not names.
        "--no-show-signature",
        // An empty name, which no file has, comes before each hash.
        "--format=%x00%H",
        "--name-only",
        "-z",
    ];
    args.extend(options);
    args.push("--");
    args.extend(paths.iter().map(String::as_str));
    let output = git(&args)?;
    let mut commits: Vec<Commit> = Vec::new();
    let mut names = output.split('\0');
    while let Some(name) = names.next() {
        if name.is_empty() {
            if let Some(hash) = names.next() {
                commits.push(Commit {
                    hash: hash.to_owned(),
                    files: Vec::new(),
                });
            }
        } else if let Some(commit) = commits.last_mut() {
            // git puts a newline between the hash and the first file.
            let first = commit.files.is_empty();
            let name = name.strip_prefix('\n').filter(|_| first).unwrap_or(name);
            commit.files.push(name.to_owned());
        }
    }
    Ok(commits)
}

/// The names in git's `-z` output, where a NUL ends each one.
fn names(output: &str) -> impl Iterator<Item = &str> {
    output.split('\0').filter(|name| !name.is_empty())
}

fn git(args: &[&str]) -> Result<String, String> {
    let output = Command::new("git")
        .args(args)
        .output()
        .map_err(|error| format!("can't run git: {error}"))?;
    if output.status.success() {
        Ok(String::from_utf8_lossy(&output.stdout).into_owned())
    } else {
        Err(String::from_utf8_lossy(&output.stderr).trim().to_owned())
    }
}
