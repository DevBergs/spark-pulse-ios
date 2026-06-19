import SwiftUI

// MARK: — Spark Pulse — Full mood recovery experience (8 screens)

struct MoodPulseView: View {
    let mood: MoodState
    @EnvironmentObject private var env:  AppEnvironment
    @EnvironmentObject private var vm:   TimerViewModel

    private var d: PulseScreenData { mood.pulseData }

    var body: some View {
        ZStack(alignment: .top) {
            Color(hex: "F8F9FA").ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    heroSection.frame(height: 260)
                    contentSection
                        .padding(.horizontal, 20)
                        .padding(.top, 28)
                        .padding(.bottom, 140)
                }
            }
            .ignoresSafeArea(edges: .top)

            // ── Close button ─────────────────────────────────────────────
            HStack {
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        env.activeMood = nil
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 12, weight: .bold))
                        Text("Back")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.black.opacity(0.18), in: Capsule())
                }
                .buttonStyle(.plain)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 56)
        }
    }

    // MARK: — Hero

    private var heroSection: some View {
        ZStack(alignment: .bottomLeading) {
            // Gradient
            LinearGradient(
                colors: d.heroColors,
                startPoint: .topTrailing,
                endPoint: .bottomLeading
            )

            // Ghost decoration circles
            Circle()
                .fill(.white.opacity(0.06))
                .frame(width: 220, height: 220)
                .offset(x: -50, y: 50)

            Circle()
                .fill(.white.opacity(0.04))
                .frame(width: 130, height: 130)
                .offset(x: 240, y: 70)

            // Large ghost symbol
            Image(systemName: d.heroSymbol)
                .font(.system(size: 190, weight: .black))
                .foregroundStyle(.white.opacity(0.09))
                .offset(x: 80, y: -10)

            // Badge
            if let badge = d.badge {
                Text(badge)
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(d.badgeOrange ? .white : Color(hex: "1A1C1E").opacity(0.65))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        d.badgeOrange
                            ? Color(hex: "FF8C00")
                            : .white.opacity(0.8),
                        in: Capsule()
                    )
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
            }
        }
        .clipped()
    }

    // MARK: — Content

    @ViewBuilder
    private var contentSection: some View {
        VStack(alignment: .leading, spacing: 20) {

            // Title + description
            VStack(alignment: .leading, spacing: 10) {
                Text(d.title)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Color(hex: "1A1C1E"))
                    .fixedSize(horizontal: false, vertical: true)

                Text(d.description)
                    .font(.system(size: 16))
                    .foregroundStyle(Color(hex: "42474E"))
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Activity card
            activityCard

            // CTA
            ctaStack

            // Stats row (optional)
            if let stats = d.statsCards {
                statsRow(stats)
            }

            // Info / quote card (optional)
            if let info = d.extraInfo {
                infoCard(info, isQuote: d.extraIsQuote)
            }
        }
    }

    // MARK: — Activity card

    private var activityCard: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: d.activityIcon)
                .font(.system(size: 20))
                .foregroundStyle(mood.accentColor)
                .frame(width: 48, height: 48)
                .background(mood.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))

            Text(d.activityText)
                .font(.system(size: 15))
                .foregroundStyle(Color(hex: "42474E"))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
        }
        .padding(16)
        .background(.white, in: RoundedRectangle(cornerRadius: 18))
        .shadow(color: Color(hex: "1A1C1E").opacity(0.06), radius: 12, y: 4)
    }

    // MARK: — CTA stack

    private var ctaStack: some View {
        VStack(spacing: 12) {
            // Primary CTA
            Button { executeCTA() } label: {
                HStack(spacing: 10) {
                    Image(systemName: d.ctaIcon)
                        .font(.system(size: 15, weight: .semibold))
                    Text(d.ctaText)
                        .font(.system(size: 16, weight: .bold))
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .frame(height: 56)
                .background(
                    LinearGradient(
                        colors: [Color(hex: "FF8C00"), Color(hex: "E07000")],
                        startPoint: .leading, endPoint: .trailing
                    ),
                    in: RoundedRectangle(cornerRadius: 18)
                )
                .shadow(color: Color(hex: "FF8C00").opacity(0.35), radius: 16, y: 8)
            }
            .buttonStyle(.plain)

            // Secondary — timer + close
            if d.ctaAction != .startTimer {
                HStack(spacing: 10) {
                    // Start 10-min timer
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            env.activeMood = nil
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                            vm.start()
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "timer")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Start \(vm.workDuration / 60)-min timer")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundStyle(Color(hex: "FF8C00"))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(hex: "FF8C00").opacity(0.1), in: Capsule())
                        .overlay(Capsule().strokeBorder(Color(hex: "FF8C00").opacity(0.2), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            env.activeMood = nil
                        }
                    } label: {
                        Text("Close")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color(hex: "42474E").opacity(0.4))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: — Stats row

    private func statsRow(_ stats: [(String, String, String, Color)]) -> some View {
        HStack(spacing: 12) {
            ForEach(stats, id: \.0) { item in
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 5) {
                        Image(systemName: item.2)
                            .font(.system(size: 12))
                            .foregroundStyle(item.3)
                        Text(item.0)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Color(hex: "42474E").opacity(0.55))
                    }
                    Text(item.1)
                        .font(.system(size: 18, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(hex: "1A1C1E"))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(.white, in: RoundedRectangle(cornerRadius: 16))
                .shadow(color: Color(hex: "1A1C1E").opacity(0.05), radius: 8, y: 3)
            }
        }
    }

    // MARK: — Info / quote card

    private func infoCard(_ text: String, isQuote: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: isQuote ? "bolt.fill" : "info.circle.fill")
                .font(.system(size: 16))
                .foregroundStyle(isQuote ? Color(hex: "FF8C00") : Color(hex: "4A9EFF"))
                .padding(.top, 1)

            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(Color(hex: "42474E"))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .italic(isQuote)
        }
        .padding(16)
        .background(
            isQuote ? Color(hex: "FFF5E6") : Color(hex: "E8F4FF"),
            in: RoundedRectangle(cornerRadius: 16)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(
                    isQuote
                        ? Color(hex: "FF8C00").opacity(0.2)
                        : Color(hex: "4A9EFF").opacity(0.2),
                    lineWidth: 1
                )
        )
    }

    // MARK: — CTA action executor

    private func executeCTA() {
        switch d.ctaAction {
        case .startTimer:
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                env.activeMood = nil
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                vm.start()
            }

        case .openApp:
            let rec    = mood.recommendation
            let scheme = UserDefaults.standard.string(forKey: "\(rec.settingsKey)_scheme") ?? rec.appScheme
            let name   = UserDefaults.standard.string(forKey: "\(rec.settingsKey)_name")   ?? rec.appName

            guard let scheme, let url = URL(string: scheme) else { return }

            let ud = UserDefaults.standard
            ud.set(true,           forKey: "mood_return_pending")
            ud.set(Date(),         forKey: "mood_return_time")
            ud.set(mood.rawValue,  forKey: "mood_return_mood")
            ud.set(name ?? "",     forKey: "mood_return_app")

            UIApplication.shared.open(url, options: [:]) { success in
                if !success, let n = name {
                    let q = n.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? n
                    if let store = URL(string: "https://apps.apple.com/search?term=\(q)") {
                        UIApplication.shared.open(store)
                    }
                }
            }

        case .openTab(let index):
            withAnimation(.spring(response: 0.3)) {
                env.activeMood  = nil
                env.selectedTab = index
            }
        }
    }
}

