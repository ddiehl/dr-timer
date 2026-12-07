import SwiftUI

/// After the last leg. Done closes the run and goes back to the flight list.
struct FlightCompleteView: View {
    let flightName: String
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            RunHeader(text: flightName)
            Spacer(minLength: 0)
            Text("Flight complete")
                .font(.system(size: 20, weight: .semibold))
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
            Button(action: onDone) {
                Text("Done")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .foregroundStyle(.black)
        }
        .padding(.horizontal, 4)
    }
}
