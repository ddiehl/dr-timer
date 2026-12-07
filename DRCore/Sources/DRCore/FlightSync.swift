import Foundation

/// What the phone sends the Watch: the whole flight list, plus when it was
/// sent so the Watch can show the pilot how fresh it is.
///
/// The phone is the master copy, so each payload replaces the Watch's list
/// rather than merging into it. An empty list is a valid payload and means the
/// pilot deleted everything — it is not treated as a failed sync.
public struct FlightSyncPayload: Codable, Equatable, Sendable {
    public let flights: [Flight]
    public let sentAt: Date

    public init(flights: [Flight], sentAt: Date) {
        self.flights = flights
        self.sentAt = sentAt
    }

    /// The key the payload travels under in a WatchConnectivity application
    /// context.
    public static let contextKey = "flightSync"

    /// Encoded with the same default `JSONEncoder` settings as
    /// `FlightRepository`, so the `Flight` JSON the Watch decodes is byte for
    /// byte what the phone saves.
    public func contextDictionary() throws -> [String: Any] {
        [Self.contextKey: try JSONEncoder().encode(self)]
    }

    /// Returns nil when the key is absent or the data does not decode, so a
    /// malformed context can be told apart from an empty flight list.
    public static func from(context: [String: Any]) -> FlightSyncPayload? {
        guard let data = context[contextKey] as? Data else { return nil }
        return try? JSONDecoder().decode(FlightSyncPayload.self, from: data)
    }
}

/// The Watch's copy of the flights the phone has sent.
public final class SyncedFlightStore {
    public let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public func load() -> FlightSyncPayload? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(FlightSyncPayload.self, from: data)
    }

    public func save(_ payload: FlightSyncPayload) throws {
        try JSONEncoder().encode(payload).write(to: fileURL, options: .atomic)
    }

    /// Decodes, saves and returns the payload. A context that does not decode
    /// leaves the saved file untouched and returns nil, so a garbled message
    /// never costs the pilot the flights they already have.
    public func apply(context: [String: Any]) -> FlightSyncPayload? {
        guard let payload = FlightSyncPayload.from(context: context) else { return nil }
        guard (try? save(payload)) != nil else { return nil }
        return payload
    }
}
