import SwiftUI
import SwiftData
import AVFoundation
import WidgetKit

struct RootView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query private var allEvents: [Event]
    @Query(sort: \DayLog.date, order: .reverse) private var recentDayLogs: [DayLog]
    @Query private var allIdeas: [IdeaItem]
    @Query private var allSessions: [PomodoroSession]

    @StateObject private var profile = UserProfileService.shared
    @State private var showRecordingOverlay   = false
    @State private var showRegistration       = false
    @State private var openMorningCheckIn     = false
    @State private var didRestoreFromCloud    = false

    var body: some View {
        ZStack(alignment: .bottom) {

            // ── Tabs ──────────────────────────────────────────────────
            TabView(selection: $env.selectedTab) {
                DashboardView()
                    .tag(0)
                CalendarView()
                    .tag(1)
                TimerView()
                    .environmentObject(env.timerViewModel)
                    .tag(2)
                CaptureView()
                    .tag(3)
                StatsView()
                    .tag(4)
                NavigationStack { SettingsView() }
                    .tag(5)
            }
            .toolbar(.hidden, for: .tabBar)
            .tint(Color.dsPrimary)

            // ── Tab bar ───────────────────────────────────────────────
            DSTabBar(selectedTab: $env.selectedTab)
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
        }
        .ignoresSafeArea(edges: .bottom)
        // Header kā ZStack overlay — garantēts izskats virs visa satura
        .overlay(alignment: .top) {
            GlobalHeader()
        }
        // Info overlay — redzams virs visa, ieskaitot header
        .overlay {
            if let config = env.infoConfig {
                InfoOverlayView(config: config) {
                    env.infoConfig = nil
                }
                .zIndex(200)
                .transition(.opacity)
                .animation(.spring(response: 0.35), value: env.infoConfig != nil)
            }
        }
        .fullScreenCover(isPresented: $showRegistration) {
            RegistrationView {
                showRegistration = false   // ← aizvēr cover
            }
        }
        .fullScreenCover(isPresented: $showRecordingOverlay) {
            RecordingOverlay()
        }
        .task {
            try? AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
            try? AVAudioSession.sharedInstance().setActive(true)
            _ = await env.notificationService.requestPermission()
            env.notificationService.setupCategories()
            checkIdeaCaptureFlag()
            processOverdueEvents()
            EventWidgetSync.sync(events: allEvents)
            if !profile.isRegistered {
                showRegistration = true
            }
            // Firebase: sign in anonymously on first launch (invisible to user)
            await env.authService.signInAnonymouslyIfNeeded()
        }
        .onChange(of: allEvents) { _, events in
            EventWidgetSync.sync(events: events)
            // Background cloud sync on data changes
            if env.authService.uid != nil {
                Task { [events] in
                    await env.cloudSync.syncAll(
                        logs:     Array(recentDayLogs.prefix(30)),
                        events:   events,
                        ideas:    allIdeas,
                        sessions: allSessions
                    )
                }
            }
        }
        .onChange(of: recentDayLogs) { _, logs in
            if let uid = env.authService.uid, !logs.isEmpty {
                Task { await FirestoreService.shared.syncDayLog(logs[0], uid: uid) }
            }
        }
        .onChange(of: env.authService.authState) { _, state in
            guard !didRestoreFromCloud, case .signedIn = state else { return }
            didRestoreFromCloud = true
            Task {
                await env.cloudSync.restoreFromCloud(
                    context:          context,
                    existingLogs:     recentDayLogs,
                    existingEvents:   allEvents,
                    existingIdeas:    allIdeas,
                    existingSessions: allSessions
                )
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                checkIdeaCaptureFlag()
                processOverdueEvents()
                // Re-sync on foreground (catches changes from other devices in future)
                if env.authService.uid != nil {
                    Task {
                        await env.cloudSync.syncAll(
                            logs:     Array(recentDayLogs.prefix(30)),
                            events:   allEvents,
                            ideas:    allIdeas,
                            sessions: allSessions
                        )
                    }
                }
            }
        }
        .sheet(isPresented: $env.showUpgradePrompt) {
            AccountUpgradeView()
                .environmentObject(env.authService)
        }
        .onOpenURL { url in
            if url.host == "active-activity" {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    env.selectedTab = 1
                    env.scrollToActivations = true
                }
                return
            }
            if url.host == "spark-water" {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    env.selectedTab   = 2
                    env.scrollToWater = true
                }
                return
            }
            guard url.host == "morning-checkin" else { return }
            // Dismiss morning card in widget
            let d     = UserDefaults(suiteName: "group.lv.devberg.sparkpulse") ?? .standard
            let today = ISO8601DateFormatter().string(from: Calendar.current.startOfDay(for: Date()))
            d.set(today, forKey: "widget_morning_dismissed_date")
            d.synchronize()
            WidgetCenter.shared.reloadTimelines(ofKind: "FocusLockHomeWidget")
            // Navigate to Spark + open morning check-in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                env.selectedTab    = 2
                openMorningCheckIn = true
            }
        }
        .sheet(isPresented: $openMorningCheckIn) {
            EveningCheckInView(recentLogs: Array(recentDayLogs.prefix(7)))
                .presentationBackground(Color.dsBackground)
                .presentationDragIndicator(.visible)
        }
    }

    private func checkIdeaCaptureFlag() {
        let defaults = UserDefaults(suiteName: "group.lv.devberg.sparkpulse")
        guard defaults?.bool(forKey: "captureIdea") == true else { return }
        defaults?.removeObject(forKey: "captureIdea")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            showRecordingOverlay = true
        }
    }

    /// Pēc pusnakts automātiski novirza nokavētos vienreizējos uzdevumus uz šodienu.
    /// Atkārtotiem notikumiem atiestata izpildīto statusu, ja tas nav atzīmēts šodien.
    private func processOverdueEvents() {
        let cal   = Calendar.current
        let today = cal.startOfDay(for: Date())

        for event in allEvents {
            if !event.repeatDays.isEmpty {
                // Routine — atiestatīt isDone ja nav izpildīts šodien
                if event.isDone, let dd = event.doneDate, !cal.isDateInToday(dd) {
                    event.isDone   = false
                    event.doneDate = nil
                }
            } else if event.type != .reminder && !event.isDone {
                // Vienreizējs uzdevums — pārcelt uz šodienu ja nokavēts
                if event.startTime < today {
                    let h = cal.component(.hour,   from: event.startTime)
                    let m = cal.component(.minute, from: event.startTime)
                    event.startTime = cal.date(bySettingHour: h, minute: m, second: 0, of: Date()) ?? Date()
                    if let et = event.endTime {
                        let eh = cal.component(.hour,   from: et)
                        let em = cal.component(.minute, from: et)
                        event.endTime = cal.date(bySettingHour: eh, minute: em, second: 0, of: Date())
                    }
                }
            }
        }
    }
}

