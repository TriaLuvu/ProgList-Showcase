//
//  AuthSessionManager.swift
//  ProgList
//
//  Central coordinator for Primary Authentication Provider (iCloud vs Google)
//  with strict per-provider profile isolation and session lifecycle.
//

import Foundation
import SwiftUI
import Observation
import SwiftData

public enum PrimaryAuthProvider: String, Codable, CaseIterable {
    case icloud = "icloud"
    case google = "google"
    case none = "none"
}

@MainActor
@Observable
public final class AuthSessionManager {
    public static let shared = AuthSessionManager()

    private let primaryProviderKey = "proglist_primary_auth_provider_v2"

    // Isolated profile storage keys for iCloud
    private let icloudNameKey = "proglist_account_icloud_name_v1"
    private let icloudEmailKey = "proglist_account_icloud_email_v1"
    private let icloudHandleKey = "proglist_account_icloud_handle_v1"
    private let icloudAvatarColorKey = "proglist_account_icloud_avatar_color_v1"
    private let icloudAvatarDataKey = "proglist_account_icloud_avatar_v1"

    // Isolated profile storage keys for Google
    private let googleNameKey = "proglist_account_google_name_v1"
    private let googleEmailKey = "proglist_account_google_email_v1"
    private let googleHandleKey = "proglist_account_google_handle_v1"
    private let googleAvatarColorKey = "proglist_account_google_avatar_color_v1"
    private let googleAvatarDataKey = "proglist_account_google_avatar_v1"

    public var primaryProvider: PrimaryAuthProvider {
        didSet {
            UserDefaults.standard.set(primaryProvider.rawValue, forKey: primaryProviderKey)
        }
    }

    private init() {
        let raw = UserDefaults.standard.string(forKey: primaryProviderKey) ?? ""
        if let provider = PrimaryAuthProvider(rawValue: raw), provider != .none {
            self.primaryProvider = provider
        } else {
            // Priority to iCloud as primary identity
            if ICloudAuthService.shared.isAuthenticated {
                self.primaryProvider = .icloud
            } else if GoogleAuthService.shared.isAuthenticated {
                self.primaryProvider = .google
            } else {
                self.primaryProvider = .none
            }
        }
    }

    /// Whether the user is actively authenticated via their primary provider
    public var isAuthenticated: Bool {
        switch primaryProvider {
        case .google:
            return GoogleAuthService.shared.isAuthenticated
        case .icloud:
            return ICloudAuthService.shared.isAuthenticated
        case .none:
            return false
        }
    }

