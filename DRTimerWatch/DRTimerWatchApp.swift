import SwiftUI
import DRCore

@main
struct DRTimerWatchApp: App {
    @State private var model: WatchAppModel
    /// Held for its lifetime: it owns the WCSession delegate.
    private let receiver: PhoneSyncReceiver

    init() {
        let model = Self.makeModel()
        _model = State(initialValue: model)
        receiver = PhoneSyncReceiver(model: model)
    }

    var body: some Scene {
        WindowGroup {
            WatchRootView(model: model)
        }
    }

    private static func makeModel() -> WatchAppModel {
        let fm = FileManager.default
        let dir = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return WatchAppModel(
            store: SyncedFlightStore(fileURL: dir.appendingPathComponent("synced-flights.json")),
            runStore: RunStore(fileURL: dir.appendingPathComponent("run.json")),
            clock: SystemClock(),
            // Replaced with the real haptics, notifier and workout session in
            // the next task; the flight list does not use them.
            alerts: NoOpAlerts(),
            session: NoOpWorkoutSession())
    }
}

private struct NoOpAlerts: AlertControlling {
    func scheduleTimeUp(at: Date, landmark: String) {}
    func startRinging() {}
    func stopRinging() {}
    func cancelScheduled() {}
}

private struct NoOpWorkoutSession: WorkoutSessionKeeping {
    func begin() {}
    func end() {}
}
