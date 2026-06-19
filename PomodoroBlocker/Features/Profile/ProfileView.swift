import SwiftUI
import SwiftData
import PhotosUI

// MARK: — Shared avatar view

struct UserAvatarView: View {
    let size: CGFloat
    @StateObject private var profile = UserProfileService.shared

    var body: some View {
        ZStack {
            Circle()
                .fill(profile.displayColor.opacity(0.15))
                .frame(width: size, height: size)
            Circle()
                .strokeBorder(profile.displayColor.opacity(0.3), lineWidth: 1.5)
                .frame(width: size, height: size)

            if let img = profile.avatarImage {
                img
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(Circle())
            } else if !profile.emoji.isEmpty {
                Text(profile.emoji)
                    .font(.system(size: size * 0.48))
            } else {
                Text(profile.initials.isEmpty ? "?" : profile.initials)
                    .font(.system(size: size * 0.36, weight: .bold))
                    .foregroundStyle(profile.displayColor)
            }
        }
    }
}

// MARK: — Avatar editor (photo + emoji + color)

struct AvatarEditorView: View {
    @Binding var emoji:      String
    @Binding var colorHex:   String
    @Binding var avatarData: Data?

    @State private var photoItem: PhotosPickerItem? = nil

    private let colors = ["FF8C00", "82C91E", "4A9EFF", "E05C5C", "9B9EC7", "E8A838", "6B9BD2", "1A1C1E"]
    private let emojis = ["⚡️", "💪", "🧠", "🎯", "🔥", "✨", "🌿", "🦁", "🚀", "🎨"]

    private var previewImage: Image? {
        guard let data = avatarData, let ui = UIImage(data: data) else { return nil }
        return Image(uiImage: ui)
    }

    var body: some View {
        VStack(spacing: 20) {

            // Preview
            ZStack {
                Circle()
                    .fill(Color(hex: colorHex).opacity(0.15))
                    .frame(width: 90, height: 90)
                Circle()
                    .strokeBorder(Color(hex: colorHex).opacity(0.3), lineWidth: 2)
                    .frame(width: 90, height: 90)

                if let img = previewImage {
                    img.resizable().scaledToFill()
                        .frame(width: 90, height: 90).clipShape(Circle())
                } else if !emoji.isEmpty {
                    Text(emoji).font(.system(size: 42))
                } else {
                    Image(systemName: "person.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(Color(hex: colorHex))
                }
            }

            // Photo picker
            PhotosPicker(selection: $photoItem, matching: .images) {
                Label("Choose photo", systemImage: "photo.on.rectangle")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.dsPrimary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.dsPrimary.opacity(0.08), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.dsPrimary.opacity(0.2), lineWidth: 1))
            }
            .onChange(of: photoItem) { _, item in
                Task {
                    guard let item,
                          let data = try? await item.loadTransferable(type: Data.self),
                          let ui   = UIImage(data: data),
                          let jpeg = ui.jpegData(compressionQuality: 0.7)
                    else { return }
                    await MainActor.run {
                        avatarData = jpeg
                        emoji      = ""   // photo takes priority over emoji
                    }
                }
            }

            if avatarData != nil {
                Button { avatarData = nil } label: {
                    Text("Remove photo")
                        .font(.system(size: 12))
                        .foregroundStyle(Color(hex: "E05C5C").opacity(0.7))
                }
                .buttonStyle(.plain)
            }

            // Emoji grid
            VStack(alignment: .leading, spacing: 8) {
                Text("OR CHOOSE AN ICON")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))

