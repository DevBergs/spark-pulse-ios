import SwiftUI
import SwiftData
#if canImport(FirebaseCore)
import FirebaseCore
#endif

@main
struct SparkPulseApp: App {

    static let schema = Schema([
        Event.self,
        PomodoroSession.self,
        IdeaItem.self,
        DayLog.self,
        QuickActivity.self,
    ])

    let container:   ModelContainer
    @StateObject private var env = AppEnvironment()

    init() {
        #if canImport(FirebaseCore)
        FirebaseApp.configure()
        #endif

        do {
            let config = ModelConfiguration(schema: Self.schema, isStoredInMemoryOnly: false)
            container = try ModelContainer(for: Self.schema, configurations: config)
        } catch {
            fatalError("SwiftData: nevar izveidot ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(env)
                .environmentObject(env.authService)
                .environmentObject(env.cloudSync)
        }
        .modelContainer(container)
    }
}
