//! `without-tests`: the source files that change without a test changing.

use crate::repo::{Repo, stdout};
use std::fs;

const NOW: &str = "now";

/// The table without its header.
fn rows(repo: &Repo, args: &[&str]) -> Vec<String> {
    let table = stdout(&repo.run(&[&["without-tests"], args].concat()));
    let rows = table.lines().skip(1);
    rows.map(|row| row.split_whitespace().collect::<Vec<_>>().join(" "))
        .collect()
}

const NOTHING: &str = "No source file changed without a test since 1 year ago.\n";

#[test]
fn counts_the_commits_that_changed_a_file_and_no_test() {
    let repo = Repo::new("without-tests-counts");
    repo.change(NOW, &["src/app.py"]);
    repo.change(NOW, &["src/app.py", "src/tested.py"]);
    repo.change(NOW, &["src/app.py", "tests/test_app.py"]);
    repo.change(NOW, &["src/tested.py", "tests/test_tested.py"]);

    assert_eq!(
        stdout(&repo.run(&["without-tests"])),
        concat!(
            " without  commits  path\n",
            "       2        3  src/app.py\n",
            "       1        2  src/tested.py\n",
        )
    );
}

#[test]
fn prints_json() {
    let repo = Repo::new("without-tests-json");
    repo.change(NOW, &["app.py"]);
    repo.change(NOW, &["app.py", "test_app.py"]);

    let json: serde_json::Value =
        serde_json::from_str(&stdout(&repo.run(&["without-tests", "--json"]))).unwrap();
    assert_eq!(
        json,
        serde_json::json!([{"path": "app.py", "without_tests": 1, "commits": 2}])
    );
}

#[test]
fn lists_the_file_that_most_often_changed_without_a_test_first() {
    let repo = Repo::new("without-tests-order");
    repo.change(NOW, &["sometimes.py", "never.py", "often.py"]);
    repo.change(NOW, &["often.py"]);
    repo.change(NOW, &["sometimes.py", "test_sometimes.py"]);

    assert_eq!(
        rows(&repo, &[]),
        ["2 2 often.py", "1 1 never.py", "1 2 sometimes.py"]
    );
}

#[test]
fn knows_a_test_by_its_path() {
    let repo = Repo::new("without-tests-conventions");
    let tests = [
        "tests/a.py",
        "pkg/tests/unit/b.py",
        "src/test/C.java",
        "web/__tests__/d.js",
        "spec/e.rb",
        "src/chat/tests.rs",
        "pkg/test_f.py",
        "g_test.go",
        "web/h.test.ts",
        "web/i.spec.ts",
    ];
    for (number, test) in tests.iter().enumerate() {
        repo.change(NOW, &[&format!("source{number}.py"), test]);
    }
    assert_eq!(stdout(&repo.run(&["without-tests"])), NOTHING);

    // A name that only holds the word is no test.
    repo.change(NOW, &["contest.py", "latest/attest.py"]);
    assert_eq!(rows(&repo, &[]), ["1 1 contest.py", "1 1 latest/attest.py"]);
}

#[test]
fn takes_the_projects_own_patterns_for_tests() {
    let repo = Repo::new("without-tests-patterns");
    repo.change(NOW, &["app.py", "checks/app.py"]);
    repo.change(NOW, &["Lib.java", "LibCheck.java"]);
    repo.change(NOW, &["old.py", "tests/old.py"]);

    assert_eq!(
        rows(&repo, &[]),
        [
            "1 1 Lib.java",
            "1 1 LibCheck.java",
            "1 1 app.py",
            "1 1 checks/app.py"
        ]
    );
    // The patterns come in place of the usual names.
    assert_eq!(
        rows(&repo, &["--tests", "checks/", "--tests", "*Check.java"]),
        ["1 1 old.py", "1 1 tests/old.py"]
    );
}

#[test]
fn lists_only_source() {
    let repo = Repo::new("without-tests-source");
    fs::write(repo.0.join("image.bin"), b"\x89PNG\0\n").unwrap();
    let files = [
        "main.rs",
        "README.md",
        "docs/guide.RST",
        "config.yml",
        "data.json",
        "Cargo.toml",
        "Cargo.lock",
        "Makefile",
        ".gitignore",
        ".eslintrc.js",
        "image.bin",
        "gone.rs",
    ];
    repo.change(NOW, &files);
    repo.git(&["rm", "-q", "gone.rs"]);
    repo.git(&["commit", "-q", "-m", "remove"]);

    assert_eq!(rows(&repo, &[]), ["1 1 main.rs"]);
}

#[test]
fn counts_only_the_commits_since_the_date() {
    let repo = Repo::new("without-tests-since");
    repo.change("2001-01-01T12:00:00", &["old.py", "both.py"]);
    repo.change(NOW, &["both.py"]);

    assert_eq!(rows(&repo, &[]), ["1 1 both.py"]);
    assert_eq!(
        rows(&repo, &["--since", "2000-01-01"]),
        ["2 2 both.py", "1 1 old.py"]
    );
}

#[test]
fn takes_a_limit_and_paths() {
    let repo = Repo::new("without-tests-limits");
    repo.change(NOW, &["a/one.py", "b/two.py"]);
    repo.change(NOW, &["a/one.py"]);
    repo.change(NOW, &["a/three.py", "tests/test_three.py"]);

    assert_eq!(rows(&repo, &["--top", "1"]), ["2 2 a/one.py"]);
    assert_eq!(rows(&repo, &["b"]), ["1 1 b/two.py"]);
    // A test outside the paths still counts as one.
    assert_eq!(rows(&repo, &["a"]), ["2 2 a/one.py"]);
}

#[test]
fn says_so_when_every_change_came_with_a_test() {
    let repo = Repo::new("without-tests-nothing");
    repo.change(NOW, &["app.py", "test_app.py"]);

    assert_eq!(stdout(&repo.run(&["without-tests"])), NOTHING);
    assert_eq!(stdout(&repo.run(&["without-tests", "--json"])), "[]\n");
}