                LazyVGrid(columns: Array(repeating: .init(.flexible()), count: 5), spacing: 10) {
                    ForEach(emojis, id: \.self) { e in
                        Button {
                            emoji      = e
                            avatarData = nil
                        } label: {
                            Text(e).font(.system(size: 26))
                                .frame(width: 50, height: 50)
                                .background(
                                    emoji == e && avatarData == nil
                                        ? Color(hex: colorHex).opacity(0.15)
                                        : Color.dsOnBackground.opacity(0.04),
                                    in: RoundedRectangle(cornerRadius: 14)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .strokeBorder(
                                            emoji == e && avatarData == nil
                                                ? Color(hex: colorHex) : Color.clear,
                                            lineWidth: 2
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Background color
            VStack(alignment: .leading, spacing: 8) {
                Text("BACKGROUND COLOR")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))

                HStack(spacing: 10) {
                    ForEach(colors, id: \.self) { c in
                        Button { colorHex = c } label: {
                            Circle().fill(Color(hex: c))
                                .frame(width: 32, height: 32)
                                .overlay(Circle().strokeBorder(
                                    colorHex == c ? Color.dsOnBackground.opacity(0.55) : Color.clear,
                                    lineWidth: 2.5
                                ))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

// MARK: — Profile Sheet

struct ProfileSheet: View {
    @StateObject private var profile = UserProfileService.shared
    @EnvironmentObject private var auth: AuthService
    @EnvironmentObject private var cloudSync: CloudSyncManager
    @Environment(\.dismiss)      private var dismiss
    @Environment(\.modelContext) private var context

    // Stats queries
    @Query(sort: \PomodoroSession.startedAt, order: .reverse) private var sessions: [PomodoroSession]
    @Query(sort: \DayLog.date, order: .reverse) private var dayLogs: [DayLog]
    @Query private var allEvents: [Event]
    private var activeRoutines: [Event] {
        allEvents.filter { $0.type == .routine && $0.activationCount > 0 }
            .sorted { $0.activationCount > $1.activationCount }
    }

    @State private var isEditing        = false
    @State private var editName         = ""
    @State private var editBio          = ""
    @State private var editEmoji        = ""
    @State private var editColor        = "FF8C00"
    @State private var editAvData: Data? = nil
    @State private var showUpgrade      = false
    @State private var progressRoutine: Event? = nil

    // MARK: — Computed: Momentum

    private var totalFocusMinutes: Int { sessions.reduce(0) { $0 + $1.durationMinutes } }
    private var focusHours: Double     { Double(totalFocusMinutes) / 60.0 }
    private var totalSessions: Int     { sessions.count }

    private var peakFocusHour: String {
        guard !sessions.isEmpty else { return "" }
        let hours = sessions.map { Calendar.current.component(.hour, from: $0.startedAt) }
        let counts = Dictionary(grouping: hours, by: { $0 }).mapValues(\.count)
        guard let peak = counts.max(by: { $0.value < $1.value })?.key else { return "" }
        return "\(peak):00–\(peak + 1):00"
    }

    private var longestSession: Int {
        sessions.map(\.durationMinutes).max() ?? 0
    }

    // MARK: — Computed: Brain pattern

    // Infer state from DayLog energy+stress (last 14 days)
    private var dominantState: (emoji: String, label: String, description: String)? {
        let recent = Array(dayLogs.prefix(14)).filter { $0.morningChecked }
        guard recent.count >= 3 else { return nil }
        var counts = ["locked_in": 0, "scattered": 0, "flat": 0, "overloaded": 0]
        for log in recent {
            if log.energyLevel >= 4 && log.stressLevel <= 2       { counts["locked_in", default: 0]  += 1 }
            else if log.stressLevel >= 4                           { counts["overloaded", default: 0] += 1 }
            else if log.energyLevel <= 2 && log.stressLevel <= 3  { counts["flat", default: 0]       += 1 }
            else                                                   { counts["scattered", default: 0]  += 1 }
        }
        guard let top = counts.max(by: { $0.value < $1.value }) else { return nil }
        switch top.key {
        case "locked_in":  return ("⚡", "Locked In",  "High energy, low stress. Your productive window.")
        case "scattered":  return ("🌀", "Scattered",   "Multiple threads. Brain dump helps you.")
        case "flat":       return ("🌫", "Flat",         "Low stimulation. Short activations work best.")
        case "overloaded": return ("🔥", "Overloaded",  "Stress-heavy. Recovery first, then focus.")
        default:           return nil
        }
    }

    private var bestDayOfWeek: String {
        guard !sessions.isEmpty else { return "" }
        let days = sessions.map { Calendar.current.component(.weekday, from: $0.startedAt) }
        let counts = Dictionary(grouping: days, by: { $0 }).mapValues(\.count)
        guard let best = counts.max(by: { $0.value < $1.value })?.key else { return "" }
        let f = DateFormatter()
        return f.weekdaySymbols?[best - 1] ?? ""
    }

    // MARK: — Computed: Wellness

    private var recentLogs14: [DayLog] { Array(dayLogs.prefix(14)) }

    private var sleepInsight: String {
        let slept = recentLogs14.filter { $0.sleepHours > 0 }
        guard !slept.isEmpty else { return "" }
        let good = slept.filter { $0.sleepHours >= 7 }.count
        let pct  = Double(good) / Double(slept.count)
        if pct >= 0.7 { return "Consistently 7h+" }
        if pct >= 0.4 { return "Mixed — some short nights" }
        return "Often under 7h"
    }

    private var hydrationInsight: String {
        let logged = recentLogs14.filter { $0.waterGlasses > 0 }
        guard !logged.isEmpty else { return "" }
        let good = logged.filter { $0.waterGlasses >= 6 }.count
        let pct  = Double(good) / Double(logged.count)
        if pct >= 0.7 { return "Hitting Phase 1 most days" }
        if pct >= 0.4 { return "Inconsistent — catching up" }
        return "Below target most days"
    }

    private var outdoorInsight: String {
        let logged = recentLogs14.filter { $0.eveningChecked }
        guard !logged.isEmpty else { return "" }
        let out = logged.filter { $0.wentOutdoors }.count
        if out >= Int(Double(logged.count) * 0.7) { return "Outside most days" }
        if out >= 2 { return "\(out) of \(logged.count) days outdoors" }
        return "Mostly indoors lately"
    }

    // MARK: — Computed: Water & Food & Trend

    private var recentLogs7:  [DayLog] { Array(dayLogs.prefix(7)) }
    private var prevLogs7:    [DayLog] { Array(dayLogs.dropFirst(7).prefix(7)) }

    private var avgWaterLast7: Double {
        let logged = recentLogs7.filter { $0.waterGlasses > 0 }
        guard !logged.isEmpty else { return 0 }
        return Double(logged.map(\.waterGlasses).reduce(0, +)) / Double(logged.count)
    }
    private var waterGoalDays: Int { recentLogs7.filter { $0.waterGlasses >= 12 }.count }
    private var waterLast7Trend: String {
        let prev = prevLogs7.filter { $0.waterGlasses > 0 }
        guard !prev.isEmpty else { return "" }
        let prevAvg = Double(prev.map(\.waterGlasses).reduce(0, +)) / Double(prev.count)
        let diff = avgWaterLast7 - prevAvg
        if diff > 0.5 { return "↑ improving" }
        if diff < -0.5 { return "↓ less than last week" }
        return "→ stable"
    }

    private var foodHealthScore: Int {
        let healthy: Set<String> = ["Vegetables", "Protein", "Fruit", "Whole grains"]
        let lessHealthy: Set<String> = ["Processed food", "Sugar / sweets", "Alcohol"]
        var score = 0; var total = 0
        for log in recentLogs7 {
            let all = log.morningFoodTypes + log.foodTypes + log.eveningFoodTypes
            if all.isEmpty { continue }
            let h = all.filter { healthy.contains($0) }.count
            let l = all.filter { lessHealthy.contains($0) }.count
            score += h * 2 - l
            total += all.count
        }
        guard total > 0 else { return -1 }
        let raw = min(100, max(0, 50 + score * 5))
        return raw
    }
    private var foodScoreLabel: String {
        let s = foodHealthScore
        if s < 0  { return "No data yet" }
        if s >= 75 { return "Excellent" }
        if s >= 55 { return "Good" }
        if s >= 35 { return "Mixed" }
        return "Needs attention"
    }
    private var foodScoreColor: Color {
        let s = foodHealthScore
        if s < 0  { return Color.dsOnSurfaceVariant.opacity(0.3) }
        if s >= 75 { return Color(hex: "22C55E") }
        if s >= 55 { return Color(hex: "84CC16") }
        if s >= 35 { return Color(hex: "F59E0B") }
        return Color(hex: "EF4444")
    }

    private var gettingBetterScore: (trend: String, color: Color, detail: String) {
        guard recentLogs7.count >= 3, prevLogs7.count >= 3 else {
            return ("Not enough data", Color.dsOnSurfaceVariant.opacity(0.4), "Check in for 14 days to see your trend")
        }
        let avgEnergyCur  = recentLogs7.map { Double($0.energyLevel)  }.average
        let avgEnergyPrev = prevLogs7.map   { Double($0.energyLevel)  }.average
        let avgMoodCur    = recentLogs7.map { Double($0.overallMood)  }.average
        let avgMoodPrev   = prevLogs7.map   { Double($0.overallMood)  }.average
        let avgWaterCur   = recentLogs7.map { Double($0.waterGlasses) }.average
        let avgWaterPrev  = prevLogs7.map   { Double($0.waterGlasses) }.average

        let delta = (avgEnergyCur - avgEnergyPrev) * 2 +
                    (avgMoodCur - avgMoodPrev) * 2 +
                    (avgWaterCur - avgWaterPrev) * 0.3

        if delta > 0.5 {
            let details = buildTrendDetails(ec: avgEnergyCur, ep: avgEnergyPrev, mc: avgMoodCur, mp: avgMoodPrev, wc: avgWaterCur, wp: avgWaterPrev)
            return ("Yes — improving ↑", Color(hex: "22C55E"), details)
        }
        if delta < -0.5 {
            let details = buildTrendDetails(ec: avgEnergyCur, ep: avgEnergyPrev, mc: avgMoodCur, mp: avgMoodPrev, wc: avgWaterCur, wp: avgWaterPrev)
            return ("Dipping slightly ↓", Color(hex: "F97316"), details)
        }
        return ("Holding steady →", Color(hex: "60A5FA"), "Energy, mood and water are consistent week over week.")
    }

    private func buildTrendDetails(ec: Double, ep: Double, mc: Double, mp: Double, wc: Double, wp: Double) -> String {
        var parts: [String] = []
        if ec - ep > 0.2  { parts.append("energy ↑") }
        if ec - ep < -0.2 { parts.append("energy ↓") }
        if mc - mp > 0.2  { parts.append("mood ↑") }
        if mc - mp < -0.2 { parts.append("mood ↓") }
        if wc - wp > 0.5  { parts.append("water ↑") }
        if wc - wp < -0.5 { parts.append("water ↓") }
        return parts.isEmpty ? "Small changes this week." : parts.joined(separator: " · ").capitalized + " this week vs. last."
    }

    // MARK: — Computed: Pattern insights (7+ logs)

    private var patternInsights: [String] {
        guard dayLogs.count >= 7 else { return [] }
        var insights: [String] = []

        // Peak focus hour
        if !peakFocusHour.isEmpty {
            insights.append("You focus most between \(peakFocusHour)")
        }
        // Best day of week
        if !bestDayOfWeek.isEmpty && sessions.count >= 5 {
            insights.append("Your most active day is \(bestDayOfWeek)")
        }
        // Sleep correlation
        let goodSleepSessions = sessions.filter { s in
            let day = Calendar.current.startOfDay(for: s.startedAt)
            let log = dayLogs.first { Calendar.current.isDate($0.date, inSameDayAs: day) }
            return (log?.sleepHours ?? 0) >= 7
        }.count
        if sessions.count >= 5 && goodSleepSessions > 0 {
            let pct = Int(Double(goodSleepSessions) / Double(sessions.count) * 100)
            if pct >= 60 {
                insights.append("\(pct)% of your focus sessions follow 7h+ sleep")
            }
        }
        // Hydration on good days
        let goodEnergyDays = dayLogs.filter { $0.energyLevel >= 4 && $0.waterGlasses >= 6 }
        if goodEnergyDays.count >= 3 {
            insights.append("High energy days correlate with hitting your water goal")
        }
        return Array(insights.prefix(3))
    }

    // MARK: — Body

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {

                    // ── Avatar + name ─────────────────────────────────────
                    if isEditing {
                        AvatarEditorView(emoji: $editEmoji, colorHex: $editColor, avatarData: $editAvData)
                            .padding(.horizontal, 20).padding(.top, 20)
                    } else {
                        VStack(spacing: 10) {
                            UserAvatarView(size: 86).padding(.top, 24)
                            Text(profile.name.isEmpty ? "Your name" : profile.name)
                                .font(.system(size: 20, weight: .bold, design: .serif))
                                .foregroundStyle(Color.dsOnBackground)
                            if !profile.bio.isEmpty {
                                Text(profile.bio)
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                                    .multilineTextAlignment(.center)
                                    .lineSpacing(3)
                                    .padding(.horizontal, 32)
                            }
                            // Account badge
                            accountBadge
                        }
                    }

                    // ── Edit fields ───────────────────────────────────────
                    if isEditing {
                        VStack(spacing: 12) {
                            profileField(label: "Name", placeholder: "Your name",
                                         text: $editName, icon: "person.fill")
                            profileField(label: "About", placeholder: "A short bio...",
                                         text: $editBio, icon: "text.quote", multiline: true)
                        }
                        .padding(.horizontal, 20)
                    }

                    if !isEditing {
                        brainSection
                        momentumSection
                        wellnessSection
                        if dayLogs.count >= 3 { waterSection }
                        if dayLogs.count >= 3 { foodAndTrendSection }
                        if !patternInsights.isEmpty { insightsSection }
                        if !activeRoutines.isEmpty { routinesSection }
                        accountSection
                    }

                    Spacer().frame(height: 32)
                }
            }
            .background(Color.dsBackground.ignoresSafeArea())
            .scrollContentBackground(.hidden)
            .navigationTitle(isEditing ? "Edit Profile" : "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.dsBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(isEditing ? "Cancel" : "Close") {
                        if isEditing { withAnimation { isEditing = false } }
                        else { dismiss() }
                    }
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if isEditing {
                        Button("Save") {
                            profile.save(name: editName, bio: editBio,
                                         emoji: editEmoji, colorHex: editColor, avatarData: editAvData)
                            withAnimation { isEditing = false }
                        }
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.dsPrimary)
                    } else {
                        Button("Edit") {
                            editName = profile.name; editBio = profile.bio
                            editEmoji = profile.emoji; editColor = profile.colorHex
                            editAvData = profile.avatarData
                            withAnimation { isEditing = true }
                        }
                        .foregroundStyle(Color.dsPrimary)
                    }
                }
            }
            .sheet(isPresented: $showUpgrade) {
                AccountUpgradeView().environmentObject(auth)
            }
        }
    }

    // MARK: — Account badge (below name)

    private var accountBadge: some View {
        HStack(spacing: 5) {
            Image(systemName: auth.isAnonymous ? "icloud.slash" : "checkmark.icloud.fill")
                .font(.system(size: 10, weight: .semibold))
            Text(auth.isAnonymous ? "Local only" : "Signed in with Apple")
                .font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(auth.isAnonymous
                         ? Color.dsOnSurfaceVariant.opacity(0.4)
                         : Color(hex: "34D399"))
        .padding(.horizontal, 10).padding(.vertical, 4)
        .background(
            auth.isAnonymous
                ? Color.dsOutlineVariant.opacity(0.1)
                : Color(hex: "34D399").opacity(0.1),
            in: Capsule()
        )
    }

    // MARK: — Focus stats grid

    // MARK: — Brain section

    private var brainSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("YOUR BRAIN")

            VStack(spacing: 8) {
                // Dominant state
                if let state = dominantState {
                    profileInsightRow(
                        icon: state.emoji, iconIsEmoji: true,
                        title: "Most common state: \(state.label)",
                        subtitle: state.description,
                        color: Color.dsPrimary
                    )
                } else {
                    profileInsightRow(
                        icon: "sparkles", iconIsEmoji: false,
                        title: "Patterns emerge after 3+ check-ins",
                        subtitle: "Log morning check-ins to see your brain signature.",
                        color: Color.dsOnSurfaceVariant.opacity(0.4)
                    )
                }

                // Peak focus hour
                if !peakFocusHour.isEmpty {
                    profileInsightRow(
                        icon: "⏰", iconIsEmoji: true,
                        title: "Peak focus window: \(peakFocusHour)",
                        subtitle: "This is when you tend to start sessions.",
                        color: Color(hex: "E8A838")
                    )
                }

                // Best day of week
                if !bestDayOfWeek.isEmpty && sessions.count >= 5 {
                    profileInsightRow(
                        icon: "📅", iconIsEmoji: true,
                        title: "Most active: \(bestDayOfWeek)",
                        subtitle: "You show up most consistently on this day.",
                        color: Color(hex: "4A9EFF")
                    )
                }
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: — Momentum section

    private var momentumSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("MOMENTUM")

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                statCard(
                    value: focusHours >= 1 ? String(format: "%.0fh", focusHours) : "\(totalFocusMinutes)m",
                    label: "Invested in yourself",
                    icon: "timer", color: Color.dsPrimary)
                statCard(
                    value: "\(totalSessions)",
                    label: "Times you showed up",
                    icon: "bolt.fill", color: Color(hex: "82C91E"))
                if longestSession > 0 {
                    statCard(
                        value: "\(longestSession)m",
                        label: "Longest session",
                        icon: "flame.fill", color: Color(hex: "E8A838"))
                }
                statCard(
                    value: "\(dayLogs.count)",
                    label: "Days checked in",
                    icon: "calendar.badge.checkmark", color: Color(hex: "4A9EFF"))
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: — Wellness section

    private var wellnessSection: some View {
        let hasSleep  = !sleepInsight.isEmpty
        let hasWater  = !hydrationInsight.isEmpty
        let hasOut    = !outdoorInsight.isEmpty
        guard hasSleep || hasWater || hasOut else { return AnyView(EmptyView()) }
        return AnyView(
            VStack(alignment: .leading, spacing: 10) {
                sectionHeader("BODY & ENERGY")

                VStack(spacing: 8) {
                    if hasSleep {
                        profileInsightRow(icon: "🌙", iconIsEmoji: true,
                                          title: "Sleep: \(sleepInsight)",
                                          subtitle: "Sleep is your most impactful focus variable.",
                                          color: Color(hex: "9B9EC7"))
                    }
                    if hasWater {
                        profileInsightRow(icon: "💧", iconIsEmoji: true,
                                          title: "Hydration: \(hydrationInsight)",
                                          subtitle: "Dehydration mimics fatigue and reduces focus.",
                                          color: Color(hex: "38BDF8"))
                    }
                    if hasOut {
                        profileInsightRow(icon: "🌿", iconIsEmoji: true,
                                          title: outdoorInsight,
                                          subtitle: "Sunlight and movement regulate your nervous system.",
                                          color: Color(hex: "82C91E"))
                    }
                }
            }
            .padding(.horizontal, 20)
        )
    }

    // MARK: — Pattern insights section

    private var insightsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("WHAT THE APP HAS LEARNED")

            VStack(spacing: 8) {
                ForEach(patternInsights, id: \.self) { insight in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color.dsPrimary)
                            .padding(.top, 1)
                        Text(insight)
                            .font(.system(size: 13))
                            .foregroundStyle(Color.dsOnBackground.opacity(0.8))
                            .lineSpacing(2)
                        Spacer()
                    }
                    .padding(12)
                    .background(Color.dsPrimary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: — Routines section

    private var routinesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("YOUR ROUTINES")

            VStack(spacing: 8) {
                ForEach(activeRoutines.prefix(10)) { routine in
                    Button { progressRoutine = routine } label: {
                        routineProgressRow(routine)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 20)
        .sheet(item: $progressRoutine) { routine in
            RoutineProgressSheet(event: routine)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.dsBackground)
        }
    }

    private func routineProgressRow(_ event: Event) -> some View {
        let accent     = Color(hex: event.color)
        let total30    = event.doneDates.filter {
            Calendar.current.isDateInLast30Days($0)
        }.count
        return HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(accent.opacity(0.1))
                    .frame(width: 38, height: 38)
                Image(systemName: event.categoryEnum?.icon ?? "repeat")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(accent)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(event.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.dsOnBackground)
                HStack(spacing: 10) {
                    Text("×\(event.activationCount) total")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45))
                    if total30 > 0 {
                        Text("\(total30)× this month")
                            .font(.system(size: 11))
                            .foregroundStyle(accent.opacity(0.7))
                    }
                }
            }
            Spacer()
            // Mini heatmap — last 7 days
            HStack(spacing: 3) {
                ForEach(0..<7, id: \.self) { offset in
                    let day = Calendar.current.date(byAdding: .day, value: -(6 - offset), to: Calendar.current.startOfDay(for: Date())) ?? Date()
                    let done = event.doneDates.contains { Calendar.current.isDate($0, inSameDayAs: day) }
                    RoundedRectangle(cornerRadius: 3)
                        .fill(done ? accent : Color.dsOutlineVariant.opacity(0.15))
                        .frame(width: 10, height: 10)
                }
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 11))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14)
            .strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
    }

