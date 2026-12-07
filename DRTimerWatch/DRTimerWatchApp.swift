import SwiftUI
import DRCore

@main
struct DRTimerWatchApp: App {
    @State private var model: WatchAppModel
    /// Held for its lifetime: it owns the WCSession delegate.
    private let receiver: PhoneSyncReceiver

    init() {
        let notifier = WatchBackupNotifier()
        // Asked for once at launch rather than at time up: the backup buzz is
        // no use if the prompt appears at the moment it was needed.
        notifier.requestAuthorization()

        let model = Self.makeModel(notifier: notifier)
        _model = State(initialValue: model)
        receiver = PhoneSyncReceiver(model: model)
        // Picks up a run the app was killed out of, in whatever phase it was in.
        model.restore()
    }

    var body: some Scene {
        WindowGroup {
            WatchRootView(model: model)
        }
    }

    private static func makeModel(notifier: WatchBackupNotifier) -> WatchAppModel {
        let fm = FileManager.default
        let dir = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return WatchAppModel(
            store: SyncedFlightStore(fileURL: dir.appendingPathComponent("synced-flights.json")),
            runStore: RunStore(fileURL: dir.appendingPathComponent("run.json")),
            clock: SystemClock(),
            alerts: RepeatingAlertController(
                haptics: WatchHaptics(),
                notifier: notifier,
                timers: WatchRepeatingTimers()),
            session: WorkoutSessionKeeper())
    }
}
