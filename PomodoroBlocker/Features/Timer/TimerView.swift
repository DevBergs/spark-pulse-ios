import SwiftUI
import SwiftData
import WidgetKit

struct TimerView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.modelContext) private var context
    @Query private var allEvents: [Event]

    @EnvironmentObject private var vm: TimerViewModel
    @Query(sort: \DayLog.date, order: .reverse) private var dayLogs: [DayLog]

    @State private var showSessionComplete   = false
    @State private var showSuccessOverlay    = false
    @State private var sessionQuality: Int?  = nil
    @State private var showPostDone          = false
    @State private var showSettings          = false
    @State private var showWorkPanel         = false
    @State private var welcomeBackMood:      String? = nil
    @State private var welcomeBackApp:       String? = nil
    @State private var showEveningCheckIn    = false

    // Today's log (nil = not yet logged today)
    private var todayLog: DayLog? {
        let today = Calendar.current.startOfDay(for: Date())
        return dayLogs.first { Calendar.current.isDate($0.date, inSameDayAs: today) }
    }

    private let cal = Calendar.current

    // Takes max of DayLog and widget quick-add so quick taps are never lost
    private var todayWater: Int {
        let logWater = todayLog?.waterGlasses ?? 0
        let d = UserDefaults(suiteName: "group.lv.devberg.sparkpulse") ?? .standard
        let today = ISO8601DateFormatter().string(from: cal.startOfDay(for: Date()))
        let widgetWater = d.string(forKey: "widget_water_date") == today
            ? d.integer(forKey: "widget_water_glasses") : 0
        return max(logWater, widgetWater)
    }

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            // ── Background ────────────────────────────────────────────
            Color.dsBackground.ignoresSafeArea()

            LuminaMeshBackground()
                .ignoresSafeArea()
                .opacity(vm.timerState == .idle ? 1.0 : 0.0)
                .animation(.easeInOut(duration: 0.6), value: vm.timerState)

            // ── Liquid fill (running/paused) ──────────────────────────
            if vm.timerState != .idle {
                TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: false)) { timeline in
                    let elapsed   = timeline.date.timeIntervalSinceReferenceDate
                    let cycleSecs = 3.0
                    let phase     = elapsed.truncatingRemainder(dividingBy: cycleSecs) / cycleSecs * (Double.pi * 2)
                    liquidCanvas(progress: vm.progress, phase: phase, paused: vm.timerState == .paused)
                }
                .ignoresSafeArea()
                .transition(.opacity)
                .animation(.easeInOut(duration: 0.5), value: vm.timerState)
            }

            // ── Node network (idle only) ──────────────────────────────
            if vm.timerState == .idle {
                NodeNetworkView()
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .animation(.easeInOut(duration: 0.6), value: vm.timerState)
            }

            // ── Content ───────────────────────────────────────────────
            VStack(spacing: 0) {

                Color.clear.frame(height: 60)

                if vm.timerState != .idle {
                    // ── RUNNING STATE ─────────────────────────────────
                    Spacer()

                    Text({
                        switch vm.sessionType {
                        case .work:       return "FOCUS SESSION"
                        case .shortBreak: return "SHORT BREAK"
                        case .longBreak:  return "LONG REST"
                        }
                    }())
                    .font(.system(size: 12, weight: .bold))
                    .tracking(3)
                    .foregroundStyle(topControlsOnLiquid
                        ? Color.white.opacity(0.7)
                        : Color.dsPrimary.opacity(0.55))
                    .padding(.bottom, 8)
                    .id(vm.sessionType)
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
                    .animation(.spring(response: 0.3), value: vm.sessionType)

                    timerDisplay
                        .padding(.horizontal, 16)

                    Spacer().frame(height: 16)
                    focusContextArea
                        .padding(.horizontal, 24)
                    Spacer()

                    if let event = vm.activeEvent,
                       (!event.checklist.isEmpty || !event.documentFilenames.isEmpty) {
                        workPlanButton(event: event)
                            .padding(.horizontal, 24)
                            .padding(.bottom, 16)
                    }

                    controlArea
                        .padding(.horizontal, 24)
                        .padding(.bottom, 110)

                } else {
                    // ── IDLE STATE — greeting first ───────────────────
                    idleGreetingContent
                }
            }
        }
        .colorScheme(vm.timerState == .idle ? .light : .dark)
        .navigationBarHidden(true)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { checkWelcomeBack() }
        }
        .onAppear {
            checkWelcomeBack()
            vm.onSessionSave = { session in context.insert(session) }
            if vm.shouldAutoResume {
                vm.shouldAutoResume = false
                vm.start()
            }
        }
        .onChange(of: vm.timerState) { _, newState in
            if newState == .completed {
                if vm.sessionType == .work {
                    withAnimation(.easeInOut(duration: 0.3)) { showSuccessOverlay = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                        withAnimation(.easeInOut(duration: 0.25)) { showSuccessOverlay = false }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            showSessionComplete = true
                        }
                    }
                } else {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        vm.transitionToNext()
                    }
                }
            }
        }
        .overlay {
            if showSuccessOverlay {
                SessionSuccessOverlay(event: vm.activeEvent) {
                    withAnimation(.easeInOut(duration: 0.25)) { showSuccessOverlay = false }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showSessionComplete = true
                    }
                }
                .transition(.opacity)
                .zIndex(20)
            }
        }
        .sheet(isPresented: $showSessionComplete, onDismiss: {
            vm.finalizeSession(quality: sessionQuality)
            sessionQuality = nil
            showPostDone = true
        }) {
            SessionCompleteView(
                sessionCount: vm.totalSessionsToday,
                xpGained:     env.gamificationService.lastSessionXP,
                activeEvent:  vm.activeEvent,
                selectedQuality: $sessionQuality
            )
            .presentationDetents([.height(360)])
            .presentationDragIndicator(.visible)
            .presentationBackground(Color.dsBackground)
        }
        .sheet(isPresented: $showPostDone) {
            PostDoneSheet(eventTitle: vm.activeEvent?.title ?? "Session") { photo, note in
                if let event = vm.activeEvent {
                    if let img = photo,
                       let jpeg = img.jpegData(compressionQuality: 0.8) {
                        let filename = "\(UUID().uuidString).jpg"
                        let url = Event.photoDirectory().appendingPathComponent(filename)
                        try? jpeg.write(to: url)
                        var updated = event.photoFilenames
                        updated.append(filename)
                        event.photoFilenames = updated
                    }
                    if !note.isEmpty {
                        event.notes = event.notes.isEmpty ? note : "\(event.notes)\n\n\(note)"
                    }
                }
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
            .presentationBackground(Color.dsBackground)
        }
        .sheet(isPresented: $showSettings) {
            NavigationStack { SettingsView() }
                .presentationBackground(Color.dsBackground)
        }
        .sheet(isPresented: $showWorkPanel) {
            if let event = vm.activeEvent {
                WorkPanelView(event: event)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(Color.dsBackground)
            }
        }
        .sheet(isPresented: $showEveningCheckIn) {
            EveningCheckInView(recentLogs: Array(dayLogs.prefix(7)))
                .presentationBackground(Color.dsBackground)
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: — Work plan button

    private func workPlanButton(event: Event) -> some View {
        let doneCount = event.checklistDone.filter { $0 }.count
        let total     = event.checklist.count
        let allDone   = total > 0 && doneCount == total

        return Button {
            showWorkPanel = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: allDone ? "checkmark.circle.fill" : "list.bullet.clipboard")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(allDone ? Color.dsSuccess : topControlsOnLiquid ? Color.white.opacity(0.8) : Color.dsPrimary)

                if total > 0 {
                    Text("\(doneCount)/\(total)")
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundStyle(allDone ? Color.dsSuccess : topControlsOnLiquid ? Color.white.opacity(0.8) : Color.dsPrimary)
                }

                if !event.documentFilenames.isEmpty {
                    Rectangle()
                        .fill((topControlsOnLiquid ? Color.white : Color.dsPrimary).opacity(0.2))
                        .frame(width: 1, height: 14)
                    Image(systemName: "doc.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(topControlsOnLiquid ? Color.white.opacity(0.6) : Color.dsPrimary.opacity(0.6))
                    Text("\(event.documentFilenames.count)")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(topControlsOnLiquid ? Color.white.opacity(0.6) : Color.dsPrimary.opacity(0.6))
                }

                Spacer()
                Text("Work Plan")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(topControlsOnLiquid ? Color.white.opacity(0.5) : Color.dsPrimary.opacity(0.5))
                Image(systemName: "chevron.up")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(topControlsOnLiquid ? Color.white.opacity(0.5) : Color.dsPrimary.opacity(0.5))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                topControlsOnLiquid
                    ? Color.white.opacity(0.12)
                    : Color.dsPrimary.opacity(0.07),
                in: RoundedRectangle(cornerRadius: 14)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(
                        topControlsOnLiquid ? Color.white.opacity(0.2) : Color.dsPrimary.opacity(0.15),
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(.plain)
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .animation(.spring(response: 0.4), value: vm.activeEvent?.id)
    }

    // MARK: — Idle greeting layout

    // MARK: — Up Next data

    private var upcomingEvents: [Event] {
        allEvents
            .filter { $0.isActive(on: Date()) && !$0.isDoneToday }
            .sorted { $0.startTimeOn(Date()) < $1.startTimeOn(Date()) }
            .prefix(3)
            .map { $0 }
    }

    private var todayTasksSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("UP NEXT")
                .font(.system(size: 9, weight: .bold))
                .tracking(2)
                .foregroundStyle(Color.dsOnBackground.opacity(0.25))
                .padding(.horizontal, 20)

            VStack(spacing: 1) {
                ForEach(Array(upcomingEvents.enumerated()), id: \.element.id) { i, event in
                    Button {
                        vm.activeEvent = event
                        vm.start()
                    } label: {
                        HStack(spacing: 12) {
                            // Color bar
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color(hex: event.color))
                                .frame(width: 3, height: 36)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(event.title)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.dsOnBackground)
                                    .lineLimit(1)
                                Text(event.timeDisplay)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45))
                            }

                            Spacer()

                            Image(systemName: "play.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.dsPrimary.opacity(0.5))
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.plain)

                    if i < upcomingEvents.count - 1 {
                        Divider()
                            .background(Color.dsOutlineVariant.opacity(0.12))
                            .padding(.leading, 32)
                    }
                }
            }
            .background(Color.dsOnBackground.opacity(0.04), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color.dsOutlineVariant.opacity(0.15), lineWidth: 1))
            .padding(.horizontal, 20)
        }
    }

    // MARK: — Idle routing

    private var idleGreetingContent: some View {
        Group {
            if let mood = env.activeMood {
                MoodPulseView(mood: mood)
                    .environmentObject(env)
                    .environmentObject(vm)
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
            } else {
                normalIdleContent
                    .transition(.opacity.combined(with: .move(edge: .leading)))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.82), value: env.activeMood?.rawValue)
    }

    private var normalIdleContent: some View {
        ScrollViewReader { proxy in
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {

                // ── Break CTA (pēc sesijas beigām) ───────────────────
                if vm.sessionType != .work {
                    VStack(spacing: 12) {
                        HStack(spacing: 8) {
                            Image(systemName: vm.sessionType == .longBreak ? "moon.fill" : "cup.and.saucer.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(Color.dsPrimary)
                            Text(vm.sessionType == .longBreak ? "LONG REST" : "SHORT BREAK")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(2)
                                .foregroundStyle(Color.dsPrimary)
                            Spacer()
                            Text(vm.sessionType == .longBreak
                                ? "\(vm.longBreakDuration / 60) min"
                                : "\(vm.shortBreakDuration / 60) min")
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                        }
                        Button { vm.start() } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 15, weight: .bold))
                                Text(vm.sessionType == .longBreak ? "Start long rest" : "Start break")
                                    .font(.system(size: 16, weight: .bold))
                                Spacer()
                                Text(vm.sessionType == .longBreak
                                    ? "\(vm.longBreakDuration / 60) min"
                                    : "\(vm.shortBreakDuration / 60) min")
                                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                    .opacity(0.7)
                            }
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 20)
                            .frame(height: 56)
                            .background(
                                LinearGradient(
                                    colors: [Color.dsPrimary, Color(hex: "E07000")],
                                    startPoint: .leading, endPoint: .trailing
                                ),
                                in: RoundedRectangle(cornerRadius: 18)
                            )
                            .shadow(color: Color.dsPrimary.opacity(0.3), radius: 16, y: 8)
                        }
                        .buttonStyle(.plain)
                        Button { vm.skipBreak() } label: {
                            Text("Skip break")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 32)
                }

                // ── Welcome back (pēc mood aktivitātes) ──────────────
                if let mood = welcomeBackMood {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(welcomeBackGreeting(mood: mood))
                            .font(.system(size: 28, weight: .bold, design: .serif))
                            .foregroundStyle(Color.dsOnBackground)
                        Text(welcomeBackSub(mood: mood, app: welcomeBackApp))
                            .font(.system(size: 14))
                            .foregroundStyle(Color.dsOnBackground.opacity(0.45))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .padding(.bottom, 8)
                    .animation(.easeInOut(duration: 0.3), value: welcomeBackMood)
                }

                // ── Daily insights + day log ──────────────────────────
                dailySparkSection
                    .padding(.bottom, 120)
            }
        }
        .onChange(of: env.scrollToWater) { _, trigger in
            guard trigger else { return }
            withAnimation(.spring(response: 0.5)) {
                proxy.scrollTo("hydration", anchor: .top)
            }
            env.scrollToWater = false
        }
        } // ScrollViewReader
    }

    // MARK: — Daily spark section (insights + day log)

    private var dailySparkSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Spacer().frame(height: welcomeBackMood == nil ? 24 : 8)

            // ── Motivācijas karte ────────────────────────────────────────
            MotivationCard()
                .padding(.horizontal, 20)

            // Section label
            HStack(spacing: 6) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.dsPrimary)
                Text("TODAY'S SPARK")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Color.dsPrimary)
            }
            .padding(.horizontal, 20)

            // Daily insight cards (2 per day, rotating)
            ForEach(todayInsights.indices, id: \.self) { i in
                insightCard(todayInsights[i])
                    .padding(.horizontal, 20)
            }

            // Divider
            Rectangle()
                .fill(Color.dsOutlineVariant.opacity(0.12))
                .frame(height: 1)
                .padding(.horizontal, 20)
                .padding(.vertical, 4)

            // Personal coach — appears after ≥ 7 day logs
            if dayLogs.count >= 7 {
                VStack(alignment: .leading, spacing: 8) {
                    Text("PERSONAL COACH")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                        .padding(.horizontal, 20)

                    PersonalCoachCard(logs: Array(dayLogs.prefix(30)))
                        .padding(.horizontal, 20)
                }
            }

            // Hydration tracker
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "drop.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color(hex: "4A9EFF").opacity(0.7))
                    Text("HYDRATION")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(Color(hex: "4A9EFF").opacity(0.7))
                }
                .padding(.horizontal, 20)

                HydrationView(
                    waterGlasses: todayWater,
                    waterGoal: 12,
                    onAddGlass: { addWaterGlass() }
                )
                .id("hydration")
                .padding(.horizontal, 20)
            }

            // Day log — always visible
            VStack(alignment: .leading, spacing: 8) {
                Text("MY DAY")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                    .padding(.horizontal, 20)

                eveningCheckInCard
                    .padding(.horizontal, 20)
            }
        }
    }

    // MARK: — Insight card (delegates to top-level InsightCardView)

    private func insightCard(_ insight: DailyInsight) -> some View {
        InsightCardView(insight: insight)
    }

    // todayInsights is now a module-level computed property on DailyInsight
    private var todayInsights: [DailyInsight] { DailyInsight.todaySelection() }

    // MARK: — Daily check-in card (3-phase)

    private var eveningCheckInCard: some View {
        let log        = todayLog
        let allDone    = log.map { $0.morningChecked && $0.middayChecked && $0.eveningChecked } ?? false
        let accentColor = allDone ? Color(hex: "82C91E") : Color(hex: "9B9EC7")

        return Button { showEveningCheckIn = true } label: {
            VStack(alignment: .leading, spacing: 12) {

                // Header row
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(accentColor.opacity(0.12))
                            .frame(width: 44, height: 44)
                        Text(allDone ? "✅" : currentPhaseEmoji)
                            .font(.system(size: 20))
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(allDone ? "Day complete" : "Daily Check-in")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color.dsOnBackground)
                        Text(allDone
                            ? "All 3 phases logged. Tap to view summary."
                            : "Log your \(currentPhaseName) snapshot now."
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                        .lineLimit(1)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(accentColor.opacity(0.4))
                }

                // Phase progress dots
                HStack(spacing: 0) {
                    ForEach(CheckInPhase.allCases) { phase in
                        phaseDot(phase: phase, log: log)
                        if phase != .evening {
                            Rectangle()
                                .fill(Color.dsOutlineVariant.opacity(0.2))
                                .frame(height: 1)
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
                .padding(.horizontal, 4)
            }
            .padding(16)
            .background(accentColor.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18)
                .strokeBorder(accentColor.opacity(allDone ? 0.3 : 0.2), lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }

    private func phaseDot(phase: CheckInPhase, log: DayLog?) -> some View {
        let done: Bool = {
            guard let log else { return false }
            switch phase {
            case .morning: return log.morningChecked
            case .midday:  return log.middayChecked
            case .evening: return log.eveningChecked
            }
        }()
        let isCurrent = phase.rawValue == currentPhase

        return VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(done ? Color(hex: "82C91E") : isCurrent ? Color.dsPrimary.opacity(0.15) : Color.dsOutlineVariant.opacity(0.15))
                    .frame(width: 22, height: 22)
                if done {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                } else {
                    Text(phase.emoji)
                        .font(.system(size: 11))
                }
            }
            Text(phase.label)
                .font(.system(size: 9, weight: isCurrent ? .semibold : .regular))
                .foregroundStyle(done ? Color(hex: "82C91E") : isCurrent ? Color.dsPrimary : Color.dsOnSurfaceVariant.opacity(0.35))
        }
    }

    private var currentPhase: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "morning" }
        if hour < 17 { return "midday" }
        return "evening"
    }

    private var currentPhaseName: String {
        switch currentPhase {
        case "morning": return "morning"
        case "midday":  return "midday"
        default:        return "evening"
        }
    }

    private var currentPhaseEmoji: String {
        switch currentPhase {
        case "morning": return "🌅"
        case "midday":  return "☀️"
        default:        return "🌆"
        }
    }

    // MARK: — Greeting helpers

    // MARK: — Welcome back detection

    private func checkWelcomeBack() {
        let d = UserDefaults.standard
        guard d.bool(forKey: "mood_return_pending"),
              let returnTime = d.object(forKey: "mood_return_time") as? Date,
              Date().timeIntervalSince(returnTime) > 5 * 60  // min 5 min passed
        else { return }

        welcomeBackMood = d.string(forKey: "mood_return_mood")
        welcomeBackApp  = d.string(forKey: "mood_return_app")
        env.notificationService.clearMoodReturnState()

        // Auto-clear welcome back after 30 min
        DispatchQueue.main.asyncAfter(deadline: .now() + 30 * 60) {
            withAnimation { self.welcomeBackMood = nil; self.welcomeBackApp = nil }
        }
    }

    private func welcomeBackGreeting(mood: String) -> String {
        switch mood {
        case "sad":          return "Welcome back."
        case "stressed":     return "Welcome back."
        case "angry":        return "Welcome back."
        case "bored":        return "Good to have you back."
        case "overthinking": return "Mind a bit clearer?"
        default:             return "Welcome back."
        }
    }

    private func welcomeBackSub(mood: String, app: String?) -> String {
        let appStr = app.map { " from \($0)" } ?? ""
        switch mood {
        case "sad":          return "Hope the run helped\(appStr). Your plan is still here."
        case "stressed":     return "Feeling calmer? Start small — one task at a time."
        case "angry":        return "Energy spent well\(appStr). Ready to focus now?"
        case "bored":        return "Good connection made\(appStr)? Let's turn that into progress."
        case "overthinking": return "Walk done. Now let's do just one thing."
        default:             return "Your tasks are still here when you're ready."
        }
    }

    private var currentGreeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:  return "Good morning."
        case 12..<17: return "Good afternoon."
        case 17..<22: return "Good evening."
        default:      return "Good night."
        }
    }

    private static let motivations = [
        "Let's make today count.",
        "One session at a time.",
        "Deep work wins the day.",
        "Stay focused, stay ahead.",
        "Build the momentum.",
        "Small steps, big results.",
        "You've got this.",
        "Flow state awaits.",
        "Make the hours matter.",
        "Every session adds up.",
    ]

    private var currentMotivation: String {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        return Self.motivations[day % Self.motivations.count]
    }

    private var totalWorkMinutes: Int {
        vm.sessionsBeforeLongBreak * max(1, vm.workDuration / 60)
    }

    private var doneWorkMinutes: Int {
        vm.totalSessionsToday * max(1, vm.workDuration / 60)
    }

    private var workTimeLabel: String {
        let total = totalWorkMinutes
        let done  = doneWorkMinutes
        let left  = max(0, total - done)

        if vm.timerState == .idle {
            return total >= 60
                ? "\(total / 60)h \(total % 60 == 0 ? "" : "\(total % 60)m ") focus"
                : "\(total)m focus"
        } else {
            return left >= 60
                ? "\(left / 60)h \(left % 60 == 0 ? "" : "\(left % 60)m ") left"
                : "\(left)m left"
        }
    }

    private var sessionCapsules: some View {
        let durationMins = max(1, vm.workDuration / 60)
        let total        = max(1, totalWorkMinutes / durationMins)
        let completed    = vm.totalSessionsToday
        let maxDots      = min(total, 10)

        return VStack(spacing: 6) {
            HStack(spacing: 6) {
                ForEach(0..<maxDots, id: \.self) { i in
                    WorkDot(filled: i < completed, onLiquid: topControlsOnLiquid)
                }
                if total > 10 {
                    Text("+\(total - 10)")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(topControlsOnLiquid
                            ? Color.white.opacity(0.35)
                            : Color.dsOnBackground.opacity(0.25))
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.65), value: completed)

            Text(workTimeLabel)
                .font(.system(size: 9, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(topControlsOnLiquid
                    ? Color.white.opacity(0.5)
                    : Color.dsPrimary.opacity(0.45))
                .contentTransition(.numericText())
                .animation(.spring(response: 0.3), value: doneWorkMinutes)
        }
    }

    // MARK: — Liquid Canvas

    private var topControlsOnLiquid: Bool {
        let fillRatio: Double = vm.timerState == .idle
            ? 0.65
            : max(0.04, 1.0 - vm.progress)
        return fillRatio > 0.82
    }

    private var isTextSubmerged: Bool {
        vm.timerState != .idle && vm.progress > 0.65
    }

    private func liquidCanvas(progress: Double, phase: Double, paused: Bool) -> some View {
        GeometryReader { _ in
            Canvas { ctx, size in
                let fillRatio = max(0.04, min(0.97, 1.0 - progress))
                let surfaceY  = size.height * (1.0 - fillRatio)
                let amplitude = paused ? 4.0 : 18.0

                var path  = Path()
                var first = true
                for x in stride(from: 0.0, through: size.width, by: 1.5) {
                    let y = surfaceY + amplitude * sin(x / size.width * Double.pi * 4.0 + phase)
                    if first { path.move(to: CGPoint(x: x, y: y)); first = false }
                    else      { path.addLine(to: CGPoint(x: x, y: y)) }
                }
                path.addLine(to: CGPoint(x: size.width, y: size.height))
                path.addLine(to: CGPoint(x: 0,          y: size.height))
                path.closeSubpath()

                ctx.fill(path, with: .linearGradient(
                    Gradient(stops: [
                        .init(color: Color(hex: "FFD580").opacity(paused ? 0.6 : 1.0), location: 0.0),
                        .init(color: Color(hex: "FF8C00").opacity(paused ? 0.6 : 1.0), location: 0.45),
                        .init(color: Color(hex: "E05A00").opacity(paused ? 0.6 : 1.0), location: 1.0),
                    ]),
                    startPoint: CGPoint(x: size.width / 2, y: surfaceY),
                    endPoint:   CGPoint(x: size.width / 2, y: size.height)
                ))
            }
        }
    }

    // MARK: — Timer display

    private var timerDisplay: some View {
        VStack(spacing: 0) {
            TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: false)) { tl in
                let elapsed   = tl.date.timeIntervalSinceReferenceDate
                let cycleSecs = vm.timerState == .idle ? 12.0 : 3.0
                let phase     = elapsed.truncatingRemainder(dividingBy: cycleSecs) / cycleSecs * (Double.pi * 2)
                let fillRatio = CGFloat(vm.timerState == .idle
                    ? 0.65
                    : max(0.04, min(0.97, 1.0 - vm.progress)))

                GeometryReader { geo in
                    let globalMinY  = geo.frame(in: .global).minY
                    let screenH     = UIScreen.main.bounds.height
                    let surfaceGlob = screenH * (1.0 - fillRatio)
                    let amplitude   = vm.timerState == .paused ? 4.0 : 18.0
                    let waveMidY    = surfaceGlob + amplitude * sin(phase)
                    let splitY      = waveMidY - globalMinY

                    let timeFont  = Font.system(size: 112, weight: .black, design: .rounded)
                    let timeText  = vm.timeString
                    let textColor = vm.timerState == .idle
                        ? Color.dsOnBackground
                        : Color.dsOnBackground

                    ZStack {
                        Text(timeText)
                            .font(timeFont).monospacedDigit().tracking(-4)
                            .minimumScaleFactor(0.75).lineLimit(1)
                            .foregroundStyle(textColor)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                            .padding(.horizontal, 20)
                            .mask(alignment: .top) {
                                VStack(spacing: 0) {
                                    Color.black.frame(height: max(0, splitY))
                                    Color.clear.frame(maxHeight: .infinity)
                                }
                                .frame(width: geo.size.width, height: geo.size.height)
                            }

                        Text(timeText)
                            .font(timeFont).monospacedDigit().tracking(-4)
                            .minimumScaleFactor(0.75).lineLimit(1)
                            .foregroundStyle(textColor)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                            .padding(.horizontal, 20)
                            .mask(alignment: .top) {
                                VStack(spacing: 0) {
                                    Color.clear.frame(height: max(0, splitY))
                                    Color.black.frame(maxHeight: .infinity)
                                }
                                .frame(width: geo.size.width, height: geo.size.height)
                            }
                    }
                    .contentTransition(.numericText())
                }
                .frame(height: 128)
            }

            // Event title below digits
            if let event = vm.activeEvent {
                Text(event.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(isTextSubmerged
                        ? Color.white.opacity(0.65)
                        : Color.dsOnSurfaceVariant.opacity(0.5))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: — Focus context (below timer, completed only)

    private var focusContextArea: some View {
        Group {
            if vm.timerState == .completed {
                completedCard
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: vm.timerState)
    }

    private var completedCard: some View {
        let sessionsLeft = max(0, vm.sessionsBeforeLongBreak - vm.sessionCount)
        let isPaused     = vm.timerState == .paused

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Circle()
                    .fill(isPaused ? Color.dsOnSurfaceVariant.opacity(0.4) : Color.dsPrimary)
                    .frame(width: 6, height: 6)
                    .shadow(color: isPaused ? .clear : Color.dsPrimary.opacity(0.8), radius: 4)
                Text(isPaused ? "PAUSED" : "DONE")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(2)
                    .foregroundStyle(isPaused ? Color.dsOnSurfaceVariant.opacity(0.4) : Color.dsPrimary)
                Spacer()
            }

            if let event = vm.activeEvent {
                Text(event.title)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.dsOnBackground)
                    .lineLimit(1)
            }

            HStack(spacing: 6) {
                Text("Session \(vm.totalSessionsToday)")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                Text("·")
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.2))
                Text("\(sessionsLeft) to long break")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color.dsPrimary.opacity(0.22), lineWidth: 1.5)
        )
    }

    // MARK: — Water

    private func addWaterGlass() {
        let newCount = min(todayWater + 1, 20)
        if let log = todayLog {
            log.waterGlasses = newCount
        } else {
            // No morning check-in yet — create minimal DayLog so water persists across days
            let log = DayLog(date: cal.startOfDay(for: Date()), waterGlasses: newCount)
            context.insert(log)
        }
        let d = UserDefaults(suiteName: "group.lv.devberg.sparkpulse") ?? .standard
        let today = ISO8601DateFormatter().string(from: cal.startOfDay(for: Date()))
        d.set(newCount, forKey: "widget_water_glasses")
        d.set(today,    forKey: "widget_water_date")
        d.synchronize()
        WidgetCenter.shared.reloadTimelines(ofKind: "FocusLockHomeWidget")
    }

    // MARK: — Helpers

    private func hourMinute(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "H:mm"
        return f.string(from: date)
    }

    // MARK: — Controls (running / paused)

    private var controlArea: some View {
        VStack(spacing: 14) {
            Button {
                switch vm.timerState {
                case .running:   vm.pause()
                case .paused:    vm.resume()
                case .completed: break   // waiting for sheet dismiss → finalizeSession
                case .idle:      vm.start()
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: mainButtonIcon)
                        .font(.system(size: 16, weight: .black))
                    Text(mainButtonLabel)
                        .font(.system(size: 17, weight: .black))
                        .tracking(2)
                }
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .background(
                    LinearGradient(
                        colors: [Color.dsPrimary, Color(hex: "E07000")],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 32))
                .shadow(color: Color.dsPrimary.opacity(0.38), radius: 20, y: 10)
                .overlay(RoundedRectangle(cornerRadius: 32).strokeBorder(Color.white.opacity(0.25), lineWidth: 1))
                .opacity(vm.timerState == .completed ? 0.5 : 1.0)
            }
            .disabled(vm.timerState == .completed)
            .scaleEffect(vm.timerState == .running ? 1.0 : 0.96)
            .animation(.spring(response: 0.3, dampingFraction: 0.4), value: vm.timerState)

            HStack(spacing: 12) {
                Spacer()
                liquidSecondaryButton(icon: "xmark", label: "END") { vm.endSession() }
                    .frame(maxWidth: 140)
                if vm.sessionType != .work {
                    liquidSecondaryButton(icon: "forward.end.fill", label: "SKIP") { vm.skipBreak() }
                        .frame(maxWidth: 140)
                }
                Spacer()
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.95)))
    }

    private var mainButtonIcon: String {
        switch vm.timerState {
        case .running:   return "pause.fill"
        case .completed: return "checkmark"
        default:         return "play.fill"
        }
    }

    private var mainButtonLabel: String {
        switch vm.timerState {
        case .running:   return "PAUSE"
        case .completed: return "DONE"
        case .paused:    return "RESUME"
        case .idle:
            return vm.sessionType == .work ? "START" : "START BREAK"
        }
    }

    @ViewBuilder
    private func liquidSecondaryButton(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.9))
                Text(label)
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(Color.white.opacity(0.7))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}


