# ADR-0002: every rule in a library without windows

- Status: accepted
- Date: 2026-12-29

## Context

What can go wrong here is mostly about time and order: a Mac asleep past the end of a round, a pause across
midnight, an app that comes back while it is being hidden. None of that can be tried by hand often enough.

## Decision

Two targets, as in OnAir.

`PomoKit` decides. It imports no AppKit and no SwiftUI, is written in Swift 6 with everything `Sendable`,
and never reads a clock: every function is told what time it is. `pomo` carries out. It asks the library
what to do and does it. `scripts/check-architecture.sh` checks the imports.

## Consequences

- An afternoon of rounds, breaks and sleep is tested in milliseconds.
- Facts about other apps enter as plain values (`AppFacts`, `Sighting`, `WindowFacts`), so the tests of the
  blocker use what was really measured.
- The app itself has no tests. What is left there is drawing and calls to macOS. `make shots` draws every
  state to a picture, and `pomo doctor` tries the blocking for real.
