//! Reads the repository through the `git` program. Paths are relative to
//! the current folder, and each `paths` argument is a list of pathspecs
//! that limits the result (none: everything below the current folder).

use std::collections::HashMap;
use std::process::Command;

/// The files git tracks.
pub fn tracked_files(paths: &[String]) -> Result<Vec<String>, String> {
    let mut args = vec!["ls-files", "-z", "--"];
    args.extend(paths.iter().map(String::as_str));
    Ok(names(&git(&args)?).map(str::to_owned).collect())
}

/// How many commits since `since` changed each file. Merge commits don't
/// count: the commits they merge do. A file counts under the name it had
/// in the commit, so the commits before a rename are not added to the new
/// name.
pub fn commits_per_file(since: &str, paths: &[String]) -> Result<HashMap<String, u64>, String> {
    let since = format!("--since={since}");
    let mut args = vec![
        "log",
        &since,
        "--no-merges",
        // A user's log.showSignature would add lines that are not names.
        "--no-show-signature",
        "--format=",
        "--name-only",
        "--relative",
        "-z",
        "--",
    ];
    args.extend(paths.iter().map(String::as_str));
    let mut commits = HashMap::new();
    for name in names(&git(&args)?) {
        *commits.entry(name.to_owned()).or_insert(0) += 1;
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
