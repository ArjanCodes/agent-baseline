//! Runs the binary against throwaway repositories.

use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, Output};

/// A new, empty folder for one test.
fn folder(name: &str) -> PathBuf {
    let folder = Path::new(env!("CARGO_TARGET_TMPDIR")).join(name);
    let _ = fs::remove_dir_all(&folder);
    fs::create_dir_all(&folder).unwrap();
    folder
}

struct Repo(PathBuf);

impl Repo {
    fn new(name: &str) -> Self {
        let repo = Repo(folder(name));
        repo.git(&["init", "-q"]);
        repo
    }

    fn git(&self, args: &[&str]) {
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
    fn commit(&self, path: &str, lines: usize, dates: &[&str]) {
        let file = self.0.join(path);
        fs::create_dir_all(file.parent().unwrap()).unwrap();
        for (index, date) in dates.iter().enumerate() {
            fs::write(&file, format!("{index}\n").repeat(lines)).unwrap();
            self.git(&["add", path]);
            self.git_at(date, &["commit", "-q", "-m", "change"]);
        }
    }

    fn run(&self, args: &[&str]) -> Output {
        run(&self.0, args)
    }
}

fn run(folder: &Path, args: &[&str]) -> Output {
    Command::new(env!("CARGO_BIN_EXE_code-metrics"))
        .args(args)
        .current_dir(folder)
        // The folder is inside this repository: git must not look above it.
        .env("GIT_CEILING_DIRECTORIES", folder.parent().unwrap())
        .output()
        .unwrap()
}

fn stdout(output: &Output) -> String {
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    String::from_utf8(output.stdout.clone()).unwrap()
}

/// The table without its header, as (score, commits, lines, path).
fn rows(output: &Output) -> Vec<(u64, u64, u64, String)> {
    stdout(output)
        .lines()
        .skip(1)
        .map(|line| {
            let cells: Vec<&str> = line.split_whitespace().collect();
            let number = |cell: &str| cell.parse().unwrap();
            (
                number(cells[0]),
                number(cells[1]),
                number(cells[2]),
                cells[3].to_owned(),
            )
        })
        .collect()
}

const NOW: &[&str] = &["now"];

#[test]
fn ranks_files_by_commits_times_lines() {
    let repo = Repo::new("ranks");
    repo.commit("long.txt", 10, NOW);
    repo.commit("src/busy.txt", 3, &["now", "now", "now", "now"]);
    repo.commit("small.txt", 1, NOW);

    assert_eq!(
        rows(&repo.run(&["hotspots"])),
        [
            (12, 4, 3, "src/busy.txt".to_owned()),
            (10, 1, 10, "long.txt".to_owned()),
            (1, 1, 1, "small.txt".to_owned()),
        ]
    );
}

#[test]
fn prints_json() {
    let repo = Repo::new("json");
    repo.commit("a.txt", 2, &["now", "now"]);

    let json: serde_json::Value =
        serde_json::from_str(&stdout(&repo.run(&["hotspots", "--json"]))).unwrap();
    assert_eq!(
        json,
        serde_json::json!([{"path": "a.txt", "commits": 2, "lines": 2, "score": 4}])
    );
}

#[test]
fn counts_only_the_commits_since_the_date() {
    let repo = Repo::new("since");
    repo.commit("old.txt", 5, &["2001-01-01T12:00:00"]);
    repo.commit("both.txt", 5, &["2001-01-01T12:00:00", "now"]);

    assert_eq!(
        rows(&repo.run(&["hotspots"])),
        [(5, 1, 5, "both.txt".to_owned())]
    );
    let all = rows(&repo.run(&["hotspots", "--since", "2000-01-01"]));
    assert_eq!(
        all,
        [
            (10, 2, 5, "both.txt".to_owned()),
            (5, 1, 5, "old.txt".to_owned())
        ]
    );
}

#[test]
fn leaves_out_lockfiles_and_binary_files() {
    let repo = Repo::new("leaves-out");
    repo.commit("code.txt", 1, NOW);
    repo.commit("sub/package-lock.json", 500, NOW);
    fs::write(repo.0.join("image.bin"), b"\x89PNG\0\n\n\n").unwrap();
    repo.git(&["add", "image.bin"]);
    repo.git(&["commit", "-q", "-m", "image"]);

    assert_eq!(
        rows(&repo.run(&["hotspots"])),
        [(1, 1, 1, "code.txt".to_owned())]
    );
}

#[test]
fn takes_a_limit_and_paths() {
    let repo = Repo::new("limits");
    repo.commit("a/one.txt", 3, NOW);
    repo.commit("a/two.txt", 2, NOW);
    repo.commit("b/three.txt", 9, NOW);

    assert_eq!(
        rows(&repo.run(&["hotspots", "--top", "1"])),
        [(9, 1, 9, "b/three.txt".to_owned())]
    );
    let in_a = rows(&repo.run(&["hotspots", "a"]));
    assert_eq!(
        in_a,
        [
            (3, 1, 3, "a/one.txt".to_owned()),
            (2, 1, 2, "a/two.txt".to_owned())
        ]
    );
}

#[test]
fn says_so_when_nothing_changed() {
    let repo = Repo::new("nothing");
    repo.commit("old.txt", 5, &["2001-01-01T12:00:00"]);

    assert_eq!(
        stdout(&repo.run(&["hotspots"])),
        "No file changed since 1 year ago.\n"
    );
    assert_eq!(stdout(&repo.run(&["hotspots", "--json"])), "[]\n");
}

#[test]
fn fails_outside_a_repository() {
    let output = run(&folder("no-repository"), &["hotspots"]);

    assert_eq!(output.status.code(), Some(1));
    assert!(
        String::from_utf8_lossy(&output.stderr)
            .starts_with("code-metrics: fatal: not a git repository")
    );
}
