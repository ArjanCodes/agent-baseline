#!/bin/sh
# shellcheck disable=SC2016,SC2034,SC1010
# Tests the scripts in .agents/skills/ against throwaway repositories and a
# stand-in for gh. Run from the repository root: sh tests/scripts.sh
skills=$(pwd)/.agents/skills
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp" || exit 1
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
  publish_branch main
}

publish_branch() {
  git -C "$dir.git" fetch -q "$dir" "$1:$1"
  git fetch -q origin
}

stub() {
  mkdir -p "$tmp/bin"
  cat >"$tmp/bin/gh" <<GH
#!/bin/sh
tmp=$tmp
echo "\$*" >>"\$tmp/gh.log"
filter=
previous=
for arg in "\$@"; do
  [ "\$previous" = --jq ] && filter=\$arg
  previous=\$arg
done
answer() {
$1
:
}
out=\$(answer "\$@")
status=\$?
if [ -n "\$filter" ] && [ -n "\$out" ]; then
  printf '%s\n' "\$out" | jq -r "\$filter" || exit 1
elif [ -n "\$out" ]; then
  printf '%s\n' "\$out"
fi
exit "\$status"
GH
  chmod +x "$tmp/bin/gh"
  : >"$tmp/gh.log"
}
PATH=$tmp/bin:$PATH

# settings.sh
repo settings
check "settings: defaults without a file" '[ "$(sh "$skills/guidelines/settings.sh" involvement.review)" = on-pr ]'
check "settings: a list prints one item a line" '[ "$(sh "$skills/guidelines/settings.sh" unattended.merge-without-review | wc -l | tr -d " ")" = 8 ]'
mkdir -p .agents
cp "$skills/guidelines/templates/settings.yml" .agents/settings.yml
check "settings: the template, all comments, gives the defaults" '[ "$(sh "$skills/guidelines/settings.sh" | yq -o=json -I0 .)" = "$(cd "$tmp" && sh "$skills/guidelines/settings.sh" | yq -o=json -I0 .)" ] && [ "$(sh "$skills/guidelines/settings.sh" involvement.merge)" = agent ]'
printf 'merge-method: squash\n' >.agents/settings.yml
check "settings: a valid value wins" '[ "$(sh "$skills/guidelines/settings.sh" merge-method 2>/dev/null)" = squash ]'
printf 'merge-method: squash\nbranch: "a b"\n' >.agents/settings.yml
check "settings: an unknown value is named" 'sh "$skills/guidelines/settings.sh" merge-method 2>&1 >/dev/null | grep -q "branch"'
for bad in 'branch: "a b"' 'merge-method: fast' 'skills:\n  updates: merg' 'unattended:\n  max-lines-unreviewed: 2O' 'unattended:\n  prs-per-run: one' 'unattended:\n  merge-without-review: [docs, typoo]' 'involvement:\n  review: sometimes' 'involvement:\n  merge: maintainers' 'involvement:\n  plan: rarely' 'involvement:\n  merges: maintainer' 'involvement: maintainer' 'unattended:\n  merge-without-review: non' 'unattended:\n  merge-without-reveiw: all' 'involvment:\n  merge: maintainer' 'merge-method: merge\ninvolvement: [\n' 'maintainer'; do
  printf '%b\n' "$bad" >.agents/settings.yml
  check "settings: fails rather than use a default ($(printf '%b' "$bad" | tr '\n' ' '))" '! sh "$skills/guidelines/settings.sh" merge-method >/dev/null 2>"$tmp/settings.err" && grep -q "fix" "$tmp/settings.err"'
done
printf 'involvement:\n  review: all-but-low-risk\n' >.agents/settings.yml
check "settings: the old all-but-low-risk names what to use instead" '! sh "$skills/guidelines/settings.sh" involvement.review >/dev/null 2>"$tmp/settings.err" && grep -q "Use on-pr" "$tmp/settings.err"'
mkdir -p .github/workflows && printf 'on: pull_request\n' >.github/workflows/ci.yml
printf 'involvement:\n  merge: maintainers\n' >.agents/settings.yml
stub 'case $1$2 in prchecks) echo "build pass";; esac'
check "settings: merge.sh does not merge when the settings can't be read" '! sh "$skills/guidelines/merge.sh" 7 >/dev/null 2>&1 && ! grep -q "pr merge" "$tmp/gh.log"'
rm -rf .github
printf 'involvement:\nbranch:\n' >.agents/settings.yml
check "settings: an empty section keeps its defaults" '[ "$(sh "$skills/guidelines/settings.sh" involvement.review)" = on-pr ] && [ "$(sh "$skills/guidelines/settings.sh" branch)" = main ]'
printf 'unattended:\n  merge-without-review: [docs]\n  max-lines-unreviewed: 0\n' >.agents/settings.yml
check "settings: a list and a zero replace their defaults" '[ "$(sh "$skills/guidelines/settings.sh" unattended.merge-without-review)" = docs ] && [ "$(sh "$skills/guidelines/settings.sh" unattended.max-lines-unreviewed)" = 0 ]'
check "settings: an unknown setting fails" '! sh "$skills/guidelines/settings.sh" nope 2>/dev/null'
# A PATH with what the scripts use and jq, but no yq.
mkdir -p "$tmp/noyq"
for tool in sh dirname grep sed jq; do ln -sf "$(command -v "$tool")" "$tmp/noyq/$tool"; done
check "settings: a file with a setting stops without yq, and names it" '! PATH=$tmp/noyq /bin/sh "$skills/guidelines/settings.sh" branch 2>"$tmp/settings.err" && grep -q "yq (github.com/mikefarah/yq) is missing" "$tmp/settings.err"'
cp "$skills/guidelines/templates/settings.yml" .agents/settings.yml
check "settings: the template, all comments, needs no yq" '[ "$(PATH=$tmp/noyq /bin/sh "$skills/guidelines/settings.sh" involvement.review)" = on-pr ]'
rm .agents/settings.yml
check "settings: the defaults need no yq without a file" '[ "$(PATH=$tmp/noyq /bin/sh "$skills/guidelines/settings.sh" unattended.max-lines)" = 300 ] && PATH=$tmp/noyq /bin/sh "$skills/guidelines/settings.sh" | jq -e ".involvement.merge == \"agent\"" >/dev/null'

