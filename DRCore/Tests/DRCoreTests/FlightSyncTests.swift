import XCTest
@testable import DRCore

final class FlightSyncTests: XCTestCase {
    private var dir: URL!

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: dir) }

    private func flights() -> [Flight] {
        [
            Flight(name: "KSQL to KMRY", legs: [Leg(landmark: "Crystal Springs", seconds: 420)]),
            Flight(name: "KPAO to KSAC", legs: [Leg(landmark: "Sunol", seconds: 300), Leg(landmark: "Altamont", seconds: 240)]),
        ]
    }

    private func store() -> SyncedFlightStore {
        SyncedFlightStore(fileURL: dir.appendingPathComponent("synced-flights.json"))
    }

    func testContextRoundTrip() throws {
        let payload = FlightSyncPayload(flights: flights(), sentAt: Date(timeIntervalSince1970: 1_700_000_000.5))
        let decoded = FlightSyncPayload.from(context: try payload.contextDictionary())
        XCTAssertEqual(decoded, payload)
    }

    /// The Watch decodes the same `Flight` JSON the phone writes, so the keys
    /// `PortabilityTests` pins must survive being wrapped in a sync payload.
    func testFlightJSONInsidePayloadKeepsPinnedKeys() throws {
        let payload = FlightSyncPayload(flights: flights(), sentAt: Date())
        let data = try XCTUnwrap(try payload.contextDictionary()[FlightSyncPayload.contextKey] as? Data)
        let json = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let encodedFlights = try XCTUnwrap(json["flights"] as? [[String: Any]])
        XCTAssertEqual(Set(encodedFlights[0].keys), ["id", "name", "legs"])
        let legs = try XCTUnwrap(encodedFlights[0]["legs"] as? [[String: Any]])
        XCTAssertEqual(Set(legs[0].keys), ["id", "landmark", "seconds"])
    }

    /// Deleting every flight on the phone must empty the Watch, not be mistaken
    /// for a failed sync and leave stale flights the pilot could fly.
    func testEmptyFlightListIsAValidPayload() throws {
        let s = store()
        try s.save(FlightSyncPayload(flights: flights(), sentAt: Date(timeIntervalSince1970: 1)))
        let empty = FlightSyncPayload(flights: [], sentAt: Date(timeIntervalSince1970: 2))
        let applied = s.apply(context: try empty.contextDictionary())
        XCTAssertEqual(applied, empty)
        XCTAssertEqual(s.load()?.flights, [])
    }

    func testUndecodableContextKeepsExistingFlights() throws {
        let s = store()
        let saved = FlightSyncPayload(flights: flights(), sentAt: Date(timeIntervalSince1970: 1))
        try s.save(saved)
        XCTAssertNil(s.apply(context: [FlightSyncPayload.contextKey: Data("junk".utf8)]))
        XCTAssertEqual(s.load(), saved)
    }

    func testMissingKeyReturnsNil() {
        XCTAssertNil(FlightSyncPayload.from(context: [:]))
        XCTAssertNil(FlightSyncPayload.from(context: ["somethingElse": Data()]))
        XCTAssertNil(store().apply(context: [:]))
    }

    func testLoadOfMissingOrCorruptFileIsNil() throws {
        XCTAssertNil(store().load())
        let url = dir.appendingPathComponent("synced-flights.json")
        try Data("not json {".utf8).write(to: url)
        XCTAssertNil(SyncedFlightStore(fileURL: url).load())
    }

    func testSaveThenLoadRoundTrips() throws {
        let s = store()
        let payload = FlightSyncPayload(flights: flights(), sentAt: Date(timeIntervalSince1970: 1_700_000_000.25))
        try s.save(payload)
        XCTAssertEqual(SyncedFlightStore(fileURL: dir.appendingPathComponent("synced-flights.json")).load(), payload)
    }
}