    // MARK: — Account section

    private var accountSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("ACCOUNT")

            VStack(spacing: 0) {
                // Sync status row
                HStack(spacing: 12) {
                    Image(systemName: auth.isAnonymous ? "icloud.slash" : "icloud.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(auth.isAnonymous ? Color.dsOnSurfaceVariant.opacity(0.4) : Color(hex: "34D399"))
                        .frame(width: 20)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(auth.isAnonymous ? "Local storage only" : "Signed in with Apple")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.dsOnBackground)
                        if let email = auth.email, !auth.isAnonymous {
                            Text(email)
                                .font(.system(size: 11))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45))
                        } else if let last = cloudSync.lastSyncDate {
                            Text("Synced \(last, style: .relative) ago")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45))
                        } else {
                            Text(auth.isAnonymous ? "Enable sync to back up your data" : "Not yet synced")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45))
                        }
                    }
                    Spacer()
                }
                .padding(14)

                if auth.isAnonymous {
                    Divider().opacity(0.08).padding(.horizontal, 14)
                    Button { showUpgrade = true } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "icloud.and.arrow.up")
                                .font(.system(size: 13, weight: .semibold))
                            Text("Enable cloud backup")
                                .font(.system(size: 14, weight: .semibold))
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.dsPrimary.opacity(0.4))
                        }
                        .foregroundStyle(Color.dsPrimary)
                        .padding(14)
                    }
                    .buttonStyle(.plain)
                }
            }
            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color.dsOutlineVariant.opacity(0.12), lineWidth: 1))
        }
        .padding(.horizontal, 20)
    }

    // MARK: — Helpers

    private func profileInsightRow(icon: String, iconIsEmoji: Bool, title: String, subtitle: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Group {
                if iconIsEmoji {
                    Text(icon).font(.system(size: 20))
                        .frame(width: 36, height: 36)
                } else {
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(color)
                        .frame(width: 36, height: 36)
                }
            }
            .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.dsOnBackground)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
        }
        .padding(12)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14)
            .strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .bold))
            .tracking(1.5)
            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
    }

    private func statCard(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.dsOnBackground)
                .contentTransition(.numericText())
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(color.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14)
            .strokeBorder(color.opacity(0.12), lineWidth: 1))
    }

    // MARK: — Water section

    private var waterSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("HYDRATION — LAST 7 DAYS")

            HStack(spacing: 10) {
                // Average
                VStack(alignment: .leading, spacing: 6) {
                    Image(systemName: "drop.fill").font(.system(size: 14)).foregroundStyle(Color(hex: "2563EB"))
                    Text(avgWaterLast7 > 0 ? String(format: "%.1f", avgWaterLast7) : "—")
                        .font(.system(size: 24, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.dsOnBackground)
                    Text("avg glasses/day")
                        .font(.system(size: 11)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                    if !waterLast7Trend.isEmpty {
                        Text(waterLast7Trend).font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(waterLast7Trend.contains("↑") ? Color(hex: "22C55E") : Color(hex: "F97316"))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color(hex: "2563EB").opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color(hex: "2563EB").opacity(0.12), lineWidth: 1))

                // Goal days
                VStack(alignment: .leading, spacing: 6) {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 14)).foregroundStyle(Color(hex: "22C55E"))
                    Text("\(waterGoalDays)/7")
                        .font(.system(size: 24, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.dsOnBackground)
                    Text("days at full goal")
                        .font(.system(size: 11)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                    Text("12 glasses = 1.8L")
                        .font(.system(size: 10)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color(hex: "22C55E").opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color(hex: "22C55E").opacity(0.12), lineWidth: 1))
            }

            // 7-day bar chart
            if !recentLogs7.isEmpty {
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(recentLogs7.reversed(), id: \.date) { log in
                        let pct  = min(1.0, Double(log.waterGlasses) / 12.0)
                        let hit  = log.waterGlasses >= 12
                        let col  = hit ? Color(hex: "2563EB") : Color(hex: "2563EB").opacity(0.3)
                        let day  = shortDay(log.date)
                        VStack(spacing: 4) {
                            if log.waterGlasses > 0 {
                                Text("\(log.waterGlasses)")
                                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                                    .foregroundStyle(hit ? Color(hex: "2563EB") : Color.dsOnSurfaceVariant.opacity(0.4))
                            }
                            RoundedRectangle(cornerRadius: 4)
                                .fill(col)
                                .frame(height: max(4, pct * 48))
                                .frame(maxWidth: .infinity)
                            Text(day).font(.system(size: 9)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                        }
                    }
                }
                .frame(height: 72)
                .padding(.horizontal, 4)
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: — Food & Wellness trend section

    private var foodAndTrendSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("FOOD & OVERALL TREND")

            // Food score card
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(Color.dsOutlineVariant.opacity(0.1), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: CGFloat(max(0, foodHealthScore)) / 100)
                        .stroke(foodScoreColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.8), value: foodHealthScore)
                }
                .frame(width: 56, height: 56)
                .overlay(
                    Text(foodHealthScore < 0 ? "?" : "\(foodHealthScore)")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(foodScoreColor)
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text("Food health score")
                        .font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.dsOnBackground)
                    Text(foodScoreLabel)
                        .font(.system(size: 12, weight: .bold)).foregroundStyle(foodScoreColor)
                    Text("Based on 7 days of check-ins")
                        .font(.system(size: 10)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                }
                Spacer()
            }
            .padding(16)
            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))

            // Am I getting better?
            let trend = gettingBetterScore
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle().fill(trend.color.opacity(0.12)).frame(width: 40, height: 40)
                        Image(systemName: trend.trend.contains("↑") ? "arrow.up.right" : trend.trend.contains("↓") ? "arrow.down.right" : "arrow.right")
                            .font(.system(size: 16, weight: .bold)).foregroundStyle(trend.color)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Am I getting better?")
                            .font(.system(size: 12, weight: .bold)).tracking(0.3)
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                        Text(trend.trend)
                            .font(.system(size: 16, weight: .bold)).foregroundStyle(trend.color)
                    }
                }
                Text(trend.detail)
                    .font(.system(size: 12)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.55))
                    .lineSpacing(2)
            }
            .padding(16)
            .background(trend.color.opacity(0.04), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(trend.color.opacity(0.15), lineWidth: 1))
        }
        .padding(.horizontal, 20)
    }

    private func shortDay(_ date: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "E"
        return String(f.string(from: date).prefix(1))
    }

    private func wellnessCard(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.dsOnBackground)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(color.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14)
            .strokeBorder(color.opacity(0.12), lineWidth: 1))
    }

    private func profileField(label: String, placeholder: String, text: Binding<String>,
                              icon: String, multiline: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 11, weight: .semibold)).tracking(0.5)
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45))
            HStack(alignment: multiline ? .top : .center, spacing: 12) {
                Image(systemName: icon).font(.system(size: 14))
                    .foregroundStyle(Color.dsPrimary.opacity(0.6)).frame(width: 20)
                    .padding(.top, multiline ? 2 : 0)
                if multiline {
                    TextField(placeholder, text: text, axis: .vertical)
                        .lineLimit(3...6).font(.system(size: 15)).foregroundStyle(Color.dsOnBackground)
                } else {
                    TextField(placeholder, text: text)
                        .font(.system(size: 15)).foregroundStyle(Color.dsOnBackground)
                }
            }
            .padding(14)
            .background(Color.dsOnBackground.opacity(0.04), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Color.dsPrimary.opacity(0.2), lineWidth: 1))
        }
    }
}

