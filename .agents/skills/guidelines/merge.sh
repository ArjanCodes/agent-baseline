#!/bin/sh
# Merges a PR once every check passed, the way the settings say.
#   sh .agents/skills/guidelines/merge.sh <PR number>
# Waits up to MERGE_WAIT seconds (60) for checks to start. gh pr checks
# also shows the commit statuses that outside CI reports. Without checks,
# it merges only when no workflow in .github/workflows/ runs on
# pull_request* or push: a push run also reports on the PR's commit. Exits
# 1 when a check fails or is missing, or the checks, the settings or a
# workflow can't be read, and 2 when involvement.merge is maintainer: then
# the maintainer merges.
# shellcheck source=.agents/skills/guidelines/setup.sh
. "$(dirname "$0")/../guidelines/setup.sh"
dir=$(dirname "$0")
pr=$1
[ -n "$pr" ] || { echo "usage: merge.sh <PR number>" >&2; exit 2; }
who=$(sh "$dir/settings.sh" involvement.merge) || exit 1
method=$(sh "$dir/settings.sh" merge-method) || exit 1
if [ "$who" = maintainer ]; then
  echo "involvement.merge is maintainer: tell the maintainer PR #$pr is ready."
  exit 2
fi

checks=yes
waited=0
until [ -n "$(gh pr checks "$pr" 2>/dev/null)" ]; do
  if [ "$waited" -ge "${MERGE_WAIT:-60}" ]; then
    for file in .github/workflows/*.yml .github/workflows/*.yaml; do
      [ -f "$file" ] || continue
      setup_need jq yq
      triggers=$(yq -o=json '.on' "$file" 2>/dev/null) || {
        echo "$file is not valid YAML, so its triggers are unknown: PR #$pr is not merged without checks." >&2
        exit 1
      }
      if printf '%s\n' "$triggers" | jq -e 'if type == "string" then [.] elif type == "array" then .
        elif type == "object" then keys else [] end | any(startswith("pull_request") or . == "push")' >/dev/null; then
        echo "No check started on PR #$pr in ${MERGE_WAIT:-60}s, though $file runs on PRs or pushes: run this again later." >&2
        exit 1
      fi
    done
    echo "No workflow runs on PRs or pushes: merging PR #$pr without checks."
    checks=no
    break
  fi
  sleep 5
  waited=$((waited + 5))
done
if [ "$checks" = yes ] && ! gh pr checks "$pr" --watch --fail-fast >/dev/null; then
  gh pr checks "$pr" >&2
  echo "A check failed on PR #$pr, or the checks could not be read: fix it, then run this again." >&2
  exit 1
fi
gh pr merge "$pr" "--$method" --delete-branch
