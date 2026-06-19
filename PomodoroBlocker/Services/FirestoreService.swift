import Foundation

// MARK: — FirestoreService
// Compiles with or without Firebase SDK.
// Add firebase-ios-sdk via SPM to activate cloud sync.

// MARK: — Cloud DTOs (plain Swift, no Firebase types — used to restore local data)

struct CloudDayLog {
    let date:             Date
    let sleepHours:       Double
    let sleepQuality:     Int
    let overallMood:      Int
    let energyLevel:      Int
    let stressLevel:      Int
    let waterGlasses:     Int
    let foodRating:       Int
    let foodTypes:        [String]
    let morningFoodTypes: [String]
    let eveningFoodTypes: [String]
    let activities:       [String]
    let wentOutdoors:     Bool
    let notes:            String
    let morningChecked:   Bool
    let middayChecked:    Bool
    let eveningChecked:   Bool
    let intentions:       [String]
}

struct CloudEvent {
    let id:                     UUID
    let title:                  String
    let notes:                  String
    let startTime:              Date
    let endTime:                Date?
    let type:                   String
    let repeatDays:             [Int]
    let checklist:              [String]
    let checklistDone:          [Bool]
    let isDone:                 Bool
    let doneDate:               Date?
    let doneDates:              [Date]
    let notifyMins:             Int
    let colorIndex:             Int
    let createdAt:              Date
    let linkedAppNames:         [String]
    let linkedAppSchemes:       [String]
    let linkedState:            String?
    let energyRequirement:      Int
    let activationCategory:     String
    let activationCount:        Int
    let totalActivationSeconds: Double
}

struct CloudIdea {
    let id:        UUID
    let title:     String
    let status:    String
    let priority:  Int
    let createdAt: Date
}

struct CloudSession {
    let id:             UUID
    let startedAt:      Date
    let duration:       Int
    let completedAt:    Date?
    let sessionType:    String
    let wasInterrupted: Bool
    let quality:        Int?
    let cleanSession:   Bool
    let eventID:        UUID?
}

#if canImport(FirebaseFirestore)
import FirebaseFirestore

struct FirestoreService {
    static let shared = FirestoreService()
    private let db = Firestore.firestore()

    private func userDoc(_ uid: String)    -> DocumentReference  { db.collection("users").document(uid) }
    private func daylogCol(_ uid: String)  -> CollectionReference { userDoc(uid).collection("daylogs") }
    private func eventCol(_ uid: String)   -> CollectionReference { userDoc(uid).collection("events") }
    private func ideaCol(_ uid: String)    -> CollectionReference { userDoc(uid).collection("ideas") }
    private func sessionCol(_ uid: String) -> CollectionReference { userDoc(uid).collection("sessions") }

    func createOrUpdateProfile(uid: String, isAnonymous: Bool, name: String? = nil) async {
        let doc = userDoc(uid)
        var data: [String: Any] = [
            "updatedAt":   Timestamp(),
            "isAnonymous": isAnonymous,
            "timezone":    TimeZone.current.identifier
        ]
        let snapshot = try? await doc.getDocument()
        if snapshot?.exists == false {
            data["createdAt"]         = Timestamp()
            data["totalFocusMinutes"] = 0
            data["totalSessions"]     = 0
        }
        if let name { data["displayName"] = name }
        try? await doc.setData(data, merge: true)
    }

    func updateStats(uid: String, totalFocusMinutes: Int, totalSessions: Int) async {
        try? await userDoc(uid).setData([
            "totalFocusMinutes": totalFocusMinutes,
            "totalSessions":     totalSessions,
            "updatedAt":         Timestamp()
        ], merge: true)
    }

