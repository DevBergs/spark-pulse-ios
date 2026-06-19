import SwiftData
import Foundation

// MARK: — EventType

enum EventType: String, Codable, CaseIterable {
    case reminder  // vienkāršs atgādinājums ar laiku
    case task      // vienreizējs plānots darbs
    case routine   // atkārtots iknedēļas ieraksts
    case focus     // darba sesija ar pomodoro taimer

    var displayName: String {
        switch self {
        case .reminder: return "Reminder"
        case .task:     return "Task"
        case .routine:  return "Routine"
        case .focus:    return "Focus"
        }
    }

    var icon: String {
        switch self {
        case .reminder: return "bell.fill"
        case .task:     return "checkmark.circle"
        case .routine:  return "repeat"
        case .focus:    return "target"
        }
    }
}

// MARK: — Event

@Model final class Event {
    var id:           UUID      = UUID()
    var title:        String    = ""
    var notes:        String    = ""
    var startTime:    Date      = Date()
    var endTime:      Date?     = nil       // nil = atgādinājums bez ilguma
    var type:         EventType = EventType.task
    var repeatDays:   [Int]     = []        // [] = vienreizējs; ISO 1=Mon … 7=Sun
    var checklist:    [String]  = []        // uzdevumu virsraksti
    var isDone:       Bool      = false
    var doneDate:     Date?     = nil
    var notifyMins:     Int       = 10        // 0 = nav notifikācijas
    var colorIndex:     Int       = 0
    var createdAt:      Date      = Date()
    var photoFilenames:    [String]  = []        // failu nosaukumi Documents/EventPhotos/ mapē
    var audioFilenames:    [String]  = []        // failu nosaukumi Documents/EventAudio/ mapē
    var documentFilenames: [String]  = []        // failu nosaukumi Documents/EventDocs/ mapē
    var checklistDone:     [Bool]    = []        // paralēls masīvs checklist[] — saglabā atzīmēto stāvokli
    var links:             [String]  = []        // pievienotie URL saiti
    var doneDates:         [Date]    = []        // katra izpildes datums (vēsture nedēļas izsekošanai)
    var linkedAppNames:    [String]  = []        // ātrās palaišanas apps — nosaukumi
    var linkedAppSchemes:  [String]  = []        // ātrās palaišanas apps — URL shēmas

    // MARK: — Activation system (routines only)
    var linkedState:        String?  = nil       // BrainState.rawValue — kad šī aktivācija palīdz
    var energyRequirement:  Int      = 0         // 0=unset 1=low 2=medium 3=high
    var activationCategory: String   = ""        // "Focus","Recovery","Movement","Health","Reset","Work"
    var activationCount:    Int      = 0         // kopējais aktivāciju skaits
    var totalActivationSeconds: Double = 0       // uzkrātais aktīvais laiks sekundēs

    init(
        title:      String    = "",
        startTime:  Date      = Date(),
        endTime:    Date?     = nil,
        type:       EventType = .task,
        repeatDays: [Int]     = [],
        checklist:  [String]  = [],
        notifyMins: Int       = 10,
        colorIndex: Int       = 0
    ) {
        self.title      = title
        self.startTime  = startTime
        self.endTime    = endTime
        self.type       = type
        self.repeatDays = repeatDays
        self.checklist  = checklist
        self.notifyMins = notifyMins
        self.colorIndex = colorIndex
    }

    // MARK: — Photo helpers

