# Roadmap

The order of the work. Why it is in this order, and when that changed, is
in [decisions.md](decisions.md). Concrete work is tracked in GitHub issues;
an item that has one shows its number.

Where we are (20 December 2026): the skills work and sync into other
repos, and the baseline now works by them itself. `code-metrics` has its
first report. Next come its release and the skill that uses it.

Finished items are kept to one line, with the PRs where the details are.
How things work is in the [README](../README.md).

## 1. The skills — done

- [x] **The skills, their settings and the daily sync** (#1 to #31).

## 2. The baseline uses its own skills

- [ ] **A `project` skill of its own.** (#36) The templates move into
      the skills, an install script makes a repo's own files from them,
      and this repo gets a real `project` skill, roadmap and decisions.

## 3. Code metrics

- [x] **A first report, `hotspots`** (#35).
- [ ] **Ready-made binaries.** (#33) Running the tool needs no Rust: a
      release per platform, and `npx` for a pinned version.
- [ ] **The skill.** (#34) An optional skill tells an agent when to run
      the tool and what to do with its lists, first in the housekeeping
      full pass.
- [ ] **More reports.** Change coupling, before and after for the files
      a change touched, complexity per function, and the reverts per
      category of unattended merge.

## Later

- The weekly housekeeping pass and the nightly unattended run, scheduled
  for this repo.