    func syncDayLog(_ log: DayLog, uid: String) async {
        let key = ISO8601DateFormatter().string(from: log.date)
        let data: [String: Any] = [
            "date":             Timestamp(date: log.date),
            "sleepHours":       log.sleepHours,
            "sleepQuality":     log.sleepQuality,
            "overallMood":      log.overallMood,
            "energyLevel":      log.energyLevel,
            "stressLevel":      log.stressLevel,
            "waterGlasses":     log.waterGlasses,
            "foodRating":       log.foodRating,
            "foodTypes":        log.foodTypes,
            "morningFoodTypes": log.morningFoodTypes,
            "eveningFoodTypes": log.eveningFoodTypes,
            "activities":       log.activities,
            "wentOutdoors":     log.wentOutdoors,
            "notes":            log.notes,
            "morningChecked":   log.morningChecked,
            "middayChecked":    log.middayChecked,
            "eveningChecked":   log.eveningChecked,
            "intentions":       log.intentions,
            "syncedAt":         Timestamp()
        ]
        try? await daylogCol(uid).document(key).setData(data, merge: true)
    }

    func syncEvent(_ event: Event, uid: String) async {
        var data: [String: Any] = [
            "id":                   event.id.uuidString,
            "title":                event.title,
            "notes":                event.notes,
            "startTime":            Timestamp(date: event.startTime),
            "type":                 event.type.rawValue,
            "repeatDays":           event.repeatDays,
            "checklist":            event.checklist,
            "checklistDone":        event.checklistDone,
            "isDone":               event.isDone,
            "doneDates":            event.doneDates.map { Timestamp(date: $0) },
            "notifyMins":           event.notifyMins,
            "colorIndex":           event.colorIndex,
            "createdAt":            Timestamp(date: event.createdAt),
            "linkedAppNames":       event.linkedAppNames,
            "linkedAppSchemes":     event.linkedAppSchemes,
            "energyRequirement":    event.energyRequirement,
            "activationCategory":   event.activationCategory,
            "activationCount":      event.activationCount,
            "totalActivationSeconds": event.totalActivationSeconds,
            "syncedAt":             Timestamp()
        ]
        if let endTime = event.endTime  { data["endTime"]  = Timestamp(date: endTime) }
        if let doneDate = event.doneDate { data["doneDate"] = Timestamp(date: doneDate) }
        if let linkedState = event.linkedState { data["linkedState"] = linkedState }
        try? await eventCol(uid).document(event.id.uuidString).setData(data, merge: true)
    }

    func deleteEvent(id: UUID, uid: String) async {
        try? await eventCol(uid).document(id.uuidString).delete()
    }

    func syncIdea(_ idea: IdeaItem, uid: String) async {
        let data: [String: Any] = [
            "id":        idea.id.uuidString,
            "title":     idea.title,
            "status":    idea.status.rawValue,
            "priority":  idea.priority,
            "createdAt": Timestamp(date: idea.createdAt),
            "syncedAt":  Timestamp()
        ]
        try? await ideaCol(uid).document(idea.id.uuidString).setData(data, merge: true)
    }

    func deleteIdea(id: UUID, uid: String) async {
        try? await ideaCol(uid).document(id.uuidString).delete()
    }

    func syncSession(_ session: PomodoroSession, uid: String) async {
        var data: [String: Any] = [
            "id":            session.id.uuidString,
            "startedAt":     Timestamp(date: session.startedAt),
            "duration":      session.duration,
            "sessionType":   session.sessionType,
            "wasInterrupted": session.wasInterrupted,
            "cleanSession":  session.cleanSession,
            "syncedAt":      Timestamp()
        ]
        if let completedAt = session.completedAt { data["completedAt"] = Timestamp(date: completedAt) }
        if let quality     = session.quality     { data["quality"]     = quality }
        if let eventID     = session.event?.id   { data["eventID"]     = eventID.uuidString }
        try? await sessionCol(uid).document(session.id.uuidString).setData(data, merge: true)
    }

    func restoreProfile(uid: String) async -> CloudUserProfile? {
        guard let data = try? await userDoc(uid).getDocument().data() else { return nil }
        return CloudUserProfile(from: data)
    }

