import AppIntents
import Foundation

// AppIntents — main app targets
// openAppWhenRun = true → iOS izpilda perform() šeit (main app procesā)
// Widget extension arī definē šos intents — divi targeti, divi procesi, nav konflikta

private let appGroup = "group.lv.devberg.sparkpulse"
private let darwinCenter = CFNotificationCenterGetDarwinNotifyCenter()

// MARK: — Capture Idea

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
    static var title: LocalizedStringResource = "Start Spark Pulse session"
    static var description = IntentDescription("Starts a Spark Pulse session")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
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
    static var title: LocalizedStringResource = "Resume Spark Pulse session"
    static var description = IntentDescription("Resumes a paused Spark Pulse session")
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

// MARK: — Mark Block Done (widget / lock screen)
// Widget writes blockID + date to shared UserDefaults.
// Main app reads on foreground and marks the block as completed.

struct MarkBlockDoneIntent: AppIntent {
    static var title: LocalizedStringResource = "Mark block as done"
    static var description = IntentDescription("Marks the current focus block as completed")
    // openAppWhenRun = false so it works from lock screen without opening app
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Block ID")
    var blockIDString: String

    @Parameter(title: "Date")
    var dateString: String   // "yyyy-MM-dd"

    func perform() async throws -> some IntentResult {
        let ud = UserDefaults(suiteName: appGroup)
        ud?.set(blockIDString, forKey: "markDoneBlockID")
        ud?.set(dateString, forKey: "markDoneDate")
        ud?.set(Date(), forKey: "markDoneTimestamp")
        CFNotificationCenterPostNotification(
            darwinCenter,
            CFNotificationName("lv.devberg.focuslock.markDone" as CFString),
            nil, nil, true
        )
        return .result()
    }
}
