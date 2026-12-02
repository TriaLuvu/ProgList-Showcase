//
//  GoogleOAuthService.swift
//  ProgList
//
//  Created for Google OAuth 2.0 (Google Identity Services) integration.
//

import Foundation
import AuthenticationServices
import Observation
import SwiftData
import CryptoKit
import SwiftUI

/// Payload representation of Google ID Token (JWT)
public struct GoogleIdTokenPayload: Decodable {
    public let iss: String?
    public let sub: String?             // Unique Google User ID
    public let email: String?
    public let email_verified: Bool?
    public let name: String?            // Full Name
    public let picture: String?         // Avatar URL
    public let given_name: String?
    public let family_name: String?
}

/// Google User Info response from https://www.googleapis.com/oauth2/v3/userinfo
public struct GoogleUserInfo: Decodable {
    public let sub: String              // Google Subject / User ID
    public let name: String?
    public let given_name: String?
    public let family_name: String?
    public let picture: String?
    public let email: String?
    public let email_verified: Bool?
}

/// Token response from https://oauth2.googleapis.com/token
public struct GoogleTokenResponse: Decodable {
    public let access_token: String
    public let expires_in: Int?
    public let id_token: String?
    public let refresh_token: String?
    public let scope: String?
    public let token_type: String
}

@Observable
public final class GoogleOAuthService: NSObject, ASWebAuthenticationPresentationContextProviding {
    public static let shared = GoogleOAuthService()

    public var isAuthenticating: Bool = false
    public var errorMessage: String?
    public var successMessage: String?

    // Storage Keys
    private let clientIdKey = "proglist_google_oauth_client_id_v1"
    private let clientSecretKey = "proglist_google_oauth_client_secret_v1"
    private let customRedirectUriKey = "proglist_google_oauth_redirect_uri_v1"
    private let googleUserIdKey = "proglist_google_user_id_v1"
    private let keychainAccessTokenKey = "google_oauth_token"
    private let keychainRefreshTokenKey = "google_oauth_refresh_token"

    // Placeholder credentials (configure your own Google Cloud OAuth 2.0 Client ID)
    public static let defaultClientId: String = "YOUR_GOOGLE_OAUTH_CLIENT_ID.apps.googleusercontent.com"
    public static let defaultClientSecret: String = ""

