#!/bin/sh
# Merges a PR once every check passed, the way the settings say.
#   sh .agents/skills/guidelines/merge.sh <PR number>
# Exits 1 when a check fails, and 2 when involvement.merge is maintainer:
# then the maintainer merges.
dir=$(dirname "$0")
pr=$1
[ -n "$pr" ] || { echo "usage: merge.sh <PR number>" >&2; exit 2; }
if [ "$(sh "$dir/settings.sh" involvement.merge)" = maintainer ]; then
  echo "involvement.merge is maintainer: tell the maintainer PR #$pr is ready."
  exit 2
fi
method=$(sh "$dir/settings.sh" merge-method)

expected=no
for file in .github/workflows/*.yml .github/workflows/*.yaml; do
  [ -f "$file" ] && grep -qE '^ *(pull_request|pull_request_target)\b' "$file" && expected=yes
done
if [ "$expected" = yes ]; then
  tries=0
  until [ -n "$(gh pr checks "$pr" 2>/dev/null)" ]; do
    tries=$((tries + 1))
    if [ "$tries" -gt "${MERGE_WAIT:-30}" ]; then
      echo "No checks started on PR #$pr, though a workflow runs on PRs." >&2
      exit 1
    fi
    sleep 2
  done
  if ! gh pr checks "$pr" --watch --fail-fast >/dev/null; then
    gh pr checks "$pr" >&2
    echo "A check failed on PR #$pr: fix it, then run this again." >&2
    exit 1
  fi
fi
gh pr merge "$pr" "--$method" --delete-branch
