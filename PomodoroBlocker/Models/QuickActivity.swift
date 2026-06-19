import Foundation
import SwiftData

// MARK: — QuickActivity
// A reusable "quick-start" button for recurring unplanned work.
// Tap → starts timer. Tap again → stops, auto-saves as a completed Event.

@Model
final class QuickActivity {
    var title:          String  = ""
    var icon:           String  = "bolt.fill"
    var colorIndex:     Int     = 0
    var isActive:       Bool    = false
    var activeStartDate: Date?  = nil
    var createdAt:      Date    = Date()

    init(title: String, icon: String, colorIndex: Int = 0) {
        self.title      = title
        self.icon       = icon
        self.colorIndex = colorIndex
        self.createdAt  = Date()
    }

    var color: String {
        guard colorIndex >= 0, colorIndex < Event.palette.count else { return Event.palette[0] }
        return Event.palette[colorIndex]
    }

    var elapsedSeconds: Int {
        guard isActive, let start = activeStartDate else { return 0 }
        return max(0, Int(Date().timeIntervalSince(start)))
    }

    func formattedElapsed() -> String {
        let s = elapsedSeconds
        let h = s / 3600; let m = (s % 3600) / 60; let sec = s % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, sec) }
        return String(format: "%d:%02d", m, sec)
    }
}