// MARK: — Work Dot

struct WorkDot: View {
    let filled: Bool
    let onLiquid: Bool

    @State private var didFill  = false
    @State private var bouncing = false

    var body: some View {
        ZStack {
            if filled && onLiquid {
                Circle()
                    .fill(Color.white.opacity(0.15))
                    .frame(width: 16, height: 16)
                    .scaleEffect(bouncing ? 1.6 : 1.0)
                    .opacity(bouncing ? 0 : 1)
            }

            Circle()
                .fill(filled
                    ? (onLiquid ? Color.white : Color.dsPrimary)
                    : (onLiquid ? Color.white.opacity(0.2) : Color.dsPrimary.opacity(0.15)))
                .frame(width: 9, height: 9)
                .scaleEffect(didFill ? 1.0 : (filled ? 0.4 : 1.0))
                .shadow(
                    color: filled
                        ? (onLiquid ? Color.white.opacity(0.5) : Color.dsPrimary.opacity(0.5))
                        : .clear,
                    radius: filled ? 4 : 0
                )
        }
        .frame(width: 16, height: 16)
        .onChange(of: filled) { _, newFilled in
            guard newFilled else { return }
            withAnimation(.spring(response: 0.25, dampingFraction: 0.4)) {
                didFill  = true
                bouncing = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                withAnimation(.easeOut(duration: 0.3)) { bouncing = false }
            }
        }
        .onAppear { didFill = filled }
    }
}


