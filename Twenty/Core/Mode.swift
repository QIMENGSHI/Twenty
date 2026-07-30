import SwiftUI

/// The two activity modes. Each carries its own theme, daily-total bucket,
/// and remembered session length. Eye-break reminders behave identically in
/// both — the whole point is eye care whether you're working or relaxing.
enum Mode: String, CaseIterable, Identifiable, Equatable {
    case work, relax

    var id: String { rawValue }

    var title: String {
        switch self {
        case .work: "Work"
        case .relax: "Relax"
        }
    }

    /// Small glyph shown inside the mode switch segments.
    var tabSymbol: String {
        switch self {
        case .work: "laptopcomputer"
        case .relax: "cup.and.saucer.fill"
        }
    }

    /// Verb used in the session-complete notification.
    var completedVerb: String {
        switch self {
        case .work: "worked"
        case .relax: "relaxed"
        }
    }

    var startLabel: String {
        switch self {
        case .work: "Start Session"
        case .relax: "Start Relaxing"
        }
    }

    /// Single tint color used for chips, header glyph, and small accents.
    var accent: Color {
        switch self {
        case .work: Color(red: 0.10, green: 0.62, blue: 0.55)
        case .relax: Color(red: 0.58, green: 0.46, blue: 0.92)
        }
    }

    /// Gradient used for the progress ring, primary buttons, and the switch thumb.
    var ringColors: [Color] {
        switch self {
        case .work: [Color(red: 0.188, green: 0.690, blue: 0.780),  // #30B0C7
                     Color(red: 0.0,   green: 0.780, blue: 0.745)]   // #00C7BE
        case .relax: [Color(red: 0.64, green: 0.51, blue: 0.96),
                      Color(red: 0.82, green: 0.73, blue: 0.99)]
        }
    }
}
