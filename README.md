# Pilot Timer

On the App Store as [Pilot Training - Timer](https://apps.apple.com/us/app/pilot-training-timer/id6827411822) — version 1.0, free, iOS 17 or later.

An iPhone dead-reckoning timer for flying. You plan a flight as a list of legs (a landmark and a time in mm:ss), then fly it: each leg counts down, rings and vibrates when it ends, and you tap to advance to the next leg. Flights and the in-progress run are saved on the device as JSON files.

The timing and data model live in `DRCore`, a Foundation-only Swift package shared by the iPhone app and the Apple Watch app.

## Generate the project

The Xcode project is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```
xcodegen generate
```

Then open `DRTimer.xcodeproj`.

Before installing on a real iPhone, set your own bundle identifier (`PRODUCT_BUNDLE_IDENTIFIER`, currently `com.spartatechnology.drtimer`) and your development team (`DEVELOPMENT_TEAM` is already set to the author's team; change it to yours) under `targets: DRTimer: settings: base:` in `project.yml`, then run `xcodegen generate` again.

## Run the tests

```
swift test --package-path DRCore
xcodegen generate && xcodebuild -project DRTimer.xcodeproj -scheme DRTimer -destination 'platform=iOS Simulator,id=2AAC40F4-AD93-441C-ABE1-8B484C8D007D' test
```

The simulator id is specific to this machine; list yours with `xcrun simctl list devices`.

## Before relying on it in flight

Simulator tests cannot verify audio, vibration, the silent switch or the locked-phone behaviour. Run [docs/device-test-checklist.md](docs/device-test-checklist.md) on the real phone first.

## Known follow-ups

1. AlarmKit (iOS 26) is the only robust fix for the app being force-quit while the silent switch is on.
2. The device test checklist must be run before relying on the app in flight.
3. The spec says "iPhone 17 on iOS 17", which is likely inconsistent (iPhone 17 ships with iOS 26 or later). Confirm the real iOS version on the phone.

## The Apple Watch app

`DRTimerWatch` is a **flight-mode-only** companion: it flies flights planned on
the phone and never creates, edits or deletes one. Target is watchOS 10 (the
author's Watch is a Series 7), and the app runs independently of the phone once
flights have arrived — the point being that the phone can stay in the bag.

What it does:

- **Flight list** — name, leg count, total time, and a "Synced …" line so a sync
  that silently never arrived is visible rather than invisible.
- **Run screens** — ready, counting, paused, time up with an overdue count-up,
  and flight complete.
- **Repeating haptics at time up**, about every 1.5 s until the pilot taps. A
  single buzz with the wrist down is easy to miss, and a missed end of leg is
  the one failure this app exists to prevent. Tapping both stops the vibration
  and starts the next leg, so there is nothing extra to dismiss.
- **Pause, skip and end flight behind a long press**, with a second confirmation
  on skip and on ending. A single tap on the counting screen does nothing: a stray
  tap in turbulence must not end a leg early.
- **A permanent hint line** at the bottom of every run screen — "hold for options"
  while a leg counts or is paused, "hold to end flight" on the ready and time-up
  screens. The gesture is otherwise invisible, and the author of it had himself
  forgotten it existed. `RunGestureHint` in `DRCore` decides the wording.
- **A flight can be ended at any point in a run**, on both platforms, not only
  between legs. A pilot who taps the wrong flight or lands early otherwise has to
  wait the leg out — and on the Watch there is no back gesture and force-quitting
  restores the run, so there was genuinely no exit.

**Why a workout session.** watchOS suspends an ordinary app seconds after the
wrist drops, which would stop the countdown and the haptics. Picking a flight
starts an `HKWorkoutSession` (activity type `.other`), the supported way to keep
running with the wrist down. Declining Health access is not fatal: the timer and
vibrations still work while the app is frontmost. A local notification at the
leg's end date is the backup for when the app is not running at all.

**How flights arrive.** The phone pushes its whole list through WatchConnectivity
`updateApplicationContext` whenever it saves, and the Watch writes it to its own
file. The phone is the master copy, so each payload replaces the Watch's list. A
context that does not decode is ignored rather than emptying the Watch.

In `DRCore` (shared, and therefore unit-tested on the Mac): `FlightRun` and
`RunViewModel` (the run state machine and its view model), `FlightSyncPayload`
and `SyncedFlightStore` (the transfer format and the Watch's copy),
`RepeatingAlertController` (the repeating alert, with haptics, notifications and
timers behind protocols), and `WatchAppModel`.

Build and test it:

```
swift test --package-path DRCore
xcodegen generate && xcodebuild -project DRTimer.xcodeproj -scheme DRTimerWatch -destination 'generic/platform=watchOS' build
```

Embedding the Watch app means the `DRTimer` scheme now needs the watchOS
platform installed (`xcodebuild -downloadPlatform watchOS`, about 4 GB).

Follow-ups, in rough order of value:

1. **Report back to the phone** — the Watch run is currently one-way; the phone
   does not know a flight is being flown on the wrist.
2. **Sound on the Watch**, as an option alongside the haptics.
3. **A complication**, so a flight can be started from the watch face.

Nothing in [the Watch section of the device checklist](docs/device-test-checklist.md)
has been run on a real Watch yet. Vibration, the wrist-down behaviour and the
workout session cannot be tested in the simulator.

## Licence

Copyright © 2026 Daniel Diehl.

This program is free software: you can redistribute it and/or modify it under
the terms of the GNU General Public License as published by the Free Software
Foundation, either version 3 of the License, or (at your option) any later
version. It is distributed in the hope that it will be useful, but WITHOUT ANY
WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A
PARTICULAR PURPOSE. See [LICENSE](LICENSE) for the full text.

In short: study it, fork it and build on it freely. If you distribute a
modified version, it has to be under the GPL too, with its source available.

**Not covered by that licence:** the name "Pilot Timer", the app icon and the
other App Store listing material are not licensed for reuse. Fork the code, but
ship it under your own name and artwork — and note that Apple rejects apps that
duplicate one already on the store (App Store Review Guidelines 4.1 and 4.3).

### Building your own copy

`project.yml` carries the author's `DEVELOPMENT_TEAM` and bundle identifier.
Change both to yours (see [Generate the project](#generate-the-project)) before
building to a device; a Team ID is not a secret, but it is not yours to sign
with.
