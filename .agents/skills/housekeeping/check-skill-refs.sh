#!/bin/sh
# Lists every reference in the skills to a section of another skill
# ("Checks" in the `project` skill) whose section no longer exists: a
# heading or a bold label with that name. Run from the repository root:
#   sh .agents/skills/housekeeping/check-skill-refs.sh
# It prints nothing when every reference holds.
for file in .agents/skills/*/SKILL.md; do
  tr '\n' ' ' <"$file" | tr -s ' ' |
    grep -oE '"[^"]+" in (the )?`[a-z-]+`' |
    sed -E 's/^"([^"]+)" in (the )?`([a-z-]+)`$/\3	\1/' |
    while IFS='	' read -r skill section; do
      target=".agents/skills/$skill/SKILL.md"
      if [ ! -f "$target" ]; then
        echo "$file: no skill named $skill"
      elif ! grep -qF -e "# $section" -e "**$section" "$target"; then
        echo "$file: no \"$section\" in $skill"
      fi
    done
done
