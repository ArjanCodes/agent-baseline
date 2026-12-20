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
```

| Command | What it lists |
| --- | --- |
| `hotspots` | The files that are long and change often: commits since `--since` × lines. Lockfiles and binary files are left out. |

`code-metrics help <command>` shows a command's options.

## Develop

It needs Rust (`cargo`, with `rustfmt` and `clippy`) and `git`.

```sh
cargo run -- hotspots        # run it from this folder
bash ../bin/check-cli.sh     # format, lint and tests: what CI runs
```

- `src/main.rs` is the command line: one subcommand per report.
- `src/git.rs` reads the repository through the `git` program.
- Each report has its own file, as `src/hotspots.rs`, with its options
  and its `run`.
- `tests/` runs the binary against throwaway repositories.

A new report gets a file in `src/`, a line in `Command` in `main.rs`, a
file in `tests/` and a row in the table above.

## Known limits

- A file counts under the name it has now: the commits before a rename
  are not added.
- Generated files count like any other, unless they are lockfiles.
