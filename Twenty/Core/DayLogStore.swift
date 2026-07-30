import Foundation
import Observation

/// Persists worked seconds per calendar day and per mode as JSON in
/// Application Support. The daily total "resets" naturally at midnight
/// because each day has its own key.
@MainActor
@Observable
final class DayLogStore {
    // date-key -> mode.rawValue -> seconds
    private(set) var days: [String: [String: TimeInterval]] = [:]

    @ObservationIgnored private var lastSave = Date.distantPast
    @ObservationIgnored private let url: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("Twenty", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("daylog.json")
    }()

    init() {
        guard let data = try? Data(contentsOf: url) else { return }
        if let decoded = try? JSONDecoder().decode([String: [String: TimeInterval]].self, from: data) {
            days = decoded
        } else if let legacy = try? JSONDecoder().decode([String: TimeInterval].self, from: data) {
            // Pre-modes format: a flat date -> seconds map was all Work time.
            days = legacy.mapValues { [Mode.work.rawValue: $0] }
        }
    }

    func todayTotal(for mode: Mode) -> TimeInterval {
        total(for: mode, on: Date())
    }

    func total(for mode: Mode, on date: Date) -> TimeInterval {
        days[Self.key(for: date)]?[mode.rawValue] ?? 0
    }

    /// Sum for a mode over the last `n` days (including today).
    func total(for mode: Mode, lastDays n: Int) -> TimeInterval {
        let cal = Calendar.current
        return (0..<n).reduce(0) { sum, offset in
            guard let d = cal.date(byAdding: .day, value: -offset, to: Date()) else { return sum }
            return sum + total(for: mode, on: d)
        }
    }

    /// All-time total for a mode across every recorded day.
    func allTimeTotal(for mode: Mode) -> TimeInterval {
        days.values.reduce(0) { $0 + ($1[mode.rawValue] ?? 0) }
    }

    /// Per-day work/relax totals for the last `n` days, oldest first.
    func dailyBreakdown(lastDays n: Int) -> [(date: Date, work: TimeInterval, relax: TimeInterval)] {
        let cal = Calendar.current
        return (0..<n).reversed().compactMap { offset in
            guard let d = cal.date(byAdding: .day, value: -offset, to: Date()) else { return nil }
            return (d, total(for: .work, on: d), total(for: .relax, on: d))
        }
    }

    func add(_ seconds: TimeInterval, mode: Mode, at date: Date = Date()) {
        guard seconds > 0 else { return }
        days[Self.key(for: date), default: [:]][mode.rawValue, default: 0] += seconds
        if Date().timeIntervalSince(lastSave) > 10 { save() }
    }

    func save() {
        lastSave = Date()
        if let data = try? JSONEncoder().encode(days) {
            try? data.write(to: url, options: .atomic)
        }
    }

    static func key(for date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}
