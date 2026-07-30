import AppKit
import Observation
import SwiftUI

/// Full-screen translucent break overlay: covers every screen, counts down,
/// fades in/out, dismissible with Esc or a click.
@MainActor
final class OverlayController {
    static let shared = OverlayController()

    @Observable
    final class Model {
        var secondsLeft = 20
        var total = 20
    }

    let model = Model()

    var isVisible: Bool { !panels.isEmpty }

    private var panels: [OverlayPanel] = []
    private var countdown: Timer?
    private var escMonitor: Any?

    func show() {
        guard panels.isEmpty else { return }

        let duration = max(5, Prefs.shared.effectiveOverlaySeconds)
        model.total = duration
        model.secondsLeft = duration

        for screen in NSScreen.screens {
            let panel = OverlayPanel(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            panel.level = .screenSaver
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = false
            panel.isFloatingPanel = true
            panel.hidesOnDeactivate = false
            panel.isReleasedWhenClosed = false
            panel.contentView = NSHostingView(
                rootView: OverlayView(model: model) { [weak self] in self?.dismiss() }
            )
            panel.setFrame(screen.frame, display: true)
            panel.alphaValue = 0
            panel.orderFrontRegardless()
            panels.append(panel)
        }

        NSApp.activate(ignoringOtherApps: true)
        panels.first?.makeKey()

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.5
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panels.forEach { $0.animator().alphaValue = 1 }
        }

        escMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 { // Esc
                self?.dismiss()
                return nil
            }
            return event
        }

        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        countdown = timer
    }

    private func tick() {
        model.secondsLeft -= 1
        if model.secondsLeft <= 0 {
            if Prefs.shared.playSound { NSSound(named: "Glass")?.play() }
            dismiss()
        }
    }

    func dismiss() {
        guard !panels.isEmpty else { return }
        countdown?.invalidate()
        countdown = nil
        if let escMonitor {
            NSEvent.removeMonitor(escMonitor)
            self.escMonitor = nil
        }
        let closing = panels
        panels = []
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.35
            ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
            closing.forEach { $0.animator().alphaValue = 0 }
        }, completionHandler: {
            Task { @MainActor in
                closing.forEach { $0.orderOut(nil) }
            }
        })
    }
}

/// Borderless panel that can still become key so Esc reaches us.
final class OverlayPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

/// The overlay content: a calm blurred backdrop, breathing eye glyph,
/// and a countdown ring.
struct OverlayView: View {
    var model: OverlayController.Model
    var dismiss: () -> Void

    @State private var ringProgress: Double = 1
    @State private var pupil: CGSize = .zero
    @State private var eyeCenter: CGPoint = .zero

    private let colors = Prefs.shared.mode.ringColors
    private let accent = Prefs.shared.mode.accent

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.thinMaterial)

            VStack(spacing: 26) {
                CuteEye(size: 76, tint: accent, pupilOffset: pupil)
                    .background(GeometryReader { g in
                        Color.clear
                            .onAppear { eyeCenter = center(g) }
                            .onChange(of: g.frame(in: .named("overlay"))) { eyeCenter = center(g) }
                    })

                VStack(spacing: 8) {
                    Text("Look at something far away")
                        .font(.system(size: 32, weight: .semibold, design: .rounded))
                    Text("20 feet or more — let your eyes relax")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }

                ZStack {
                    Circle()
                        .stroke(.primary.opacity(0.1), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: max(0.0001, ringProgress))
                        .stroke(
                            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                    Text("\(max(0, model.secondsLeft))")
                        .font(.system(size: 42, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.snappy, value: model.secondsLeft)
                }
                .frame(width: 118, height: 118)
                .padding(.top, 6)

                Text("press esc or click to skip")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
            }
        }
        .coordinateSpace(name: "overlay")
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onContinuousHover(coordinateSpace: .named("overlay")) { phase in
            if case .active(let p) = phase { updatePupil(to: p) }
        }
        .onTapGesture { dismiss() }
        .onAppear {
            ringProgress = 1
            withAnimation(.linear(duration: Double(model.total))) {
                ringProgress = 0
            }
        }
    }

    private func center(_ g: GeometryProxy) -> CGPoint {
        let f = g.frame(in: .named("overlay"))
        return CGPoint(x: f.midX, y: f.midY)
    }

    /// Move the pupil toward the cursor, clamped so it stays inside the eye.
    private func updatePupil(to p: CGPoint) {
        guard eyeCenter != .zero else { return }
        let nx = max(-1, min(1, (p.x - eyeCenter.x) / 280))
        let ny = max(-1, min(1, (p.y - eyeCenter.y) / 220))
        withAnimation(.spring(response: 0.28, dampingFraction: 0.7)) {
            pupil = CGSize(width: nx, height: ny)
        }
    }
}
