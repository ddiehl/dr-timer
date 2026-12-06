import DRCore
import SwiftUI

/// The leg counting down. No button: the only thing the pilot should be able to
/// do by accident is nothing. Pause, skip and ending the flight are behind a long
/// press, because a stray tap in turbulence must not end a leg early. The hint
/// line at the bottom is what tells the pilot the long press is there.
struct CountingView: View {
    let run: RunViewModel

    @State private var showingMenu = false
    @State private var confirmingSkip = false
    @State private var confirmingEnd = false

    private var isPaused: Bool {
        if case .paused = run.run.phase { return true }
        return false
    }

    /// The leg after this one, shown small as a look-ahead. Nil on the last leg.
    private var upcomingLandmark: String? {
        let flightRun = run.run
        guard let i = flightRun.currentLegIndex else { return nil }
        let next = i + 1
        guard flightRun.flight.legs.indices.contains(next) else { return nil }
        return flightRun.flight.legs[next].landmark
    }

    var body: some View {
        let flightRun = run.run
        VStack(spacing: 4) {
            RunHeader(text: isPaused
                      ? "\(legCaption(for: flightRun)) · paused"
                      : "\(flightRun.flight.name) · \(legCaption(for: flightRun))")
            Spacer(minLength: 0)
            LandmarkText(landmark: flightRun.currentLeg?.landmark ?? "")
            BigClock(text: TimeFormat.mmss(run.remainingSeconds), color: isPaused ? .orange : .primary)
            if isPaused {
                Text("Paused")
                    .font(.caption)
                    .foregroundStyle(.orange)
            } else if let upcoming = upcomingLandmark {
                Text("next: \(upcoming)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
            GestureHintText(phase: flightRun.phase)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // The whole screen is the long-press target; a single tap does nothing.
        .contentShape(Rectangle())
        .onLongPressGesture { showingMenu = true }
        .confirmationDialog("Leg options", isPresented: $showingMenu, titleVisibility: .visible) {
            Button(isPaused ? "Resume" : "Pause") {
                if isPaused { run.resumeTapped() } else { run.pauseTapped() }
            }
            Button("Skip to next leg") { confirmingSkip = true }
            Button("End flight", role: .destructive) { confirmingEnd = true }
            Button("Cancel", role: .cancel) {}
        }
        // On an enclosing view, so the two dialogs never contend for one
        // presentation slot: the menu dismisses, then this one opens.
        .modifier(SkipConfirmation(isPresented: $confirmingSkip, onSkip: run.nextLegTapped))
        .modifier(EndConfirmation(isPresented: $confirmingEnd, onEnd: run.endFlightConfirmed))
    }
}

/// Second gate on skipping. Losing the leg you are flying is not recoverable
/// from the Watch — the pilot would have to work out where they are — so it
/// takes two deliberate actions.
private struct SkipConfirmation: ViewModifier {
    @Binding var isPresented: Bool
    let onSkip: () -> Void

    func body(content: Content) -> some View {
        ZStack {
            content
        }
        .confirmationDialog("Skip leg?", isPresented: $isPresented, titleVisibility: .visible) {
            Button("Skip leg", role: .destructive, action: onSkip)
            Button("Keep flying", role: .cancel) {}
        }
    }
}


/// Second gate on leaving the flight mid-leg. Same copy as `EndFlightMenu`, which
/// covers the ready and time-up screens, so the pilot meets one question however
/// they get here. Its own modifier for the same reason as `SkipConfirmation`:
/// two confirmation dialogs on one view contend for a single presentation slot.
private struct EndConfirmation: ViewModifier {
    @Binding var isPresented: Bool
    let onEnd: () -> Void

    func body(content: Content) -> some View {
        ZStack {
            content
        }
        .confirmationDialog("End this flight?", isPresented: $isPresented, titleVisibility: .visible) {
            Button("End flight", role: .destructive, action: onEnd)
            Button("Keep flying", role: .cancel) {}
        }
    }
}