    // MARK: — Bulk fetch (used to restore data after reinstall / new device)

    func fetchDayLogs(uid: String) async -> [CloudDayLog] {
        guard let snap = try? await daylogCol(uid).getDocuments() else { return [] }
        return snap.documents.compactMap { doc in
            let d = doc.data()
            guard let date = (d["date"] as? Timestamp)?.dateValue() else { return nil }
            return CloudDayLog(
                date:             date,
                sleepHours:       d["sleepHours"]       as? Double  ?? 0,
                sleepQuality:     d["sleepQuality"]      as? Int     ?? 2,
                overallMood:      d["overallMood"]       as? Int     ?? 3,
                energyLevel:      d["energyLevel"]       as? Int     ?? 3,
                stressLevel:      d["stressLevel"]       as? Int     ?? 2,
                waterGlasses:     d["waterGlasses"]      as? Int     ?? 0,
                foodRating:       d["foodRating"]        as? Int     ?? 3,
                foodTypes:        d["foodTypes"]         as? [String] ?? [],
                morningFoodTypes: d["morningFoodTypes"]  as? [String] ?? [],
                eveningFoodTypes: d["eveningFoodTypes"]  as? [String] ?? [],
                activities:       d["activities"]        as? [String] ?? [],
                wentOutdoors:     d["wentOutdoors"]      as? Bool    ?? false,
                notes:            d["notes"]             as? String  ?? "",
                morningChecked:   d["morningChecked"]    as? Bool    ?? false,
                middayChecked:    d["middayChecked"]     as? Bool    ?? false,
                eveningChecked:   d["eveningChecked"]    as? Bool    ?? false,
                intentions:       d["intentions"]        as? [String] ?? []
            )
        }
    }

    func fetchEvents(uid: String) async -> [CloudEvent] {
        guard let snap = try? await eventCol(uid).getDocuments() else { return [] }
        return snap.documents.compactMap { doc in
            let d = doc.data()
            guard
                let idStr     = d["id"] as? String, let id = UUID(uuidString: idStr),
                let startTime = (d["startTime"] as? Timestamp)?.dateValue(),
                let typeRaw   = d["type"] as? String
            else { return nil }
            let doneDatesTS = d["doneDates"] as? [Timestamp] ?? []
            return CloudEvent(
                id:                     id,
                title:                  d["title"]      as? String ?? "",
                notes:                  d["notes"]      as? String ?? "",
                startTime:              startTime,
                endTime:                (d["endTime"] as? Timestamp)?.dateValue(),
                type:                   typeRaw,
                repeatDays:             d["repeatDays"] as? [Int] ?? [],
                checklist:              d["checklist"]  as? [String] ?? [],
                checklistDone:          d["checklistDone"] as? [Bool] ?? [],
                isDone:                 d["isDone"]     as? Bool ?? false,
                doneDate:               (d["doneDate"] as? Timestamp)?.dateValue(),
                doneDates:              doneDatesTS.map { $0.dateValue() },
                notifyMins:             d["notifyMins"] as? Int ?? 10,
                colorIndex:             d["colorIndex"] as? Int ?? 0,
                createdAt:              (d["createdAt"] as? Timestamp)?.dateValue() ?? startTime,
                linkedAppNames:         d["linkedAppNames"]   as? [String] ?? [],
                linkedAppSchemes:       d["linkedAppSchemes"] as? [String] ?? [],
                linkedState:            d["linkedState"] as? String,
                energyRequirement:      d["energyRequirement"] as? Int ?? 0,
                activationCategory:     d["activationCategory"] as? String ?? "",
                activationCount:        d["activationCount"] as? Int ?? 0,
                totalActivationSeconds: d["totalActivationSeconds"] as? Double ?? 0
            )
        }
    }