# worktree.sh
repo worktree
path=$(sh "$skills/guidelines/worktree.sh" new topic)
check "worktree: new makes a worktree on a new branch" '[ "$(git -C "$path" branch --show-current)" = topic ]'
sh "$skills/guidelines/worktree.sh" done topic >/dev/null
check "worktree: done removes the worktree and the branch" '[ ! -d "$path" ] && ! git rev-parse -q --verify topic >/dev/null'
check "worktree: refuses an unknown command" '! sh "$skills/guidelines/worktree.sh" make x 2>/dev/null'
path=$(sh "$skills/guidelines/worktree.sh" new inside)
check "worktree: done refuses to run inside the worktree" '! (cd "$path" && sh "$skills/guidelines/worktree.sh" done inside 2>/dev/null) && [ -d "$path" ]'
path=$(sh "$skills/guidelines/worktree.sh" new merged)
git -C "$path" commit -q --allow-empty -m work && publish_branch merged
git worktree remove "$path" && git branch -q -D merged && git -C "$dir.git" branch -q -D merged
git clone -q -b main "$dir.git" "$tmp/other" 2>/dev/null
git -C "$tmp/other" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m merge
git -C "$dir.git" fetch -q "$tmp/other" main:main
check "worktree: done after the merge deleted the branches still pulls" 'sh "$skills/guidelines/worktree.sh" done merged 2>/dev/null && [ "$(git log -1 --format=%s)" = merge ] && [ "$(git rev-parse HEAD)" = "$(git -C "$tmp/other" rev-parse HEAD)" ]'
path=$(sh "$skills/guidelines/worktree.sh" new unmerged)
git -C "$path" commit -q --allow-empty -m work
stub ''
check "worktree: done keeps a branch with commits that are not merged" '! sh "$skills/guidelines/worktree.sh" done unmerged 2>"$tmp/worktree.err" && [ -d "$path" ] && git rev-parse -q --verify unmerged >/dev/null && grep -q "not merged" "$tmp/worktree.err"'
stub 'case $1$2 in prlist) echo "[{\"headRefOid\":\"0000\"}]";; esac'
check "worktree: done keeps a branch whose merged PR ended at another commit" '! sh "$skills/guidelines/worktree.sh" done unmerged 2>/dev/null && [ -d "$path" ] && git rev-parse -q --verify unmerged >/dev/null'
stub "case \$1\$2 in prlist) echo '[{\"headRefOid\":\"$(git -C "$path" rev-parse HEAD)\"}]';; esac"
check "worktree: done removes a branch that a merged PR ended at, as after a squash" 'sh "$skills/guidelines/worktree.sh" done unmerged >/dev/null 2>&1 && [ ! -d "$path" ] && ! git rev-parse -q --verify unmerged >/dev/null'
path=$(sh "$skills/guidelines/worktree.sh" new landed)
git -C "$path" commit -q --allow-empty -m work && git -C "$dir.git" fetch -q "$dir" landed:main
stub ''
check "worktree: done removes a branch whose commits are on the base branch" 'sh "$skills/guidelines/worktree.sh" done landed >/dev/null 2>&1 && [ ! -d "$path" ] && ! git rev-parse -q --verify landed >/dev/null'
git switch -q -c dev && publish_branch dev && git switch -q main
mkdir -p .agents && printf 'branch: dev\n' >.agents/settings.yml
path=$(sh "$skills/guidelines/worktree.sh" new fromdev)
check "worktree: starts from the branch setting" '[ "$(git -C "$path" rev-parse HEAD)" = "$(git rev-parse origin/dev)" ]'

