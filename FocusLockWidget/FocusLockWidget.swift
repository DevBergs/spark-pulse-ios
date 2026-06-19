import SwiftUI
import WidgetKit
import AppIntents

// MARK: — Design tokens (light, restrained)

private extension Color {
    static let wBg      = Color(red: 0.984, green: 0.984, blue: 0.980) // #FBFBFB
    static let wSurf    = Color(red: 0.960, green: 0.958, blue: 0.954) // #F5F4F3
    static let wOrange  = Color(red: 1.000, green: 0.549, blue: 0.000) // #FF8C00
    static let wGreen   = Color(red: 0.510, green: 0.788, blue: 0.118) // #82C91E
    static let wInk     = Color(red: 0.102, green: 0.110, blue: 0.118) // #1A1C1E
    static let wMuted   = Color(red: 0.102, green: 0.110, blue: 0.118).opacity(0.38)
    static let wOutline = Color(red: 0.102, green: 0.110, blue: 0.118).opacity(0.10)
}

private func hexColor(_ hex: String?) -> Color {
    guard let h = hex else { return .wOrange }
    var rgb: UInt64 = 0
    Scanner(string: h.trimmingCharacters(in: .alphanumerics.inverted)).scanHexInt64(&rgb)
    return Color(
        red:   Double((rgb >> 16) & 0xFF) / 255,
        green: Double((rgb >>  8) & 0xFF) / 255,
        blue:  Double( rgb        & 0xFF) / 255
    )
}

// MARK: — Entry

struct FocusEntry: TimelineEntry {
    let date:          Date
    let timeRemaining: Int
    let totalDuration: Int
    let isRunning:     Bool
    let isPaused:      Bool
    let sessionType:   String
    let sessionCount:  Int
    let timerEndDate:  Date?
    let nowTitle:      String?
    let nowStart:      Date?
    let nowEnd:        Date?
    let nowColor:      String?
    let nextTitle:     String?
    let nextStart:     Date?
    let nextColor:     String?
    let nextIsToday:   Bool
    let waterGlasses:     Int
    let waterGoal:        Int
    let morningChecked:   Bool
    let morningDismissed: Bool
    let upcomingSlots:     [(title: String, time: String, color: String)]
    let totalToday:        Int
    let sparkFact:         String
    let activeActivityTitle: String?
    let activeActivityIcon:  String?
    let activeActivityColor: String?
    let activeActivityStart: Date?
    let overdueSlots: [(title: String, icon: String, color: String)]

    static let placeholder = FocusEntry(
        date: .now, timeRemaining: 25 * 60, totalDuration: 25 * 60,
        isRunning: false, isPaused: false, sessionType: "work", sessionCount: 0,
        timerEndDate: nil, nowTitle: nil, nowStart: nil, nowEnd: nil, nowColor: nil,
        nextTitle: "Morning run",
        nextStart: Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: .now),
        nextColor: "FF8C00", nextIsToday: true,
        waterGlasses: 3, waterGoal: 12, morningChecked: false, morningDismissed: false,
        upcomingSlots: [
            (title: "Design review", time: "11:30", color: "FF8C00"),
            (title: "Team standup",  time: "14:00", color: "82C91E"),
            (title: "Code review",   time: "15:30", color: "4A9EFF"),
        ],
        totalToday: 5,
        sparkFact: "Even 10 minutes of movement boosts focus for hours.",
        activeActivityTitle: "Programming",
        activeActivityIcon: "laptopcomputer",
        activeActivityColor: "FF8C00",
        activeActivityStart: Date().addingTimeInterval(-900),
        overdueSlots: []
    )

    var progress: Double {
        guard totalDuration > 0 else { return 0 }
        return 1.0 - Double(timeRemaining) / Double(totalDuration)
    }

    var timeString: String {
        String(format: "%02d:%02d", timeRemaining / 60, timeRemaining % 60)
    }

    var sessionLabel: String {
        switch sessionType {
        case "short_break": return "SHORT BREAK"
        case "long_break":  return "LONG REST"
        default:            return "FOCUS"
        }
    }
}

