# Gesture Hints and End-Flight-Anytime Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the Watch's long press discoverable on every run screen, and let a pilot end a flight at any point in a run on both iPhone and Watch.

**Architecture:** The phase rule and the hint copy go in `DRCore`, where they are unit-tested on the Mac; the iPhone and Watch views stay thin and only render what `DRCore` decides. This follows the split the project already uses for `FlightRun`, `RunViewModel` and `WatchAppModel`.

**Tech Stack:** Swift 5, SwiftUI, XCTest, Swift Package Manager (`DRCore`), XcodeGen.

**Spec:** `docs/superpowers/specs/2026-12-06-watch-gesture-hints-and-end-flight-design.md`

## Global Constraints

- watchOS deployment target 10.0; iOS 17.0. Do not raise either.
- The Watch's big clock must not shrink or move. The hint is appended below the existing bottom line.
- Every path that ends a flight keeps a confirmation step before acting.
- Hint copy is lowercase, caption-sized, in the same muted grey as the existing `next:` line.
- Run `swift test --package-path DRCore` and the `DRTimer` scheme tests before each commit.

## Review Focus

- **Ending a flight while the time-up alarm is repeating** must stop the vibration and cancel the pending notification, not leave the Watch buzzing with no run on screen. Test in Task 1.
- **Ending from the paused phase** must work, not just from counting. A paused pilot is the most likely one to want out. Test in Task 1.
- **The last leg has no `next:` line**, so the hint moves up a row; it must still render and not collide with the clock. Verified in Task 3.
- **The finished screen is not a run screen** and must show no hint. Test in Task 2.
- **A flight ended mid-leg must not come back on relaunch.** `endFlightConfirmed()` saves, but only if the phase actually changed. Test in Task 1.

---

### Task 1: Let a flight end from any live phase

**Files:**
- Modify: `DRCore/Sources/DRCore/FlightRun.swift:110-115`
- Test: `DRCore/Tests/DRCoreTests/FlightRunTests.swift`, `DRCore/Tests/DRCoreTests/RunViewModelTests.swift`

**Interfaces:**
- Produces: `FlightRun.endFlight()` moves `.ready`, `.counting`, `.paused` and `.timeUp` to `.finished`; `.finished` stays `.finished`.

- [ ] **Step 1: Write the failing tests** in `FlightRunTests.swift`

```swift
func testEndFlightFromCountingFinishes() {
    var run = FlightRun(flight: sampleFlight())
    run.advance(at: Date())
    run.endFlight()
    XCTAssertEqual(run.phase, .finished)
}

func testEndFlightFromPausedFinishes() {
    var run = FlightRun(flight: sampleFlight())
    run.advance(at: Date())
    run.pause(at: Date())
    run.endFlight()
    XCTAssertEqual(run.phase, .finished)
}
```

Use whatever sample-flight helper `FlightRunTests.swift` already defines, and the pause call that file already uses.

- [ ] **Step 2: Run them and watch them fail**

Run: `swift test --package-path DRCore --filter FlightRunTests`
Expected: FAIL — phase is still `.counting` / `.paused`.

- [ ] **Step 3: Change `endFlight()` in `DRCore/Sources/DRCore/FlightRun.swift`**

Every phase but `.finished` becomes `.finished`. Keep the explicit `switch` over all cases rather than a default, so a future phase forces a decision here. Update the doc comment: ending mid-leg is now allowed because a pilot who taps the wrong flight, or lands early, otherwise has no way out.

- [ ] **Step 4: Write the failing view-model tests** in `RunViewModelTests.swift`

```swift
func testEndFlightWhileRingingStopsTheAlertAndSaves() {
    // run advanced to timeUp with the alert ringing, then:
    vm.endFlightConfirmed()
    XCTAssertTrue(alerts.stopRingingCalled)
    XCTAssertTrue(alerts.cancelScheduledCalled)
    XCTAssertEqual(store.load()?.phase, .finished)
}

func testEndFlightMidLegSavesFinished() {
    // run advanced to counting, then:
    vm.endFlightConfirmed()
    XCTAssertEqual(store.load()?.phase, .finished)
}
```

