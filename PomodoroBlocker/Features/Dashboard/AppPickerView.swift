import SwiftUI

// MARK: — AppPickerView
// Shows installed apps first ("On your iPhone"), then the rest ("More apps").
// canOpenURL() checks require LSApplicationQueriesSchemes in Info.plist.

struct AppPickerView: View {
    let state: BrainState

    @Environment(\.dismiss) private var dismiss
    @State private var savedIDs: Set<String> = []
    @State private var installedIDs: Set<String> = []

    private var udKey: String { "user_apps_\(state.rawValue)" }

    private var allForState: [RecommendedApp] { RecommendedApp.all.filter { $0.states.contains(state) } }
    private var otherApps:   [RecommendedApp] { RecommendedApp.all.filter { !$0.states.contains(state) } }

    private var installed:    [RecommendedApp] { RecommendedApp.all.filter { installedIDs.contains($0.id) } }
    private var notInstalled: [RecommendedApp] { RecommendedApp.all.filter { !installedIDs.contains($0.id) } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {

                    Text("Choose apps that help you when you're \(state.label.lowercased()). Installed apps appear at the top.")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.55))
                        .lineSpacing(3)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 20)

                    // ── ON YOUR iPHONE ────────────────────────────────────
                    if !installed.isEmpty {
                        sectionLabel("ON YOUR iPHONE")

                        appList(installed)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 24)
                    }

                    // ── SUGGESTED FOR THIS STATE ──────────────────────────
                    let suggestedNotInstalled = allForState.filter { !installedIDs.contains($0.id) }
                    if !suggestedNotInstalled.isEmpty {
                        sectionLabel("SUGGESTED FOR \(state.label.uppercased())")

                        appList(suggestedNotInstalled)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 24)
                    }

                    // ── MORE APPS ─────────────────────────────────────────
                    let more = otherApps.filter { !installedIDs.contains($0.id) }
                    if !more.isEmpty {
                        sectionLabel("MORE APPS")

                        appList(more)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 32)
                    }
                }
            }
            .background(Color.dsBackground.ignoresSafeArea())
            .navigationTitle("Your Apps")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { save(); dismiss() }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(state.accentColor)
                }
            }
            .onAppear {
                savedIDs   = Set(UserDefaults.standard.stringArray(forKey: udKey) ?? [])
                installedIDs = Set(RecommendedApp.all.filter { $0.isInstalled }.map { $0.id })
            }
        }
    }

    // MARK: — App list card

    private func appList(_ apps: [RecommendedApp]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(apps.enumerated()), id: \.element.id) { i, app in
                appRow(app)
                if i < apps.count - 1 {
                    Divider().padding(.leading, 54).padding(.horizontal, 16)
                }
            }
        }
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(Color.dsOutlineVariant.opacity(0.15), lineWidth: 1))
    }

    // MARK: — Row

    private func appRow(_ app: RecommendedApp) -> some View {
        let isOn      = savedIDs.contains(app.id)
        let installed = installedIDs.contains(app.id)

        return Button {
            withAnimation(.spring(response: 0.2)) {
                if isOn { savedIDs.remove(app.id) }
                else     { savedIDs.insert(app.id) }
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: app.icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(isOn ? state.accentColor : Color.dsOnSurfaceVariant.opacity(0.4))
                    .frame(width: 36, height: 36)
                    .background(
                        isOn ? state.accentColor.opacity(0.1) : Color.dsOutlineVariant.opacity(0.1),
                        in: RoundedRectangle(cornerRadius: 10)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(app.name)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.dsOnBackground)
                        if installed {
                            Text("installed")
                                .font(.system(size: 9, weight: .medium))
                                .foregroundStyle(Color(hex: "34D399"))
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Color(hex: "34D399").opacity(0.1), in: Capsule())
                        }
                    }
                    Text(app.purpose)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                }

                Spacer()

                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(isOn ? state.accentColor : Color.dsOutlineVariant.opacity(0.4))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isOn)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .bold))
            .tracking(1.5)
            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
    }

    private func save() {
        UserDefaults.standard.set(Array(savedIDs), forKey: udKey)
    }
}
