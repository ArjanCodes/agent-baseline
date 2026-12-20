#!/bin/bash
# The checks of the command-line tool in cli/: what CI runs for it on a PR.
#   bash bin/check-cli.sh
# Needs cargo, with rustfmt and clippy, and git.
cd "$(dirname "$0")/../cli" || exit 1
cargo fmt --check &&
  cargo clippy --locked --all-targets -- -D warnings &&
  cargo test --locked
