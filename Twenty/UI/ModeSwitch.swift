import SwiftUI

/// A segmented pill that slides between Work and Relax with a springy,
/// color-changing thumb. Interactive only while idle so a running session's
/// time can't land in the wrong bucket.
struct ModeSwitch: View {
    var enabled: Bool

    @Namespace private var ns

    var body: some View {
        let prefs = Prefs.shared
        HStack(spacing: 4) {
            ForEach(Mode.allCases) { mode in
                segment(mode, selected: prefs.mode == mode, prefs: prefs)
            }
        }
        .padding(4)
        .background(.primary.opacity(0.06), in: Capsule())
        .opacity(enabled ? 1 : 0.5)
        .allowsHitTesting(enabled)
    }

    private func segment(_ mode: Mode, selected: Bool, prefs: Prefs) -> some View {
        Button {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
                prefs.mode = mode
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: mode.tabSymbol)
                    .font(.caption)
                Text(mode.title)
            }
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .foregroundStyle(selected ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
            .background {
                if selected {
                    Capsule()
                        .fill(LinearGradient(colors: mode.ringColors, startPoint: .leading, endPoint: .trailing))
                        .shadow(color: mode.accent.opacity(0.4), radius: 4, y: 1)
                        .matchedGeometryEffect(id: "thumb", in: ns)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
