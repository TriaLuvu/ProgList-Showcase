//
//  SyncCoordinatorService.swift
//  ProgList
//

import Foundation
import Observation
import SwiftData

@MainActor
@Observable
public final class SyncCoordinatorService {
    public static let shared = SyncCoordinatorService()

    public var isSyncing: Bool = false
    public var lastSyncDate: Date? {
        didSet {
            if let date = lastSyncDate {
                UserDefaults.standard.set(date, forKey: "proglist_coordinator_last_sync_date")
            }
        }
    }
    public var statusMessage: String?
    public var errorMessage: String?

    // MARK: - Task Deletion Tombstones
    private static let deletedTasksKey = "proglist_deleted_task_ids_v1"

    // MARK: - Local Mutation Tracking (LWW Bi-Directional Cloud Sync)
    private static let lastLocalMutationKey = "proglist_last_local_mutation_date_v1"
    private static let lastUploadedMutationKey = "proglist_last_uploaded_mutation_date_v1"

    public var lastLocalMutationDate: Date {
        get { UserDefaults.standard.object(forKey: Self.lastLocalMutationKey) as? Date ?? .distantPast }
        set { UserDefaults.standard.set(newValue, forKey: Self.lastLocalMutationKey) }
    }

    public var lastUploadedMutationDate: Date {
        get { UserDefaults.standard.object(forKey: Self.lastUploadedMutationKey) as? Date ?? .distantPast }
        set { UserDefaults.standard.set(newValue, forKey: Self.lastUploadedMutationKey) }
    }

    public func recordLocalMutation() {
        self.lastLocalMutationDate = Date()
    }

    public static func markTaskAsDeleted(_ id: UUID) {
        var current = Set(UserDefaults.standard.stringArray(forKey: deletedTasksKey) ?? [])
        current.insert(id.uuidString)
        UserDefaults.standard.set(Array(current), forKey: deletedTasksKey)
        UserDefaults.standard.set(Date(), forKey: lastLocalMutationKey)
    }

    public static func isTaskMarkedAsDeleted(_ id: UUID) -> Bool {
        let current = Set(UserDefaults.standard.stringArray(forKey: deletedTasksKey) ?? [])
        return current.contains(id.uuidString)
    }

    public static var allDeletedTaskIds: [UUID] {
        let strings = UserDefaults.standard.stringArray(forKey: deletedTasksKey) ?? []
        return strings.compactMap { UUID(uuidString: $0) }
    }

    // MARK: - Project Deletion Tombstones
    private static let deletedReposKey = "proglist_deleted_repo_ids_v1"
    private static let deletedRepoCanonicalKeysKey = "proglist_deleted_repo_keys_v1"

    public static func markProjectAsDeleted(_ id: UUID, canonicalKey: String? = nil, name: String? = nil) {
        var currentIds = Set(UserDefaults.standard.stringArray(forKey: deletedReposKey) ?? [])
        currentIds.insert(id.uuidString)
        UserDefaults.standard.set(Array(currentIds), forKey: deletedReposKey)

        var currentKeys = Set(UserDefaults.standard.stringArray(forKey: deletedRepoCanonicalKeysKey) ?? [])
        if let key = canonicalKey?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !key.isEmpty {
            currentKeys.insert(key)
        }
        if let n = name?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !n.isEmpty {
            currentKeys.insert("local/\(n.replacingOccurrences(of: " ", with: "-"))")
            currentKeys.insert(n)
        }
        UserDefaults.standard.set(Array(currentKeys), forKey: deletedRepoCanonicalKeysKey)
        UserDefaults.standard.set(Date(), forKey: lastLocalMutationKey)
    }

    public static func isProjectMarkedAsDeleted(_ id: UUID, canonicalKey: String? = nil, name: String? = nil) -> Bool {
        let currentIds = Set(UserDefaults.standard.stringArray(forKey: deletedReposKey) ?? [])
        if currentIds.contains(id.uuidString) { return true }

        let currentKeys = Set(UserDefaults.standard.stringArray(forKey: deletedRepoCanonicalKeysKey) ?? [])
        if let key = canonicalKey?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !key.isEmpty {
            if currentKeys.contains(key) { return true }
        }
        if let n = name?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !n.isEmpty {
            if currentKeys.contains(n) || currentKeys.contains("local/\(n.replacingOccurrences(of: " ", with: "-"))") {
                return true
            }
        }
        return false
    }

    public static var allDeletedRepoIds: [UUID] {
        let strings = UserDefaults.standard.stringArray(forKey: deletedReposKey) ?? []
        return strings.compactMap { UUID(uuidString: $0) }
    }

    public static var allDeletedRepoKeys: [String] {
        UserDefaults.standard.stringArray(forKey: deletedRepoCanonicalKeysKey) ?? []
    }

    // MARK: - Folder Deletion Tombstones
    private static let deletedFoldersKey = "proglist_deleted_folder_ids_v1"
    private static let deletedFolderNamesKey = "proglist_deleted_folder_names_v1"

