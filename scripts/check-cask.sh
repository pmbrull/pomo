#!/bin/bash
# Installs the last commit through Homebrew the way people do, opens it, lets it block Calculator, and removes
# it again. CI runs this on the older versions of macOS that pomo supports. The build happens on people's own
# Macs, and hiding apps rests on behaviour that Apple does not document.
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
# By hand, because `brew tap-new` leaves brew in developer mode.
casks="$(brew --repository "$tap")/Casks"
mkdir -p "$casks"
cp .build/pomo.rb "$casks/"
brew install --cask "$tap/pomo"

log=$(mktemp)
open --stderr "$log" /Applications/pomo.app
sleep 5
if ! pgrep -f /Applications/pomo.app/Contents/MacOS/pomo >/dev/null; then
    echo "error: it does not stay open. What it said, and the crash report:" >&2
    cat "$log" >&2
    sleep 5
    find ~/Library/Logs/DiagnosticReports -name 'pomo-*.ips' -mmin -2 -exec cat {} + >&2
    exit 1
fi
/Applications/pomo.app/Contents/MacOS/pomo doctor

/Applications/pomo.app/Contents/MacOS/pomo doctor --bounce com.apple.calculator | tee "$log" &
sleep 3
for _ in 1 2 3; do
    open -a Calculator
    sleep 5
done
wait
if [ "$(grep -c "came forward" "$log")" -lt 3 ] || ! grep -q "out of sight" "$log" ||
    grep -q "STILL THERE" "$log"; then
    echo "error: Calculator was not kept away" >&2
    exit 1
fi
echo "installed, opened, and it keeps an app away"
