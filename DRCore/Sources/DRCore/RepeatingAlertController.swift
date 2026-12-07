import Foundation

/// A single wrist vibration.
public protocol HapticPlaying {
    func play()
}

/// A local notification used only as a backup, for when the app is no longer
/// running its own timers and cannot vibrate itself.
public protocol BackupNotifying {
    /// Replaces any earlier request, so only one time-up notification is ever
    /// pending.
    func schedule(at: Date, landmark: String)
    /// Removes the pending request and anything already delivered.
    func cancel()
    func requestAuthorization()
}

public protocol CancellableTimer: AnyObject {
    func cancel()
}

public protocol RepeatingTimerScheduling {
    func repeating(every: TimeInterval, _ action: @escaping () -> Void) -> CancellableTimer
}

/// Keeps vibrating until the pilot taps.
///
/// A single buzz at the end of a leg is easy to miss with the wrist down, and a
/// missed end of leg is the one failure this app exists to prevent, so the
/// vibration repeats rather than firing once. The pilot stops it by tapping,
/// which is also how they start the next leg: there is nothing extra to dismiss.
public final class RepeatingAlertController: AlertControlling {
    private let haptics: HapticPlaying
    private let notifier: BackupNotifying
    private let timers: RepeatingTimerScheduling
    private let interval: TimeInterval
    private var timer: CancellableTimer?
    /// Identifies the current stretch of ringing. A timer fire carries the id
    /// it was created with, so a fire already queued when the pilot tapped is
    /// ignored instead of buzzing after the alert was acknowledged.
    private var ringID: UInt64 = 0

    /// The default interval is a judgement call: short enough to feel
    /// insistent, long enough that each buzz registers separately.
    public init(haptics: HapticPlaying,
                notifier: BackupNotifying,
                timers: RepeatingTimerScheduling,
                interval: TimeInterval = 1.5) {
        self.haptics = haptics
        self.notifier = notifier
        self.timers = timers
        self.interval = interval
    }

    public func scheduleTimeUp(at: Date, landmark: String) {
        notifier.schedule(at: at, landmark: landmark)
    }

    public func startRinging() {
        // Already ringing: keep the existing timer rather than stacking a
        // second one, which would double the buzz rate.
        guard timer == nil else { return }
        ringID &+= 1
        let id = ringID
        haptics.play()
        timer = timers.repeating(every: interval) { [weak self] in
            guard let self, self.ringID == id else { return }
            self.haptics.play()
        }
    }

    public func stopRinging() {
        timer?.cancel()
        timer = nil
        // Retires the id the running timer captured, so a fire that was already
        // on its way cannot buzz after the tap.
        ringID &+= 1
        // The pilot has acknowledged time up, so the backup buzz is no longer
        // wanted either.
        notifier.cancel()
    }

    public func cancelScheduled() {
        notifier.cancel()
    }
}
