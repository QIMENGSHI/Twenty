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

        Window("Twenty Dashboard", id: "dashboard") {
            DashboardView()
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 660, height: 560)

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
        #if DEBUG
        startAutotestIfRequested()
        #endif
    }

    #if DEBUG
    /// Debug-only smoke test: `Twenty --autotest -workSessionLengthMinutes 1`
    /// starts a 1-minute session in test mode (30 s reminder) and dumps state to
    /// stdout every 5 s. Launch arguments override UserDefaults for this run only,
    /// so the user's saved settings are untouched. Not compiled into Release.
    private func startAutotestIfRequested() {
        guard CommandLine.arguments.contains("--autotest") else { return }
        setvbuf(stdout, nil, _IONBF, 0)
        Prefs.shared.testMode = true
        // Headless runs produce no input events, so idle detection would pause
        // immediately. Disable it — unless we're explicitly testing idle (--idletest).
        SessionEngine.shared.idleDetectionEnabled = CommandLine.arguments.contains("--idletest")
        print("[autotest] mode=\(Prefs.shared.mode.rawValue) length=\(Int(SessionEngine.shared.sessionLength))s breakInterval=\(Int(Prefs.shared.effectiveBreakInterval))s overlay=\(Prefs.shared.effectiveOverlaySeconds)s")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            SessionEngine.shared.start()
        }
        Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in
            Task { @MainActor in
                let engine = SessionEngine.shared
                let mode = Prefs.shared.mode
                let pr = engine.pauseReason.map { "\($0)" } ?? "-"
                print("[autotest] phase=\(engine.phase) pauseReason=\(pr) elapsed=\(Int(engine.elapsed)) untilBreak=\(Int(engine.untilNextBreak)) today[\(mode.rawValue)]=\(Int(engine.dayLog.todayTotal(for: mode)))s week=\(Int(engine.dayLog.total(for: mode, lastDays: 7)))s all=\(Int(engine.dayLog.allTimeTotal(for: mode)))s overlayVisible=\(OverlayController.shared.isVisible)")
            }
        }
    }
    #endif

    func applicationWillTerminate(_ notification: Notification) {
        SessionEngine.shared.flush()
    }
}

/// The menu bar item: the cute eye (pre-rendered to an image — a live Canvas is
/// unreliable as a MenuBarExtra label), plus live remaining time while running.
struct MenuBarLabel: View {
    var body: some View {
        let engine = SessionEngine.shared
        let prefs = Prefs.shared
        HStack(spacing: 4) {
            Image(nsImage: MenuBarEye.image(phase: engine.phase, mode: prefs.mode))
            if engine.phase != .idle, prefs.showTimeInMenuBar {
                Text(TimeFmt.clock(engine.remaining))
                    .monospacedDigit()
            }
        }
    }
}
