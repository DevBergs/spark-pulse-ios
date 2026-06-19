import AppIntents
import SwiftUI
import WidgetKit

// MARK: — Control Center modulis (iOS 18+)
// Rāda pogu Control Center kas uzsāk fokusa sesiju

struct FocusLockWidgetControl: ControlWidget {
    static let kind = "FocusLockWidgetControl"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: StartFocusIntent()) {
                Label("Spark Pulse", systemImage: "bolt.fill")
            }
        }
        .displayName("Start Spark Pulse")
        .description("Start a Spark Pulse session from Control Center")
    }
}
