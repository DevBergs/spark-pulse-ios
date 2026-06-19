import Foundation
import WidgetKit

// MARK: — EventWidgetSync
// Writes current and next Event to App Group UserDefaults so the widget can read them.
// Call sync(events:) whenever the event list may have changed.

struct EventWidgetSync {
    static let appGroup = "group.lv.devberg.sparkpulse"

    static func sync(events: [Event]) {
        let defaults = UserDefaults(suiteName: appGroup) ?? .standard
        let now = Date()
        let cal = Calendar.current

        // ── NOW: event active right now ──────────────────────────────
        let nowEvent = events.filter { e in
            guard e.isActive(on: now) else { return false }
            let s = e.startTimeOn(now)
            let e2 = e.endTimeOn(now) ?? s.addingTimeInterval(60)
            return s <= now && now < e2
        }
        .sorted { $0.startTimeOn(now) < $1.startTimeOn(now) }
        .first

        // ── NEXT: upcoming today, or first event tomorrow ─────────────
        let upcomingToday = events
            .filter { $0.isActive(on: now) && $0.startTimeOn(now) > now }
            .sorted { $0.startTimeOn(now) < $1.startTimeOn(now) }

        let nextEvent: Event?
        let nextIsToday: Bool

        if let t = upcomingToday.first {
            nextEvent   = t
            nextIsToday = true
        } else {
            let tomorrow = cal.date(byAdding: .day, value: 1, to: now)!
            nextEvent    = events
                .filter { $0.isActive(on: tomorrow) }
                .sorted { $0.startTimeOn(tomorrow) < $1.startTimeOn(tomorrow) }
                .first
            nextIsToday = false
        }

        // ── Write NOW ─────────────────────────────────────────────────
        if let e = nowEvent {
            defaults.set(e.title,                                       forKey: "widget_now_title")
            defaults.set(e.startTimeOn(now).timeIntervalSinceReferenceDate, forKey: "widget_now_start")
            if let end = e.endTimeOn(now) {
                defaults.set(end.timeIntervalSinceReferenceDate,        forKey: "widget_now_end")
            } else {
                defaults.removeObject(forKey: "widget_now_end")
            }
            defaults.set(e.color,     forKey: "widget_now_color")
            defaults.set(e.type.rawValue, forKey: "widget_now_type")
        } else {
            ["widget_now_title","widget_now_start","widget_now_end",
             "widget_now_color","widget_now_type"].forEach { defaults.removeObject(forKey: $0) }
        }

        // ── Write NEXT ────────────────────────────────────────────────
        let nextBase = nextIsToday ? now : cal.date(byAdding: .day, value: 1, to: now)!
        if let e = nextEvent {
            defaults.set(e.title,                                            forKey: "widget_next_title")
            defaults.set(e.startTimeOn(nextBase).timeIntervalSinceReferenceDate, forKey: "widget_next_start")
            defaults.set(e.color,     forKey: "widget_next_color")
            defaults.set(nextIsToday, forKey: "widget_next_is_today")
        } else {
            ["widget_next_title","widget_next_start",
             "widget_next_color","widget_next_is_today"].forEach { defaults.removeObject(forKey: $0) }
        }

        // ── Write upcoming list (up to 5 events) ─────────────────────
        let tf = DateFormatter(); tf.dateFormat = "HH:mm"
        let upcomingSlots: [[String: String]] = upcomingToday.prefix(5).map { e in
            [
                "title": e.title,
                "time":  tf.string(from: e.startTimeOn(now)),
                "color": e.color,
                "isNow": "0"
            ]
        }
        if let data = try? JSONSerialization.data(withJSONObject: upcomingSlots) {
            defaults.set(data, forKey: "widget_upcoming_json")
        }
        let totalToday = events.filter { $0.isActive(on: now) }.count
        defaults.set(totalToday, forKey: "widget_total_today")

        // ── Write OVERDUE (not done, time passed, last 3 days) ───────
        let threeDaysAgo = cal.date(byAdding: .day, value: -3, to: now)!
        let overdueEvents = events
            .filter { e in
                guard !e.isDoneOn(now) else { return false }
                if e.type == .routine {
                    return e.isActive(on: now) && e.startTimeOn(now) < now
                } else {
                    return e.startTime > threeDaysAgo && e.startTime < now
                }
            }
            .sorted { $0.startTime < $1.startTime }
            .prefix(3)

        let overdueSlots: [[String: String]] = overdueEvents.map { e in
            let icon: String
            switch e.type {
            case .reminder: icon = "bell.fill"
            case .task:     icon = "checkmark.circle"
            case .routine:  icon = "arrow.clockwise"
            case .focus:    icon = "target"
            }
            return ["title": e.title, "icon": icon, "color": e.color]
        }
        if let data = try? JSONSerialization.data(withJSONObject: overdueSlots) {
            defaults.set(data, forKey: "widget_overdue_json")
        }

        WidgetCenter.shared.reloadTimelines(ofKind: "FocusLockHomeWidget")
    }

    // MARK: — Water sync

    static func syncMorningChecked() {
        let defaults = UserDefaults(suiteName: appGroup) ?? .standard
        let today    = ISO8601DateFormatter().string(from: Calendar.current.startOfDay(for: Date()))
        defaults.set(today, forKey: "widget_morning_checked_date")
        WidgetCenter.shared.reloadTimelines(ofKind: "FocusLockHomeWidget")
    }

    static func syncWater(glasses: Int) {
        let defaults = UserDefaults(suiteName: appGroup) ?? .standard
        let today = ISO8601DateFormatter().string(from: Calendar.current.startOfDay(for: Date()))
        defaults.set(today,   forKey: "widget_water_date")
        defaults.set(glasses, forKey: "widget_water_glasses")
        WidgetCenter.shared.reloadTimelines(ofKind: "FocusLockHomeWidget")
    }
}
