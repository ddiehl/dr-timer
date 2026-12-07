import XCTest
@testable import DRCore

private final class FakeSession: WorkoutSessionKeeping {
    var begins = 0
    var ends = 0
    func begin() { begins += 1 }
    func end() { ends += 1 }
}

private final class FakeClock: RunClock {
    var now: Date
    init(_ now: Date = Date(timeIntervalSince1970: 1_000_000)) { self.now = now }
    func advance(_ s: TimeInterval) { now = now.addingTimeInterval(s) }
}

private final class RecordingAlerts: AlertControlling {
    var events: [String] = []
    func scheduleTimeUp(at: Date, landmark: String) { events.append("schedule") }
    func startRinging() { events.append("start") }
    func stopRinging() { events.append("stop") }
    func cancelScheduled() { events.append("cancel") }
    func count(_ e: String) -> Int { events.filter { $0 == e }.count }
}

final class WatchAppModelTests: XCTestCase {
    private var dir: URL!
    private var store: SyncedFlightStore!
    private var runStore: RunStore!
    private var clock: FakeClock!
    private var alerts: RecordingAlerts!
    private var session: FakeSession!

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        store = SyncedFlightStore(fileURL: dir.appendingPathComponent("synced-flights.json"))
        runStore = RunStore(fileURL: dir.appendingPathComponent("run.json"))
        clock = FakeClock()
        alerts = RecordingAlerts()
        session = FakeSession()
        fixtures = [
            Flight(name: "Coastal", legs: [Leg(landmark: "Bridge", seconds: 60), Leg(landmark: "Tower", seconds: 30)]),
            Flight(name: "Valley", legs: [Leg(landmark: "Dam", seconds: 120)]),
        ]
    }

    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: dir) }

    /// Built once per test: Flight and Leg mint a fresh UUID on every init, so
    /// calling a factory twice would produce two unequal flights.
    private var fixtures: [Flight]!

    private func makeModel() -> WatchAppModel {
        WatchAppModel(store: store, runStore: runStore, clock: clock, alerts: alerts, session: session)
    }

    private func context(_ flights: [Flight], at sentAt: Date = Date(timeIntervalSince1970: 500)) throws -> [String: Any] {
        try FlightSyncPayload(flights: flights, sentAt: sentAt).contextDictionary()
    }

    func testInitLoadsSavedFlightsAndSyncTime() throws {
        let sentAt = Date(timeIntervalSince1970: 777)
        try store.save(FlightSyncPayload(flights: fixtures, sentAt: sentAt))
        let model = makeModel()
        XCTAssertEqual(model.flights, fixtures)
        XCTAssertEqual(model.lastSyncedAt, sentAt)
        XCTAssertNil(model.run)
    }

    func testInitWithNothingSavedHasNoFlights() {
        let model = makeModel()
        XCTAssertEqual(model.flights, [])
        XCTAssertNil(model.lastSyncedAt)
    }

    func testApplySyncReplacesFlights() throws {
        let model = makeModel()
        try model.applySync(context: context(fixtures, at: Date(timeIntervalSince1970: 900)))
        XCTAssertEqual(model.flights, fixtures)
        XCTAssertEqual(model.lastSyncedAt, Date(timeIntervalSince1970: 900))
    }

    /// Deleting every flight on the phone must empty the Watch, so the pilot is
    /// never offered a flight the phone no longer has.
    func testApplyEmptyListShowsNoFlights() throws {
        let model = makeModel()
        try model.applySync(context: context(fixtures))
        try model.applySync(context: context([]))
        XCTAssertEqual(model.flights, [])
    }

    /// A garbled message must not cost the pilot the flights they already have.
    func testApplyUndecodableKeepsOldFlights() throws {
        let model = makeModel()
        try model.applySync(context: context(fixtures))
        model.applySync(context: [FlightSyncPayload.contextKey: Data("junk".utf8)])
        XCTAssertEqual(model.flights, fixtures)
    }

    func testStartCreatesReadyRunAndBeginsSession() {
        let model = makeModel()
        model.start(fixtures[0])
        XCTAssertEqual(model.run?.run.phase, .ready(leg: 0))
        XCTAssertEqual(model.run?.run.flight, fixtures[0])
        XCTAssertEqual(session.begins, 1)
        XCTAssertNotNil(runStore.load(), "the run is saved so a relaunch resumes it")
    }

    func testFinishAndCloseEndsSessionAndClearsSavedRun() {
        let model = makeModel()
        model.start(fixtures[0])
        model.finishAndClose()
        XCTAssertNil(model.run)
        XCTAssertNil(runStore.load())
        XCTAssertEqual(session.ends, 1)
        XCTAssertEqual(alerts.count("stop") + alerts.count("cancel"), 2, "alerts are silenced on close")
    }

    func testRestoreResumesSavedRunAndBeginsSession() {
        let first = makeModel()
        first.start(fixtures[0])
        first.run?.primaryTapped()

        let second = makeModel()
        second.restore()
        XCTAssertEqual(second.run?.run.phase, .counting(leg: 0, endsAt: clock.now.addingTimeInterval(60)))
        XCTAssertEqual(session.begins, 2)
    }

    func testRestoreWithNothingSavedLeavesRunNil() {
        let model = makeModel()
        model.restore()
        XCTAssertNil(model.run)
        XCTAssertEqual(session.begins, 0)
    }

    /// The run embeds its own copy of the flight, so editing or deleting it on
    /// the phone mid-flight cannot pull the legs out from under the pilot.
    func testSyncDeletingFlightDoesNotAffectRunInProgress() throws {
        let model = makeModel()
        try model.applySync(context: context(fixtures))
        model.start(fixtures[0])
        model.run?.primaryTapped()

        try model.applySync(context: context([fixtures[1]]))

        XCTAssertEqual(model.flights, [fixtures[1]])
        XCTAssertEqual(model.run?.run.flight, fixtures[0])
        model.run?.primaryTapped()
        XCTAssertNotNil(model.run?.run.phase)
    }
}
