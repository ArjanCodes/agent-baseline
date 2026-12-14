#!/bin/sh
# shellcheck disable=SC2016,SC2034,SC1010
# Tests the scripts in .agents/skills/ against throwaway repositories and a
# stand-in for gh. Run from the repository root: sh tests/scripts.sh
skills=$(pwd)/.agents/skills
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
failed=0

ok() { echo "ok: $1"; }
fail() { echo "FAIL: $1"; failed=1; }
check() { if eval "$2"; then ok "$1"; else fail "$1"; fi; }

repo() {
  dir=$tmp/$1
  git init -q --bare "$dir.git"
  git clone -q "$dir.git" "$dir" 2>/dev/null
  cd "$dir" || exit 1
  git config user.email t@example.com
  git config user.name t
  git switch -q -c main 2>/dev/null
  git commit -q --allow-empty -m start
  publish
  git branch -q -u origin/main
}

publish() {
  git -C "$dir.git" fetch -q "$dir" main:main
  git fetch -q origin
}

stub() {
  mkdir -p "$tmp/bin"
  printf '#!/bin/sh\necho "$*" >>"%s/gh.log"\n%s\n' "$tmp" "$1" >"$tmp/bin/gh"
  chmod +x "$tmp/bin/gh"
  : >"$tmp/gh.log"
}
PATH=$tmp/bin:$PATH

# settings.sh
repo settings
check "settings: defaults without a file" '[ "$(sh "$skills/guidelines/settings.sh" involvement.review)" = on-pr ]'
check "settings: a list prints one item a line" '[ "$(sh "$skills/guidelines/settings.sh" unattended.merge-without-review | wc -l | tr -d " ")" = 8 ]'
mkdir -p .agents
printf 'merge-method: squash\ninvolvement:\n  review: sometimes\n' >.agents/settings.yml
check "settings: a valid value wins" '[ "$(sh "$skills/guidelines/settings.sh" merge-method 2>/dev/null)" = squash ]'
check "settings: an unknown value falls back to the default" '[ "$(sh "$skills/guidelines/settings.sh" involvement.review 2>/dev/null)" = on-pr ]'
check "settings: an unknown value is reported" 'sh "$skills/guidelines/settings.sh" branch 2>&1 >/dev/null | grep -q "involvement.review"'

# worktree.sh
repo worktree
path=$(sh "$skills/guidelines/worktree.sh" new topic)
check "worktree: new makes a worktree on a new branch" '[ "$(git -C "$path" branch --show-current)" = topic ]'
sh "$skills/guidelines/worktree.sh" done topic
check "worktree: done removes the worktree and the branch" '[ ! -d "$path" ] && ! git rev-parse -q --verify topic >/dev/null'
check "worktree: refuses an unknown command" '! sh "$skills/guidelines/worktree.sh" make x 2>/dev/null'

# merge.sh
repo merge
mkdir -p .agents .github/workflows
printf 'on:\n  pull_request:\n' >.github/workflows/ci.yml
printf 'merge-method: squash\n' >.agents/settings.yml
stub 'case $1$2 in prchecks) echo "build pass";; esac'
sh "$skills/guidelines/merge.sh" 7 >/dev/null
check "merge: merges with the merge method once checks pass" 'grep -qx "pr merge 7 --squash --delete-branch" "$tmp/gh.log"'
stub 'case $1$2 in prchecks) echo "build fail"; case "$*" in *--watch*) exit 1;; esac;; esac'
check "merge: refuses when a check fails" '! sh "$skills/guidelines/merge.sh" 7 >/dev/null 2>&1 && ! grep -q "pr merge" "$tmp/gh.log"'
printf 'involvement:\n  merge: maintainer\n' >.agents/settings.yml
stub ''
sh "$skills/guidelines/merge.sh" 7 >/dev/null
check "merge: leaves the merge to the maintainer when the settings say so" '! grep -q "pr merge" "$tmp/gh.log"'
check "merge: exits 2 for the maintainer" 'sh "$skills/guidelines/merge.sh" 7 >/dev/null; [ $? = 2 ]'

# labels.sh
stub 'case $1$2 in labellist) printf "bug\nchore\n";; esac'
sh "$skills/guidelines/labels.sh"
check "labels: creates the missing labels only" 'grep -qx "label create too-big" "$tmp/gh.log" && ! grep -qx "label create bug" "$tmp/gh.log"'

# pick.sh
repo pick
stub 'case "$*" in
  *in:body*) echo 5;;
  *closingIssuesReferences*) echo "[3]";;
  api*) cat <<JSON
[{"number":1,"title":"one","author_association":"OWNER","assignees":[],"labels":[]},
 {"number":2,"title":"pr","author_association":"OWNER","assignees":[],"labels":[],"pull_request":{}},
 {"number":3,"title":"taken","author_association":"OWNER","assignees":[],"labels":[]},
 {"number":4,"title":"stranger","author_association":"NONE","assignees":[],"labels":[]},
 {"number":5,"title":"assigned","author_association":"MEMBER","assignees":[{}],"labels":[]},
 {"number":6,"title":"asked","author_association":"MEMBER","assignees":[],"labels":[{"name":"question"}]},
 {"number":7,"title":"seven","author_association":"COLLABORATOR","assignees":[],"labels":[{"name":"bug"}]}]
