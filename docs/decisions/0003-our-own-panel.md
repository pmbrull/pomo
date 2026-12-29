# ADR-0003: our own panel, not MenuBarExtra

- Status: accepted
- Date: 2026-12-29

## Context

OnAir uses SwiftUI's `MenuBarExtra`, which is the least code. But there the system draws the window: its
material, its corners and its border. The approved look is a dark clock face from edge to edge.

## Decision

An `NSStatusItem` and an `NSPanel` of our own, with SwiftUI inside. The panel does not make pomo the active
app, so the app you were in stays the one you are in, and pressing start does not count as leaving your
notes.

Every colour, font and size is in `Sources/Pomo/Look/`, which the architecture check enforces. The panel is
dark whatever the Mac's appearance is: a clock face has one look.

## Consequences

- About 150 lines more than `MenuBarExtra`, for placing, opening and closing the panel.
- Clicks outside, Escape, several displays and a hidden menu bar are ours to get right.
- pomo has its own small main menu, never seen, because copy, paste and ⌘W only work with one.
