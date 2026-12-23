# Roadmap

The order of the work. Why it is in this order, and when that changed, is
in [decisions.md](decisions.md). Concrete work is tracked in GitHub issues;
an item that has one shows its number.

Where we are (21 December 2026): the skills work and sync into other
repos, and the baseline now works by them itself. `code-metrics` has
four reports. Next come its release and the skill that uses it, then
more reports.

Finished items are kept to one line, with the PRs where the details are.
How things work is in the [README](../README.md).

## 1. The skills

- [x] **The skills, their settings and the daily sync** (#1 to #31).
- [ ] **Versioned releases.** (#49) Repos pin a release of the
      skills instead of following `main`, and get the next one from
      Dependabot.

## 2. The baseline uses its own skills — done

- [x] **A `project` skill of its own, with the templates moved and an
      install script** (#37).

## 3. Code metrics

- [x] **A first report, `hotspots`** (#35).
- [x] **Change coupling, `coupling`** (#41).
- [x] **Indentation depth, `indentation`** (#42).
- [x] **Source that changes without tests, `without-tests`** (#43).
- [ ] **Ready-made binaries.** (#33) Running the tool needs no Rust: a
      release per platform, and `npx` for a pinned version.
- [ ] **The skill.** (#34) An optional skill tells an agent when to run
      the tool and what to do with its lists, first in the housekeeping
      full pass.

More reports, in the order of what they need. The first three need only
git and the text of the files, as the reports so far do:

- [ ] **Duplicated code.** The blocks of lines that repeat, in one file
      or across files. It compares lines, so it works for any language.
- [ ] **Where the fixes land.** The files that most often change in
      commits that fix or revert something, by the commit's message,
      next to all their commits.
- [ ] **Suppressions and notes.** Per file, the lint rules switched off
      in a comment (`noqa`, `eslint-disable`, `#[allow]`) and the `TODO`
      and `FIXME` notes, the oldest first.
- [ ] **Before and after a change.** For the files a change touched,
      what each report said before and what it says after: did the
      change make them better or worse?

These need a parser per language (tree-sitter):

- [ ] **Complexity per function.** The functions with the most
      branches, the longest ones, and those with the most parameters.
      The parser also lets `indentation` tell nested data from nested
      code, and `without-tests` see a test inside a source file.
- [ ] **Dependencies between files.** From the imports: the files that
      import each other in a circle, the files most others depend on,
      and the `coupling` pairs with no import between them.

These read something from outside the repository:

- [ ] **Hotspots without coverage.** Reads the coverage report that a
      project's tests write, and lists the files that change often and
      that the tests reach least.
- [ ] **Reverts per category of unattended merge.** Reads GitHub: which
      kinds of change that merged without review were undone later.

## Later

- The weekly housekeeping pass and the nightly unattended run, scheduled
  for this repo.