# merge.sh
repo merge
mkdir -p .agents .github/workflows
printf 'on:\n  pull_request:\n' >.github/workflows/ci.yml
printf 'merge-method: squash\n' >.agents/settings.yml
checks_stub='case $1$2 in prchecks) case "$*" in *--json*) cat "$tmp/checks.json";; *) echo "build pass";; esac;; prview) echo "{\"headRefName\":\"topic\",\"baseRefName\":\"main\"}";; esac'
printf '[{"name":"build","state":"SUCCESS","bucket":"pass","link":"https://github.com/o/r/actions/runs/11/job/1"},{"name":"docs","state":"SKIPPED","bucket":"skipping","link":"https://github.com/o/r/actions/runs/12/job/2"}]\n' >"$tmp/checks.json"
stub "$checks_stub"
sh "$skills/guidelines/merge.sh" 7 >/dev/null
check "merge: merges with the merge method once checks pass or are skipped" 'grep -qx "pr merge 7 --squash --delete-branch" "$tmp/gh.log"'
printf '[{"name":"build","state":"SUCCESS","bucket":"pass","link":"https://github.com/o/r/actions/runs/11/job/1"},{"name":"ios","state":"CANCELLED","bucket":"cancel","link":"https://github.com/o/r/actions/runs/13/job/3"}]\n' >"$tmp/checks.json"
stub "$checks_stub"
check "merge: refuses when a check was cancelled, though the watch passed" '! sh "$skills/guidelines/merge.sh" 7 >/dev/null 2>"$tmp/merge.err" && ! grep -q "pr merge" "$tmp/gh.log"'
check "merge: names the cancelled check and how to rerun it" 'grep -q "ios: CANCELLED" "$tmp/merge.err" && grep -q "gh run rerun" "$tmp/merge.err"'
stub 'case $1$2 in prchecks) echo "build fail"; case "$*" in *--watch*) exit 1;; esac;; esac'
check "merge: refuses when a check fails" '! sh "$skills/guidelines/merge.sh" 7 >/dev/null 2>&1 && ! grep -q "pr merge" "$tmp/gh.log"'
rm -f "$tmp/seen"
stub 'case $1$2 in prchecks) [ ! -f "$tmp/seen" ] || exit 1; : >"$tmp/seen"; echo "build pending";; esac'
check "merge: refuses when the checks were there and can no longer be read" '! sh "$skills/guidelines/merge.sh" 7 >/dev/null 2>&1 && ! grep -q "pr merge" "$tmp/gh.log"'
printf 'merge-method: merge\n' >.agents/settings.yml
topic_pr='case $1$2 in prview) echo "{\"headRefName\":\"topic\",\"baseRefName\":\"main\"}";; esac'
stub "$topic_pr"
for on in 'on:
  pull_request:' 'on: [push, pull_request]' 'on: pull_request_target' 'on: push' 'on:
  push:
    branches: [main, topic]' 'on:
  push:
    branches: ["feature/**", main]' 'on:
  push:
    branches-ignore: [main]' 'on:
  push:
    paths: ["src/**"]' 'on:
  push:
    branches: [2]' 'on:
  push:
    branches: [main]
  pull_request:
    paths: ["src/**"]'; do
  printf '%s\n' "$on" >.github/workflows/ci.yml
  check "merge: refuses when no check starts but a workflow runs on PRs or on pushes to the PR's branch ($(printf '%s\n' "$on" | tr '\n' ' '))" '! MERGE_WAIT=0 sh "$skills/guidelines/merge.sh" 8 >/dev/null 2>"$tmp/merge.err" && ! grep -q "pr merge" "$tmp/gh.log"'
done
check "merge: says that a filter may have skipped the PR, and who merges it then" 'grep -q "filter" "$tmp/merge.err" && grep -q "maintainer" "$tmp/merge.err"'
for on in 'on:
  push:
    branches: [main]' 'on:
  push:
    branches: main' 'on:
  push:
    tags: ["v*"]'; do
  printf '%s\n' "$on" >.github/workflows/ci.yml
  stub "$topic_pr"
  MERGE_WAIT=0 sh "$skills/guidelines/merge.sh" 8 >/dev/null 2>&1
  check "merge: merges when the push trigger can't apply to the PR's branch ($(printf '%s\n' "$on" | tr '\n' ' '))" 'grep -qx "pr merge 8 --merge --delete-branch" "$tmp/gh.log"'
done
stub ''
printf 'on:\n  push:\n    branches: [main]\n' >.github/workflows/ci.yml
check "merge: refuses when no check starts and the PR's branch is unknown" '! MERGE_WAIT=0 sh "$skills/guidelines/merge.sh" 8 >/dev/null 2>&1 && ! grep -q "pr merge" "$tmp/gh.log"'
printf 'on: [push\n' >.github/workflows/ci.yml
check "merge: refuses when no check starts and a workflow does not parse" '! MERGE_WAIT=0 sh "$skills/guidelines/merge.sh" 8 >/dev/null 2>&1 && ! grep -q "pr merge" "$tmp/gh.log"'
rm .agents/settings.yml
printf 'on:\n  workflow_dispatch:\n' >.github/workflows/ci.yml
check "merge: refuses when no check starts and yq is not there to read the workflows" '! MERGE_WAIT=0 PATH=$tmp/bin:$tmp/noyq /bin/sh "$skills/guidelines/merge.sh" 8 >/dev/null 2>"$tmp/merge.err" && grep -q "yq (github.com/mikefarah/yq) is missing" "$tmp/merge.err" && ! grep -q "pr merge" "$tmp/gh.log"'
printf 'on:\n  workflow_dispatch:\n  schedule:\n    - cron: "0 6 * * *"\n' >.github/workflows/ci.yml
stub "$topic_pr"
MERGE_WAIT=0 sh "$skills/guidelines/merge.sh" 8 >/dev/null
check "merge: merges a PR when no workflow runs on PRs or pushes" 'grep -qx "pr merge 8 --merge --delete-branch" "$tmp/gh.log"'
# PRs 9 and 10 are stacked on PR 8. $tmp/fails holds the call that fails.
stacked_prs='
case "$*" in "$(cat "$tmp/fails")"*) exit 1;; esac
case $1$2 in
  prview) cat "$tmp/pr.json";;
  prlist) case "$*" in *"--base topic "*) echo "[{\"number\":9},{\"number\":10}]";; *) echo "[]";; esac;;
