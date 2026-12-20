# Roadmap

The order of the work. Why it is in this order, and when that changed, is
in [decisions.md](decisions.md). Concrete work is tracked in GitHub issues;
an item that has one shows its number.

Where we are (20 December 2026): the skills work and sync into other
repos, and the baseline now works by them itself. `code-metrics` has its
first reports. Next come its release and the skill that uses it.

Finished items are kept to one line, with the PRs where the details are.
How things work is in the [README](../README.md).

## 1. The skills — done

- [x] **The skills, their settings and the daily sync** (#1 to #31).

## 2. The baseline uses its own skills — done

- [x] **A `project` skill of its own, with the templates moved and an
      install script** (#37).

## 3. Code metrics

- [x] **A first report, `hotspots`** (#35).
- [ ] **Change coupling.** (#38) The pairs of files that change in the
      same commits.
- [ ] **Indentation depth.** (#39) How deep each file is indented: a
      rough signal for complexity that needs no parser.
- [ ] **Source that changes without tests.** (#40) The source files that
      often change in commits where no test file changes.
- [ ] **Ready-made binaries.** (#33) Running the tool needs no Rust: a
      release per platform, and `npx` for a pinned version.
- [ ] **The skill.** (#34) An optional skill tells an agent when to run
      the tool and what to do with its lists, first in the housekeeping
      full pass.
- [ ] **More reports.** Before and after for the files a change
      touched, complexity per function, and the reverts per category of
      unattended merge.

## Later

- The weekly housekeeping pass and the nightly unattended run, scheduled
  for this repo.
