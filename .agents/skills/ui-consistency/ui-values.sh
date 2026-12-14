#!/bin/sh
# Counts the values the UI uses for each kind of thing, most used first, so
# the rare ones at the end of each list stand out. Run from the repository
# root.
#   sh .agents/skills/ui-consistency/ui-values.sh [path...]
files=$(git ls-files -- "$@" | grep -E '\.(css|scss|sass|less|styl|vue|svelte|astro|html|jsx|tsx|js|ts)$')
[ -n "$files" ] || { echo "No style or component files." >&2; exit 1; }

count() {
  echo "== $1"
  # shellcheck disable=SC2086
  grep -ohiE -- "$2" $files | sed -E "s/$3//I" | tr -s ' ' | sort | uniq -c | sort -rn
}
count "font sizes" 'font-size:[^;}"]+' 'font-size: *'
count "font weights" 'font-weight:[^;}"]+' 'font-weight: *'
count "corner radii" 'border-radius:[^;}"]+' 'border-radius: *'
count "shadows" 'box-shadow:[^;}"]+' 'box-shadow: *'
count "transitions" '(transition|animation)(-duration)?:[^;}"]+' '(transition|animation)(-duration)?: *'
count "gaps" '(gap|padding|margin):[^;}"]+' '^'
count "colours written out" '#[0-9a-f]{3,8}\b|(rgb|hsl)a?\([^)]*\)' '^'
