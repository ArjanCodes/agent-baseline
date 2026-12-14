#!/bin/sh
# Prints the project's settings with every default filled in.
#   sh .agents/skills/guidelines/settings.sh [setting]
# A setting is a path such as involvement.review; a list prints one item a
# line. A setting or value the skills don't know is reported on stderr and
# replaced by its default. Needs yq and jq.
file=.agents/settings.yml
dir=$(dirname "$0")
defaults='
skills:
  baseline: ArjanCodes/agent-baseline
  ref: main
  use: all
  ignore: []
  updates: review
branch: main
merge-method: merge
involvement:
  plan: never
  review: on-pr
  merge: agent
unattended:
  merge-without-review: [dependencies, typos, links, accessibility, bug-fixes, tests, lessons, reverts]
  prs-per-run: 5
  review-queue: 5
  max-lines: 300
  max-lines-unreviewed: 100
'

own='{}'
if [ -f "$file" ]; then
  own=$(yq -o=json '. // {}' "$file") || own='{}'
  problems=$(sh "$dir/check-settings.sh" "$file" 2>&1)
  if [ -n "$problems" ]; then
    printf '%s\n' "$problems" | while IFS= read -r line; do
      echo "settings: $line; the default applies" >&2
    done
    case $problems in
      "the file"*) own='{}' ;;
    esac
    for at in $(printf '%s\n' "$problems" | cut -d' ' -f1 | grep -v '^the$' | sort -u); do
      own=$(printf '%s' "$own" | jq --arg at "$at" 'delpaths([$at | split(".")])')
    done
  fi
fi

merged=$(printf '%s' "$defaults" | yq -o=json '.' |
  jq --argjson own "$own" '. * $own')
if [ $# -eq 0 ]; then
  printf '%s\n' "$merged" | yq -P '.'
else
  printf '%s\n' "$merged" |
    jq -r --arg at "$1" 'getpath($at | split(".")) | if type == "array" then .[] else . end'
fi
