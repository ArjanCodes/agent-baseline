#!/bin/bash
# shellcheck disable=SC2016
# The check command of this repo: everything CI checks on a PR, but for
# the command-line tool in cli/, which bin/check-cli.sh checks.
#   bash bin/check.sh
# Needs yq, jq, shellcheck, node and git.
status=0
fail() { echo "FAIL: $1"; status=1; }

for file in .agents/skills/*/SKILL.md; do
  folder=$(basename "$(dirname "$file")")
  head -n 1 "$file" | grep -qx -- '---' || { fail "$file has no frontmatter"; continue; }
  front=$(sed -n '2,/^---$/p' "$file")
  echo "$front" | grep -qx "name: $folder" || fail "$file: name is not $folder"
  echo "$front" | grep -qE '^description: .{20,}' || fail "$file has no description"
done

sh .agents/skills/housekeeping/check-skill-refs.sh --references || fail "section references"

check=.agents/skills/guidelines/check-settings.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sed -nE 's/^# ( *[a-z-]+:.*)$/\1/p' .agents/settings.yml >"$tmp/settings.yml"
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