    public static func markFolderAsDeleted(_ id: UUID, name: String? = nil) {
        var currentIds = Set(UserDefaults.standard.stringArray(forKey: deletedFoldersKey) ?? [])
        currentIds.insert(id.uuidString)
        UserDefaults.standard.set(Array(currentIds), forKey: deletedFoldersKey)

        if let n = name?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !n.isEmpty {
            var currentNames = Set(UserDefaults.standard.stringArray(forKey: deletedFolderNamesKey) ?? [])
            currentNames.insert(n)
            UserDefaults.standard.set(Array(currentNames), forKey: deletedFolderNamesKey)
        }
        UserDefaults.standard.set(Date(), forKey: lastLocalMutationKey)
    }

    public static func isFolderMarkedAsDeleted(_ id: UUID, name: String? = nil) -> Bool {
        let currentIds = Set(UserDefaults.standard.stringArray(forKey: deletedFoldersKey) ?? [])
        if currentIds.contains(id.uuidString) { return true }
        if let n = name?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !n.isEmpty {
            let currentNames = Set(UserDefaults.standard.stringArray(forKey: deletedFolderNamesKey) ?? [])
            if currentNames.contains(n) { return true }
        }
        return false
    }

    public static var allDeletedFolderIds: [UUID] {
        let strings = UserDefaults.standard.stringArray(forKey: deletedFoldersKey) ?? []
        return strings.compactMap { UUID(uuidString: $0) }
    }

    public static var allDeletedFolderNames: [String] {
        UserDefaults.standard.stringArray(forKey: deletedFolderNamesKey) ?? []
    }

    // MARK: - Periodic Background Sync
    private var periodicSyncTask: Task<Void, Never>?
    private var activeModelContext: ModelContext?

