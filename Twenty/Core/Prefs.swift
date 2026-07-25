import Foundation
import Observation

/// User preferences, persisted to UserDefaults.
@MainActor
@Observable
final class Prefs {
    static let shared = Prefs()

    /// The currently selected activity mode.
    var mode: Mode { didSet { d.set(mode.rawValue, forKey: "mode") } }

    var breakIntervalMinutes: Int { didSet { d.set(breakIntervalMinutes, forKey: "breakIntervalMinutes") } }
    var overlaySeconds: Int { didSet { d.set(overlaySeconds, forKey: "overlaySeconds") } }
    var autoShowOverlay: Bool { didSet { d.set(autoShowOverlay, forKey: "autoShowOverlay") } }
    var playSound: Bool { didSet { d.set(playSound, forKey: "playSound") } }
    var showTimeInMenuBar: Bool { didSet { d.set(showTimeInMenuBar, forKey: "showTimeInMenuBar") } }

    // Each mode remembers its own session length.
    private var workSessionLengthMinutes: Int { didSet { d.set(workSessionLengthMinutes, forKey: "workSessionLengthMinutes") } }
    private var relaxSessionLengthMinutes: Int { didSet { d.set(relaxSessionLengthMinutes, forKey: "relaxSessionLengthMinutes") } }

    /// Session length for the current mode. Reading/writing follows `mode`.
    var sessionLengthMinutes: Int {
        get { mode == .work ? workSessionLengthMinutes : relaxSessionLengthMinutes }
        set {
            if mode == .work { workSessionLengthMinutes = newValue }
            else { relaxSessionLengthMinutes = newValue }
        }
    }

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
        // Migrate the pre-modes single length into the Work bucket.
        if d.object(forKey: "workSessionLengthMinutes") == nil,
           let legacy = d.object(forKey: "sessionLengthMinutes") as? Int {
            d.set(legacy, forKey: "workSessionLengthMinutes")
        }
        d.register(defaults: [
            "mode": Mode.work.rawValue,
            "breakIntervalMinutes": 20,
            "overlaySeconds": 20,
            "autoShowOverlay": true,
            "playSound": true,
            "showTimeInMenuBar": true,
            "workSessionLengthMinutes": 60,
            "relaxSessionLengthMinutes": 60,
        ])
        mode = Mode(rawValue: d.string(forKey: "mode") ?? Mode.work.rawValue) ?? .work
        breakIntervalMinutes = d.integer(forKey: "breakIntervalMinutes")
        overlaySeconds = d.integer(forKey: "overlaySeconds")
        autoShowOverlay = d.bool(forKey: "autoShowOverlay")
        playSound = d.bool(forKey: "playSound")
        showTimeInMenuBar = d.bool(forKey: "showTimeInMenuBar")
        workSessionLengthMinutes = d.integer(forKey: "workSessionLengthMinutes")
        relaxSessionLengthMinutes = d.integer(forKey: "relaxSessionLengthMinutes")
    }
}
