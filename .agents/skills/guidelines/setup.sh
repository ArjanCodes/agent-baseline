#!/bin/sh
# Installs jq and yq (github.com/mikefarah/yq) when they are missing: the
# scripts of the skills need them, and source this file to get them.
#   sh .agents/skills/guidelines/setup.sh
# With Homebrew: brew install. Otherwise jq comes from the system's package
# manager, and yq from its official release, checked against the release's
# SHA-256, into ~/.local/bin.
PATH=$PATH:$HOME/.local/bin
export PATH

setup_has_yq() { command -v yq >/dev/null && yq --version 2>&1 | grep -q mikefarah; }
setup_fail() { echo "setup.sh: $1" >&2; exit 1; }

setup_install() {
  if command -v brew >/dev/null; then
    command -v jq >/dev/null || brew install jq >&2 || setup_fail "brew install jq failed."
    setup_has_yq || brew install yq >&2 || setup_fail "brew install yq failed."
    return
  fi
  setup_sudo=
  [ "$(id -u)" = 0 ] || setup_sudo="sudo -n"
  if ! command -v jq >/dev/null; then
    if command -v apt-get >/dev/null; then
      $setup_sudo apt-get update -qq >&2 && $setup_sudo apt-get install -y -qq jq >&2
    elif command -v dnf >/dev/null; then $setup_sudo dnf install -y -q jq >&2
    elif command -v apk >/dev/null; then $setup_sudo apk add -q jq >&2
    elif command -v pacman >/dev/null; then $setup_sudo pacman -S --noconfirm jq >&2
    fi
    command -v jq >/dev/null || setup_fail "could not install jq: install it, then run this again."
  fi
  setup_has_yq && return
  setup_os=$(uname -s | tr '[:upper:]' '[:lower:]')
  case $(uname -m) in
    x86_64 | amd64) setup_arch=amd64 ;;
    aarch64 | arm64) setup_arch=arm64 ;;
    *) setup_fail "no yq release for $(uname -m): install yq from github.com/mikefarah/yq." ;;
  esac
  setup_name=yq_${setup_os}_$setup_arch
  setup_url=https://github.com/mikefarah/yq/releases/latest/download
  setup_dir=$(mktemp -d)
  if ! { curl -fsSL -o "$setup_dir/yq" "$setup_url/$setup_name" &&
    curl -fsSL -o "$setup_dir/checksums" "$setup_url/checksums" &&
    curl -fsSL -o "$setup_dir/order" "$setup_url/checksums_hashes_order"; }; then
    rm -rf "$setup_dir"
    setup_fail "could not download yq."
  fi
  setup_column=$(grep -n '^SHA-256$' "$setup_dir/order" | cut -d: -f1)
  setup_want=$(awk -v name="$setup_name" -v column="$setup_column" '$1 == name { print $(column + 1) }' "$setup_dir/checksums")
  setup_got=$( (sha256sum "$setup_dir/yq" 2>/dev/null || shasum -a 256 "$setup_dir/yq") | cut -d' ' -f1)
  if [ -z "$setup_want" ] || [ "$setup_want" != "$setup_got" ]; then
    rm -rf "$setup_dir"
    setup_fail "the yq download does not match its SHA-256."
  fi
  mkdir -p "$HOME/.local/bin"
  mv "$setup_dir/yq" "$HOME/.local/bin/yq"
  chmod 755 "$HOME/.local/bin/yq"
  rm -rf "$setup_dir"
  setup_has_yq || setup_fail "another yq comes first on PATH: put $HOME/.local/bin before it."
}

if ! command -v jq >/dev/null || ! setup_has_yq; then
  echo "Installing jq and yq, which the skills' scripts need." >&2
  setup_install
fi
