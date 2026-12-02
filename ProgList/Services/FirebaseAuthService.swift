//
//  FirebaseAuthService.swift
//  ProgList
//
//  Enterprise-grade Firebase Authentication REST engine for Sign in with Apple & Google.
//  Exchanges Apple and Google Identity Tokens for user-scoped Firebase JWTs.
//  Zero hardcoded admin secrets. Fully compliant with Apple HIG & App Store Guideline 5.1.1.
//

import Foundation
import Observation

public struct FirebaseAuthResponse: Decodable {
    public let federatedId: String?
    public let providerId: String?
    public let localId: String
    public let email: String?
    public let idToken: String
    public let refreshToken: String
    public let expiresIn: String
}

public struct FirebaseTokenRefreshResponse: Decodable {
    public let id_token: String
    public let refresh_token: String
    public let user_id: String
    public let expires_in: String
}

@MainActor
@Observable
public final class FirebaseAuthService {
    public static let shared = FirebaseAuthService()

    // Placeholder Firebase Web API Key (replace with your own Firebase project key)
    public static let defaultApiKey = "YOUR_FIREBASE_WEB_API_KEY"
    public static let authEndpoint = "https://identitytoolkit.googleapis.com/v1/accounts:signInWithIdp"
    public static let refreshEndpoint = "https://securetoken.googleapis.com/v1/token"

    // Keychain account identifiers
    private static let jwtAccount = "firebase_user_jwt"
    private static let refreshAccount = "firebase_user_refresh_token"
    private static let uidAccount = "firebase_user_uid"
    private static let expiryKey = "proglist_firebase_token_expiry_v1"

    public var isAuthenticated: Bool = false
    public var currentUID: String? = nil
    public var currentEmail: String? = nil
    public var lastAuthError: String? = nil

    private init() {
        restoreSessionFromKeychain()
    }

    // MARK: - Restore Session
    public func restoreSessionFromKeychain() {
        if let uid = KeychainService.getToken(account: Self.uidAccount), !uid.isEmpty {
            self.currentUID = uid
            self.isAuthenticated = true
        } else {
            self.currentUID = nil
            self.isAuthenticated = false
        }
    }

    // MARK: - Sign in with Apple
    @discardableResult
    public func signInWithApple(identityToken: String, rawNonce: String? = nil) async -> Bool {
        guard !identityToken.isEmpty else { return false }

        var postBody = "id_token=\(identityToken)&providerId=apple.com"
        if let nonce = rawNonce, !nonce.isEmpty {
            postBody += "&nonce=\(nonce)"
        }

        return await exchangeIdpToken(postBody: postBody, provider: "apple.com")
    }

    // MARK: - Sign in with Google
    @discardableResult
    public func signInWithGoogle(idToken: String) async -> Bool {
        guard !idToken.isEmpty else { return false }
        let postBody = "id_token=\(idToken)&providerId=google.com"
        return await exchangeIdpToken(postBody: postBody, provider: "google.com")
    }

    // MARK: - Core IdP Exchange (Identity Toolkit REST)
    private func exchangeIdpToken(postBody: String, provider: String) async -> Bool {
        guard let url = URL(string: "\(Self.authEndpoint)?key=\(Self.defaultApiKey)") else {
            self.lastAuthError = "Invalid auth endpoint URL"
            return false
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 12.0
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload: [String: Any] = [
            "requestUri": "http://localhost",
            "postBody": postBody,
            "returnSecureToken": true
        ]

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                self.lastAuthError = "No HTTP response from Firebase Auth"
                return false
            }

            if http.statusCode == 200 {
                let authResponse = try JSONDecoder().decode(FirebaseAuthResponse.self, from: data)
                saveSession(authResponse)
                self.lastAuthError = nil
                #if DEBUG
                print("[FirebaseAuth] Successfully authenticated user: \(authResponse.localId) via \(provider)")
                #endif
                return true
            } else {
                let errorBody = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
                self.lastAuthError = "Firebase Auth (\(http.statusCode)): \(errorBody)"
                #if DEBUG
                print("[FirebaseAuth] Exchange error: \(self.lastAuthError ?? "")")
                #endif
                return false
            }
        } catch {
            self.lastAuthError = error.localizedDescription
            return false
        }
    }

    // MARK: - Save Session to Keychain
    private func saveSession(_ response: FirebaseAuthResponse) {
        self.currentUID = response.localId
        self.currentEmail = response.email
        self.isAuthenticated = true

        try? KeychainService.saveToken(response.idToken, account: Self.jwtAccount)
        try? KeychainService.saveToken(response.refreshToken, account: Self.refreshAccount)
        try? KeychainService.saveToken(response.localId, account: Self.uidAccount)

        if let seconds = Double(response.expiresIn) {
            let expiryDate = Date().addingTimeInterval(seconds)
            UserDefaults.standard.set(expiryDate.timeIntervalSince1970, forKey: Self.expiryKey)
        }
    }

    // MARK: - Get Valid ID Token (Auto-refresh if nearing expiration)
    public func validToken() async -> String? {
        guard let uid = KeychainService.getToken(account: Self.uidAccount), !uid.isEmpty else {
            return nil
        }

        let expiryTimestamp = UserDefaults.standard.double(forKey: Self.expiryKey)
        let now = Date().timeIntervalSince1970

        // If token expires in more than 5 minutes, use cached token
        if expiryTimestamp > now + 300 {
            if let cachedToken = KeychainService.getToken(account: Self.jwtAccount), !cachedToken.isEmpty {
                return cachedToken
            }
        }

        // Refresh token via securetoken.googleapis.com
        return await refreshToken()
    }

    // MARK: - Refresh Token
    private func refreshToken() async -> String? {
        guard let refreshToken = KeychainService.getToken(account: Self.refreshAccount), !refreshToken.isEmpty else {
            return KeychainService.getToken(account: Self.jwtAccount)
        }

        guard let url = URL(string: "\(Self.refreshEndpoint)?key=\(Self.defaultApiKey)") else {
            return KeychainService.getToken(account: Self.jwtAccount)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 10.0
        request.addValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let bodyString = "grant_type=refresh_token&refresh_token=\(refreshToken)"
        request.httpBody = bodyString.data(using: .utf8)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, http.statusCode == 200 {
                let refreshResp = try JSONDecoder().decode(FirebaseTokenRefreshResponse.self, from: data)
                try? KeychainService.saveToken(refreshResp.id_token, account: Self.jwtAccount)
                try? KeychainService.saveToken(refreshResp.refresh_token, account: Self.refreshAccount)
                if let sec = Double(refreshResp.expires_in) {
                    UserDefaults.standard.set(Date().addingTimeInterval(sec).timeIntervalSince1970, forKey: Self.expiryKey)
                }
                return refreshResp.id_token
            }
        } catch {
            #if DEBUG
            print("[FirebaseAuth] Token refresh failed: \(error.localizedDescription)")
            #endif
        }

        return KeychainService.getToken(account: Self.jwtAccount)
    }

    // MARK: - Sign Out
    public func signOut() {
        KeychainService.deleteToken(account: Self.jwtAccount)
        KeychainService.deleteToken(account: Self.refreshAccount)
        KeychainService.deleteToken(account: Self.uidAccount)
        UserDefaults.standard.removeObject(forKey: Self.expiryKey)
        self.currentUID = nil
        self.currentEmail = nil
        self.isAuthenticated = false
        self.lastAuthError = nil
    }
}
