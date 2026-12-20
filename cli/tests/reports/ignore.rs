//! The ignore file: the files of its own a project tells every report to
//! skip.

use crate::repo::{Repo, stdout};
use std::process::Output;

const NOW: &str = "now";

/// The paths in a table of `hotspots`.
fn paths(output: &Output) -> Vec<String> {
    let table = stdout(output);
    let rows = table.lines().skip(1);
    rows.map(|row| row.split_whitespace().last().unwrap().to_owned())
        .collect()
}

#[test]
fn no_report_lists_a_file_the_ignore_file_names() {
    let repo = Repo::new("ignore-reports");
    let files = ["src/app.py", "src/lib.py", "generated/api.py", "style.css"];
    for file in files {
        repo.write(NOW, file, "a\n    b\n");
    }
    for _ in 0..3 {
        repo.change(NOW, &files);
    }
    let reports = ["hotspots", "coupling", "indentation", "without-tests"];
    for report in reports {
        let output = stdout(&repo.run(&[report]));
        assert!(output.contains("generated/api.py"), "{report}: {output}");
        assert!(output.contains("style.css"), "{report}: {output}");
    }

    repo.write(NOW, ".code-metricsignore", "generated/\n*.css\n");
    for report in reports {
        let output = stdout(&repo.run(&[report]));
        assert!(output.contains("src/app.py"), "{report}: {output}");
        assert!(!output.contains("generated/api.py"), "{report}: {output}");
        assert!(!output.contains("style.css"), "{report}: {output}");
    }
}

#[test]
fn takes_the_patterns_of_a_gitignore() {
    let repo = Repo::new("ignore-patterns");
    let files = [
        "main.py",
        "src/main.py",
        "src/docs/guide.md",
        "src/a.css",
        "src/keep.css",
    ];
    repo.change(NOW, &files);
    let patterns = "# what the reports skip\n/main.py\ndocs/\n*.css\n!keep.css\n";
    repo.write(NOW, ".code-metricsignore", patterns);

    assert_eq!(
        paths(&repo.run(&["hotspots"])),
        [".code-metricsignore", "src/keep.css", "src/main.py"]
    );
}

#[test]
fn holds_in_a_folder_below_the_root_too() {
    let repo = Repo::new("ignore-folders");
    repo.change(NOW, &["src/app.py", "src/old.py", "src/sub/new.py"]);
    repo.change(NOW, &["lib/old.py", "lib/sub/new.py"]);
    repo.write(NOW, ".code-metricsignore", "old.py\n");
    repo.write(NOW, "src/.code-metricsignore", "new.py\n");

    assert_eq!(
        paths(&repo.run(&["hotspots", "src", "lib"])),
        ["lib/sub/new.py", "src/.code-metricsignore", "src/app.py"]
    );
    assert_eq!(
        paths(&repo.run_in("src", &["hotspots"])),
        [".code-metricsignore", "app.py"]
    );
}
