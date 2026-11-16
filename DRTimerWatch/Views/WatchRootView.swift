import SwiftUI
import DRCore

/// Shows the flight list, or the run in progress when there is one.
struct WatchRootView: View {
    let model: WatchAppModel

    var body: some View {
        NavigationStack {
            if model.run != nil {
                // Replaced by the run screens in the next task.
                Text("Flying")
            } else {
                FlightListView(model: model)
            }
        }
    }
}