Use the fake alert and store types `RunViewModelTests.swift` already defines; match their existing spy property names.

- [ ] **Step 5: Run the DRCore suite**

Run: `swift test --package-path DRCore`
Expected: PASS, 83+ tests.

- [ ] **Step 6: Commit**

```bash
git add DRCore/Sources/DRCore/FlightRun.swift DRCore/Tests/DRCoreTests/
git commit -m "Let a flight be ended from any live phase"
```

---

### Task 2: The hint copy, decided in DRCore

**Files:**
- Create: `DRCore/Sources/DRCore/RunGestureHint.swift`
- Test: `DRCore/Tests/DRCoreTests/RunGestureHintTests.swift`

**Interfaces:**
- Produces: `public enum RunGestureHint { public static func caption(for phase: RunPhase) -> String? }`

- [ ] **Step 1: Write the failing test** in a new `RunGestureHintTests.swift`

```swift
func testCountingAndPausedOfferTheOptionsMenu() {
    XCTAssertEqual(RunGestureHint.caption(for: .counting(leg: 0, endsAt: Date())), "hold for options")
    XCTAssertEqual(RunGestureHint.caption(for: .paused(leg: 0, remaining: 60)), "hold for options")
}

func testReadyAndTimeUpOfferEndFlight() {
    XCTAssertEqual(RunGestureHint.caption(for: .ready(leg: 0)), "hold to end flight")
    XCTAssertEqual(RunGestureHint.caption(for: .timeUp(leg: 0, endedAt: Date())), "hold to end flight")
}

func testFinishedHasNoHint() {
    XCTAssertNil(RunGestureHint.caption(for: .finished))
}
```

- [ ] **Step 2: Run it and watch it fail**

Run: `swift test --package-path DRCore --filter RunGestureHintTests`
Expected: FAIL — no such type.

- [ ] **Step 3: Implement `RunGestureHint.caption(for:)`**

A `switch` over `RunPhase` returning the exact strings above, `nil` for `.finished`. Document why the copy names the gesture rather than the actions: the menu gains items over time and the caption should not need rewording.

- [ ] **Step 4: Run it and watch it pass**

