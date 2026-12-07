import XCTest
import DRCore
@testable import DRTimer

private final class FakeSync: FlightSyncing {
    var sent: [[Flight]] = []
    func send(_ flights: [Flight]) { sent.append(flights) }
}

final class AppModelTests: XCTestCase {
    private var dir: URL!

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: dir)
    }

    private func makeModel() -> AppModel {
        AppModel(repository: FlightRepository(fileURL: dir.appendingPathComponent("flights.json")),
                 runStore: RunStore(fileURL: dir.appendingPathComponent("run.json")))
    }

    private func sample() -> Flight {
        Flight(name: "Practice", legs: [Leg(landmark: "Bridge", seconds: 750),
                                        Leg(landmark: "Tower", seconds: 300)])
    }

    func testAddPersistsAcrossReload() {
        let flight = sample()
        makeModel().addFlight(flight)
        XCTAssertEqual(makeModel().flights, [flight])
    }

    func testDeleteRemoves() {
        let model = makeModel()
        let flight = sample()
        model.addFlight(flight)
        model.deleteFlight(id: flight.id)
        XCTAssertTrue(model.flights.isEmpty)
        XCTAssertTrue(makeModel().flights.isEmpty)
    }

    func testDuplicateCreatesNewIdAndSameLegs() {
        let model = makeModel()
        let flight = sample()
        model.addFlight(flight)
        model.duplicateFlight(id: flight.id)
        XCTAssertEqual(model.flights.count, 2)
        let copy = model.flights[1]
        XCTAssertNotEqual(copy.id, flight.id)
        XCTAssertEqual(copy.legs.map(\.landmark), flight.legs.map(\.landmark))
        XCTAssertEqual(copy.legs.map(\.seconds), flight.legs.map(\.seconds))
    }

    func testUpdateReplacesFlight() {
        let model = makeModel()
        var flight = sample()
        model.addFlight(flight)
        flight.name = "Renamed"
        model.updateFlight(flight)
        XCTAssertEqual(makeModel().flights.first?.name, "Renamed")
    }

    private func makeModel(sync: FlightSyncing) -> AppModel {
        AppModel(repository: FlightRepository(fileURL: dir.appendingPathComponent("flights.json")),
                 runStore: RunStore(fileURL: dir.appendingPathComponent("run.json")),
                 sync: sync)
    }

    /// The Watch app may launch long after the phone last changed anything, so
    /// the phone offers its current list as soon as it starts.
    func testInitSendsCurrentFlights() throws {
        let flights = [sample(), Flight(name: "Other", legs: [Leg(landmark: "Dam", seconds: 120)])]
        try FlightRepository(fileURL: dir.appendingPathComponent("flights.json")).save(flights)
        let sync = FakeSync()
        _ = makeModel(sync: sync)
        XCTAssertEqual(sync.sent.last, flights)
    }

    /// Regression: the phone's only sync triggers were launch and save, so a
    /// list pushed before the Watch app was installed got dropped and was
    /// never offered again until the pilot happened to edit a flight. Coming
    /// back to the foreground must re-offer the current list on its own.
    func testResyncResendsCurrentFlightsWithoutASave() throws {
        let flights = [sample()]
        try FlightRepository(fileURL: dir.appendingPathComponent("flights.json")).save(flights)
        let sync = FakeSync()
        let model = makeModel(sync: sync)
        XCTAssertEqual(sync.sent.count, 1, "init should send once")

        model.resync()

        XCTAssertEqual(sync.sent.count, 2, "resync should send again")
        XCTAssertEqual(sync.sent.last, model.flights)
    }

    func testAddUpdateDeleteDuplicateEachSendFullList() {
        let sync = FakeSync()
        let model = makeModel(sync: sync)
        var flight = sample()

        model.addFlight(flight)
        XCTAssertEqual(sync.sent.last, model.flights)

        flight.name = "Renamed"
        model.updateFlight(flight)
        XCTAssertEqual(sync.sent.last, model.flights)

        model.duplicateFlight(id: flight.id)
        XCTAssertEqual(sync.sent.last, model.flights)

        model.deleteFlight(id: flight.id)
        XCTAssertEqual(sync.sent.last, model.flights)
        XCTAssertEqual(sync.sent.count, 5) // one at init, one per change
    }

    /// Sending a list the phone failed to save would tell the Watch something
    /// the phone itself will not remember after a relaunch.
    func testFailedSaveDoesNotSend() {
        let sync = FakeSync()
        let model = AppModel(
            repository: FlightRepository(fileURL: dir.appendingPathComponent("no-such-dir/flights.json")),
            runStore: RunStore(fileURL: dir.appendingPathComponent("run.json")),
            sync: sync)
        let afterInit = sync.sent.count
        model.addFlight(sample())
        XCTAssertNotNil(model.storageError)
        XCTAssertEqual(sync.sent.count, afterInit)
    }

    /// A phone that cannot read its own flights must not tell the Watch the
    /// pilot has none: the Watch's copy may be the last one left.
    func testCorruptFlightsFileDoesNotSendAnEmptyListToTheWatch() throws {
        try Data("{ not valid json".utf8).write(to: dir.appendingPathComponent("flights.json"))
        let sync = FakeSync()
        let model = makeModel(sync: sync)
        XCTAssertNotNil(model.storageError)
        XCTAssertEqual(sync.sent, [])
    }

    func testCorruptFlightsFileIsKeptAsideAndNewFlightPersists() throws {
        let corrupt = Data("{ not valid json".utf8)
        try corrupt.write(to: dir.appendingPathComponent("flights.json"))
        let model = makeModel()
        XCTAssertNotNil(model.storageError)
        XCTAssertTrue(model.storageError?.contains("flights.corrupt-") ?? false)
        let flight = sample()
        model.addFlight(flight)
        let names = try FileManager.default.contentsOfDirectory(atPath: dir.path)
        let kept = names.filter { $0.hasPrefix("flights.corrupt-") && $0.hasSuffix(".json") }
        XCTAssertEqual(kept.count, 1)
        XCTAssertEqual(try Data(contentsOf: dir.appendingPathComponent(kept[0])), corrupt)
        XCTAssertEqual(makeModel().flights, [flight])
    }
}
