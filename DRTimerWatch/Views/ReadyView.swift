import DRCore
import SwiftUI

/// Before the leg starts: shows what is coming and waits for Start.
struct ReadyView: View {
    let run: RunViewModel

    var body: some View {
        let flightRun = run.run
        VStack(spacing: 4) {
            RunHeader(text: "\(flightRun.flight.name) · \(legCaption(for: flightRun))")
            Spacer(minLength: 0)
            LandmarkText(landmark: flightRun.currentLeg?.landmark ?? "")
            // Dimmed: this is the leg's length, not a running countdown.
            BigClock(text: TimeFormat.mmss(flightRun.currentLeg?.seconds ?? 0), color: .secondary)
            Spacer(minLength: 0)
            Button(action: run.primaryTapped) {
                Text("Start")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .foregroundStyle(.black)
            GestureHintText(phase: flightRun.phase)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(EndFlightMenu(run: run))
    }
}