JSON
  ;;
esac'
out=$(sh "$skills/unattended-work/pick.sh")
check "pick: lists only the issues a run may take" '[ "$(printf "%s\n" "$out" | grep -c "^#")" = 2 ] && printf "%s\n" "$out" | grep -q "^#7"'
check "pick: says when the review queue is full" 'printf "%s\n" "$out" | grep -q "full"'

# classify.sh
repo classify
git switch -q -c work
printf 'a\n' >small.txt && git add . && git commit -qm small
check "classify: a small change may merge" 'sh "$skills/unattended-work/classify.sh" origin/main >/dev/null'
seq 500 >package-lock.json && mkdir tests && seq 500 >tests/a.py && git add . && git commit -qm lock
check "classify: lockfiles and tests don't count" 'sh "$skills/unattended-work/classify.sh" origin/main >/dev/null'
seq 101 >big.txt && git add . && git commit -qm big
check "classify: more than the limit goes to review" '! sh "$skills/unattended-work/classify.sh" origin/main >/dev/null'
git reset -q --hard HEAD~1
mkdir -p .github && echo x >.github/x.yml && git add . && git commit -qm gh
check "classify: .github/ goes to review" '! sh "$skills/unattended-work/classify.sh" origin/main >/dev/null'

# release.sh
repo release
stub ''
printf '# Changelog\n\n## 1.2.0 — 6 December 2026\n\n- A thing.\n' >CHANGELOG.md
git add . && git commit -qm notes && publish
check "release: refuses a version with a v" 'sh "$skills/release/release.sh" tag v1.2.0 r.yml 2>/dev/null; [ $? = 2 ]'
check "release: refuses notes for another version" '! sh "$skills/release/release.sh" tag 1.3.0 r.yml 2>/dev/null && ! git rev-parse -q --verify v1.3.0 >/dev/null'
echo dirty >x && git add x
check "release: refuses a checkout with changes" '! sh "$skills/release/release.sh" prs 2>/dev/null'

# check-names.sh
repo names
mkdir -p src docs && printf 'def load_config():\n' >src/app.py && git add . && git commit -qm code
printf '# A\n\n`src/app.py` and `src/*.py` hold `load_config()`.\n' >docs/architecture.md
check "check-names: passes when every name is there" 'sh "$skills/architecture/check-names.sh" >/dev/null'
printf '`src/gone.py` holds `save_config`.\n' >>docs/architecture.md
out=$(sh "$skills/architecture/check-names.sh")
check "check-names: lists a missing path and a missing name" 'printf "%s\n" "$out" | grep -q "path: src/gone.py" && printf "%s\n" "$out" | grep -q "name: save_config"'

# ui-values.sh
repo ui
printf '.a { font-size: 14px; color: #fff; }\n.b { font-size: 14px; }\n.c { font-size: 13px; }\n' >a.css && git add . && git commit -qm css
out=$(sh "$skills/ui-consistency/ui-values.sh")
check "ui-values: counts each value, most used first" 'printf "%s\n" "$out" | grep -A1 "font sizes" | grep -qE "2 14px"'
check "ui-values: lists colours written out" 'printf "%s\n" "$out" | grep -q "#fff"'

# upkeep.sh
repo upkeep
printf 'x = 1  # noqa\n' >a.py && git add . && git commit -qm py && publish
stub 'case "$*" in *closingIssuesReferences*) echo "[]";; issue*) echo "[]";; esac'
check "upkeep: lists suppressions" 'sh "$skills/housekeeping/upkeep.sh" 2>/dev/null | grep -q "a.py:1"'

# audit.sh headers
mkdir -p "$tmp/bin"
cat >"$tmp/bin/curl" <<'CURL'
#!/bin/sh
case "$*" in
  *url_effective*) printf 'https://example.test/';;
  *) printf 'HTTP/2 200\nstrict-transport-security: max-age=1\nx-content-type-options: nosniff\nreferrer-policy: no-referrer\npermissions-policy: x=()\nx-frame-options: DENY\n';;
esac
CURL
chmod +x "$tmp/bin/curl"
out=$(sh "$skills/site-audit/audit.sh" headers https://example.test)
check "audit: names a missing header" 'printf "%s\n" "$out" | grep -q "content-security-policy" && ! printf "%s\n" "$out" | grep -q "referrer"'
rm "$tmp/bin/curl"

# check-skill-refs.sh
repo refs
mkdir -p .agents/skills/a/references .agents/skills/b
printf -- '---\nname: a\n---\n\nSee "Moved".\n' >.agents/skills/a/SKILL.md
printf '## Moved\n' >.agents/skills/a/references/more.md
printf -- '---\nname: b\n---\n\n"Moved" in the `a` skill.\n' >.agents/skills/b/SKILL.md
check "refs: a section in a reference file counts" 'sh "$skills/housekeeping/check-skill-refs.sh"'
printf 'Then see "Gone" here.\n' >>.agents/skills/a/references/more.md
check "refs: a broken reference in a reference file fails" '! sh "$skills/housekeeping/check-skill-refs.sh" >/dev/null'

exit "$failed"
