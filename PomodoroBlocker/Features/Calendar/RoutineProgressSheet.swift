import SwiftUI

// MARK: — RoutineProgressSheet
// Rutīnas detalizētais progresa skats: vēsture, laiks, streaks, sasniegumi.

struct RoutineProgressSheet: View {
    let event: Event
    @Environment(\.dismiss) private var dismiss

    private var accent: Color { Color(hex: event.color) }
    private var cat: ActivationCategory? { event.categoryEnum }

    // MARK: — Computed stats

    private var totalMinutes: Int { Int(event.totalActivationSeconds / 60) }
    private var avgMinutesPerSession: Int {
        guard event.activationCount > 0 else { return 0 }
        return totalMinutes / event.activationCount
    }
    private var currentStreak: Int {
        guard !event.doneDates.isEmpty else { return 0 }
        let cal   = Calendar.current
        let today = cal.startOfDay(for: Date())
        var streak = 0
        var check  = today
        let sorted = event.doneDates.sorted(by: >)
        for date in sorted {
            let day = cal.startOfDay(for: date)
            if cal.isDate(day, inSameDayAs: check) || day == check {
                streak += 1
                check = cal.date(byAdding: .day, value: -1, to: check) ?? check
            } else {
                break
            }
        }
        return streak
    }
    private var bestStreak: Int {
        guard !event.doneDates.isEmpty else { return 0 }
        let cal    = Calendar.current
        let days   = Set(event.doneDates.map { cal.startOfDay(for: $0) }).sorted()
        var best   = 1
        var cur    = 1
        for i in 1..<days.count {
            let diff = cal.dateComponents([.day], from: days[i-1], to: days[i]).day ?? 0
            if diff == 1 { cur += 1; best = max(best, cur) }
            else { cur = 1 }
        }
        return best
    }
    private var last30Days: [Date] {
        let cal   = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (0..<30).compactMap { cal.date(byAdding: .day, value: -$0, to: today) }.reversed()
    }
    private func isDone(on date: Date) -> Bool {
        let cal = Calendar.current
        return event.doneDates.contains { cal.isDate($0, inSameDayAs: date) }
    }
    private var recentDoneDates: [Date] {
        event.doneDates.sorted(by: >).prefix(8).map { $0 }
    }
    private var weeklyAvg: Double {
        guard !event.doneDates.isEmpty else { return 0 }
        let cal   = Calendar.current
        let today = cal.startOfDay(for: Date())
        guard let start = cal.date(byAdding: .day, value: -28, to: today) else { return 0 }
        let count = event.doneDates.filter { $0 >= start }.count
        return Double(count) / 4.0
    }

    // MARK: — Body

