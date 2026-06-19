import SwiftUI
import SwiftData
import WidgetKit

// MARK: — DashboardView

struct DashboardView: View {
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var env: AppEnvironment
    @Query(sort: \Event.startTime) private var allEvents: [Event]
    @Query(sort: \IdeaItem.createdAt, order: .reverse) private var ideas: [IdeaItem]
    @Query(sort: \DayLog.date, order: .reverse) private var dayLogs: [DayLog]

    @State private var selectedState: BrainState? = nil
    @State private var selectedMicro: MicroState? = nil
    @State private var showRecovery:  Bool        = false

    private let cal = Calendar.current

    // Today's water — takes max of DayLog and widget quick-add
    private var todayWater: Int {
        let logWater = todayLog?.waterGlasses ?? 0
        let d = UserDefaults(suiteName: "group.lv.devberg.sparkpulse") ?? .standard
        let today = ISO8601DateFormatter().string(from: cal.startOfDay(for: Date()))
        let widgetWater = d.string(forKey: "widget_water_date") == today
            ? d.integer(forKey: "widget_water_glasses") : 0
        return max(logWater, widgetWater)
    }

    private var todayLog: DayLog? {
        dayLogs.first { cal.isDate($0.date, inSameDayAs: Date()) }
    }

    // MARK: — Today

    private var todayEvents: [Event] {
        allEvents.filter { $0.isActive(on: Date()) }
    }
    private var doneToday: [Event] {
        todayEvents.filter { $0.isDoneToday }
    }
    private var overdueToday: [Event] {
        todayEvents.filter { $0.isOverdue(on: Date()) }
    }
    private var upcomingToday: [Event] {
        todayEvents
            .filter { !$0.isDoneToday && !$0.isOverdue(on: Date()) }
            .sorted { $0.startTimeOn(Date()) < $1.startTimeOn(Date()) }
    }
    private var progressFraction: Double {
        guard !todayEvents.isEmpty else { return 0 }
        return min(1.0, Double(doneToday.count) / Double(todayEvents.count))
    }

    // MARK: — Best day reference

    // Best day = highest mood + energy score from last 14 days (excl. today)
    private var bestRecentLog: DayLog? {
        dayLogs
            .filter { !cal.isDateInToday($0.date) }
            .prefix(14)
            .max { ($0.overallMood + $0.energyLevel) < ($1.overallMood + $1.energyLevel) }
    }

    private var bestDayLabel: String {
        guard let log = bestRecentLog else { return "Best day" }
        let f = DateFormatter()
        if cal.isDateInYesterday(log.date) { return "Yesterday" }
        let days = cal.dateComponents([.day], from: log.date, to: Date()).day ?? 0
        if days <= 7 { f.dateFormat = "EEEE"; return f.string(from: log.date) }
        f.dateFormat = "d MMM"
        return f.string(from: log.date)
    }

    // Whether today is matching or exceeding the best day
    private var isTodayMatchingBest: Bool {
        guard let best = bestRecentLog, let today = todayLog, today.morningChecked else { return false }
        return today.overallMood >= best.overallMood && today.energyLevel >= best.energyLevel
    }

    // Key habits from the best day to replicate
    private var bestDayHints: [String] {
        guard let log = bestRecentLog else { return [] }
        var hints: [String] = []
        if log.sleepHours >= 7 { hints.append("🌙 \(String(format: "%.0f", log.sleepHours))h sleep") }
        if log.waterGlasses >= 6 { hints.append("💧 \(log.waterGlasses) glasses") }
        let physActs = log.activities.compactMap { DayActivity(rawValue: $0) }.filter(\.isPhysical).map(\.rawValue)
        if let first = physActs.first { hints.append("🏃 \(first)") }
        return Array(hints.prefix(3))
    }

