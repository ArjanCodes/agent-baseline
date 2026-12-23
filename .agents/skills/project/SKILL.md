---
name: project
description: What this project is and how it's built — its commands (install, checks, run, updates, audit), its security questions, how it's released, and its gotchas. Read it with the guidelines skill before any work in this repo; the other skills point here for the project's own details.
---

# Agent baseline

The skills that other repos copy from here and keep up to date, and
`code-metrics`, a command-line tool that measures code quality. The
skills are Markdown and POSIX shell in `.agents/skills/`. The tool is
Rust, in `cli/`.

## This repo is the baseline

- The shared skills are edited here: every skill but this one. The rule
  in the `guidelines` skill against editing them holds in every other
  repo.
- A change to a shared skill reaches the repos that sync from `main`
  within a day of its merge, and those that pin a release with the next
  release they take. So a skill never asks for
  something those repos can't get yet, such as a tool without a release.
- A shared skill works in any repo. It names no language, framework or
  coding agent, and asks the `project` skill for what differs per
  project. Its scripts install nothing.
- `AGENTS.md`, `CLAUDE.md` and the shared skills are copied into other
  repos as they are, so nothing about this repo goes in them.
- The files a repo owns start from templates: `project.md`,
  `settings.yml`, `roadmap.md` and `decisions.md` in
  `.agents/skills/guidelines/templates/`, and `changelog.md` in
  `.agents/skills/release/templates/`. `bin/install.sh` copies them. The
  ones in this repo (this skill, `.agents/settings.yml`, `docs/`,
  `CHANGELOG.md`) are its own.
- When a shared skill names a new section of the `project` skill, add
  the section to the template: `bin/check.sh` fails until a new install
  has it.
- This repo has no website and no UI. The `site-audit` and
  `ui-consistency` skills are here as their source: skip their steps.

## Setup

- Nothing to install: `cargo` fetches the tool's dependencies when it
  first builds.
- The dependency manifest: `cli/Cargo.toml`, with `cli/Cargo.lock`.
- The checks need `yq`, `jq`, `shellcheck`, `node` and `cargo` with
  `rustfmt` and `clippy`. They install none of them.

## Checks

CI runs these too. Run the ones for the parts you touched.

- `bash bin/check.sh`: the skills. Their frontmatter, references and
  settings, `shellcheck` on every script, and the script tests in
  `tests/scripts.sh`.
- `bash bin/check-cli.sh`: the tool. `cargo fmt --check`, `clippy` and
  its tests.

## Run

- A skill's script: run it in a throwaway repository, as
  `tests/scripts.sh` does, never against this one's issues and PRs.
- An install: `git init` a folder outside this checkout and run
  `sh <this checkout>/bin/install.sh` there.
- The tool: `cargo run -- hotspots` in `cli/`. `cli/README.md` has the
  rest.

## Upkeep

- What has a newer version: `cargo update --dry-run --verbose` in
  `cli/`.
- Known vulnerabilities: no command yet. Dependabot alerts are off for
  this repo and `cargo-audit` is not installed. Say so in the summary of
  a full pass.

## Security

- `sync-skills.yml` runs in every repo that calls it, with the right to
  write its contents, PRs and actions. Can a setting, a skill's name or
  a ref make it write outside `.agents/skills/`, or merge a PR it did
  not open? Does code from the baseline checkout run in the `sync` job,
  or the token reach a step that doesn't talk to GitHub?
- Every action a workflow uses is pinned to a commit, with its version
  as a comment. Dependabot proposes the next one.
- The skills are instructions agents follow, and their scripts are
  commands agents run, in every repo that syncs. Does a change let more
  merge without review there, or let an agent do more than before?
- `bin/install.sh` writes into someone else's repo. Can it overwrite or
  delete what was there?
- `code-metrics` passes its arguments to `git`. Can one be read as an
  option or reach a shell?

## Release

- The skills are released as `vX.Y.Z`, by the `release` skill. The
  release workflow is `release.yml`: on a tag on `main`, it makes the
  GitHub release from that version's section of `CHANGELOG.md`.
- What counts for the version is what changes for the repos that sync:
  the shared skills, their scripts and settings, `sync-skills.yml`,
  `AGENTS.md`, `CLAUDE.md` and `bin/install.sh`. A change to `cli/`
  alone is no release of the skills.
- **Major** when a repo that syncs must change something to keep working:
  a setting renamed or with a new meaning, a script's path or arguments,
  what `sync-skills.yml` needs from its caller.
- A repo pins `uses: …/sync-skills.yml@<commit> # vX.Y.Z`, and without
  `skills.ref` the skills come from that commit: a release is the
  workflow and the skills together.
- Published releases are immutable once the repo turns that on: a
  release that went wrong gets the next patch version, never the same
  number again.
- The tool gets its own releases, tagged `cli-vX.Y.Z`, so a tag of the
  tool is not taken for a version of the skills. Its release workflow
  does not exist yet.

## Unattended work

- Always for review here: everything under `.agents/skills/` but this
  skill, `bin/install.sh`, `AGENTS.md` and `CLAUDE.md`. A mistake in
  them reaches every repo that syncs or installs.
- Changes to `cli/`, `tests/`, `docs/` and this skill follow the
  settings.

## Architecture

- The parts and where they live: a skill in `.agents/skills/<skill>/`
  (`SKILL.md`, its scripts, `references/` and `templates/`), the tool in
  `cli/`, this repo's own checks and the install in `bin/`, the script
  tests in `tests/scripts.sh`, and the workflows in `.github/workflows/`.
- Entry points and boundaries: `AGENTS.md` (how an agent finds the
  skills), `bin/install.sh` (a first install), `sync-skills.yml` (a
  reusable workflow that other repos call), `.agents/settings.yml` (read
  only through `settings.sh`), and `cli/src/main.rs`.
- The concepts, in the project's words: baseline, shared skill, the
  `project` skill, settings, sync, install, full pass and short pass,
  unattended run, report.
- The flows that matter most: a first install, the daily sync into
  another repo, an agent picking a skill for its task, and a run of
  `code-metrics`.

## Gotchas

- `upkeep.sh` lists `site-audit`'s reference to "Website" in this skill
  as broken: this repo is no website, so the section is left out on
  purpose. File no issue for it (`check-skill-refs.sh`).
