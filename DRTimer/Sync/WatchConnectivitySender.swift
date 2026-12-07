import Foundation
import DRCore
import WatchConnectivity

/// Carries the flight list to the Watch as a WatchConnectivity application
/// context.
///
/// The application context is the right primitive here: it holds exactly one
/// value, the system delivers the latest one whenever the Watch becomes
/// reachable, and it survives the Watch app being closed. The phone does not
/// need to know whether the Watch is awake, and the pilot does not have to
/// open both apps at once.
///
/// Every failure is swallowed. Syncing is a convenience on the phone side —
/// the pilot's flights are already saved — and no sync problem should ever
/// interrupt what they are doing on the phone.
final class WatchConnectivitySender: NSObject, FlightSyncing {
    private let session: WCSession?
    /// Kept so the list can be re-sent once activation finishes, since sends
    /// before that are dropped.
    private var latest: [Flight] = []

    override init() {
        session = WCSession.isSupported() ? WCSession.default : nil
        super.init()
        guard let session else { return }
        session.delegate = self
        session.activate()
    }

    func send(_ flights: [Flight]) {
        latest = flights
        push()
    }

    private func push() {
        guard let session, session.activationState == .activated else { return }
        do {
            let payload = FlightSyncPayload(flights: latest, sentAt: Date())
            try session.updateApplicationContext(payload.contextDictionary())
        } catch {
            // Nothing the pilot can act on, and nothing worth interrupting them for.
        }
    }
}

extension WatchConnectivitySender: WCSessionDelegate {
    func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        // A send that arrived before activation was dropped; replay it now.
        push()
    }

    /// Fires when the Watch app is installed or removed, or a Watch is paired
    /// or unpaired. The install is the case that matters: a context pushed
    /// before the Watch app existed was rejected with watchAppNotInstalled and
    /// dropped, so the list must be offered again now there is somewhere for
    /// it to go. This is the same "sent too early" problem that
    /// `activationDidCompleteWith` already replays, one layer out.
    func sessionWatchStateDidChange(_ session: WCSession) {
        push()
    }

    /// Required by the protocol on iOS. Both mean the context should be
    /// re-pushed once a session is available again.
    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        // Happens when the paired Watch changes. Reactivating points the
        // session at the new device.
        session.activate()
    }
}