    static func photoDirectory() -> URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("EventPhotos", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func photoURL(_ filename: String) -> URL {
        Event.photoDirectory().appendingPathComponent(filename)
    }

    // MARK: — Document helpers

    static func documentDirectory() -> URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("EventDocs", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func documentURL(_ filename: String) -> URL {
        Event.documentDirectory().appendingPathComponent(filename)
    }

    // MARK: — Audio helpers

    static func audioDirectory() -> URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("EventAudio", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func audioURL(_ filename: String) -> URL {
        Event.audioDirectory().appendingPathComponent(filename)
    }

    // MARK: — Helpers

    /// Vai šis notikums ir aktīvs norādītajā dienā
    func isActive(on date: Date) -> Bool {
        let cal = Calendar.current
        if repeatDays.isEmpty {
            // vienreizējs — aktīvs tikai sākuma dienā
            return cal.isDate(startTime, inSameDayAs: date)
        } else {
            // atkārtots — pārbauda nedēļas dienu
            let weekday = cal.component(.weekday, from: date) // Sun=1
            let iso = weekday == 1 ? 7 : weekday - 1         // Mon=1…Sun=7
            return repeatDays.contains(iso)
        }
    }

    /// Sākuma laiks norādītajā dienā (saglabā laika komponenti)
    func startTimeOn(_ date: Date) -> Date {
        let cal = Calendar.current
        let h = cal.component(.hour,   from: startTime)
        let m = cal.component(.minute, from: startTime)
        return cal.date(bySettingHour: h, minute: m, second: 0, of: date) ?? startTime
    }

    /// Beigu laiks norādītajā dienā (ja ir endTime)
    func endTimeOn(_ date: Date) -> Date? {
        guard let et = endTime else { return nil }
        let cal = Calendar.current
        let h = cal.component(.hour,   from: et)
        let m = cal.component(.minute, from: et)
        return cal.date(bySettingHour: h, minute: m, second: 0, of: date)
    }

    /// Ilgums minūtēs (ja ir beigu laiks)
    var durationMinutes: Int? {
        guard let et = endTime else { return nil }
        let secs = Int(et.timeIntervalSince(startTime))
        return max(0, secs / 60)
    }

    /// Laika displejs (piem. "10:00" vai "10:00 – 11:00")
    var timeDisplay: String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        if let et = endTime {
            return "\(f.string(from: startTime)) – \(f.string(from: et))"
        }
        return f.string(from: startTime)
    }

    /// Laika displejs noteiktā dienā
    func timeDisplayOn(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        let s = startTimeOn(date)
        if let e = endTimeOn(date) {
            return "\(f.string(from: s)) – \(f.string(from: e))"
        }
        return f.string(from: s)
    }

    /// Vai izpildīts tieši šodien
    var isDoneToday: Bool { isDoneOn(Date()) }

    /// Vai izpildīts norādītajā datumā.
    /// Rutīnām: pārbauda doneDates masīvu (katrai dienai atsevišķs ieraksts).
    /// Vienreizējiem: izmanto globālo isDone karodziņu.
    func isDoneOn(_ date: Date) -> Bool {
        let cal = Calendar.current
        if repeatDays.isEmpty {
            return isDone
        } else {
            return doneDates.contains { cal.isDate($0, inSameDayAs: date) }
        }
    }

    /// Vai uzdevums ir nokavēts — laiks pagājis un nav izpildīts.
    func isOverdue(on date: Date, relativeTo now: Date = Date()) -> Bool {
        guard type != .reminder  else { return false }
        guard !isDoneOn(date)    else { return false }
        let cal = Calendar.current
        if cal.isDate(date, inSameDayAs: now) {
            return startTimeOn(date) < now
        } else {
            return date < cal.startOfDay(for: now)
        }
    }

    /// Atzīmē izpildītu norādītajā datumā (noklusējums — šodien)
    func markDone(on date: Date = Date()) {
        isDone   = true
        doneDate = date
        var updated = doneDates
        // Avoid duplicates for the same day
        updated.removeAll { Calendar.current.isDate($0, inSameDayAs: date) }
        updated.append(date)
        doneDates = updated
    }

    /// Atceļ izpildījumu norādītajā datumā
    func unmarkDone(on date: Date = Date()) {
        let cal = Calendar.current
        if repeatDays.isEmpty {
            // One-time task — clear global flag
            isDone   = false
            doneDate = nil
        } else {
            // Routine — remove only this date's entry from doneDates
            var updated = doneDates
            updated.removeAll { cal.isDate($0, inSameDayAs: date) }
            doneDates = updated
            // Keep isDone=true only if still done on other dates; clear otherwise
            if updated.isEmpty {
                isDone   = false
                doneDate = nil
            } else {
                doneDate = updated.sorted().last
            }
        }
    }

    /// Cik reizes izpildīts norādītajā laika diapazonā
    func doneCount(in range: ClosedRange<Date>) -> Int {
        doneDates.filter { range.contains($0) }.count
    }

    /// Pārceļ uz nākamo ieplānoto reizi (tikai atkārtotiem)
    func moveToNext(after date: Date = Date()) -> Date? {
        guard !repeatDays.isEmpty else { return nil }
        let cal = Calendar.current
        for offset in 1...7 {
            guard let candidate = cal.date(byAdding: .day, value: offset, to: date) else { continue }
            let weekday = cal.component(.weekday, from: candidate)
            let iso = weekday == 1 ? 7 : weekday - 1
            if repeatDays.contains(iso) {
                return startTimeOn(candidate)
            }
        }
        return nil
    }
}

// MARK: — Activation categories

enum ActivationCategory: String, CaseIterable {
    case focus    = "Focus"
    case recovery = "Recovery"
    case movement = "Movement"
    case health   = "Health"
    case reset    = "Reset"
    case work     = "Work"
    case dopamine = "Dopamine Boost"

    var icon: String {
        switch self {
        case .focus:    return "bolt.fill"
        case .recovery: return "leaf.fill"
        case .movement: return "figure.run"
        case .health:   return "heart.fill"
        case .reset:    return "arrow.counterclockwise"
        case .work:     return "laptopcomputer"
        case .dopamine: return "star.fill"
        }
    }
    var color: String {
        switch self {
        case .focus:    return "FF8C00"
        case .recovery: return "82C91E"
        case .movement: return "4A9EFF"
        case .health:   return "E05C5C"
        case .reset:    return "9B9EC7"
        case .work:     return "E8A838"
        case .dopamine: return "34D399"
        }
    }
}

extension Event {
    var energyLabel: String {
        switch energyRequirement {
        case 1: return "Low energy"
        case 2: return "Medium"
        case 3: return "High energy"
        default: return ""
        }
    }
    var energyIcon: String {
        switch energyRequirement {
        case 1: return "🪫"; case 2: return "⚡️"; case 3: return "🚀"
        default: return ""
        }
    }
    var categoryEnum: ActivationCategory? {
        ActivationCategory(rawValue: activationCategory)
    }
}

// MARK: — Color palette (vienkārša 8 krāsu palette)

extension Event {
    static let palette: [String] = [
        "7B55E0", // violet (default)
        "4A9EFF", // blue
        "3DAF7A", // green
        "FF8C42", // orange
        "EF4444", // red
        "F59E0B", // amber
        "8B5CF6", // purple
        "06B6D4", // cyan
    ]

    var color: String {
        guard colorIndex >= 0, colorIndex < Self.palette.count else { return Self.palette[0] }
        return Self.palette[colorIndex]
    }
}
