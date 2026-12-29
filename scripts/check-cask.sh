#!/bin/bash
# Installs the last commit through Homebrew the way people do, opens it and removes it again. CI runs this on
# every macOS that pomo supports, because the build happens on their Macs and not on ours.
set -euo pipefail
cd "$(dirname "$0")/.."

# It ends by removing pomo with its settings, which must not be somebody's own.
if [ -e /Applications/pomo.app ]; then
    echo "error: pomo is installed here, and this would remove it with its settings" >&2
    exit 1
fi

export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ENV_HINTS=1
tap=pmbrull/pomo-check
cleanup() {
    brew uninstall --zap --cask "$tap/pomo" || true
    brew untap --force "$tap" || true
}
trap cleanup EXIT

./scripts/make-cask.sh --local
brew tap-new --no-git "$tap" >/dev/null
casks="$(brew --repository "$tap")/Casks"
mkdir -p "$casks"
cp .build/pomo.rb "$casks/"
brew install --cask "$tap/pomo"

open /Applications/pomo.app
sleep 5
pgrep -f /Applications/pomo.app/Contents/MacOS/pomo >/dev/null || { echo "error: it does not open" >&2; exit 1; }
/Applications/pomo.app/Contents/MacOS/pomo doctor
echo "installed, opened"
