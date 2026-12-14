#!/bin/sh
# Starts and ends the worktree of one job. Run from the repository root.
#   sh .agents/skills/guidelines/worktree.sh new <branch>
#     a worktree in .worktrees/<branch>, on a new branch from the latest
#     origin/<branch setting>; prints its path
#   sh .agents/skills/guidelines/worktree.sh done <branch>
#     after the merge: removes the worktree and the branch, and pulls the
#     main checkout
set -e
command=$1
name=$2
case $command in new | done) ;; *)
  echo "usage: worktree.sh new|done <branch>" >&2
  exit 2
  ;;
esac
[ -n "$name" ] || { echo "usage: worktree.sh $command <branch>" >&2; exit 2; }
root=$(cd "$(git rev-parse --path-format=absolute --git-common-dir)/.." && pwd)
base=$(cd "$root" && sh "$(cd "$(dirname "$0")" && pwd)/settings.sh" branch)
path=$root/.worktrees/$name

if [ "$command" = new ]; then
  git -C "$root" fetch -q origin "$base"
  git -C "$root" worktree add -q "$path" -b "$name" "origin/$base"
  echo "$path"
  exit 0
fi

git -C "$root" worktree remove "$path"
git -C "$root" branch -D "$name"
git -C "$root" worktree prune
if [ "$(git -C "$root" branch --show-current)" = "$base" ]; then
  git -C "$root" pull -q --ff-only
else
  echo "The main checkout is not on $base: switch it and pull." >&2
fi
