# Decisions

Decisions that shaped the [roadmap](roadmap.md) or the product, newest
first, with the reason for each. How something works goes in the
[README](../README.md); this file is for the order of the work and the
choices behind it.

Add an entry when the plan changes: what was decided, why, and what moved.

## 2026-12-23: The skills get releases, and one pin decides the workflow and the skills

Repos that sync took the skills from `main`, so a change reached all of
them within a day, with `skills.updates: merge` before anyone read it
there. Now the baseline has releases, `vX.Y.Z`, and a repo pins the sync
workflow to a release's commit. Without `skills.ref`, the workflow takes
the skills from its own commit, so that one pin decides both, and
Dependabot proposes the next release as a PR. A pin to a commit rather
than a tag, because a commit can't move. `skills.ref` stays for a
branch, tag or commit of the repo's choosing.

The sync also got stricter about its token: the settings check, the only
baseline code it runs, has a job of its own that can only read, and the
job that writes copies files and runs none.

## 2026-12-21: Which kind of test to write is guidance, not a rule

The skills now name the kinds of tests (integration, end-to-end,
snapshot, property-based and others) and when each fits, in a reference
file of the `guidelines` skill that an agent reads when it writes a test
(#29). An ordered rule in `guidelines` itself, as #28 proposed, was too
strict for the repos that sync: it made a unit test the last choice,
asked for tools many projects don't have, which would turn small changes
into new dependencies, and clashed with writing tests in the style of
the ones already there. As a reference it costs nothing for the agents
that don't write a test, and the project's own tests keep the last word.

## 2026-12-21: Which reports `code-metrics` gets next

The roadmap names eight more reports, in the order of what each needs.
Duplicated code, where the fixes land, and suppressions need only git
and the text of the files, as the first four reports do, so they work
for any language now. Before and after a change builds on the reports
that exist, and gets better with each one. Complexity per function and
the dependencies between files need a parser per language, so they wait
for tree-sitter. Coverage and reverts read something from outside the
repository (a coverage report, GitHub), which is new for the tool, and
come last.

The release and the skill stay ahead of all of them: a report that
nobody can install, and no agent knows when to run, helps nobody.

## 2026-12-20: The baseline uses its own skills

This repo gets a `project` skill, a roadmap and decisions of its own, so
the skills also guide the work on the skills and on `code-metrics`.
Until now those files were the templates other repos start from, and an
agent working here had no project skill to read. The templates moved
into the skills' `templates/` folders, and `bin/install.sh` makes a
repo's own files from them. The sync already skipped `project`, so repos
that sync see no difference.

## 2026-12-20: Code metrics come from a command-line tool in this repo, in Rust

The baseline measures code quality with a tool of its own,
`code-metrics`, in `cli/`. It lives here and not in a repo of its own
because a skill and the command it calls change together. It is written
in Rust for one binary without a runtime, and for tree-sitter, which
lets it measure any language later. People who use it get a ready-made
binary, so they need no Rust.

It prints lists, worst first, and sets no thresholds: the numbers tell
an agent where to look, and a limit belongs in the project's own linter.
The skill that uses it is optional, as `site-audit` is, and waits for
the first release.
