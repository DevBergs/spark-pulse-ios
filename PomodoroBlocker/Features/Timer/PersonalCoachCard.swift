import SwiftUI
import SwiftData

// MARK: — PersonalCoachCard
//
// Appears in the Spark tab once the user has ≥ 7 day logs.
// Shows pattern analysis (stats + correlations + food flags) + AI-generated personalised routine.
// Falls back to a statistics-only card if AI is unavailable.

struct PersonalCoachCard: View {
    let logs: [DayLog]

    @State private var advice:   String? = nil
    @State private var loading:  Bool    = false
    @State private var expanded: Bool    = false

    private var analysis: DayPatternAnalysis? { DayPatternAnalysis.from(logs: logs) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // Header row
            Button { withAnimation(.spring(response: 0.35)) { expanded.toggle() } } label: {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.dsPrimary.opacity(0.1))
                            .frame(width: 44, height: 44)
                        Image(systemName: "person.crop.circle.badge.checkmark")
                            .font(.system(size: 20))
                            .foregroundStyle(Color.dsPrimary)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("YOUR COACH")
                                .font(.system(size: 8, weight: .bold))
                                .tracking(1.3)
                                .foregroundStyle(Color.dsPrimary.opacity(0.7))
                            if Config.aiEnabled {
                                HStack(spacing: 3) {
                                    Image(systemName: "sparkle")
                                        .font(.system(size: 7, weight: .bold))
                                    Text("AI")
                                        .font(.system(size: 7, weight: .bold))
                                }
                                .foregroundStyle(Color.dsPrimary.opacity(0.5))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color.dsPrimary.opacity(0.08), in: Capsule())
                            }
                        }
                        Text("Based on your last \(logs.count) days")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.dsOnBackground)
                    }

                    Spacer()

                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.dsPrimary.opacity(0.4))
                }
                .padding(14)
            }
            .buttonStyle(.plain)

            if expanded, let a = analysis {
                Divider()
                    .background(Color.dsOutlineVariant.opacity(0.1))
                    .padding(.horizontal, 14)

                VStack(alignment: .leading, spacing: 16) {

                    // Stats grid
                    patternStats(a)

                    // Correlations (derived insights)
                    if !a.correlations.isEmpty {
                        correlationsSection(a.correlations)
                    }

                    // Food flags
                    if !a.unhealthyFoods.isEmpty {
                        foodFlagSection(a.unhealthyFoods)
                    }

                    // AI advice / loading / generate button
                    if loading {
                        loadingPlaceholder
                    } else if let text = advice {
                        adviceView(text)
                    } else if Config.aiEnabled {
                        generateButton(a)
                    } else {
                        adviceView(fallbackAdvice(a))
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 14)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(
            LinearGradient(
                colors: [Color.dsPrimary.opacity(0.06), Color.dsSurfaceLow],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 18)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(Color.dsPrimary.opacity(0.18), lineWidth: 1.5)
        )
        .task {
            guard Config.aiEnabled, let a = analysis, advice == nil else { return }
            await loadAdvice(a)
        }
    }

    // MARK: — Stats grid

    private func patternStats(_ a: DayPatternAnalysis) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("LAST \(a.dayCount) DAYS")
                .font(.system(size: 8, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(Color.dsOnBackground.opacity(0.25))

            LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 8) {
                statPill(icon: "face.smiling",   label: "Mood",      value: String(format: "%.1f/5", a.avgMood),    color: moodColor(a.avgMood))
                statPill(icon: "bolt.fill",       label: "Energy",    value: String(format: "%.1f/5", a.avgEnergy), color: energyColor(a.avgEnergy))
                statPill(icon: "brain.head.profile", label: "Stress", value: String(format: "%.1f/5", a.avgStress), color: stressColor(a.avgStress))
                statPill(icon: "moon.fill",       label: "Sleep",     value: String(format: "%.1fh", a.avgSleep),   color: Color(hex: "9B9EC7"))
                statPill(icon: "drop.fill",       label: "Water",     value: "\(Int(a.avgWater)) glasses",          color: Color(hex: "4A9EFF"))
                statPill(icon: "figure.run",      label: "Active",    value: "\(a.activeDays)/\(a.dayCount) days",  color: Color(hex: "82C91E"))
            }

            // Good days summary
            if a.goodDaysCount > 0 {
                HStack(spacing: 6) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(Color(hex: "E8A838"))
                    Text("\(a.goodDaysCount) high-performance day\(a.goodDaysCount == 1 ? "" : "s") — mood ≥ 4 & energy ≥ 4")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.dsOnBackground.opacity(0.55))
                }
                .padding(.top, 2)
            }
        }
    }

    private func statPill(icon: String, label: String, value: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundStyle(color)
                .frame(width: 28, height: 28)
                .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 9))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                Text(value)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.dsOnBackground)
            }
            Spacer()
        }
        .padding(8)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: — Correlations

    private func correlationsSection(_ items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("PATTERNS FOUND")
                .font(.system(size: 8, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(Color.dsOnBackground.opacity(0.25))

            ForEach(items, id: \.self) { item in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Color(hex: "82C91E").opacity(0.8))
                        .padding(.top, 1)
                    Text(item)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.dsOnBackground.opacity(0.7))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(10)
        .background(Color(hex: "82C91E").opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(hex: "82C91E").opacity(0.15), lineWidth: 1))
    }

    // MARK: — Food flags

    private func foodFlagSection(_ foods: [String]) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 11))
                .foregroundStyle(Color(hex: "E8A838"))
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 2) {
                Text("Frequent in your diet (≥ 40% of days):")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.dsOnBackground.opacity(0.6))
                Text(foods.joined(separator: ", "))
                    .font(.system(size: 11))
                    .foregroundStyle(Color(hex: "E8A838").opacity(0.9))
            }
        }
        .padding(10)
        .background(Color(hex: "E8A838").opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(hex: "E8A838").opacity(0.2), lineWidth: 1))
    }

    // MARK: — Advice view

    private func adviceView(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("YOUR DAILY ROUTINE")
                .font(.system(size: 8, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(Color.dsPrimary.opacity(0.5))

            let lines = text.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            ForEach(lines, id: \.self) { line in
                if line.hasPrefix("•") {
                    HStack(alignment: .top, spacing: 8) {
                        Text("•")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color.dsPrimary.opacity(0.6))
                        Text(line.dropFirst().trimmingCharacters(in: .whitespaces))
                            .font(.system(size: 13))
                            .foregroundStyle(Color.dsOnBackground.opacity(0.8))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Text(line)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.dsPrimary.opacity(0.7))
                        .italic()
                        .padding(.top, 4)
                }
            }

            if Config.aiEnabled {
                Button {
                    advice = nil
                    if let a = analysis { Task { await loadAdvice(a) } }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 10))
                        Text("Refresh")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundStyle(Color.dsPrimary.opacity(0.4))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: — Loading placeholder

    private var loadingPlaceholder: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("YOUR DAILY ROUTINE")
                .font(.system(size: 8, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(Color.dsPrimary.opacity(0.5))
            ForEach(0..<5, id: \.self) { i in
                HStack(spacing: 8) {
                    Text("•")
                        .foregroundStyle(Color.dsPrimary.opacity(0.4))
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.dsPrimary.opacity(0.07))
                        .frame(width: i % 2 == 0 ? 200 : 160, height: 11)
                }
            }
        }
        .padding(.top, 4)
    }

    // MARK: — Generate button

    private func generateButton(_ a: DayPatternAnalysis) -> some View {
        Button {
            Task { await loadAdvice(a) }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 13))
                Text("Generate my routine")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(Color.dsPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .background(Color.dsPrimary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.dsPrimary.opacity(0.2), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: — Load

    private func loadAdvice(_ a: DayPatternAnalysis) async {
        loading = true
        let result = await AIInsightService.shared.coachAdvice(analysis: a)
        withAnimation(.easeInOut(duration: 0.3)) {
            advice  = result ?? fallbackAdvice(a)
            loading = false
        }
    }

    // Static fallback when AI unavailable
    private func fallbackAdvice(_ a: DayPatternAnalysis) -> String {
        var bullets: [String] = []
        if a.avgSleep < 7  { bullets.append("• Aim for 7–8 hours of sleep — it's your foundation.") }
        if a.avgWater < 6  { bullets.append("• Drink at least 6 glasses of water every day.") }
        if a.avgStress > 3 { bullets.append("• High stress detected — build in a short break or walk each afternoon.") }
        if !a.bestDayActivities.isEmpty {
            bullets.append("• Your best days include \(a.bestDayActivities.prefix(2).joined(separator: " and ")) — keep it up.")
        }
        if !a.unhealthyFoods.isEmpty {
            bullets.append("• Reduce \(a.unhealthyFoods.first ?? "processed food") — it's appearing too often in your diet.")
        }
        bullets.append("• Use Spark sessions to protect deep focus time every day.")
        return bullets.joined(separator: "\n")
    }

    // MARK: — Color helpers

    private func moodColor(_ v: Double) -> Color {
        v >= 4 ? Color(hex: "82C91E") : v >= 3 ? Color(hex: "E8A838") : Color(hex: "E05C5C")
    }
    private func energyColor(_ v: Double) -> Color {
        v >= 4 ? Color.dsPrimary : v >= 3 ? Color(hex: "E8A838") : Color(hex: "9B9EC7")
    }
    private func stressColor(_ v: Double) -> Color {
        v <= 2 ? Color(hex: "82C91E") : v <= 3 ? Color(hex: "E8A838") : Color(hex: "E05C5C")
    }
}
