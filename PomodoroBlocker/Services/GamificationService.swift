import Foundation
import Combine

// MARK: — Achievement (used for milestone toast notifications)

struct Achievement: Identifiable, Equatable {
    let id: String
    let title: String
    let detail: String
    let icon: String
}

// MARK: — GamificationService

@MainActor
final class GamificationService: ObservableObject {
    @Published private(set) var totalSessions: Int = 0
    @Published private(set) var currentStreak: Int = 0
    @Published private(set) var longestStreak: Int = 0
    @Published private(set) var totalXP: Int = 0
    @Published private(set) var lastSessionXP: Int = 0
    @Published var newlyUnlocked: Achievement? = nil

    private let defaults = UserDefaults.standard

    init() {
        totalSessions = defaults.integer(forKey: "gam_sessions")
        currentStreak = defaults.integer(forKey: "gam_streak")
        longestStreak = defaults.integer(forKey: "gam_longestStreak")
        totalXP = defaults.integer(forKey: "gam_xp")
        recalculateStreak()
    }

    // Called by TimerViewModel after each completed work session
    func onSessionCompleted(sessionsToday: Int, hour: Int, hasActiveProfile: Bool) {
        totalSessions += 1
        defaults.set(totalSessions, forKey: "gam_sessions")

        let wasRecord = updateStreak()

        let xp = 10 + (currentStreak > 3 ? 5 : 0)
        totalXP += xp
        lastSessionXP = xp
        defaults.set(totalXP, forKey: "gam_xp")

        if let milestone = detectMilestone(sessionsToday: sessionsToday, hour: hour, newStreakRecord: wasRecord) {
            newlyUnlocked = milestone
        }
    }

    func clearNewlyUnlocked() { newlyUnlocked = nil }

    // MARK: — Debug helpers

    func addXP(_ value: Int) {
        #if DEBUG
        totalXP += value
        defaults.set(totalXP, forKey: "gam_xp")
        #endif
    }

    func resetAll() {
        #if DEBUG
        totalSessions = 0; currentStreak = 0; longestStreak = 0; totalXP = 0; lastSessionXP = 0
        ["gam_sessions","gam_streak","gam_longestStreak","gam_xp","gam_lastDay"].forEach { defaults.removeObject(forKey: $0) }
        #endif
    }

    // MARK: — Private

    /// Returns true if a new longest-streak record was set.
    @discardableResult
    private func updateStreak() -> Bool {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        if let lastDay = defaults.object(forKey: "gam_lastDay") as? Date {
            let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
            if calendar.isDate(lastDay, inSameDayAs: yesterday) {
                currentStreak += 1
            } else if !calendar.isDate(lastDay, inSameDayAs: today) {
                currentStreak = 1
            }
            // Same day — streak stays
        } else {
            currentStreak = 1
        }

        defaults.set(today, forKey: "gam_lastDay")
        defaults.set(currentStreak, forKey: "gam_streak")

        var newRecord = false
        if currentStreak > longestStreak {
            longestStreak = currentStreak
            defaults.set(longestStreak, forKey: "gam_longestStreak")
            newRecord = true
        }
        return newRecord
    }

    private func detectMilestone(sessionsToday: Int, hour: Int, newStreakRecord: Bool) -> Achievement? {
        // Streak milestones (exact match — fire once)
        let streakMilestones: [(Int, String, String)] = [
            (30, "30-Day Legend", "flame.circle.fill"),
            (14, "Two weeks",     "trophy.fill"),
            (7,  "One week",      "flame.fill"),
            (3,  "3-day streak",  "bolt.fill"),
        ]
        for (threshold, title, icon) in streakMilestones where currentStreak == threshold {
            return Achievement(id: "streak_\(threshold)", title: title,
                               detail: "\(threshold)-day focus streak", icon: icon)
        }

        // Session count milestones (exact match)
        let sessionMilestones: [(Int, String, String)] = [
            (100, "Century",      "star.fill"),
            (50,  "50 sessions",  "star.leadinghalf.filled"),
            (10,  "10 sessions",  "checkmark.seal.fill"),
            (1,   "First session","flag.fill"),
        ]
        for (threshold, title, icon) in sessionMilestones where totalSessions == threshold {
            return Achievement(id: "sessions_\(threshold)", title: title,
                               detail: "\(threshold) sessions completed", icon: icon)
        }

        // Marathon day
        if sessionsToday == 4 {
            return Achievement(id: "marathon", title: "Marathon day",
                               detail: "4 sessions in one day", icon: "bolt.fill")
        }

        // New personal streak record (only when > 1 to avoid first-day noise)
        if newStreakRecord && longestStreak > 3 {
            return Achievement(id: "record_\(longestStreak)", title: "New record!",
                               detail: "\(longestStreak) days — personal best", icon: "trophy.fill")
        }

        return nil
    }

    private func recalculateStreak() {
        guard let lastDay = defaults.object(forKey: "gam_lastDay") as? Date else {
            currentStreak = 0
            return
        }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        if !calendar.isDate(lastDay, inSameDayAs: today) &&
           !calendar.isDate(lastDay, inSameDayAs: yesterday) {
            currentStreak = 0
            defaults.set(0, forKey: "gam_streak")
        }
    }
}
