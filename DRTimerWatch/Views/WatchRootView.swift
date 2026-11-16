import SwiftUI
import DRCore

/// Shows the flight list, or the run in progress when there is one.
struct WatchRootView: View {
    let model: WatchAppModel

    var body: some View {
        NavigationStack {
            if let run = model.run {
                RunScreen(model: model, run: run)
            } else {
                FlightListView(model: model)
            }
        }
    }
}
