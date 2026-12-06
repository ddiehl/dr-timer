import XCTest
@testable import DRCore

final class RunGestureHintTests: XCTestCase {
    private let T = Date(timeIntervalSince1970: 1_000_000)

    func testCountingAndPausedOfferTheOptionsMenu() {
        XCTAssertEqual(RunGestureHint.caption(for: .counting(leg: 0, endsAt: T)), "hold for options")
        XCTAssertEqual(RunGestureHint.caption(for: .paused(leg: 0, remaining: 60)), "hold for options")
    }

    func testReadyAndTimeUpOfferEndFlight() {
        XCTAssertEqual(RunGestureHint.caption(for: .ready(leg: 0)), "hold to end flight")
        XCTAssertEqual(RunGestureHint.caption(for: .timeUp(leg: 0, endedAt: T)), "hold to end flight")
    }

    func testFinishedHasNoHint() {
        XCTAssertNil(RunGestureHint.caption(for: .finished))
    }
}
