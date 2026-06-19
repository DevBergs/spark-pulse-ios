import Foundation
import SwiftData

// MARK: — IdeaItem

enum IdeaPriority: Int, Codable {
    case high   = 0  // sarkans — svarīgs
    case medium = 1  // dzeltens — vidējs
    case low    = 2  // zaļš — mazsvarīgs

    var color: String {
        switch self {
        case .high:   return "EF4444"
        case .medium: return "F59E0B"
        case .low:    return "3DAF7A"
        }
    }

    var label: String {
        switch self {
        case .high:   return "High"
        case .medium: return "Medium"
        case .low:    return "Low"
        }
    }

    var icon: String {
        switch self {
        case .high:   return "exclamationmark.circle.fill"
        case .medium: return "minus.circle.fill"
        case .low:    return "arrow.down.circle.fill"
        }
    }
}

@Model final class IdeaItem {
    var id: UUID = UUID()
    var title: String
    var audioFilename: String?
    var status: IdeaStatusRaw = IdeaStatusRaw.inbox
    var priority: Int = IdeaPriority.medium.rawValue   // Int — SwiftData safe
    var createdAt: Date = Date()

    var ideaPriority: IdeaPriority {
        get { IdeaPriority(rawValue: priority) ?? .medium }
        set { priority = newValue.rawValue }
    }

    init(title: String = "", priority: IdeaPriority = .medium) {
        self.title    = title
        self.priority = priority.rawValue
    }

    /// Full URL to the audio file on disk (nil if no recording).
    var audioURL: URL? {
        guard let filename = audioFilename else { return nil }
        return FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(filename)
    }
}

// MARK: — IdeaStatusRaw

enum IdeaStatusRaw: String, Codable {
    case inbox
    case planned
    case scheduled
}
