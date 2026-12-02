//
//  AppResetService.swift
//  ProgList
//

import Foundation
import SwiftData
import SwiftUI

@MainActor
public final class AppResetService {
    public static let shared = AppResetService()

    private init() {}

    /// Performs a complete purge of all accounts, cloud sync payloads, local databases, and cached credentials.
    public func resetAllDataAndAccounts(context: ModelContext) async {
        // 1. Stop background sync tasks
        SyncCoordinatorService.shared.stopPeriodicSync()
        LocalPeerSyncService.shared.stop()

        // 2. Delete Remote Firebase Node if configured
        if FirebaseSyncService.shared.isAvailable {
            await FirebaseSyncService.shared.deleteRemoteUserData()
        }

        // 3. Delete Remote GitHub Sync Gist if exists
        await GitHubSyncService.shared.deleteSyncGist()

        // 4. Clear SwiftData Store (ProgTask, ProjectRepo, ProjectFolder)
        do {
            try context.delete(model: ProgTask.self)
            try context.delete(model: ProjectRepo.self)
            try context.delete(model: ProjectFolder.self)
            try context.save()
        } catch {
            print("Notice: Error resetting SwiftData: \(error.localizedDescription)")
        }

        // 5. GitHub Service Reset & Logout
        GitHubService.shared.logoutAll(context: context)

        // 6. Session & Google Auth Reset
        GoogleOAuthService.shared.signOut()
        GoogleAuthService.shared.signOut()
        AuthSessionManager.shared.signOutPrimary()

        // 7. iCloud Auth Reset
        ICloudAuthService.shared.logout()

        // 8. Keychain Purge
        KeychainService.deleteAllTokens()

        // 9. Wipe All UserDefaults Domains & Keys
        if let bundleID = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: bundleID)
        }
        let keysToPurge = [
            "userFullName",
            "userHandle",
            "userEmail",
            "proglist_primary_auth_provider_v2",
            "userAvatarColorHex",
            "userAvatarImageData",
            "isICloudAuthenticated_v4",
            "userRecordName_v4",
            "proglist_apple_user_id_v1",
            "proglist_apple_user_email_v1",
            "proglist_last_sync_timestamp",
            "proglist_deleted_github_issues_v1",
            "proglist_deleted_task_ids_v1",
            "proglist_has_newer_local_changes",
            "proglist_github_accounts_v2",
            "proglist_active_github_account_id",
            "proglist_linked_repo_keys_v1",
            "proglist_github_sync_gist_id",
            "proglist_github_is_connected_v1",
            "proglist_github_accounts_v1",
            "proglist_github_active_account_v1",
            "proglist_google_auth_email_v1",
            "proglist_google_auth_name_v1",
            "proglist_google_auth_avatar_v1",
            "proglist_google_is_authenticated_v1",
            "proglist_global_issues_enabled",
            "proglist_repo_issue_overrides",
            "proglist_global_llm_export_enabled",
            "proglist_excluded_repo_keys",
            "proglist_sync_mode",
            "proglist_firebase_db_url_v1",
            "proglist_firebase_db_secret_v1",
            "secondaryGitHubAccount"
        ]

        for key in keysToPurge {
            UserDefaults.standard.removeObject(forKey: key)
        }
        UserDefaults.standard.synchronize()

        // 9. Post notifications to reset all views
        NotificationCenter.default.post(name: Notification.Name("GitHubReposUpdated"), object: nil)
        NotificationCenter.default.post(name: Notification.Name("GitHubAccountsChanged"), object: nil)
        NotificationCenter.default.post(name: Notification.Name.llmSettingsChanged, object: nil)
        NotificationCenter.default.post(name: Notification.Name.gitHubIssueSettingsChanged, object: nil)
    }
}