    public func startPeriodicSync(context: ModelContext) {
        self.activeModelContext = context
        stopPeriodicSync()

        // Start Firebase Real-time SSE streaming listener
        FirebaseSyncService.shared.startRealtimeListener()

        periodicSyncTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                // 3-second fast sync interval fallback guarantee
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                guard !Task.isCancelled else { break }
                guard let self = self else { break }
                guard !self.isSyncing, self.hasAnyCloudProvider, let ctx = self.activeModelContext else { continue }
                await self.syncAll(context: ctx)
            }
        }
    }

    public func stopPeriodicSync() {
        periodicSyncTask?.cancel()
        periodicSyncTask = nil
        FirebaseSyncService.shared.stopRealtimeListener()
    }

    private init() {
        self.lastSyncDate = UserDefaults.standard.object(forKey: "proglist_coordinator_last_sync_date") as? Date

        // Attach Firebase Real-time SSE stream callback for instantaneous (<1s) sync
        FirebaseSyncService.shared.onRemotePayloadReceived = { [weak self] remotePayload in
            Task { @MainActor in
                guard let self = self, let ctx = self.activeModelContext else { return }
                let counts = self.mergeRemotePayload(remotePayload, in: ctx)
                if counts.inserted > 0 || counts.updated > 0 {
                    self.lastSyncDate = Date()
                    let details = " (+\(counts.inserted) νέα, \(counts.updated) ενημερώσεις)"
                    self.statusMessage = "Συγχρονίστηκε άμεσα σε πραγματικό χρόνο από \(remotePayload.deviceName)\(details)."
                    NotificationCenter.default.post(name: Notification.Name("ProgListTasksUpdated"), object: nil)
                    NotificationCenter.default.post(name: Notification.Name("GitHubReposUpdated"), object: nil)
                    NotificationCenter.default.post(name: Notification.Name("ProgListFoldersUpdated"), object: nil)
                    NotificationCenter.default.post(name: Notification.Name("ProgListDidPerformCloudSync"), object: nil)
                }
            }
        }
    }

    public enum SyncMode: String {
        case dual = "Υβριδική Λειτουργία (Cloud & Peer-to-Peer)"
        case cloudOnly = "Cloud Sync (Internet)"
        case peerOnly = "Τοπικό Peer-to-Peer (Wi-Fi / Bluetooth)"
        case offline = "Τοπική Λειτουργία (Εκτός Σύνδεσης)"
    }

    public var currentSyncMode: SyncMode {
        let hasCloud = FirebaseSyncService.shared.isAvailable || GitHubSyncService.shared.isAvailable || GoogleDriveSyncService.shared.isAvailable
        let hasPeers = LocalPeerSyncService.shared.hasConnectedPeers
        if hasCloud && hasPeers {
            return .dual
        } else if hasCloud {
            return .cloudOnly
        } else if hasPeers {
            return .peerOnly
        } else {
            return .offline
        }
    }

    public var hasAnyCloudProvider: Bool {
        FirebaseSyncService.shared.isAvailable || GitHubSyncService.shared.isAvailable || GoogleDriveSyncService.shared.isAvailable || LocalPeerSyncService.shared.hasConnectedPeers
    }

    public var activeProvidersDescription: String {
        let fb = FirebaseSyncService.shared.isAvailable
        let gh = GitHubSyncService.shared.isAvailable
        let gg = GoogleDriveSyncService.shared.isAvailable
        let peerCount = LocalPeerSyncService.shared.connectedPeers.count

        var parts: [String] = []
        if peerCount > 0 {
            let names = LocalPeerSyncService.shared.connectedDeviceNames.joined(separator: ", ")
            parts.append("Άμεσο Peer-to-Peer (\(names))")
        }
        if fb {
            parts.append("Firebase Database")
        }
        if gh {
            parts.append("GitHub Cloud")
        }
        if gg {
            parts.append("Google Drive")
        }

        if !parts.isEmpty {
            return parts.joined(separator: " + ")
        } else {
            return "Τοπική Λειτουργία (Αναζήτηση συσκευών...)"
        }
    }

    private var debounceTask: Task<Void, Never>?

    // MARK: - GitHub Issues Throttling (Protect API limits from rapid sync)
    private static var lastGitHubIssuesSyncDate: Date = .distantPast
    private static let gitHubIssuesSyncCooldown: TimeInterval = 60.0 // at most once every 60s during auto-sync

    /// Schedules a debounced background sync (e.g. after a task is edited or created)
    public func scheduleSync(context: ModelContext, delaySeconds: Double = 0.4) {
        self.activeModelContext = context
        recordLocalMutation()
        // Broadcast immediately to nearby local peers in 0ms!
        LocalPeerSyncService.shared.broadcastCurrentState(context: context)

        debounceTask?.cancel()
        debounceTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(delaySeconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            guard let self = self, let ctx = self.activeModelContext else { return }
            await self.syncAll(context: ctx)
        }
    }

    // MARK: - Orchestrated Sync (Two-way & Dual Cloud)
    public func syncAll(context: ModelContext) async {
        let tasks = (try? context.fetch(FetchDescriptor<ProgTask>())) ?? []
        let folders = (try? context.fetch(FetchDescriptor<ProjectFolder>())) ?? []
        let repos = (try? context.fetch(FetchDescriptor<ProjectRepo>())) ?? []
        await syncAll(context: context, existingTasks: tasks, existingFolders: folders, existingRepos: repos)
    }

    public func syncAll(
        context: ModelContext,
        existingTasks: [ProgTask],
        existingFolders: [ProjectFolder],
        existingRepos: [ProjectRepo]
    ) async {
        guard !isSyncing else {
            print("Notice: SyncCoordinatorService syncAll is already in progress, skipping duplicate call.")
            return
        }

        // Also broadcast current state to local peers
        LocalPeerSyncService.shared.broadcastCurrentState(context: context)

        guard hasAnyCloudProvider else {
            self.statusMessage = "Δεν υπάρχει συνδεδεμένη υπηρεσία Cloud (Firebase, GitHub, Google)."
            return
        }

        isSyncing = true
        errorMessage = nil
        self.statusMessage = "Έλεγχος και συγχρονισμός cloud δεδομένων..."
        defer { isSyncing = false }

        var firebasePayload: ProgListCloudPayload?
        var githubPayload: ProgListCloudPayload?
        var googlePayload: ProgListCloudPayload?

        // 1. Fetch from Firebase Database if available (Central Cloud Database)
        if FirebaseSyncService.shared.isAvailable {
            do {
                firebasePayload = try await FirebaseSyncService.shared.downloadPayload()
            } catch {
                print("Notice: Firebase Sync download notice: \(error.localizedDescription)")
            }
        }

        // 2. Fetch from GitHub Gist if available
        if GitHubSyncService.shared.isAvailable {
            do {
                githubPayload = try await GitHubSyncService.shared.downloadPayload()
            } catch {
                print("Notice: GitHub Sync download notice: \(error.localizedDescription)")
            }
        }

        // 3. Fetch from Google Drive if available
        if GoogleDriveSyncService.shared.isAvailable {
            do {
                googlePayload = try await GoogleDriveSyncService.shared.downloadPayload()
            } catch {
                print("Notice: Google Drive Sync download notice: \(error.localizedDescription)")
            }
        }

        // 4. Resolve freshest payload among all available cloud sources
        var candidatePayloads: [(payload: ProgListCloudPayload, name: String)] = []
        if let fb = firebasePayload { candidatePayloads.append((fb, "Firebase")) }
        if let gh = githubPayload { candidatePayloads.append((gh, "GitHub")) }
        if let gg = googlePayload { candidatePayloads.append((gg, "Google Drive")) }

        var remotePayload: ProgListCloudPayload?
        var syncSourceDescription = ""

        if !candidatePayloads.isEmpty {
            let sorted = candidatePayloads.sorted { $0.payload.lastSyncTimestamp > $1.payload.lastSyncTimestamp }
            remotePayload = sorted.first?.payload
            let names = sorted.map { $0.name }
            if names.count > 1 {
                syncSourceDescription = "\(names.joined(separator: " & ")) (Υβριδικό Cloud)"
            } else {
                syncSourceDescription = "\(names.first ?? "Cloud") Database"
            }
        }

        // 4. Merge downloaded payload into SwiftData
        var updatedCount = 0
        var insertedCount = 0

        if let remote = remotePayload {
            let counts = mergeRemotePayload(remote, in: context)
            insertedCount = counts.inserted
            updatedCount = counts.updated
        }

        // 5. Intelligent Upload Decision:
        // Upload to Clouds only if this device has local mutations newer than the remote cloud payload,
        // or if there is no remote payload yet, or if local has newly added items / deletions.
        let currentTasks = (try? context.fetch(FetchDescriptor<ProgTask>())) ?? existingTasks
        let currentFolders = (try? context.fetch(FetchDescriptor<ProjectFolder>())) ?? existingFolders
        let currentRepos = (try? context.fetch(FetchDescriptor<ProjectRepo>())) ?? existingRepos

        let needsUpload = hasNewerLocalChanges(
            comparedTo: remotePayload,
            localTasks: currentTasks,
            localFolders: currentFolders,
            localRepos: currentRepos
        )

        var uploadSuccess = false

        if needsUpload {
            let localProfile = UserProfileDTO(
                fullName: UserDefaults.standard.string(forKey: "userFullName") ?? "",
                userHandle: UserDefaults.standard.string(forKey: "userHandle") ?? "",
                userEmail: UserDefaults.standard.string(forKey: "userEmail") ?? "",
                avatarColorHex: UserDefaults.standard.string(forKey: "userAvatarColorHex") ?? "blue",
                customAvatarData: UserDefaults.standard.data(forKey: "userAvatarImageData")
            )

            var repoLLM: [String: Bool] = [:]
            var repoIssues: [String: Bool] = [:]
            for repo in currentRepos {
                repoLLM[repo.fullName] = LLMBridgeService.isAIExportEnabled(forRepo: repo.fullName)
                repoIssues[repo.fullName] = GitHubIssueService.isIssueCreationEnabled(forRepo: repo.fullName)
            }

            let localSettings = AppSettingsDTO(
                appColorScheme: UserDefaults.standard.string(forKey: "appColorScheme") ?? "system",
                appLanguage: UserDefaults.standard.string(forKey: "appLanguage") ?? "system",
                llmGloballyEnabled: UserDefaults.standard.object(forKey: LLMBridgeService.globalSettingKey) as? Bool ?? true,
                gitHubIssuesGloballyEnabled: UserDefaults.standard.object(forKey: GitHubIssueService.globalSettingKey) as? Bool ?? true,
                repoLLMSettings: repoLLM,
                repoIssueSettings: repoIssues
            )

            let uploadTime = Date()
            let localLinked = currentRepos.filter { !$0.isLocal && $0.isLinked }
            let linkedReposToUpload = !localLinked.isEmpty ? localLinked.map { ProjectRepoDTO(from: $0) } : remotePayload?.linkedRepos
            let linkedKeysToUpload = !localLinked.isEmpty ? localLinked.map { $0.canonicalKey } : remotePayload?.linkedRepoCanonicalKeys

            let freshPayload = ProgListCloudPayload(
                version: 2,
                lastSyncTimestamp: uploadTime,
                deviceName: ProgListCloudPayload.currentDeviceName(),
                tasks: currentTasks,
                folders: currentFolders,
                repos: currentRepos,
                overrideLinkedRepos: linkedReposToUpload,
                overrideLinkedRepoCanonicalKeys: linkedKeysToUpload,
                deletedTaskIds: Self.allDeletedTaskIds,
                deletedRepoIds: Self.allDeletedRepoIds,
                deletedRepoCanonicalKeys: Self.allDeletedRepoKeys,
                deletedFolderIds: Self.allDeletedFolderIds,
                deletedFolderNames: Self.allDeletedFolderNames,
                deletedGitHubIssues: GitHubIssueService.allDeletedIssues,
                userProfile: localProfile,
                appSettings: localSettings
            )

            if FirebaseSyncService.shared.isAvailable {
                do {
                    try await FirebaseSyncService.shared.uploadPayload(freshPayload)
                    uploadSuccess = true
                } catch {
                    print("Notice: Firebase Sync upload error: \(error.localizedDescription)")
                }
            }

            if GitHubSyncService.shared.isAvailable {
                do {
                    try await GitHubSyncService.shared.uploadPayload(freshPayload)
                    uploadSuccess = true
                } catch {
                    print("Notice: GitHub Sync upload error: \(error.localizedDescription)")
                }
            }

            if GoogleDriveSyncService.shared.isAvailable {
                do {
                    try await GoogleDriveSyncService.shared.uploadPayload(freshPayload)
                    uploadSuccess = true
                } catch {
                    print("Notice: Google Drive Sync upload error: \(error.localizedDescription)")
                }
            }

            if uploadSuccess {
                self.lastUploadedMutationDate = uploadTime
            }
        }

        let hasDataChanges = insertedCount > 0 || updatedCount > 0
        if uploadSuccess || remotePayload != nil || LocalPeerSyncService.shared.hasConnectedPeers {
            self.lastSyncDate = Date()
            if syncSourceDescription.isEmpty {
                syncSourceDescription = activeProvidersDescription
            }
            let details = hasDataChanges ? " (+\(insertedCount) νέα, \(updatedCount) ενημερώσεις)" : ""
            if needsUpload && uploadSuccess {
                self.statusMessage = "Ενημέρωση cloud μέσω \(syncSourceDescription)\(details)."
            } else if let remote = remotePayload {
                self.statusMessage = "Συγχρονίστηκε από \(remote.deviceName) μέσω \(syncSourceDescription)\(details)."
            } else {
                self.statusMessage = "Επιτυχής συγχρονισμός μέσω \(syncSourceDescription)\(details)."
            }

            if hasDataChanges {
                NotificationCenter.default.post(name: Notification.Name("ProgListTasksUpdated"), object: nil)
                NotificationCenter.default.post(name: Notification.Name("GitHubReposUpdated"), object: nil)
                NotificationCenter.default.post(name: Notification.Name("ProgListFoldersUpdated"), object: nil)
            }
        } else {
            self.statusMessage = "Ολοκληρώθηκε τοπικός έλεγχος."
        }
    }

    // MARK: - Local Changes Verification for Cloud Upload
    private func hasNewerLocalChanges(
        comparedTo remote: ProgListCloudPayload?,
        localTasks: [ProgTask],
        localFolders: [ProjectFolder],
        localRepos: [ProjectRepo]
    ) -> Bool {
        guard let remote = remote else {
            // No remote payload exists in cloud yet -> must upload!
            return true
        }

        // Did a local user mutation occur since the remote payload was uploaded?
        if lastLocalMutationDate > remote.lastSyncTimestamp {
            return true
        }

        // If local had mutations that were never successfully uploaded
        if lastLocalMutationDate > lastUploadedMutationDate {
            return true
        }

        // Check if any local task is newer than the remote task, or is a newly created local task
        let remoteTaskMap = Dictionary(remote.tasks.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for local in localTasks {
            if let remoteTask = remoteTaskMap[local.id] {
                if local.updatedAt > remoteTask.updatedAt {
                    return true
                }
            } else if !Self.isTaskMarkedAsDeleted(local.id) {
                // New local task not on remote
                return true
            }
        }

        // Check if local has deleted task IDs that remote doesn't know about yet
        let remoteDeletedSet = Set(remote.deletedTaskIds)
        for localDel in Self.allDeletedTaskIds {
            if !remoteDeletedSet.contains(localDel) {
                return true
            }
        }

        // Check if local has deleted project IDs that remote doesn't know about yet
        let remoteDeletedRepoSet = Set(remote.deletedRepoIds)
        for localDel in Self.allDeletedRepoIds {
            if !remoteDeletedRepoSet.contains(localDel) {
                return true
            }
        }

        // Check if local has deleted GitHub issues not present on remote
        for (repo, nums) in GitHubIssueService.allDeletedIssues {
            let remoteNums = Set(remote.deletedGitHubIssues[repo] ?? [])
            for n in nums {
                if !remoteNums.contains(n) {
                    return true
                }
            }
        }

        // Check if any local project or folder is newer or newly added
        let remoteFolderMap = Dictionary(remote.folders.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for local in localFolders {
            if remoteFolderMap[local.id] == nil { return true }
        }

        let remoteProjectMap = Dictionary(remote.localProjects.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for local in localRepos where local.isLocal {
            if let remoteProj = remoteProjectMap[local.id] {
                if local.updatedAt > remoteProj.updatedAt { return true }
            } else {
                return true
            }
        }

        // Check if local repos linked state differs from remote
        let remoteLinkedSet = Set(remote.linkedRepoCanonicalKeys.map { $0.lowercased() })
        let localLinkedSet = Set(localRepos.filter { !$0.isLocal && $0.isLinked }.map { $0.canonicalKey.lowercased() })
        if localLinkedSet != remoteLinkedSet {
            return true
        }

        return false
    }

    // MARK: - Reusable Merge Logic (Used by Cloud Sync & Local Peer Sync)
    @MainActor
    @discardableResult
    public func mergeRemotePayload(_ remote: ProgListCloudPayload, in context: ModelContext) -> (inserted: Int, updated: Int) {
        let existingTasks = (try? context.fetch(FetchDescriptor<ProgTask>())) ?? []
        let existingFolders = (try? context.fetch(FetchDescriptor<ProjectFolder>())) ?? []
        let existingRepos = (try? context.fetch(FetchDescriptor<ProjectRepo>())) ?? []

        var updatedCount = 0
        var insertedCount = 0

        // Handle Deleted Tasks from Remote
        for deletedId in remote.deletedTaskIds {
            Self.markTaskAsDeleted(deletedId)
            if let existing = existingTasks.first(where: { $0.id == deletedId }) {
                context.delete(existing)
                updatedCount += 1
            }
        }

        // Handle Deleted Projects from Remote (by ID & Canonical Key & Name)
        for deletedRepoId in remote.deletedRepoIds {
            Self.markProjectAsDeleted(deletedRepoId)
            if let existing = existingRepos.first(where: { $0.id == deletedRepoId }) {
                Self.markProjectAsDeleted(existing.id, canonicalKey: existing.canonicalKey, name: existing.name)
                context.delete(existing)
                updatedCount += 1
            }
        }
        for deletedKey in remote.deletedRepoCanonicalKeys {
            let normKey = deletedKey.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            Self.markProjectAsDeleted(UUID(), canonicalKey: normKey, name: normKey)
            if let existing = existingRepos.first(where: { $0.canonicalKey.lowercased() == normKey || $0.fullName.lowercased() == normKey || $0.name.lowercased() == normKey }) {
                Self.markProjectAsDeleted(existing.id, canonicalKey: existing.canonicalKey, name: existing.name)
                context.delete(existing)
                updatedCount += 1
            }
        }

        // Handle Deleted Folders from Remote
        for deletedFolderId in remote.deletedFolderIds {
            Self.markFolderAsDeleted(deletedFolderId)
            if let existing = existingFolders.first(where: { $0.id == deletedFolderId }) {
                context.delete(existing)
                updatedCount += 1
            }
        }
        for deletedFolderName in remote.deletedFolderNames {
            let normName = deletedFolderName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if let existing = existingFolders.first(where: { $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == normName }) {
                Self.markFolderAsDeleted(existing.id, name: existing.name)
                context.delete(existing)
                updatedCount += 1
            }
        }

        // Merge Tombstoned Deleted GitHub Issues from Remote
        GitHubIssueService.mergeDeletedIssues(remote.deletedGitHubIssues)

        // Merge Folders
        for folderDTO in remote.folders {
            let isFolderDeleted = Self.isFolderMarkedAsDeleted(folderDTO.id, name: folderDTO.name) ||
                                  remote.deletedFolderIds.contains(folderDTO.id) ||
                                  remote.deletedFolderNames.contains(folderDTO.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
            if isFolderDeleted {
                if let local = existingFolders.first(where: { $0.id == folderDTO.id || $0.name.lowercased() == folderDTO.name.lowercased() }) {
                    context.delete(local)
                    updatedCount += 1
                }
                continue
            }

            if let local = existingFolders.first(where: { $0.id == folderDTO.id }) {
                folderDTO.apply(to: local)
            } else {
                context.insert(folderDTO.toModel())
            }
        }

        // Merge Tasks
        var currentTasks = existingTasks
        for taskDTO in remote.tasks {
            if Self.isTaskMarkedAsDeleted(taskDTO.id) {
                // Task was deleted, skip resurrecting it
                continue
            }

            // 1. Match by exact UUID
            var matchedLocal = currentTasks.first(where: { $0.id == taskDTO.id })

            // 2. If UUID differs between devices, match by canonical repo + GitHub Issue Number
            if matchedLocal == nil, let issueNum = taskDTO.gitHubIssueNumber, issueNum > 0 {
                let remoteRepoKey = ProjectRepo.canonicalKey(fullName: taskDTO.repoFullName ?? "")
                matchedLocal = currentTasks.first(where: {
                    $0.gitHubIssueNumber == issueNum &&
                    ProjectRepo.canonicalKey(fullName: $0.repoFullName ?? "") == remoteRepoKey
                })
            }

            // 3. If still not matched, match by canonical repo + normalized title
            if matchedLocal == nil {
                let remoteRepoKey = ProjectRepo.canonicalKey(fullName: taskDTO.repoFullName ?? "")
                let remoteCleanTitle = taskDTO.title
                    .replacingOccurrences(of: #"^\[[^\]]+\]\s*"#, with: "", options: .regularExpression)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .lowercased()
                if !remoteCleanTitle.isEmpty {
                    matchedLocal = currentTasks.first(where: {
                        let localCleanTitle = $0.title
                            .replacingOccurrences(of: #"^\[[^\]]+\]\s*"#, with: "", options: .regularExpression)
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                            .lowercased()
                        return ProjectRepo.canonicalKey(fullName: $0.repoFullName ?? "") == remoteRepoKey &&
                               localCleanTitle == remoteCleanTitle
                    })
                }
            }

            if let local = matchedLocal {
                if taskDTO.updatedAt > local.updatedAt {
                    taskDTO.apply(to: local)
                    updatedCount += 1
                } else {
                    // Backfill issue number and all GitHub metadata if local task was missing them
                    if local.gitHubIssueNumber == nil && taskDTO.gitHubIssueNumber != nil {
                        local.gitHubIssueNumber = taskDTO.gitHubIssueNumber
                        local.gitHubIssueState = taskDTO.gitHubIssueState
                        local.gitHubIssueStateReason = taskDTO.gitHubIssueStateReason
                        local.gitHubAuthor = taskDTO.gitHubAuthor
                        local.gitHubAuthorAvatarURL = taskDTO.gitHubAuthorAvatarURL
                        local.gitHubClosedAt = taskDTO.gitHubClosedAt
                        local.gitHubCommentsCount = taskDTO.gitHubCommentsCount
                        local.gitHubLabelsJSON = taskDTO.gitHubLabelsJSON
                        local.gitHubHTMLURL = taskDTO.gitHubHTMLURL
                        local.gitHubIssueEnabled = taskDTO.gitHubIssueEnabled ?? true
                        updatedCount += 1
                    } else if local.gitHubIssueNumber != nil {
                        if local.gitHubIssueState == nil && taskDTO.gitHubIssueState != nil { local.gitHubIssueState = taskDTO.gitHubIssueState; updatedCount += 1 }
                        if local.gitHubIssueStateReason == nil && taskDTO.gitHubIssueStateReason != nil { local.gitHubIssueStateReason = taskDTO.gitHubIssueStateReason; updatedCount += 1 }
                        if local.gitHubAuthor == nil && taskDTO.gitHubAuthor != nil { local.gitHubAuthor = taskDTO.gitHubAuthor; updatedCount += 1 }
                        if local.gitHubAuthorAvatarURL == nil && taskDTO.gitHubAuthorAvatarURL != nil { local.gitHubAuthorAvatarURL = taskDTO.gitHubAuthorAvatarURL; updatedCount += 1 }
                        if local.gitHubClosedAt == nil && taskDTO.gitHubClosedAt != nil { local.gitHubClosedAt = taskDTO.gitHubClosedAt; updatedCount += 1 }
                        if local.gitHubCommentsCount == nil && taskDTO.gitHubCommentsCount != nil { local.gitHubCommentsCount = taskDTO.gitHubCommentsCount; updatedCount += 1 }
                        if local.gitHubLabelsJSON == nil && taskDTO.gitHubLabelsJSON != nil { local.gitHubLabelsJSON = taskDTO.gitHubLabelsJSON; updatedCount += 1 }
                        if local.gitHubHTMLURL == nil && taskDTO.gitHubHTMLURL != nil { local.gitHubHTMLURL = taskDTO.gitHubHTMLURL; updatedCount += 1 }
                    }
                    if local.taskDetails.isEmpty && !taskDTO.taskDetails.isEmpty {
                        local.taskDetails = taskDTO.taskDetails
                        updatedCount += 1
                    }
                }
                // If the remote task had a different UUID from local, tombstone the duplicate remote UUID
                if local.id != taskDTO.id {
                    Self.markTaskAsDeleted(taskDTO.id)
                }
            } else {
                let newModel = taskDTO.toModel()
                context.insert(newModel)
                currentTasks.append(newModel)
                insertedCount += 1
            }
        }

        // Merge Local Projects
        for projDTO in remote.localProjects {
            let isMarkedDeleted = Self.isProjectMarkedAsDeleted(projDTO.id, canonicalKey: projDTO.fullName, name: projDTO.name) ||
                                  remote.deletedRepoIds.contains(projDTO.id) ||
                                  remote.deletedRepoCanonicalKeys.contains(projDTO.fullName.lowercased()) ||
                                  remote.deletedRepoCanonicalKeys.contains(projDTO.name.lowercased())

            if isMarkedDeleted {
                // Project was deleted, ensure local copy is also removed and do not resurrect
                if let local = existingRepos.first(where: { $0.isLocal && ($0.id == projDTO.id || $0.canonicalKey.lowercased() == projDTO.fullName.lowercased() || $0.name.lowercased() == projDTO.name.lowercased()) }) {
                    context.delete(local)
                    updatedCount += 1
                }
                continue
            }

            if let local = existingRepos.first(where: { $0.isLocal && ($0.id == projDTO.id || $0.canonicalKey.lowercased() == projDTO.fullName.lowercased() || $0.name.lowercased() == projDTO.name.lowercased()) }) {
                if projDTO.updatedAt > local.updatedAt {
                    projDTO.apply(to: local)
                }
            } else {
                context.insert(projDTO.toModel())
                insertedCount += 1
            }
        }

        // Strict Linked Repos Parity & Multi-Device Linking Parity:
        let isGitHubConnected = (UserDefaults.standard.bool(forKey: GitHubService.isConnectedKey) || GitHubService.shared.isAuthenticated) && !GitHubService.shared.accounts.isEmpty

        var remoteLinkedKeys = Set<String>()
        var remoteLinkedNames = Set<String>()
        for key in remote.linkedRepoCanonicalKeys {
            let k = ProjectRepo.canonicalKey(fullName: key).lowercased()
            if !k.isEmpty { remoteLinkedKeys.insert(k) }
            let name = k.split(separator: "/").last.map(String.init) ?? k
            if !name.isEmpty { remoteLinkedNames.insert(name) }
        }
        for repoDTO in remote.linkedRepos where repoDTO.isLinked {
            let k = ProjectRepo.canonicalKey(fullName: repoDTO.fullName, owner: repoDTO.owner).lowercased()
            if !k.isEmpty { remoteLinkedKeys.insert(k) }
            let name = repoDTO.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if !name.isEmpty { remoteLinkedNames.insert(name) }
        }

        var reposToSyncIssues: [ProjectRepo] = []
        for local in existingRepos where !local.isLocal {
            let localCanonical = local.canonicalKey.lowercased()
            guard !localCanonical.isEmpty else { continue }

            let localFull = local.fullName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let localName = local.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

            let isRemotelyLinked = remoteLinkedKeys.contains(localCanonical) ||
                                   remoteLinkedKeys.contains(localFull) ||
                                   remote.linkedRepos.contains(where: { local.matchesRepo(fullName: $0.fullName, owner: $0.owner) }) ||
                                   (!remoteLinkedNames.isEmpty && remoteLinkedNames.contains(localName))

            let isLocalNewer = local.updatedAt > remote.lastSyncTimestamp

            if isLocalNewer {
                // Local state is newer than the remote payload:
                // The local user's choice (linked or unlinked) on this device MUST be preserved!
            } else {
                // Remote payload is newer or equal -> apply remote linked state
                if isRemotelyLinked {
                    if !local.isLinked {
                        local.isLinked = true
                        local.updatedAt = remote.lastSyncTimestamp
                        if isGitHubConnected {
                            reposToSyncIssues.append(local)
                        }
                        updatedCount += 1
                    }
                } else {
                    if local.isLinked {
                        local.isLinked = false
                        local.updatedAt = remote.lastSyncTimestamp
                        updatedCount += 1
                    }
                }
            }
        }

        // If remote had linked repos that don't exist locally at all, insert them as linked
        for repoDTO in remote.linkedRepos where repoDTO.isLinked {
            let targetKey = ProjectRepo.canonicalKey(fullName: repoDTO.fullName, owner: repoDTO.owner).lowercased()
            guard !targetKey.isEmpty else { continue }
            let exists = existingRepos.contains(where: {
                !$0.isLocal && ($0.canonicalKey.lowercased() == targetKey || $0.matchesRepo(fullName: repoDTO.fullName, owner: repoDTO.owner))
            })
            if !exists {
                let newRepo = repoDTO.toModel()
                newRepo.isLinked = true
                context.insert(newRepo)
                if isGitHubConnected {
                    reposToSyncIssues.append(newRepo)
                }
                insertedCount += 1
            }
        }

        // Merge User Profile
        if let profile = remote.userProfile {
            if !profile.fullName.isEmpty {
                UserDefaults.standard.set(profile.fullName, forKey: "userFullName")
            }
            if !profile.userHandle.isEmpty {
                UserDefaults.standard.set(profile.userHandle, forKey: "userHandle")
            }
            if !profile.userEmail.isEmpty {
                UserDefaults.standard.set(profile.userEmail, forKey: "userEmail")
            }
            if !profile.avatarColorHex.isEmpty {
                UserDefaults.standard.set(profile.avatarColorHex, forKey: "userAvatarColorHex")
            }
            if let b64 = profile.customAvatarDataBase64, let data = Data(base64Encoded: b64), !data.isEmpty {
                UserDefaults.standard.set(data, forKey: "userAvatarImageData")
            }
        }

        // Merge Settings
        if let settings = remote.appSettings {
            // Do not override local user appearance/language if already set on this device
            if UserDefaults.standard.object(forKey: "appColorScheme") == nil {
                UserDefaults.standard.set(settings.appColorScheme, forKey: "appColorScheme")
            }
            if UserDefaults.standard.object(forKey: "appLanguage") == nil {
                UserDefaults.standard.set(settings.appLanguage, forKey: "appLanguage")
            }
            UserDefaults.standard.set(settings.llmGloballyEnabled, forKey: LLMBridgeService.globalSettingKey)
            UserDefaults.standard.set(settings.gitHubIssuesGloballyEnabled, forKey: GitHubIssueService.globalSettingKey)
            for (repo, enabled) in settings.repoLLMSettings {
                LLMBridgeService.setAIExportEnabled(enabled, forRepo: repo)
            }
            for (repo, enabled) in settings.repoIssueSettings {
                GitHubIssueService.setIssueCreationEnabled(enabled, forRepo: repo)
            }
        }

        // Run duplicate issues/tasks cleanup
        ProgTask.cleanupDuplicates(in: context)

        try? context.save()

        // Automatically sync GitHub issues for linked repositories at most once every 60s
        let now = Date()
        if now.timeIntervalSince(Self.lastGitHubIssuesSyncDate) >= Self.gitHubIssuesSyncCooldown {
            Self.lastGitHubIssuesSyncDate = now
            Task { @MainActor in
                let allProjects = (try? context.fetch(FetchDescriptor<ProjectRepo>())) ?? existingRepos
                let linked = allProjects.filter { !$0.isLocal && $0.isLinked }
                for repo in linked {
                    await GitHubIssueService.syncIssuesForRepository(project: repo, modelContext: context)
                }
            }
        }

        NotificationCenter.default.post(name: Notification.Name("ProgListTasksUpdated"), object: nil)
        NotificationCenter.default.post(name: Notification.Name("GitHubReposUpdated"), object: nil)
        NotificationCenter.default.post(name: Notification.Name("ProgListFoldersUpdated"), object: nil)
        if remote.appSettings != nil {
            NotificationCenter.default.post(name: .gitHubIssueSettingsChanged, object: nil)
            NotificationCenter.default.post(name: .llmSettingsChanged, object: nil)
        }

        return (insertedCount, updatedCount)
    }
}

extension Notification.Name {
    public static let progListTasksUpdated = Notification.Name("ProgListTasksUpdated")
    public static let progListFoldersUpdated = Notification.Name("ProgListFoldersUpdated")
}
