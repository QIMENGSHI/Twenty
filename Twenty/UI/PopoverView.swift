import SwiftUI

/// The main menu bar popover.
struct PopoverView: View {
    @Environment(\.openSettings) private var openSettings
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let engine = SessionEngine.shared
        let prefs = Prefs.shared

        VStack(spacing: 14) {
            header

            ModeSwitch(enabled: engine.phase == .idle)

            ringSection(engine)
                .padding(.top, 2)

            if engine.phase != .idle {
                breakChip(engine)
                    .transition(.scale(scale: 0.85).combined(with: .opacity))
            }

            todayCard(engine)

            controls(engine)
        }
        .padding(16)
        .frame(width: 300)
        .tint(prefs.mode.accent)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: engine.phase)
        .animation(.smooth(duration: 0.45), value: prefs.mode)
    }

    // MARK: Header

    private var header: some View {
        HStack {
            HStack(spacing: 6) {
                CuteEye(size: 17, tint: Prefs.shared.mode.accent)
                Text("Twenty")
                    .font(.headline)
            }
            Spacer()
            Menu {
                Button("Settings…") {
                    openSettings()
                    NSApp.activate(ignoringOtherApps: true)
                }
                Divider()
                Button("Quit Twenty") { NSApp.terminate(nil) }
            } label: {
                Image(systemName: "gearshape")
                    .foregroundStyle(.secondary)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        }
    }

    // MARK: Ring

    private func ringSection(_ engine: SessionEngine) -> some View {
        ZStack {
            ProgressRing(progress: engine.phase == .idle ? 1 : engine.progress, colors: Prefs.shared.mode.ringColors)
                .frame(width: 180, height: 180)
                .animation(.linear(duration: 1), value: engine.progress)
                .opacity(engine.phase == .paused ? 0.5 : 1)

            if engine.phase != .idle {
                ProgressRing(progress: engine.breakProgress, lineWidth: 6, colors: [.orange, .yellow])
                    .frame(width: 142, height: 142)
                    .animation(.linear(duration: 1), value: engine.breakProgress)
                    .opacity(engine.phase == .paused ? 0.5 : 1)
                    .transition(.scale(scale: 0.8).combined(with: .opacity))
            }

            centerLabel(engine)
        }
        .frame(width: 190, height: 190)
    }

    @ViewBuilder
    private func centerLabel(_ engine: SessionEngine) -> some View {
        VStack(spacing: 2) {
            switch engine.phase {
            case .idle:
                Text(TimeFmt.compact(engine.sessionLength))
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                    .contentTransition(.numericText())
                    .animation(.snappy, value: Prefs.shared.sessionLengthMinutes)
                Text("session length")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            case .running, .paused:
                Text(TimeFmt.clock(engine.remaining))
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.linear(duration: 0.3), value: Int(engine.remaining))
                Text(pausedSubtitle(engine))
                    .font(.caption)
                    .foregroundStyle(engine.phase == .paused ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
            }
        }
    }

    private func pausedSubtitle(_ engine: SessionEngine) -> String {
        guard engine.phase == .paused else { return "remaining" }
        switch engine.pauseReason {
        case .idle: return "paused · away"
        case .sleep: return "paused · asleep"
        default: return "paused"
        }
    }

    // MARK: Break chip

    private func breakChip(_ engine: SessionEngine) -> some View {
        HStack(spacing: 6) {
            CuteEye(size: 15, tint: .orange)
            if engine.phase == .paused {
                Text("Eye-break timer paused")
            } else {
                Text("Next eye break in \(TimeFmt.clock(engine.untilNextBreak))")
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.linear(duration: 0.3), value: Int(engine.untilNextBreak))
            }
        }
        .font(.callout)
        .foregroundStyle(.orange)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.orange.opacity(0.12), in: Capsule())
    }

    // MARK: Today total

    private func todayCard(_ engine: SessionEngine) -> some View {
        Button {
            openDashboard()
        } label: {
            HStack(spacing: 8) {
                Label("Today", systemImage: "clock")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(TimeFmt.compact(engine.dayLog.todayTotal(for: Prefs.shared.mode)))
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.snappy, value: Int(engine.dayLog.todayTotal(for: Prefs.shared.mode) / 60))
                Image(systemName: "chart.bar.fill")
                    .font(.caption)
                    .foregroundStyle(.tint)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(PressableButtonStyle())
        .help("Open dashboard")
    }

    private func openDashboard() {
        NSApp.setActivationPolicy(.regular)
        openWindow(id: "dashboard")
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: Controls

    @ViewBuilder
    private func controls(_ engine: SessionEngine) -> some View {
        switch engine.phase {
        case .idle:
            VStack(spacing: 12) {
                SessionPicker()
                Button {
                    engine.start()
                } label: {
                    Label(Prefs.shared.mode.startLabel, systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            LinearGradient(colors: Prefs.shared.mode.ringColors, startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: Capsule()
                        )
                        .foregroundStyle(.white)
                }
                .buttonStyle(PressableButtonStyle())
            }
            .transition(.opacity)
        case .running:
            HStack(spacing: 10) {
                capsuleButton("Pause", systemImage: "pause.fill", tint: .primary) {
                    engine.pause()
                }
                capsuleButton("End", systemImage: "stop.fill", tint: .red) {
                    engine.stop()
                }
            }
            .transition(.opacity)
        case .paused:
            HStack(spacing: 10) {
                capsuleButton("Resume", systemImage: "play.fill", tint: .teal, prominent: true) {
                    engine.resume()
                }
                capsuleButton("End", systemImage: "stop.fill", tint: .red) {
                    engine.stop()
                }
            }
            .transition(.opacity)
        }
    }

    private func capsuleButton(
        _ title: String,
        systemImage: String,
        tint: Color,
        prominent: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    prominent
                        ? AnyShapeStyle(LinearGradient(colors: Prefs.shared.mode.ringColors, startPoint: .topLeading, endPoint: .bottomTrailing))
                        : AnyShapeStyle(tint.opacity(0.12)),
                    in: Capsule()
                )
                .foregroundStyle(prominent ? .white : tint)
        }
        .buttonStyle(PressableButtonStyle())
    }
}

/// Springy press-down scale for custom capsule buttons.
struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
