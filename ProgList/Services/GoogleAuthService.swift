//
//  GoogleAuthService.swift
//  ProgList
//

import Foundation
import Observation
import SwiftUI

@MainActor
@Observable
public final class GoogleAuthService {
    public static let shared = GoogleAuthService()

    public var isAuthenticated: Bool = false
    public var userEmail: String?
    public var userName: String?
    public var avatarUrl: String?
    public var isLoading: Bool = false
    public var errorMessage: String?

    private let emailKey = "proglist_google_auth_email_v1"
    private let googleUserEmailKey = "google_user_email_v1"
    private let nameKey = "proglist_google_auth_name_v1"
    private let avatarKey = "proglist_google_auth_avatar_v1"
    private let isAuthKey = "proglist_google_is_authenticated_v1"
    private let keychainAccountKey = "google_oauth_token"

    private init() {
        self.isAuthenticated = UserDefaults.standard.bool(forKey: isAuthKey)
        self.userEmail = UserDefaults.standard.string(forKey: emailKey)
        self.userName = UserDefaults.standard.string(forKey: nameKey)
        self.avatarUrl = UserDefaults.standard.string(forKey: avatarKey)
    }

    public var accessToken: String? {
        KeychainService.getToken(account: keychainAccountKey)
    }

    /// Connects Google strictly as a secondary storage provider for Google Drive (Cloud Sync).
    /// CRITICAL: Never touches primary user profile (@AppStorage userEmail, fullName, etc.) or AuthSessionManager.
    public func connectGoogleDrive(email: String, token: String? = nil) {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !cleanEmail.isEmpty else { return }

        self.userEmail = cleanEmail
        self.userName = cleanEmail.components(separatedBy: "@").first?.capitalized ?? "Google Drive"
        self.isAuthenticated = true
        self.errorMessage = nil

        UserDefaults.standard.set(true, forKey: isAuthKey)
        UserDefaults.standard.set(cleanEmail, forKey: emailKey)
        UserDefaults.standard.set(cleanEmail, forKey: googleUserEmailKey)

        if let token = token, !token.isEmpty {
            try? KeychainService.saveToken(token, account: keychainAccountKey)
        }
    }

    public func signInDirectly(email: String, name: String? = nil, avatarUrl: String? = nil, token: String? = nil) {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanEmail.isEmpty else { return }

        let resolvedName: String
        if let n = name?.trimmingCharacters(in: .whitespacesAndNewlines), !n.isEmpty {
            resolvedName = n
        } else {
            resolvedName = cleanEmail.components(separatedBy: "@").first?.capitalized ?? "Google User"
        }

        self.userEmail = cleanEmail
        self.userName = resolvedName
        if let avatar = avatarUrl, !avatar.isEmpty {
            self.avatarUrl = avatar
        } else if self.avatarUrl == nil || self.avatarUrl?.contains("gravatar") == true {
            self.avatarUrl = "https://www.gravatar.com/avatar/\(cleanEmail.lowercased().hashValue)?d=mp"
        }
        self.isAuthenticated = true
        self.errorMessage = nil

        UserDefaults.standard.set(true, forKey: isAuthKey)
        UserDefaults.standard.set(cleanEmail, forKey: emailKey)
        UserDefaults.standard.set(cleanEmail, forKey: googleUserEmailKey)
        
        // CRITICAL: Only mutate global user profile keys if Google is the primary provider
        if AuthSessionManager.shared.primaryProvider == .google {
            UserDefaults.standard.set(cleanEmail, forKey: "userEmail")
            UserDefaults.standard.set(resolvedName, forKey: nameKey)
            UserDefaults.standard.set(resolvedName, forKey: "fullName")
            UserDefaults.standard.set(resolvedName, forKey: "userFullName")
            UserDefaults.standard.set(self.avatarUrl, forKey: avatarKey)

            // Generate username handle if empty
            let currentHandle = UserDefaults.standard.string(forKey: "userHandle")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if currentHandle.isEmpty || currentHandle == "user" {
                let handle = cleanEmail.components(separatedBy: "@").first?.lowercased() ?? "googleuser"
                UserDefaults.standard.set(handle, forKey: "userHandle")
            }

            // Asynchronously fetch Google avatar image data if available
            if let avatar = self.avatarUrl, let url = URL(string: avatar), url.scheme == "https" {
                Task {
                    if let (data, resp) = try? await URLSession.shared.data(from: url),
                       let http = resp as? HTTPURLResponse, http.statusCode == 200, !data.isEmpty {
                        await MainActor.run {
                            UserDefaults.standard.set(data, forKey: "customAvatarData")
                        }
                    }
                }
            }
        }

        if let token = token, !token.isEmpty {
            try? KeychainService.saveToken(token, account: keychainAccountKey)
        }

        // Also ensure user is allowed into MainView
        if AuthSessionManager.shared.primaryProvider == .google {
            ICloudAuthService.shared.confirmLogin()
        }
    }

    public func fetchUserProfile(token: String) async {
        guard let url = URL(string: "https://www.googleapis.com/oauth2/v2/userinfo") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                struct GoogleProfile: Decodable {
                    let email: String?
                    let name: String?
                    let picture: String?
                }
                let profile = try JSONDecoder().decode(GoogleProfile.self, from: data)
                if let email = profile.email {
                    self.signInDirectly(email: email, name: profile.name, avatarUrl: profile.picture, token: token)
                    if let pic = profile.picture {
                        self.avatarUrl = pic
                        UserDefaults.standard.set(pic, forKey: avatarKey)
                    }
                }
            }
        } catch {
            print("Notice: Could not fetch Google user profile: \(error.localizedDescription)")
        }
    }

    public func signOut(clearPrimary: Bool = true) {
        self.isAuthenticated = false
        self.userEmail = nil
        self.userName = nil
        self.avatarUrl = nil
        self.errorMessage = nil

        UserDefaults.standard.removeObject(forKey: isAuthKey)
        UserDefaults.standard.removeObject(forKey: emailKey)
        UserDefaults.standard.removeObject(forKey: googleUserEmailKey)
        UserDefaults.standard.removeObject(forKey: nameKey)
        UserDefaults.standard.removeObject(forKey: avatarKey)
        KeychainService.deleteToken(account: keychainAccountKey)

        if clearPrimary && AuthSessionManager.shared.primaryProvider == .google {
            AuthSessionManager.shared.primaryProvider = .none
        }
    }
}
