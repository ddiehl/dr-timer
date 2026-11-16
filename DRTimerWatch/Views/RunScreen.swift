import DRCore
import SwiftUI

/// The flight in progress. Picks the screen for the phase and drives the clock.
struct RunScreen: View {
    let model: WatchAppModel
    let run: RunViewModel

    @Environment(\.scenePhase) private var scenePhase
    private let ticks = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Group {
            switch run.run.phase {
            case .ready:
                ReadyView(run: run)
            case .counting, .paused:
                CountingView(run: run)
            case .timeUp:
                TimeUpView(run: run)
            case .finished:
                FlightCompleteView(flightName: run.run.flight.name, onDone: model.finishAndClose)
            }
        }
        .onReceive(ticks) { _ in run.refresh() }
        // A raise-to-wake after the leg's end date must show time up straight
        // away, not on the next tick.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { run.refresh() }
        }
        .onAppear { run.refresh() }
    }
}

// MARK: - Shared pieces

/// The small grey line at the top of every run screen.
struct RunHeader: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

/// The landmark to look for. The pilot reads this in the air, so it gets room
/// to wrap rather than being truncated.
struct LandmarkText: View {
    let landmark: String

    var body: some View {
        Text(landmark)
            .font(.system(size: 20, weight: .semibold))
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.6)
            .lineLimit(2)
    }
}

/// The big tabular clock. Tabular digits keep it from shifting as it counts.
struct BigClock: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 48, weight: .bold, design: .rounded))
            .monospacedDigit()
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            .foregroundStyle(color)
    }
}

/// "Leg 2 of 6" style text for a run, 1-based for the pilot.
func legCaption(for run: FlightRun) -> String {
    "Leg \((run.currentLegIndex ?? 0) + 1) of \(run.flight.legs.count)"
}
