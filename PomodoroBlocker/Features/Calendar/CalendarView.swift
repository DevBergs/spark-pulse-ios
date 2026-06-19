import SwiftUI
import SwiftData

// MARK: — CalendarView
// Apple-style calendar: month grid (collapsible to week) + day event list.

struct CalendarView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.modelContext) private var context
    @Query private var allEvents: [Event]
    @Query(sort: \QuickActivity.createdAt) private var quickActivities: [QuickActivity]
    @Query(sort: \DayLog.date, order: .reverse) private var dayLogs: [DayLog]

    @State private var selectedDate    = Calendar.current.startOfDay(for: Date())
    @State private var displayMonth    = Calendar.current.startOfDay(for: Date())
    @State private var showMonthGrid   = false
    @State private var libraryFilter: String      = ""  // "" = All categories
    @State private var activeRoutineID: UUID?     = nil
    @State private var isPausedRoutine: Bool      = false
    @State private var pausedElapsed: TimeInterval = 0   // elapsed when paused
    @State private var effectiveStart: Date       = Date() // adjusted for pauses

    @State private var showEditor       = false
    @State private var showDrawer       = false
    @State private var showLogUnplanned   = false
    @State private var showNewReminder    = false
    @State private var showNewTask        = false
    @State private var showNewRoutine     = false
    @State private var showQuickActivity  = false
    @State private var presetEventType: EventType? = nil
    @State private var editingEvent:   Event? = nil
    @State private var detailEvent:    Event? = nil
    @State private var movingEvent:    Event? = nil
    @State private var now             = Date()
    @State private var clockTimer:     Timer? = nil
    @State private var tick:           Date   = Date()  // for live quick-activity timers

    private let cal = Calendar.current

    // MARK: — Computed

    private var eventsOnSelected: [Event] {
        allEvents
            .filter { $0.isActive(on: selectedDate) }
            .sorted { $0.startTimeOn(selectedDate) < $1.startTimeOn(selectedDate) }
    }

    // Strict items only (tasks + reminders + focus) — for Calendar mode
    private var strictEventsOnSelected: [Event] {
        eventsOnSelected.filter { $0.type != .routine }
    }

    // Routines = Activation Library source
    private var allRoutines: [Event] {
        allEvents.filter { $0.type == .routine }
    }

    // Today Signals: routines active today, not done, sorted by state + energy match
    private var todaySignals: [Event] {
        let today = Calendar.current.startOfDay(for: Date())

        // Determine current state from activeMood OR latest DayLog morning energy
        let todayLog     = dayLogs.first { Calendar.current.isDate($0.date, inSameDayAs: Date()) }
        let morningEnergy = todayLog?.energyLevel ?? 3

        let currentState: String? = env.activeMood.map { mood -> String in
            switch mood {
            case .great, .motivated, .okay: return "locked_in"
            case .overthinking, .bored:     return "scattered"
            case .sad:                      return "flat"
            case .stressed, .angry:         return "overloaded"
            }
        } ?? (morningEnergy <= 2 ? "flat" : morningEnergy >= 4 ? "locked_in" : nil)

        // Hour of day for time-appropriate filtering
        let hour = Calendar.current.component(.hour, from: Date())

        return allRoutines
            // On-demand routines (no days set) always appear; day-specific only on their day
            .filter { ($0.repeatDays.isEmpty || $0.isActive(on: today)) && !$0.isDoneOn(today) }
            .filter { event in
                // Energy filter: don't suggest high-energy activations when flat/low energy
                if morningEnergy <= 2 && event.energyRequirement == 3 { return false }
                return true
            }
            .sorted { lhs, rhs in
                let lStateMatch = lhs.linkedState == currentState || lhs.linkedState == nil || lhs.linkedState == ""
                let rStateMatch = rhs.linkedState == currentState || rhs.linkedState == nil || rhs.linkedState == ""
                if lStateMatch != rStateMatch { return lStateMatch }
                // Morning: prefer morning-time activations
                let lTime = lhs.startTimeOn(today)
                let rTime = rhs.startTimeOn(today)
                let lHour = Calendar.current.component(.hour, from: lTime)
                let rHour = Calendar.current.component(.hour, from: rTime)
                let lClose = abs(lHour - hour)
                let rClose = abs(rHour - hour)
                if lClose != rClose { return lClose < rClose }
                return lTime < rTime
            }
            .prefix(8)
            .map { $0 }
    }

    // Activation Library grouped by category (respects libraryFilter)
    private var libraryByCategory: [(category: String, events: [Event])] {
        let source = libraryFilter.isEmpty
            ? allRoutines
            : allRoutines.filter { $0.activationCategory == libraryFilter }
        let cats = ActivationCategory.allCases.map(\.rawValue) + [""]
        var result: [(String, [Event])] = []
        for cat in cats {
            let items = source.filter { $0.activationCategory == cat }
            if !items.isEmpty { result.append((cat.isEmpty ? "Other" : cat, items)) }
        }
        return result
    }

    private var conflictingIDs: Set<UUID> {
        let ev = eventsOnSelected.filter { $0.endTime != nil }
        var res = Set<UUID>()
        for i in 0..<ev.count {
            for j in (i+1)..<ev.count {
                let aS = ev[i].startTimeOn(selectedDate), aE = ev[i].endTimeOn(selectedDate) ?? aS
                let bS = ev[j].startTimeOn(selectedDate), bE = ev[j].endTimeOn(selectedDate) ?? bS
                if aS < bE && aE > bS { res.insert(ev[i].id); res.insert(ev[j].id) }
            }
        }
        return res
    }

    private var monthDates: [Date] {
        let comps = cal.dateComponents([.year, .month], from: displayMonth)
        let first = cal.date(from: comps)!
        let weekday = cal.component(.weekday, from: first)
        let offset  = (weekday == 1 ? 6 : weekday - 2) // Mon-first offset
        let start   = cal.date(byAdding: .day, value: -offset, to: first)!
        return (0..<42).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }

    private var weekDates: [Date] {
        var comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: selectedDate)
        comps.weekday = 2 // Monday
        let monday = cal.date(from: comps)!
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: monday) }
    }

    // MARK: — Body

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            VStack(spacing: 0) {

                // ── Header ──────────────────────────────────────────
                calendarHeader
                    .padding(.top, 60)
                    .padding(.bottom, 4)

                // ── Date navigator (always visible) ──────────────────
                if showMonthGrid {
                    monthGrid.transition(.asymmetric(
                        insertion: .move(edge: .top).combined(with: .opacity),
                        removal:   .move(edge: .top).combined(with: .opacity)))
                } else {
                    weekStrip.transition(.asymmetric(
                        insertion: .move(edge: .bottom).combined(with: .opacity),
                        removal:   .move(edge: .bottom).combined(with: .opacity)))
                }
                Divider()
                    .background(Color.dsOutlineVariant.opacity(0.1))

                // ── Single unified scroll ────────────────────────────
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            activeNowSection.id("activeNow")
                            scheduledSection
                            todaySignalsSection
                            activationLibrarySection
                        }
                        .padding(.bottom, 120)
                    }
                    .onChange(of: env.scrollToActivations) { _, trigger in
                        guard trigger else { return }
                        withAnimation(.spring(response: 0.4)) {
                            proxy.scrollTo("activeNow", anchor: .top)
                        }
                        env.scrollToActivations = false
                    }
                    .onChange(of: env.openCalendarTab) { _, open in
                        guard open else { return }
                        withAnimation(.spring(response: 0.4)) {
                            proxy.scrollTo("scheduled", anchor: .top)
                        }
                        env.openCalendarTab = false
                    }
                }
            }

            // Drawer overlay
            if showDrawer {
                Color.black.opacity(0.25)
                    .ignoresSafeArea()
                    .onTapGesture { withAnimation(.spring(response: 0.35)) { showDrawer = false } }

                HStack(spacing: 0) {
                    drawerPanel
                        .frame(width: 260)
                        .transition(.move(edge: .leading))
                    Spacer()
                }
                .ignoresSafeArea()
            }
        }
        .background(Color.dsBackground.ignoresSafeArea())
        .gesture(DragGesture(minimumDistance: 40)
            .onEnded { v in
                let h = v.translation.width
                guard !showDrawer else {
                    if h < -60 { withAnimation(.spring(response: 0.35)) { showDrawer = false } }
                    return
                }
                if h > 60 {
                    withAnimation(.spring(response: 0.35)) { showDrawer = true }
                    return
                }
                if abs(h) > abs(v.translation.height) {
                    withAnimation(.spring(response: 0.35)) {
                        if showMonthGrid {
                            displayMonth = cal.date(byAdding: .month, value: h < 0 ? 1 : -1, to: displayMonth) ?? displayMonth
                        } else {
                            selectedDate = cal.date(byAdding: .day, value: h < 0 ? 7 : -7, to: selectedDate) ?? selectedDate
                        }
                    }
                }
            }
        )
        .onAppear {
            now = Date()
            clockTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in now = Date(); tick = Date() }
            // Restore active routine session after app kill/relaunch
            if activeRoutineID == nil,
               let qa = quickActivities.first(where: \.isActive),
               let start = qa.activeStartDate {
                activeRoutineID = allEvents.first(where: { $0.title == qa.title })?.id
                effectiveStart  = start
            }
        }
        .onDisappear { clockTimer?.invalidate(); clockTimer = nil }
        .sheet(isPresented: $showEditor, onDismiss: { editingEvent = nil }) {
            if let ev = editingEvent {
                Group {
                    if ev.type == .reminder {
                        NewReminderSheet(editing: ev)
                    } else if ev.type == .routine {
                        NewRoutineSheet(editing: ev)
                    } else {
                        NewTaskSheet(editing: ev)
                    }
                }
                .presentationBackground(Color.dsBackground)
                .presentationDragIndicator(.visible)
            }
        }
        .sheet(isPresented: $showNewReminder) {
            NewReminderSheet()
                .presentationBackground(Color.dsBackground)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showNewTask) {
            NewTaskSheet(defaultDate: selectedDate)
                .presentationBackground(Color.dsBackground)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showNewRoutine) {
            NewRoutineSheet()
                .presentationBackground(Color.dsBackground)
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $detailEvent) { event in
            EventDetailSheet(event: event, onDate: selectedDate, onActivate: { evt in
                activateRoutine(evt)
            })
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationBackground(Color.dsBackground)
        }
        .sheet(item: $movingEvent) { event in
            MoveEventSheet(event: event)
                .presentationDetents([.height(360)])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.dsBackground)
        }
        .sheet(isPresented: $showLogUnplanned) {
            LogUnplannedSheet()
                .presentationDetents([.height(440)])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.dsBackground)
        }
        .sheet(isPresented: $showQuickActivity) {
            QuickActivitySheet()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.dsBackground)
        }
    }

    // MARK: — Scheduled section (tasks + reminders for selected date)

    private var scheduledSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("YOUR PLAN")
                        .font(.system(size: 9, weight: .bold)).tracking(1.5)
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                    Text(cal.isDateInToday(selectedDate) ? "Today's commitments" :
                         selectedDate.formatted(.dateTime.weekday(.wide).day().month()))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.dsOnBackground)
                }
                Spacer()
                // Quick add button
                Menu {
                    Button { showNewTask     = true } label: { Label("New Task", systemImage: "checkmark.circle") }
                    Button { showNewReminder = true } label: { Label("New Reminder", systemImage: "bell") }
                    Button { showNewRoutine  = true } label: { Label("New Activation", systemImage: "bolt.fill") }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color.dsPrimary)
                        .frame(width: 28, height: 28)
                        .background(Color.dsPrimary.opacity(0.1), in: Circle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 10)

            if strictEventsOnSelected.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "calendar").font(.system(size: 13))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
                    Text("Nothing scheduled — free to choose from your activations below.")
                        .font(.system(size: 12)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                }
                .padding(.horizontal, 16).padding(.bottom, 12)
            } else {
                VStack(spacing: 4) {
                    ForEach(strictEventsOnSelected) { event in
                        eventRow(event)
                    }
                }
                .padding(.bottom, 8)
            }
        }
        .id("scheduled")
    }

    // MARK: — Routine activation (timer via QuickActivity infrastructure)

    private func activateRoutine(_ event: Event) {
        quickActivities.filter(\.isActive).forEach { stopQuickActivity($0) }
        let qa = QuickActivity(title: event.title,
                               icon: event.categoryEnum?.icon ?? "repeat",
                               colorIndex: event.colorIndex)
        let now = Date()
        qa.isActive        = true
        qa.activeStartDate = now
        context.insert(qa)
        activeRoutineID  = event.id
        isPausedRoutine  = false
        pausedElapsed    = 0
        effectiveStart   = now
        QuickActivitySync.save(title: qa.title, icon: qa.icon,
                               color: qa.color, start: now)
        env.notificationService.scheduleMovementReminders(activityTitle: event.title)
    }

    private func pauseRoutine() {
        guard !isPausedRoutine, let qa = quickActivities.first(where: \.isActive),
              let start = qa.activeStartDate else { return }
        pausedElapsed   += Date().timeIntervalSince(start)
        isPausedRoutine  = true
        QuickActivitySync.clear()           // widget shows nothing while paused
    }

    private func resumeRoutine() {
        guard isPausedRoutine, let qa = quickActivities.first(where: \.isActive) else { return }
        // Shift activeStartDate so elapsed continues correctly
        let newStart = Date().addingTimeInterval(-pausedElapsed)
        qa.activeStartDate = newStart
        effectiveStart     = newStart
        isPausedRoutine    = false
        QuickActivitySync.save(title: qa.title, icon: qa.icon,
                               color: qa.color, start: newStart)
    }

    private func deactivateRoutine(_ event: Event) {
        guard let qa = quickActivities.first(where: \.isActive) else { return }
        // Calculate real elapsed minus pauses
        let totalElapsed = isPausedRoutine
            ? pausedElapsed
            : pausedElapsed + Date().timeIntervalSince(qa.activeStartDate ?? Date())
        stopQuickActivity(qa)
        activeRoutineID = nil
        isPausedRoutine = false
        pausedElapsed   = 0
        let today = Calendar.current.startOfDay(for: Date())
        event.markDone(on: today)
        event.activationCount       += 1
        event.totalActivationSeconds += totalElapsed
        // Save completed session to calendar for history
        if totalElapsed > 30 {
            let start = Date().addingTimeInterval(-totalElapsed)
            let e = Event(title: event.title, startTime: start, endTime: Date(),
                          type: .task, notifyMins: 0, colorIndex: event.colorIndex)
            e.isDone = true; e.doneDate = Date()
            context.insert(e)
        }
    }

    // MARK: — Active Now section (top of Activations tab)

    private var activeNowSection: some View {
        // Combine: running QuickActivity (from Quick Activities) OR routine activation
        let runningQA     = quickActivities.first(where: \.isActive)
        let activeRoutine = activeRoutineID.flatMap { id in allRoutines.first { $0.id == id } }
        let title  = runningQA?.title  ?? activeRoutine?.title
        let icon   = runningQA?.icon   ?? activeRoutine?.categoryEnum?.icon ?? "repeat"
        let color  = runningQA.map { Color(hex: $0.color) }
                  ?? activeRoutine.map { Color(hex: $0.color) }
        let start  = runningQA?.activeStartDate

        return Group {
            if let title, let color, let _ = start {
                let accent = color
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 6) {
                        Circle().fill(accent).frame(width: 6, height: 6)
                        Text("ACTIVE NOW")
                            .font(.system(size: 9, weight: .bold)).tracking(1.5)
                            .foregroundStyle(accent)
                    }
                    .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 10)

                    HStack(spacing: 14) {
                        Image(systemName: icon)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(isPausedRoutine ? accent.opacity(0.45) : accent)
                            .frame(width: 48, height: 48)
                            .background(accent.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text(title)
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(Color.dsOnBackground)
                                if isPausedRoutine {
                                    Text("PAUSED")
                                        .font(.system(size: 8, weight: .bold)).tracking(1)
                                        .foregroundStyle(accent.opacity(0.6))
                                        .padding(.horizontal, 6).padding(.vertical, 2)
                                        .background(accent.opacity(0.1), in: Capsule())
                                }
                            }
                            if isPausedRoutine {
                                Text(formatElapsed(pausedElapsed))
                                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(accent.opacity(0.5))
                            } else {
                                Text(effectiveStart, style: .timer)
                                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(accent)
                            }
                        }

                        Spacer()

                        HStack(spacing: 8) {
                            // Pause / Resume (only for routine activations)
                            if activeRoutine != nil {
                                Button {
                                    if isPausedRoutine { resumeRoutine() } else { pauseRoutine() }
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                } label: {
                                    Image(systemName: isPausedRoutine ? "play.fill" : "pause.fill")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(accent)
                                        .frame(width: 36, height: 36)
                                        .background(accent.opacity(0.12), in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                            // Stop
                            Button {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                if let routine = activeRoutine {
                                    deactivateRoutine(routine)
                                } else if let qa = runningQA {
                                    stopQuickActivity(qa)
                                }
                            } label: {
                                Image(systemName: "stop.fill")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 36, height: 36)
                                    .background(accent, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(14)
                    .background(accent.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(accent.opacity(0.2), lineWidth: 1.5))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.spring(response: 0.4), value: quickActivities.first(where: \.isActive)?.id)
    }

    // MARK: — Today Signals section

    private var todaySignalsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("BUILD MOMENTUM")
                        .font(.system(size: 9, weight: .bold)).tracking(1.5)
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                    Text("Start with one of these")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.dsOnBackground)
                }
                Spacer()
                InfoButton { env.infoConfig = HelpContent.todaySignals }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            if todaySignals.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 16)).foregroundStyle(Color.dsSuccess)
                    Text("All done for now — or add activations to see suggestions here.")
                        .font(.system(size: 13)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                }
                .padding(.horizontal, 16).padding(.bottom, 8)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(todaySignals) { routine in
                            signalCard(routine)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 4)
                }
            }

            Divider().opacity(0.08).padding(.horizontal, 16).padding(.top, 4)
        }
    }

    private func signalCard(_ event: Event) -> some View {
        let today    = Calendar.current.startOfDay(for: Date())
        let isDone   = event.isDoneOn(today)
        let isActive = activeRoutineID == event.id
        let accent   = Color(hex: event.color)
        let cat      = event.categoryEnum

        return Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            withAnimation(.spring(response: 0.3)) {
                if isActive    { deactivateRoutine(event) }
                else if isDone { event.unmarkDone(on: today) }
                else           { activateRoutine(event) }
            }
        } label: {
            HStack(spacing: 10) {
                // Icon
                Image(systemName: isActive ? "stop.fill" : isDone ? "checkmark.circle.fill" : (cat?.icon ?? "repeat"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isDone ? Color.dsSuccess : isActive ? Color(hex: "E05C5C") : accent)
                    .frame(width: 30, height: 30)
                    .background(
                        isDone ? Color.dsSuccess.opacity(0.1) : isActive ? Color(hex: "E05C5C").opacity(0.1) : accent.opacity(0.1),
                        in: RoundedRectangle(cornerRadius: 8)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(event.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(isDone ? Color.dsOnSurfaceVariant.opacity(0.4) : Color.dsOnBackground)
                        .lineLimit(1)
                        .strikethrough(isDone)
                    if let dur = event.durationMinutes {
                        Text("\(dur) min")
                            .font(.system(size: 10))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                    }
                }

                Spacer(minLength: 4)

                // Compact play chip
                Text(isActive ? "■" : isDone ? "✓" : "▶")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(isDone ? Color.dsSuccess : isActive ? Color(hex: "E05C5C") : accent)
                    .frame(width: 26, height: 26)
                    .background(
                        isDone ? Color.dsSuccess.opacity(0.1) : isActive ? Color(hex: "E05C5C").opacity(0.1) : accent.opacity(0.12),
                        in: Circle()
                    )
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(width: 200)
            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .strokeBorder(isActive ? Color(hex: "E05C5C").opacity(0.3) : isDone ? Color.dsSuccess.opacity(0.2) : accent.opacity(0.12), lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .onLongPressGesture { detailEvent = event }
    }

    // MARK: — Activation Library section

    private var activationLibrarySection: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ACTIVATIONS")
                        .font(.system(size: 9, weight: .bold)).tracking(1.5)
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                    Text("Activate anytime")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.dsOnBackground)
                }
                Spacer()
                InfoButton { env.infoConfig = HelpContent.activationLibrary }
                Button { showDrawer = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color.dsPrimary)
                        .frame(width: 28, height: 28)
                        .background(Color.dsPrimary.opacity(0.1), in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 10)

            // Category filter chips
            if !allRoutines.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        libFilterChip("", label: "All")
                        ForEach(ActivationCategory.allCases, id: \.rawValue) { cat in
                            if allRoutines.contains(where: { $0.activationCategory == cat.rawValue }) {
                                libFilterChip(cat.rawValue, label: cat.rawValue)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.bottom, 12)
            }

            if allRoutines.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "arrow.triangle.branch")
                        .font(.system(size: 32)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.2))
                    Text("No activations yet")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                    Text("Tap + to create your first activation — morning reset, workout, focus block, or any recurring action.")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                ForEach(libraryByCategory, id: \.category) { group in
                    libraryGroup(group.category, events: group.events)
                }
            }
        }
    }

    private func libraryGroup(_ category: String, events: [Event]) -> some View {
        let catEnum = ActivationCategory(rawValue: category)
        return VStack(alignment: .leading, spacing: 0) {
            // Category header
            HStack(spacing: 6) {
                if let cat = catEnum {
                    Image(systemName: cat.icon)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color(hex: cat.color))
                }
                Text(category.uppercased())
                    .font(.system(size: 9, weight: .bold)).tracking(1.5)
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)

            VStack(spacing: 2) {
                ForEach(events) { event in
                    libraryRow(event)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
        }
    }

    private func libraryRow(_ event: Event) -> some View {
        let today    = Calendar.current.startOfDay(for: Date())
        let isDone   = event.isDoneOn(today)
        let isActive = activeRoutineID == event.id
        let accent   = Color(hex: event.color)
        return HStack(spacing: 12) {

            // Tap left area → open detail
            Button { detailEvent = event } label: {
                HStack(spacing: 12) {
                    Image(systemName: event.categoryEnum?.icon ?? "repeat")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isDone ? Color.dsSuccess : accent)
                        .frame(width: 38, height: 38)
                        .background(
                            isDone ? Color.dsSuccess.opacity(0.08) : accent.opacity(0.08),
                            in: RoundedRectangle(cornerRadius: 10)
                        )

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(event.title)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(isDone ? Color.dsOnSurfaceVariant.opacity(0.45) : Color.dsOnBackground)
                                .strikethrough(isDone, color: Color.dsOnSurfaceVariant.opacity(0.3))
                            if !event.energyLabel.isEmpty {
                                Text(event.energyIcon)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                            }
                        }
                        HStack(spacing: 8) {
                            if let dur = event.durationMinutes {
                                Text("\(dur) min")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                            }
                            if event.activationCount > 0 {
                                Text("×\(event.activationCount)")
                                    .font(.system(size: 10))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                            }
                            if let state = event.linkedState {
                                Text(stateEmoji(state))
                                    .font(.system(size: 11))
                            }
                        }
                    }
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // ▶ Quick-activate button (separate tap zone)
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(.spring(response: 0.3)) {
                    if isActive    { deactivateRoutine(event) }
                    else if isDone { event.unmarkDone(on: today) }
                    else           { activateRoutine(event) }
                }
            } label: {
                Image(systemName: isActive ? "stop.fill" : isDone ? "checkmark.circle.fill" : "play.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(isDone && !isActive ? Color.dsSuccess : .white)
                    .frame(width: 36, height: 36)
                    .background(
                        isActive ? Color(hex: "E05C5C") : isDone ? Color.dsSuccess.opacity(0.1) : accent,
                        in: Circle()
                    )
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.impact, trigger: isDone)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14)
            .strokeBorder(isDone ? Color.dsSuccess.opacity(0.2) : Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
    }

    private func libFilterChip(_ value: String, label: String) -> some View {
        let sel   = libraryFilter == value
        let cat   = ActivationCategory(rawValue: value)
        let color = cat.map { Color(hex: $0.color) } ?? Color.dsPrimary
        return Button {
            withAnimation(.spring(response: 0.25)) { libraryFilter = value }
        } label: {
            HStack(spacing: 5) {
                if let cat {
                    Image(systemName: cat.icon).font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(sel ? color : Color.dsOnSurfaceVariant.opacity(0.4))
                }
                Text(label)
                    .font(.system(size: 12, weight: sel ? .bold : .regular))
                    .foregroundStyle(sel ? color : Color.dsOnSurfaceVariant.opacity(0.55))
            }
            .padding(.horizontal, 11).padding(.vertical, 6)
            .background(sel ? color.opacity(0.1) : Color.dsSurfaceLow, in: Capsule())
            .overlay(Capsule().strokeBorder(sel ? color.opacity(0.3) : Color.dsOutlineVariant.opacity(0.15), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func stateEmoji(_ state: String) -> String {
        switch state {
        case "locked_in":   return "⚡"
        case "scattered":   return "🌀"
        case "flat":        return "🌫"
        case "overloaded":  return "🔥"
        default: return ""
        }
    }

    // MARK: — Drawer tab (left edge)


    // MARK: — Drawer panel

    private var drawerPanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 4) {
                Text("ADD TO PLAN")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.6)
                    .foregroundStyle(Color.dsPrimary.opacity(0.6))
                Text("What would you like to add?")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.dsOnBackground)
            }
            .padding(.horizontal, 20)
            .padding(.top, 60)
            .padding(.bottom, 24)

            // Menu items
            VStack(spacing: 8) {
                drawerItem(
                    icon: "bell.fill",
                    color: Color(hex: "FF8C00"),
                    title: "Reminder",
                    subtitle: "Time-based alert"
                ) {
                    withAnimation { showDrawer = false }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showNewReminder = true }
                }

                drawerItem(
                    icon: "checkmark.circle.fill",
                    color: Color(hex: "82C91E"),
                    title: "Task",
                    subtitle: "One-time item to complete"
                ) {
                    withAnimation { showDrawer = false }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showNewTask = true }
                }

                drawerItem(
                    icon: "bolt.fill",
                    color: Color(hex: "4A9EFF"),
                    title: "Activation",
                    subtitle: "Recurring action in your library"
                ) {
                    withAnimation { showDrawer = false }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showNewRoutine = true }
                }
            }
            .padding(.horizontal, 12)

            Divider()
                .padding(.horizontal, 12)
                .padding(.vertical, 12)

            // Quick Activity
            drawerItem(
                icon: "bolt.circle.fill",
                color: Color.dsPrimary,
                title: "Quick Activity",
                subtitle: "One-tap time tracker for recurring work"
            ) {
                withAnimation { showDrawer = false }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showQuickActivity = true }
            }
            .padding(.horizontal, 12)

            Divider()
                .padding(.horizontal, 12)
                .padding(.vertical, 12)

            // Log unplanned
            drawerItem(
                icon: "clock.badge.plus",
                color: Color(hex: "9B9EC7"),
                title: "Log what I did",
                subtitle: "Capture unplanned work done"
            ) {
                withAnimation { showDrawer = false }
                showLogUnplanned = true
            }
            .padding(.horizontal, 12)

            Spacer()
        }
        .frame(maxHeight: .infinity)
        .background(Color.dsBackground)
        .overlay(
            Rectangle()
                .fill(Color.dsOutlineVariant.opacity(0.12))
                .frame(width: 1),
            alignment: .trailing
        )
    }

    private func drawerItem(icon: String, color: Color, title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundStyle(color)
                    .frame(width: 44, height: 44)
                    .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.dsOnBackground)
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45))
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.2))
            }
            .padding(12)
            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    // MARK: — Header

    private var calendarHeader: some View {
        HStack(alignment: .center) {
            // Month + year title
            VStack(alignment: .leading, spacing: 2) {
                Text(monthYearLabel)
                    .font(.system(size: 22, weight: .bold, design: .serif))
                    .foregroundStyle(Color.dsOnBackground)
                if !cal.isDateInToday(selectedDate) {
                    Text(selectedDate.formatted(.dateTime.weekday(.wide).day().month()))
                        .font(.system(size: 11))
                        .foregroundStyle(Color.dsPrimary.opacity(0.7))
                } else {
                    Text("Today")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.dsPrimary.opacity(0.7))
                }
            }

            Spacer()

            HStack(spacing: 8) {
                // Today button
                if !cal.isDateInToday(selectedDate) {
                    Button {
                        withAnimation(.spring(response: 0.35)) {
                            selectedDate  = cal.startOfDay(for: Date())
                            displayMonth  = cal.startOfDay(for: Date())
                        }
                    } label: {
                        Text("Today")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color.dsPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.dsPrimary.opacity(0.1), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                // Month ↔ Week toggle
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                        showMonthGrid.toggle()
                        displayMonth = cal.date(from: cal.dateComponents([.year,.month], from: selectedDate))!
                    }
                } label: {
                    Image(systemName: showMonthGrid ? "rectangle.compress.vertical" : "rectangle.expand.vertical")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                        .frame(width: 36, height: 36)
                        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)

                // + opens the drawer menu
                Button {
                    withAnimation(.spring(response: 0.35)) { showDrawer.toggle() }
                } label: {
                    Image(systemName: showDrawer ? "xmark" : "plus")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.dsOnPrimary)
                        .frame(width: 36, height: 36)
                        .background(Color.dsPrimary, in: RoundedRectangle(cornerRadius: 10))
                        .shadow(color: Color.dsPrimary.opacity(0.3), radius: 6, y: 2)
                        .animation(.spring(response: 0.25), value: showDrawer)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 20)
    }

    private var monthYearLabel: String {
        let f = DateFormatter()
        f.dateFormat = "MMMM yyyy"
        return f.string(from: showMonthGrid ? displayMonth : selectedDate)
    }

    // MARK: — Month grid

    private var monthGrid: some View {
        VStack(spacing: 0) {
            // Weekday headers
            HStack(spacing: 0) {
                ForEach(["Mon","Tue","Wed","Thu","Fri","Sat","Sun"], id: \.self) { d in
                    Text(d)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 4)

            // Day cells — with month name label when month changes within the grid
            let rows = monthDates.chunks(of: 7)
            ForEach(Array(rows.enumerated()), id: \.offset) { rowIdx, week in
                // Show month name when a new month's 1st day appears in this week
                let monthChange = week.first(where: { cal.component(.day, from: $0) == 1 })
                if let pivot = monthChange {
                    let isFirstRow = rowIdx == 0
                    HStack {
                        Text(monthNameLabel(pivot))
                            .font(.system(size: isFirstRow ? 13 : 11,
                                          weight: isFirstRow ? .bold : .semibold))
                            .foregroundStyle(
                                cal.isDate(pivot, equalTo: displayMonth, toGranularity: .month)
                                ? Color.dsPrimary.opacity(0.8)
                                : Color.dsOnSurfaceVariant.opacity(0.35)
                            )
                            .padding(.leading, 10)
                            .padding(.top, isFirstRow ? 0 : 6)
                            .padding(.bottom, 2)
                        Spacer()
                    }
                }

                HStack(spacing: 0) {
                    ForEach(week, id: \.self) { date in
                        monthCell(date)
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 8)
    }

    private func monthNameLabel(_ date: Date) -> String {
        let f = DateFormatter()
        // Show year only when it differs from current year
        let showYear = cal.component(.year, from: date) != cal.component(.year, from: Date())
        f.dateFormat = showYear ? "MMMM yyyy" : "MMMM"
        return f.string(from: date)
    }

    @ViewBuilder
    private func monthCell(_ date: Date) -> some View {
        let isSelected   = cal.isDate(date, inSameDayAs: selectedDate)
        let isToday      = cal.isDateInToday(date)
        let inThisMonth  = cal.isDate(date, equalTo: displayMonth, toGranularity: .month)
        let events       = allEvents.filter { $0.isActive(on: date) }
        let eventColors  = Array(Set(events.map { $0.color })).prefix(3)

        Button {
            withAnimation(.spring(response: 0.25)) {
                selectedDate = date
                if !cal.isDate(date, equalTo: displayMonth, toGranularity: .month) {
                    displayMonth = cal.date(from: cal.dateComponents([.year,.month], from: date))!
                }
            }
        } label: {
            VStack(spacing: 3) {
                // Day number
                ZStack {
                    Circle()
                        .fill(isSelected ? Color.dsPrimary : isToday ? Color.dsPrimary.opacity(0.12) : Color.clear)
                        .frame(width: 28, height: 28)
                    Text("\(cal.component(.day, from: date))")
                        .font(.system(size: 13, weight: isToday || isSelected ? .bold : .regular))
                        .foregroundStyle(
                            isSelected ? Color.dsOnPrimary :
                            isToday    ? Color.dsPrimary :
                            inThisMonth ? Color.dsOnBackground :
                            Color.dsOnBackground.opacity(0.2)
                        )
                }

                // Event color dots
                if !events.isEmpty {
                    HStack(spacing: 2) {
                        ForEach(Array(eventColors.enumerated()), id: \.offset) { _, hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 4, height: 4)
                        }
                        if events.count > 3 {
                            Circle()
                                .fill(Color.dsOnSurfaceVariant.opacity(0.25))
                                .frame(width: 4, height: 4)
                        }
                    }
                } else {
                    Color.clear.frame(height: 6)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: — Week strip (collapsed mode)

    private var weekStrip: some View {
        HStack(spacing: 0) {
            ForEach(weekDates, id: \.self) { date in
                let isSelected = cal.isDate(date, inSameDayAs: selectedDate)
                let isToday    = cal.isDateInToday(date)
                let events     = allEvents.filter { $0.isActive(on: date) }

                Button {
                    withAnimation(.spring(response: 0.25)) { selectedDate = date }
                } label: {
                    VStack(spacing: 4) {
                        Text(shortWeekday(date))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(isSelected ? Color.dsPrimary : Color.dsOnSurfaceVariant.opacity(0.4))

                        ZStack {
                            Circle()
                                .fill(isSelected ? Color.dsPrimary : isToday ? Color.dsPrimary.opacity(0.1) : Color.clear)
                                .frame(width: 32, height: 32)
                            Text("\(cal.component(.day, from: date))")
                                .font(.system(size: 14, weight: isToday || isSelected ? .bold : .regular))
                                .foregroundStyle(isSelected ? Color.dsOnPrimary : isToday ? Color.dsPrimary : Color.dsOnBackground)
                        }

                        // Dot strip
                        HStack(spacing: 2) {
                            ForEach(Array(events.prefix(3).enumerated()), id: \.offset) { _, ev in
                                Circle().fill(Color(hex: ev.color)).frame(width: 4, height: 4)
                            }
                        }
                        .frame(height: 6)
                    }
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
    }

    // MARK: — Events list

    private var eventsList: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                // Day summary bar
                HStack(spacing: 12) {
                    let done  = eventsOnSelected.filter { $0.isDoneOn(selectedDate) }.count
                    let total = eventsOnSelected.count

                    Label("\(total) item\(total == 1 ? "" : "s")", systemImage: "calendar")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45))

                    if done > 0 {
                        Label("\(done) done", systemImage: "checkmark.circle.fill")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color.dsSuccess.opacity(0.7))
                    }

                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)

                Divider().opacity(0.06).padding(.horizontal, 20)

                // Event rows with time column
                ForEach(eventsOnSelected) { event in
                    eventRow(event)
                }

                // Quick Activities section
                if !quickActivities.isEmpty {
                    quickActivitiesSection
                }

                Color.clear.frame(height: 140)
            }
            .padding(.top, 4)
        }
    }

    @ViewBuilder
    private func eventRow(_ event: Event) -> some View {
        let isNowActive: Bool = {
            guard let end = event.endTimeOn(selectedDate) else { return false }
            return event.startTimeOn(selectedDate) <= now && now < end
        }()
        let hasConflict  = conflictingIDs.contains(event.id)
        let isDoneOnDate = event.isDoneOn(selectedDate)
        let accent       = hasConflict ? Color(hex: "F97316") : Color(hex: event.color)
        let checklistDoneCount = event.checklistDone.filter { $0 }.count

        Button { detailEvent = event } label: {
            HStack(spacing: 0) {

                // Time column
                VStack(alignment: .trailing, spacing: 2) {
                    Text(formatTime(event.startTimeOn(selectedDate)))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45))
                    if let end = event.endTimeOn(selectedDate) {
                        Text(formatTime(end))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
                    }
                }
                .frame(width: 46, alignment: .trailing)
                .padding(.trailing, 12)

                // Color bar
                RoundedRectangle(cornerRadius: 2)
                    .fill(accent)
                    .frame(width: 3)
                    .padding(.vertical, 8)

                // Content
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(event.title)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(isDoneOnDate ? Color.dsOnSurfaceVariant.opacity(0.4) : Color.dsOnBackground)
                                .strikethrough(isDoneOnDate, color: Color.dsOnSurfaceVariant.opacity(0.3))
                                .lineLimit(1)

                            if event.type == .routine {
                                Image(systemName: "repeat")
                                    .font(.system(size: 9))
                                    .foregroundStyle(accent.opacity(0.5))
                            }
                        }

                        HStack(spacing: 8) {
                            if !event.checklist.isEmpty {
                                HStack(spacing: 4) {
                                    Image(systemName: "checklist").font(.system(size: 9))
                                    Text("\(checklistDoneCount)/\(event.checklist.count)")
                                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                                }
                                .foregroundStyle(
                                    checklistDoneCount == event.checklist.count
                                    ? Color.dsSuccess.opacity(0.7)
                                    : Color.dsOnSurfaceVariant.opacity(0.4)
                                )
                            }
                            if hasConflict {
                                Label("overlap", systemImage: "exclamationmark.triangle")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(Color(hex: "F97316").opacity(0.7))
                            } else if isNowActive {
                                Text("IN PROGRESS")
                                    .font(.system(size: 9, weight: .bold)).tracking(0.8)
                                    .foregroundStyle(accent)
                            }
                        }
                    }

                    Spacer()

                    if isDoneOnDate {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(Color.dsSuccess)
                    } else {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.2))
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    isNowActive ? accent.opacity(0.05) : Color.dsSurfaceLow,
                    in: RoundedRectangle(cornerRadius: 14)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(
                            isNowActive ? accent.opacity(0.2) : Color.dsOutlineVariant.opacity(0.08),
                            lineWidth: isNowActive ? 1.5 : 1
                        )
                )
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 3)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button { editingEvent = event; showEditor = true } label: {
                Label("Edit", systemImage: "pencil")
            }
            Button { movingEvent = event } label: {
                Label("Move to…", systemImage: "arrow.right.circle")
            }
            Divider()
            Button("Delete", role: .destructive) { context.delete(event) }
        }
    }

    // MARK: — Empty state

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 40))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.12))
            VStack(spacing: 6) {
                Text("Nothing planned")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                Text("Tap + to add a task, reminder, or activation")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.2))
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: — Add button

    // MARK: — Quick Activities (inline in calendar)

    private var quickActivitiesSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Color.dsPrimary.opacity(0.5))
                Text("QUICK ACTIVITIES")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                Spacer()
                Button { showQuickActivity = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color.dsPrimary.opacity(0.5))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)

            ForEach(quickActivities) { act in
                quickActivityRow(act)
                    .padding(.horizontal, 16)
            }
        }
    }

    private func quickActivityRow(_ act: QuickActivity) -> some View {
        let active = act.isActive
        let color  = Color(hex: act.color)

        return HStack(spacing: 0) {
            // Time column (blank for quick activities)
            Color.clear.frame(width: 46).padding(.trailing, 12)

            // Row content
            HStack(spacing: 10) {
                Image(systemName: act.icon)
                    .font(.system(size: 13))
                    .foregroundStyle(active ? Color.dsOnPrimary : color)
                    .frame(width: 32, height: 32)
                    .background(active ? color : color.opacity(0.1),
                                in: RoundedRectangle(cornerRadius: 9))

                VStack(alignment: .leading, spacing: 2) {
                    Text(act.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.dsOnBackground)
                    if active {
                        Text(act.formattedElapsed())
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(color)
                            .id(tick)
                    } else {
                        Text("Quick activity")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                    }
                }

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.3)) {
                        if active { stopQuickActivity(act) }
                        else       { startQuickActivity(act) }
                    }
                } label: {
                    Image(systemName: active ? "stop.fill" : "play.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.dsOnPrimary)
                        .frame(width: 34, height: 34)
                        .background(active ? Color.red : color,
                                    in: RoundedRectangle(cornerRadius: 9))
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.impact, trigger: active)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(active ? color.opacity(0.06) : Color.dsSurfaceLow,
                        in: RoundedRectangle(cornerRadius: 13))
            .overlay(RoundedRectangle(cornerRadius: 13)
                .strokeBorder(active ? color.opacity(0.25) : Color.dsOutlineVariant.opacity(0.08),
                              lineWidth: active ? 1.5 : 1))
        }
        .padding(.vertical, 2)
    }

    private func startQuickActivity(_ act: QuickActivity) {
        quickActivities.filter(\.isActive).forEach { $0.isActive = false; $0.activeStartDate = nil }
        act.isActive        = true
        act.activeStartDate = Date()
        QuickActivitySync.save(title: act.title, icon: act.icon,
                               color: act.color, start: act.activeStartDate!)
        env.notificationService.scheduleMovementReminders(activityTitle: act.title)
    }

    private func stopQuickActivity(_ act: QuickActivity) {
        QuickActivitySync.clear()
        env.notificationService.cancelMovementReminders()
        let start = act.activeStartDate
        act.isActive        = false
        act.activeStartDate = nil
        guard let start else { return }
        let e = Event(title: act.title, startTime: start, endTime: Date(),
                      type: .task, notifyMins: 0, colorIndex: act.colorIndex)
        e.isDone   = true
        e.doneDate = Date()
        context.insert(e)
    }

    // MARK: — Helpers

    private func shortWeekday(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "EEE"
        return String(f.string(from: date).prefix(1))
    }

    private func formatTime(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    private func formatElapsed(_ elapsed: TimeInterval) -> String {
        let total = Int(elapsed)
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%d:%02d", m, s)
    }
}

// MARK: — Array chunk helper

private extension Array {
    func chunks(of size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map { Array(self[$0..<Swift.min($0+size, count)]) }
    }
}
