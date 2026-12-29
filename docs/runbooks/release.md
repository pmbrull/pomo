# Releasing pomo

From a green `main` to `brew install --cask pmbrull/tap/pomo`. The reasons are in
[ADR-0004](../decisions/0004-brew-builds-pomo-on-your-mac.md).

1. **Version.** In `Resources/Info.plist`, raise `CFBundleShortVersionString` (X.Y.Z, which names the tag) and
   `CFBundleVersion` (a whole number, one more each time). Merge that.
2. **Check.** `make verify`, then `make run` and a look at it. After a macOS update also
   `.build/pomo.app/Contents/MacOS/pomo doctor --bounce com.apple.calculator`, and open Calculator a few
   times while it runs. CI has installed the cask on macOS 15 and 26; `make cask` does the same here, on a Mac
   where pomo is not installed.
3. **Publish it.** `gh release create vX.Y.Z --target main --generate-notes`.
4. **Update the tap.** `./scripts/make-cask.sh` downloads the source that GitHub packed for that tag and writes
   `.build/pomo.rb` with its checksum. Copy that to `Casks/pomo.rb` in
   [homebrew-tap](https://github.com/pmbrull/homebrew-tap), run `brew style` on it there, commit, push.
5. **Install it like anybody else.**

   ```bash
   brew update && brew install --cask pmbrull/tap/pomo && open -a pomo
   ```

A tag is final once the cask points at it. If something was wrong, release the next version: a tag that moves
changes the checksum, and brew then refuses to install.
