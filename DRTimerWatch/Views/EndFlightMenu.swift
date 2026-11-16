import DRCore
import SwiftUI

/// Long-press to leave a flight, with a confirmation.
///
/// Without it, one stray tap on a flight row commits the pilot to that flight:
/// the list is swapped out rather than pushed, so there is no back gesture, and
/// force-quitting does not help because the run is restored at launch. The
/// phone allows ending a flight in exactly these two phases, and this keeps the
/// Watch to the same rule.
struct EndFlightMenu: ViewModifier {
    let run: RunViewModel

    @State private var confirming = false

    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .onLongPressGesture { confirming = true }
            .confirmationDialog("End this flight?", isPresented: $confirming, titleVisibility: .visible) {
                Button("End flight", role: .destructive, action: run.endFlightConfirmed)
                Button("Keep flying", role: .cancel) {}
            }
    }
}
