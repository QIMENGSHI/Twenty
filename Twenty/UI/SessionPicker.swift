import SwiftUI

/// Preset session-length chips plus a custom hours/minutes popover.
struct SessionPicker: View {
    private static let presets = [30, 60, 90, 120]

    @State private var showCustom = false

    var body: some View {
        let prefs = Prefs.shared
        HStack(spacing: 6) {
            ForEach(Self.presets, id: \.self) { minutes in
                chip(label(for: minutes), selected: prefs.sessionLengthMinutes == minutes) {
                    withAnimation(.snappy) { prefs.sessionLengthMinutes = minutes }
                }
            }
            chip("•••", selected: !Self.presets.contains(prefs.sessionLengthMinutes)) {
                showCustom = true
            }
            .popover(isPresented: $showCustom, arrowEdge: .bottom) {
                CustomLengthView()
                    .padding(14)
            }
        }
    }

    private func chip(_ text: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(.callout.weight(.medium))
                .monospacedDigit()
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    selected ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary.opacity(0.06)),
                    in: Capsule()
                )
                .foregroundStyle(selected ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
        }
        .buttonStyle(PressableButtonStyle())
    }

    private func label(for minutes: Int) -> String {
        if minutes < 60 { return "\(minutes)m" }
        if minutes % 60 == 0 { return "\(minutes / 60)h" }
        return String(format: "%.1fh", Double(minutes) / 60)
    }
}

private struct CustomLengthView: View {
    @State private var hours: Int
    @State private var minutes: Int

    init() {
        let total = Prefs.shared.sessionLengthMinutes
        _hours = State(initialValue: total / 60)
        _minutes = State(initialValue: total % 60)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Custom length")
                .font(.headline)
            Stepper(value: $hours, in: 0...12) {
                Text("\(hours) h")
                    .monospacedDigit()
                    .frame(width: 44, alignment: .leading)
            }
            Stepper(value: $minutes, in: 0...55, step: 5) {
                Text("\(minutes) m")
                    .monospacedDigit()
                    .frame(width: 44, alignment: .leading)
            }
            Text(TimeFmt.compact(TimeInterval(max(5, hours * 60 + minutes)) * 60))
                .font(.title3.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .center)
                .contentTransition(.numericText())
                .animation(.snappy, value: hours * 60 + minutes)
        }
        .onChange(of: hours) { apply() }
        .onChange(of: minutes) { apply() }
        .frame(width: 160)
    }

    private func apply() {
        Prefs.shared.sessionLengthMinutes = max(5, hours * 60 + minutes)
    }
}
