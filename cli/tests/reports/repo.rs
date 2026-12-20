//! A throwaway repository for one test, and the binary run in it.

use std::collections::BTreeSet;
use std::fs;
use std::io::Write;
use std::path::{Path, PathBuf};
use std::process::{Command, Output};
use std::sync::Mutex;

/// A new, empty folder for one test.
pub fn folder(name: &str) -> PathBuf {
    // The tests run at the same time, so each needs a folder of its own.
    static NAMES: Mutex<BTreeSet<String>> = Mutex::new(BTreeSet::new());
    let new = NAMES.lock().unwrap().insert(name.to_owned());
    assert!(new, "two tests use the folder {name}");

    let folder = Path::new(env!("CARGO_TARGET_TMPDIR")).join(name);
    let _ = fs::remove_dir_all(&folder);
    fs::create_dir_all(&folder).unwrap();
    folder
}

pub struct Repo(pub PathBuf);

impl Repo {
    pub fn new(name: &str) -> Self {
        let repo = Repo(folder(name));
        repo.git(&["init", "-q"]);
        repo
    }

    pub fn git(&self, args: &[&str]) {
        self.git_at("now", args);
    }

    /// Runs git as if it were this date: "now", or an ISO 8601 date.
    fn git_at(&self, date: &str, args: &[&str]) {
        // The settings of whoever runs the tests must not reach them.
        let settings = [
            "-c",
            "user.name=t",
            "-c",
            "user.email=t@example.com",
            "-c",
            "commit.gpgsign=false",
        ];
        let mut git = Command::new("git");
        git.args(settings).args(args).current_dir(&self.0);
        if date != "now" {
            git.env("GIT_AUTHOR_DATE", date)
                .env("GIT_COMMITTER_DATE", date);
        }
        assert!(git.status().unwrap().success(), "git {args:?}");
    }

    /// Commits a file with this many lines, once per date.
    pub fn commit(&self, path: &str, lines: usize, dates: &[&str]) {
        for (index, date) in dates.iter().enumerate() {
            self.write(date, path, &format!("{index}\n").repeat(lines));
        }
    }

    /// Commits a file with this text, on this date.
    pub fn write(&self, date: &str, path: &str, text: &str) {
        let file = self.0.join(path);
        fs::create_dir_all(file.parent().unwrap()).unwrap();
        fs::write(&file, text).unwrap();
        self.git(&["add", path]);
        self.git_at(date, &["commit", "-q", "-m", "change"]);
    }

    /// Changes these files in one commit on this date: each gets a line
    /// more.
    pub fn change(&self, date: &str, paths: &[&str]) {
        for path in paths {
            let file = self.0.join(path);
            fs::create_dir_all(file.parent().unwrap()).unwrap();
            let mut file = fs::File::options().create(true).append(true).open(file);
            file.as_mut().unwrap().write_all(b"line\n").unwrap();
            self.git(&["add", path]);
        }
        self.git_at(date, &["commit", "-q", "-m", "change"]);
    }

    pub fn run(&self, args: &[&str]) -> Output {
        run(&self.0, args)
    }

    /// Runs the binary in a folder of the repository.
    pub fn run_in(&self, folder: &str, args: &[&str]) -> Output {
        run(&self.0.join(folder), args)
    }
}

pub fn run(folder: &Path, args: &[&str]) -> Output {
    Command::new(env!("CARGO_BIN_EXE_code-metrics"))
        .args(args)
        .current_dir(folder)
        // The folders are inside this repository: git must not look above
        // them.
        .env("GIT_CEILING_DIRECTORIES", env!("CARGO_TARGET_TMPDIR"))
        .output()
        .unwrap()
}

pub fn stdout(output: &Output) -> String {
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    String::from_utf8(output.stdout.clone()).unwrap()
}