// MARK: — Screen data model

enum PulseCTAAction: Equatable {
    case startTimer
    case openApp
    case openTab(Int)
}

struct PulseScreenData {
    let badge:        String?
    let badgeOrange:  Bool
    let title:        String
    let description:  String
    let activityIcon: String
    let activityText: String
    let ctaText:      String
    let ctaIcon:      String
    let ctaAction:    PulseCTAAction
    let heroColors:   [Color]
    let heroSymbol:   String
    let extraInfo:    String?
    let extraIsQuote: Bool
    let statsCards:   [(String, String, String, Color)]?
}

// MARK: — MoodState extension → pulseData

extension MoodState {
    var pulseData: PulseScreenData {
        switch self {

        case .great:
            return PulseScreenData(
                badge: "⚡ YOU'RE ON",
                badgeOrange: true,
                title: "You're full of energy!",
                description: "Ride this wave — get your biggest task done now.",
                activityIcon: "timer",
                activityText: "Start a 25-minute Spark session and knock out your top priority.",
                ctaText: "Start working",
                ctaIcon: "bolt.fill",
                ctaAction: .startTimer,
                heroColors: [Color(hex: "FF8C00"), Color(hex: "FFB347"), Color(hex: "FFD166")],
                heroSymbol: "bolt.fill",
                extraInfo: nil,
                extraIsQuote: false,
                statsCards: [
                    ("Daily goal", "75%",    "target",     Color(hex: "82C91E")),
                    ("Streak",     "5 days", "flame.fill", Color(hex: "FF8C00"))
                ]
            )

        case .motivated:
            return PulseScreenData(
                badge: "☀️ ACTIVE MOOD",
                badgeOrange: false,
                title: "Motivation is on your side!",
                description: "Your mind is ready for action. Don't let it cool down.",
                activityIcon: "flame.fill",
                activityText: "Start with your most important task. The momentum is now — use it.",
                ctaText: "Let's go!",
                ctaIcon: "arrow.right.circle.fill",
                ctaAction: .startTimer,
                heroColors: [Color(hex: "FF6B35"), Color(hex: "FFA726"), Color(hex: "FFD54F")],
                heroSymbol: "sun.max.fill",
                extraInfo: nil,
                extraIsQuote: false,
                statsCards: nil
            )

        case .okay:
            return PulseScreenData(
                badge: nil,
                badgeOrange: false,
                title: "Everything is fine.",
                description: "A calm start is the best start. No rush needed.",
                activityIcon: "wind",
                activityText: "Do a 2-minute breathing exercise — 4 seconds in, 4 out. Then begin.",
                ctaText: "Start slow",
                ctaIcon: "play.circle.fill",
                ctaAction: .startTimer,
                heroColors: [Color(hex: "4FC3F7"), Color(hex: "81D4FA"), Color(hex: "B3E5FC")],
                heroSymbol: "water.waves",
                extraInfo: nil,
                extraIsQuote: false,
                statsCards: nil
            )

        case .bored:
            return PulseScreenData(
                badge: "MENTAL STATE: BOREDOM",
                badgeOrange: false,
                title: "Bored? Turn it into curiosity.",
                description: "Your brain is craving new input. Boredom is a signal.",
                activityIcon: "lightbulb.fill",
                activityText: "Try a new routine task or change your environment — even 10 minutes somewhere else works wonders.",
                ctaText: "Find a challenge",
                ctaIcon: "arrow.right.circle.fill",
                ctaAction: .openApp,
                heroColors: [Color(hex: "8BC34A"), Color(hex: "CDDC39"), Color(hex: "F9E04B")],
                heroSymbol: "laptopcomputer",
                extraInfo: "Research shows: changing your environment boosts creativity and focus by 45% with no other changes.",
                extraIsQuote: false,
                statsCards: nil
            )

        case .overthinking:
            return PulseScreenData(
                badge: nil,
                badgeOrange: false,
                title: "Too many thoughts?",
                description: "Pause for a moment. Let's help you sort them out.",
                activityIcon: "pencil.and.list.clipboard",
                activityText: "Do a 5-minute brain dump in your Idea Box — no filter, write everything that comes to mind.",
                ctaText: "Dump your thoughts",
                ctaIcon: "square.and.pencil",
                ctaAction: .openTab(3),
                heroColors: [Color(hex: "7E57C2"), Color(hex: "B39DDB"), Color(hex: "CE93D8")],
                heroSymbol: "tornado",
                extraInfo: nil,
                extraIsQuote: false,
                statsCards: nil
            )

        case .stressed:
            return PulseScreenData(
                badge: "⚡ STRESSED MODE",
                badgeOrange: true,
                title: "Reduce the pressure.",
                description: "Stress is a signal that you need a break.",
                activityIcon: "leaf.fill",
                activityText: "Grounding: notice 5 things around you, name them. Breathe slowly and deeply.",
                ctaText: "Start a break",
                ctaIcon: "play.circle.fill",
                ctaAction: .openApp,
                heroColors: [Color(hex: "26C6DA"), Color(hex: "80DEEA"), Color(hex: "B2EBF2")],
                heroSymbol: "mountain.2.fill",
                extraInfo: "Did you know? Even 5 minutes of meditation reduces cortisol by 20% and improves focus.",
                extraIsQuote: false,
                statsCards: nil
            )

        case .angry:
            return PulseScreenData(
                badge: nil,
                badgeOrange: false,
                title: "Cool down.",
                description: "Anger is energy. Let's redirect it somewhere useful.",
                activityIcon: "dumbbell.fill",
                activityText: "Release the tension: drink a glass of water and do 10 squats. Physical movement helps.",
                ctaText: "Reset your energy",
                ctaIcon: "arrow.clockwise.circle.fill",
                ctaAction: .openApp,
                heroColors: [Color(hex: "FF5252"), Color(hex: "FF8A65"), Color(hex: "FFAB91")],
                heroSymbol: "flame.fill",
                extraInfo: nil,
                extraIsQuote: false,
                statsCards: [
                    ("Water",      "0.3 L",   "drop.fill",  Color(hex: "4A9EFF")),
                    ("Heart rate", "112 BPM", "heart.fill", Color(hex: "FF4D4D"))
                ]
            )

        case .sad:
            return PulseScreenData(
                badge: nil,
                badgeOrange: false,
                title: "It's okay to feel this way.",
                description: "Even the smallest step today is a win.",
                activityIcon: "figure.walk",
                activityText: "Go for a 10-minute walk outside. No phone, no goal — just you and the fresh air.",
                ctaText: "Go for a walk",
                ctaIcon: "arrow.right.circle.fill",
                ctaAction: .openApp,
                heroColors: [Color(hex: "90CAF9"), Color(hex: "B0BEC5"), Color(hex: "CFD8DC")],
                heroSymbol: "cloud.drizzle.fill",
                extraInfo: "\"You are not alone in how you feel. Every step forward is a victory, no matter how small.\"",
                extraIsQuote: true,
                statsCards: nil
            )
        }
    }
}
