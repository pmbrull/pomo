# pomo: design

Date: 2026-12-29. The look was approved on screen the same day ("looks great, go ahead with
implementation"). Everything marked **(my call)** was filled in by the builder afterwards and has
not been confirmed; change any of it.

## What it is, and why

A menu bar timer for studying. You press start, and for the next 25 minutes only the apps you chose
stay open. Try to open anything else and you are back in your notes before you have read a word of
it. The timer is an ordinary clock face showing the real time, with your study time marked on it.

It is made for studying in one or two apps, such as Obsidian and Books. The problem is not a
missing timer, it is chat and the browser being one keystroke away.

## Decided by the user

- A menu bar app made the way OnAir was made, installable with brew.
- While studying, only chosen apps can be used, for example Obsidian and one more.
- Focus times can be configured.
- Blocking is a **bounce**: the app hides at once, you are back where you were, a small card shows how
  long is left. The app keeps running and nothing in it is lost.
- The clock is **analog and shows the actual time**. Start and end are marked in a different colour
  and the time between them is shaded. No animation.
- The water clock's colours: deep blue-green face, teal study time, amber start and end.
- Tried on the mockup: numbers at 12, 3, 6 and 9; the part already studied fades.

The mockup is the reference for every size and colour. Its values are in the plan.

## Goals

- Starting a study round takes two clicks.
- Opening a blocked app never leaves it on screen, including while it is still launching.
- A glance at the menu bar or the clock answers "how long until I can stop".
- Works for whoever installs it. No app is chosen at first and nothing is hidden, the panel asks for the
  apps, and picking them takes a minute. **Decided by the user**: the first build preselected two apps,
  which other people may not have.

## Not goals

- A lock. Quitting pomo ends the block. This is a nudge for someone who wants it.
- Blocking websites, or silencing other apps' notifications. macOS offers no public way to switch a
  Focus on, so Slack banners still appear.
- Statistics, history, accounts, sync, anything that uses the network.

## What would make it a failure even if it works

- Losing work: pomo must never quit an app or close a window.
- Hiding something the system needs answered, such as a password prompt.
- Asking for scary permissions to do a small job. It needs none.
- Looking like a stock settings pane.

## How it behaves

**Ready.** The slice starts at the current minute and slides along with real time, drawn dashed
because it is only a plan. Drag the end marker to change the length in 5 minute steps, from 5 to 60.
The dial holds one hour, so 60 is the maximum. Dragging changes the setup's own focus length, so the
clock and the settings never disagree **(my call)**.

**Focusing.** Start and end are fixed. The minute hand walks from one to the other; what is behind it
fades. A faint green arc after the end marker shows the break to come.

**Break.** Starts by itself when the round ends. Same clock in green, every app can be opened. Every
fourth break is the long one **(my call: 25 / 5 / 15 minutes, 4 rounds, all configurable)**. When it
ends, pomo waits for you to press start, so it never blocks apps while you are away. A switch makes
the next round start by itself **(my call)**.

**Pause (my call).** Every app can be opened, and the end marker slides later for as long as you stay paused,
so the cost is visible on the clock. This is also the way out when you need a blocked app: there is no
"let me in" button on the card, because that button would be pressed every time. Resuming hides the
blocked apps again.

**End early.** Back to ready, and every app pomo hid is shown again. The round does not count. The same
happens when pomo quits. On a break or a pause they stay hidden until somebody opens them: ten windows
jumping back is no rest **(my call)**.

**Skip break.** Starts the next round.

**Rounds.** The counter says which round of the set you are in. It starts over after the long break,
or after being away for as long as a long break **(my call)**.

**The Mac slept.** Times are real times, so pomo catches up by the clock: asleep past the end of the
round means the break ran too. Anything that ended more than a minute ago passes without a card or
a sound, and a round never starts by itself in the past **(my call)**.

## Blocking

A **setup** is a named set of apps with its own lengths, for example "study". It blocks either
everything except its apps, or only its apps **(my call: the second mode)**. A setup with no apps
blocks nothing and works as a plain timer.

Never blocked, whatever the setup says:

- pomo itself;
- anything under `/System/Library`: Finder, the Dock, password prompts, Archive Utility;
- apps without a Dock icon, such as Raycast and other menu bar tools.

At the start of a round every blocked app is hidden and, if one of them was in front, the most recently
used allowed app comes forward. A link opened from a chosen app loads in the hidden browser and is
waiting there at the break.

Changing the list in the middle of a round counts at once for the app that was ticked. Hiding everything
else waits until settings are closed or left: somebody who ticks the first app is still choosing
**(my call)**.

How macOS behaves when an app is hidden was measured on this Mac, and is written down in
[ADR-0001](../../decisions/0001-hide-apps-never-quit-them.md). Hiding once is not enough, so pomo brings
the allowed app forward, hides the other, looks at what is really on screen, and repeats until it holds.

An app in **full screen** cannot be hidden at all, and with two displays it stays in sight next to the
notes. pomo puts a dark curtain with the clock in front of it and takes it away once the app is gone
**(my call, added while building)**.

## What is on screen

- **Menu bar:** a small clock with the slice on it and the minutes left. Just the clock when ready,
  green on a break.
- **Panel:** the clock, the time left in large thin type, the chosen apps, one or two buttons. Always
  dark. A "⋯" in the corner holds settings and quit; the mockup had no room for them **(my call)**.
- **Card:** the blocked app's icon in grey, "not yet", "slack opens at 12:51". Two and a half seconds,
  never takes the keyboard. The same card says when a break starts and ends, with a soft chime that
  can be switched off **(my call)**.
- **Settings:** setups on the left, the chosen one on the right with its apps and lengths. General has
  the chime, starting rounds by itself, and launch at login. **The list of apps can be changed at any
  time**, which the user asked for again while it was being built: every installed app with a tick box, a
  search field, and "choose it yourself" for apps that live elsewhere. The row of apps in the panel opens
  it, and a change counts at once, also in the middle of a round **(my call)**.

Type is JetBrains Mono, shipped inside the app under its open licence, in lower case.

## Approaches considered

**How to block.**

1. *Bounce with ordinary app hiding.* No permissions, nothing is lost, works on every app. An app can be
   seen for a fraction of a second. **Chosen by the user.**
2. *Quit blocked apps.* Nothing to see, but loses state and drafts.
3. *Screen Time.* What iPhone blockers use. Apple marks it unavailable to Mac apps.

**How to build the window.**

1. *SwiftUI's `MenuBarExtra`*, as OnAir does. Least code, but the system draws the window's background
   and corners, so the approved look cannot be reproduced.
2. *Our own status item and panel, SwiftUI inside.* About 150 lines more, and full control of the look.
   **(my call)**

**How to structure it.** OnAir's shape: a library with every rule and no window code, tested without
running the app, and a thin app that carries out what the library decides. A single file app would be
quicker to write and impossible to test. **(my call)**

## Constraints

- macOS 15 or later, Apple silicon and Intel. Swift 6, SwiftPM, no third-party code.
- No permissions, no network, never quits another app. The build fails if code appears that would.
- Bundle id `io.umamidata.pomo`. Installed with `brew install --cask pmbrull/tap/pomo`, which builds it on
  the spot, because it has to work without a paid Apple account
  ([ADR-0004](../../decisions/0004-brew-builds-pomo-on-your-mac.md)).

## Left to the builder

File layout, names, the settings window's exact look, the icon (the clock face), and the order of work.

## Known limits

- A blocked app can flash for about 60 ms, and for up to about 430 ms while launching.
- Notification banners still show.
- It rests on behaviour of macOS that is not documented and was measured on macOS 27.3. On 15 and 26, CI
  tries that an ordinary app is kept away. Full screen, with one display and with two, was only tried on
  27.3.