    var body: some View {
        VStack(spacing: 0) {
            handle

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    heroCard
                    statsRow
                    heatmap
                    streakCard
                    if !recentDoneDates.isEmpty { recentList }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 40)
            }
        }
        .background(Color.dsBackground)
    }

    // MARK: — Handle

    private var handle: some View {
        ZStack {
            Capsule()
                .fill(Color.dsOutlineVariant.opacity(0.3))
                .frame(width: 36, height: 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 14)
        .padding(.bottom, 18)
    }

    // MARK: — Hero

    private var heroCard: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(accent.opacity(0.12))
                    .frame(width: 56, height: 56)
                Image(systemName: cat?.icon ?? "repeat")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(accent)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.system(size: 20, weight: .bold, design: .serif))
                    .foregroundStyle(Color.dsOnBackground)
                HStack(spacing: 8) {
                    if let cat {
                        Text(cat.rawValue)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(accent)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(accent.opacity(0.1), in: Capsule())
                    }
                    if !event.energyLabel.isEmpty {
                        Text(event.energyIcon + " " + event.energyLabel)
                            .font(.system(size: 11))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                    }
                }
            }
            Spacer()
        }
    }

    // MARK: — Stats row

    private var statsRow: some View {
        HStack(spacing: 10) {
            statCell(
                icon: "checkmark.circle.fill",
                color: Color.dsSuccess,
                value: "\(event.activationCount)",
                label: "Total done"
            )
            statCell(
                icon: "clock.fill",
                color: accent,
                value: totalMinutes >= 60
                    ? String(format: "%.1fh", Double(totalMinutes) / 60)
                    : "\(totalMinutes)m",
                label: "Total time"
            )
            statCell(
                icon: "chart.bar.fill",
                color: Color(hex: "F59E0B"),
                value: String(format: "%.1f×", weeklyAvg),
                label: "Per week"
            )
        }
    }

    private func statCell(icon: String, color: Color, value: String, label: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.dsOnBackground)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
    }

    // MARK: — 30-day heatmap

    private var heatmap: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("LAST 30 DAYS")
                    .font(.system(size: 9, weight: .bold)).tracking(1.5)
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                Spacer()
                Text("\(event.doneDates.filter { Calendar.current.isDateInLast30Days($0) }.count) completions")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
            }

            let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 10)
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(last30Days, id: \.self) { day in
                    let done = isDone(on: day)
                    let isToday = Calendar.current.isDateInToday(day)
                    RoundedRectangle(cornerRadius: 5)
                        .fill(done ? accent : Color.dsOutlineVariant.opacity(0.12))
                        .frame(height: 28)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .strokeBorder(isToday ? accent.opacity(0.6) : Color.clear, lineWidth: 1.5)
                        )
                        .overlay(
                            done
                            ? Image(systemName: "checkmark")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(Color.white)
                            : nil
                        )
                }
            }

            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 3).fill(accent).frame(width: 12, height: 12)
                Text("Completed").font(.system(size: 10)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                Spacer()
                Text(dayRangeLabel).font(.system(size: 10)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
            }
        }
        .padding(16)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
    }

    private var dayRangeLabel: String {
        let f = DateFormatter()
        f.dateFormat = "d MMM"
        guard let start = last30Days.first, let end = last30Days.last else { return "" }
        return "\(f.string(from: start)) – \(f.string(from: end))"
    }

    // MARK: — Streak card

    private var streakCard: some View {
        HStack(spacing: 16) {
            streakCell(
                value: currentStreak,
                label: "Current streak",
                icon: "flame.fill",
                color: currentStreak > 0 ? Color(hex: "F97316") : Color.dsOnSurfaceVariant.opacity(0.3)
            )
            Divider().frame(height: 50)
            streakCell(
                value: bestStreak,
                label: "Best streak",
                icon: "trophy.fill",
                color: bestStreak > 2 ? Color(hex: "F59E0B") : Color.dsOnSurfaceVariant.opacity(0.3)
            )
            Divider().frame(height: 50)
            streakCell(
                value: avgMinutesPerSession,
                label: "Avg min/session",
                icon: "clock.badge.checkmark",
                color: accent
            )
        }
        .padding(16)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
    }

    private func streakCell(value: Int, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(color)
            Text("\(value)")
                .font(.system(size: 24, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.dsOnBackground)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: — Recent completions

    private var recentList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("RECENT")
                .font(.system(size: 9, weight: .bold)).tracking(1.5)
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))

            VStack(spacing: 0) {
                ForEach(Array(recentDoneDates.enumerated()), id: \.element) { idx, date in
                    if idx > 0 { Divider().padding(.leading, 48) }
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(accent.opacity(0.1))
                                .frame(width: 32, height: 32)
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(accent)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(relativeDate(date))
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Color.dsOnBackground)
                            Text(fullDate(date))
                                .font(.system(size: 11))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                        }
                        Spacer()
                        if event.totalActivationSeconds > 0, event.activationCount > 0 {
                            Text("\(avgMinutesPerSession) min")
                                .font(.system(size: 12, weight: .medium, design: .monospaced))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                        }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 10)
                }
            }
            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
        }
    }

    // MARK: — Date formatters

    private func relativeDate(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date)     { return "Today" }
        if cal.isDateInYesterday(date) { return "Yesterday" }
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: date), to: cal.startOfDay(for: Date())).day ?? 0
        if days < 7 { return "\(days) days ago" }
        return fullDate(date)
    }

    private func fullDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "d MMM yyyy"
        return f.string(from: date)
    }
}

// MARK: — Calendar helper

extension Calendar {
    func isDateInLast30Days(_ date: Date) -> Bool {
        guard let start = self.date(byAdding: .day, value: -30, to: startOfDay(for: Date())) else { return false }
        return date >= start
    }
}
