# ADR-0004: brew builds pomo on your Mac

- Status: accepted
- Date: 2026-12-29

## Context

`brew install` has to be enough, for anybody. macOS refuses a downloaded app that Apple has not checked,
Apple only checks apps from paid developer accounts, and pomo should not stop installing the day nobody pays
for one. Homebrew marks everything it downloads for a cask as downloaded, and has no option any more to leave
that out.

An app that was built on the Mac itself carries no such mark. macOS opens it without a question.

## Decision

The cask downloads the source of a tagged version, runs `scripts/brew-build.sh` in it, and moves the app that
comes out to `/Applications`. It lives in [pmbrull/homebrew-tap](https://github.com/pmbrull/homebrew-tap),
and `scripts/make-cask.sh` writes it.

Tried or considered, and not taken:

- **A formula** builds from source too, but leaves the app in Homebrew's own folder, where Spotlight does not
  look. It also refuses to build with Command Line Tools older than Homebrew likes, when a cask does not mind.
- **A finished app that Apple has not checked.** Everybody would have to allow it in System Settings by hand,
  or the cask would have to remove the mark, which switches off a safety check on somebody else's Mac.

## Consequences

- A release is a tag and a checksum. There is no certificate, no secret, and no Mac that alone can release.
- The first install takes a while, 15 seconds on a fast Mac and a minute or two on a slow one, and needs Swift
  6: Xcode 16, or Command Line Tools of the same age. Homebrew asks for those tools anyway. When they are too
  old or broken, the script says what to do.
- The build happens on Macs we never see, so CI installs the cask on macOS 15 and 26, on Apple silicon and
  Intel, and tries the blocking there too (`scripts/check-cask.sh`).
- `SMAppService`, the newer way to open at login, refuses an app without a certificate ("operation not
  permitted"). pomo puts a file in `~/Library/LaunchAgents` instead.
- `brew uninstall --zap` removes that file and the settings, and plain `brew uninstall` leaves both. Listed
  under `uninstall` it would also go on every upgrade, and switch opening at login off each time.
- On every upgrade Homebrew says that pomo's signer changed. That matters to apps that hold permissions, and
  pomo has none.
