# Agent baseline

A starting point for working with a coding agent: seven skills that tell the agent how the work goes in your repo, and one for what your project is. They cover worktrees, issues, PRs, code quality, a consistent UI, releases, documenting and reviewing the architecture, auditing a website and work that runs without you watching.

This is the setup I use in my own projects, with the project-specific parts taken out. The skills name no particular coding agent, so they work with any that can read files and run commands.

## What's inside

| File | What it's for |
| --- | --- |
| `AGENTS.md` | Points any agent at the skills. |
| `.agents/skills/guidelines` | How the work goes: a worktree per job, existing dependencies first, issues, merging, writing down lessons and gotchas. |
| `.agents/skills/housekeeping` | Eight questions to ask of every change before it's done, and a weekly full pass that changes nothing and files issues for what needs fixing. |
| `.agents/skills/ui-consistency` | The questions for a change to what people see: shared controls, theme colours, the same sizes, states and wording. |
| `.agents/skills/architecture` | Writing and updating `docs/architecture.md` (text and Mermaid diagrams, from the code), and reviewing the design for improvements. |
| `.agents/skills/release` | Writing the release notes, tagging and checking the release. |
| `.agents/skills/site-audit` | Measuring a built website: speed, accessibility, SEO, broken links and security headers. |
| `.agents/skills/unattended-work` | Scheduled and background runs: which issues the agent picks up, which PRs may merge without review, and which always wait for you. |
| `.agents/skills/project` | What your project is: its commands, security questions, release details and gotchas. The only skill you fill in; the others point to it. |
| `.github/workflows/sync-skills.yml` | Keeps the seven shared skills up to date in your repos (see below). |
| `.github/workflows/check.yml` | Checks the skills on every PR to the baseline itself. Not for copying: your repo has its own CI. |
| `docs/roadmap.md`, `docs/decisions.md` | Templates for the plan and the reasons behind it. |
| `CHANGELOG.md` | Where the release notes go. |

The skills use the open Agent Skills format: one folder per skill, with a `SKILL.md` that starts with a `name` and a `description` saying when to use it. An agent that loads skills by itself picks the right one from the description. Any other agent finds them through `AGENTS.md`.

Two files exist only for tools that look in their own place: `.claude/skills` is a symlink to `.agents/skills`, and `CLAUDE.md` imports `AGENTS.md`. Delete them if you don't need them, or add the same for your tool.

## How to use it

The quickest way is to ask your agent, from inside your own repo:

> Copy the skills from https://github.com/ArjanCodes/agent-baseline into this repo and fill in the `project` skill for this work. See what you need to keep of the skills that are already there, and put it in `project`. Then set up the workflow that keeps the shared skills up to date, as its README says under "Keep the skills up to date".

Or do it by hand:

```sh
git clone https://github.com/ArjanCodes/agent-baseline baseline
cp -R baseline/.agents baseline/AGENTS.md baseline/CLAUDE.md baseline/docs baseline/CHANGELOG.md .
mkdir -p .claude && ln -s ../.agents/skills .claude/skills
cat baseline/.gitignore >> .gitignore
```

On Windows, enable symlinks in Git (`git config core.symlinks true`) or copy the folder to `.claude/skills` instead.

Then fill in the `project` skill: replace everything in `<angle brackets>`, and delete the sections you don't need. The other skills stay as they are, so they can be kept up to date (below).

