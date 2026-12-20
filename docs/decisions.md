# Decisions

Decisions that shaped the [roadmap](roadmap.md) or the product, newest
first, with the reason for each. How something works goes in the
[README](../README.md); this file is for the order of the work and the
choices behind it.

Add an entry when the plan changes: what was decided, why, and what moved.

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
