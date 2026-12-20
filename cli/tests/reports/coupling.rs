//! `coupling`: the pairs of files that change in the same commits.

use crate::repo::{Repo, stdout};
use std::fs;
use std::process::Output;

/// Changes these files together, in this many commits.
fn together(repo: &Repo, commits: usize, paths: &[&str]) {
    for _ in 0..commits {
        repo.change("now", paths);
    }
}

/// The table without its header, a pair as "score shared: path alone,
/// path alone".
fn pairs(output: &Output) -> Vec<String> {
    let table = stdout(output);
    let cells: Vec<&str> = table.split_whitespace().skip(4).collect();
    cells
        .chunks(6)
        .map(|pair| match pair {
            [score, shared, alone, path, other_alone, other_path] => {
                format!("{score} {shared}: {path} {alone}, {other_path} {other_alone}")
            }
            _ => panic!("half a pair in {table}"),
        })
        .collect()
}

#[test]
fn counts_the_commits_that_changed_both_files_and_each_alone() {
    let repo = Repo::new("coupling-counts");
    together(&repo, 4, &["api.rs", "src/core.rs"]);
    together(&repo, 2, &["src/core.rs"]);
    together(&repo, 1, &["api.rs", "other.rs"]);

    assert_eq!(
        stdout(&repo.run(&["coupling"])),
        concat!(
            "   score   shared    alone  path\n",
            "     2.3        4        1  api.rs\n",
            "                         2  src/core.rs\n",
        )
    );
}

#[test]
fn prints_json() {
    let repo = Repo::new("coupling-json");
    together(&repo, 3, &["a.rs", "b.rs"]);
    together(&repo, 3, &["b.rs"]);

    let json: serde_json::Value =
        serde_json::from_str(&stdout(&repo.run(&["coupling", "--json"]))).unwrap();
    assert_eq!(
        json,
        serde_json::json!([{
            "score": 1.5,
            "shared": 3,
            "files": [{"path": "a.rs", "alone": 0}, {"path": "b.rs", "alone": 3}],
        }])
    );
}

#[test]
fn lists_the_pair_first_that_shares_many_commits_and_few_apart() {
    let repo = Repo::new("coupling-order");
    together(&repo, 3, &["tight.rs", "tight.txt"]);
    together(&repo, 6, &["large.rs", "large.txt"]);
    together(&repo, 2, &["large.rs"]);
    // A file that changes in most commits shares many of them by chance.
    together(&repo, 5, &["busy.rs", "changelog.md"]);
    together(&repo, 9, &["changelog.md"]);

    assert_eq!(
        pairs(&repo.run(&["coupling"])),
        [
            "4.5 6: large.rs 2, large.txt 0",
            "3.0 3: tight.rs 0, tight.txt 0",
            "1.8 5: busy.rs 0, changelog.md 9",
        ]
    );
}

#[test]
fn leaves_out_pairs_with_few_shared_commits() {
    let repo = Repo::new("coupling-min-shared");
    together(&repo, 2, &["a.rs", "b.rs"]);

    assert_eq!(
        stdout(&repo.run(&["coupling"])),
        "No two files changed together in 3 commits or more since 1 year ago.\n"
    );
    assert_eq!(stdout(&repo.run(&["coupling", "--json"])), "[]\n");
    assert_eq!(
        pairs(&repo.run(&["coupling", "--min-shared", "2"])),
        ["2.0 2: a.rs 0, b.rs 0"]
    );
}

#[test]
fn leaves_out_commits_that_changed_many_files() {
    let repo = Repo::new("coupling-max-files");
    together(
        &repo,
        3,
        &["src/a.rs", "src/b.rs", "docs/c.md", "docs/d.md"],
    );

    let pairs = |max_files, paths: &[&str]| {
        let args = [&["coupling", "--json", "--max-files", max_files], paths].concat();
        let json: serde_json::Value = serde_json::from_str(&stdout(&repo.run(&args))).unwrap();
        json.as_array().unwrap().len()
    };
    assert_eq!(pairs("4", &[]), 6);
    assert_eq!(pairs("3", &[]), 0);
    // A commit is as large as it is in the whole repository.
    assert_eq!(pairs("4", &["src"]), 1);
    assert_eq!(pairs("3", &["src"]), 0);
}

#[test]
fn counts_only_the_commits_since_the_date() {
    let repo = Repo::new("coupling-since");
    for _ in 0..3 {
        repo.change("2001-01-01T12:00:00", &["a.rs", "b.rs"]);
    }
    together(&repo, 3, &["a.rs", "b.rs"]);
    together(&repo, 1, &["a.rs"]);

    assert_eq!(pairs(&repo.run(&["coupling"])), ["2.3 3: a.rs 1, b.rs 0"]);
    assert_eq!(
        pairs(&repo.run(&["coupling", "--since", "2000-01-01"])),
        ["5.1 6: a.rs 1, b.rs 0"]
    );
}

#[test]
fn leaves_out_lockfiles_binary_files_and_files_that_are_gone() {
    let repo = Repo::new("coupling-leaves-out");
    fs::write(repo.0.join("image.bin"), b"\x89PNG\0\n").unwrap();
    let files = [
        "Cargo.toml",
        "Cargo.lock",
        "image.bin",
        "gone.rs",
        "main.rs",
    ];
    together(&repo, 3, &files);
    repo.git(&["rm", "-q", "gone.rs"]);
    repo.git(&["commit", "-q", "-m", "remove"]);

    assert_eq!(
        pairs(&repo.run(&["coupling"])),
        ["3.0 3: Cargo.toml 0, main.rs 0"]
    );
}

#[test]
fn takes_a_limit_and_paths() {
    let repo = Repo::new("coupling-limits");
    together(&repo, 4, &["a/one.rs", "a/two.rs"]);
    together(&repo, 3, &["b/one.rs", "b/two.rs", "a/one.rs"]);

    assert_eq!(
        pairs(&repo.run(&["coupling", "--top", "1"])),
        ["3.0 3: b/one.rs 0, b/two.rs 0"]
    );
    assert_eq!(
        pairs(&repo.run(&["coupling", "a"])),
        ["2.3 4: a/one.rs 3, a/two.rs 0"]
    );
}
