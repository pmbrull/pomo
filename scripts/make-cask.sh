#!/bin/bash
# Writes .build/pomo.rb, the Homebrew cask, with the version and checksum filled in. Copy it to
# homebrew-tap/Casks/pomo.rb (docs/runbooks/release.md).
#
# People download the source as GitHub packs it for the tag, so that is what the checksum is taken from.
# `--local` packs the last commit instead, to try the cask before anything is published (check-cask.sh).
set -euo pipefail
cd "$(dirname "$0")/.."

version=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)
bundle_id=$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" Resources/Info.plist)

# Both end up in Ruby that brew runs on other people's Macs.
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "error: version '$version' is not X.Y.Z" >&2; exit 1; }
[[ $bundle_id =~ ^[A-Za-z0-9.-]+$ ]] || { echo "error: odd bundle id '$bundle_id'" >&2; exit 1; }

mkdir -p .build
source=".build/pomo-$version.tar.gz"
if [ "${1:-}" = "--local" ]; then
    git archive --prefix="pomo-$version/" --output="$source" HEAD
    url="file://$PWD/.build/pomo-#{version}.tar.gz"
    echo "warning: this cask only works on this Mac. Do not publish it." >&2
else
    url="https://github.com/pmbrull/pomo/archive/refs/tags/v#{version}.tar.gz"
    curl --fail --silent --show-error --location --output "$source" "${url/\#\{version\}/$version}"
fi
sha=$(shasum -a 256 "$source" | cut -d' ' -f1)

# `macos: :sequoia` means that version or newer. It is LSMinimumSystemVersion by its name.
#
# brew runs the installer script before it moves the app, whatever the order here, which is the one that
# `brew style` wants.
#
# The file that opens pomo at login goes with `--zap` only. Under `uninstall` it would go on every upgrade too,
# and the switch in settings would be off again each time.
cat > .build/pomo.rb <<CASK
cask "pomo" do
  version "$version"
  sha256 "$sha"

  url "$url"
  name "pomo"
  desc "Menu bar study timer that keeps every other app out of the way"
  homepage "https://github.com/pmbrull/pomo"

  depends_on macos: :sequoia

  app "pomo-#{version}/pomo.app"
  installer script: {
    executable: "/bin/bash",
    args:       ["#{staged_path}/pomo-#{version}/scripts/brew-build.sh"],
  }

  uninstall quit: "$bundle_id"

  zap launchctl: "$bundle_id",
      trash:     "~/Library/Preferences/$bundle_id.plist"

  caveats <<~EOS
    Open pomo once, and its clock appears in the menu bar:
      open -a pomo
  EOS
end
CASK
cat .build/pomo.rb
