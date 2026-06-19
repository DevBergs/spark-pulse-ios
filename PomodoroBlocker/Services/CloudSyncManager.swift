import Foundation
import SwiftData
import SwiftUI

// MARK: — CloudSyncManager
// Orchestrates background sync: SwiftData → Firestore.
// Never blocks the main thread. All writes are async fire-and-forget.
// Triggered by: data changes, app foreground, explicit user action.

@MainActor
final class CloudSyncManager: ObservableObject {

    static let shared = CloudSyncManager()

    @Published var syncStatus: SyncStatus = .idle
    @Published var lastSyncDate: Date?    = nil

    enum SyncStatus: Equatable {
        case idle
        case syncing
        case success
        case failed(reason: String)
    }

    private let fs     = FirestoreService.shared
    private let auth   = AuthService.shared
    private var isSyncing = false

    private let lastSyncKey = "focuslock.cloud.lastSync"

    init() {
        lastSyncDate = UserDefaults.standard.object(forKey: lastSyncKey) as? Date
    }

    // MARK: — Full sync (called on foreground or after significant changes)

    func syncAll(logs: [DayLog], events: [Event], ideas: [IdeaItem], sessions: [PomodoroSession]) async {
        guard !isSyncing, let uid = auth.uid else { return }
        isSyncing = true
        syncStatus = .syncing
        defer { isSyncing = false }

        // Create / refresh user profile
        await fs.createOrUpdateProfile(
            uid:         uid,
            isAnonymous: auth.isAnonymous,
            name:        auth.displayName
        )

        // Sync recent data in parallel batches
        await withTaskGroup(of: Void.self) { group in

            let recentLogs = logs.filter {
                $0.date >= Calendar.current.date(byAdding: .day, value: -30, to: Date())!
            }
            for log in recentLogs {
                group.addTask { await self.fs.syncDayLog(log, uid: uid) }
            }
            for event in events {
                group.addTask { await self.fs.syncEvent(event, uid: uid) }
            }
            for idea in ideas {
                group.addTask { await self.fs.syncIdea(idea, uid: uid) }
            }
            let cutoff = Calendar.current.date(byAdding: .day, value: -14, to: Date())!
            for session in sessions.filter({ $0.startedAt >= cutoff }) {
                group.addTask { await self.fs.syncSession(session, uid: uid) }
            }
        }

        let now = Date()
        lastSyncDate = now
        UserDefaults.standard.set(now, forKey: lastSyncKey)
        syncStatus = .success
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            if self.syncStatus == .success { self.syncStatus = .idle }
        }
    }

    // MARK: — Lightweight single-item sync (called on individual data changes)

    func syncLog(_ log: DayLog) {
        guard let uid = auth.uid else { return }
        Task { await fs.syncDayLog(log, uid: uid) }
    }

    func syncEvent(_ event: Event) {
        guard let uid = auth.uid else { return }
        Task { await fs.syncEvent(event, uid: uid) }
    }

    func syncIdea(_ idea: IdeaItem) {
        guard let uid = auth.uid else { return }
        Task { await fs.syncIdea(idea, uid: uid) }
    }

    func deleteEvent(_ id: UUID) {
        guard let uid = auth.uid else { return }
        Task { await fs.deleteEvent(id: id, uid: uid) }
    }

    func deleteIdea(_ id: UUID) {
        guard let uid = auth.uid else { return }
        Task { await fs.deleteIdea(id: id, uid: uid) }
    }

    // MARK: — Sync stats after session

    func syncStats(totalFocusMinutes: Int, totalSessions: Int) {
        guard let uid = auth.uid else { return }
        Task { await fs.updateStats(uid: uid, totalFocusMinutes: totalFocusMinutes, totalSessions: totalSessions) }
    }

    // MARK: — Restore from cloud (after sign-in, e.g. reinstall / new device)
    // Merges anything that exists in Firestore but not locally. Never deletes
    // or overwrites local data — only fills in what's missing, so it's safe
    // to call every time the user signs in.

    func restoreFromCloud(
        context:          ModelContext,
        existingLogs:     [DayLog],
        existingEvents:   [Event],
        existingIdeas:    [IdeaItem],
        existingSessions: [PomodoroSession]
    ) async {
        guard let uid = auth.uid else { return }

        let existingLogDates   = Set(existingLogs.map { Calendar.current.startOfDay(for: $0.date) })
        var eventsByID          = Dictionary(uniqueKeysWithValues: existingEvents.map { ($0.id, $0) })
        let existingIdeaIDs     = Set(existingIdeas.map { $0.id })
        let existingSessionIDs  = Set(existingSessions.map { $0.id })

        async let cloudLogs     = fs.fetchDayLogs(uid: uid)
        async let cloudEvents   = fs.fetchEvents(uid: uid)
        async let cloudIdeas    = fs.fetchIdeas(uid: uid)
        async let cloudSessions = fs.fetchSessions(uid: uid)

        let (logs, events, ideas, sessions) = await (cloudLogs, cloudEvents, cloudIdeas, cloudSessions)

        // Day logs — keyed by start-of-day date
        for c in logs {
            let day = Calendar.current.startOfDay(for: c.date)
            guard !existingLogDates.contains(day) else { continue }
            let log = DayLog(
                date:           c.date,
                sleepHours:     c.sleepHours,
                sleepQuality:   c.sleepQuality,
                overallMood:    c.overallMood,
                energyLevel:    c.energyLevel,
                stressLevel:    c.stressLevel,
                waterGlasses:   c.waterGlasses,
                foodRating:     c.foodRating,
                foodTypes:      c.foodTypes,
                activities:     c.activities,
                wentOutdoors:   c.wentOutdoors,
                notes:          c.notes,
                morningChecked: c.morningChecked,
                middayChecked:  c.middayChecked,
                eveningChecked: c.eveningChecked,
                intentions:     c.intentions
            )
            log.morningFoodTypes = c.morningFoodTypes
            log.eveningFoodTypes = c.eveningFoodTypes
            context.insert(log)
        }

        // Events — keyed by id
        for c in events {
            guard eventsByID[c.id] == nil else { continue }
            let event = Event(
                title:      c.title,
                startTime:  c.startTime,
                endTime:    c.endTime,
                type:       EventType(rawValue: c.type) ?? .task,
                repeatDays: c.repeatDays,
                checklist:  c.checklist,
                notifyMins: c.notifyMins,
                colorIndex: c.colorIndex
            )
            event.id                      = c.id
            event.notes                   = c.notes
            event.checklistDone           = c.checklistDone
            event.isDone                  = c.isDone
            event.doneDate                = c.doneDate
            event.doneDates               = c.doneDates
            event.createdAt               = c.createdAt
            event.linkedAppNames          = c.linkedAppNames
            event.linkedAppSchemes        = c.linkedAppSchemes
            event.linkedState             = c.linkedState
            event.energyRequirement       = c.energyRequirement
            event.activationCategory      = c.activationCategory
            event.activationCount         = c.activationCount
            event.totalActivationSeconds  = c.totalActivationSeconds
            context.insert(event)
            eventsByID[c.id] = event
        }

        // Ideas — keyed by id
        for c in ideas {
            guard !existingIdeaIDs.contains(c.id) else { continue }
            let idea = IdeaItem(title: c.title, priority: IdeaPriority(rawValue: c.priority) ?? .medium)
            idea.id        = c.id
            idea.status    = IdeaStatusRaw(rawValue: c.status) ?? .inbox
            idea.createdAt = c.createdAt
            context.insert(idea)
        }

        // Sessions — keyed by id, re-linked to restored/existing events
        for c in sessions {
            guard !existingSessionIDs.contains(c.id) else { continue }
            let session = PomodoroSession(duration: c.duration, sessionType: c.sessionType)
            session.id             = c.id
            session.startedAt      = c.startedAt
            session.completedAt    = c.completedAt
            session.wasInterrupted = c.wasInterrupted
            session.quality        = c.quality
            session.cleanSession   = c.cleanSession
            if let eventID = c.eventID { session.event = eventsByID[eventID] }
            context.insert(session)
        }

        try? context.save()
    }

    // MARK: — Should prompt upgrade?

    private let lastUpgradePromptKey = "focuslock.cloud.lastUpgradePrompt"
    private let sessionsBeforePrompt = 3

    func shouldShowUpgradePrompt(completedSessions: Int) -> Bool {
        guard auth.isAnonymous else { return false }
        guard completedSessions >= sessionsBeforePrompt else { return false }

        let lastPrompt = UserDefaults.standard.object(forKey: lastUpgradePromptKey) as? Date
        if let last = lastPrompt, Date().timeIntervalSince(last) < 7 * 24 * 3600 { return false }
        return true
    }

    func recordUpgradePromptShown() {
        UserDefaults.standard.set(Date(), forKey: lastUpgradePromptKey)
    }
}
