import SwiftUI
import SwiftData
import AuthenticationServices

// MARK: — AccountView

struct AccountView: View {
    @EnvironmentObject private var auth:  AuthService
    @EnvironmentObject private var sync:  CloudSyncManager
    @Environment(\.modelContext) private var context

    // SwiftData queries for deletion
    @Query private var allEvents:    [Event]
    @Query private var allDayLogs:   [DayLog]
    @Query private var allSessions:  [PomodoroSession]
    @Query private var allIdeas:     [IdeaItem]
    @Query private var allActivities:[QuickActivity]

    @State private var showUpgrade      = false
    @State private var showSignOut      = false
    @State private var showDeleteConfirm = false
    @State private var isLoading        = false
    @State private var isDeletingAll    = false
    @State private var errorMessage: String?
    @State private var showError        = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {

                // ── Account card ────────────────────────────────────────
                accountCard
                    .padding(.horizontal, 20)
                    .padding(.top, 20)

                // ── Sync status card ────────────────────────────────────
                syncStatusCard
                    .padding(.horizontal, 20)

                // ── Privacy note ────────────────────────────────────────
                privacyNote
                    .padding(.horizontal, 20)

                // ── Danger zone ──────────────────────────────────────────
                dangerZone
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
            }
        }
        .background(Color.dsBackground.ignoresSafeArea())
        .navigationTitle("Account & Sync")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showUpgrade) {
            AccountUpgradeView().environmentObject(auth)
        }
        .confirmationDialog("Sign out?", isPresented: $showSignOut, titleVisibility: .visible) {
            Button("Sign out", role: .destructive) { auth.signOut() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your data stays on this device.")
        }
        .confirmationDialog(
            "Delete account and all data?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete everything", role: .destructive) {
                Task { await deleteAllData() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes all your tasks, logs, sessions, and your account from Firebase. This cannot be undone.")
        }
        .overlay {
            if isDeletingAll {
                ZStack {
                    Color.black.opacity(0.4).ignoresSafeArea()
                    VStack(spacing: 16) {
                        ProgressView().tint(.white)
                        Text("Deleting all data…")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                }
            }
        }
        .alert("Error", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: { Text(errorMessage ?? "Something went wrong.") }
    }

    // MARK: — Delete all data

    private func deleteAllData() async {
        isDeletingAll = true
        let uid = auth.uid
        // 1. Delete Firestore data
        if let uid {
            await FirestoreService.shared.deleteAllUserData(uid: uid)
        }
        // 2. Delete Firebase Auth account
        try? await auth.deleteFirebaseAccount()
        // 3. Delete SwiftData
        await MainActor.run {
            allEvents.forEach    { context.delete($0) }
            allDayLogs.forEach   { context.delete($0) }
            allSessions.forEach  { context.delete($0) }
            allIdeas.forEach     { context.delete($0) }
            allActivities.forEach { context.delete($0) }
            try? context.save()
        }
        // 4. Clear UserDefaults
        let keys = ["focuslock.auth.uid", "focuslock.cloud.lastSync",
                    "focuslock.cloud.lastUpgradePrompt"]
        keys.forEach { UserDefaults.standard.removeObject(forKey: $0) }
        isDeletingAll = false
    }

    // MARK: — Account card

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: 0) {

            HStack(spacing: 14) {
                // Avatar
                ZStack {
                    Circle()
                        .fill(auth.isAnonymous
                              ? Color.dsOutlineVariant.opacity(0.15)
                              : Color.dsPrimary.opacity(0.1))
                        .frame(width: 52, height: 52)
                    Image(systemName: auth.isAnonymous ? "person.fill" : "checkmark.shield.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(auth.isAnonymous
                                         ? Color.dsOnSurfaceVariant.opacity(0.4)
                                         : Color.dsPrimary)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(auth.isAnonymous ? "Local account" : (auth.displayName ?? "Signed in"))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.dsOnBackground)
                    Text(auth.isAnonymous
                         ? "Data stored on this device only"
                         : (auth.email ?? "Apple ID"))
                        .font(.system(size: 12))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                }
                Spacer()
            }
            .padding(16)

            if auth.isAnonymous {
                Divider().opacity(0.08).padding(.horizontal, 16)

                Button {
                    showUpgrade = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "icloud.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.dsPrimary)
                        Text("Enable cloud sync & backup")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.dsPrimary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.dsPrimary.opacity(0.4))
                    }
                    .padding(16)
                }
                .buttonStyle(.plain)

            } else {
                Divider().opacity(0.08).padding(.horizontal, 16)

                Button {
                    showSignOut = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                            .font(.system(size: 14))
                            .foregroundStyle(Color(hex: "E05C5C"))
                        Text("Sign out")
                            .font(.system(size: 14))
                            .foregroundStyle(Color(hex: "E05C5C"))
                        Spacer()
                    }
                    .padding(16)
                }
                .buttonStyle(.plain)
            }
        }
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(Color.dsOutlineVariant.opacity(0.12), lineWidth: 1))
    }

    // MARK: — Sync status card

    private var syncStatusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("SYNC STATUS")
                .font(.system(size: 9, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))

            HStack(spacing: 10) {
                syncStatusDot
                VStack(alignment: .leading, spacing: 2) {
                    Text(syncStatusTitle)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.dsOnBackground)
                    if let date = sync.lastSyncDate {
                        Text("Last synced: \(date, style: .relative) ago")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45))
                    } else if auth.isAnonymous {
                        Text("Sign in to enable cloud sync")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45))
                    }
                }
                Spacer()
            }
            .padding(14)
            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
        }
    }

    private var syncStatusDot: some View {
        let color: Color = {
            switch sync.syncStatus {
            case .idle:           return auth.isAnonymous ? Color.dsOutlineVariant : Color(hex: "34D399")
            case .syncing:        return Color(hex: "F59E0B")
            case .success:        return Color(hex: "34D399")
            case .failed:         return Color(hex: "F87171")
            }
        }()
        return Circle().fill(color).frame(width: 8, height: 8)
    }

    private var syncStatusTitle: String {
        switch sync.syncStatus {
        case .idle:           return auth.isAnonymous ? "Local only" : "Synced"
        case .syncing:        return "Syncing…"
        case .success:        return "Sync complete"
        case .failed(let r):  return "Sync failed: \(r)"
        }
    }

    // MARK: — Privacy note

    private var dangerZone: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("DATA")
                .font(.system(size: 9, weight: .bold)).tracking(1.5)
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))

            VStack(spacing: 0) {
                Button { showDeleteConfirm = true } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "trash.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(Color(hex: "E05C5C"))
                            .frame(width: 20)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Delete Account & All Data")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Color(hex: "E05C5C"))
                            Text("Permanently removes everything. Cannot be undone.")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45))
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16).padding(.vertical, 14)
                }
                .buttonStyle(.plain)
            }
            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color(hex: "E05C5C").opacity(0.2), lineWidth: 1))
        }
    }

    private var privacyNote: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "lock.shield")
                .font(.system(size: 13))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                .padding(.top, 1)
            Text("Your data is private. No analytics on your tasks or mood. No social features. Focus Lock only reads your own data — nothing is shared.")
                .font(.system(size: 11))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
    }
}
