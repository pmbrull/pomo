# How pomo is put together

`PomoKit` decides and `pomo` carries out ([ADR-0002](docs/decisions/0002-every-rule-in-a-library-without-windows.md)).
No third-party code.

```
            the time, clicks                          an app comes forward
                   │                                           │
                   ▼                                           ▼
 pomo        Coordinator ───── which setup blocks now ───▶  Doorman ──▶ hide, or cover
                   │                                           │
 ──────────────────┼───────────────────────────────────────────┼──────────────────────
                   ▼                                           ▼
 PomoKit      FocusEngine                        Setup.blocks · Home · Chase · ScreenContents
```

## PomoKit

| File | Decides |
| --- | --- |
| `FocusEngine` | rounds, breaks, pauses, and catching up after the Mac slept |
| `Setup`, `Preferences` | apps and lengths, their limits, and what is saved |
| `BlockRule` | whether a setup blocks an app, and which app to go back to |
| `Bounce` | the next step in getting one app out of sight |
| `ScreenContents` | what an app has on screen, and whether it is in full screen |
| `Dial`, `DialFace` | the clock's geometry: hands, slice, markers, dragging |
| `AppShelf` | the order of the app list in settings, and searching it |
| `LoginItem` | the file that makes macOS open pomo at login |
| `Wording` | every sentence that depends on what is happening |

## pomo

| Folder | Does |
| --- | --- |
| `Coordinator` | owns the engine and the preferences, and wakes up when the next thing happens |
| `Blocking` | watches macOS, and hides |
| `MenuBar`, `Panel` | the small clock, and the panel under it |
| `Card` | the card that says "not yet", and the curtain over full screen |
| `Settings` | setups, the app list, general |
| `Look` | every colour and font, shared sizes, and the controls drawn with them |

## Promises

`make arch` checks these, and CI runs it.

1. `PomoKit` imports no window code.
2. pomo never quits another app.
3. pomo asks for no permission.
4. pomo never uses the network.
5. Colours and fonts live in `Look`.

And three that a check cannot see:

- **The library is told the time.** Nothing in it reads a clock, so a test can be about any moment.
- **Quitting ends the block.** Blocking exists only while pomo runs, and what it hid is shown again when it
  quits.
- **pomo sleeps between events.** The engine says when the next thing happens and the app waits for that. The
  one exception is a cover over a full-screen app, which is looked at four times a second while it is up.
