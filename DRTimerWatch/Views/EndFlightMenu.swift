import DRCore
import SwiftUI

/// Long-press to leave a flight, with a confirmation.
///
/// Without it, one stray tap on a flight row commits the pilot to that flight:
/// the list is swapped out rather than pushed, so there is no back gesture, and
/// force-quitting does not help because the run is restored at launch.
///
/// Covers the ready and time-up screens. The counting screen carries the same
/// question inside its leg-options menu instead, since a long press there
/// already belongs to pause and skip.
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
