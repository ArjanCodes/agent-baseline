# Agent baseline

A starting point for working with a coding agent: seven skills that tell the agent how the work goes in your repo, and one for what your project is. They cover worktrees, issues, PRs, code quality, a consistent UI, releases, documenting and reviewing the architecture, auditing a website and work that runs without you watching.

This is the setup I use in my own projects, with the project-specific parts taken out. The skills name no particular coding agent, so they work with any that can read files and run commands.

## The other half: you

This repo holds instructions for the agent. But working with a coding agent changes your work too: you decide more, review more and try more, and you write less code by hand. That human side is what [The Coding Agent Guide](https://www.arjancodes.com/agentguide) covers: the principles to judge the agent's work against, the moments where you act, and the decisions that stay yours. It's a free PDF, and it points back here for the agent's side.

## What's inside

| File | What it's for |
| --- | --- |
| `AGENTS.md` | Points any agent at the skills. |
| `.agents/skills/guidelines` | How the work goes: a worktree per job, existing dependencies first, issues, merging, writing down lessons and gotchas. |
| `.agents/skills/housekeeping` | The questions to ask of every change before it's done, and a weekly full pass that changes nothing and files issues for what needs fixing. |
| `.agents/skills/ui-consistency` | The questions for a change to what people see: shared controls, theme colours, the same sizes, states and wording. |
| `.agents/skills/architecture` | Writing and updating `docs/architecture.md` (text and Mermaid diagrams, from the code), and reviewing the design for improvements. |
| `.agents/skills/release` | Writing the release notes, tagging and checking the release. |
| `.agents/skills/site-audit` | Measuring a built website: speed, accessibility, SEO, broken links and security headers. |
| `.agents/skills/unattended-work` | Scheduled and background runs: which issues the agent picks up, which PRs may merge without review, and which always wait for you. |
| `.agents/skills/project` | What your project is: its commands, security questions, release details and gotchas. The only skill you fill in; the others point to it. The install makes yours from a template. |
| `.agents/settings.yml` | Your choices about the skills: which ones you use, how involved you are, and what may merge without you. Optional: it starts out as the defaults ([Settings](#settings)). |
| `bin/install.sh` | Puts the skills in your repo and makes the files that are yours from their templates ([How to use it](#how-to-use-it)). |
| `.github/workflows/sync-skills.yml` | Keeps the seven shared skills up to date in your repos (see below). |
| `.github/workflows/release.yml` | Makes a release of the skills from a `vX.Y.Z` tag, with its notes from `CHANGELOG.md`. Not for copying: your project makes releases its own way. |
| `.github/workflows/check.yml`, `bin/check.sh`, `tests/` | Check the skills and test their scripts on every PR to the baseline itself (`bash bin/check.sh`). Not for copying: your repo has its own CI. |
| `cli/`, `bin/check-cli.sh` | A start on `code-metrics`, a command-line tool that measures code quality from a repo's files and git history ([its README](cli/README.md)). No skill uses it yet, and it is not for copying. |
| `docs/roadmap.md`, `docs/decisions.md` | The plan and the reasons behind it. The install starts yours from templates. |
| `CHANGELOG.md` | Where the release notes go. The install starts yours from a template. |

The skills use the open Agent Skills format: one folder per skill, with a `SKILL.md` that starts with a `name` and a `description` saying when to use it. An agent that loads skills by itself picks the right one from the description. Any other agent finds them through `AGENTS.md`. Each `SKILL.md` stays short: fixed steps are scripts in the skill's folder, and detail that only some tasks need is in its `references/` and `templates/`, which the agent reads when a step points there. The scripts need `git`, `gh` and `jq`, and [`yq`](https://github.com/mikefarah/yq) once `.agents/settings.yml` holds a setting. The `site-audit` and `architecture` scripts also use `npx` and `node` (Node.js), and `site-audit` uses `curl`. The scripts install nothing: one that lacks a tool stops and names it, and `sh .agents/skills/guidelines/setup.sh` says whether `jq` and `yq` are there.

Two files exist only for tools that look in their own place: `.claude/skills` is a symlink to `.agents/skills`, and `CLAUDE.md` imports `AGENTS.md`. Delete them if you don't need them, or add the same for your tool.

The baseline works by its own skills. So its `project` skill, `.agents/settings.yml`, `docs/` and `CHANGELOG.md` are its own, and the install leaves them here. Yours start from the templates in `.agents/skills/guidelines/templates/` and `.agents/skills/release/templates/`.

## How to use it

The quickest way is to ask your agent, from inside your own repo:

> Clone https://github.com/ArjanCodes/agent-baseline to a temporary folder and run its `bin/install.sh` from the root of this repo. Then fill in the `project` skill for this work. See what you need to keep of the files and skills the install kept, and put it in `project`. Then set up the workflow that keeps the shared skills up to date, as its README says under "Keep the skills up to date".

Or do it by hand:

```sh
git clone https://github.com/ArjanCodes/agent-baseline /tmp/agent-baseline
sh /tmp/agent-baseline/bin/install.sh
```

Run the second line from the root of your repo. It adds the seven shared skills, `AGENTS.md`, `CLAUDE.md`, the `.claude/skills` link and a line for `.worktrees/` in `.gitignore`. It makes the files that are yours from templates: the `project` skill, `.agents/settings.yml`, `docs/roadmap.md`, `docs/decisions.md` and `CHANGELOG.md`. It overwrites nothing and lists what it kept, so running it again is safe. When it kept an `AGENTS.md` of yours, add the baseline's text to it.

On Windows, enable symlinks in Git (`git config core.symlinks true`) first, or copy `.agents/skills` to `.claude/skills` afterwards.

Then fill in the `project` skill: replace everything in `<angle brackets>`, and delete the sections you don't need. The other skills stay as they are, so they can be kept up to date (below).

1. At the top, a few lines about what the project is.
2. Its install, check, run, update and audit commands, and its own security questions.
3. How a release is made, or drop the `release` skill. To drop a skill, delete its folder and name it under `skills.ignore` in `.agents/settings.yml`, so an update doesn't bring it back.
4. Under "Architecture", where the project's parts live and the flows that matter most, or delete the section and let the agent find them.
5. The "Website" section if the project is a website. If it isn't, delete that section and drop the `site-audit` skill. If it has no UI, drop the `ui-consistency` skill.
6. Under "Unattended work", what may merge without review and what always waits for you, against the categories in `.agents/skills/unattended-work/references/categories.md` and "Always for review" in `unattended-work`. Create the labels the skills use with `sh .agents/skills/guidelines/labels.sh`. If every PR should wait for you, delete the section: nightly runs still open PRs, but merge none. If you want no unattended runs at all, also drop the `unattended-work` skill.
7. Go through `.agents/settings.yml` and change what you'd like to be different ([Settings](#settings)): whether you see a plan first, where you review the work, who merges, and what may merge without review.
8. Schedule the housekeeping full pass once a week at night, before the nightly unattended run. It only reads and files issues, so it needs no right to push. Its summary is where security problems go, so send it somewhere you read.
9. Set up the workflow that keeps the shared skills up to date ([below](#keep-the-skills-up-to-date)). This is recommended: without it, the copies never get the baseline's improvements.
10. Start working. When the agent gets something wrong and would again, add a line under "Gotchas" in the `project` skill.

## Settings

`.agents/settings.yml` holds your choices about the skills. It starts as comments that show each setting and its default; take the `# ` off a line to change it. `sh .agents/skills/guidelines/settings.sh` prints the settings in effect.

| Setting | Values | Default |
| --- | --- | --- |
| `skills.baseline` | `owner/repo` of the baseline | `ArjanCodes/agent-baseline` |
| `skills.ref` | a branch, tag or commit | the commit the sync workflow runs from |
| `skills.use` | `all`, or a list of skills | `all` |
| `skills.ignore` | a list of skills | `[]` |
| `skills.updates` | `review`, `merge` | `review` |
| `branch` | a branch | `main` |
| `merge-method` | `merge`, `squash`, `rebase` | `merge` |
| `involvement.plan` | `never`, `larger`, `always` | `never` |
| `involvement.review` | `on-pr`, `before-pr`, `all-but-low-risk` | `on-pr` |
| `involvement.merge` | `agent`, `maintainer` | `agent` |
| `unattended.merge-without-review` | `all`, `none`, or a list of categories | `[dependencies, typos, links, accessibility, bug-fixes, tests, lessons, reverts]` |
| `unattended.prs-per-run` | a whole number | `5` |
| `unattended.review-queue` | a whole number | `5` |
| `unattended.max-lines` | a whole number | `300` |
| `unattended.max-lines-unreviewed` | a whole number | `100` |

The scripts stop when the file is not valid YAML, or holds a setting or a value they don't know: a default could allow more than you meant.

### Which skills

`skills.use` is `all` or a list of names, and `skills.ignore` names the shared skills you don't want. The other skills skip the steps an ignored one would do. `guidelines` is always used: the rest build on it. `skills.baseline` and `skills.ref` say where the shared skills come from, and `skills.updates` whether their update PR waits for you (`review`, the default) or merges itself (`merge`) ([below](#keep-the-skills-up-to-date)).

### How involved you are

| Setting | Values |
| --- | --- |
| `involvement.plan` | `never` (the default): the agent builds. `larger`: it shows you a plan and waits for your go when a change spans several parts, adds a dependency, changes stored data or leaves a design choice open. `always`: a plan before every change. |
| `involvement.review` | `on-pr` (the default): the agent opens a PR when the work is done, and merges it when you tell it to. `before-pr`: it stops when the work is done, you try it in the worktree, and it opens and merges a PR when you ask for one. `all-but-low-risk`: you review every PR but the low-risk ones. A PR that fits a category below merges once CI passes, and the rest wait for you. |
| `involvement.merge` | `agent` (the default): the agent merges an approved PR once CI passes. `maintainer`: you merge every PR yourself, in unattended runs too. |

`branch` is the branch work starts from and merges into, `main` unless you say otherwise. `merge-method` is how a PR lands on it: `merge` (a merge commit, the default), `squash` or `rebase`. Pick one your repo allows on GitHub. With `rebase`, every commit of a PR lands on the branch by itself, so each should pass the checks, and undoing a PR means reverting all of them.

### What merges without review

`unattended.merge-without-review` lists the kinds of work that merge once CI passes without you looking: in unattended runs, and in your own sessions with `review: all-but-low-risk`. `.agents/skills/unattended-work/references/categories.md` says exactly what each one covers.

- **On by default:** `dependencies` (patch and minor updates), `typos`, `links` (broken ones), `accessibility` (fixes that don't change the look), `bug-fixes` (small, with a test), `tests` (also lint and type errors), `lessons` (gotchas added to your own skills) and `reverts`.
- **Off unless you name them, nothing visible changes:** `docs`, `seo`, `new-tests`, `unused-code`, `refactors` and `performance`.
- **Off unless you name them, something visible or wider changes:** `ui-fixes`, `wording`, `features`, `major-updates` and `new-dependencies`.
- **`none`:** every PR waits for you.
- **`all`:** everything merges once CI passes, except what always waits (below). CI is then the only gate, so this is only as safe as your tests.

Four numbers set how much one unattended run takes on: `prs-per-run` (5), `review-queue` (5: with that many PRs waiting for you, a run opens no more for review), `max-lines` (300: an issue likely to change more is too big for a run) and `max-lines-unreviewed` (100: a PR that changes more waits for review).

### What no setting changes

- These always wait for you, with `all` too: the parts of your project where a mistake costs money or trust, anything about secrets, permissions, tracking or privacy, `.github/` and the build and deploy configuration, the settings file and the rules about approvals and merging, deleting content, data or features, and a result that differs from what the issue asked for. The one way rules reach your repo unreviewed is the shared skills' own update with `skills.updates: merge`. With a pinned release, it only brings what that release holds, and you review the next release in the PR that moves the pin.
- A PR merges only once its checks pass. When no check starts, the agent merges it only if no workflow runs on PRs or on pushes to the PR's branch. So let your CI run on every PR: a workflow that a `paths` or `branches` filter skips reports nothing, and that PR waits for you to merge it by hand. To skip work for some paths, let the workflow start and skip its jobs: a skipped job reports, and counts as passed.
- A release happens only when you ask for one.
- The settings file is yours: an agent changes it only when you ask.

The workflow that keeps the skills up to date also checks the file, and fails on a setting or a value it doesn't know, so a typo doesn't quietly become the default.

## Keep the skills up to date

The seven skills besides `project` are the same in every repo, so they can come from one place: this repo, or your own fork of it. A workflow in your repo copies them over when you move to a new release or change `skills` in the settings, and opens a PR when they changed. You improve a skill once, in the baseline, and every repo gets it. The `project` skill and any skills of your own are never touched.

The baseline has releases, tagged `vX.Y.Z`, with their notes in [CHANGELOG.md](CHANGELOG.md) and on the [releases page](https://github.com/ArjanCodes/agent-baseline/releases). Your repo follows a release: it pins the sync workflow to the release's commit, and the workflow copies the skills from that same commit. One pin decides both, and a new release reaches you as a PR that moves the pin.

1. Fill in the `project` skill as above. A repo that already adapted the skills moves everything it changed in them into `project` first: the update would undo it. The agent can do this: *"Move what this repo changed in the shared skills into the `project` skill, as the agent-baseline README says."*
2. Add `.github/workflows/shared-skills.yml`:

   ```yaml
   name: Shared skills

   on:
     # The skills change only when the pin below or `skills` in the
     # settings does: run then, not on a schedule.
     push:
       branches: [main]
       paths:
         - .github/workflows/shared-skills.yml
         - .agents/settings.yml
     workflow_dispatch:

   concurrency: shared-skills

   jobs:
     sync:
       uses: ArjanCodes/agent-baseline/.github/workflows/sync-skills.yml@<commit> # vX.Y.Z
       permissions:
         contents: write
         pull-requests: write
         actions: write
   ```

   Put in the latest release and its commit, which `gh api repos/ArjanCodes/agent-baseline/commits/vX.Y.Z --jq .sha` prints. The comment names the release for you and for Dependabot (below). A tag (`@vX.Y.Z`) would also work, but a tag can be moved and a commit can't.

   It runs when a change to this file or to `.agents/settings.yml` lands on `main` (use your `branch` if that is another): when Dependabot's PR moves the pin, the skills PR follows within minutes, and a skill you add to `skills.ignore` goes at once. With a release pinned, nothing else can change the skills, so it needs no schedule. `concurrency` keeps two runs from pushing the same branch at the same time.

   It takes every shared skill from that commit, unless `skills` in `.agents/settings.yml` says otherwise: `ignore` for the ones you dropped, `baseline` for your own fork, `ref` for another branch, tag or commit to take the skills from. A workflow from before the settings, with a `skills:` line, keeps working; the settings win where both say something.

3. Add `.github/dependabot.yml`, so a new release arrives as a PR that moves the pin, for you to review:

   ```yaml
   version: 2
   updates:
     - package-ecosystem: github-actions
       directory: /
       schedule:
         interval: weekly
   ```

   If the file is already there, add the `github-actions` entry to its `updates`.

4. Let the workflow open PRs: in the repo's settings, Actions › General, tick "Allow GitHub Actions to create and approve pull requests". Or: `gh api -X PUT repos/<owner>/<repo>/actions/permissions/workflow -f default_workflow_permissions=read -F can_approve_pull_request_reviews=true`. With `skills.updates: merge` and branch protection that requires checks, also tick "Allow auto-merge" under General (`gh api -X PATCH repos/<owner>/<repo> -F allow_auto_merge=true`).
5. Run it once (`gh workflow run shared-skills.yml`) and merge its PR.

Then:

- **Change a shared skill in the baseline**, never in the repo: the next update would undo it. A rule that's only right for one project goes in its `project` skill, which wins. The `guidelines` skill tells the agent this too.
- **The update PR** lists the baseline's commits to your skills since the last update, which it keeps track of in `.agents/skills/.baseline`. A diff that undoes something means someone edited a shared skill in the repo.
- **That file also lists the skills the update copied in.** So a skill you ignore later is removed by the next update, and a skill of your own is left alone. When the baseline gains a skill with the name of one of yours, the update stops and says so: rename yours, or ignore theirs.
- **Your CI may call a shared skill's script** (`node .agents/skills/site-audit/seo-check.mjs dist`). So in the baseline, a script keeps its name, path and arguments; a breaking change gets a new name rather than a rename. The sync checks this too: it fails, naming the workflow and the path, when a path under `.agents/skills/` in your `.github/workflows/` would no longer exist after the update.
- **GitHub holds the workflows of a PR that a workflow opens** until someone approves them, and until they run, required checks can't pass. So the sync approves its PR's runs itself: that's what `actions: write` is for, and without it the sync says which runs it couldn't approve.
- **With `skills.updates: merge`** the workflow merges its PR itself, with your `merge-method`, right after opening it. It merges only a PR it opened itself that holds nothing but its own skill update, never with `involvement.merge: maintainer`, and nothing when the sync fails (an unknown setting, a clash with one of your own skills, a script path your CI uses that would go). With a pinned release, it merges only what that release holds: the next release waits for you in Dependabot's PR. With branch protection that requires checks, it turns on auto-merge, and the PR merges once its checks (approved above) pass. The merge, made with the workflow's token, starts no workflows on your branch.
- **The token stays with the steps that need it.** The workflow checks your settings in a job of its own that can only read. The job that pushes, opens, approves and merges the PR runs no code from the baseline, and only those steps get the token.
- **`@main` instead of a commit** follows the baseline's `main`: the newest workflow, and the skills from the same commit, with no release in between. With `skills.updates: merge`, that reaches your agents without anyone reading it, so pin a release unless the baseline is your own. `main` changes without a push to your repo, so a workflow on `@main` (or with `skills.ref` set to a branch) also needs a schedule under `on:`:

  ```yaml
  schedule:
    - cron: "0 6 * * *"
  ```

## What it assumes

- The code is on GitHub and the agent can use the `gh` CLI.
- CI runs on every pull request.
- Pushing a version tag makes a release.
- You review the work on its PR, and the agent merges it when you say so and CI passes. The [settings](#settings) change where you review and who merges. The one exception is unattended work: nightly runs take small issues and open a PR for each, merging only the low-risk work that `unattended-work` approves in advance and leaving the rest for your review.

## How one change goes

From an issue, in a worktree of its own, through tests, the housekeeping short pass and trying it, to a PR. You review it there, and it merges when you say so and CI passes. The `guidelines` skill has the steps.

## How the skills grow

The baseline is small on purpose. The gotchas section of the `project` skill starts empty, and after a few weeks of work it will be its longest part. When a group of entries is about one kind of work, move it to a skill of its own. The housekeeping full pass checks that every entry is still true.

## License

MIT. See [LICENSE](LICENSE).