// MARK: — Tab Bar

struct DSTabBar: View {
    @Binding var selectedTab: Int

    var body: some View {
        HStack(spacing: 0) {
            tabItem(icon: "square.grid.2x2.fill", label: "Dashboard", index: 0)
            tabItem(icon: "calendar",             label: "Calendar",  index: 1)
            tabItem(icon: "bolt.fill",            label: "Spark",     index: 2)
            tabItem(icon: "lightbulb.fill",       label: "Idea Box",  index: 3)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(.thickMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .overlay(
            RoundedRectangle(cornerRadius: 28)
                .strokeBorder(Color(hex: "1A1C1E").opacity(0.08), lineWidth: 1)
        )
        .shadow(color: Color(hex: "1A1C1E").opacity(0.12), radius: 20, y: 6)
    }

    private func tabItem(icon: String, label: String, index: Int) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selectedTab = index }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                Text(label.uppercased())
                    .font(.system(size: 9, weight: .medium))
                    .tracking(1.0)
            }
            .foregroundStyle(
                selectedTab == index ? Color.dsPrimary : Color(hex: "AEAEB2")
            )
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                selectedTab == index
                    ? Color.dsPrimary.opacity(0.1)
                    : Color.clear,
                in: RoundedRectangle(cornerRadius: 14)
            )
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: selectedTab)
    }
}
