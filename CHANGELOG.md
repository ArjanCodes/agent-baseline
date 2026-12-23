# Changelog

<!-- Newest first. One section per release, written for the people using
     the project: `## X.Y.Z — <day> <Month> <year>`, then one `- ` line per
     change. The release skill says how. -->

## 1.0.0 — 23 December 2026

- **Releases to pin.** A repo pins the sync workflow to a release's commit (`uses: …/sync-skills.yml@<commit> # v1.0.0`), and the skills come from that same commit. Dependabot proposes the next release as a PR, and `skills.updates: merge` merges only what the pinned release holds. `skills.ref` still picks another branch, tag or commit.
- **A daily sync of the shared skills** into every repo that uses them, as a PR that lists what changed. It checks the settings, keeps the repo's own skills, removes ones it ignores, fails when the repo's CI calls a script path that would go, and approves the checks on its own PR. With `skills.updates: merge` it merges that PR itself. Only the steps that talk to GitHub get its token, and its actions are pinned to commits.
- **Settings per project** in `.agents/settings.yml`: which skills to use, whether the agent shows a plan first, where you review, who merges, and what may merge without review.
- **Seven shared skills:** `guidelines` (worktrees, issues, PRs, tests and merging), `housekeeping` (a short pass before every change and a weekly report-only full pass), `ui-consistency`, `architecture`, `release`, `site-audit` and `unattended-work` (nightly runs that take small issues and merge only low-risk work). Plus a `project` skill you fill in.
- **An install script**, `bin/install.sh`, that adds the skills and makes your own files from templates without overwriting anything.
- Plus smaller improvements to wording and security, and fixes.
