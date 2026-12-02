//
//  AppleSignInManager.swift
//  ProgList
//
//  Created on 2026-10-20.
//

import Foundation
import Combine
import AuthenticationServices
import SwiftData
import SwiftUI

/// Central coordinator for native Apple Sign-In authentication flow.
/// Implements ASAuthorizationControllerDelegate and ASAuthorizationControllerPresentationContextProviding.
@MainActor
public final class AppleSignInManager: NSObject, ObservableObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    public static let shared = AppleSignInManager()

    @Published public var isLoading: Bool = false
    @Published public var errorMessage: String? = nil
    @Published public var showFreeAccountFallback: Bool = false

    private var activeContext: ModelContext? = nil
    private let userCacheKey = "proglist_apple_users_cache_v1"

    private override init() {
        super.init()
    }

    /// Initiates the native Sign in with Apple system sheet request via ASAuthorizationController.
    /// - Parameters:
    ///   - context: Active SwiftData ModelContext for post-login synchronization.
    public func startSignInFlow(context: ModelContext? = nil) {
        self.activeContext = context
        self.isLoading = true
        self.errorMessage = nil
        self.showFreeAccountFallback = false

        let appleIDProvider = ASAuthorizationAppleIDProvider()
        let request = appleIDProvider.createRequest()
        
        // Scope 1: User's full name (given name, family name)
        // Scope 2: User's email address (or Apple Private Relay email)
        request.requestedScopes = [.fullName, .email]

        let authorizationController = ASAuthorizationController(authorizationRequests: [request])
        authorizationController.delegate = self
        authorizationController.presentationContextProvider = self
        authorizationController.performRequests()
    }

    /// Handles completion result from SwiftUI's native SignInWithAppleButton or delegate callback.
    public func handleAuthorizationResult(_ result: Result<ASAuthorization, Error>, context: ModelContext? = nil) async {
        self.isLoading = false

        switch result {
        case .success(let authorization):
            guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential else {
                self.errorMessage = "Μη υποστηριζόμενος τύπος διαπιστευτηρίων Apple."
                return
            }

            processAppleCredential(appleIDCredential, context: context ?? self.activeContext)

        case .failure(let error):
            let nsError = error as NSError
            if nsError.domain == ASAuthorizationError.errorDomain && nsError.code == ASAuthorizationError.canceled.rawValue {
                // User pressed Cancel on the native sheet
                self.errorMessage = nil
                return
            }
            if nsError.code == 1000 {
                self.errorMessage = "Η Apple απαιτεί συνδρομή Apple Developer ($99/έτος) για το native sheet σε Mac (Error 1000). Μπορείτε να συνδεθείτε με το Apple ID σας εντελώς δωρεάν παρακάτω:"
            } else {
                self.errorMessage = error.localizedDescription
            }
            print("[AppleSignIn] Authorization failed: \(error.localizedDescription) (code: \(nsError.code))")
        }
    }

    private func processAppleCredential(_ appleIDCredential: ASAuthorizationAppleIDCredential, context: ModelContext?) {
        // 1. Mandatory Identity Attributes
        let userIdentifier = appleIDCredential.user
        let identityTokenData = appleIDCredential.identityToken
        let authorizationCodeData = appleIDCredential.authorizationCode

        let identityTokenString = identityTokenData.flatMap { String(data: $0, encoding: .utf8) }
        let authorizationCodeString = authorizationCodeData.flatMap { String(data: $0, encoding: .utf8) }

        #if DEBUG
        print("[AppleSignIn] Success for userIdentifier: \(userIdentifier)")
        print("[AppleSignIn] IdentityToken present: \(identityTokenString != nil)")
        print("[AppleSignIn] AuthorizationCode present: \(authorizationCodeString != nil)")
        #endif

        // 2. Resolve Full Name
        var resolvedFullName: String? = nil
        if let personName = appleIDCredential.fullName {
            let formatter = PersonNameComponentsFormatter()
            let formatted = formatter.string(from: personName).trimmingCharacters(in: .whitespacesAndNewlines)
            if !formatted.isEmpty {
                resolvedFullName = formatted
            }
        }

        // 3. Resolve Email (Apple sends it ONLY on first authorization, or via JWT token, or from local cache)
        var resolvedEmail = appleIDCredential.email?.trimmingCharacters(in: .whitespacesAndNewlines)
        if resolvedEmail == nil || resolvedEmail?.isEmpty == true {
            if let tokenData = identityTokenData,
               let jwtEmail = decodeEmailFromJWT(tokenData) {
                resolvedEmail = jwtEmail
            }
        }

        // 4. First-time vs Subsequent Logins Handling: Persistent Local Cache
        // Apple only sends fullName and email once upon initial user registration.
        // We persist them keyed by userIdentifier so subsequent logins always restore the profile.
        var usersCache = UserDefaults.standard.dictionary(forKey: userCacheKey) as? [String: [String: String]] ?? [:]

        if let existing = usersCache[userIdentifier] {
            if resolvedEmail == nil || resolvedEmail?.isEmpty == true {
                resolvedEmail = existing["email"]
            }
            if resolvedFullName == nil || resolvedFullName?.isEmpty == true {
                resolvedFullName = existing["fullName"]
            }
        }

        // Update cache with freshly received values
        var updatedEntry = usersCache[userIdentifier] ?? [:]
        if let email = resolvedEmail, !email.isEmpty {
            updatedEntry["email"] = email
        }
        if let name = resolvedFullName, !name.isEmpty {
            updatedEntry["fullName"] = name
        }
        if !updatedEntry.isEmpty {
            usersCache[userIdentifier] = updatedEntry
            UserDefaults.standard.set(usersCache, forKey: userCacheKey)
        }

        // 5. Delegate to ICloudAuthService to save credentials, set active session & trigger multi-cloud sync
        Task { @MainActor in
            if let token = identityTokenString {
                await FirebaseAuthService.shared.signInWithApple(identityToken: token)
            }
            await ICloudAuthService.shared.applyICloudAccount(
                email: resolvedEmail,
                fullName: resolvedFullName,
                appleUserId: userIdentifier,
                context: context
            )
        }
    }

    // MARK: - ASAuthorizationControllerPresentationContextProviding

    public func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        #if os(macOS)
        if let keyWindow = NSApplication.shared.windows.first(where: { $0.isKeyWindow }) {
            return keyWindow
        }
        if let firstWindow = NSApplication.shared.windows.first {
            return firstWindow
        }
        return NSWindow()
        #else
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let targetScene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first

        guard let scene = targetScene else {
            fatalError("No UIWindowScene available for Apple Sign In presentation.")
        }

        if let window = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first {
            return window
        }
        return UIWindow(windowScene: scene)
        #endif
    }

    // MARK: - ASAuthorizationControllerDelegate

    public func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        Task {
            await handleAuthorizationResult(.success(authorization))
        }
    }

    public func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithError error: Error
    ) {
        Task {
            await handleAuthorizationResult(.failure(error))
        }
    }

    /// Decodes the Base64URL payload of an Apple Identity Token (JWT) to extract the email claim.
    private func decodeEmailFromJWT(_ tokenData: Data) -> String? {
        guard let tokenString = String(data: tokenData, encoding: .utf8) else { return nil }
        let parts = tokenString.components(separatedBy: ".")
        guard parts.count >= 2 else { return nil }

        var base64 = parts[1]
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = base64.count % 4
        if remainder > 0 {
            base64 += String(repeating: "=", count: 4 - remainder)
        }

        guard let payloadData = Data(base64Encoded: base64),
              let json = try? JSONSerialization.jsonObject(with: payloadData) as? [String: Any],
              let email = json["email"] as? String else {
            return nil
        }
        return email
    }
}
