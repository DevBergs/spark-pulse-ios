import UserNotifications
import Foundation
import UIKit
import WidgetKit

final class NotificationService: NSObject, UNUserNotificationCenterDelegate {

    private static let appGroup = "group.lv.devberg.sparkpulse"

    override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    // Show notification sound even when app is in foreground
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.sound, .banner])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let info = response.notification.request.content.userInfo
        if let link = info["deep_link"] as? String, let url = URL(string: link) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                UIApplication.shared.open(url)
            }
        }
        completionHandler()
    }

    func requestPermission() async -> Bool {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        guard settings.authorizationStatus == .notDetermined else {
            return settings.authorizationStatus == .authorized
        }
        let granted = try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])
        return granted ?? false
    }

    // MARK: — Timer session end

    func scheduleSessionEnd(in seconds: Int, sessionType: SessionType, shortBreakDuration: Int) {
        guard seconds > 0 else { return }
        cancelTimerNotifications()

        let content = UNMutableNotificationContent()
        content.title = sessionType == .work ? "Session complete." : "Break's over."
        content.body  = sessionType == .work
            ? "Time for a \(shortBreakDuration)-minute break."
            : "Ready to start your next session?"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "focuslock.timer.end", content: content, trigger: trigger)
        )
    }

    func cancelPending() {
        cancelTimerNotifications()
    }

    private func cancelTimerNotifications() {
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            let ids = requests.map(\.identifier).filter { $0.hasPrefix("focuslock.timer.") }
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    // MARK: — Movement reminders (Quick Activity)

    func scheduleMovementReminders(activityTitle: String) {
        cancelMovementReminders()

        let center = UNUserNotificationCenter.current()

        let reminders: [(seconds: TimeInterval, body: String)] = [
            (90 * 60,  "90 min non-stop. Stretch your neck and shoulders — 2 minutes."),
            (120 * 60, "2 hours in. Stand up and walk around for 2 minutes."),
            (180 * 60, "3 hours non-stop. Step away now — cortisol is building."),
        ]

        for (i, r) in reminders.enumerated() {
            let content = UNMutableNotificationContent()
            content.title            = "\(activityTitle) — movement break"
            content.body             = r.body
            content.sound            = .default
            content.categoryIdentifier = "MOVEMENT_BREAK"
            content.userInfo         = ["deep_link": "focuslock://active-activity",
                                        "activity":  activityTitle]

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: r.seconds, repeats: false)
            center.add(UNNotificationRequest(
                identifier: "focuslock.movement.\(i)",
                content: content,
                trigger: trigger
            ))
        }
    }

    func cancelMovementReminders() {
        let ids = (0..<5).map { "focuslock.movement.\($0)" }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }

    // MARK: — Event reminders

    /// Schedule a reminder notification for an Event (uses event.notifyMins before startTime)
    func scheduleEventReminder(_ event: Event) {
        guard event.notifyMins > 0 else { return }
        let fireDate = event.startTime.addingTimeInterval(-Double(event.notifyMins) * 60)
        guard fireDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = event.title
        content.body  = "Starting in \(event.notifyMins) min"
        content.sound = .default
        content.categoryIdentifier = "REMINDER_INFO"

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "event.\(event.id.uuidString)", content: content, trigger: trigger)
        )
    }

    func cancelEventReminder(_ event: Event) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: ["event.\(event.id.uuidString)"]
        )
    }

    // MARK: — Categories

    func setupCategories() {
        let reminderCategory = UNNotificationCategory(
            identifier: "REMINDER_INFO",
            actions: [],
            intentIdentifiers: [],
            options: []
        )
        let moodReturnCategory = UNNotificationCategory(
            identifier: "MOOD_RETURN",
            actions: [],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )
        let movementAction = UNNotificationAction(
            identifier: "VIEW_ACTIVITY",
            title: "View Activity",
            options: .foreground
        )
        let movementCategory = UNNotificationCategory(
            identifier: "MOVEMENT_BREAK",
            actions: [movementAction],
            intentIdentifiers: [],
            options: []
        )
        UNUserNotificationCenter.current().setNotificationCategories([
            reminderCategory, moodReturnCategory, movementCategory
        ])
    }

    // MARK: — Mood return notification

    func scheduleMoodReturn(mood: String, appName: String, delay: TimeInterval = 20 * 60) {
        cancelMoodReturn()

        let messages: [String: (String, String)] = [
            "sad":          ("Hope the run helped. 🏃", "Your plan is still here when you're ready."),
            "stressed":     ("Feeling a bit calmer? 🍃", "Your tasks are waiting — start small."),
            "angry":        ("Energy spent well? 💪", "Come back and channel that focus."),
            "bored":        ("Good connection made? 💬", "Time to turn that energy into progress."),
            "overthinking": ("Mind a bit clearer? 🚶", "Walk done. Now let's do one thing."),
        ]
        let (title, body) = messages[mood] ?? ("Back to your plan?", "Your tasks are still waiting.")

        let content = UNMutableNotificationContent()
        content.title            = title
        content.body             = body
        content.sound            = .default
        content.categoryIdentifier = "MOOD_RETURN"
        content.userInfo         = ["mood_return": true]

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "focuslock.mood.return", content: content, trigger: trigger)
        )

        // Save state for "Welcome back" detection
        let defaults = UserDefaults.standard
        defaults.set(true,       forKey: "mood_return_pending")
        defaults.set(mood,       forKey: "mood_return_mood")
        defaults.set(appName,    forKey: "mood_return_app")
        defaults.set(Date(),     forKey: "mood_return_time")
    }

    func cancelMoodReturn() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: ["focuslock.mood.return"])
    }

    func clearMoodReturnState() {
        let d = UserDefaults.standard
        d.removeObject(forKey: "mood_return_pending")
        d.removeObject(forKey: "mood_return_mood")
        d.removeObject(forKey: "mood_return_app")
        d.removeObject(forKey: "mood_return_time")
    }

    // MARK: — Debug

    func triggerTestNotification() {
        #if DEBUG
        let content = UNMutableNotificationContent()
        content.title = "🧪 Test Notification"
        content.body  = "Notification works!"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "debug.test.\(UUID().uuidString)", content: content, trigger: trigger)
        )
        #endif
    }
}
