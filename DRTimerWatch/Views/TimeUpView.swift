import DRCore
import SwiftUI

/// The leg has ended. The Watch is vibrating; tapping is both how the pilot
/// stops it and how the next leg starts, so there is nothing extra to dismiss.
struct TimeUpView: View {
    let run: RunViewModel

    private var overdue: Int { run.run.overdue(at: Date()) }

    var body: some View {
        let flightRun = run.run
        let seconds = overdue
        VStack(spacing: 4) {
            RunHeader(text: "\(legCaption(for: flightRun)) · \(seconds > 0 ? "overdue" : "time up")")
            Spacer(minLength: 0)
            LandmarkText(landmark: flightRun.currentLeg?.landmark ?? "")
            // Counts up from the leg's own end date, so a glance half a minute
            // late still shows how long the pilot has been past the landmark.
            BigClock(text: "+\(TimeFormat.mmss(seconds))", color: .red)
            Spacer(minLength: 0)
            Button(action: run.primaryTapped) {
                Text(flightRun.isLastLeg ? "Finish" : "Next leg")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            .foregroundStyle(.black)
            GestureHintText(phase: flightRun.phase)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Deepens once the leg is actually overdue, so the state is readable
        // from a glance without reading the numbers.
        .background(seconds > 0 ? Color(red: 0.23, green: 0.05, blue: 0.05) : .black)
        .modifier(EndFlightMenu(run: run))
    }
}
