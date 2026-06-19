import SwiftUI
import AuthenticationServices

// MARK: — AccountUpgradeView
// Non-intrusive upgrade prompt. Shown after 3+ sessions, max once per 7 days.
// Framing: privacy-first, benefit-clear, zero pressure.

struct AccountUpgradeView: View {
    @EnvironmentObject private var auth: AuthService
    @Environment(\.dismiss)  private var dismiss

    @State private var isLoading   = false
    @State private var didSucceed  = false
    @State private var errorMessage: String?
    @State private var showError   = false

    var body: some View {
        VStack(spacing: 0) {

            // Drag handle
            Capsule()
                .fill(Color.dsOutlineVariant.opacity(0.35))
                .frame(width: 36, height: 4)
                .padding(.top, 14)
                .padding(.bottom, 24)

            if didSucceed {
                // Success state
                ZStack {
                    Circle()
                        .fill(Color(hex: "34D399").opacity(0.12))
                        .frame(width: 72, height: 72)
                    Image(systemName: "checkmark.icloud.fill")
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(Color(hex: "34D399"))
                }
                .padding(.bottom, 20)

                Text("Signed in with Apple")
                    .font(.system(size: 22, weight: .bold, design: .serif))
                    .foregroundStyle(Color.dsOnBackground)
                    .padding(.bottom, 8)

                Text("Your account is connected and your data is backing up. If you reinstall the app, sign in with Apple again to restore everything.")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 28)
                    .padding(.bottom, 28)

                Button { dismiss() } label: {
                    Text("Done")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color.dsPrimary, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
            } else {

            // Icon
            ZStack {
                Circle()
                    .fill(Color.dsPrimary.opacity(0.1))
                    .frame(width: 72, height: 72)
                Image(systemName: "icloud.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(Color.dsPrimary)
            }
            .padding(.bottom, 20)

            // Headline
            Text("Back up your progress")
                .font(.system(size: 22, weight: .bold, design: .serif))
                .foregroundStyle(Color.dsOnBackground)
                .multilineTextAlignment(.center)
                .padding(.bottom, 8)

            Text("Your sessions, check-ins, and momentum stay on this device. Enable sync to protect them and use Focus Lock on any iPhone.")
                .font(.system(size: 14))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 28)
                .padding(.bottom, 28)

            // Benefits list
            VStack(alignment: .leading, spacing: 12) {
                benefitRow(icon: "icloud.and.arrow.up", text: "Auto cloud backup — never lose your data")
                benefitRow(icon: "iphone.and.arrow.forward", text: "Switch devices without losing momentum")
                benefitRow(icon: "lock.shield", text: "Private — only you can see your data")
                benefitRow(icon: "person.slash", text: "No social features, no public profile")
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 28)

            // Sign in with Apple (primary)
            SignInWithAppleButton(.continue) { request in
                let r = auth.startAppleSignIn()
                request.requestedScopes  = r.requestedScopes
                request.nonce            = r.nonce
            } onCompletion: { result in
                isLoading = true
                Task {
                    do {
                        try await auth.handleAppleSignIn(result: result)
                        didSucceed = true
                    } catch {
                        errorMessage = error.localizedDescription
                        showError    = true
                    }
                    isLoading = false
                }
            }
            .signInWithAppleButtonStyle(.black)
            .frame(height: 52)
            .cornerRadius(14)
            .padding(.horizontal, 24)
            .disabled(isLoading)

            // Loading indicator
            if isLoading {
                ProgressView()
                    .padding(.top, 12)
            }

            // Not now
            Button {
                CloudSyncManager.shared.recordUpgradePromptShown()
                dismiss()
            } label: {
                Text("Not now")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                    .frame(height: 44)
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
            .padding(.bottom, 12)
            }
        }
        .presentationDetents([.height(540)])
        .presentationDragIndicator(.hidden)
        .alert("Sign in failed", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "An error occurred. Please try again.")
        }
    }

    private func benefitRow(icon: String, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.dsPrimary)
                .frame(width: 24)
            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(Color.dsOnBackground.opacity(0.75))
        }
    }
}
