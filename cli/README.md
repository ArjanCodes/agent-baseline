# code-metrics

A command-line tool that measures code quality from a repository's files
and git history, so a coding agent knows where to look first. It only
reads, and prints each list worst first.

The name is a working one, and there is no release yet: build it from
this folder.

## Use

Run it inside a git repository. It looks at the current folder and
below.

```sh
code-metrics hotspots                 # the 20 worst files of the last year
code-metrics hotspots --top 5 src     # the 5 worst under src/
code-metrics hotspots --since "3 months ago" --json
code-metrics coupling                 # the 20 pairs that most belong together
```

| Command | What it lists |
| --- | --- |
| `hotspots` | The files that are long and change often: commits since `--since` × lines. |
| `coupling` | The pairs of files that change in the same commits: how many commits since `--since` changed both, and for each file how many changed it without the other. The score is the shared commits × the share of the pair's commits that changed both, so a file that changes in almost every commit doesn't lead the list with every other file. A pair needs 3 shared commits (`--min-shared`). A commit that changed more than 30 files (`--max-files`) is left out: a rename or a reformat says nothing about which files belong together. |

No report lists lockfiles or binary files.

`code-metrics help <command>` shows a command's options.

## Develop

It needs Rust (`cargo`, with `rustfmt` and `clippy`) and `git`.

```sh
cargo run -- hotspots        # run it from this folder
bash ../bin/check-cli.sh     # format, lint and tests: what CI runs
```

- `src/main.rs` is the command line: one subcommand per report.
- `src/git.rs` reads the repository through the `git` program.
- `src/files.rs` says which files the reports leave out.
- Each report has its own file, as `src/hotspots.rs`, with its options
  and its `run`.
- `tests/reports/` runs the binary against throwaway repositories. Its
  `main.rs` names a file per report, and `repo.rs` makes the
  repositories.

A new report gets a file in `src/`, a line in `Command` in `main.rs`, a
file in `tests/reports/` and a row in the table above.

## Known limits

- A file counts under the name it has now: the commits before a rename
  are not added.
- Generated files count like any other, unless they are lockfiles.
- `coupling` sees two files as a pair only when one commit changes both.
  Files that always change one commit after the other don't show, and
  with one commit per PR, all the files of a PR count as changed
  together.
- `coupling` lists only files that exist now, and counts a commit's
  files in the whole repository, also when it looks at one folder.
