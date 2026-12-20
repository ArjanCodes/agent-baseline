#!/bin/sh
# Puts the baseline in a repository: the shared skills, and the files that
# are the repository's own, made from their templates. Run it from the root
# of that repository, with the baseline cloned anywhere:
#   sh <baseline>/bin/install.sh
# It overwrites nothing: what is already there stays, and is listed as
# kept. So running it again is safe.
baseline=$(cd "$(dirname "$0")/.." && pwd)
skills=$baseline/.agents/skills
root=$(git rev-parse --show-toplevel 2>/dev/null) || root=
if [ "$root" != "$(pwd -P)" ]; then
  echo "install.sh: run it from the root of the repository that gets the skills." >&2
  exit 1
fi
if [ "$root" = "$(cd "$baseline" && pwd -P)" ]; then
  echo "install.sh: this is the baseline itself." >&2
  exit 1
fi

# put <file or folder of the baseline> <where it goes here>
put() {
  if [ -e "$2" ] || [ -L "$2" ]; then
    echo "kept   $2"
    return
  fi
  mkdir -p "$(dirname "$2")"
  cp -R "$1" "$2"
  echo "added  $2"
}

for skill in "$skills"/*/; do
  skill=$(basename "$skill")
  # The project skill here is the baseline's own.
  [ "$skill" = project ] || put "$skills/$skill" ".agents/skills/$skill"
done
put "$skills/guidelines/templates/project.md" .agents/skills/project/SKILL.md
put "$skills/guidelines/templates/settings.yml" .agents/settings.yml
put "$skills/guidelines/templates/roadmap.md" docs/roadmap.md
put "$skills/guidelines/templates/decisions.md" docs/decisions.md
put "$skills/release/templates/changelog.md" CHANGELOG.md
put "$baseline/AGENTS.md" AGENTS.md
put "$baseline/CLAUDE.md" CLAUDE.md

# For a tool that only looks in .claude/skills.
if [ -e .claude/skills ] || [ -L .claude/skills ]; then
  echo "kept   .claude/skills"
elif mkdir -p .claude && ln -s ../.agents/skills .claude/skills 2>/dev/null; then
  echo "added  .claude/skills"
else
  echo "install.sh: could not link .claude/skills to .agents/skills: copy the folder there." >&2
fi

if ! grep -qxF '.worktrees/' .gitignore 2>/dev/null; then
  # A last line without its newline would swallow the first line added.
  [ -z "$(tail -c 1 .gitignore 2>/dev/null)" ] || echo >>.gitignore
  printf '# Worktrees made by hand (see the guidelines skill)\n.worktrees/\n' >>.gitignore
  echo "added  .worktrees/ to .gitignore"
fi