esac'
stacked() {
  echo "$1" >"$tmp/fails"
  printf '{"headRefName":"topic","baseRefName":"dev","isCrossRepository":%s,"state":"%s"}\n' "$2" "$3" >"$tmp/pr.json"
  stub "$stacked_prs"
  MERGE_WAIT=0 sh "$skills/guidelines/merge.sh" 8 >/dev/null 2>"$tmp/merge.err"
  code=$?
  calls=$(grep -E "^pr (edit|merge)" "$tmp/gh.log" | tr '\n' ';')
}
moved='pr edit 9 --base dev;pr edit 10 --base dev;'
back='pr edit 9 --base topic;pr edit 10 --base topic;'
stacked none false OPEN
check "merge: moves the PRs stacked on the PR to its base before it deletes the branch" '[ "$code" = 0 ] && [ "$calls" = "${moved}pr merge 8 --merge --delete-branch;" ]'
stacked "pr merge" false OPEN
check "merge: moves the stacked PRs back when the merge fails" '[ "$code" = 1 ] && [ "$calls" = "${moved}pr merge 8 --merge --delete-branch;$back" ]'
stacked "pr merge" false MERGED
check "merge: leaves the stacked PRs moved when only a step after the merge fails" '[ "$code" = 1 ] && [ "$calls" = "${moved}pr merge 8 --merge --delete-branch;" ]'
stacked "pr edit 10 --base dev" false OPEN
check "merge: does not merge when a stacked PR can't be moved" '[ "$code" = 1 ] && [ "$calls" = "$moved$back" ] && grep -q "#10" "$tmp/merge.err"'
stacked "pr list" false OPEN
check "merge: does not merge when the stacked PRs can't be read" '[ "$code" = 1 ] && [ -z "$calls" ] && [ -s "$tmp/merge.err" ]'
stacked none true OPEN
check "merge: leaves PRs alone whose base only shares its name with a fork's branch" '[ "$code" = 0 ] && [ "$calls" = "pr merge 8 --merge --delete-branch;" ]'
printf 'on:\n  pull_request:\n' >.github/workflows/ci.yml
printf 'involvement:\n  merge: maintainer\n' >.agents/settings.yml
stub ''
sh "$skills/guidelines/merge.sh" 7 >/dev/null
check "merge: leaves the merge to the maintainer when the settings say so" '! grep -q "pr merge" "$tmp/gh.log"'
check "merge: exits 2 for the maintainer" 'sh "$skills/guidelines/merge.sh" 7 >/dev/null; [ $? = 2 ]'

# labels.sh
stub 'case $1$2 in labellist) echo "[{\"name\":\"bug\"},{\"name\":\"chore\"}]";; esac'
sh "$skills/guidelines/labels.sh"
check "labels: creates the missing labels only" 'grep -qx "label create too-big" "$tmp/gh.log" && ! grep -qx "label create bug" "$tmp/gh.log"'

# pick.sh
repo pick
stub 'case "$*" in
  *in:body*) echo "[{\"number\":11},{\"number\":12},{\"number\":13},{\"number\":14},{\"number\":15}]";;
  *closingIssuesReferences*) cat <<JSON
[{"closingIssuesReferences":[{"number":3}],"title":"Take three","body":"Follow-up: #1"},
 {"closingIssuesReferences":[],"title":"Eight (#20)","body":"This closes #8.\\n\\nNot in scope: #1, see also #7"}]
JSON
  ;;
  api*) cat <<JSON
[{"number":1,"title":"one","author_association":"OWNER","assignees":[],"labels":[]},
 {"number":2,"title":"pr","author_association":"OWNER","assignees":[],"labels":[],"pull_request":{}},
 {"number":3,"title":"taken","author_association":"OWNER","assignees":[],"labels":[]},
 {"number":4,"title":"stranger","author_association":"NONE","assignees":[],"labels":[]},
 {"number":5,"title":"assigned","author_association":"MEMBER","assignees":[{}],"labels":[]},
 {"number":6,"title":"asked","author_association":"MEMBER","assignees":[],"labels":[{"name":"question"}]},
 {"number":7,"title":"seven","author_association":"COLLABORATOR","assignees":[],"labels":[{"name":"bug"}]},
 {"number":8,"title":"named in a PR","author_association":"OWNER","assignees":[],"labels":[]},
 {"number":9,"title":"big","author_association":"OWNER","assignees":[],"labels":[{"name":"too-big"}]},
 {"number":10,"title":"no","author_association":"OWNER","assignees":[],"labels":[{"name":"wontfix"}]}]
JSON
  ;;
