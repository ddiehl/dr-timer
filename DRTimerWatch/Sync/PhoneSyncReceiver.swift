import Foundation
import DRCore
import WatchConnectivity

/// Receives the phone's flight list.
///
/// Reads `receivedApplicationContext` once activation completes as well as
/// handling later deliveries, because the context the phone sent while the
/// Watch app was closed is already waiting at launch and no delegate callback
/// announces it.
final class PhoneSyncReceiver: NSObject {
    private let model: WatchAppModel
    private let session: WCSession?

    init(model: WatchAppModel) {
        self.model = model
        session = WCSession.isSupported() ? WCSession.default : nil
        super.init()
        guard let session else { return }
        session.delegate = self
        session.activate()
    }

    private func apply(_ context: [String: Any]) {
        guard !context.isEmpty else { return }
        Task { @MainActor in
            self.model.applySync(context: context)
        }
    }
}

extension PhoneSyncReceiver: WCSessionDelegate {
    func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        // Whatever the phone last sent is already here; nothing else will
        // deliver it.
        apply(session.receivedApplicationContext)
    }

    func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
        apply(context)
    }
}