// MARK: — Provider

struct FocusWidgetProvider: TimelineProvider {
    private let group = "group.lv.devberg.sparkpulse"

    func placeholder(in context: Context) -> FocusEntry { .placeholder }
    func getSnapshot(in context: Context, completion: @escaping (FocusEntry) -> Void) {
        completion(makeEntry())
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusEntry>) -> Void) {
        let now = Date()
        let e   = makeEntry(at: now, factIndex: 0)
        if e.isRunning, let end = e.timerEndDate, end > now {
            // Running: update every minute
            var entries: [FocusEntry] = []
            var t = now; var fi = 0
            while t < end {
                entries.append(makeEntry(at: t, factIndex: fi))
                t  = t.addingTimeInterval(60)
                fi = fi == 0 ? 1 : 0
            }
            entries.append(makeEntry(at: end, factIndex: 0))
            completion(Timeline(entries: entries.isEmpty ? [e] : entries, policy: .atEnd))
        } else {
            // Idle: create entries alternating fact every 3 minutes for 30 min
            var entries: [FocusEntry] = []
            var t = now; var fi = 0
            for _ in 0..<10 {
                entries.append(makeEntry(at: t, factIndex: fi))
                t  = t.addingTimeInterval(3 * 60)
                fi = fi == 0 ? 1 : 0
            }
            completion(Timeline(entries: entries, policy: .after(t)))
        }
    }

    private func makeEntry(at date: Date = .now, factIndex: Int = 0) -> FocusEntry {
        let d = UserDefaults(suiteName: group) ?? .standard
        let isRunning = d.bool(forKey: "timerIsRunning")
        let endDate   = d.object(forKey: "timerEndDate") as? Date
        let effectiveRunning = isRunning && (endDate.map { $0 > date } ?? false)
        let remaining: Int = effectiveRunning && endDate != nil
            ? max(0, Int(endDate!.timeIntervalSince(date)))
            : d.integer(forKey: "currentTimerSeconds").nonZeroOr(25 * 60)
        func readDate(_ key: String) -> Date? {
            (d.object(forKey: key) as? Double).map { Date(timeIntervalSinceReferenceDate: $0) }
        }
        // Water — reset if new day
        let today = ISO8601DateFormatter().string(from: Calendar.current.startOfDay(for: date))
        let water: Int = d.string(forKey: "widget_water_date") == today
            ? d.integer(forKey: "widget_water_glasses") : 0

        let morningChecked   = d.string(forKey: "widget_morning_checked_date")   == today
        let morningDismissed = d.string(forKey: "widget_morning_dismissed_date") == today

        // Decode upcoming events
        var upcomingSlots: [(title: String, time: String, color: String)] = []
        if let jsonData = d.data(forKey: "widget_upcoming_json"),
           let raw = try? JSONSerialization.jsonObject(with: jsonData) as? [[String: String]] {
            upcomingSlots = raw.compactMap { dict in
                guard let t = dict["title"], let tm = dict["time"], let c = dict["color"] else { return nil }
                return (title: t, time: tm, color: c)
            }
        }
        let totalToday = d.integer(forKey: "widget_total_today")

        // Decode overdue events
        var overdueSlots: [(title: String, icon: String, color: String)] = []
        if let jsonData = d.data(forKey: "widget_overdue_json"),
           let raw = try? JSONSerialization.jsonObject(with: jsonData) as? [[String: String]] {
            overdueSlots = raw.compactMap { dict in
                guard let t = dict["title"], let i = dict["icon"], let c = dict["color"] else { return nil }
                return (title: t, icon: i, color: c)
            }
        }

        return FocusEntry(
            date: date,
            timeRemaining: remaining,
            totalDuration: d.integer(forKey: "totalDuration").nonZeroOr(25 * 60),
            isRunning:     effectiveRunning,
            isPaused:      d.bool(forKey: "timerIsPaused"),
            sessionType:   d.string(forKey: "sessionType") ?? "work",
            sessionCount:  d.integer(forKey: "sessionsToday"),
            timerEndDate:  effectiveRunning ? endDate : nil,
            nowTitle:      d.string(forKey: "widget_now_title"),
            nowStart:      readDate("widget_now_start"),
            nowEnd:        readDate("widget_now_end"),
            nowColor:      d.string(forKey: "widget_now_color"),
            nextTitle:     d.string(forKey: "widget_next_title"),
            nextStart:     readDate("widget_next_start"),
            nextColor:     d.string(forKey: "widget_next_color"),
            nextIsToday:   d.bool(forKey: "widget_next_is_today"),
            waterGlasses:     water,
            waterGoal:        12,
            morningChecked:   morningChecked,
            morningDismissed: morningDismissed,
            upcomingSlots:    upcomingSlots,
            totalToday:       totalToday,
            sparkFact:        sparkFact(for: date, index: factIndex),
            activeActivityTitle: d.string(forKey: "qa_title"),
            activeActivityIcon:  d.string(forKey: "qa_icon"),
            activeActivityColor: d.string(forKey: "qa_color"),
            activeActivityStart: (d.object(forKey: "qa_start") as? Double)
                .map { Date(timeIntervalSinceReferenceDate: $0) },
            overdueSlots: overdueSlots
        )
    }
}