    // Legacy yesterday computed for task counts (still used in bestRecentLog display)
    private var yesterday: Date { cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: Date()))! }
    private var yesterdayLog: DayLog? { dayLogs.first { cal.isDate($0.date, inSameDayAs: yesterday) } }
    private var yesterdayDoneCount: Int {
        allEvents.filter { event in
            guard event.isActive(on: yesterday) else { return false }
            if let dd = event.doneDate { return cal.isDate(dd, inSameDayAs: yesterday) }
            return event.doneDates.contains { cal.isDate($0, inSameDayAs: yesterday) }
        }.count
    }
    private var yesterdayTotalCount: Int { allEvents.filter { $0.isActive(on: yesterday) }.count }

    // MARK: — Smart insight

    private var smartInsight: SmartInsight? {
        guard let today = todayLog, today.morningChecked else { return nil }
        let recent = dayLogs.filter { !cal.isDateInToday($0.date) }.prefix(10)
        guard recent.count >= 3 else { return nil }

        let n         = Double(recent.count)
        let avgMood   = recent.map { Double($0.overallMood) }.reduce(0,+) / n
        let avgEnergy = recent.map { Double($0.energyLevel) }.reduce(0,+) / n
        let avgSleep  = recent.map { $0.sleepHours }.reduce(0,+) / n
        let avgWater  = recent.map { Double($0.waterGlasses) }.reduce(0,+) / n

        let moodDrop   = avgMood   - Double(today.overallMood)
        let energyDrop = avgEnergy - Double(today.energyLevel)
        guard moodDrop > 0.7 || energyDrop > 0.7 else { return nil }

        let goodDays = recent.filter { $0.isGoodDay }

        // 1. Sleep — primary cause
        let bestSleep = goodDays.isEmpty ? avgSleep : goodDays.map { $0.sleepHours }.reduce(0,+) / Double(goodDays.count)
        if today.sleepHours > 0 && bestSleep - today.sleepHours > 0.7 {
            return SmartInsight(
                icon: "moon.fill", color: Color(hex: "9B9EC7"),
                headline: "Sleep below your best days",
                body: "Your best recent days averaged \(String(format: "%.0f", bestSleep))h sleep. Last night: \(String(format: "%.0f", today.sleepHours))h. Sleep is your #1 performance lever.",
                tip: "Even a 20-min nap now can partially restore alertness today."
            )
        }

        // 2. Movement — if good days had physical activity
        let goodDayPhysical = goodDays.filter {
            $0.activities.contains { DayActivity(rawValue: $0)?.isPhysical == true }
        }.count
        let hasMovedToday = today.activities.contains { DayActivity(rawValue: $0)?.isPhysical == true }
        if goodDays.count >= 2 && goodDayPhysical >= goodDays.count - 1 && !hasMovedToday {
            let acts = Array(Set(goodDays.flatMap { $0.activities }
                .compactMap { DayActivity(rawValue: $0) }
                .filter(\.isPhysical)
                .map(\.rawValue))).prefix(2).joined(separator: " or ")
            return SmartInsight(
                icon: "figure.run", color: Color(hex: "82C91E"),
                headline: "Movement was your best-day pattern",
                body: "On \(goodDayPhysical) of your best recent days you moved — usually \(acts.isEmpty ? "physical activity" : acts). Today: nothing logged yet.",
                tip: "Even 10 minutes raises dopamine and clears the mental fog."
            )
        }

        // 3. Water — dehydration
        if avgWater >= 5 && Double(today.waterGlasses) < 3 && todayWater < 3 {
            return SmartInsight(
                icon: "drop.fill", color: Color(hex: "4A9EFF"),
                headline: "You're running dry",
                body: "Your recent average is \(String(format: "%.0f", avgWater)) glasses/day. Today: \(todayWater). Dehydration mimics fatigue and low mood.",
                tip: "Drink a full glass now. It takes ~20 min to feel the effect."
            )
        }

        // 4. Stress spike
        let avgStress = recent.map { Double($0.stressLevel) }.reduce(0,+) / n
        if Double(today.stressLevel) - avgStress > 1.0 {
            let calmActs = goodDays.flatMap { $0.activities }
                .compactMap { DayActivity(rawValue: $0) }
                .filter { !$0.isPhysical }
                .map(\.rawValue)
            let calmTop = Array(Set(calmActs)).prefix(2).joined(separator: " or ")
            return SmartInsight(
                icon: "brain.head.profile", color: Color(hex: "E8A838"),
                headline: "Stress above your norm",
                body: "Today's stress (\(today.stressLevel)/5) is higher than your recent average (\(String(format: "%.1f", avgStress))/5). On calmer days you often did \(calmTop.isEmpty ? "mindful activities" : calmTop).",
                tip: "4 counts in, 6 counts out — 5 rounds activates your calm system."
            )
        }

        // 5. Generic mood drop
        return SmartInsight(
            icon: "arrow.up.heart.fill", color: Color.dsPrimary,
            headline: "Below your recent average",
            body: "Mood \(today.overallMood)/5 and energy \(today.energyLevel)/5 are lower than your last \(recent.count) days. Your best days had more sleep, movement, and water.",
            tip: "Pick one: sleep earlier tonight, a short walk, or 6+ glasses of water."
        )
    }

    // MARK: — Body

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                Spacer().frame(height: 52)

                // ── Comparison panels (equal height) ─────────────────────
                HStack(alignment: .top, spacing: 10) {
                    yesterdayPanel.frame(maxWidth: .infinity)
                    todayPanel.frame(maxWidth: .infinity)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 16)

                // ── State Engine ─────────────────────────────────────────
                stateSection
                    .padding(.horizontal, 16)

                // ── Micro-state refinement ───────────────────────────────
                if let state = selectedState, !state.microStates.isEmpty {
                    microStateRow(state.microStates)
                        .padding(.horizontal, 16)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                // ── State recommendation → Spark ─────────────────────────
                if let state = selectedState {
                    stateRecommendationCard(state, micro: selectedMicro)
                        .padding(.horizontal, 16)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                // ── Smart insight (appears when today < recent average) ──
                if let insight = smartInsight {
                    smartInsightCard(insight)
                        .padding(.horizontal, 16)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                // ── Spark CTA ────────────────────────────────────────────
                sparkSection
                    .padding(.horizontal, 16)

                // ── Today's task list ────────────────────────────────────
                if !todayEvents.isEmpty {
                    todayTasksList
                        .padding(.horizontal, 16)
                }
            }
            .padding(.bottom, 120)
        }
        .background(Color.dsBackground.ignoresSafeArea())
        .animation(.spring(response: 0.4, dampingFraction: 0.82), value: selectedState?.rawValue)
        .navigationBarHidden(true)
        .sheet(isPresented: $showRecovery) {
            if let state = selectedState {
                RecoveryView(state: state, micro: selectedMicro)
            }
        }
    }

    // MARK: — Best day panel

    private var yesterdayPanel: some View {
        let log = bestRecentLog
        let accent: Color = isTodayMatchingBest ? Color(hex: "82C91E") : Color.dsPrimary

        return VStack(alignment: .leading, spacing: 0) {
            // Header with date label
            HStack(spacing: 4) {
                Text("BEST DAY")
                    .font(.system(size: 9, weight: .bold)).tracking(1.4)
                    .foregroundStyle(accent.opacity(0.7))
                if log != nil {
                    Text("·  \(bestDayLabel)")
                        .font(.system(size: 9)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                }
            }
            .padding(.bottom, 8)

            // Row 1: Mood + Energy (32pt)
            Group {
                if let log {
                    HStack(spacing: 6) {
                        Text(log.moodEmoji).font(.system(size: 18))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(log.moodLabel).font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color.dsOnBackground)
                            Text(log.energyLabel).font(.system(size: 10))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                        }
                        Spacer()
                        if isTodayMatchingBest {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(Color(hex: "82C91E"))
                        }
                    }
                } else {
                    Text("Log a few days first")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                }
            }
            .frame(height: 32, alignment: .leading)

            Divider().opacity(0.08).padding(.vertical, 6)

            // Row 2: Sleep
            panelRow(icon: "moon.fill", color: Color(hex: "9B9EC7"),
                     value: log.map { $0.sleepHours == 0 ? "—" : String(format: "%.0fh", $0.sleepHours) } ?? "—",
                     label: "sleep")
                .frame(height: 20)

            Spacer().frame(height: 6)

            // Row 3: Water
            HStack(spacing: 0) {
                panelRow(icon: "drop.fill", color: Color(hex: "4A9EFF"),
                         value: log.map { "\($0.waterGlasses)/8" } ?? "—",
                         label: "glasses")
            }
            .frame(height: 20)

            Spacer().frame(height: 6)

            // Row 4: Key habits hint
            if !bestDayHints.isEmpty {
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(accent.opacity(0.5))
                    Text(bestDayHints.joined(separator: "  "))
                        .font(.system(size: 10))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(height: 20)
            } else {
                panelRow(icon: "checkmark.circle.fill", color: Color(hex: "82C91E"),
                         value: "—", label: "done")
                    .frame(height: 20)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(isTodayMatchingBest ? Color(hex: "82C91E").opacity(0.35) : accent.opacity(0.15),
                          lineWidth: isTodayMatchingBest ? 1.5 : 1))
    }

    // MARK: — State Engine section (compact 2×2 grid)

    private var stateSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("HOW'S YOUR BRAIN RIGHT NOW?")
                    .font(.system(size: 9, weight: .bold)).tracking(1.5)
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                Spacer()
                if selectedState != nil {
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            selectedState = nil; selectedMicro = nil
                        }
                    } label: {
                        Text("Clear")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                    }
                    .buttonStyle(.plain)
                }
            }

            // 2×2 grid
            let states = BrainState.allCases
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(states) { state in
                    let sel = selectedState == state
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                            if sel { selectedState = nil; selectedMicro = nil }
                            else   { selectedState = state; selectedMicro = nil }
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Text(state.emoji)
                                .font(.system(size: 20))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(state.label)
                                    .font(.system(size: 13, weight: sel ? .bold : .semibold))
                                    .foregroundStyle(sel ? state.accentColor : Color.dsOnBackground)
                                Text(state.description)
                                    .font(.system(size: 10))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            sel ? state.accentColor.opacity(0.08) : Color.dsSurfaceLow,
                            in: RoundedRectangle(cornerRadius: 14)
                        )
                        .overlay(RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(
                                sel ? state.accentColor.opacity(0.4) : Color.dsOutlineVariant.opacity(0.1),
                                lineWidth: sel ? 1.5 : 1
                            ))
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.selection, trigger: selectedState?.rawValue)
                }
            }
        }
        .padding(16)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
        .shadow(color: Color.dsOnBackground.opacity(0.03), radius: 6, y: 2)
    }

    private func microStateRow(_ micros: [MicroState]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("WHAT'S HAPPENING?")
                .font(.system(size: 9, weight: .bold)).tracking(1.4)
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    // Skip option — opens recovery without micro-state
                    Button {
                        withAnimation(.spring(response: 0.25)) { selectedMicro = nil }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            showRecovery = true
                        }
                    } label: {
                        Text("Skip")
                            .font(.system(size: 12, weight: selectedMicro == nil ? .bold : .regular))
                            .foregroundStyle(selectedMicro == nil ? Color.dsPrimary : Color.dsOnSurfaceVariant.opacity(0.5))
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(selectedMicro == nil ? Color.dsPrimary.opacity(0.1) : Color.dsSurfaceLow,
                                        in: Capsule())
                            .overlay(Capsule().strokeBorder(
                                selectedMicro == nil ? Color.dsPrimary.opacity(0.3) : Color.dsOutlineVariant.opacity(0.15),
                                lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    ForEach(micros) { micro in
                        let sel = selectedMicro?.id == micro.id
                        Button {
                            withAnimation(.spring(response: 0.25)) { selectedMicro = micro }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                showRecovery = true
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Text(micro.icon).font(.system(size: 13))
                                Text(micro.label)
                                    .font(.system(size: 12, weight: sel ? .bold : .regular))
                                    .foregroundStyle(sel ? Color.dsOnBackground : Color.dsOnSurfaceVariant.opacity(0.6))
                            }
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(sel ? Color.dsPrimary.opacity(0.1) : Color.dsSurfaceLow, in: Capsule())
                            .overlay(Capsule().strokeBorder(
                                sel ? Color.dsPrimary.opacity(0.35) : Color.dsOutlineVariant.opacity(0.15),
                                lineWidth: sel ? 1.5 : 1))
                        }
                        .buttonStyle(.plain)
                        .sensoryFeedback(.selection, trigger: sel)
                    }
                }
            }
        }
    }

    private func stateRecommendationCard(_ state: BrainState, micro: MicroState?) -> some View {
        let mood  = state.toMoodState(micro: micro)
        let color = state.accentColor
        let pd    = mood.pulseData

        return HStack(spacing: 14) {
            Image(systemName: pd.activityIcon)
                .font(.system(size: 18))
                .foregroundStyle(color)
                .frame(width: 44, height: 44)
                .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 13))

            VStack(alignment: .leading, spacing: 3) {
                Text(pd.title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.dsOnBackground)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Text(state.needsRecovery ? "Open Spark for a recovery session" : "Start a focus session now")
                    .font(.system(size: 11))
                    .foregroundStyle(color.opacity(0.7))
            }

            Spacer()

            Button {
                showRecovery = true
            } label: {
                Image(systemName: "arrow.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.dsOnPrimary)
                    .frame(width: 34, height: 34)
                    .background(color, in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(color.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16)
            .strokeBorder(color.opacity(0.2), lineWidth: 1.5))
    }

    // MARK: — Today panel

    private var todayPanel: some View {
        let log = todayLog.flatMap { $0.morningChecked ? $0 : nil }
        let taskStr = todayEvents.isEmpty ? nil : "\(doneToday.count)/\(todayEvents.count)"

        return comparisonPanel(
            header: "TODAY",
            accent: Color.dsPrimary,
            moodEmoji:   log?.moodEmoji,
            moodLabel:   log?.moodLabel,
            energyLabel: log?.energyLabel,
            sleepValue:  log.map { $0.sleepHours == 0 ? "—" : String(format: "%.0fh", $0.sleepHours) },
            waterValue:  "\(todayWater)/12",
            waterExtra: { // +glass button
                AnyView(Button { addWaterGlass() } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color(hex: "4A9EFF"))
                }.buttonStyle(.plain))
            }(),
            tasksValue:  taskStr,
            emptyLabel:  nil, // never empty for Today
            logPrompt: log == nil ? {
                AnyView(Button {
                    withAnimation(.spring(response: 0.3)) { env.selectedTab = 2 }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "sunrise").font(.system(size: 10))
                        Text("Log morning →").font(.system(size: 10, weight: .medium))
                    }.foregroundStyle(Color.dsPrimary.opacity(0.7))
                }.buttonStyle(.plain))
            }() : nil
        )
    }

    // MARK: — Unified comparison panel

    private func comparisonPanel(
        header: String,
        accent: Color,
        moodEmoji: String?,
        moodLabel: String?,
        energyLabel: String?,
        sleepValue: String?,
        waterValue: String? = nil,
        waterExtra: AnyView? = nil,
        tasksValue: String?,
        emptyLabel: String?,
        logPrompt: AnyView? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            panelHeader(label: header, color: accent)
                .padding(.bottom, 8)

            // Row 1: Mood + Energy (fixed height 32)
            Group {
                if let logPrompt {
                    logPrompt
                } else if let emoji = moodEmoji, let mood = moodLabel, let energy = energyLabel {
                    HStack(spacing: 6) {
                        Text(emoji).font(.system(size: 18))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(mood).font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color.dsOnBackground)
                            Text(energy).font(.system(size: 10))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                        }
                    }
                } else if let empty = emptyLabel {
                    Text(empty).font(.system(size: 11))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                } else {
                    Text("—").font(.system(size: 11))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.2))
                }
            }
            .frame(height: 32, alignment: .leading)

            Divider().opacity(0.08).padding(.vertical, 6)

            // Row 2: Sleep (fixed height 20)
            panelRow(icon: "moon.fill", color: Color(hex: "9B9EC7"),
                     value: sleepValue ?? "—", label: "sleep")
                .frame(height: 20)

            Spacer().frame(height: 6)

            // Row 3: Water (fixed height 20)
            HStack(spacing: 0) {
                panelRow(icon: "drop.fill", color: Color(hex: "4A9EFF"),
                         value: waterValue ?? "—", label: "glasses")
                if let extra = waterExtra { extra }
            }
            .frame(height: 20)

            Spacer().frame(height: 6)

            // Row 4: Tasks (fixed height 20)
            panelRow(icon: "checkmark.circle.fill", color: Color(hex: "82C91E"),
                     value: tasksValue ?? "—",
                     label: tasksValue == nil ? "no tasks" : "done")
                .frame(height: 20)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(accent.opacity(header == "TODAY" ? 0.2 : 0.15), lineWidth: 1.5))
    }

    // MARK: — Today's task list

    private var todayTasksList: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("TODAY'S TASKS")
                    .font(.system(size: 9, weight: .bold)).tracking(1.4)
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                Spacer()
                Button {
                    withAnimation { env.selectedTab = 1 }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        env.openCalendarTab = true
                    }
                } label: {
                    Text("See all →").font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.dsPrimary.opacity(0.6))
                }
                .buttonStyle(.plain)
            }

            ForEach(upcomingToday.prefix(4)) { event in
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color(hex: event.color))
                        .frame(width: 3, height: 32)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(event.title).font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.dsOnBackground).lineLimit(1)
                        Text(event.timeDisplayOn(Date()))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                    }
                    Spacer()
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
            }

            if doneToday.count > 0 {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 11))
                        .foregroundStyle(Color.dsSuccess.opacity(0.6))
                    Text("\(doneToday.count) task\(doneToday.count == 1 ? "" : "s") completed today")
                        .font(.system(size: 11)).foregroundStyle(Color.dsSuccess.opacity(0.7))
                }
                .padding(.top, 4)
            }
        }
    }

    // MARK: — Shared panel helpers

    private func panelHeader(label: String, color: Color) -> some View {
        Text(label)
            .font(.system(size: 9, weight: .bold)).tracking(1.4)
            .foregroundStyle(color.opacity(0.7))
    }

    private func sleepColor(_ h: Double) -> Color {
        h >= 7 ? Color(hex: "82C91E") : h >= 6 ? Color(hex: "E8A838") : Color(hex: "E05C5C")
    }

    private func panelRow(icon: String, color: Color, value: String, label: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 10))
                .foregroundStyle(color)
            Text(value).font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.dsOnBackground)
            Text(label).font(.system(size: 10))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
        }
    }

    private func addWaterGlass() {
        let newCount = min(todayWater + 1, 20)
        // Update DayLog if exists
        if let log = todayLog {
            log.waterGlasses = newCount
        }
        // Sync to widget App Group
        let d = UserDefaults(suiteName: "group.lv.devberg.sparkpulse") ?? .standard
        let today = ISO8601DateFormatter().string(from: cal.startOfDay(for: Date()))
        d.set(newCount, forKey: "widget_water_glasses")
        d.set(today,    forKey: "widget_water_date")
        d.synchronize()
        WidgetKit.WidgetCenter.shared.reloadTimelines(ofKind: "FocusLockHomeWidget")
    }


    // MARK: — F. Dienas Dzirksts (Spark)

    private var sparkSection: some View {
        ZStack(alignment: .trailing) {
            // Ghost watermark
            Image(systemName: "bolt.fill")
                .font(.system(size: 100, weight: .black))
                .foregroundStyle(Color.dsPrimary.opacity(0.05))
                .offset(x: 10, y: -10)

            VStack(alignment: .leading, spacing: 16) {
                // Label
                HStack(spacing: 6) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color.dsPrimary)
                    Text("YOUR DAILY SPARK")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(Color.dsPrimary)
                }

                // Headline + body
                VStack(alignment: .leading, spacing: 8) {
                    Text(sparkHeadline)
                        .font(.system(size: 22, weight: .bold, design: .serif))
                        .foregroundStyle(Color.dsOnBackground)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(sparkBody)
                        .font(.system(size: 14))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                        .lineLimit(4)
                        .fixedSize(horizontal: false, vertical: true)
                }

                // CTA → uz dienas uzdevumiem (Calendar tab)
                Button {
                    withAnimation(.spring(response: 0.3)) { env.selectedTab = 1 }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        env.openCalendarTab = true
                    }
                } label: {
                    HStack(spacing: 8) {
                        Text(sparkCTA)
                            .font(.system(size: 16, weight: .bold))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .foregroundStyle(Color.dsOnPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(Color.dsPrimary, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
            }
            .padding(20)
            .background(
                LinearGradient(
                    colors: [Color.dsPrimary.opacity(0.07), Color.dsSurfaceLow],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 22)
            )
            .overlay(RoundedRectangle(cornerRadius: 22)
                .strokeBorder(Color.dsPrimary.opacity(0.14), lineWidth: 1))
        }
        .clipped()
        .shadow(color: Color.dsOnBackground.opacity(0.04), radius: 8, y: 2)
    }

    private var sparkHeadline: String {
        upcomingToday.first?.title ?? "Start your day"
    }

    private var sparkBody: String {
        if let next = upcomingToday.first {
            return "Next up at \(next.timeDisplayOn(Date())). Start a Spark session and get it done."
        }
        return "Nothing planned today. Add tasks in Calendar or start a free Spark session."
    }

    private var sparkCTA: String { "View today's tasks" }

    // MARK: — Smart insight card

    private func smartInsightCard(_ insight: SmartInsight) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: insight.icon)
                    .font(.system(size: 16))
                    .foregroundStyle(insight.color)
                    .frame(width: 36, height: 36)
                    .background(insight.color.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("SMART INSIGHT")
                            .font(.system(size: 8, weight: .bold)).tracking(1.3)
                            .foregroundStyle(insight.color.opacity(0.7))
                        Image(systemName: "waveform.path.ecg")
                            .font(.system(size: 8))
                            .foregroundStyle(insight.color.opacity(0.5))
                    }
                    Text(insight.headline)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.dsOnBackground)
                }
            }

            Text(insight.body)
                .font(.system(size: 13))
                .foregroundStyle(Color.dsOnBackground.opacity(0.7))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "lightbulb.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(insight.color.opacity(0.6))
                    .padding(.top, 1)
                Text(insight.tip)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(insight.color.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .background(insight.color.opacity(0.07), in: RoundedRectangle(cornerRadius: 10))
        }
        .padding(16)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(insight.color.opacity(0.25), lineWidth: 1.5))
        .shadow(color: insight.color.opacity(0.08), radius: 8, y: 2)
    }
}

// MARK: — SmartInsight model

struct SmartInsight {
    let icon:     String
    let color:    Color
    let headline: String
    let body:     String
    let tip:      String
}

// MoodState is defined in MoodCheckIn.swift and used here directly.
