import Foundation
import Observation

/// Keeps the Watch awake and running its own timers for the length of a flight.
/// A seam so this model can be tested without HealthKit.
public protocol WorkoutSessionKeeping {
    func begin()
    func end()
}

/// The Watch app's state: the flights the phone has sent, and the run in
/// progress if there is one.
///
/// The Watch is a flying tool only — flights are planned on the phone — so this
/// model never creates, edits or deletes a flight. It picks one and flies it.
@Observable
public final class WatchAppModel {
    public private(set) var flights: [Flight] = []
    /// When the phone last sent its list, shown so a sync that never arrived is
    /// visible to the pilot rather than silent.
    public private(set) var lastSyncedAt: Date?
    public private(set) var run: RunViewModel?

    private let store: SyncedFlightStore
    private let runStore: RunStore
    private let clock: RunClock
    private let alerts: AlertControlling
    private let session: WorkoutSessionKeeping

    public init(store: SyncedFlightStore,
                runStore: RunStore,
                clock: RunClock,
                alerts: AlertControlling,
                session: WorkoutSessionKeeping) {
        self.store = store
        self.runStore = runStore
        self.clock = clock
        self.alerts = alerts
        self.session = session
        if let saved = store.load() {
            flights = saved.flights
            lastSyncedAt = saved.sentAt
        }
    }

    /// Replaces the flight list, but only when the context decodes. An empty
    /// list is a real answer — the pilot deleted everything — while a context
    /// that does not decode means the message was garbled, and keeping the
    /// flights already held is better than emptying the Watch on a bad message.
    public func applySync(context: [String: Any]) {
        guard let payload = store.apply(context: context) else { return }
        flights = payload.flights
        lastSyncedAt = payload.sentAt
    }

    /// Opens a flight at its first leg, ready for the pilot to tap Start.
    public func start(_ flight: Flight) {
        let vm = RunViewModel(run: FlightRun(flight: flight), store: runStore, clock: clock, alerts: alerts)
        vm.persistInitial()
        run = vm
        // Begins when the flight is picked rather than when the first leg
        // starts, so the Watch is already holding itself awake by the time the
        // pilot is flying.
        session.begin()
    }

    /// Leaves the run and returns to the flight list.
    public func finishAndClose() {
        run = nil
        runStore.clear()
        alerts.stopRinging()
        alerts.cancelScheduled()
        session.end()
    }

    /// Picks up a run interrupted by the app being closed or the Watch
    /// restarting, in whatever phase it was in.
    public func restore() {
        guard let vm = RunViewModel.restoreIfAny(store: runStore, clock: clock, alerts: alerts) else { return }
        run = vm
        session.begin()
    }
}
