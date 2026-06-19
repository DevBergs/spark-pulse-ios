import SwiftUI
import StoreKit
import UserNotifications
import SwiftData

struct SettingsView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.modelContext) private var context
    @Query private var allIdeas: [IdeaItem]

    @State private var showPremiumUpgrade = false
    @State private var showMoodApps       = false
    @AppStorage("soundAlerts") private var soundAlerts = true

    #if DEBUG
    @AppStorage("devPremiumOverride") private var devPremiumOverride = false
    #endif

    private var vm: TimerViewModel { env.timerViewModel }
    private var isPremium: Bool {
        #if DEBUG
        return devPremiumOverride || env.storeKitService.isPremium
        #else
        return env.storeKitService.isPremium
        #endif
    }

    var body: some View {
        ZStack {
            Color.dsBackground.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {

                    // Header
                    header
                        .padding(.horizontal, 20)
                        .padding(.top, 60)
                        .padding(.bottom, 28)

                    // Alerts & Behavior
                    sectionLabel("ALERTS & BEHAVIOR")
                        .padding(.horizontal, 20)
                        .padding(.bottom, 12)

                    VStack(spacing: 0) {
                        toggleRow(title: "Sound Alerts", icon: "speaker.wave.2.fill", isOn: $soundAlerts)
                    }
                    .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 18))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .strokeBorder(Color.dsOutlineVariant.opacity(0.15), lineWidth: 1)
                    )
                    .padding(.horizontal, 16)
                    .padding(.bottom, 28)

                    // Recovery Apps
                    sectionLabel("RECOVERY APPS")
                        .padding(.horizontal, 20)
                        .padding(.bottom, 12)

                    Button { showMoodApps = true } label: {
                        settingsRow(icon: "arrow.triangle.branch", color: Color(hex: "82C91E"),
                                    title: "State App Shortcuts",
                                    subtitle: "Choose which external apps open per brain state")
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 28)

                    // About
                    sectionLabel("ABOUT")
                        .padding(.horizontal, 20)
                        .padding(.bottom, 12)

                    VStack(spacing: 0) {
                        Link(destination: URL(string: "https://sparkpulse.app/privacy")!) {
                            settingsRowChevron(icon: "lock.shield", color: Color(hex: "9B9EC7"), title: "Privacy Policy")
                        }
                        divider
                        Link(destination: URL(string: "https://sparkpulse.app/terms")!) {
                            settingsRowChevron(icon: "doc.text", color: Color(hex: "4A9EFF"), title: "Terms of Service")
                        }
                        divider
                        Link(destination: URL(string: "https://sparkpulse.app/support")!) {
                            settingsRowChevron(icon: "questionmark.circle", color: Color.dsPrimary, title: "Support & FAQ")
                        }
                        divider
                        HStack {
                            Image(systemName: "info.circle").font(.system(size: 14))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4)).frame(width: 20)
                            Text("Version")
                                .font(.system(size: 14)).foregroundStyle(Color.dsOnBackground)
                            Spacer()
                            Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                                .font(.system(size: 14)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                        }
                        .padding(.horizontal, 16).padding(.vertical, 14)
                    }
                    .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(Color.dsOutlineVariant.opacity(0.15), lineWidth: 1))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 28)

                    // DEV MODE — clean, minimal
                    #if DEBUG
                    sectionLabel("DEV")
                        .padding(.horizontal, 20).padding(.bottom, 12)
                    VStack(spacing: 0) {
                        HStack(spacing: 12) {
                            Image(systemName: "crown.fill").font(.system(size: 14))
                                .foregroundStyle(.orange).frame(width: 20)
                            Text("Premium override")
                                .font(.system(size: 14)).foregroundStyle(Color.dsOnBackground)
                            Spacer()
                            Toggle("", isOn: $devPremiumOverride).labelsHidden().tint(.orange)
                                .onChange(of: devPremiumOverride) { _, v in
                                    env.storeKitService.devPremiumOverride = v
                                }
                        }
                        .padding(.horizontal, 16).padding(.vertical, 14)
                        divider
                        HStack(spacing: 8) {
                            Button {
                                vm.workDuration = 5; vm.shortBreakDuration = 5
                                vm.longBreakDuration = 5; vm.timeRemaining = 5
                                vm.totalDuration = 5; vm.saveSettings()
                            } label: {
                                Label("5s timer", systemImage: "timer")
                                    .font(.system(size: 12, weight: .semibold)).frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent).tint(.orange)
                            Button {
                                vm.workDuration = 25*60; vm.shortBreakDuration = 5*60
                                vm.longBreakDuration = 15*60; vm.timeRemaining = 25*60
                                vm.totalDuration = 25*60; vm.saveSettings()
                            } label: {
                                Label("Reset 25m", systemImage: "arrow.counterclockwise")
                                    .font(.system(size: 12, weight: .semibold)).frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                        }
                        .padding(.horizontal, 16).padding(.vertical, 10)
                    }
                    .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(Color.dsOutlineVariant.opacity(0.15), lineWidth: 1))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 28)
                    #endif

                    Spacer().frame(height: 120)
                }
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showMoodApps) {
            NavigationStack { MoodAppsView() }
                .presentationBackground(Color.dsBackground)
        }
        .sheet(isPresented: $showPremiumUpgrade) {
            PremiumUpgradeView()
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: — Shared row helpers

    private func settingsRow(icon: String, color: Color, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 14)).foregroundStyle(color).frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.dsOnBackground)
                Text(subtitle).font(.system(size: 11)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
            }
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 11))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(Color.dsOutlineVariant.opacity(0.15), lineWidth: 1))
    }

    private func settingsRowChevron(icon: String, color: Color, title: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 14)).foregroundStyle(color).frame(width: 20)
            Text(title).font(.system(size: 14)).foregroundStyle(Color.dsOnBackground)
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 11))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
    }

    private var divider: some View {
        Divider().background(Color.dsOutlineVariant.opacity(0.12)).padding(.leading, 48)
    }

    // MARK: — Header

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 6) {
                Text("SYSTEM CONFIG")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(2)
                    .foregroundStyle(Color.dsPrimary)

                Text("Settings")
                    .font(.system(size: 36, weight: .bold, design: .serif))
                    .foregroundStyle(Color.dsOnBackground)
            }
            Spacer()
            InfoButton { env.infoConfig = HelpContent.settings }
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .bold))
            .tracking(2)
            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
    }

    // MARK: — Duration row

    private func durationRow(icon: String, color: Color, title: String, subtitle: String, value: Binding<Int>, range: ClosedRange<Int>, step: Int) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(color.opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundStyle(color)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.dsOnBackground)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.dsOnSurfaceVariant)
            }

            Spacer()

            HStack(spacing: 10) {
                Button {
                    let v = value.wrappedValue - step
                    if range.contains(v) { value.wrappedValue = v }
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.dsPrimary)
                        .frame(width: 28, height: 28)
                        .background(Color.dsPrimary.opacity(0.12))
                        .clipShape(Circle())
                }

                Text("\(value.wrappedValue)")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.dsOnBackground)
                    .frame(width: 30, alignment: .center)
                    .monospacedDigit()

                Button {
                    let v = value.wrappedValue + step
                    if range.contains(v) { value.wrappedValue = v }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.dsPrimary)
                        .frame(width: 28, height: 28)
                        .background(Color.dsPrimary.opacity(0.12))
                        .clipShape(Circle())
                }

                Text("min")
                    .font(.caption)
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                    .frame(width: 24, alignment: .leading)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
    }

    // MARK: — Toggle row

    private func toggleRow(title: String, icon: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                .frame(width: 28)

            Text(title)
                .font(.system(size: 15))
                .foregroundStyle(Color.dsOnBackground)

            Spacer()

            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(Color.dsPrimary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    // MARK: — Pro banner

    private var proBanner: some View {
        ZStack(alignment: .topTrailing) {
            // Glow
            Circle()
                .fill(Color.dsPrimary.opacity(0.12))
                .frame(width: 120, height: 120)
                .blur(radius: 40)
                .offset(x: 20, y: -20)

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("FOCUS LOCK PRO")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(Color.dsOnPrimary.opacity(0.8))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.dsOnPrimary.opacity(0.15))
                        .clipShape(Capsule())
                    Spacer()
                }

                Text("Unlock Peak Focus")
                    .font(.system(size: 22, weight: .bold, design: .serif))
                    .foregroundStyle(Color.dsOnPrimary)

                Text("Unlimited block profiles, detailed analytics, and exclusive focus soundscapes.")
                    .font(.subheadline)
                    .foregroundStyle(Color.dsOnPrimary.opacity(0.75))
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 12) {
                    Button("Upgrade — $2.99") { showPremiumUpgrade = true }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.dsPrimary)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.dsOnPrimary)
                        .clipShape(Capsule())

                    Button("Restore") {
                        Task { await env.storeKitService.restorePurchases() }
                    }
                    .font(.subheadline)
                    .foregroundStyle(Color.dsOnPrimary.opacity(0.6))
                }
            }
            .padding(20)
        }
        .background(
            LinearGradient(colors: [Color.dsPrimary, Color.dsSecondary], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 20)
        )
        .clipped()
    }

    // MARK: — Pro active badge

    private var proActiveBadge: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 18))
                .foregroundStyle(Color.dsPrimary)
            Text("Spark Pulse Pro · Active")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.dsOnBackground)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(Color.dsPrimary.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(Color.dsPrimary.opacity(0.2), lineWidth: 1)
        )
    }
}

// MARK: — Privacy Policy

struct PrivacyPolicyView: View {
    var body: some View {
        ZStack {
            Color.dsBackground.ignoresSafeArea()
            ScrollView {
                Text("Your data stays on your iPhone. No account. No email required. Spark Pulse has no server and no access to your data.")
                    .padding(24)
                    .font(.body)
                    .foregroundStyle(Color.dsOnSurfaceVariant)
            }
        }
        .navigationTitle("Privacy Policy")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: — File Share Sheet

import UIKit

struct FileShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

#Preview {
    NavigationStack { SettingsView() }
        .environmentObject(AppEnvironment())
}