    // MARK: - 1. Login with Google as Primary Provider
    public func loginWithGoogle(
        email: String,
        name: String?,
        avatarUrl: String?,
        token: String? = nil,
        context: ModelContext? = nil
    ) {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedName: String
        if let n = name?.trimmingCharacters(in: .whitespacesAndNewlines), !n.isEmpty {
            resolvedName = n
        } else {
            resolvedName = cleanEmail.components(separatedBy: "@").first?.capitalized ?? "Google User"
        }

        // Establish Google as Primary Identity Provider
        self.primaryProvider = .google

        // Sign in via GoogleAuthService
        GoogleAuthService.shared.signInDirectly(
            email: cleanEmail,
            name: resolvedName,
            avatarUrl: avatarUrl,
            token: token
        )

        // Ensure iCloud auth is signed out cleanly without resetting primaryProvider
        ICloudAuthService.shared.logout(clearPrimary: false)

        // 1. Resolve or restore isolated Google profile
        let savedName = UserDefaults.standard.string(forKey: googleNameKey)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let finalName = savedName.isEmpty ? resolvedName : savedName
        UserDefaults.standard.set(finalName, forKey: googleNameKey)

        UserDefaults.standard.set(cleanEmail, forKey: googleEmailKey)
        UserDefaults.standard.set(cleanEmail, forKey: "google_user_email_v1")

        let savedHandle = UserDefaults.standard.string(forKey: googleHandleKey)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let finalHandle = savedHandle.isEmpty ? (cleanEmail.components(separatedBy: "@").first?.lowercased() ?? "googleuser") : savedHandle
        UserDefaults.standard.set(finalHandle, forKey: googleHandleKey)

        let savedColor = UserDefaults.standard.string(forKey: googleAvatarColorKey) ?? "blue"
        UserDefaults.standard.set(savedColor, forKey: googleAvatarColorKey)

        // 2. Apply to active UI AppStorage keys
        UserDefaults.standard.set(cleanEmail, forKey: "userEmail")
        UserDefaults.standard.set(finalName, forKey: "userFullName")
        UserDefaults.standard.set(finalName, forKey: "fullName")
        UserDefaults.standard.set(finalHandle, forKey: "userHandle")
        UserDefaults.standard.set(savedColor, forKey: "userAvatarColorHex")

        // 3. Avatar handling
        if let savedAvatarData = UserDefaults.standard.data(forKey: googleAvatarDataKey), !savedAvatarData.isEmpty {
            UserDefaults.standard.set(savedAvatarData, forKey: "userAvatarImageData")
        } else if let avatar = avatarUrl, let url = URL(string: avatar), url.scheme == "https" {
            UserDefaults.standard.set(Data(), forKey: "userAvatarImageData")
            Task {
                if let (data, resp) = try? await URLSession.shared.data(from: url),
                   let http = resp as? HTTPURLResponse, http.statusCode == 200, !data.isEmpty {
                    await MainActor.run {
                        UserDefaults.standard.set(data, forKey: self.googleAvatarDataKey)
                        UserDefaults.standard.set(data, forKey: "userAvatarImageData")
                    }
                }
            }
        } else {
            UserDefaults.standard.set(Data(), forKey: "userAvatarImageData")
        }

        // Trigger multi-cloud sync if context is present
        if let ctx = context {
            Task {
                await SyncCoordinatorService.shared.syncAll(context: ctx)
            }
        }
    }

    // MARK: - 2. Login with iCloud as Primary Provider
    public func loginWithICloud(
        email: String? = nil,
        name: String? = nil,
        avatarData: Data? = nil,
        context: ModelContext? = nil
    ) {
        // Establish iCloud as Primary Identity Provider
        self.primaryProvider = .icloud

        // Ensure Google is signed out cleanly without resetting primaryProvider
        GoogleAuthService.shared.signOut(clearPrimary: false)

        // Activate iCloud Auth
        ICloudAuthService.shared.confirmLogin()

        // 1. Resolve or restore isolated iCloud profile
        let cleanEmail = email?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        let savedEmail = UserDefaults.standard.string(forKey: icloudEmailKey)?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        let finalEmail = cleanEmail.isEmpty ? (savedEmail.isEmpty ? "user@icloud.com" : savedEmail) : cleanEmail
        UserDefaults.standard.set(finalEmail, forKey: icloudEmailKey)
        UserDefaults.standard.set(finalEmail, forKey: "proglist_apple_user_email_v1")

        let cleanName = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let savedName = UserDefaults.standard.string(forKey: icloudNameKey)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let finalName: String
        if !cleanName.isEmpty {
            finalName = cleanName
        } else if !savedName.isEmpty {
            finalName = savedName
        } else {
            finalName = finalEmail.components(separatedBy: "@").first?.capitalized ?? "iCloud User"
        }
        UserDefaults.standard.set(finalName, forKey: icloudNameKey)

        let savedHandle = UserDefaults.standard.string(forKey: icloudHandleKey)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let finalHandle = savedHandle.isEmpty ? (finalEmail.components(separatedBy: "@").first?.lowercased() ?? "appleuser") : savedHandle
        UserDefaults.standard.set(finalHandle, forKey: icloudHandleKey)

        let savedColor = UserDefaults.standard.string(forKey: icloudAvatarColorKey) ?? "blue"
        UserDefaults.standard.set(savedColor, forKey: icloudAvatarColorKey)

        // 2. Apply to active UI AppStorage keys
        UserDefaults.standard.set(finalEmail, forKey: "userEmail")
        UserDefaults.standard.set(finalName, forKey: "userFullName")
        UserDefaults.standard.set(finalName, forKey: "fullName")
        UserDefaults.standard.set(finalHandle, forKey: "userHandle")
        UserDefaults.standard.set(savedColor, forKey: "userAvatarColorHex")

        // 3. Avatar handling: apply new avatar or restore saved iCloud avatar
        if let newAvatar = avatarData, !newAvatar.isEmpty {
            UserDefaults.standard.set(newAvatar, forKey: icloudAvatarDataKey)
            UserDefaults.standard.set(newAvatar, forKey: "userAvatarImageData")
            UserDefaults.standard.set(newAvatar, forKey: "customAvatarData")
        } else if let savedAvatarData = UserDefaults.standard.data(forKey: icloudAvatarDataKey), !savedAvatarData.isEmpty {
            UserDefaults.standard.set(savedAvatarData, forKey: "userAvatarImageData")
            UserDefaults.standard.set(savedAvatarData, forKey: "customAvatarData")
        }

        if let ctx = context {
            Task {
                await SyncCoordinatorService.shared.syncAll(context: ctx)
            }
        }
    }

