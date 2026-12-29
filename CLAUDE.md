# CLAUDE.md

pomo is a menu bar study timer for macOS. While a round runs, apps that are not on the list are hidden the
moment they come forward.

## Read first

- [ARCHITECTURE.md](ARCHITECTURE.md): which file decides what, and the promises.
- [docs/decisions](docs/decisions): why it is like this. **Read 0001 before touching the blocking**: macOS does
  not do what its documentation suggests, and every odd line there answers a measurement.
- [docs/superpowers/specs](docs/superpowers/specs): what was asked for, and what the builder filled in.

## Commands

```bash
make verify    # the gate: promises, format, lint, build, tests
make run       # build and open it
make shots     # draw every state to .build/shots, to look at a change without clicking through it
make doctor    # what the chosen setup would block right now
```

`POMO_SPEED=60 .build/pomo.app/Contents/MacOS/pomo` makes a minute pass in a second. Debug builds only.

## Rules

- **Decisions go in `PomoKit`, test first.** The app has no tests, so a rule written there is a rule nobody
  checks. Tests pass the time in; nothing in the kit reads a clock.
- **Never quit an app, ask for a permission or use the network.** `make arch` fails.
- **Colours, fonts and shared sizes go in `Look/`**, and a change of look is checked in `make shots`.
- Blocking is only proved by trying it: `pomo doctor --bounce <bundle id>`, while opening that app. Use an app
  nobody needs, because a real round also hides your terminal.
- The words on screen are lower case and plain. Comments say why, in whole sentences, up to 110 columns.
