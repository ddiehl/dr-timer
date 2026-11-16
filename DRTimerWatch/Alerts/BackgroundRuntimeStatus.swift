import Foundation
import HealthKit
import Observation
import UserNotifications

/// Whether the Watch can still be trusted to wake itself and buzz with the
/// wrist down.
///
/// Both permissions are asked for once, very likely months before the flight
/// that needs them. A pilot who declined would otherwise get a Watch that looks
/// identical and goes quiet at the one moment it matters — the same reasoning
/// that puts a "Synced …" line on the flight list, with more at stake.
enum BackgroundRuntimeStatus {
    /// Nil when everything needed is in place; otherwise one short line to show
    /// the pilot before they fly.
    static func warning(health: HKAuthorizationStatus,
                        notifications: UNAuthorizationStatus) -> String? {
        let healthMissing = health != .sharingAuthorized
        // `.notDetermined` means the prompt has not been answered yet, which is
        // not something to warn about; only a refusal is.
        let notificationsMissing = notifications == .denied
        switch (healthMissing, notificationsMissing) {
        case (true, true):
            return "No Health or notification access: the timer only runs while the app is open."
        case (true, false):
            return "No Health access: the timer only runs while the app is open."
        case (false, true):
            return "Notifications are off: no backup buzz if the app closes."
        case (false, false):
            return nil
        }
    }
}

/// Reads the two permissions the background guarantee depends on, so the flight
/// list can show the warning.
@MainActor
@Observable
final class PermissionWatcher {
    private(set) var warning: String?

    func refresh() async {
        let health = HKHealthStore.isHealthDataAvailable()
            ? HKHealthStore().authorizationStatus(for: HKObjectType.workoutType())
            : .sharingDenied
        let notifications = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        warning = BackgroundRuntimeStatus.warning(health: health, notifications: notifications)
    }
}