private extension Int {
    func nonZeroOr(_ v: Int) -> Int { self == 0 ? v : self }
}

// MARK: — Helpers

// MARK: — Spark facts pool (2 facts per day, alternates every 3 min)

private let sparkFacts: [String] = [
    "Even 10 minutes of movement boosts focus for hours.",
    "Drinking water now can raise your concentration by 13%.",
    "Your brain is sharpest in the first 90 minutes after waking.",
    "A 20-minute nap restores alertness without grogginess.",
    "Writing goals makes you 42% more likely to achieve them.",
    "Silence notifications — one ping costs 23 minutes of focus.",
    "Morning sunlight resets your rhythm and lifts your mood.",
    "Deep work beats long unfocused hours every time.",
    "5 minutes outside measurably lowers cortisol levels.",
    "Consistent wake time anchors your energy all day.",
    "Protein at breakfast stabilises focus until noon.",
    "One task at a time — multitasking cuts performance by 40%.",
    "Chronic stress raises cortisol and disrupts sleep. Breathe.",
    "Walking side-by-side sparks better creative thinking.",
    "Sleep consolidates today's learning into long-term memory.",
    "Small wins compound — one focused hour changes the day.",
    "Caffeine after 14:00 delays sleep by up to 40 minutes.",
    "Gratitude rewires your brain toward positive affect.",
    "Body doubling — working near others doubles task completion.",
    "Rest is not laziness. It's how growth actually happens.",
]

private func sparkFact(for date: Date, index: Int) -> String {
    let day   = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
    let i1    = (day - 1) % sparkFacts.count
    let i2    = (i1 + sparkFacts.count / 2) % sparkFacts.count
    return index == 0 ? sparkFacts[i1] : sparkFacts[i2]
}

private func greeting(for date: Date) -> String {
    switch Calendar.current.component(.hour, from: date) {
    case 5..<12:  return "Good morning."
    case 12..<17: return "Good afternoon."
    case 17..<22: return "Good evening."
    default:      return "Good night."
    }
}

// MARK: — Time-based motivations (rotate daily within each time slot)

private enum TimeSlot {
    case morning, midday, evening, night

    static func current(for date: Date) -> TimeSlot {
        switch Calendar.current.component(.hour, from: date) {
        case 5..<12:  return .morning
        case 12..<17: return .midday
        case 17..<22: return .evening
        default:      return .night
        }
    }

