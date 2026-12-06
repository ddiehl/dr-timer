import SwiftUI

@main
struct DRTimerApp: App {
    @State private var model = AppModel.production()
    /// One alert manager for the app's lifetime: it owns the audio session,
    /// the pending notification and the ringing state.
    @State private var alerts = AlertManager.production()
    @State private var volume = VolumeMonitor.production()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            TabView {
                FlyTabView(alerts: alerts)
                    .tabItem { Label("Fly", systemImage: "timer") }
                FlightsListView()
                    .tabItem { Label("Plan", systemImage: "list.bullet") }
            }
            .environment(model)
            .environment(volume)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            // Keep the screen awake while the app is on screen. `.inactive` (Control
            // Center or Notification Center pulled down, an incoming-call banner)
            // still counts: the screen must not lock mid-leg. Only release it
            // once the app is really in the background.
            UIApplication.shared.isIdleTimerDisabled = (phase != .background)
            // A push the Watch never received is invisible to the phone, so
            // offer the list again every time the app comes to the front. The
            // case this covers is the pilot installing the Watch app while the
            // phone app is already running: the launch-time push was rejected
            // and nothing else would retry it until the next flight edit.
            if phase == .active { model.resync() }
        }
    }
}
