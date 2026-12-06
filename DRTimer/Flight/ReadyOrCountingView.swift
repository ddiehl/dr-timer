import SwiftUI
import DRCore

struct ReadyOrCountingView: View {
    let viewModel: RunViewModel
    @Environment(VolumeMonitor.self) private var volume

    private var isReady: Bool {
        if case .ready = viewModel.run.phase { return true }
        return false
    }

    private var isPaused: Bool {
        if case .paused = viewModel.run.phase { return true }
        return false
    }

    private var isLastLeg: Bool { viewModel.run.isLastLeg }

    var body: some View {
        let run = viewModel.run
        let legNumber = (run.currentLegIndex ?? 0) + 1
        let seconds = isReady ? (run.currentLeg?.seconds ?? 0) : viewModel.remainingSeconds
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 16) {
                Text("LEG \(legNumber) OF \(run.flight.legs.count)")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                Text(TimeFormat.mmss(seconds))
                    .font(.system(size: 160, weight: .heavy, design: .monospaced))
                    .minimumScaleFactor(0.3)
                    .lineLimit(1)
                    .foregroundStyle(isPaused ? .orange : .white)
                Text("NEXT: \(run.currentLeg?.landmark ?? "")")
                    .font(.system(size: 30, weight: .bold))
                    .minimumScaleFactor(0.4)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.yellow)
                Spacer()
                if isReady {
                    if volume.isWarningVisible(on: .ready) { VolumeWarningBanner() }
                    Button(action: viewModel.primaryTapped) {
                        Text("START")
                            .font(.system(size: 44, weight: .heavy))
                            .frame(maxWidth: .infinity, minHeight: 120)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    .foregroundStyle(.black)
                } else {
                    HStack(spacing: 16) {
                        Button(action: isPaused ? viewModel.resumeTapped : viewModel.pauseTapped) {
                            Text(isPaused ? "RESUME" : "PAUSE")
                                .font(.system(size: 28, weight: .heavy))
                                .frame(maxWidth: .infinity, minHeight: 80)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(isPaused ? .green : .orange)
                        Button(action: viewModel.nextLegTapped) {
                            Text(isLastLeg ? "FINISH" : "NEXT LEG")
                                .font(.system(size: 28, weight: .heavy))
                                .frame(maxWidth: .infinity, minHeight: 80)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.blue)
                    }
                }
            }
            .padding(24)
        }
        // Present while a leg counts too: a pilot who taps the wrong flight, or
        // who lands early, otherwise has to wait the leg out. It confirms before
        // acting, so a stray tap costs nothing.
        .overlay(alignment: .topTrailing) {
            EndFlightControl(action: viewModel.endFlightConfirmed)
        }
        .preferredColorScheme(.dark)
    }
}
