import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @Bindable private var prefs = Prefs.shared
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginItemError: String?

    var body: some View {
        Form {
            Section("Eye-break reminders") {
                Stepper(value: $prefs.breakIntervalMinutes, in: 5...60, step: 5) {
                    HStack {
                        Text("Remind every")
                        Spacer()
                        Text("\(prefs.breakIntervalMinutes) min")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
                Toggle("Show break overlay automatically", isOn: $prefs.autoShowOverlay)
                Stepper(value: $prefs.overlaySeconds, in: 10...60, step: 5) {
                    HStack {
                        Text("Overlay countdown")
                        Spacer()
                        Text("\(prefs.overlaySeconds) s")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
                Toggle("Play sounds", isOn: $prefs.playSound)
            }

            Section("General") {
                Toggle("Show remaining time in menu bar", isOn: $prefs.showTimeInMenuBar)
                Toggle("Launch at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, enabled in
                        setLaunchAtLogin(enabled)
                    }
                if let loginItemError {
                    Text(loginItemError)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            #if DEBUG
            Section {
                Toggle("Test mode", isOn: $prefs.testMode)
            } header: {
                Text("Testing")
            } footer: {
                Text("Reminders every 30 seconds and an 8-second overlay, so you can try the flow without waiting. Turns off when the app quits.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            #endif
        }
        .formStyle(.grouped)
        .frame(width: 380)
        .fixedSize()
        .onAppear {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            loginItemError = nil
        } catch {
            loginItemError = "Couldn't update login item: \(error.localizedDescription)"
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}
