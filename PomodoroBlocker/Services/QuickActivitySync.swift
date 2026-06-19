import Foundation
import WidgetKit

struct QuickActivitySync {
    private static let group = "group.lv.devberg.sparkpulse"

    static func save(title: String, icon: String, color: String, start: Date) {
        let d = UserDefaults(suiteName: group) ?? .standard
        d.set(title,  forKey: "qa_title")
        d.set(icon,   forKey: "qa_icon")
        d.set(color,  forKey: "qa_color")
        d.set(start.timeIntervalSinceReferenceDate, forKey: "qa_start")
        d.synchronize()
        WidgetCenter.shared.reloadTimelines(ofKind: "FocusLockHomeWidget")
    }

    static func clear() {
        let d = UserDefaults(suiteName: group) ?? .standard
        ["qa_title", "qa_icon", "qa_color", "qa_start"].forEach { d.removeObject(forKey: $0) }
        d.synchronize()
        WidgetCenter.shared.reloadAllTimelines()
    }
}
