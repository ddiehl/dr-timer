import XCTest
@testable import DRCore

private final class FakeHaptics: HapticPlaying {
    var plays = 0
    func play() { plays += 1 }
}

private final class FakeNotifier: BackupNotifying {
    var scheduled: [(Date, String)] = []
    var cancels = 0
    var authorizationRequests = 0
    func schedule(at date: Date, landmark: String) { scheduled.append((date, landmark)) }
    func cancel() { cancels += 1 }
    func requestAuthorization() { authorizationRequests += 1 }
}

private final class FakeTimer: CancellableTimer {
    var cancelled = false
    let action: () -> Void
    init(_ action: @escaping () -> Void) { self.action = action }
    func cancel() { cancelled = true }
    /// Simulates the timer firing, which the test drives rather than waiting.
    func fire() { action() }
}

private final class FakeTimers: RepeatingTimerScheduling {
    var created: [FakeTimer] = []
    var intervals: [TimeInterval] = []
    func repeating(every interval: TimeInterval, _ action: @escaping () -> Void) -> CancellableTimer {
        intervals.append(interval)
        let t = FakeTimer(action)
        created.append(t)
        return t
    }
}

final class RepeatingAlertControllerTests: XCTestCase {
    private var haptics: FakeHaptics!
    private var notifier: FakeNotifier!
    private var timers: FakeTimers!
    private var controller: RepeatingAlertController!

    override func setUp() {
        super.setUp()
        haptics = FakeHaptics()
        notifier = FakeNotifier()
        timers = FakeTimers()
        controller = RepeatingAlertController(haptics: haptics, notifier: notifier, timers: timers)
    }

    /// The buzz has to repeat: one vibration with the wrist down is easy to
    /// miss, and a missed end of leg is the failure this app exists to prevent.
    func testStartRingingPlaysImmediatelyAndOnEveryTimerFire() {
        controller.startRinging()
        XCTAssertEqual(haptics.plays, 1)
        timers.created[0].fire()
        XCTAssertEqual(haptics.plays, 2)
        timers.created[0].fire()
        timers.created[0].fire()
        XCTAssertEqual(haptics.plays, 4)
    }

    func testStartRingingTwiceDoesNotCreateSecondTimer() {
        controller.startRinging()
        controller.startRinging()
        XCTAssertEqual(timers.created.count, 1)
    }

    func testStopRingingCancelsTimerAndBackupNotification() {
        controller.startRinging()
        let timer = timers.created[0]
        controller.stopRinging()
        XCTAssertTrue(timer.cancelled)
        XCTAssertEqual(notifier.cancels, 1)
        let playsAtStop = haptics.plays
        timer.fire()
        XCTAssertEqual(haptics.plays, playsAtStop, "a cancelled timer must not keep buzzing")
    }

    func testScheduleTimeUpPassesDateAndLandmarkToNotifier() {
        let at = Date(timeIntervalSince1970: 1_700_000_000)
        controller.scheduleTimeUp(at: at, landmark: "Crystal Springs")
        XCTAssertEqual(notifier.scheduled.count, 1)
        XCTAssertEqual(notifier.scheduled[0].0, at)
        XCTAssertEqual(notifier.scheduled[0].1, "Crystal Springs")
    }

    func testCancelScheduledCancelsNotifier() {
        controller.cancelScheduled()
        XCTAssertEqual(notifier.cancels, 1)
    }

    func testStopRingingWhenNotRingingIsHarmless() {
        controller.stopRinging()
        XCTAssertEqual(haptics.plays, 0)
        XCTAssertEqual(timers.created.count, 0)
    }

    /// After a stop, the next leg's time up must ring again.
    func testStartRingingAfterStopRingsAgain() {
        controller.startRinging()
        controller.stopRinging()
        controller.startRinging()
        XCTAssertEqual(timers.created.count, 2)
        XCTAssertEqual(haptics.plays, 2)
    }

    func testIntervalIsConfigurable() {
        let custom = RepeatingAlertController(
            haptics: haptics, notifier: notifier, timers: timers, interval: 0.5)
        custom.startRinging()
        XCTAssertEqual(timers.intervals, [0.5])
    }
}
