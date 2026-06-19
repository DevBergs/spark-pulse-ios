import Foundation
import SwiftUI
import AuthenticationServices
import CryptoKit

// MARK: — AuthService
// Firebase Auth wrapper. Compiles with or without Firebase SDK.
//
// TO ENABLE FIREBASE:
// Xcode → File → Add Package Dependencies
// URL: https://github.com/firebase/firebase-ios-sdk
// Select: FirebaseAuth, FirebaseFirestore, FirebaseCrashlytics
// Then add GoogleService-Info.plist to the PomodoroBlocker target.

#if canImport(FirebaseAuth)
import FirebaseAuth

@MainActor
final class AuthService: NSObject, ObservableObject {

    static let shared = AuthService()

    @Published var authState: AuthState = .loading

    enum AuthState: Equatable {
        case loading
        case anonymous(uid: String)
        case signedIn(uid: String, provider: AuthProvider)
    }
    enum AuthProvider: String, Equatable {
        case apple  = "apple.com"
        case google = "google.com"
    }

    private var stateListener: AuthStateDidChangeListenerHandle?
    private var currentNonce: String?
    private let uidKey = "focuslock.auth.uid"

    override init() {
        super.init()
        observeAuthState()
    }

    deinit {
        if let h = stateListener { Auth.auth().removeStateDidChangeListener(h) }
    }

    var uid: String?         { Auth.auth().currentUser?.uid }
    var isAnonymous: Bool    { Auth.auth().currentUser?.isAnonymous ?? true }
    var displayName: String? { Auth.auth().currentUser?.displayName }
    var email: String?       { Auth.auth().currentUser?.email }

    func signInAnonymouslyIfNeeded() async {
        guard Auth.auth().currentUser == nil else { return }
        do {
            let result = try await Auth.auth().signInAnonymously()
            UserDefaults.standard.set(result.user.uid, forKey: uidKey)
        } catch {}
    }

    func startAppleSignIn() -> ASAuthorizationAppleIDRequest {
        let nonce = randomNonce()
        currentNonce = nonce
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = sha256(nonce)
        return request
    }

    func handleAppleSignIn(result: Result<ASAuthorization, Error>) async throws {
        switch result {
        case .success(let auth):
            guard
                let cred  = auth.credential as? ASAuthorizationAppleIDCredential,
                let token = cred.identityToken,
                let str   = String(data: token, encoding: .utf8),
                let nonce = currentNonce
            else { throw AuthError.invalidCredential }
            let oauthCred = OAuthProvider.appleCredential(
                withIDToken: str, rawNonce: nonce, fullName: cred.fullName)
            try await linkOrSignIn(with: oauthCred, name: cred.fullName.map {
                PersonNameComponentsFormatter().string(from: $0)
            })
        case .failure(let error):
            if (error as NSError).code == ASAuthorizationError.canceled.rawValue { return }
            throw error
        }
    }

    func signOut() {
        try? Auth.auth().signOut()
        Task { await signInAnonymouslyIfNeeded() }
    }

    // Permanently deletes Firebase Auth account (call after Firestore data deleted)
    func deleteFirebaseAccount() async throws {
        guard let user = Auth.auth().currentUser else { return }
        try await user.delete()
    }

    private func linkOrSignIn(with credential: AuthCredential, name: String?) async throws {
        if let user = Auth.auth().currentUser, user.isAnonymous {
            do {
                let result = try await user.link(with: credential)
                if let name, !name.isEmpty {
                    let change = result.user.createProfileChangeRequest()
                    change.displayName = name
                    try? await change.commitChanges()
                }
            } catch let error as NSError where error.code == AuthErrorCode.credentialAlreadyInUse.rawValue {
                if let newCred = error.userInfo[AuthErrorUserInfoUpdatedCredentialKey] as? AuthCredential {
                    try await Auth.auth().signIn(with: newCred)
                }
            }
        } else {
            try await Auth.auth().signIn(with: credential)
        }
        UserDefaults.standard.set(Auth.auth().currentUser?.uid, forKey: uidKey)
    }

    private func observeAuthState() {
        stateListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor [weak self] in
                guard let self else { return }
                guard let user else {
                    self.authState = .anonymous(uid: "")
                    await self.signInAnonymouslyIfNeeded()
                    return
                }
                if user.isAnonymous {
                    self.authState = .anonymous(uid: user.uid)
                } else {
                    let provider = user.providerData.first?.providerID ?? ""
                    self.authState = .signedIn(uid: user.uid,
                                               provider: AuthProvider(rawValue: provider) ?? .apple)
                }
            }
        }
    }

    private func randomNonce(length: Int = 32) -> String {
        var data = Data(count: length)
        _ = data.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, length, $0.baseAddress!) }
        return data.map { String(format: "%02x", $0) }.joined()
    }
    private func sha256(_ input: String) -> String {
        SHA256.hash(data: Data(input.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

#else

// MARK: — AuthService stub (Firebase SDK not yet installed)

@MainActor
final class AuthService: NSObject, ObservableObject {

    static let shared = AuthService()

    @Published var authState: AuthState = .anonymous(uid: "local")

    enum AuthState: Equatable {
        case loading
        case anonymous(uid: String)
        case signedIn(uid: String, provider: AuthProvider)
    }
    enum AuthProvider: String, Equatable {
        case apple  = "apple.com"
        case google = "google.com"
    }

    var uid: String?         { nil }
    var isAnonymous: Bool    { true }
    var displayName: String? { nil }
    var email: String?       { nil }

    func signInAnonymouslyIfNeeded() async {}
    func startAppleSignIn() -> ASAuthorizationAppleIDRequest {
        ASAuthorizationAppleIDProvider().createRequest()
    }
    func handleAppleSignIn(result: Result<ASAuthorization, Error>) async throws {}
    func signOut() {}
    func deleteFirebaseAccount() async throws {}
}

#endif

enum AuthError: LocalizedError {
    case invalidCredential
    var errorDescription: String? { "Invalid Apple credential received." }
}
