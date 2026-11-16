import DRCore
import Foundation
import UserNotifications
import WatchKit
import os

private let log = Logger(subsystem: "com.spartatechnology.drtimer.watchkitapp", category: "alerts")

// MARK: - Haptics

/// The wrist tap at time up.
///
/// `.notification` is the strongest of the standard haptics and is the one the
/// system uses for alerts the wearer is meant to act on, which is exactly what
/// the end of a leg is.
struct WatchHaptics: HapticPlaying {
    func play() {
        WKInterfaceDevice.current().play(.notification)
    }
}

// MARK: - Backup notification

/// The safety net for when the app is no longer running its own timers and so
/// cannot vibrate itself: a local notification at the leg's end date, which the
/// system delivers (and buzzes) whether or not the app is alive.
final class WatchBackupNotifier: BackupNotifying {
    /// Stable id, so a new schedule replaces the previous request instead of
    /// stacking a second buzz.
    static let notificationID = "drtimer.watch.time-up"

    private let center = UNUserNotificationCenter.current()

    func requestAuthorization() {
        center.requestAuthorization(options: [.alert, .sound]) { granted, error in
            if let error { log.error("Notification permission error: \(error.localizedDescription)") }
            log.info("Notification permission granted: \(granted)")
        }
    }

    func schedule(at date: Date, landmark: String) {
        center.removePendingNotificationRequests(withIdentifiers: [Self.notificationID])

        let content = UNMutableNotificationContent()
        content.title = "Time's up"
        content.body = landmark
        content.sound = .default
        // A time-interval trigger is relative and sub-second, unlike a calendar
        // trigger, so the buzz lands on the leg's end rather than the next minute.
        let interval = max(0.5, date.timeIntervalSinceNow)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        center.add(UNNotificationRequest(identifier: Self.notificationID, content: content, trigger: trigger)) { error in
            if let error { log.error("Could not schedule notification: \(error.localizedDescription)") }
        }
    }

    func cancel() {
        center.removePendingNotificationRequests(withIdentifiers: [Self.notificationID])
        center.removeDeliveredNotifications(withIdentifiers: [Self.notificationID])
    }
}

// MARK: - Timers

/// Main-run-loop timers in `.common` mode, so the repeating buzz keeps going
/// while the pilot scrolls or the crown turns.
final class WatchRepeatingTimers: RepeatingTimerScheduling {
    private final class Handle: CancellableTimer {
        let timer: Timer
        init(_ timer: Timer) { self.timer = timer }
        func cancel() { timer.invalidate() }
    }

    func repeating(every interval: TimeInterval, _ action: @escaping () -> Void) -> CancellableTimer {
        let t = Timer(timeInterval: interval, repeats: true) { _ in action() }
        RunLoop.main.add(t, forMode: .common)
        return Handle(t)
    }
}
