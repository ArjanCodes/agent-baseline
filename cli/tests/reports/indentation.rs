//! `indentation`: how deep each file is indented.

use crate::repo::{Repo, stdout};
use std::fs;

/// A repository with these files, each with its text.
fn repo(name: &str, files: &[(&str, &str)]) -> Repo {
    let repo = Repo::new(name);
    for (path, text) in files {
        repo.write("now", path, text);
    }
    repo
}

/// The table without its header.
fn rows(repo: &Repo, args: &[&str]) -> Vec<String> {
    let table = stdout(&repo.run(&[&["indentation"], args].concat()));
    let rows = table.lines().skip(1);
    rows.map(|row| row.split_whitespace().collect::<Vec<_>>().join(" "))
        .collect()
}

#[test]
fn lists_the_deepest_line_and_the_average_per_file() {
    let files = [
        ("flat.py", "a\n  b\n"),
        ("src/deep.py", "a\n    b\n        c\n    d\n"),
    ];
    let repo = repo("indentation-lists", &files);

    assert_eq!(
        stdout(&repo.run(&["indentation"])),
        concat!(
            " deepest  average  path\n",
            "       8      4.0  src/deep.py\n",
            "       2      1.0  flat.py\n",
        )
    );
}

#[test]
fn prints_json() {
    let repo = repo("indentation-json", &[("a.py", "a\nb\n        c\n")]);

    let json: serde_json::Value =
        serde_json::from_str(&stdout(&repo.run(&["indentation", "--json"]))).unwrap();
    assert_eq!(
        json,
        serde_json::json!([{"path": "a.py", "deepest": 8, "average": 2.7}])
    );
}

#[test]
fn counts_a_tab_as_four_spaces() {
    let files = [
        ("tabs.go", "a\n\tb\n\t\tc\n\td\n"),
        ("mixed.go", "a\n\t  b\n"),
    ];
    let repo = repo("indentation-tabs", &files);

    assert_eq!(rows(&repo, &[]), ["8 4.0 tabs.go", "6 3.0 mixed.go"]);
}

#[test]
fn takes_the_average_over_the_lines_with_code() {
    let files = [
        ("blank.py", "a\n\n    b\n\n"),
        ("spaces.py", "a\n            \n    b\n"),
        ("windows.py", "a\r\n    \r\n    b\r\n"),
    ];
    let repo = repo("indentation-lines-with-code", &files);

    assert_eq!(
        rows(&repo, &[]),
        ["4 2.0 blank.py", "4 2.0 spaces.py", "4 2.0 windows.py"]
    );
}

#[test]
fn lists_the_deepest_file_first_and_then_the_highest_average() {
    let files = [
        ("once.py", "a\nb\nc\n    d\n"),
        ("often.py", "a\n    b\n    c\n    d\n"),
        ("deeper.py", "a\nb\nc\n     d\n"),
    ];
    let repo = repo("indentation-order", &files);

    assert_eq!(
        rows(&repo, &[]),
        ["5 1.3 deeper.py", "4 3.0 often.py", "4 1.0 once.py"]
    );
}

#[test]
fn leaves_out_lockfiles_binary_files_and_files_without_indentation() {
    let files = [
        ("code.py", "a\n  b\n"),
        ("flat.txt", "a\nb\n"),
        ("package-lock.json", "{\n    \"a\": 1\n}\n"),
    ];
    let repo = repo("indentation-leaves-out", &files);
    fs::write(repo.0.join("image.bin"), b"\x89PNG\0\n    a\n").unwrap();
    repo.git(&["add", "image.bin"]);

    assert_eq!(rows(&repo, &[]), ["2 1.0 code.py"]);
}

#[test]
fn takes_a_limit_and_paths() {
    let files = [
        ("a/one.py", "a\n   b\n"),
        ("a/two.py", "a\n  b\n"),
        ("b/three.py", "a\n    b\n"),
    ];
    let repo = repo("indentation-limits", &files);

    assert_eq!(rows(&repo, &["--top", "1"]), ["4 2.0 b/three.py"]);
    assert_eq!(rows(&repo, &["a"]), ["3 1.5 a/one.py", "2 1.0 a/two.py"]);
}

#[test]
fn says_so_when_no_file_is_indented() {
    let repo = repo("indentation-nothing", &[("flat.txt", "a\nb\n")]);

    assert_eq!(
        stdout(&repo.run(&["indentation"])),
        "No file is indented.\n"
    );
    assert_eq!(stdout(&repo.run(&["indentation", "--json"])), "[]\n");
}
