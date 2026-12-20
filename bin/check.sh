#!/bin/bash
# shellcheck disable=SC2016
# The check command of this repo: everything CI checks on a PR, but for
# the command-line tool in cli/, which bin/check-cli.sh checks.
#   bash bin/check.sh
# Needs yq, jq, shellcheck, node and git.
status=0
fail() { echo "FAIL: $1"; status=1; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# skill <file> <name>: the file starts with that name and a description.
skill() {
  head -n 1 "$1" | grep -qx -- '---' || { fail "$1 has no frontmatter"; return; }
  front=$(sed -n '2,/^---$/p' "$1")
  echo "$front" | grep -qx "name: $2" || fail "$1: name is not $2"
  echo "$front" | grep -qE '^description: .{20,}' || fail "$1 has no description"
}
for file in .agents/skills/*/SKILL.md; do skill "$file" "$(basename "$(dirname "$file")")"; done
skill .agents/skills/guidelines/templates/project.md project

# The references hold in this repo. It is no website and leaves "Website"
# out of its project skill, so site-audit is left out here. That they hold
# in a new install, with the project template, is a test of install.sh.
mkdir "$tmp/own" && cp -R .agents "$tmp/own/.agents" && rm -rf "$tmp/own/.agents/skills/site-audit"
(cd "$tmp/own" && sh .agents/skills/housekeeping/check-skill-refs.sh --references) ||
  fail "section references"

check=.agents/skills/guidelines/check-settings.sh
sh "$check" || fail "this repo's settings fail the settings check"
sed -nE 's/^# ( *[a-z-]+:.*)$/\1/p' .agents/skills/guidelines/templates/settings.yml >"$tmp/settings.yml"
sh "$check" "$tmp/settings.yml" || fail "the settings template fails the settings check"
sed 's/review: on-pr/review: sometimes/' "$tmp/settings.yml" >"$tmp/wrong.yml"
sh "$check" "$tmp/wrong.yml" >/dev/null && fail "the settings check passes a value it should refuse"

mkdir "$tmp/empty"
diff <(cd "$tmp/empty" && sh "$OLDPWD/.agents/skills/guidelines/settings.sh" | yq -o=json -I0 '.') \
  <(yq -o=json -I0 '.' "$tmp/settings.yml") >/dev/null ||
  fail "the defaults in settings.sh differ from the settings template"

diff \
  <(sed -n "s/^categories='\(.*\)'$/\1/p" "$check" | tr ' ' '\n' | sort) \
  <(grep -oE '^([0-9]+\.|-) \*\*`[a-z-]+`\*\*' .agents/skills/unattended-work/references/categories.md |
    grep -oE '`[a-z-]+`' | tr -d '`' | sort) ||
  fail "check-settings.sh and references/categories.md name different categories"

shellcheck .agents/skills/*/*.sh bin/*.sh tests/*.sh || fail "shellcheck"
for file in .agents/skills/*/*.mjs; do node --check "$file" || fail "$file does not parse"; done

sh tests/scripts.sh || fail "script tests"
exit "$status"
