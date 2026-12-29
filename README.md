# pomo

A study timer for the Mac's menu bar. Press start, and until the round is over only the apps you chose
stay open. Open anything else and you are back in your notes before you have read a word of it.

<p align="center">
  <img src="docs/images/panel.png" width="300" alt="The panel: a clock with 25 minutes marked on it, and the time left">
  <img src="docs/images/break.png" width="300" alt="The same clock in green, on a break">
</p>

The clock is a real one and shows the actual time. Your study time is marked on it, start and end in
amber, so one look tells you when you can stop. There is nothing to watch: it only moves as fast as time
does.

## Install

```bash
brew install --cask pmbrull/tap/pomo
open -a pomo
```

It needs macOS 15 or later, on Apple silicon or Intel. brew builds pomo on your Mac, so give it a minute
([why](docs/decisions/0004-brew-builds-pomo-on-your-mac.md)). To remove it with everything it saved:
`brew uninstall --zap pomo`.

The first time, the panel opens by itself under the small clock in the menu bar. Choose the apps that stay
open and press start. Until you have chosen some, pomo is a plain timer and hides nothing.

If you cannot see the clock, the menu bar is full: open pomo again, from Spotlight or with `open -a pomo`, and
the panel opens. That works in the middle of a round too.

Without brew, you need Xcode 16 or later, and nothing else:

```bash
git clone https://github.com/pmbrull/pomo.git && cd pomo
make install && open /Applications/pomo.app
```

## Studying

**Start** hides every app that is not on your list. For the rest of the round they bounce: open one and it
is gone at once, with a small card saying when it opens again. The apps keep running and nothing in them
is lost.

<p align="center"><img src="docs/images/card.png" width="336" alt="A card: not yet, slack opens at 12:51"></p>

An app in full screen cannot be hidden, so pomo puts a dark curtain with the clock in front of it instead.

**The break** starts by itself, and every app can be opened again. When it is over, pomo waits for you to
press start, so it never blocks anything while you are away. Every fourth break is a long one.

**Pause** is the way out when you really need another app. Nothing is blocked while you are paused, and the
end of the round moves later for as long as that lasts. There is no "let me in" button on the card on
purpose: it would be pressed every time.

**End early**, or quit pomo, and every window it hid is back where it was. On a break or a pause they stay
hidden until you open them, so you are not greeted by all of them at once.

Drag the amber mark at the end of the slice to make a round longer or shorter, up to an hour.

## Choosing the apps

Click the row of apps in the panel, or press ⌘, in it. Tick what you need for studying; it can be changed at
any time, also in the middle of a round.

<p align="center"><img src="docs/images/settings.png" width="620" alt="Settings: the apps that stay open, with a search field, and the lengths of rounds and breaks"></p>

You can keep several setups, each with its own apps and lengths: "study" with two apps, "write" with three.
A setup can also work the other way round and hide only the apps on its list.

Never blocked, whatever you choose: pomo, the parts of macOS such as Finder and password prompts, and apps
without a Dock icon, such as Raycast.

## What it does not do

- It is not a lock. Quit pomo and nothing is blocked any more.
- It does not block websites, and it cannot silence other apps: Slack's banners still appear. macOS gives
  apps no way to switch a Focus on.
- It asks for no permission, never uses the network and never quits another app.
  [A check](scripts/check-architecture.sh) looks for code that would, and runs on every change.

A blocked app can be seen for a moment before it goes: usually less than a tenth of a second, up to half a
second when it was not running yet.

## If something looks wrong

`pomo doctor` says what your setup would block right now. `pomo doctor --bounce com.apple.calculator` really
blocks that one app for 30 seconds and tells you how it went:

```bash
/Applications/pomo.app/Contents/MacOS/pomo doctor
```

pomo was made on macOS 27. For macOS 15 and 26, GitHub's Macs install every change and try the blocking,
without a person in front of them: [these are the results](https://github.com/pmbrull/pomo/actions/workflows/verify.yml).
If it does not hold on yours, that output is what to put in
[an issue](https://github.com/pmbrull/pomo/issues).

## Working on it

`make help` lists everything; `make verify` is what has to pass. [ARCHITECTURE.md](ARCHITECTURE.md) explains
how it is put together and [docs/decisions](docs/decisions) why.

pomo is under the [MIT licence](LICENSE). The type is [JetBrains Mono](https://www.jetbrains.com/lp/mono/),
under the [Open Font License](Resources/Fonts/OFL.txt).