// MARK: — Session Success Overlay

struct SessionSuccessOverlay: View {
    let event: Event?
    var onTap: () -> Void

    private static let accent = Color.dsSuccess

    var body: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture { onTap() }

            VStack(spacing: 20) {
                ZStack {
                    Circle()
                        .fill(Self.accent.opacity(0.15))
                        .frame(width: 72, height: 72)
                    Image(systemName: "checkmark")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(Self.accent)
                }

                VStack(spacing: 6) {
                    Text("Session complete!")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Color.dsOnBackground)
                    if let title = event?.title {
                        Text(title)
                            .font(.system(size: 14))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.55))
                    }
                }
            }
            .padding(32)
            .background(Color.dsBackground, in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Self.accent.opacity(0.18), lineWidth: 1))
            .padding(.horizontal, 40)
        }
    }
}


// MARK: — Session Complete Sheet

struct SessionCompleteView: View {
    let sessionCount: Int
    let xpGained:     Int
    let activeEvent:  Event?
    @Binding var selectedQuality: Int?
    @Environment(\.dismiss) private var dismiss

    @State private var checkStates: [Bool] = []

    private let ratings: [(emoji: String, label: String, value: Int)] = [
        ("😵", "Scattered", 2),
        ("😐", "Okay",      4),
        ("🔥", "Locked in", 5),
    ]