    func fetchIdeas(uid: String) async -> [CloudIdea] {
        guard let snap = try? await ideaCol(uid).getDocuments() else { return [] }
        return snap.documents.compactMap { doc in
            let d = doc.data()
            guard
                let idStr     = d["id"] as? String, let id = UUID(uuidString: idStr),
                let createdAt = (d["createdAt"] as? Timestamp)?.dateValue()
            else { return nil }
            return CloudIdea(
                id:        id,
                title:     d["title"]    as? String ?? "",
                status:    d["status"]   as? String ?? "inbox",
                priority:  d["priority"] as? Int     ?? 1,
                createdAt: createdAt
            )
        }
    }

    func fetchSessions(uid: String) async -> [CloudSession] {
        guard let snap = try? await sessionCol(uid).getDocuments() else { return [] }
        return snap.documents.compactMap { doc in
            let d = doc.data()
            guard
                let idStr     = d["id"] as? String, let id = UUID(uuidString: idStr),
                let startedAt = (d["startedAt"] as? Timestamp)?.dateValue()
            else { return nil }
            return CloudSession(
                id:             id,
                startedAt:      startedAt,
                duration:       d["duration"] as? Int ?? 1500,
                completedAt:    (d["completedAt"] as? Timestamp)?.dateValue(),
                sessionType:    d["sessionType"] as? String ?? "work",
                wasInterrupted: d["wasInterrupted"] as? Bool ?? false,
                quality:        d["quality"] as? Int,
                cleanSession:   d["cleanSession"] as? Bool ?? true,
                eventID:        (d["eventID"] as? String).flatMap(UUID.init)
            )
        }
    }

    // Deletes all user data from Firestore (GDPR delete request)
    func deleteAllUserData(uid: String) async {
        let collections = ["daylogs", "events", "ideas", "sessions"]
        for col in collections {
            let snap = try? await userDoc(uid).collection(col).getDocuments()
            for doc in snap?.documents ?? [] {
                try? await doc.reference.delete()
            }
        }
        try? await userDoc(uid).delete()
    }
}

struct CloudUserProfile {
    let createdAt:         Date
    let displayName:       String?
    let timezone:          String
    let totalFocusMinutes: Int
    let totalSessions:     Int

    init?(from data: [String: Any]) {
        guard let ts = data["createdAt"] as? Timestamp else { return nil }
        createdAt         = ts.dateValue()
        displayName       = data["displayName"] as? String
        timezone          = data["timezone"] as? String ?? TimeZone.current.identifier
        totalFocusMinutes = data["totalFocusMinutes"] as? Int ?? 0
        totalSessions     = data["totalSessions"] as? Int ?? 0
    }
}

#else

// MARK: — FirestoreService stub (Firebase SDK not yet installed)

struct FirestoreService {
    static let shared = FirestoreService()

    func createOrUpdateProfile(uid: String, isAnonymous: Bool, name: String? = nil) async {}
    func updateStats(uid: String, totalFocusMinutes: Int, totalSessions: Int) async {}
    func syncDayLog(_ log: DayLog, uid: String) async {}
    func syncEvent(_ event: Event, uid: String) async {}
    func deleteEvent(id: UUID, uid: String) async {}
    func syncIdea(_ idea: IdeaItem, uid: String) async {}
    func deleteIdea(id: UUID, uid: String) async {}
    func syncSession(_ session: PomodoroSession, uid: String) async {}
    func restoreProfile(uid: String) async -> CloudUserProfile? { nil }
    func fetchDayLogs(uid: String) async -> [CloudDayLog] { [] }
    func fetchEvents(uid: String) async -> [CloudEvent] { [] }
    func fetchIdeas(uid: String) async -> [CloudIdea] { [] }
    func fetchSessions(uid: String) async -> [CloudSession] { [] }
    func deleteAllUserData(uid: String) async {}
}

struct CloudUserProfile {
    let createdAt: Date; let displayName: String?
    let timezone: String; let totalFocusMinutes: Int; let totalSessions: Int
    init?(from data: [String: Any]) { return nil }
}

#endif