1. At the top, a few lines about what the project is.
2. Its install, check, run, update and audit commands, and its own security questions.
3. How a release is made, or delete the `release` skill.
4. Under "Architecture", where the project's parts live and the flows that matter most, or delete the section and let the agent find them.
5. The "Website" section if the project is a website. If it isn't, delete that section and the `site-audit` skill. If it has no UI, delete the `ui-consistency` skill.
6. Under "Unattended work", what may merge without review and what always waits for you, against the two lists in `unattended-work`. Create the labels it and housekeeping use with `gh label create automerge`, `gh label create too-big` and `gh label create housekeeping`, and the `chore` label the guidelines use with `gh label create chore`. If every PR should wait for you, delete the section: nightly runs still open PRs, but merge none. If you want no unattended runs at all, also delete the `unattended-work` skill.
7. Schedule the housekeeping full pass once a week at night, before the nightly unattended run. It only reads and files issues, so it needs no right to push. Its summary is where security problems go, so send it somewhere you read.
8. Set up the workflow that keeps the shared skills up to date ([below](#keep-the-skills-up-to-date)). This is recommended: without it, the copies never get the baseline's improvements.
9. Start working. When the agent gets something wrong and would again, add a line under "Gotchas" in the `project` skill.

## Keep the skills up to date

The seven skills besides `project` are the same in every repo, so they can come from one place: this repo, or your own fork of it. A workflow in your repo copies them over once a day and opens a PR when they changed. You improve a skill once, in the baseline, and every repo gets it. The `project` skill and any skills of your own are never touched.

1. Fill in the `project` skill as above. A repo that already adapted the skills moves everything it changed in them into `project` first: the update would undo it. The agent can do this: *"Move what this repo changed in the shared skills into the `project` skill, as the agent-baseline README says."*
2. Add `.github/workflows/shared-skills.yml`, listing the skills you use:

   ```yaml
   name: Shared skills

   on:
     schedule:
       - cron: "0 6 * * *"
     workflow_dispatch:

   jobs:
     sync:
       uses: ArjanCodes/agent-baseline/.github/workflows/sync-skills.yml@main
       with:
         skills: guidelines housekeeping ui-consistency architecture release site-audit unattended-work
         # baseline: you/your-fork   (default: ArjanCodes/agent-baseline)
       permissions:
         contents: write
         pull-requests: write
   ```

3. Let the workflow open PRs: in the repo's settings, Actions › General, tick "Allow GitHub Actions to create and approve pull requests". Or: `gh api -X PUT repos/<owner>/<repo>/actions/permissions/workflow -f default_workflow_permissions=read -F can_approve_pull_request_reviews=true`.
4. Run it once (`gh workflow run shared-skills.yml`) and merge its PR.

Then:

- **Change a shared skill in the baseline**, never in the repo: the next update would undo it. A rule that's only right for one project goes in its `project` skill, which wins. The `guidelines` skill tells the agent this too.
- **The update PR** lists the baseline's commits to your skills since the last update, which it keeps track of in `.agents/skills/.baseline`. A diff that undoes something means someone edited a shared skill in the repo.
- **Your CI may call a shared skill's script** (`node .agents/skills/site-audit/seo-check.mjs dist`). So in the baseline, a script keeps its name, path and arguments; a breaking change gets a new name rather than a rename. The sync checks this too: it fails, naming the workflow and the path, when a path under `.agents/skills/` in your `.github/workflows/` would no longer exist after the update.
- A PR that a workflow opens doesn't start other workflows, so CI doesn't run on it. That's fine for skills; if your branch protection requires checks, close and reopen the PR to start them.
- `@main` runs the newest copy of the sync workflow. Pin it to a commit (`@<sha>`) if you'd rather review those changes too.

## What it assumes

- The code is on GitHub and the agent can use the `gh` CLI.
- CI runs on every pull request.
- Pushing a version tag makes a release.
- You review the work and try it before a PR is opened. The agent merges the PR once CI passes. The one exception is unattended work: nightly runs take small issues and open a PR for each, merging only the low-risk work that `unattended-work` approves in advance and leaving the rest for your review.

## How one change goes

From an issue, in a worktree of its own, through tests, the housekeeping short pass and trying it, to your review; then a PR that merges once CI passes. The `guidelines` skill has the steps.

## How the skills grow

The baseline is small on purpose. The gotchas section of the `project` skill starts empty, and after a few weeks of work it will be its longest part. When a group of entries is about one kind of work, move it to a skill of its own. The housekeeping full pass checks that every entry is still true.

## License

MIT. See [LICENSE](LICENSE).
