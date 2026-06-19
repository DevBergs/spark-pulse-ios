import AppIntents
import ActivityKit
import Foundation
import WidgetKit

// MARK: — FocusLockAttributes (widget extension kopija)
// Identiski PomodoroBlockerApp.swift — abās target kompilācijās

struct FocusLockAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var timeRemaining: Int
        var totalDuration: Int
        var sessionType: String
        var isRunning: Bool
        var sessionCount: Int
        var profileName: String?
        var timerEndDate: Date?

        var progress: Double {
            guard totalDuration > 0 else { return 0 }
            return 1.0 - Double(timeRemaining) / Double(totalDuration)
        }
        var timeString: String {
            String(format: "%02d:%02d", timeRemaining / 60, timeRemaining % 60)
        }
        var sessionLabel: String {
            switch sessionType {
            case "work": return "FOCUS"
            case "short_break": return "BREAK"
            case "long_break": return "REST"
            default: return "FOCUS"
            }
        }
    }
    var startedAt: Date
}

// MARK: — App Intents

private let appGroup = "group.lv.devberg.sparkpulse"
private let darwinCenter = CFNotificationCenterGetDarwinNotifyCenter()

// MARK: — Capture Idea (widget target kopija)

struct CaptureIdeaIntent: AppIntent {
    static var title: LocalizedStringResource = "Capture Idea"
    static var description = IntentDescription("Opens the app and starts recording an idea")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        UserDefaults(suiteName: appGroup)?.set(true, forKey: "captureIdea")
        return .result()
    }
}

struct StartFocusIntent: AppIntent {
    static var title: LocalizedStringResource = "Start focus session"
    static var description = IntentDescription("Starts a Pomodoro focus session")
    static var openAppWhenRun: Bool = true  // perform() izpildās main app (AppIntents.swift)

    func perform() async throws -> some IntentResult {
        print("[INTENT] StartFocusIntent FIRED")
        UserDefaults(suiteName: appGroup)?.set("start", forKey: "widgetAction")
        UserDefaults(suiteName: appGroup)?.set(Date(), forKey: "widgetActionDate")
        CFNotificationCenterPostNotification(
            darwinCenter,
            CFNotificationName("lv.devberg.focuslock.timerAction" as CFString),
            nil, nil, true
        )
        return .result()
    }
}

struct ResumeFocusIntent: AppIntent {
    static var title: LocalizedStringResource = "Resume focus session"
    static var description = IntentDescription("Resumes a paused Pomodoro session")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        UserDefaults(suiteName: appGroup)?.set("resume", forKey: "widgetAction")
        UserDefaults(suiteName: appGroup)?.set(Date(), forKey: "widgetActionDate")
        CFNotificationCenterPostNotification(
            darwinCenter,
            CFNotificationName("lv.devberg.focuslock.timerAction" as CFString),
            nil, nil, true
        )
        return .result()
    }
}

struct PauseResumeIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Pause / Resume"

    func perform() async throws -> some IntentResult {
        let defaults = UserDefaults(suiteName: appGroup)!
        let isRunning = defaults.bool(forKey: "timerIsRunning")
        let action = isRunning ? "pause" : "resume"
        defaults.set(action, forKey: "widgetAction")
        defaults.set(Date(), forKey: "widgetActionDate")
        CFNotificationCenterPostNotification(
            darwinCenter,
            CFNotificationName("lv.devberg.focuslock.timerAction" as CFString),
            nil, nil, true
        )
        return .result()
    }
}

struct EndSessionIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Beigt sesiju"

    func perform() async throws -> some IntentResult {
        let defaults = UserDefaults(suiteName: appGroup)!
        defaults.set("end", forKey: "widgetAction")
        defaults.set(Date(), forKey: "widgetActionDate")
        CFNotificationCenterPostNotification(
            darwinCenter,
            CFNotificationName("lv.devberg.focuslock.timerAction" as CFString),
            nil, nil, true
        )
        return .result()
    }
}

// MARK: — Dismiss Morning Card (background — no app open)
// Hides the morning spark card immediately and reloads widget.
// App opens separately via widgetURL on the card.

struct DismissMorningCardIntent: AppIntent {
    static var title: LocalizedStringResource = "Log morning check-in"
    static var openAppWhenRun: Bool = true   // opens app after dismissing card

    func perform() async throws -> some IntentResult {
        let d     = UserDefaults(suiteName: appGroup) ?? .standard
        let today = ISO8601DateFormatter().string(from: Calendar.current.startOfDay(for: Date()))
        d.set(today,             forKey: "widget_morning_dismissed_date")
        d.set("morning-checkin", forKey: "widgetAction")
        d.synchronize()
        WidgetCenter.shared.reloadTimelines(ofKind: "FocusLockHomeWidget")
        return .result()
    }
}

// MARK: — Add Water Glass (background, no app open)

struct AddWaterIntent: AppIntent {
    static var title: LocalizedStringResource = "Add water glass"
    static var description = IntentDescription("Logs one glass of water for today")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        let d     = UserDefaults(suiteName: appGroup) ?? .standard
        let today = ISO8601DateFormatter().string(from: Calendar.current.startOfDay(for: Date()))
        if d.string(forKey: "widget_water_date") != today {
            d.set(0,     forKey: "widget_water_glasses")
            d.set(today, forKey: "widget_water_date")
        }
        let current = d.integer(forKey: "widget_water_glasses")
        d.set(min(current + 1, 20), forKey: "widget_water_glasses")
        d.synchronize()
        WidgetCenter.shared.reloadTimelines(ofKind: "FocusLockHomeWidget")
        return .result()
    }
}
