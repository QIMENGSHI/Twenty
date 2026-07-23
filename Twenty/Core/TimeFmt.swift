import Foundation

enum TimeFmt {
    /// "1:23:45" for hours, "23:45" otherwise.
    static func clock(_ t: TimeInterval) -> String {
        let s = max(0, Int(t.rounded()))
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec)
                     : String(format: "%02d:%02d", m, sec)
    }

    /// "3h 42m", "1h", "45m".
    static func compact(_ t: TimeInterval) -> String {
        let totalMinutes = max(0, Int(t.rounded())) / 60
        let h = totalMinutes / 60, m = totalMinutes % 60
        if h > 0 && m > 0 { return "\(h)h \(m)m" }
        if h > 0 { return "\(h)h" }
        if m > 0 { return "\(m)m" }
        return t >= 1 ? "<1m" : "0m"
    }
}
