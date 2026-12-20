//! Which files the reports look at: the text files that people write.

use crate::git;
use std::collections::HashSet;
use std::fs;
use std::path::Path;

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

/// Where a project names the files of its own that the reports skip.
const IGNORE_FILE: &str = ".code-metricsignore";

/// The files git tracks, without the lockfiles and the files the project
/// tells to skip.
pub fn tracked(paths: &[String]) -> Result<Vec<String>, String> {
    let ignored: HashSet<String> = git::ignored_files(IGNORE_FILE, paths)?
        .into_iter()
        .collect();
    let mut files = git::tracked_files(paths)?;
    files.retain(|path| !is_lockfile(path) && !ignored.contains(path));
    Ok(files)
}

fn is_lockfile(path: &str) -> bool {
    let name = path.rsplit('/').next().unwrap_or(path);
    LOCKFILES.contains(&name)
}

/// The contents of a text file. None for anything else: a binary file (one
/// with a NUL in its first 8000 bytes, as git decides it), a symlink, a
/// submodule, or a tracked file that is gone from the folder.
pub fn read_text(path: &str) -> Option<Vec<u8>> {
    if !fs::symlink_metadata(Path::new(path)).ok()?.is_file() {
        return None;
    }
    let bytes = fs::read(path).ok()?;
    let binary = bytes.iter().take(8000).any(|&byte| byte == 0);
    (!binary).then_some(bytes)
}
