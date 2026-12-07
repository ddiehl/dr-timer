import DRCore
import Foundation
import HealthKit
import os

private let log = Logger(subsystem: "com.spartatechnology.drtimer.watchkitapp", category: "workout")

/// Keeps the Watch app running for the length of a flight.
///
/// watchOS suspends an ordinary app seconds after the wrist drops, which would
/// stop the countdown and the haptics — the two things this app exists to do. A
/// running `HKWorkoutSession`, together with the `workout-processing`
/// background mode, is the supported way to stay alive with the wrist down, so
/// the app records a workout of activity type `.other` while flying.
///
/// Every failure here is logged and swallowed. A pilot who declines Health
/// access, or whose session will not start, still gets the timer and the
/// vibrations while the app is frontmost; losing the background guarantee is bad
/// but refusing to fly at all is worse. `BackgroundRuntimeStatus` is what warns
/// them it has been lost.
final class WorkoutSessionKeeper: NSObject, WorkoutSessionKeeping, HKWorkoutSessionDelegate {
    private let store = HKHealthStore()
    private var session: HKWorkoutSession?

    func begin() {
        guard HKHealthStore.isHealthDataAvailable() else {
            log.info("Health data unavailable; flying without a workout session")
            return
        }
        guard session == nil else { return }

        // Only the workout type, and only to share: the app writes a workout to
        // stay awake and never reads the pilot's health data.
        let types: Set = [HKObjectType.workoutType()]
        store.requestAuthorization(toShare: types, read: []) { [weak self] granted, error in
            if let error { log.error("Health authorization error: \(error.localizedDescription)") }
            guard granted else {
                log.info("Health authorization not granted; flying without a workout session")
                return
            }
            // Session creation and start must happen on the main actor, and the
            // callback arrives on an arbitrary queue.
            Task { @MainActor [weak self] in self?.startSession() }
        }
    }

    func end() {
        guard let session else { return }
        self.session = nil
        session.end()
    }

    @MainActor
    private func startSession() {
        guard session == nil else { return }

        let config = HKWorkoutConfiguration()
        // `.other` is honest: this is not a sport, it is a flight. The activity
        // type only labels the recorded workout; the wake behaviour is the same.
        config.activityType = .other
        config.locationType = .outdoor

        do {
            let new = try HKWorkoutSession(healthStore: store, configuration: config)
            new.delegate = self
            new.startActivity(with: Date())
            session = new
        } catch {
            log.error("Could not start the workout session: \(error.localizedDescription)")
        }
    }

    /// Forgets a session that is no longer running, whoever ended it. Without
    /// this the held session would stay non-nil forever and `begin()`'s guard
    /// would silently skip starting one for every later flight.
    private func forget(_ ended: HKWorkoutSession) {
        Task { @MainActor [weak self] in
            guard let self, self.session === ended else { return }
            self.session = nil
        }
    }

    // MARK: - HKWorkoutSessionDelegate

    func workoutSession(_ workoutSession: HKWorkoutSession,
                        didChangeTo toState: HKWorkoutSessionState,
                        from fromState: HKWorkoutSessionState,
                        date: Date) {
        if toState == .ended || toState == .stopped {
            log.info("Workout session ended by the system or the user")
            forget(workoutSession)
        }
    }

    func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        log.error("Workout session failed: \(error.localizedDescription)")
        forget(workoutSession)
    }
}

