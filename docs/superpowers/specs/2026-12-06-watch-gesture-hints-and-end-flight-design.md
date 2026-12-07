# Discoverable gestures, and ending a flight at any time

Date: 2026-12-06
Status: proposed

## Intent and why

Two findings from the first real-hardware session with the Watch app.

**The long press is invisible.** Pause and Skip on the Watch counting screen,
and End flight on the ready and time-up screens, all sit behind a long press
with nothing on screen to suggest it. The author — who wrote the gesture —
had forgotten it existed. A pilot returning after a six-month gap has no
chance.

**A flight cannot be abandoned once a leg is counting.** On both platforms.
A pilot who taps the wrong flight, or who lands early, is stuck until the leg
runs out. On the Watch this is worse than it sounds: force-quitting restores
the run, so there is genuinely no exit.

## Goals

- The long press is discoverable on every Watch run screen, permanently.
- A flight can be ended at any point in a run, on iPhone and on Watch.

## Non-goals

- Visible tappable Pause/Skip buttons on the Watch counting screen. Rejected
  on purpose: a stray tap in turbulence must not end a leg early.
- Teaching the gesture once and hiding it. Explicitly rejected — the hint is
  permanent.
- Changing the iPhone's run controls, which are already visible and labelled.

## Anti-goals

- Shrinking the Watch's big clock. It is what gets read at a glance in flight;
  the hint must not cost it a pixel.
- Any new way to lose the leg you are flying in one touch.

## Constraints

- watchOS 10, smallest supported face. Five stacked lines on the counting
  screen (header, landmark, clock, `next:`, hint) must still fit.
- Both end-flight paths already confirm before acting; that stays.

## Approaches considered

1. **Visible hold-to-activate buttons** on the counting screen — Pause and
   Skip rendered as buttons that ignore taps and need a hold, with a fill
   animation teaching the gesture. Self-teaching and the most direct, but
   costs roughly a quarter of the clock's height. Rejected: the clock wins.
2. **A single "Options" hold-button** opening the existing menu. Cheaper on
   space than (1), but still a control, and "Options" names nothing.
3. **A permanent hint line** — chosen. No new control, no new tap target, the
   whole screen stays the long-press target, and the clock is untouched. Its
   weakness is that it becomes invisible with familiarity, which the author
   accepted: it costs one caption line and helps the one person who needs it.

## The design

### Watch — permanent hint line

A caption at the very bottom of each run screen, below the existing `next: …`
line so nothing above it moves. Caption size, same muted grey as `next:`.

| Screen | Hint | Gesture today |
|---|---|---|
| Counting | `hold for options` | Pause / Skip / (new) End flight |
| Ready | `hold to end flight` | End flight |
| Time up | `hold to end flight` | End flight |

Shown while paused too — that is when it matters most, because the way out is
Resume, behind the same hidden gesture.

### End a flight at any time

First, in `DRCore`: `FlightRun.endFlight()` currently refuses to act from
`.counting` and `.paused`, so the state machine itself blocks this. It must
move every live phase to `.finished`. Without that change both UI edits below
produce controls that silently do nothing, because `endFlightConfirmed()`
bails on `guard run != before`. This was missed when the design was first
written, which assumed the work was only un-hiding existing controls.

Then, in the views:

- **iPhone:** drop the `isReady` condition at `ReadyOrCountingView.swift:74`
  so `EndFlightControl` is present while a leg counts. It already opens an
  "End this flight? / Keep flying" dialog, so a stray tap costs nothing.
- **Watch:** add `End flight` to the counting screen's long-press menu, after
  Pause and Skip, carrying its own confirmation.

### Calls made here, not asked about

- Hint wording names the gesture, not the actions, so it does not grow when a
  menu does.
- The Watch counting menu becomes Pause / Skip to next leg / End flight /
  Cancel. Four items scroll on watchOS; acceptable.
- Skip keeps its separate "Skip leg?" confirmation. Unchanged.

## Left to the builder

- Exact caption styling, reusing whatever `next:` uses.
- Whether the hint is one shared small view or inline per screen.
- Verifying the five-line layout on the smallest supported face.