esac'
out=$(sh "$skills/unattended-work/pick.sh")
check "pick: lists only the issues a run may take" '[ "$(printf "%s\n" "$out" | grep -c "^#")" = 2 ] && printf "%s\n" "$out" | grep -q "^#7"'
check "pick: an issue an open PR only names as a follow-up stays free" 'printf "%s\n" "$out" | grep -q "^#1	"'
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
mkdir -p src && seq 101 >src/my-testing.js && git add . && git commit -qm testing
check "classify: a file whose name only starts with test counts" '! sh "$skills/unattended-work/classify.sh" origin/main >/dev/null'
git reset -q --hard HEAD~1
mkdir -p .github && echo x >.github/x.yml && git add . && git commit -qm gh
check "classify: .github/ goes to review" '! sh "$skills/unattended-work/classify.sh" origin/main >/dev/null'
git reset -q --hard HEAD~1
mkdir -p .agents/skills/guidelines && echo x >.agents/skills/guidelines/SKILL.md && git add . && git commit -qm rule
check "classify: a merge rule goes to review" '! sh "$skills/unattended-work/classify.sh" origin/main >/dev/null'
git reset -q --hard HEAD~1
for file in openapi-spec.yaml docs/spec/api.md infra/test/main.tf db/load-test.sql; do
  mkdir -p "$(dirname "$file")" && seq 101 >"$file" && git add . && git commit -qm other
  check "classify: $file is not a test, and counts" '! sh "$skills/unattended-work/classify.sh" origin/main >/dev/null'
  git reset -q --hard HEAD~1
done
mkdir -p src/__snapshots__ test spec/models && seq 101 >src/pay.spec.ts && seq 101 >src/__snapshots__/pay.snap &&
  seq 101 >test/a_test.go && seq 101 >spec/models/user_spec.rb && git add . && git commit -qm tests
check "classify: test code by name or folder, and snapshots, don't count" 'sh "$skills/unattended-work/classify.sh" origin/main >/dev/null'
git reset -q --hard HEAD~1
for file in .claude/settings.json .agents/skills/site-audit/audit.sh; do
  mkdir -p "$(dirname "$file")" && echo x >"$file" && git add . && git commit -qm agent
  check "classify: $file goes to review" '! sh "$skills/unattended-work/classify.sh" origin/main >/dev/null'
  git reset -q --hard HEAD~1
done
mkdir -p .agents/skills/project && echo x >.agents/skills/project/SKILL.md && git add . && git commit -qm lesson
check "classify: a line in the project skill may merge" 'sh "$skills/unattended-work/classify.sh" origin/main >/dev/null'
git reset -q --hard HEAD~1
echo uncommitted >>small.txt
check "classify: refuses uncommitted changes" 'sh "$skills/unattended-work/classify.sh" origin/main >/dev/null 2>&1; [ $? = 2 ]'
git checkout -q small.txt
git mv package-lock.json renamed.lock 2>/dev/null; git mv renamed.lock yarn.lock && git commit -qm rename
check "classify: a renamed lockfile doesn't count" 'sh "$skills/unattended-work/classify.sh" origin/main >/dev/null'

# release.sh
repo release
stub ''
printf '# Changelog\n\n## 1.2.0 — 6 December 2026\n\n- A thing.\n' >CHANGELOG.md
git add . && git commit -qm notes && publish
check "release: refuses a version with a v" 'sh "$skills/release/release.sh" tag v1.2.0 r.yml 2>/dev/null; [ $? = 2 ]'
check "release: refuses notes for another version" '! RELEASE_WAIT=0 sh "$skills/release/release.sh" tag 1.3.0 r.yml 2>/dev/null && ! git rev-parse -q --verify v1.3.0 >/dev/null'
check "release: says when the branch has no CI run" 'RELEASE_WAIT=0 sh "$skills/release/release.sh" prs 2>&1 >/dev/null | grep -q "No CI run on main: nothing to wait for"'
runs() { printf '[{"databaseId":%s,"headSha":"%s","createdAt":"%s"}]\n' "$1" "$(git rev-parse HEAD)" "$2" >"$tmp/runs.json"; }
printf '{"isDraft":false}\n' >"$tmp/draft.json"
printf '{"body":"## 1.2.0\\n\\n- A thing.\\n"}\n' >"$tmp/notes.json"
runs 41 "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
stub 'case "$*" in
  "run list"*) cat "$tmp/runs.json";;
  "release view"*isDraft*) cat "$tmp/draft.json";;
  "release view"*body*) cat "$tmp/notes.json";;
esac'
RELEASE_WAIT=0 sh "$skills/release/release.sh" tag 1.2.0 r.yml >/dev/null
check "release: tags, waits for CI and the release, and checks the notes" 'git ls-remote --tags origin | grep -q "refs/tags/v1.2.0" && grep -q "run watch 41 --exit-status" "$tmp/gh.log"'
sh "$skills/release/release.sh" undo 1.2.0 >/dev/null
check "release: undo removes the tag" '! git ls-remote --tags origin | grep -q "v1.2.0" && ! git rev-parse -q --verify v1.2.0 >/dev/null'
printf '{"body":"Other notes"}\n' >"$tmp/notes.json"
check "release: refuses a release without the notes" '! RELEASE_WAIT=0 sh "$skills/release/release.sh" tag 1.2.0 r.yml >/dev/null 2>&1'
sh "$skills/release/release.sh" undo 1.2.0 >/dev/null
runs 40 2026-01-01T00:00:00Z
check "release: a run of the commit from before the tag push does not count" '! RELEASE_WAIT=0 sh "$skills/release/release.sh" tag 1.2.0 r.yml 2>"$tmp/release.err" >/dev/null && grep -q "did not start" "$tmp/release.err"'
sh "$skills/release/release.sh" undo 1.2.0 >/dev/null
stub 'case "$*" in "run list"*) cat "$tmp/runs.json";; "run watch"*) exit 1;; esac'
check "release: refuses when CI on main failed" '! RELEASE_WAIT=0 sh "$skills/release/release.sh" prs >/dev/null 2>&1'
git tag v1.0.0 && git commit -q --allow-empty -m later && publish
printf '[{"number":5,"title":"Five","body":"","mergeCommit":{"oid":"%s"}},{"number":4,"title":"Four","body":"","mergeCommit":{"oid":"%s"}}]\n' \
  "$(git rev-parse HEAD)" "$(git rev-list -n 1 v1.0.0)" >"$tmp/prs.json"
