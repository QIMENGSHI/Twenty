import AppKit
import Foundation
import UserNotifications

/// Posts eye-break and session-complete notifications, and routes
/// notification clicks to the break overlay.
@MainActor
final class ReminderCenter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ReminderCenter()

    private(set) var isAuthorized = false

    static let eyeBreakCategory = "EYE_BREAK"

    /// Called once at launch: registers the delegate + categories.
    func bootstrap() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let takeBreak = UNNotificationAction(
            identifier: "SHOW_BREAK",
            title: "Take the 20-second break",
            options: [.foreground]
        )
        let category = UNNotificationCategory(
            identifier: Self.eyeBreakCategory,
            actions: [takeBreak],
            intentIdentifiers: [],
            options: []
        )
        center.setNotificationCategories([category])
        refreshAuthorization()
    }

    func ensureAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            Task { @MainActor in ReminderCenter.shared.isAuthorized = granted }
        }
    }

    func refreshAuthorization() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            Task { @MainActor in
                ReminderCenter.shared.isAuthorized = settings.authorizationStatus == .authorized
            }
        }
    }

    func postEyeBreak() {
        guard isAuthorized else { return }
        let content = UNMutableNotificationContent()
        content.title = "Eye break 👀"
        content.body = "Look at something 20 feet away for 20 seconds."
        content.categoryIdentifier = Self.eyeBreakCategory
        if Prefs.shared.playSound { content.sound = .default }
        let request = UNNotificationRequest(
            identifier: "eyebreak-\(Date().timeIntervalSince1970)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    func postSessionComplete(worked: TimeInterval, mode: Mode, todayTotal: TimeInterval) {
        guard isAuthorized else { return }
        let content = UNMutableNotificationContent()
        content.title = "Session complete 🎉"
        content.body = "You \(mode.completedVerb) \(TimeFmt.compact(worked)). Today's \(mode.title.lowercased()) total: \(TimeFmt.compact(todayTotal))."
        if Prefs.shared.playSound { content.sound = .default }
        let request = UNNotificationRequest(
            identifier: "complete-\(Date().timeIntervalSince1970)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: UNUserNotificationCenterDelegate

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let category = response.notification.request.content.categoryIdentifier
        Task { @MainActor in
            if category == Self.eyeBreakCategory {
                OverlayController.shared.show()
            }
            completionHandler()
        }
    }
}
