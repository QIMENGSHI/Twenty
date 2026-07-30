import AppKit
import SwiftUI

/// Pre-renders the cute eye into an `NSImage` for use as a `MenuBarExtra` label.
/// A live `Canvas` view often renders blank in the menu bar; an `Image` never does.
/// Falls back to the SF Symbol "eye" if rendering ever fails, so the icon is always
/// visible and clickable.
@MainActor
enum MenuBarEye {
    private static var cache: [String: NSImage] = [:]

    static func image(phase: SessionEngine.Phase, mode: Mode) -> NSImage {
        let key = "\(phase)-\(mode.rawValue)"
        if let cached = cache[key] { return cached }

        let tint: Color = phase == .paused ? .orange : mode.accent
        let renderer = ImageRenderer(
            content: CuteEye(size: 16, tint: tint, filled: phase == .running, autoBlink: false)
                .frame(width: 18, height: 18)
        )
        renderer.scale = 2

        let image: NSImage
        if let rendered = renderer.nsImage, rendered.size.width > 0 {
            rendered.isTemplate = false
            image = rendered
        } else {
            image = NSImage(systemSymbolName: phase == .running ? "eye.fill" : "eye",
                            accessibilityDescription: "Twenty") ?? NSImage()
        }
        cache[key] = image
        return image
    }
}

/// A cute, blinking eye — almond lid, glossy pupil with two sparkle glints, and
/// three lashes. Ported from the picked design (eye "B", squish blink). The pupil
/// can follow the cursor via `pupilOffset` (normalized -1...1).
///
/// Geometry is authored in a 100×100 space and scaled to `size`.
struct CuteEye: View {
    var size: CGFloat
    var tint: Color
    var filled: Bool = false
    var autoBlink: Bool = true
    var blinkPeriod: Double = 2.6
    /// Normalized pupil position, -1...1 on each axis. Animate it to make the eye look around.
    var pupilOffset: CGSize = .zero

    @State private var openY: CGFloat = 1        // 1 = open, ~0 = closed (mid-blink)
    @State private var blinkTimer: Timer?

    var body: some View {
        Canvas { ctx, sz in
            let k = min(sz.width, sz.height) / 100
            func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * k, y: y * k) }

            // Almond lid.
            var eye = Path()
            eye.move(to: P(5, 56))
            eye.addQuadCurve(to: P(95, 56), control: P(50, 26))
            eye.addQuadCurve(to: P(5, 56), control: P(50, 86))
            eye.closeSubpath()

            if filled { ctx.fill(eye, with: .color(tint.opacity(0.16))) }

            // Pupil + glints, clipped inside the lid so following never spills out.
            let px = 50 + pupilOffset.width * 13
            let py = 56 + pupilOffset.height * 7
            ctx.drawLayer { layer in
                layer.clip(to: eye)
                func disc(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ shading: GraphicsContext.Shading) {
                    layer.fill(Path(ellipseIn: CGRect(x: (cx - r) * k, y: (cy - r) * k,
                                                      width: 2 * r * k, height: 2 * r * k)),
                               with: shading)
                }
                disc(px, py, 19, .color(tint))                       // pupil
                disc(px - 7, py - 7, 7, .color(.white))              // big glint
                disc(px + 7, py + 7, 3.2, .color(.white.opacity(0.9))) // small glint
            }

            // Lid outline.
            ctx.stroke(eye, with: .color(tint), style: StrokeStyle(lineWidth: 6 * k, lineJoin: .round))

            // Three lashes.
            var lashes = Path()
            lashes.move(to: P(27, 33)); lashes.addLine(to: P(20, 21))
            lashes.move(to: P(50, 28)); lashes.addLine(to: P(50, 13))
            lashes.move(to: P(73, 33)); lashes.addLine(to: P(80, 21))
            ctx.stroke(lashes, with: .color(tint), style: StrokeStyle(lineWidth: 5 * k, lineCap: .round))
        }
        .frame(width: size, height: size)
        // Squish: collapse vertically, stretch slightly wide, then spring back open.
        .scaleEffect(x: 1 + (1 - openY) * 0.14, y: openY, anchor: UnitPoint(x: 0.5, y: 0.56))
        .onAppear { if autoBlink { startLoop() } }
        .onDisappear { blinkTimer?.invalidate(); blinkTimer = nil }
    }

    func blinkOnce() {
        withAnimation(.easeIn(duration: 0.08)) { openY = 0.06 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.5)) { openY = 1 }
        }
    }

    private func startLoop() {
        blinkTimer?.invalidate()
        // A little jitter so repeated eyes don't blink in lockstep.
        let period = blinkPeriod + Double.random(in: -0.4...0.4)
        let t = Timer(timeInterval: period, repeats: true) { _ in
            Task { @MainActor in blinkOnce() }
        }
        t.tolerance = 0.3
        RunLoop.main.add(t, forMode: .common)
        blinkTimer = t
    }
}