    public var clientId: String {
        get {
            let val = UserDefaults.standard.string(forKey: clientIdKey)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return val.isEmpty ? GoogleOAuthService.defaultClientId : val
        }
        set {
            UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: clientIdKey)
        }
    }

    public var clientSecret: String {
        get {
            let val = KeychainService.getToken(account: clientSecretKey)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return val.isEmpty ? GoogleOAuthService.defaultClientSecret : val
        }
        set {
            let clean = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if clean.isEmpty {
                KeychainService.deleteToken(account: clientSecretKey)
            } else {
                try? KeychainService.saveToken(clean, account: clientSecretKey)
            }
        }
    }

    public var customRedirectUri: String {
        get {
            UserDefaults.standard.string(forKey: customRedirectUriKey)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        }
        set {
            UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: customRedirectUriKey)
        }
    }

    public var isConfigured: Bool {
        !clientId.isEmpty
    }

    /// Primary Custom URL scheme registered in Info.plist
    public let defaultCallbackScheme: String = "proglist"

    /// Computed Redirect URI used for Google OAuth
    public var effectiveRedirectUri: String {
        if !customRedirectUri.isEmpty {
            return customRedirectUri
        }
        // If client ID is an iOS client ID (e.g., 123-abc.apps.googleusercontent.com),
        // the standard reverse scheme is com.googleusercontent.apps.123-abc
        if clientId.contains(".apps.googleusercontent.com") {
            let prefix = clientId.replacingOccurrences(of: ".apps.googleusercontent.com", with: "")
            return "com.googleusercontent.apps.\(prefix):/oauth2redirect"
        }
        return "\(defaultCallbackScheme):/oauth2redirect"
    }

    /// Callback scheme intercepted by ASWebAuthenticationSession
    public var effectiveCallbackScheme: String {
        if let url = URL(string: effectiveRedirectUri), let scheme = url.scheme {
            return scheme
        }
        return defaultCallbackScheme
    }

    // PKCE session state
    private var currentCodeVerifier: String?
    private var currentExpectedState: String?
    private var activeAuthSession: ASWebAuthenticationSession?

    private override init() {
        super.init()
    }

    // MARK: - 1. PKCE Code Generation (RFC 7636)
    private func generateCodeVerifier() -> String {
        var bytes = [UInt8](repeating: 0, count: 64)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private func generateCodeChallenge(from verifier: String) -> String {
        let hashed = SHA256.hash(data: Data(verifier.utf8))
        return Data(hashed).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    // MARK: - 2. Start OAuth 2.0 Flow with ASWebAuthenticationSession
    @MainActor
    public func startOAuthFlow(context: ModelContext? = nil, isPrimaryLogin: Bool = true, completion: ((Bool) -> Void)? = nil) {
        guard !isAuthenticating else { return }
        guard isConfigured else {
            self.errorMessage = "Παρακαλώ ορίστε το Google Client ID στις ρυθμίσεις."
            completion?(false)
            return
        }

        self.isAuthenticating = true
        self.errorMessage = nil
        self.successMessage = nil

        let codeVerifier = generateCodeVerifier()
        let codeChallenge = generateCodeChallenge(from: codeVerifier)
        let state = UUID().uuidString

        self.currentCodeVerifier = codeVerifier
        self.currentExpectedState = state

        // OAuth 2.0 Authorization Endpoint (accounts.google.com)
        var components = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "redirect_uri", value: effectiveRedirectUri),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "openid profile email"),
            URLQueryItem(name: "prompt", value: "select_account"), // Always trigger Google's Account Chooser
            URLQueryItem(name: "access_type", value: "offline"),
            URLQueryItem(name: "code_challenge", value: codeChallenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "state", value: state)
        ]

        guard let authURL = components?.url else {
            self.isAuthenticating = false
            self.errorMessage = "Μη έγκυρο URL εξουσιοδότησης Google."
            completion?(false)
            return
        }

        let callbackScheme = self.effectiveCallbackScheme

        let session = ASWebAuthenticationSession(
            url: authURL,
            callbackURLScheme: callbackScheme
        ) { [weak self] callbackURL, error in
            Task { @MainActor in
                guard let self = self else { return }
                self.isAuthenticating = false

                if let error = error {
                    let nsError = error as NSError
                    if nsError.domain == ASWebAuthenticationSessionErrorDomain,
                       nsError.code == ASWebAuthenticationSessionError.canceledLogin.rawValue {
                        // User voluntarily canceled the Google authentication dialog
                        self.errorMessage = nil
                        completion?(false)
                        return
                    }
                    self.errorMessage = "Η σύνδεση ακυρώθηκε ή απέτυχε: \(error.localizedDescription)"
                    completion?(false)
                    return
                }

                guard let callbackURL = callbackURL,
                      let urlComponents = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false) else {
                    self.errorMessage = "Δεν παραλήφθηκε έγκυρο URL επιστροφής από το Google."
                    completion?(false)
                    return
                }

                // Check for OAuth error returned in redirect
                if let errorItem = urlComponents.queryItems?.first(where: { $0.name == "error" })?.value {
                    let desc = urlComponents.queryItems?.first(where: { $0.name == "error_description" })?.value ?? errorItem
                    self.errorMessage = "Σφάλμα Google: \(desc)"
                    completion?(false)
                    return
                }

                // Verify CSRF state
                let returnedState = urlComponents.queryItems?.first(where: { $0.name == "state" })?.value
                if let expected = self.currentExpectedState, returnedState != expected {
                    self.errorMessage = "Αποτυχία επαλήθευσης ασφαλείας (CSRF State Mismatch)."
                    completion?(false)
                    return
                }

                // Extract authorization code
                guard let code = urlComponents.queryItems?.first(where: { $0.name == "code" })?.value else {
                    self.errorMessage = "Δεν βρέθηκε κωδικός εξουσιοδότησης (code)."
                    completion?(false)
                    return
                }

                // Exchange authorization code for tokens
                await self.exchangeCodeForTokens(code: code, verifier: codeVerifier, context: context, isPrimaryLogin: isPrimaryLogin, completion: completion)
            }
        }

        session.presentationContextProvider = self
        // CRITICAL: false allows ASWebAuthenticationSession to share Safari's session cookies,
        // displaying the user's logged-in Google accounts immediately!
        session.prefersEphemeralWebBrowserSession = false

        self.activeAuthSession = session
        session.start()
    }

    // MARK: - 3. Exchange Code for Tokens at https://oauth2.googleapis.com/token
    @MainActor
    private func exchangeCodeForTokens(
        code: String,
        verifier: String,
        context: ModelContext?,
        isPrimaryLogin: Bool,
        completion: ((Bool) -> Void)?
    ) async {
        self.isAuthenticating = true
        guard let tokenURL = URL(string: "https://oauth2.googleapis.com/token") else {
            self.isAuthenticating = false
            self.errorMessage = "Μη έγκυρο endpoint token."
            completion?(false)
            return
        }

        var request = URLRequest(url: tokenURL)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        var bodyParams: [String: String] = [
            "code": code,
            "client_id": clientId,
            "redirect_uri": effectiveRedirectUri,
            "grant_type": "authorization_code",
            "code_verifier": verifier
        ]

        if !clientSecret.isEmpty {
            bodyParams["client_secret"] = clientSecret
        }

        let bodyString = bodyParams.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")" }.joined(separator: "&")
        request.httpBody = bodyString.data(using: .utf8)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                self.isAuthenticating = false
                self.errorMessage = "Ανεπιτυχής επικοινωνία με το διακομιστή της Google."
                completion?(false)
                return
            }

            guard httpResponse.statusCode == 200 else {
                let errorBody = String(data: data, encoding: .utf8) ?? "HTTP \(httpResponse.statusCode)"
                self.isAuthenticating = false
                self.errorMessage = "Σφάλμα ανταλλαγής token (\(httpResponse.statusCode)): \(errorBody)"
                completion?(false)
                return
            }

            let tokenResponse = try JSONDecoder().decode(GoogleTokenResponse.self, from: data)

            // Save tokens securely in Keychain
            try? KeychainService.saveToken(tokenResponse.access_token, account: keychainAccessTokenKey)
            if let refresh = tokenResponse.refresh_token {
                try? KeychainService.saveToken(refresh, account: keychainRefreshTokenKey)
            }

            // Decode JWT ID Token if present for immediate fast identity extraction
            var extractedEmail: String?
            var extractedName: String?
            var extractedPicture: String?
            var extractedSub: String?

            if let idToken = tokenResponse.id_token {
                await FirebaseAuthService.shared.signInWithGoogle(idToken: idToken)
                if let payload = decodeIdToken(idToken) {
                    extractedEmail = payload.email
                    extractedName = payload.name
                    extractedPicture = payload.picture
                    extractedSub = payload.sub
                }
            }

            // Fetch verified user profile from Google UserInfo endpoint
            let userInfo = await fetchUserInfo(accessToken: tokenResponse.access_token)
            let finalEmail = userInfo?.email ?? extractedEmail ?? ""
            let finalName = userInfo?.name ?? extractedName ?? (finalEmail.components(separatedBy: "@").first?.capitalized ?? "Google User")
            let finalPicture = userInfo?.picture ?? extractedPicture
            let finalUserId = userInfo?.sub ?? extractedSub ?? ""

            guard !finalEmail.isEmpty else {
                self.isAuthenticating = false
                self.errorMessage = "Δεν κατέστη δυνατή η ανάκτηση του email από το Google."
                completion?(false)
                return
            }

            // Persist User Credentials and session
            if isPrimaryLogin && AuthSessionManager.shared.primaryProvider != .icloud {
                persistGoogleUser(
                    userId: finalUserId,
                    email: finalEmail,
                    fullName: finalName,
                    avatarUrl: finalPicture,
                    accessToken: tokenResponse.access_token,
                    context: context
                )
            } else {
                // Connect strictly as secondary Google Drive Cloud Sync
                GoogleAuthService.shared.connectGoogleDrive(
                    email: finalEmail,
                    token: tokenResponse.access_token
                )
            }

            // Trigger multi-cloud sync
            if let ctx = context {
                Task {
                    await SyncCoordinatorService.shared.syncAll(context: ctx)
                }
            }

            self.isAuthenticating = false
            self.successMessage = "Συνδεθήκατε επιτυχώς ως \(finalName) (\(finalEmail))!"
            completion?(true)

        } catch {
            self.isAuthenticating = false
            self.errorMessage = "Αποτυχία αποκωδικοποίησης token: \(error.localizedDescription)"
            completion?(false)
        }
    }

    // MARK: - 4. Decode JWT ID Token
    private func decodeIdToken(_ idToken: String) -> GoogleIdTokenPayload? {
        let parts = idToken.components(separatedBy: ".")
        guard parts.count >= 2 else { return nil }

        var base64 = parts[1]
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")

        while base64.count % 4 != 0 {
            base64.append("=")
        }

        guard let data = Data(base64Encoded: base64) else { return nil }
        return try? JSONDecoder().decode(GoogleIdTokenPayload.self, from: data)
    }

    // MARK: - 5. Fetch User Profile from https://www.googleapis.com/oauth2/v3/userinfo
    private func fetchUserInfo(accessToken: String) async -> GoogleUserInfo? {
        guard let url = URL(string: "https://www.googleapis.com/oauth2/v3/userinfo") else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                return nil
            }
            return try? JSONDecoder().decode(GoogleUserInfo.self, from: data)
        } catch {
            return nil
        }
    }

    // MARK: - 6. Persist User & Profile
    @MainActor
    private func persistGoogleUser(
        userId: String,
        email: String,
        fullName: String,
        avatarUrl: String?,
        accessToken: String,
        context: ModelContext? = nil
    ) {
        UserDefaults.standard.set(userId, forKey: googleUserIdKey)

        // Delegate to AuthSessionManager to establish Google as primary provider
        AuthSessionManager.shared.loginWithGoogle(
            email: email,
            name: fullName,
            avatarUrl: avatarUrl,
            token: accessToken,
            context: context
        )

        // Remember in SystemAccountDiscoveryService for persistent quick switching
        SystemAccountDiscoveryService.shared.rememberAccount(
            email: email,
            name: fullName
        )
    }

    // MARK: - 7. Sign Out
    @MainActor
    public func signOut() {
        UserDefaults.standard.removeObject(forKey: googleUserIdKey)
        KeychainService.deleteToken(account: keychainAccessTokenKey)
        KeychainService.deleteToken(account: keychainRefreshTokenKey)
        GoogleAuthService.shared.signOut()
    }

    // MARK: - ASWebAuthenticationPresentationContextProviding
    public func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        #if os(macOS)
        if let window = NSApplication.shared.keyWindow ?? NSApplication.shared.windows.first(where: { $0.isVisible }) ?? NSApplication.shared.windows.first {
            return window
        }
        return NSWindow(contentRect: .zero, styleMask: [], backing: .buffered, defer: false)
        #else
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let targetScene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first

        guard let scene = targetScene else {
            fatalError("No UIWindowScene available for ASWebAuthenticationSession presentation.")
        }

        if let window = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first {
            return window
        }
        return UIWindow(windowScene: scene)
        #endif
    }
}