stub 'case "$*" in "run list"*) cat "$tmp/runs.json";; "pr list"*) cat "$tmp/prs.json";; esac'
out=$(RELEASE_WAIT=0 sh "$skills/release/release.sh" prs 2>/dev/null)
check "release: prs lists the PRs merged since the last tag, without the tagged one" 'printf "%s\n" "$out" | grep -q "Last release: v1.0.0" && [ "$(printf "%s\n" "$out" | sed 1d | jq -r "[.[].number] | join(\",\")")" = 5 ]'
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
printf '#fade { color: #abc; }\n' >b.css && printf '<a href="#cafe">x</a>\n' >c.html && git add . && git commit -qm ids
out=$(sh "$skills/ui-consistency/ui-values.sh")
check "ui-values: an id selector or a link to an id is not a colour" 'printf "%s\n" "$out" | grep -q "1 #abc" && ! printf "%s\n" "$out" | grep -qE "#fade|#cafe"'

# upkeep.sh
repo upkeep
printf 'x = 1  # noqa\n' >a.py
printf 'it.skip("a", f)\nsplit.skip(1)\nxit("b", f)\nexit(1)\n' >a.test.js
git add . && git commit -qm code && publish
git switch -q -c left && publish_branch left && git switch -q main && git fetch -q origin
printf '[{"closingIssuesReferences":[{"number":2}],"title":"Two","body":"Follow-up: #1"}]\n' >"$tmp/merged.json"
printf '[{"number":1,"title":"one"},{"number":2,"title":"two"},{"number":3,"title":"three"}]\n' >"$tmp/issues.json"
printf '[{"headRefName":"left"},{"headRefName":"gone"},{"headRefName":"main"}]\n' >"$tmp/heads.json"
printf '[{"security_advisory":{"severity":"high","summary":"Bad"},"dependency":{"package":{"name":"pkg"},"manifest_path":"package.json"}}]\n' >"$tmp/alerts.json"
stub 'case "$*" in
  *closingIssuesReferences*) cat "$tmp/merged.json";;
  *headRefName*) cat "$tmp/heads.json";;
  issue*) cat "$tmp/issues.json";;
  api*dependabot*) cat "$tmp/alerts.json";;
esac'
out=$(sh "$skills/housekeeping/upkeep.sh" 2>/dev/null)
check "upkeep: lists suppressions" 'printf "%s\n" "$out" | grep -q "a.py:1"'
check "upkeep: lists skipped tests, not other names that end in skip or it" 'printf "%s\n" "$out" | grep -q "a.test.js:1:" && printf "%s\n" "$out" | grep -q "a.test.js:3:" && ! printf "%s\n" "$out" | grep -qE "a.test.js:(2|4):"'
check "upkeep: lists open issues a merged PR closes or names" 'printf "%s\n" "$out" | grep -qx "#1 one" && printf "%s\n" "$out" | grep -qx "#2 two" && ! printf "%s\n" "$out" | grep -q "#3 three"'
check "upkeep: lists the branches of merged PRs still on origin" 'printf "%s\n" "$out" | grep -qx "origin/left" && ! printf "%s\n" "$out" | grep -qE "origin/(gone|main)$"'
check "upkeep: lists the Dependabot alerts" 'printf "%s\n" "$out" | grep -q "high  pkg  package.json  Bad"'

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
check "audit: headers refuses a url that is not https://" 'sh "$skills/site-audit/audit.sh" headers http://example.test 2>"$tmp/audit.err"; [ $? = 2 ] && grep -q "https://" "$tmp/audit.err"'
rm "$tmp/bin/curl"

# audit.sh pages
mkdir -p "$tmp/site/blog"
touch "$tmp/site/index.html" "$tmp/site/blog/index.html"
cat >"$tmp/bin/npx" <<NPX
#!/bin/sh
echo "\$*" >>"$tmp/npx.log"
case "\$*" in
  *lighthouse*)
    out=\$(printf '%s\n' "\$@" | sed -n 's/^--output-path=//p')
    score=1; seo=1
    case "\$*" in *blog*) score=0.8;; esac
    case "\$*" in *404*|*private*|*low*) seo=0.5;; esac
    case "\$*" in *nocategory*) printf '{"categories":{"performance":{"score":1}}}' >"\$out"; exit 0;; esac
    printf '{"categories":{"seo":{"score":%s,"auditRefs":[{"id":"is-crawlable"}]},"best-practices":{"score":1,"auditRefs":[]},"performance":{"score":%s,"auditRefs":[{"id":"x"}]},"accessibility":{"score":1,"auditRefs":[]}},"audits":{"x":{"id":"x","title":"Slow","score":0.5,"scoreDisplayMode":"numeric"},"is-crawlable":{"id":"is-crawlable","title":"Blocked from indexing","score":0,"scoreDisplayMode":"binary"}}}' "\$seo" "\$score" >"\$out";;
  *pa11y*) case "\$*" in *blog*) echo "boom" >&2; exit 2;; *) echo "[]";; esac;;
