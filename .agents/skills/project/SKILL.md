---
name: project
description: What this project is and how it's built — its commands (install, checks, run, updates, audit), its security questions, how it's released, and its gotchas. Read it with the guidelines skill before any work in this repo; the other skills point here for the project's own details.
---

# <Project name>

<!-- This file belongs to the project: the other skills are the same in
     every repo and point here for what differs. Replace everything in
     <angle brackets>, and delete a section the project doesn't need.
     Where this file says something different from another skill, this
     file wins. -->

<Two or three lines: what the project is, what it's built with, and where
the main parts live.>

## Setup

- Install the dependencies (also in a new worktree): `<install command>`.
- The dependency manifests: `<package.json, pyproject.toml, Cargo.toml>`.

## Checks

Run the ones for the parts you touched. CI runs them too.

- `<format check>`, `<lint>`, `<typecheck>`
- `<tests>`

## Run

- Start the app locally: `<dev command>`, on `<local url or how to open
  it>`.
- <What it takes to reach what you're changing: a test account, seed data,
  a setting.>

## Upkeep

- What has a newer version: `<outdated command>`.
- Known vulnerabilities: `<audit command>`.

## Security

<!-- The places where this project can be misused, read in housekeeping
     question 7 along with the usual ones. -->

- <A place where this project can be misused, and what to ask of it.>

## Release

- The workflow that runs on a version tag: `.github/workflows/<release
  workflow>`.
- What was released works when: <the download installs, or the site
  answers>.

## Unattended work

<!-- For the unattended-work skill. Delete the section if every PR should
     wait for review: runs still open PRs, but nothing merges unreviewed.
     Which categories merge without review, and how much one run takes
     on, are under `unattended` in .agents/settings.yml. -->

- Always for review, here: <the parts where a mistake costs money or
  trust: prices, payments, legal text, sign-in, stored data and its
  migrations>, and <the build and deploy configuration>.
- <Anything this project adds to "Merge without review" or takes out of
  it.>

## Architecture

<!-- For the architecture skill. Delete what it can find on its own. -->

- The parts and where they live: <`apps/web` (the frontend), `server/`
  (the API), `packages/*` …>.
- Entry points and boundaries: <`server/main.py`, the routes in
  `server/api/`, the database schema in `migrations/` …>.
- The concepts, in the product's words: <account, project, invoice …>.
- The flows that matter most: <signing in, placing an order …>.
- Link `docs/architecture.md` from: <`README.md`, under "Development">.

## Website

<!-- For the site-audit skill. Delete if the project isn't a website. -->

- Build: `<build command>`, into `<dist/>`.
- Serve the build: `<preview command>`, on `<local url>`.
- The live site: `https://<your domain>/`.

## Gotchas

<!-- This section fills up as you work. One entry per thing that went
     wrong once and would go wrong again: what happens, why, and what to
     do instead, with the file or function it's about. When a group of
     entries is about one kind of work, give it its own section ("Testing
     the editor") or its own skill. The shape: -->

- <What surprised you>: <why it happens>, so <what to do instead>
  (`<file or function>`).
