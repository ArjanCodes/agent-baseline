# Agent baseline

A starting point for working with a coding agent: five skills that tell the agent how the work goes in your repo. They cover worktrees, issues, PRs, code quality, releases, auditing a website and work that runs without you watching.

This is the setup I use in my own projects, with the project-specific parts taken out. The skills name no particular coding agent, so they work with any that can read files and run commands.

## What's inside

| File | What it's for |
| --- | --- |
| `AGENTS.md` | Points any agent at the skills. |
| `.agents/skills/guidelines` | How the work goes: a worktree per job, existing dependencies first, issues, merging, writing down lessons and gotchas. |
| `.agents/skills/housekeeping` | Eight questions to ask of every change before it's done, and a full pass for upkeep. |
| `.agents/skills/release` | Writing the release notes, tagging and checking the release. |
| `.agents/skills/site-audit` | Measuring a built website: speed, accessibility, SEO, broken links and security headers. |
| `.agents/skills/unattended-work` | Scheduled and background runs: which issues the agent picks up, which PRs may merge without review, and which always wait for you. |
| `docs/roadmap.md`, `docs/decisions.md` | Templates for the plan and the reasons behind it. |
| `CHANGELOG.md` | Where the release notes go. |

The skills use the open Agent Skills format: one folder per skill, with a `SKILL.md` that starts with a `name` and a `description` saying when to use it. An agent that loads skills by itself picks the right one from the description. Any other agent finds them through `AGENTS.md`.

Two files exist only for tools that look in their own place: `.claude/skills` is a symlink to `.agents/skills`, and `CLAUDE.md` imports `AGENTS.md`. Delete them if you don't need them, or add the same for your tool.

## How to use it

The quickest way is to ask your agent, from inside your own repo:

> Copy the skills from https://github.com/ArjanCodes/agent-baseline into this repo and adapt them to fit this work. See what you need to keep of the skills that are already there.

Or do it by hand:

```sh
git clone https://github.com/ArjanCodes/agent-baseline baseline
cp -R baseline/.agents baseline/AGENTS.md baseline/CLAUDE.md baseline/docs baseline/CHANGELOG.md .
mkdir -p .claude && ln -s ../.agents/skills .claude/skills
cat baseline/.gitignore >> .gitignore
```

On Windows, enable symlinks in Git (`git config core.symlinks true`) or copy the folder to `.claude/skills` instead.

Then:

1. Open the `guidelines` skill and replace everything in `<angle brackets>`. Add a few lines at the top about what the project is.
2. Put your project's check commands in the `housekeeping` skill, under "Checks", and its own security questions under question 7.
3. Change `release` to how a release is made in your project, or delete it.
4. Delete `site-audit` if the project isn't a website. If it is, fill in the build and preview commands.
5. Go through the two lists in `unattended-work`, "Merge without review" and "Always for review", and make them fit what a mistake costs in your project. Create the label it uses with `gh label create automerge`. If every PR should wait for you, delete the skill and the line about it under "Merging PRs" in the guidelines.
6. Start working. When the agent gets something wrong twice, add a line under "Gotchas" in the guidelines.

## What it assumes

- The code is on GitHub and the agent can use the `gh` CLI.
- CI runs on every pull request.
- Pushing a version tag makes a release.
- You review the work and try it before a PR is opened. The agent merges the PR once CI passes. The one exception is the small, low-risk work that `unattended-work` approves in advance.

## How one change goes

1. Find or file the issue.
2. Get a worktree on a new branch.
3. Build it.
4. Run the housekeeping short pass and the checks.
5. Stop, so the maintainer can review and try it.
6. Open the PR when asked, watch CI, merge on green.
7. Remove the worktree and the branch.

## How the skills grow

The baseline is small on purpose. The gotchas section starts with one entry, and after a few weeks of work it will be the longest part of the file. When a group of entries is about one kind of work, move it to a skill of its own. The housekeeping full pass checks that every entry is still true.

## License

MIT. See [LICENSE](LICENSE).