Run: `swift test --package-path DRCore`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add DRCore/Sources/DRCore/RunGestureHint.swift DRCore/Tests/DRCoreTests/RunGestureHintTests.swift
git commit -m "Decide the Watch gesture hint copy in DRCore"
```

---

### Task 3: Show the hint on the three Watch run screens

**Files:**
- Create: `DRTimerWatch/Views/GestureHintText.swift`
- Modify: `DRTimerWatch/Views/CountingView.swift`, `DRTimerWatch/Views/ReadyView.swift`, `DRTimerWatch/Views/TimeUpView.swift`

**Interfaces:**
- Consumes: `RunGestureHint.caption(for:)` from Task 2.
- Produces: `struct GestureHintText: View { let phase: RunPhase }` — renders the caption, or nothing when it is `nil`.

- [ ] **Step 1: Create `GestureHintText`**

Renders `RunGestureHint.caption(for: phase)` in `.caption2`, `.secondary`, `lineLimit(1)`, `minimumScaleFactor(0.7)` — matching the existing `next:` line in `CountingView`. Renders `EmptyView()` when the caption is `nil`.

- [ ] **Step 2: Add it to each screen**

In all three, place it as the **last** element of the root `VStack`, after the closing `Spacer(minLength: 0)`, so nothing above it moves. In `CountingView` it sits below the `next:` / `Paused` line and shows in both the counting and paused states.

- [ ] **Step 3: Build for the Watch**

Run: `xcodegen generate && xcodebuild -project DRTimer.xcodeproj -scheme DRTimerWatch -destination 'generic/platform=watchOS' build`
Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 4: Look at all three screens on the smallest supported face**

Install to the smallest booted watchOS simulator and seed a run, as done earlier in this project: seed `Documents/synced-flights.json` and `Documents/run.json` with a tool compiled from the `DRCore` sources, then `xcrun simctl launch` and `xcrun simctl io <udid> screenshot`.

Check each of: ready, counting mid-leg, counting **on the last leg** (no `next:` line), paused, and time up. The clock must not have moved or shrunk, and the hint must be legible and on one line. If five lines will not fit, drop the `next:` look-ahead before touching the clock or the hint, and say so in the commit.

- [ ] **Step 5: Commit**

```bash
git add DRTimerWatch/Views/
git commit -m "Show the long-press hint on the Watch run screens"
```

---

### Task 4: End flight from the Watch counting screen

**Files:**
- Modify: `DRTimerWatch/Views/CountingView.swift:54-66`

**Interfaces:**
- Consumes: `RunViewModel.endFlightConfirmed()`, and Task 1's phase change that makes it work mid-leg.

- [ ] **Step 1: Add `End flight` to the leg-options dialog**

A third button, after `Skip to next leg` and before `Cancel`, `role: .destructive`, which sets a new `@State private var confirmingEnd = false`.

- [ ] **Step 2: Add its confirmation**

Follow the existing `SkipConfirmation` pattern in this file exactly: a separate `ViewModifier` applied to the enclosing view, so the dialogs never contend for one presentation slot. Title `"End this flight?"`, destructive `"End flight"` calling `run.endFlightConfirmed`, cancel `"Keep flying"` — matching the copy in `EndFlightMenu.swift`.

- [ ] **Step 3: Build and drive it**

Run the Watch build command from Task 3, then on the simulator: long-press mid-leg, choose End flight, confirm. Expected: back to the flight list, and relaunching does **not** restore the run.

- [ ] **Step 4: Commit**

```bash
git add DRTimerWatch/Views/CountingView.swift
git commit -m "Let a flight be ended mid-leg on the Watch"
```

---

### Task 5: End flight while a leg counts on the iPhone

**Files:**
- Modify: `DRTimer/Flight/ReadyOrCountingView.swift:73-75`

- [ ] **Step 1: Drop the `isReady` condition**

The `.overlay(alignment: .topTrailing)` becomes an unconditional `EndFlightControl(action: viewModel.endFlightConfirmed)`. It already opens an "End this flight? / Keep flying" dialog, so a stray tap still costs nothing.

- [ ] **Step 2: Run the iPhone suite**

Run: `xcodebuild -project DRTimer.xcodeproj -scheme DRTimer -destination 'platform=iOS Simulator,id=2AAC40F4-AD93-441C-ABE1-8B484C8D007D' test`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 3: Drive it in the simulator**

Start a leg, tap ✕, confirm. Expected: back to the flight picker; the ✕ sits clear of the countdown and the PAUSE / NEXT LEG buttons.

- [ ] **Step 4: Commit**

```bash
git add DRTimer/Flight/ReadyOrCountingView.swift
git commit -m "Show the end-flight control while a leg counts"
```

---

### Task 6: Update the docs the change invalidates

**Files:**
- Modify: `README.md` (the Watch section), `docs/device-test-checklist.md` (the Watch table)

- [ ] **Step 1: README**

The Watch section says pause and skip sit behind a long press. Add that every run screen now says so on screen, and that a flight can be ended mid-leg from the same menu.

- [ ] **Step 2: Checklist**

Row **m** currently says the long press is the only way out and tests it from the ready and time-up screens. Extend it to mid-leg, and add a row for the hint being visible and legible on every run screen including the last leg.

- [ ] **Step 3: Commit**

```bash
git add README.md docs/device-test-checklist.md
git commit -m "Document the gesture hints and ending a flight mid-leg"
```