    var body: some View {
        VStack(spacing: 0) {

            // Header
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(Color.dsPrimary.opacity(0.12))
                        .frame(width: 52, height: 52)
                    Image(systemName: "checkmark")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Color.dsPrimary)
                }
                Text(headline)
                    .font(.system(size: 24, weight: .bold, design: .serif))
                    .foregroundStyle(Color.dsOnBackground)
                Text("\(sessionCount) session\(sessionCount == 1 ? "" : "s") today")
                    .font(.caption)
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                if xpGained > 0 {
                    Text("+\(xpGained) XP")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.dsSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color.dsSecondary.opacity(0.12), in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.dsSecondary.opacity(0.2), lineWidth: 1))
                }
            }
            .padding(.top, 24)
            .padding(.bottom, 20)

            // Focus quality rating
            VStack(spacing: 10) {
                Text("HOW FOCUSED WERE YOU?")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))

                HStack(spacing: 12) {
                    ForEach(ratings, id: \.value) { r in
                        Button {
                            withAnimation(.spring(response: 0.25)) {
                                selectedQuality = selectedQuality == r.value ? nil : r.value
                            }
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        } label: {
                            VStack(spacing: 4) {
                                Text(r.emoji).font(.system(size: 28))
                                    .scaleEffect(selectedQuality == r.value ? 1.15 : 1.0)
                                Text(r.label)
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(selectedQuality == r.value
                                        ? Color.dsPrimary
                                        : Color.dsOnSurfaceVariant.opacity(0.4))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                selectedQuality == r.value
                                    ? Color.dsPrimary.opacity(0.10)
                                    : Color.dsSurfaceLow,
                                in: RoundedRectangle(cornerRadius: 14)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .strokeBorder(
                                        selectedQuality == r.value
                                            ? Color.dsPrimary.opacity(0.3)
                                            : Color.dsOutlineVariant.opacity(0.1),
                                        lineWidth: 1
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                        .animation(.spring(response: 0.25), value: selectedQuality)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)

            // Checklist (if event has one)
            if let event = activeEvent, !event.checklist.isEmpty {
                VStack(spacing: 8) {
                    Text("CHECKLIST — \(event.title.uppercased())")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))

                    VStack(spacing: 0) {
                        ForEach(event.checklist.indices, id: \.self) { i in
                            HStack(spacing: 10) {
                                Button {
                                    if i < checkStates.count {
                                        withAnimation(.spring(response: 0.2)) {
                                            checkStates[i].toggle()
                                        }
                                    }
                                } label: {
                                    Image(systemName: (i < checkStates.count && checkStates[i])
                                        ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 16))
                                        .foregroundStyle(
                                            (i < checkStates.count && checkStates[i])
                                                ? Color.dsSuccess
                                                : Color.dsSecondary.opacity(0.6)
                                        )
                                }
                                .buttonStyle(.plain)

                                Text(event.checklist[i])
                                    .font(.system(size: 14))
                                    .foregroundStyle(Color.dsOnBackground)
                                    .lineLimit(1)
                                Spacer()
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            if i < event.checklist.count - 1 {
                                Divider()
                                    .background(Color.dsOutlineVariant.opacity(0.1))
                                    .padding(.leading, 44)
                            }
                        }
                    }
                    .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(Color.dsOutlineVariant.opacity(0.12), lineWidth: 1))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }

            Text("Swipe down to continue")
                .font(.system(size: 10, weight: .medium))
                .tracking(0.5)
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
                .padding(.bottom, 20)
        }
        .onAppear {
            if let event = activeEvent {
                checkStates = Array(repeating: false, count: event.checklist.count)
            }
        }
    }

    private var headline: String {
        switch sessionCount {
        case 1:  return "First one done."
        case 2:  return "Two down."
        case 3:  return "One more to go."
        case 4:  return "Four. Perfect."
        default: return "Well done."
        }
    }
}

#Preview("Timer") {
    NavigationStack { TimerView() }
        .environmentObject(AppEnvironment())
}