esac
NPX
chmod +x "$tmp/bin/npx"
out=$(sh "$skills/site-audit/audit.sh" pages http://localhost:1 "$tmp/site")
status=$?
check "audit: pa11y that can't run fails" '[ "$status" = 1 ] && printf "%s\n" "$out" | grep -q "/blog/: pa11y could not run"'
check "audit: a skipped folder is left out" '! sh "$skills/site-audit/audit.sh" pages http://localhost:1 "$tmp/site" blog | grep -q blog'
check "audit: pa11y waits 1000 ms by default" 'grep "pa11y" "$tmp/npx.log" | grep -q -- "--wait 1000 "'
: >"$tmp/npx.log"
PA11Y_WAIT=2500 sh "$skills/site-audit/audit.sh" pages http://localhost:1 "$tmp/site" blog >/dev/null
check "audit: PA11Y_WAIT sets pa11y's wait" 'grep "pa11y" "$tmp/npx.log" | grep -q -- "--wait 2500 "'
check "audit: PA11Y_WAIT that is not a number stops it" 'PA11Y_WAIT=2s sh "$skills/site-audit/audit.sh" pages http://localhost:1 "$tmp/site" >/dev/null 2>"$tmp/audit.err"; [ $? = 2 ] && grep -q PA11Y_WAIT "$tmp/audit.err"'
check "audit: pages needs a build folder" 'sh "$skills/site-audit/audit.sh" pages http://localhost:1 2>&1 >/dev/null | grep -q "usage: audit.sh pages"'
mkdir -p "$tmp/site2/private" "$tmp/site2/a.b" "$tmp/site2/axb"
touch "$tmp/site2/index.html" "$tmp/site2/404.html" "$tmp/site2/a.b/index.html" "$tmp/site2/axb/index.html"
printf '<html><head><meta content="noindex, nofollow" name="robots"></head></html>\n' >"$tmp/site2/private/index.html"
printf '<html><head><meta http-equiv="refresh" content="0; url=/"></head></html>\n' >"$tmp/site2/old.html"
: >"$tmp/npx.log"
out=$(sh "$skills/site-audit/audit.sh" pages http://localhost:1 "$tmp/site2" a.b/)
status=$?
check "audit: 404.html and a noindex page get no warning for a low SEO score, which it prints" '[ "$status" = 0 ] && ! printf "%s\n" "$out" | grep -q "warning" && printf "%s\n" "$out" | grep -qE "^/404.html +mobile +100 +100 +100 +50" && printf "%s\n" "$out" | grep -qE "^/private/ +desktop .* 50$" && printf "%s\n" "$out" | grep -q "SEO not counted"'
check "audit: a redirect stub is left out" '! grep -q "localhost:1/old" "$tmp/npx.log"'
check "audit: a skip is a literal path prefix" '! grep -qF "localhost:1/a.b/" "$tmp/npx.log" && grep -qF "localhost:1/axb/" "$tmp/npx.log"'
check "audit: keeps a Lighthouse report for each page and device" 'dir=$(printf "%s\n" "$out" | sed -n "s/^Lighthouse reports: //p") && [ -f "$dir/private_index-mobile.json" ] && [ -f "$dir/404-desktop.json" ]'
mkdir -p "$tmp/site3/low" && touch "$tmp/site3/low/index.html"
out=$(sh "$skills/site-audit/audit.sh" pages http://localhost:1 "$tmp/site3")
status=$?
check "audit: a score below the aim is a warning that names the audit, not a failure" '[ "$status" = 0 ] && printf "%s\n" "$out" | grep -q "warning: below the aim" && printf "%s\n" "$out" | grep -q "is-crawlable"'
mkdir -p "$tmp/site4/nocategory" && touch "$tmp/site4/nocategory/index.html"
out=$(sh "$skills/site-audit/audit.sh" pages http://localhost:1 "$tmp/site4")
check "audit: a report without all four scores fails" '[ $? = 1 ] && printf "%s\n" "$out" | grep -q "Lighthouse could not run"'
rm "$tmp/bin/npx"

# setup.sh
mkdir -p "$tmp/tools" "$tmp/brew"
for tool in grep jq; do ln -sf "$(command -v "$tool")" "$tmp/tools/$tool"; done
printf '#!/bin/sh\necho "$*" >>"%s/brew.log"\n' "$tmp" >"$tmp/brew/brew"
chmod +x "$tmp/brew/brew"
check "setup: names a missing yq and installs nothing" '! PATH=$tmp/brew:$tmp/tools /bin/sh "$skills/guidelines/setup.sh" 2>"$tmp/setup.err" && grep -q "yq (github.com/mikefarah/yq) is missing" "$tmp/setup.err" && [ ! -e "$tmp/brew.log" ]'
printf '#!/bin/sh\necho "yq 3.4 (python)"\n' >"$tmp/tools/yq" && chmod +x "$tmp/tools/yq"
check "setup: the Python yq does not count" '! PATH=$tmp/tools /bin/sh "$skills/guidelines/setup.sh" 2>/dev/null'
printf '#!/bin/sh\necho "yq (https://github.com/mikefarah/yq/) version v4"\n' >"$tmp/tools/yq"
check "setup: passes with jq and yq" 'PATH=$tmp/tools /bin/sh "$skills/guidelines/setup.sh"'
rm "$tmp/tools/jq"
check "setup: names a missing jq" 'PATH=$tmp/tools /bin/sh "$skills/guidelines/setup.sh" 2>&1 | grep -q "jq is missing"'

# check-skill-refs.sh
repo refs
mkdir -p .agents/skills/a/references .agents/skills/b
printf -- '---\nname: a\n---\n\nSee "Moved".\n' >.agents/skills/a/SKILL.md
printf '## Moved\n' >.agents/skills/a/references/more.md
printf -- '---\nname: b\n---\n\n"Moved" in the `a` skill.\n' >.agents/skills/b/SKILL.md
check "refs: a section in a reference file counts" 'sh "$skills/housekeeping/check-skill-refs.sh"'
printf 'Then see "Gone" here.\n' >>.agents/skills/a/references/more.md
check "refs: without --references, reference files are not read, as before" 'sh "$skills/housekeeping/check-skill-refs.sh" >/dev/null'
check "refs: with --references, a broken reference in a reference file fails" '! sh "$skills/housekeeping/check-skill-refs.sh" --references >/dev/null'
printf '## Moved\n' >.agents/skills/a/references/more.md
printf -- '---\nname: b\n---\n\nRun `sh .agents/skills/b/run.sh`, then read `.agents/skills/a/references/more.md`.\n' >.agents/skills/b/SKILL.md
touch .agents/skills/b/run.sh
check "refs: paths from the repository root that exist pass" 'sh "$skills/housekeeping/check-skill-refs.sh" --references'
printf 'See `.agents/skills/b/gone.sh`.\n' >>.agents/skills/b/SKILL.md
check "refs: with --references, a path under .agents/skills/ that does not exist fails" 'sh "$skills/housekeeping/check-skill-refs.sh" --references | grep -q "no .agents/skills/b/gone.sh" && sh "$skills/housekeeping/check-skill-refs.sh" >/dev/null'
rm .agents/skills/b/SKILL.md
printf -- '---\nname: b\n---\n\nStart from `templates/x.md`.\n' >.agents/skills/b/SKILL.md
check "refs: with --references, a templates/ or references/ path not from the root fails" 'sh "$skills/housekeeping/check-skill-refs.sh" --references | grep -q "b/SKILL.md:5: a path that does not start"'
printf -- '---\nname: b\n---\n\nRun `sh .agents/skills/c/x.sh`.\n' >.agents/skills/b/SKILL.md
printf 'v1\nb\n' >.agents/skills/.baseline
check "refs: a path into a skill the project doesn't use passes in a shared skill" 'sh "$skills/housekeeping/check-skill-refs.sh" --references'

# install.sh
install=$skills/../../bin/install.sh
repo install
printf 'node_modules/' >.gitignore
sh "$install" >"$tmp/install.out" 2>&1
check "install: the shared skills, and a project skill from its template" '[ -f .agents/skills/guidelines/worktree.sh ] && grep -q "^# <Project name>" .agents/skills/project/SKILL.md'
check "install: the settings, the docs, the changelog and the pointers to the skills" '[ "$(sh .agents/skills/guidelines/settings.sh involvement.review)" = on-pr ] && grep -q "^## 1. <First step>" docs/roadmap.md && [ -f docs/decisions.md ] && grep -q "^# Changelog" CHANGELOG.md && [ -f AGENTS.md ] && [ -f CLAUDE.md ] && [ -f .claude/skills/guidelines/SKILL.md ]'
check "install: .gitignore keeps its lines and ignores .worktrees/" '[ "$(sed -n 1p .gitignore)" = node_modules/ ] && grep -qxF ".worktrees/" .gitignore'
check "install: the references of a new install hold" 'sh .agents/skills/housekeeping/check-skill-refs.sh --references'
echo mine >.agents/skills/project/SKILL.md
echo mine >AGENTS.md
rm -rf .agents/skills/release
sh "$install" >"$tmp/install.out" 2>&1
check "install: a second run keeps what is there and adds what is gone" '[ "$(cat .agents/skills/project/SKILL.md)" = mine ] && [ "$(cat AGENTS.md)" = mine ] && grep -q "^kept   AGENTS.md" "$tmp/install.out" && [ -f .agents/skills/release/SKILL.md ] && [ "$(grep -cxF ".worktrees/" .gitignore)" = 1 ]'
mkdir sub
check "install: refuses outside the root of a repository" '! (cd sub && sh "$install") >/dev/null 2>&1 && [ ! -e sub/.agents ]'
check "install: refuses in the baseline itself" '(cd "$skills/../.." && sh "$install" 2>&1) | grep -q "the baseline itself"'

exit "$failed"