    // Short facts (≤55 chars) — fit in one widget line
    var facts: [String] {
        switch self {
        case .morning: return [
            "Drink a full glass of water first thing.",
            "Your brain is sharpest in the first 90 min.",
            "One task at a time — start with the hardest.",
            "Protect your morning. No social media yet.",
            "Move for 5 minutes to activate your brain.",
            "Write your 3 intentions for today.",
            "Morning light sets your rhythm for the day.",
            "Fuel up — skip breakfast, skip your focus.",
            "Silence notifications. Deep work comes first.",
            "Yesterday is done. Today is a clean slate.",
            "Plan the day in 5 min, save 60 in confusion.",
            "One focused hour now beats a scattered day.",
            "Your best decisions happen in the morning.",
            "Start before you feel ready.",
            "Small wins this morning build afternoon momentum.",
        ]
        case .midday: return [
            "Stand up and move for 2 minutes.",
            "Drink water — afternoon fog is often dehydration.",
            "One more focused session before you wind down.",
            "Refuel with protein, not sugar.",
            "Review your morning — what's still undone?",
            "A 10-min walk resets your afternoon brain.",
            "Caffeine after 14:00 will cost you tonight's sleep.",
            "Midday slump? 4 breaths in, 6 out. Repeat 5×.",
            "You're halfway through. Protect the afternoon.",
            "Step outside for 5 minutes of natural light.",
            "Name one win from this morning.",
            "Refocus: what's the single most important task?",
            "Eat a real lunch — skipping tanks your focus.",
            "Close all tabs except the one you're working on.",
            "Your energy dips at 14:00. Plan easier tasks then.",
        ]
        case .evening: return [
            "Write 3 things that went well today.",
            "Log your day — patterns build the best version of you.",
            "No screens 30 min before sleep improves rest quality.",
            "Dim the lights — your brain reads it as wind-down.",
            "Prepare tomorrow's first task tonight.",
            "How much water did you drink today?",
            "Reflect: what would you do differently tomorrow?",
            "A short walk after dinner aids sleep and digestion.",
            "Light stretching signals your body to unwind.",
            "Tomorrow's win starts with tonight's good sleep.",
            "Avoid heavy meals within 3 hours of sleep.",
            "Write tomorrow's top 3 tasks — then close the laptop.",
            "Rest is not laziness. It's how growth happens.",
            "Notice what drained you today — adjust tomorrow.",
            "10 min of reading beats 10 min of scrolling.",
        ]
        case .night: return [
            "Cool room (17–19°C) = deeper sleep tonight.",
            "Same wake time tomorrow anchors your rhythm.",
            "Phone out of the bedroom. Your sleep will thank you.",
            "7–9 hours is the highest-leverage decision you make.",
            "Your brain consolidates today's learning during sleep.",
            "A grateful thought before sleep improves sleep quality.",
            "Darkness signals melatonin. Dim everything now.",
            "Tomorrow begins with tonight's recovery.",
            "Rest well — focus, mood, and energy all reset overnight.",
            "Sleep is the best performance enhancement available.",
            "Write down any worries — then let your brain rest.",
            "No alcohol tonight means better REM sleep.",
            "Your willpower refills overnight. Protect that process.",
            "One slow breath: 4 in, hold 4, out 6. Repeat.",
            "The best version of tomorrow is resting right now.",
        ]
        }
    }
}

private func motivation(for date: Date) -> String {
    let slot  = TimeSlot.current(for: date)
    let facts = slot.facts
    let day   = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
    return facts[(day - 1) % facts.count]
}

private func tillNext(_ date: Date, from now: Date) -> String {
    let diff = Int(date.timeIntervalSince(now))
    guard diff > 0 else { return "now" }
    if diff < 60   { return "in \(diff)s" }
    if diff < 3600 { return "in \(diff / 60)m" }
    let h = diff / 3600; let m = (diff % 3600) / 60
    return m == 0 ? "in \(h)h" : "in \(h)h \(m)m"
}

private func timeRange(_ s: Date, _ e: Date) -> String {
    let f = DateFormatter(); f.dateFormat = "HH:mm"
    return "\(f.string(from: s))–\(f.string(from: e))"
}

// MARK: — Idle view

private struct WaterBarView: View {
    let glasses:  Int
    let goal:     Int
    let isSmall:  Bool

    private var fraction: Double { min(1.0, Double(glasses) / Double(goal)) }
    private var color: Color {
        glasses >= goal ? .wGreen : glasses >= goal / 2 ? Color(red: 0.30, green: 0.62, blue: 1.0) : Color(red: 0.29, green: 0.62, blue: 1.0).opacity(0.55)
    }
    private var label: String {
        glasses >= goal ? "💧 \(glasses)/\(goal) · great!" : "💧 \(glasses)/\(goal) glasses"
    }

