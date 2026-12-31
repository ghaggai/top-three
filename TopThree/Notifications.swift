import Foundation
import UserNotifications

@MainActor
final class Notifications: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Notifications()
    private static let focusID = "focus"
    private let center = UNUserNotificationCenter.current()
    private var pendingSync: Task<Void, Never>?

    func activate() {
        center.delegate = self
        Task { _ = try? await center.requestAuthorization(options: [.alert, .sound]) }
    }

    func isDenied() async -> Bool {
        await center.notificationSettings().authorizationStatus == .denied
    }

    /// Replaces every planned reminder with what the library now says.
    func sync(_ library: Library) {
        let previous = pendingSync
        pendingSync = Task {
            await previous?.value
            let old = await center.pendingNotificationRequests()
                .map(\.identifier)
                .filter { $0 != Self.focusID }
            center.removePendingNotificationRequests(withIdentifiers: old)

            if library.settings.morningEnabled {
                var time = DateComponents()
                time.hour = library.settings.morningMinutes / 60
                time.minute = library.settings.morningMinutes % 60
                await add("morning", "Plan your three", "Pick the three things that matter today.",
                          UNCalendarNotificationTrigger(dateMatching: time, repeats: true))
            }
            for habit in library.habits {
                guard let reminder = habit.reminder else { continue }
                let time = Calendar.current.dateComponents([.hour, .minute], from: reminder)
                await add("habit-\(habit.id)", habit.title, "Keep your streak going.",
                          UNCalendarNotificationTrigger(dateMatching: time, repeats: true))
            }
            // The system keeps a limited number of pending requests, so take the soonest.
            let upcoming = library.tasks
                .filter { !$0.isDone && ($0.reminder ?? .distantPast) > .now }
                .sorted { $0.reminder! < $1.reminder! }
                .prefix(40)
            for task in upcoming {
                let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: task.reminder!)
                await add("task-\(task.id)", task.title, "Start with just five minutes.",
                          UNCalendarNotificationTrigger(dateMatching: time, repeats: false))
            }
        }
    }

    func scheduleFocusEnd(after seconds: TimeInterval) {
        Task {
            await add(Self.focusID, "Time is up", "You started, and that was the hard part.",
                      UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false))
        }
    }

    func cancelFocusEnd() {
        center.removePendingNotificationRequests(withIdentifiers: [Self.focusID])
    }

    private func add(_ id: String, _ title: String, _ body: String, _ trigger: UNNotificationTrigger) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }
}