// MARK: — Registration (required on first launch)

struct RegistrationView: View {
    var onComplete: () -> Void

    @Environment(\.modelContext) private var context
    @State private var step      = 0
    @State private var editName  = ""
    @State private var editBio   = ""
    @State private var editEmoji = "⚡️"
    @State private var editColor = "FF8C00"
    @State private var editAvData: Data? = nil

    var body: some View {
        ZStack {
            Color.dsBackground.ignoresSafeArea()

            VStack(spacing: 0) {

                // Progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color.dsOutlineVariant.opacity(0.15))
                        Rectangle()
                            .fill(Color.dsPrimary)
                            .frame(width: geo.size.width * CGFloat(step + 1) / 3)
                            .animation(.spring(response: 0.4), value: step)
                    }
                }
                .frame(height: 3)

                Spacer()

                Group {
                    switch step {
                    case 0: welcomeStep
                    case 1: nameStep
                    default: avatarStep
                    }
                }
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal:   .move(edge: .leading).combined(with: .opacity)
                ))
                .animation(.spring(response: 0.4, dampingFraction: 0.82), value: step)

                Spacer()

                // CTA button
                Button { advanceStep() } label: {
                    HStack(spacing: 10) {
                        Text(step == 2 ? "Get started" : "Continue")
                            .font(.system(size: 16, weight: .bold))
                        Image(systemName: step == 2 ? "checkmark" : "arrow.right")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(
                        canAdvance
                            ? LinearGradient(
                                colors: [Color.dsPrimary, Color(hex: "E07000")],
                                startPoint: .leading, endPoint: .trailing)
                            : LinearGradient(
                                colors: [Color.dsOnBackground.opacity(0.15), Color.dsOnBackground.opacity(0.15)],
                                startPoint: .leading, endPoint: .trailing),
                        in: RoundedRectangle(cornerRadius: 18)
                    )
                    .shadow(color: canAdvance ? Color.dsPrimary.opacity(0.3) : .clear, radius: 16, y: 8)
                }
                .buttonStyle(.plain)
                .disabled(!canAdvance)
                .padding(.horizontal, 24)
                .padding(.bottom, 52)
            }
        }
    }

    // MARK: — Steps

    private var welcomeStep: some View {
        VStack(spacing: 0) {
            Image("AppLogo")
                .resizable()
                .scaledToFill()
                .frame(width: 80, height: 80)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
                .padding(.bottom, 20)

            Text("Welcome to\nSpark Pulse")
                .font(.system(size: 32, weight: .bold, design: .serif))
                .foregroundStyle(Color.dsOnBackground)
                .multilineTextAlignment(.center)
                .padding(.bottom, 16)

            // Core pitch — 3 punti
            VStack(spacing: 10) {
                pitchRow(icon: "brain.head.profile", color: Color(hex: "7C3AED"),
                         text: "Tell the app how your brain feels right now")
                pitchRow(icon: "bolt.fill",          color: Color.dsPrimary,
                         text: "Get one clear direction — no list, no overwhelm")
                pitchRow(icon: "heart.fill",         color: Color(hex: "E05C5C"),
                         text: "No streaks. No shame. Just momentum.")
            }
            .padding(.horizontal, 4)
        }
        .padding(.horizontal, 32)
    }

    private var nameStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text("What's your name?")
                    .font(.system(size: 28, weight: .bold, design: .serif))
                    .foregroundStyle(Color.dsOnBackground)
                Text("Tell us a little about yourself.")
                    .font(.system(size: 15))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
            }

            VStack(spacing: 12) {
                TextField("Name *", text: $editName)
                    .font(.system(size: 17))
                    .foregroundStyle(Color(hex: "1A1C1E"))
                    .tint(Color.dsPrimary)
                    .padding(16)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(
                            Color.dsPrimary.opacity(editName.isEmpty ? 0.2 : 0.5),
                            lineWidth: 1.5))

                TextField("About you (optional)", text: $editBio, axis: .vertical)
                    .lineLimit(3...5)
                    .font(.system(size: 15))
                    .foregroundStyle(Color(hex: "1A1C1E"))
                    .tint(Color.dsPrimary)
                    .padding(16)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color(hex: "1A1C1E").opacity(0.12), lineWidth: 1))
            }
        }
        .padding(.horizontal, 24)
    }

    private func pitchRow(icon: String, color: Color, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 9))
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.75))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
    }

    private var avatarStep: some View {
        VStack(spacing: 16) {
            Text("Create your avatar")
                .font(.system(size: 26, weight: .bold, design: .serif))
                .foregroundStyle(Color.dsOnBackground)

            AvatarEditorView(
                emoji:      $editEmoji,
                colorHex:   $editColor,
                avatarData: $editAvData
            )
        }
        .padding(.horizontal, 24)
    }

    // MARK: — Logic

    private var canAdvance: Bool {
        if step == 1 { return !editName.trimmingCharacters(in: .whitespaces).isEmpty }
        return true
    }

    private func insertSampleRoutines() {
        let cal = Calendar.current
        let samples: [(title: String, cat: String, state: String, energy: Int, color: Int, days: [Int])] = [
            ("Morning reset",    "Recovery", "flat",      1, 2, [1,2,3,4,5]),
            ("Quick walk",       "Movement", "scattered", 1, 1, [1,2,3,4,5,6,7]),
            ("Deep focus block", "Focus",    "lockedIn",  3, 0, [1,2,3,4,5]),
        ]
        for s in samples {
            let e = Event(
                title:      s.title,
                startTime:  cal.date(bySettingHour: 8, minute: 0, second: 0, of: Date()) ?? Date(),
                type:       .routine,
                repeatDays: s.days,
                colorIndex: s.color
            )
            e.activationCategory = s.cat
            e.linkedState        = s.state
            e.energyRequirement  = s.energy
            context.insert(e)
        }
    }

    private func advanceStep() {
        if step < 2 {
            withAnimation { step += 1 }
        } else {
            UserProfileService.shared.save(
                name:       editName,
                bio:        editBio,
                emoji:      editEmoji,
                colorHex:   editColor,
                avatarData: editAvData
            )
            UserProfileService.shared.markRegistered()
            insertSampleRoutines()
            onComplete()
        }
    }
}

// MARK: — Array helpers

private extension Array where Element == Double {
    var average: Double {
        isEmpty ? 0 : reduce(0, +) / Double(count)
    }
}
