//! `hotspots`: the files that are long and change often.

use crate::repo::{Repo, folder, run, stdout};
use std::fs;
use std::process::Output;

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
    let repo = Repo::new("hotspots-ranks");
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
    let repo = Repo::new("hotspots-json");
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
    let repo = Repo::new("hotspots-since");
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
    let repo = Repo::new("hotspots-leaves-out");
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
    let repo = Repo::new("hotspots-limits");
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
    let repo = Repo::new("hotspots-nothing");
    repo.commit("old.txt", 5, &["2001-01-01T12:00:00"]);

    assert_eq!(
        stdout(&repo.run(&["hotspots"])),
        "No file changed since 1 year ago.\n"
    );
    assert_eq!(stdout(&repo.run(&["hotspots", "--json"])), "[]\n");
}

#[test]
fn fails_outside_a_repository() {
    let output = run(&folder("hotspots-no-repository"), &["hotspots"]);

    assert_eq!(output.status.code(), Some(1));
    assert!(
        String::from_utf8_lossy(&output.stderr)
            .starts_with("code-metrics: fatal: not a git repository")
    );
}
