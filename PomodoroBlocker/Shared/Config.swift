import Foundation

// MARK: — App configuration
//
// To enable AI features:
// 1. Open Xcode → select PomodoroBlocker target → Build Settings → search "User-Defined"
// 2. Add key: CLAUDE_API_KEY  value: sk-ant-...
// 3. Open Info.plist → add entry: CLAUDE_API_KEY = $(CLAUDE_API_KEY)
//
// OR: set claudeAPIKey directly here for local development (do not commit).

enum Config {

    // Read from Info.plist → populated via Xcode build setting CLAUDE_API_KEY
    static var claudeAPIKey: String? {
        guard let key = Bundle.main.object(forInfoDictionaryKey: "CLAUDE_API_KEY") as? String,
              !key.isEmpty, !key.hasPrefix("$(") // not an unresolved variable
        else { return nil }
        return key
    }

    static var aiEnabled: Bool { claudeAPIKey != nil }
}
