import SwiftUI
import DRCore

/// The flights the phone has sent. Tapping one opens it ready to fly.
struct FlightListView: View {
    let model: WatchAppModel

    @State private var permissions = PermissionWatcher()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        List {
            if let warning = permissions.warning {
                // Before the flight, not during it: this is the one moment the
                // pilot can still do something about it.
                Text(warning)
                    .font(.footnote)
                    .foregroundStyle(.orange)
                    .padding(.vertical, 2)
            }

            if model.flights.isEmpty {
                // Says what to do about it rather than only that it is empty:
                // the fix is on the phone, which is not in the pilot's hand.
                VStack(alignment: .leading, spacing: 4) {
                    Text("No flights")
                        .font(.headline)
                    Text("Send flights from the iPhone.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            } else {
                ForEach(model.flights) { flight in
                    Button {
                        model.start(flight)
                    } label: {
                        FlightRow(flight: flight)
                    }
                }
            }

            if let synced = model.lastSyncedAt {
                // Lets the pilot judge whether the list is current, so a sync
                // that silently never arrived is visible.
                Text("Synced \(synced.formatted(.relative(presentation: .numeric)))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Flights")
        .task { await permissions.refresh() }
        // Permission can be changed in Settings and come back a different app;
        // re-read it rather than trusting the value from launch.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await permissions.refresh() } }
        }
    }
}

private struct FlightRow: View {
    let flight: Flight

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(flight.name)
                .font(.headline)
                .lineLimit(2)
            Text("\(flight.legs.count) legs · \(TimeFormat.mmss(flight.totalSeconds))")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}
