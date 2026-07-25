import SwiftUI

@main
struct TwentyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            PopoverView()
        } label: {
            MenuBarLabel()
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        ReminderCenter.shared.bootstrap()
        _ = SessionEngine.shared
        startAutotestIfRequested()
    }

    /// Smoke test: `Twenty --autotest -sessionLengthMinutes 1` starts a 1-minute
    /// session in test mode (30 s reminder) and dumps state to stdout every 5 s.
    /// The `-sessionLengthMinutes` launch argument overrides UserDefaults for
    /// this run only, so the user's saved session length is untouched.
    private func startAutotestIfRequested() {
        guard CommandLine.arguments.contains("--autotest") else { return }
        setvbuf(stdout, nil, _IONBF, 0)
        Prefs.shared.testMode = true
        print("[autotest] mode=\(Prefs.shared.mode.rawValue) length=\(Int(SessionEngine.shared.sessionLength))s breakInterval=\(Int(Prefs.shared.effectiveBreakInterval))s overlay=\(Prefs.shared.effectiveOverlaySeconds)s")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            SessionEngine.shared.start()
        }
        Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in
            Task { @MainActor in
                let engine = SessionEngine.shared
                let mode = Prefs.shared.mode
                print("[autotest] phase=\(engine.phase) elapsed=\(Int(engine.elapsed)) untilBreak=\(Int(engine.untilNextBreak)) today[\(mode.rawValue)]=\(Int(engine.dayLog.todayTotal(for: mode)))s overlayVisible=\(OverlayController.shared.isVisible)")
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        SessionEngine.shared.flush()
    }
}

/// The menu bar item: an eye glyph, plus live remaining time while a session runs.
struct MenuBarLabel: View {
    var body: some View {
        let engine = SessionEngine.shared
        let prefs = Prefs.shared
        HStack(spacing: 4) {
            Image(systemName: symbolName(for: engine.phase))
            if engine.phase != .idle, prefs.showTimeInMenuBar {
                Text(TimeFmt.clock(engine.remaining))
                    .monospacedDigit()
            }
        }
    }

    private func symbolName(for phase: SessionEngine.Phase) -> String {
        switch phase {
        case .idle: "eye"
        case .running: "eye.fill"
        case .paused: "pause.circle"
        }
    }
}
