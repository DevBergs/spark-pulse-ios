import SwiftUI

// MARK: — Global Header (visiem tabiem)

struct GlobalHeader: View {
    @EnvironmentObject private var env:     AppEnvironment
    @StateObject private var profile = UserProfileService.shared

    @State private var showProfile      = false
    @State private var showNotifications = false
    @State private var showSettings     = false

    var body: some View {
        HStack(spacing: 10) {

            // Avatar — tappable → Profile
            Button { showProfile = true } label: {
                UserAvatarView(size: 34)
            }
            .buttonStyle(.plain)

            Spacer()

            // Center: App logo + name (brand wordmark)
            Button {
                withAnimation(.spring(response: 0.35)) {
                    env.infoConfig = HelpContent.forTab(env.selectedTab)
                }
            } label: {
                HStack(spacing: 6) {
                    Image("AppLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 30, height: 30)
                    Text("Spark Pulse")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.dsOnBackground)
                }
            }
            .buttonStyle(.plain)

            Spacer()

            // Bell
            Button { showNotifications = true } label: {
                Image(systemName: env.notificationsEnabled ? "bell.fill" : "bell.slash")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(
                        env.notificationsEnabled
                            ? Color.dsOnSurfaceVariant.opacity(0.6)
                            : Color.dsOnSurfaceVariant.opacity(0.25)
                    )
                    .frame(width: 32, height: 32)
                    .background(Color.dsOnBackground.opacity(0.05), in: Circle())
            }
            .buttonStyle(.plain)

            // Settings
            Button { showSettings = true } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                    .frame(width: 32, height: 32)
                    .background(Color.dsOnBackground.opacity(0.05), in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            Color.dsBackground.opacity(0.95)
                .background(.ultraThinMaterial)
                .ignoresSafeArea(edges: .top)
        )
        .overlay(
            Rectangle()
                .fill(Color.dsOutlineVariant.opacity(0.15))
                .frame(height: 1),
            alignment: .bottom
        )
        .sheet(isPresented: $showProfile) {
            ProfileSheet()
                .environmentObject(env.authService)
                .environmentObject(env.cloudSync)
                .presentationBackground(Color.dsBackground)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showNotifications) {
            NotificationSettingsSheet()
                .presentationDetents([.medium])
                .presentationBackground(Color.dsBackground)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showSettings) {
            NavigationStack { SettingsView() }
                .presentationBackground(Color.dsBackground)
        }
    }
}

// MARK: — Notification Settings Sheet

struct NotificationSettingsSheet: View {
    @EnvironmentObject private var env: AppEnvironment
    @AppStorage("notif_sessionEnd")   private var sessionEnd   = true
    @AppStorage("notif_breakRemind")  private var breakRemind  = true
    @AppStorage("notif_dailyRemind")  private var dailyRemind  = false
    @AppStorage("notif_dailyTime")    private var dailyTime    = 8 * 60  // minutes from midnight

    @State private var dailyDate = Calendar.current.date(bySettingHour: 8, minute: 0, second: 0, of: Date()) ?? Date()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Notifications")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color.dsOnBackground)
                Spacer()
                Toggle("", isOn: $env.notificationsEnabled)
                    .tint(Color.dsPrimary)
                    .labelsHidden()
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 20)

            Divider().padding(.horizontal, 20)

            VStack(spacing: 0) {
                notifRow(
                    icon: "timer",
                    color: Color.dsPrimary,
                    title: "Session end",
                    subtitle: "Alert when a Spark session completes",
                    binding: $sessionEnd
                )

                Divider().padding(.leading, 64)

                notifRow(
                    icon: "cup.and.saucer.fill",
                    color: Color(hex: "4A9EFF"),
                    title: "Break reminder",
                    subtitle: "Reminds you to start your break",
                    binding: $breakRemind
                )

                Divider().padding(.leading, 64)

                notifRow(
                    icon: "sun.max.fill",
                    color: Color(hex: "FFB347"),
                    title: "Daily reminder",
                    subtitle: "Morning motivation notification",
                    binding: $dailyRemind
                )

                if dailyRemind {
                    HStack {
                        Spacer().frame(width: 64)
                        DatePicker(
                            "Time",
                            selection: $dailyDate,
                            displayedComponents: .hourAndMinute
                        )
                        .tint(Color.dsPrimary)
                        .padding(.trailing, 20)
                        .padding(.vertical, 8)
                        .onChange(of: dailyDate) { _, d in
                            let h = Calendar.current.component(.hour,   from: d)
                            let m = Calendar.current.component(.minute, from: d)
                            dailyTime = h * 60 + m
                        }
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .disabled(!env.notificationsEnabled)
            .opacity(env.notificationsEnabled ? 1 : 0.35)
            .animation(.easeInOut(duration: 0.2), value: env.notificationsEnabled)
            .animation(.easeInOut(duration: 0.2), value: dailyRemind)

            Spacer()
        }
        .background(Color.dsBackground)
    }

    private func notifRow(icon: String, color: Color, title: String, subtitle: String, binding: Binding<Bool>) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(color)
                .frame(width: 36, height: 36)
                .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.dsOnBackground)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
            }

            Spacer()

            Toggle("", isOn: binding)
                .tint(Color.dsPrimary)
                .labelsHidden()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }
}
