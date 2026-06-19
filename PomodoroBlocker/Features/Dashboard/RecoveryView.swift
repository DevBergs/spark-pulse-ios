import SwiftUI

// MARK: — RecoveryView
// State-specific visual design: each BrainState has distinct colors, typography, step style.

struct RecoveryView: View {
    let state: BrainState
    let micro: MicroState?

    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.dismiss) private var dismiss

    @State private var showWhy          = false
    @State private var showAppPicker    = false
    @State private var savedAppsVersion = 0
    @State private var showAllApps      = false

    private var content: RecoveryContent { RecoveryContent.content(for: state, micro: micro) }
    private var curatedApps: [RecommendedApp] { RecommendedApp.all.filter { $0.states.contains(state) } }
    private var savedApps: [RecommendedApp] {
        _ = savedAppsVersion
        let ids = UserDefaults.standard.stringArray(forKey: "user_apps_\(state.rawValue)") ?? []
        return RecommendedApp.all.filter { ids.contains($0.id) }.sorted { $0.name < $1.name }
    }

    // MARK: — State-specific design tokens

    private var bg: Color {
        switch state {
        case .lockedIn:   return Color(hex: "F0FDF4")
        case .scattered:  return Color(hex: "FFF7ED")
        case .flat:       return Color(hex: "EFF6FF")
        case .overloaded: return Color(hex: "FFFBEB")
        }
    }

    private var heroColors: [Color] {
        switch state {
        case .lockedIn:   return [Color(hex: "052E16"), Color(hex: "166534")]
        case .scattered:  return [Color(hex: "7C2D12"), Color(hex: "C2410C")]
        case .flat:       return [Color(hex: "1E3A5F"), Color(hex: "2563EB")]
        case .overloaded: return [Color(hex: "78350F"), Color(hex: "B45309")]
        }
    }

    private var heroTagline: String {
        switch state {
        case .lockedIn:   return "You have momentum. Protect it."
        case .scattered:  return "Let's sort the noise."
        case .flat:       return "A gentle reset is all you need."
        case .overloaded: return "Step back. Breathe. You're okay."
        }
    }

    private var cardBg: Color {
        switch state {
        case .lockedIn:   return Color(hex: "DCFCE7")
        case .scattered:  return Color(hex: "FFEDD5")
        case .flat:       return Color(hex: "DBEAFE")
        case .overloaded: return Color(hex: "FEF3C7")
        }
    }

    private var primaryColor: Color { state.accentColor }

    private var ctaLabel: String {
        switch state {
        case .lockedIn:   return "Start 25-min sprint"
        case .scattered:  return "Start 10-min focus burst"
        case .flat:       return "Try a short task — 10 min"
        case .overloaded: return "Open breathing session"
        }
    }

    private var ctaIcon: String {
        switch state {
        case .lockedIn:   return "bolt.fill"
        case .scattered:  return "timer"
        case .flat:       return "play.fill"
        case .overloaded: return "wind"
        }
    }

    // MARK: — Body

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    heroHeader
                    mainContent
                }
            }
            .background(bg.ignoresSafeArea())
            .navigationTitle(state.emoji + "  " + state.label)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.7))
                            .frame(width: 28, height: 28)
                            .background(Color.white.opacity(0.15), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    InfoButton(onLiquid: true) { env.infoConfig = HelpContent.recovery }
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
        }
        .sheet(isPresented: $showAppPicker, onDismiss: { savedAppsVersion += 1 }) {
            AppPickerView(state: state)
        }
    }

    // MARK: — Hero header

    private var heroHeader: some View {
        ZStack(alignment: .bottomLeading) {
            // Gradient background
            LinearGradient(colors: heroColors, startPoint: .topLeading, endPoint: .bottomTrailing)

            // Ghost emoji watermark
            Text(state.emoji)
                .font(.system(size: 120))
                .opacity(0.12)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, 16)
                .padding(.bottom, 8)

            // Content
            VStack(alignment: .leading, spacing: 6) {
                // Micro label if exists
                if let micro {
                    Text(micro.icon + "  " + micro.label.uppercased())
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.8)
                        .foregroundStyle(Color.white.opacity(0.55))
                }

                Text(content.headline)
                    .font(.system(size: 28, weight: .black, design: .serif))
                    .foregroundStyle(Color.white)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)

                Text(heroTagline)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.white.opacity(0.6))

                // Duration pill
                HStack(spacing: 5) {
                    Image(systemName: "clock")
                        .font(.system(size: 10))
                    Text(content.duration)
                        .font(.system(size: 11, weight: .semibold))
                }
                .foregroundStyle(Color.white.opacity(0.75))
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(Color.white.opacity(0.12), in: Capsule())
                .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.top, 64)
            .padding(.bottom, 24)
        }
    }

    // MARK: — Main scrollable content

    private var mainContent: some View {
        VStack(alignment: .leading, spacing: 0) {

            // ── Steps card ────────────────────────────────────────────
            stepsCard
                .padding(.horizontal, 16)
                .padding(.top, 20)
                .padding(.bottom, 20)

            // ── Apps that help ────────────────────────────────────────
            if !curatedApps.isEmpty {
                sectionLabel("APPS THAT HELP")
                appsCard(curatedApps)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 20)
            }

            // ── Your apps ─────────────────────────────────────────────
            HStack {
                sectionLabel("YOUR APPS")
                Spacer()
                Button { showAppPicker = true } label: {
                    Text("Edit")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(primaryColor.opacity(0.7))
                }
                .buttonStyle(.plain)
                .padding(.trailing, 20)
                .padding(.bottom, 8)
            }

            if savedApps.isEmpty {
                Button { showAppPicker = true } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(primaryColor.opacity(0.5))
                        Text("Add apps you reach for in this state")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(primaryColor.opacity(0.1), lineWidth: 1.5))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
            } else {
                appsCard(savedApps)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 20)
            }

            // ── Bottom CTA ────────────────────────────────────────────
            bottomCTA
                .padding(.horizontal, 16)
                .padding(.bottom, 36)
        }
    }

    // MARK: — Steps card (state-specific step indicator style)

    private var stepsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(content.steps.enumerated()), id: \.offset) { i, step in
                    HStack(alignment: .top, spacing: 14) {
                        stepIndicator(index: i)
                        Text(step)
                            .font(.system(size: 14, weight: state == .lockedIn ? .semibold : .regular))
                            .foregroundStyle(Color.dsOnBackground.opacity(0.85))
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(18)

            // Why this works — collapsible
            Divider()
                .background(primaryColor.opacity(0.08))
                .padding(.horizontal, 18)

            Button {
                withAnimation(.spring(response: 0.32)) { showWhy.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "lightbulb")
                        .font(.system(size: 11))
                    Text("Why this works")
                        .font(.system(size: 12, weight: .medium))
                    Spacer()
                    Image(systemName: showWhy ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10))
                }
                .foregroundStyle(primaryColor.opacity(0.6))
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
            }
            .buttonStyle(.plain)

            if showWhy {
                Text(content.why)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                    .lineSpacing(4)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 16)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(Color.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20)
            .strokeBorder(primaryColor.opacity(0.15), lineWidth: 1.5))
        .shadow(color: primaryColor.opacity(0.06), radius: 12, y: 4)
    }

    @ViewBuilder
    private func stepIndicator(index: Int) -> some View {
        let label = "\(index + 1)"
        switch state {
        case .lockedIn:
            // Sharp square — electric, focused
            Text(label)
                .font(.system(size: 10, weight: .black, design: .monospaced))
                .foregroundStyle(Color(hex: "166534"))
                .frame(width: 22, height: 22)
                .background(Color(hex: "DCFCE7"), in: RoundedRectangle(cornerRadius: 4))

        case .scattered:
            // Bold circle — orange, organizing
            Text(label)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.white)
                .frame(width: 22, height: 22)
                .background(Color(hex: "EA580C"), in: Circle())

        case .flat:
            // Soft capsule — gentle
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Color(hex: "2563EB"))
                .frame(width: 22, height: 22)
                .background(Color(hex: "DBEAFE"), in: Capsule())

        case .overloaded:
            // Minimal dash line — breathing, grounding
            VStack(spacing: 2) {
                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Color(hex: "B45309"))
                Rectangle()
                    .fill(Color(hex: "B45309").opacity(0.25))
                    .frame(width: 16, height: 1.5)
            }
            .frame(width: 22)
        }
    }

    // MARK: — Apps card (max 3 visible, expandable)

    private func appsCard(_ apps: [RecommendedApp]) -> some View {
        let visible = showAllApps ? apps : Array(apps.prefix(3))
        let hasMore = apps.count > 3

        return VStack(spacing: 0) {
            ForEach(Array(visible.enumerated()), id: \.element.id) { i, app in
                Button { openApp(app) } label: {
                    HStack(spacing: 12) {
                        Image(systemName: app.icon)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(primaryColor)
                            .frame(width: 36, height: 36)
                            .background(cardBg, in: RoundedRectangle(cornerRadius: 10))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(app.name)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.dsOnBackground)
                            Text(app.purpose)
                                .font(.system(size: 11))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                        }

                        Spacer()

                        Text(app.isInstalled ? "Open →" : "Get →")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(primaryColor)
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(cardBg, in: Capsule())
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                }
                .buttonStyle(.plain)
                if i < visible.count - 1 || hasMore {
                    Divider().padding(.leading, 50).padding(.horizontal, 14)
                }
            }

            if hasMore {
                Button {
                    withAnimation(.spring(response: 0.3)) { showAllApps.toggle() }
                } label: {
                    Text(showAllApps ? "Show less" : "+ \(apps.count - 3) more apps")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(primaryColor.opacity(0.6))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.plain)
            }
        }
        .background(Color.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16)
            .strokeBorder(primaryColor.opacity(0.1), lineWidth: 1))
    }

    // MARK: — Bottom CTA

    private var bottomCTA: some View {
        let mood = state.toMoodState(micro: micro)

        return Button {
            if state.needsRecovery { env.activeMood = mood }
            withAnimation(.spring(response: 0.3)) { env.selectedTab = 2 }
            dismiss()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: ctaIcon)
                    .font(.system(size: 15, weight: .bold))
                Text(ctaLabel)
                    .font(.system(size: 16, weight: .bold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                LinearGradient(colors: heroColors, startPoint: .leading, endPoint: .trailing),
                in: RoundedRectangle(cornerRadius: 18)
            )
            .shadow(color: primaryColor.opacity(0.35), radius: 14, y: 5)
        }
        .buttonStyle(.plain)
    }

    // MARK: — Helpers

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .bold))
            .tracking(1.5)
            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
    }

    private func openApp(_ app: RecommendedApp) {
        if !app.deepLink.isEmpty, let url = URL(string: app.deepLink),
           UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        } else if let url = URL(string: app.appStoreURL) {
            UIApplication.shared.open(url)
        }
    }
}
