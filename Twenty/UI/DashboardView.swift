import Charts
import SwiftUI

/// A window showing total working / relaxing screen time: today, this week,
/// all-time, and a 7-day breakdown chart. Follows the popover's card style.
struct DashboardView: View {
    private let dayLog = SessionEngine.shared.dayLog

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                HStack(spacing: 14) {
                    StatCard(title: "Today",
                             work: dayLog.todayTotal(for: .work),
                             relax: dayLog.todayTotal(for: .relax))
                    StatCard(title: "This Week",
                             work: dayLog.total(for: .work, lastDays: 7),
                             relax: dayLog.total(for: .relax, lastDays: 7))
                    StatCard(title: "All Time",
                             work: dayLog.allTimeTotal(for: .work),
                             relax: dayLog.allTimeTotal(for: .relax))
                }

                chartCard
            }
            .padding(22)
        }
        .frame(minWidth: 620, minHeight: 540)
        .background(WindowBackground())
        .onDisappear {
            // Return to menu-bar-only once the dashboard closes.
            NSApp.setActivationPolicy(.accessory)
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "chart.bar.xaxis")
                .font(.title2)
                .foregroundStyle(
                    LinearGradient(colors: Mode.work.ringColors + Mode.relax.ringColors,
                                   startPoint: .leading, endPoint: .trailing)
                )
            VStack(alignment: .leading, spacing: 1) {
                Text("Dashboard")
                    .font(.system(.title, design: .rounded, weight: .bold))
                Text("Your screen time, working and relaxing")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }

    private var chartCard: some View {
        let rows = dayLog.dailyBreakdown(lastDays: 7)
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Last 7 days")
                    .font(.headline)
                Spacer()
                LegendDot(color: Mode.work.accent, label: "Work")
                LegendDot(color: Mode.relax.accent, label: "Relax")
            }

            if rows.allSatisfy({ $0.work == 0 && $0.relax == 0 }) {
                emptyState
            } else {
                Chart {
                    ForEach(rows, id: \.date) { row in
                        BarMark(
                            x: .value("Day", row.date, unit: .day),
                            y: .value("Hours", row.work / 3600)
                        )
                        .foregroundStyle(by: .value("Mode", "Work"))
                        .cornerRadius(4)

                        BarMark(
                            x: .value("Day", row.date, unit: .day),
                            y: .value("Hours", row.relax / 3600)
                        )
                        .foregroundStyle(by: .value("Mode", "Relax"))
                        .cornerRadius(4)
                    }
                }
                .chartForegroundStyleScale([
                    "Work": Mode.work.accent,
                    "Relax": Mode.relax.accent,
                ])
                .chartLegend(.hidden)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day)) { value in
                        AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                        AxisGridLine()
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine()
                        AxisValueLabel()
                    }
                }
                .chartYAxisLabel("hours")
                .frame(height: 240)
            }
        }
        .padding(18)
        .background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "hourglass")
                .font(.largeTitle)
                .foregroundStyle(.tertiary)
            Text("No sessions yet this week")
                .foregroundStyle(.secondary)
            Text("Start a session from the menu bar to see it here.")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 240)
    }
}

/// A summary card: combined total on top, work and relax broken out below.
private struct StatCard: View {
    let title: String
    let work: TimeInterval
    let relax: TimeInterval

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Text(TimeFmt.compact(work + relax))
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())

            VStack(spacing: 6) {
                breakdownRow(color: Mode.work.accent, label: "Work", value: work)
                breakdownRow(color: Mode.relax.accent, label: "Relax", value: relax)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func breakdownRow(color: Color, label: String, value: TimeInterval) -> some View {
        HStack(spacing: 7) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(TimeFmt.compact(value))
                .font(.subheadline.weight(.medium))
                .monospacedDigit()
        }
    }
}

private struct LegendDot: View {
    let color: Color
    let label: String
    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// Subtle vibrancy backdrop matching the popover materials.
private struct WindowBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .underWindowBackground
        v.blendingMode = .behindWindow
        v.state = .active
        return v
    }
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
