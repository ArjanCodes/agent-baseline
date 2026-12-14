#!/bin/sh
# Prints the project's settings with every default filled in.
#   sh .agents/skills/guidelines/settings.sh [setting]
# A setting is a path such as involvement.review; a list prints one item a
# line. A setting or value the skills don't know is reported on stderr and
# replaced by its default; an unknown category is left out of its list.
# Exits 1 when yq or jq is missing or the setting has no value.
file=.agents/settings.yml
dir=$(dirname "$0")
for tool in yq jq; do
  command -v "$tool" >/dev/null || { echo "settings.sh needs $tool." >&2; exit 1; }
done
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
  own=$(yq -o=json '. // {}' "$file" 2>/dev/null) || {
    echo "settings: $file is not valid YAML; the defaults apply" >&2
    own='{}'
  }
  categories=$(sed -n "s/^categories='\(.*\)'$/\1/p" "$dir/check-settings.sh")
  own=$(printf '%s' "$own" | jq --arg known "$categories" '
    walk(if type == "object" then with_entries(select(.value != null)) else . end)
    | if (.unattended."merge-without-review" | type) == "array" then
        .unattended."merge-without-review" |= map(select(IN($known | split(" ")[])))
      else . end')
  for name in $(yq -r '.unattended."merge-without-review" // [] | select(type == "!!seq") | .[]' "$file" 2>/dev/null); do
    case " $categories " in
      *" $name "*) ;;
      *) echo "settings: unattended.merge-without-review has $name, which is not a category; it is left out" >&2 ;;
    esac
  done
  tmp=$(mktemp)
  printf '%s' "$own" | yq -P '.' >"$tmp"
  problems=$(sh "$dir/check-settings.sh" "$tmp" 2>&1)
  rm -f "$tmp"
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

merged=$(printf '%s' "$defaults" | yq -o=json '.' | jq --argjson own "$own" '. * $own')
if [ $# -eq 0 ]; then
  printf '%s\n' "$merged" | yq -P '.'
  exit 0
fi
value=$(printf '%s\n' "$merged" |
  jq -r --arg at "$1" 'getpath($at | split(".")) // empty | if type == "array" then .[] else . end')
[ -n "$value" ] || [ "$(printf '%s\n' "$merged" | jq --arg at "$1" 'getpath($at | split(".")) | type')" = '"array"' ] ||
  { echo "settings: $1 is not a setting." >&2; exit 1; }
printf '%s\n' "$value"
