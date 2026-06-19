import Foundation
import SwiftUI

// MARK: — UserProfileService
//
// All profile data is stored in UserDefaults.standard — always available,
// no iCloud account, no entitlements, no config required.

@MainActor
final class UserProfileService: ObservableObject {

    static let shared = UserProfileService()

    private let ud = UserDefaults.standard

    // MARK: — Published

    @Published var name:         String  = ""
    @Published var bio:          String  = ""
    @Published var emoji:        String  = ""
    @Published var colorHex:     String  = "FF8C00"
    @Published var avatarData:   Data?   = nil
    @Published var isRegistered: Bool    = false

    // MARK: — Keys

    private enum Key {
        static let name       = "profile_name"
        static let bio        = "profile_bio"
        static let emoji      = "profile_emoji"
        static let colorHex   = "profile_colorHex"
        static let avatarData = "profile_avatarData"
        static let registered = "profile_registered"
    }

    // MARK: — Init

    private init() {
        load()
    }

    // MARK: — Load

    private func load() {
        name         = ud.string(forKey: Key.name)     ?? ""
        bio          = ud.string(forKey: Key.bio)      ?? ""
        emoji        = ud.string(forKey: Key.emoji)    ?? ""
        colorHex     = ud.string(forKey: Key.colorHex) ?? "FF8C00"
        avatarData   = ud.data(forKey:   Key.avatarData)
        isRegistered = ud.bool(forKey:   Key.registered)
    }

    // MARK: — Save

    private func persist() {
        ud.set(name,         forKey: Key.name)
        ud.set(bio,          forKey: Key.bio)
        ud.set(emoji,        forKey: Key.emoji)
        ud.set(colorHex,     forKey: Key.colorHex)
        ud.set(isRegistered, forKey: Key.registered)
        if let data = avatarData {
            ud.set(data, forKey: Key.avatarData)
        } else {
            ud.removeObject(forKey: Key.avatarData)
        }
    }

    // MARK: — Public API

    func save(name: String, bio: String, emoji: String, colorHex: String, avatarData: Data?) {
        self.name       = name
        self.bio        = bio
        self.emoji      = emoji
        self.colorHex   = colorHex
        self.avatarData = avatarData
        persist()
    }

    func markRegistered() {
        isRegistered = true
        persist()
    }

    // MARK: — Computed helpers

    var initials: String {
        let parts = name.split(separator: " ").prefix(2)
        return parts.map { String($0.prefix(1)).uppercased() }.joined()
    }

    var displayColor: Color { Color(hex: colorHex) }

    var avatarImage: Image? {
        guard let data = avatarData,
              let ui = UIImage(data: data) else { return nil }
        return Image(uiImage: ui)
    }
}
