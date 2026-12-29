#!/bin/bash
# Builds pomo on the Mac that installs it (ADR-0004). The Homebrew cask runs this in its own copy of the source
# and then moves pomo.app to /Applications. brew keeps that copy, so nothing else that was built may stay in it.
set -euo pipefail
cd "$(dirname "$0")/.."

log=$(mktemp)
trap 'rm -rf "$log" .build' EXIT

echo "building pomo on this Mac, which takes about a minute"
if ! make app CONFIG=release >"$log" 2>&1; then
    tail -30 "$log" >&2
    cat >&2 <<'HELP'

pomo could not be built. It needs Xcode 16 or newer, or Apple's Command Line Tools of the same age.
Update Xcode in the App Store, or the tools in System Settings, General, Software Update. If there is no
update for the tools, get them afresh:

  sudo rm -rf /Library/Developer/CommandLineTools
  xcode-select --install

Then install pomo again.
HELP
    exit 1
fi
rm -rf pomo.app
mv .build/pomo.app pomo.app
