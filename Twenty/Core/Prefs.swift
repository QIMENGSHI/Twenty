import Foundation
import Observation

/// User preferences, persisted to UserDefaults.
@MainActor
@Observable
final class Prefs {
    static let shared = Prefs()

    var breakIntervalMinutes: Int { didSet { d.set(breakIntervalMinutes, forKey: "breakIntervalMinutes") } }
    var overlaySeconds: Int { didSet { d.set(overlaySeconds, forKey: "overlaySeconds") } }
    var autoShowOverlay: Bool { didSet { d.set(autoShowOverlay, forKey: "autoShowOverlay") } }
    var playSound: Bool { didSet { d.set(playSound, forKey: "playSound") } }
    var showTimeInMenuBar: Bool { didSet { d.set(showTimeInMenuBar, forKey: "showTimeInMenuBar") } }
    var sessionLengthMinutes: Int { didSet { d.set(sessionLengthMinutes, forKey: "sessionLengthMinutes") } }

    /// Not persisted. Shortens the reminder interval to 30 s and the overlay to 8 s
    /// so the whole flow can be tried without waiting 20 minutes.
    var testMode = false

    /// Effective interval between eye-break reminders.
    var effectiveBreakInterval: TimeInterval {
        testMode ? 30 : TimeInterval(breakIntervalMinutes) * 60
    }

    /// Effective duration of the break overlay countdown.
    var effectiveOverlaySeconds: Int {
        testMode ? 8 : overlaySeconds
    }

    @ObservationIgnored private let d = UserDefaults.standard

    private init() {
        d.register(defaults: [
            "breakIntervalMinutes": 20,
            "overlaySeconds": 20,
            "autoShowOverlay": true,
            "playSound": true,
            "showTimeInMenuBar": true,
            "sessionLengthMinutes": 60,
        ])
        breakIntervalMinutes = d.integer(forKey: "breakIntervalMinutes")
        overlaySeconds = d.integer(forKey: "overlaySeconds")
        autoShowOverlay = d.bool(forKey: "autoShowOverlay")
        playSound = d.bool(forKey: "playSound")
        showTimeInMenuBar = d.bool(forKey: "showTimeInMenuBar")
        sessionLengthMinutes = d.integer(forKey: "sessionLengthMinutes")
    }
}