    var body: some View {
        HStack(spacing: 8) {
            // Progress + label
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(.system(size: isSmall ? 9 : 10, weight: .semibold))
                    .foregroundStyle(Color.wMuted)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.wSurf)
                            .overlay(Capsule().strokeBorder(Color.wOutline, lineWidth: 0.5))
                        Capsule()
                            .fill(color)
                            .frame(width: max(6, geo.size.width * fraction))
                    }
                }
                .frame(height: 5)
            }

            Button(intent: AddWaterIntent()) {
                HStack(spacing: 3) {
                    Image(systemName: "plus")
                        .font(.system(size: isSmall ? 8 : 9, weight: .bold))
                    Text("glass")
                        .font(.system(size: isSmall ? 8 : 9, weight: .semibold))
                }
                .foregroundStyle(color)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(color.opacity(0.12), in: Capsule())
                .overlay(Capsule().strokeBorder(color.opacity(0.35), lineWidth: 1))
            }
            .tint(.clear)
        }
    }
}

// MARK: — Morning spark card (shown until morning check-in is done)

private struct MorningSparkCard: View {
    let entry:   FocusEntry
    let isSmall: Bool

    private var quote: String { MotivationQuotes.today }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            // Warm background — matches app design
            Color(red: 1.0, green: 0.97, blue: 0.93) // #FFF7ED

            // Ghost bolt watermark
            Image(systemName: "bolt.fill")
                .font(.system(size: isSmall ? 48 : 64, weight: .black))
                .foregroundStyle(Color.wOrange.opacity(0.07))
                .padding(.trailing, 10)
                .padding(.bottom, 8)

            VStack(alignment: .leading, spacing: 0) {
                // Spark label
                HStack(spacing: 4) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 8, weight: .bold))
                    Text("SPARK PULSE")
                        .font(.system(size: 7, weight: .bold))
                        .tracking(1.5)
                }
                .foregroundStyle(Color.wOrange.opacity(0.8))
                .padding(.bottom, isSmall ? 8 : 10)

                // BIG motivational quote
                Text(quote)
                    .font(.system(size: isSmall ? 15 : 17,
                                  weight: .heavy,
                                  design: .default))
                    .foregroundStyle(Color(red: 0.10, green: 0.11, blue: 0.12))
                    .lineLimit(isSmall ? 3 : 4)
                    .minimumScaleFactor(0.7)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 6)

                // Subtle CTA
                Text("Tap to check in →")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Color.wOrange.opacity(0.55))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding(isSmall ? 14 : 16)
        }
    }
}

private struct IdleView: View {
    let entry:   FocusEntry
    let isSmall: Bool

    // Show morning spark card until user dismisses or completes morning check-in
    private var showMorningSpark: Bool {
        !entry.morningChecked && !entry.morningDismissed
    }

    var body: some View {
        // Active Quick Activity always takes priority over morning card
        if showMorningSpark && entry.activeActivityTitle == nil {
            MorningSparkCard(entry: entry, isSmall: isSmall)
        } else {
            normalBody
        }
    }

    // Max event rows based on widget size
    private var maxRows: Int { isSmall ? 2 : 3 }

    @ViewBuilder
    // Routes to active-activity or normal idle view
    private var normalBody: some View {
        Group {
            if let title = entry.activeActivityTitle,
               let icon  = entry.activeActivityIcon,
               let start = entry.activeActivityStart {
                activeActivityFullView(title: title, icon: icon,
                                       color: hexColor(entry.activeActivityColor),
                                       start: start)
            } else {
                normalIdleBody
            }
        }
    }

    // MARK: — Active Quick Activity (full priority)

