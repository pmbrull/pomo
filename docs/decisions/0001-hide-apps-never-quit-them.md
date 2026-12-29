# ADR-0001: hide apps, never quit them

- Status: accepted
- Date: 2026-12-29

## Context

While a round runs, only the chosen apps may be used. macOS has no public way for one app to stop
another from opening. What iPhone blockers use, Screen Time, is marked unavailable to Mac apps.

## Decision

pomo **hides** a blocked app and brings the last allowed one forward. It never quits an app, never closes a
window, and asks for no permission. What cannot be hidden, an app in full screen, is **covered** with a
panel of pomo's own. `scripts/check-architecture.sh` fails the build if code appears that would quit an app
or need a permission.

## What macOS really does

Measured on macOS 27.3.1, with throwaway apps, because none of it is documented. `Chase` and
`ScreenContents` in the library are these observations turned into rules, and their tests repeat them.

1. `hide()` answers "no" even when it works, and `isHidden` still has the old value at the moment an app
   comes forward. So pomo looks again a moment later, and does not trust the answer.
2. An app that is still launching brings itself back. pomo keeps watching until it has been gone for three
   seconds.
3. An app hidden just before its first window opens is called hidden **with the window in plain sight**: 3 of
   5 launches in the foreground. Hiding it again does nothing, and neither does showing and hiding it in one
   go. Showing it, waiting 50 ms and hiding it works. So the truth is the list of windows on screen, not the
   flag.
4. A window in full screen ignores hiding. The app loses the keyboard and stays in sight, and with two
   displays it stays there when you go back to your notes on the other one.
5. A window that floats can be put in front of a full-screen app. It stays when that space is left, so it
   has to be taken down again: pomo looks every quarter of a second while a cover is up.
6. On a display with a notch, full screen stops at the menu bar and is exactly as large as a window made to
   fill the desktop. What tells them apart is what else is there: an ordinary desktop has Finder's icon
   layer or other apps' windows on it, a full-screen space does not.
7. Reading the list of windows needs no permission as long as nobody asks for their titles.

## Consequences

- A blocked app can be seen before it goes: at most about 60 ms when it was running, up to 430 ms in nine
  fresh launches.
- Nothing in a blocked app is lost, and it goes on working: music plays, downloads finish.
- Banners still appear. That is each app's own doing, and macOS lets nobody switch a Focus on.
- An ordinary window that survives six tries is left alone and written to the log. Fighting over the
  keyboard for a whole round would be worse than one window in sight.
- It depends on undocumented behaviour, so a new macOS can break it. `pomo doctor --bounce <bundle id>` is
  how to find out: it blocks one app for 30 seconds and says how each try ended.

## Alternatives

- **Quit blocked apps.** Nothing to see, but drafts and state are lost.
- **Accessibility.** Can minimise and move windows of other apps, and asks for the scariest permission there
  is to do it.
- **An invisible window to pull the Mac out of a full-screen space.** Tried and measured: it does nothing.
