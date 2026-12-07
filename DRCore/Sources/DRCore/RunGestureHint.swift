import Foundation

/// The one line of copy that tells a pilot the run screens respond to a long press.
///
/// Without it the gesture is invisible: the Watch run screens carry no control that
/// hints at it, and the author of the gesture had himself forgotten it existed. The
/// copy names the gesture rather than the actions behind it, so the menu can gain
/// items — as it does when ending a flight mid-leg joins pause and skip — without
/// the caption needing a rewrite, and so it stays short enough for one line on the
/// smallest face.
///
/// It lives here rather than in the views so the phase rule is unit-tested on the
/// Mac, the same split `FlightRun` and `RunViewModel` already use.
public enum RunGestureHint {
    /// The caption for a run screen, or nil where there is no run to act on.
    public static func caption(for phase: RunPhase) -> String? {
        switch phase {
        // The long press opens the leg-options menu: pause or resume, skip, end flight.
        case .counting, .paused: return "hold for options"
        // Between legs the menu would hold one item, so the hint names it outright.
        case .ready, .timeUp: return "hold to end flight"
        // Not a run screen: the flight is over and there is nothing to leave.
        case .finished: return nil
        }
    }
}
