import Foundation
import Observation
import DRCore

/// Hands the flight list to whatever carries it to the Watch. A seam so
/// AppModel can be tested without WatchConnectivity.
protocol FlightSyncing {
    func send(_ flights: [Flight])
}

@Observable
final class AppModel {
    private(set) var flights: [Flight] = []
    /// Set when loading or saving fails, so the UI can tell the pilot.
    var storageError: String?

    let repository: FlightRepository
    let runStore: RunStore
    private let sync: FlightSyncing?

    init(repository: FlightRepository, runStore: RunStore, sync: FlightSyncing? = nil) {
        self.repository = repository
        self.runStore = runStore
        self.sync = sync
        do {
            flights = try repository.loadAll()
            // The Watch app may launch long after the last change on the phone,
            // so offer the current list straight away rather than waiting for an
            // edit. Only after a clean load: a phone that could not read its own
            // flights must not tell the Watch the pilot has none, because the
            // Watch's copy may be the last one left.
            sync?.send(flights)
        } catch {
            storageError = Self.moveUnreadableFileAside(repository.fileURL, reason: error)
        }
    }

    /// Re-offers the current list to the Watch without a save.
    ///
    /// A push can be dropped and the failure is deliberately invisible — most
    /// often because the Watch app was not installed yet when the phone app
    /// started. Before this existed the list was then not offered again until
    /// the pilot happened to edit a flight, so a pilot who installed the Watch
    /// app and never touched their flights flew with an empty Watch list.
    func resync() {
        sync?.send(flights)
    }

    /// An unreadable flights file must never be overwritten by the next save:
    /// rename it to flights.corrupt-<timestamp>.json beside the original.
    private static func moveUnreadableFileAside(_ url: URL, reason: Error) -> String {
        let stamp = Int(Date().timeIntervalSince1970 * 1000)
        let aside = url.deletingLastPathComponent()
            .appendingPathComponent("\(url.deletingPathExtension().lastPathComponent).corrupt-\(stamp).\(url.pathExtension)")
        do {
            try FileManager.default.moveItem(at: url, to: aside)
            return "Could not load saved flights (\(reason.localizedDescription)). The old data was kept at \(aside.lastPathComponent)."
        } catch {
            return "Could not load saved flights (\(reason.localizedDescription)) and could not set the file aside: \(error.localizedDescription)"
        }
    }

    /// Production wiring: files live in the app's Documents directory.
    static func production() -> AppModel {
        let fm = FileManager.default
        let dir = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return AppModel(
            repository: FlightRepository(fileURL: dir.appendingPathComponent("flights.json")),
            runStore: RunStore(fileURL: dir.appendingPathComponent("run.json")),
            sync: WatchConnectivitySender())
    }

    func addFlight(_ flight: Flight) {
        flights.append(flight)
        persist()
    }

    func updateFlight(_ flight: Flight) {
        guard let i = flights.firstIndex(where: { $0.id == flight.id }) else { return }
        flights[i] = flight
        persist()
    }

    func deleteFlight(id: UUID) {
        flights.removeAll { $0.id == id }
        persist()
    }

    func duplicateFlight(id: UUID) {
        guard let i = flights.firstIndex(where: { $0.id == id }) else { return }
        let original = flights[i]
        let copy = Flight(
            name: original.name + " copy",
            legs: original.legs.map { Leg(landmark: $0.landmark, seconds: $0.seconds) })
        flights.insert(copy, at: i + 1)
        persist()
    }

    private func persist() {
        do {
            try repository.save(flights)
            storageError = nil
            // Only after a successful save: sending a list the phone could not
            // keep would tell the Watch something the phone will forget.
            sync?.send(flights)
        } catch {
            storageError = "Could not save flights: \(error.localizedDescription)"
        }
    }
}
