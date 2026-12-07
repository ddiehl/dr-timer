import DRCore
import SwiftUI

/// The permanent one-line reminder that the run screens respond to a long press.
///
/// Permanent on purpose. Teaching the gesture once and hiding it was considered
/// and rejected: a pilot returning after a six-month gap needs it as much as a
/// new one, and it costs a single caption line. Styled to match `RunHeader` so
/// it reads as chrome rather than as something to act on, and placed last on
/// each screen so the big clock above it never moves.
///
/// `RunGestureHint` in DRCore decides the wording; this only renders it.
struct GestureHintText: View {
    let phase: RunPhase

    var body: some View {
        if let caption = RunGestureHint.caption(for: phase) {
            Text(caption)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}
