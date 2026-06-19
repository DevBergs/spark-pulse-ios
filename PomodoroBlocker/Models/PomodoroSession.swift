import SwiftData
import Foundation

@Model
final class PomodoroSession {
    var id:            UUID    = UUID()
    var startedAt:     Date    = Date()
    var duration:      Int     = 1500
    var completedAt:   Date?   = nil
    var sessionType:   String  = "work"
    var wasInterrupted: Bool   = false
    var quality:       Int?    = nil
    var cleanSession:  Bool    = true

    // Saite uz Event — nullify (sesija saglabājas pat ja notikums dzēsts)
    var event: Event?

    init(duration: Int = 1500, sessionType: String = "work") {
        self.startedAt   = Date()
        self.duration    = duration
        self.sessionType = sessionType
    }

    var isCompleted:    Bool { completedAt != nil }
    var durationMinutes: Int { duration / 60 }

    var displayType: String {
        switch sessionType {
        case "work":        return "WORK"
        case "short_break": return "SHORT BREAK"
        case "long_break":  return "LONG BREAK"
        default:            return sessionType.uppercased()
        }
    }
}
