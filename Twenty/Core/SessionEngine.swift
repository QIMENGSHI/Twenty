import AppKit
import CoreGraphics
import Foundation
import Observation

/// The work-session state machine.
///
/// Elapsed time is computed from wall-clock dates rather than counted ticks, so it
/// stays correct across timer drift. System sleep pauses the session (and wake
/// resumes it); a gap-detection backstop keeps any missed sleep from being
/// counted as work.
@MainActor
@Observable
final class SessionEngine {
    static let shared = SessionEngine()

    enum Phase: Equatable {
        case idle, running, paused
    }

    /// Why a running session was paused. Drives whether it auto-resumes.
    enum PauseReason: Equatable {
        case manual, sleep, idle
    }

    private(set) var phase: Phase = .idle
    private(set) var elapsed: TimeInterval = 0
    private(set) var pauseReason: PauseReason?

    let dayLog = DayLogStore()

    /// Auto-pause the session after this many seconds with no keyboard/mouse input.
    static let idleThreshold: TimeInterval = 120

    /// Disabled by the headless autotest harness (which produces no input events).
    @ObservationIgnored var idleDetectionEnabled = true

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var idleTimer: Timer?
    @ObservationIgnored private var segmentStart: Date?
    @ObservationIgnored private var accumulated: TimeInterval = 0
    @ObservationIgnored private var lastTick = Date()
    @ObservationIgnored private var lastBreakMark: TimeInterval = 0

    /// The mode this session belongs to, captured at start (mode can't change
    /// mid-session, so all of its time lands in one bucket).
    @ObservationIgnored private(set) var sessionMode: Mode = .work

    // MARK: Derived state

    var sessionLength: TimeInterval { TimeInterval(Prefs.shared.sessionLengthMinutes) * 60 }
    var remaining: TimeInterval { max(0, sessionLength - elapsed) }
    var progress: Double { sessionLength > 0 ? min(1, elapsed / sessionLength) : 0 }

    var untilNextBreak: TimeInterval {
        max(0, Prefs.shared.effectiveBreakInterval - (elapsed - lastBreakMark))
    }
    var breakProgress: Double {
        let interval = Prefs.shared.effectiveBreakInterval
        guard interval > 0 else { return 0 }
        return min(1, (elapsed - lastBreakMark) / interval)
    }

    // MARK: Lifecycle

    private init() {
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.systemWillSleep() }
        }
        nc.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.systemDidWake() }
        }
    }

    func start() {
        guard phase == .idle else { return }
        sessionMode = Prefs.shared.mode
        elapsed = 0
        accumulated = 0
        lastBreakMark = 0
        segmentStart = Date()
        lastTick = Date()
        pauseReason = nil
        phase = .running
        startTimer()
        startIdleMonitor()
        ReminderCenter.shared.ensureAuthorization()
    }

    func pause(reason: PauseReason = .manual) {
        guard phase == .running else { return }
        tick()
        guard phase == .running else { return } // tick may have completed the session
        accumulated = elapsed
        segmentStart = nil
        pauseReason = reason
        phase = .paused
        stopTimer()
        dayLog.save()
    }

    func resume() {
        guard phase == .paused else { return }
        segmentStart = Date()
        lastTick = Date()
        pauseReason = nil
        phase = .running
        startTimer()
    }

    /// Manually end the session early. Time already worked stays in today's total.
    func stop() {
        guard phase != .idle else { return }
        if phase == .running { tick() }
        guard phase != .idle else { return }
        finishSession(completed: false)
    }

    /// Persist any pending state (called on app termination).
    func flush() {
        if phase == .running { tick() }
        dayLog.save()
    }

    // MARK: Internals

    private func startTimer() {
        stopTimer()
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        t.tolerance = 0.1
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        guard phase == .running, let start = segmentStart else { return }
        let now = Date()

        // Backstop: if ticks stopped for a while (sleep we didn't catch, app
        // suspension), don't count the gap as work — slide the segment forward.
        let gap = now.timeIntervalSince(lastTick)
        if gap > 5 {
            segmentStart = start.addingTimeInterval(gap - 1)
        }
        lastTick = now

        let newElapsed = accumulated + now.timeIntervalSince(segmentStart ?? now)
        dayLog.add(newElapsed - elapsed, mode: sessionMode, at: now)
        elapsed = newElapsed

        if elapsed >= sessionLength {
            finishSession(completed: true)
            return
        }

        let interval = Prefs.shared.effectiveBreakInterval
        // Skip a reminder that would land right at the end of the session.
        if elapsed - lastBreakMark >= interval, remaining > min(60, interval / 4) {
            lastBreakMark = elapsed
            fireEyeBreak()
        }
    }

    private func finishSession(completed: Bool) {
        stopTimer()
        stopIdleMonitor()
        let worked = elapsed
        phase = .idle
        elapsed = 0
        accumulated = 0
        segmentStart = nil
        lastBreakMark = 0
        pauseReason = nil
        dayLog.save()
        if completed {
            ReminderCenter.shared.postSessionComplete(worked: worked, mode: sessionMode, todayTotal: dayLog.todayTotal(for: sessionMode))
            if Prefs.shared.playSound { NSSound(named: "Glass")?.play() }
        }
    }

    private func fireEyeBreak() {
        ReminderCenter.shared.postEyeBreak()
        // Show the overlay directly when configured to — or when notifications
        // were denied, so the reminder is never silently lost.
        if Prefs.shared.autoShowOverlay || !ReminderCenter.shared.isAuthorized {
            OverlayController.shared.show()
        }
    }

    private func systemWillSleep() {
        if phase == .running { pause(reason: .sleep) }
    }

    private func systemDidWake() {
        if phase == .paused, pauseReason == .sleep { resume() }
    }

    // MARK: Idle detection

    /// A lightweight monitor that runs for the whole session (including while
    /// idle-paused, so it can auto-resume). Auto-pauses after `idleThreshold`
    /// seconds with no input, and resumes as soon as input returns.
    private func startIdleMonitor() {
        stopIdleMonitor()
        guard idleDetectionEnabled else { return }
        let t = Timer(timeInterval: 3, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.checkIdle() }
        }
        t.tolerance = 0.5
        RunLoop.main.add(t, forMode: .common)
        idleTimer = t
    }

    private func stopIdleMonitor() {
        idleTimer?.invalidate()
        idleTimer = nil
    }

    private func checkIdle() {
        // kCGAnyInputEventType — seconds since the last keyboard or mouse event.
        let idle = CGEventSource.secondsSinceLastEventType(.hidSystemState,
                                                           eventType: CGEventType(rawValue: ~0)!)
        let threshold = Prefs.shared.testMode ? 15 : Self.idleThreshold
        if phase == .running, idle >= threshold {
            pause(reason: .idle)
        } else if phase == .paused, pauseReason == .idle, idle < threshold {
            resume()
        }
    }
}