    // MARK: - 3. Save Current Profile (Persists edits to active provider)
    public func saveCurrentProfile(
        name: String,
        handle: String,
        avatarColor: String? = nil,
        avatarData: Data? = nil
    ) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanHandle = handle.trimmingCharacters(in: .whitespacesAndNewlines)

        UserDefaults.standard.set(cleanName, forKey: "userFullName")
        UserDefaults.standard.set(cleanName, forKey: "fullName")
        UserDefaults.standard.set(cleanHandle, forKey: "userHandle")

        if let color = avatarColor, !color.isEmpty {
            UserDefaults.standard.set(color, forKey: "userAvatarColorHex")
        }
        if let av = avatarData {
            UserDefaults.standard.set(av, forKey: "userAvatarImageData")
        }

        switch primaryProvider {
        case .google:
            UserDefaults.standard.set(cleanName, forKey: googleNameKey)
            UserDefaults.standard.set(cleanHandle, forKey: googleHandleKey)
            if let color = avatarColor, !color.isEmpty {
                UserDefaults.standard.set(color, forKey: googleAvatarColorKey)
            }
            if let av = avatarData {
                UserDefaults.standard.set(av, forKey: googleAvatarDataKey)
            }
        case .icloud:
            UserDefaults.standard.set(cleanName, forKey: icloudNameKey)
            UserDefaults.standard.set(cleanHandle, forKey: icloudHandleKey)
            if let color = avatarColor, !color.isEmpty {
                UserDefaults.standard.set(color, forKey: icloudAvatarColorKey)
            }
            if let av = avatarData {
                UserDefaults.standard.set(av, forKey: icloudAvatarDataKey)
            }
        case .none:
            break
        }
    }

    // MARK: - 4. Sign Out Primary Account (Returns to LoginView)
    public func signOutPrimary() {
        self.primaryProvider = .none
        UserDefaults.standard.set(PrimaryAuthProvider.none.rawValue, forKey: primaryProviderKey)

        GoogleOAuthService.shared.signOut()
        GoogleAuthService.shared.signOut(clearPrimary: false)
        ICloudAuthService.shared.logout(clearPrimary: false)
        GitHubService.shared.logoutAll()
        FirebaseAuthService.shared.signOut()

        // Clear active UI keys so next login loads cleanly
        UserDefaults.standard.set("", forKey: "userEmail")
        UserDefaults.standard.set("", forKey: "userFullName")
        UserDefaults.standard.set("", forKey: "fullName")
        UserDefaults.standard.set("", forKey: "userHandle")
        UserDefaults.standard.set(Data(), forKey: "userAvatarImageData")
        UserDefaults.standard.set("blue", forKey: "userAvatarColorHex")
    }
}