    private func activeActivityFullView(title: String, icon: String, color: Color, start: Date) -> some View {
        VStack(alignment: .leading, spacing: 0) {

            // Mini header
            HStack {
                Text(greeting(for: entry.date))
                    .font(.system(size: 10, weight: .regular, design: .serif))
                    .foregroundStyle(Color.wMuted).lineLimit(1)
                Spacer()
                Text(timeNow(entry.date))
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color.wMuted)
            }

            Spacer(minLength: 6)

            // "WORKING ON" label with pulsing dot
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 5, height: 5)
                Text("WORKING ON")
                    .font(.system(size: 8, weight: .bold)).tracking(1.3)
                    .foregroundStyle(color)
            }
            .padding(.bottom, 2)

            // Activity icon + name
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: isSmall ? 13 : 15, weight: .semibold))
                    .foregroundStyle(color)
                    .frame(width: isSmall ? 26 : 30, height: isSmall ? 26 : 30)
                    .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                Text(title)
                    .font(.system(size: isSmall ? 14 : 16, weight: .bold))
                    .foregroundStyle(Color.wInk).lineLimit(1)
            }

            // Live elapsed timer — updates every second natively
            Text(start, style: .timer)
                .font(.system(size: isSmall ? 24 : 30, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
                .monospacedDigit()
                .padding(.top, 1)

            Spacer(minLength: 6)

            // Compact divider
            Rectangle().fill(Color.wOutline).frame(height: 0.5)
                .padding(.bottom, 5)

            // Water + next event (secondary)
            WaterBarView(glasses: entry.waterGlasses, goal: entry.waterGoal, isSmall: true)

            if let next = entry.upcomingSlots.first ?? (entry.nextTitle.map { (title: $0, time: "", color: entry.nextColor ?? "") }) {
                HStack(spacing: 5) {
                    Circle().fill(hexColor(next.color)).frame(width: 5, height: 5)
                    Text(next.title)
                        .font(.system(size: 9)).foregroundStyle(Color.wMuted).lineLimit(1)
                    Spacer()
                    if !next.time.isEmpty {
                        Text(next.time).font(.system(size: 9, design: .monospaced)).foregroundStyle(Color.wMuted)
                    }
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(isSmall ? 12 : 14)
    }

    // MARK: — Normal idle body

    private var normalIdleBody: some View {
        VStack(alignment: .leading, spacing: 0) {

            // ── Compact header ──────────────────────────────────────────
            HStack(alignment: .firstTextBaseline) {
                Text(greeting(for: entry.date))
                    .font(.system(size: isSmall ? 14 : 16, weight: .bold, design: .serif))
                    .foregroundStyle(Color.wInk).lineLimit(1)
                Spacer()
                Text(timeNow(entry.date))
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color.wMuted)
            }

            // ── Spark fact ────────────────────────────────────────────
            Text(entry.sparkFact)
                .font(.system(size: isSmall ? 9 : 10)).foregroundStyle(Color.wMuted)
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                .padding(.top, 1).contentTransition(.opacity).id(entry.sparkFact)

            WaterBarView(glasses: entry.waterGlasses, goal: entry.waterGoal, isSmall: isSmall)
                .padding(.top, 5)

            // ── Divider ─────────────────────────────────────────────────
            Rectangle().fill(Color.wOutline).frame(height: 0.5).padding(.vertical, 6)

            // ── NOW row ─────────────────────────────────────────────────
            if let title = entry.nowTitle {
                eventListRow(
                    dot: hexColor(entry.nowColor), title: title,
                    time: {
                        if let s = entry.nowStart, let e = entry.nowEnd { return timeRange(s, e) }
                        if let s = entry.nowStart { return timeNow(s) }
                        return "now"
                    }(), isNow: true
                ).padding(.bottom, 4)
            }

            // ── Upcoming rows ────────────────────────────────────────────
            let slots = entry.upcomingSlots.prefix(maxRows - (entry.nowTitle != nil ? 1 : 0))
            ForEach(Array(slots.enumerated()), id: \.offset) { _, slot in
                eventListRow(dot: hexColor(slot.color), title: slot.title,
                             time: slot.time, isNow: false).padding(.bottom, 3)
            }

            // ── Overdue rows ─────────────────────────────────────────────
            if entry.nowTitle == nil && entry.upcomingSlots.isEmpty {
                HStack(spacing: 5) {
                    Image(systemName: "calendar").font(.system(size: 10)).foregroundStyle(Color.wMuted)
                    Text("Nothing scheduled today").font(.system(size: 10)).foregroundStyle(Color.wMuted)
                }
            }

            Spacer(minLength: 0)

            let shown = (entry.nowTitle != nil ? 1 : 0) + slots.count
            let remaining = entry.totalToday - shown
            if remaining > 0 {
                Text("+\(remaining) more").font(.system(size: 9, weight: .medium)).foregroundStyle(Color.wMuted)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(isSmall ? 12 : 14)
    }

    private func eventListRow(dot: Color, title: String, time: String, isNow: Bool) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(dot)
                .frame(width: 6, height: 6)
            Text(title)
                .font(.system(size: isSmall ? 11 : 12, weight: isNow ? .semibold : .regular))
                .foregroundStyle(isNow ? Color.wInk : Color.wInk.opacity(0.8))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(time)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(isNow ? dot : Color.wMuted)
        }
    }

    private func timeNow(_ date: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

}

// MARK: — Active timer view (progress bar, no ring)

private struct ActiveTimerView: View {
    let entry:   FocusEntry
    let isSmall: Bool

    private var sessionColor: Color {
        switch entry.sessionType {
        case "short_break", "long_break": return Color.wGreen
        default:                          return Color.wOrange
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // Session type label
            HStack(spacing: 5) {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(sessionColor)
                    .frame(width: 3, height: 12)
                Text(entry.sessionLabel)
                    .font(.system(size: 8, weight: .bold))
                    .tracking(1.8)
                    .foregroundStyle(sessionColor)
            }

            Spacer()

            // Large time
            Group {
                if let end = entry.timerEndDate {
                    Text(end, style: .timer)
                        .monospacedDigit()
                } else {
                    Text(entry.timeString)
                }
            }
            .font(.system(size: isSmall ? 36 : 44, weight: .bold, design: .rounded))
            .foregroundStyle(Color.wInk)
            .lineLimit(1)
            .minimumScaleFactor(0.7)

            Spacer().frame(height: isSmall ? 8 : 12)

            // Linear progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    // Track
                    Capsule()
                        .fill(Color.wSurf)
                        .overlay(Capsule().strokeBorder(Color.wOutline, lineWidth: 0.5))
                        .frame(height: isSmall ? 5 : 6)

                    // Fill
                    Capsule()
                        .fill(sessionColor)
                        .frame(width: max(8, geo.size.width * entry.progress), height: isSmall ? 5 : 6)
                }
            }
            .frame(height: isSmall ? 5 : 6)

            Spacer().frame(height: isSmall ? 10 : 14)

            // Bottom row: session dots + current task
            HStack(spacing: 0) {
                // Session dots
                HStack(spacing: 4) {
                    ForEach(0..<4, id: \.self) { i in
                        Circle()
                            .fill(i < entry.sessionCount
                                ? sessionColor
                                : Color.wOutline)
                            .frame(width: 5, height: 5)
                    }
                }

                Spacer()

                // Task label if any
                if let title = entry.nowTitle {
                    Text(title)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(Color.wMuted)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(isSmall ? 16 : 18)
    }
}

// MARK: — Small widget

private struct SmallWidget: View {
    let entry: FocusEntry
    var body: some View {
        if entry.isRunning {
            ActiveTimerView(entry: entry, isSmall: true)
        } else {
            IdleView(entry: entry, isSmall: true)
        }
    }
}

// MARK: — Medium widget (left: info, right: water glass)

private struct MediumWidget: View {
    let entry: FocusEntry

    var body: some View {
        HStack(spacing: 0) {
            // ── Left: existing info (timer or idle) ──────────────────────
            Group {
                if entry.isRunning {
                    ActiveTimerView(entry: entry, isSmall: false)
                } else {
                    IdleView(entry: entry, isSmall: false)
                }
            }
            .frame(maxWidth: .infinity)

            // ── Divider ──────────────────────────────────────────────────
            Rectangle()
                .fill(Color.wOutline)
                .frame(width: 0.5)
                .padding(.vertical, 14)

            // ── Right: water glass — tap opens Spark water section ──────
            Link(destination: URL(string: "focuslock://spark-water")!) {
                WidgetWaterPanel(
                    glasses:   entry.waterGlasses,
                    goal:      entry.waterGoal,
                    entryDate: entry.date
                )
                .frame(width: 96)
                .padding(.vertical, 12)
            }
        }
    }
}

// MARK: — Entry view

struct FocusLockWidgetEntryView: View {
    let entry: FocusEntry
    @Environment(\.widgetFamily) private var family

    // Single widgetURL for the whole widget — morning card gets its own deep link
    private var widgetLink: URL {
        if entry.activeActivityTitle != nil {
            return URL(string: "focuslock://active-activity")!
        }
        let isMorning = !entry.morningChecked && !entry.morningDismissed
        return URL(string: isMorning ? "focuslock://morning-checkin" : "focuslock://open")!
    }

    var body: some View {
        Group {
            switch family {
            case .systemMedium: MediumWidget(entry: entry)
            default:            SmallWidget(entry: entry)
            }
        }
        .containerBackground(Color.wBg, for: .widget)
        .widgetURL(widgetLink)
    }
}

// MARK: — Widget definition

struct FocusLockWidget: Widget {
    let kind = "FocusLockHomeWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FocusWidgetProvider()) { entry in
            FocusLockWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Spark Pulse")
        .description("Daily spark, water tracker, next event, and live session timer.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

// MARK: — Previews

private let morningEntry = FocusEntry(
    date: .now, timeRemaining: 25 * 60, totalDuration: 25 * 60,
    isRunning: false, isPaused: false, sessionType: "work", sessionCount: 0,
    timerEndDate: nil, nowTitle: nil, nowStart: nil, nowEnd: nil, nowColor: nil,
    nextTitle: nil, nextStart: nil, nextColor: nil, nextIsToday: false,
    waterGlasses: 0, waterGoal: 12, morningChecked: false, morningDismissed: false,
    upcomingSlots: [], totalToday: 0,
    sparkFact: "Even 10 minutes of movement boosts focus for hours.",
    activeActivityTitle: nil, activeActivityIcon: nil,
    activeActivityColor: nil, activeActivityStart: nil,
    overdueSlots: []
)

private let activeWorkEntry = FocusEntry(
    date: .now, timeRemaining: 25 * 60, totalDuration: 25 * 60,
    isRunning: false, isPaused: false, sessionType: "work", sessionCount: 0,
    timerEndDate: nil, nowTitle: nil, nowStart: nil, nowEnd: nil, nowColor: nil,
    nextTitle: "Team standup", nextStart: Calendar.current.date(bySettingHour: 14, minute: 0, second: 0, of: .now),
    nextColor: "82C91E", nextIsToday: true,
    waterGlasses: 5, waterGoal: 12, morningChecked: true, morningDismissed: true,
    upcomingSlots: [
        (title: "Team standup", time: "14:00", color: "82C91E"),
        (title: "Design review", time: "15:30", color: "4A9EFF"),
    ],
    totalToday: 3,
    sparkFact: "Deep work beats long unfocused hours every time.",
    activeActivityTitle: "Deep Work",
    activeActivityIcon: "laptopcomputer",
    activeActivityColor: "7C3AED",
    activeActivityStart: Date().addingTimeInterval(-2340),
    overdueSlots: []
)

#Preview("Morning — Small", as: .systemSmall) {
    FocusLockWidget()
} timeline: {
    morningEntry
}

#Preview("Morning — Medium", as: .systemMedium) {
    FocusLockWidget()
} timeline: {
    morningEntry
}

#Preview("Active Work — Small", as: .systemSmall) {
    FocusLockWidget()
} timeline: {
    activeWorkEntry
}

#Preview("Active Work — Medium", as: .systemMedium) {
    FocusLockWidget()
} timeline: {
    activeWorkEntry
}
