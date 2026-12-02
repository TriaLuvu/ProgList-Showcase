//
//  GitHubIssueService.swift
//  ProgList
//

import Foundation
import SwiftData

public struct GitHubIssueService {

    // MARK: - Multi-Level GitHub Issues Settings

    public static let globalSettingKey = "proglist_github_issues_globally_enabled"
    public static let disabledReposKey = "proglist_github_issues_disabled_repos"

    /// Global kill-switch: Whether automatic GitHub Issue creation is enabled across the app.
    public static var isGloballyEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: globalSettingKey) == nil {
                return true // Default: enabled
            }
            return UserDefaults.standard.bool(forKey: globalSettingKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: globalSettingKey)
            NotificationCenter.default.post(name: .gitHubIssueSettingsChanged, object: nil)
        }
    }

    /// Set of repository canonical fullNames (lowercased) where GitHub Issues creation is explicitly disabled.
    public static var disabledRepoFullNames: Set<String> {
        get {
            let list = UserDefaults.standard.stringArray(forKey: disabledReposKey) ?? []
            return Set(list.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
        }
        set {
            UserDefaults.standard.set(Array(newValue), forKey: disabledReposKey)
            NotificationCenter.default.post(name: .gitHubIssueSettingsChanged, object: nil)
        }
    }

    /// Checks if GitHub Issue creation is enabled for a given repository.
    public static func isIssueCreationEnabled(forRepo repoFullName: String?) -> Bool {
        guard isGloballyEnabled else { return false }
        guard let fullName = repoFullName?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !fullName.isEmpty else {
            return false // Cannot create GitHub issues without a repo
        }
        let canonical = ProjectRepo.canonicalKey(fullName: fullName).lowercased()
        return !disabledRepoFullNames.contains(fullName) && (canonical.isEmpty || !disabledRepoFullNames.contains(canonical))
    }

    /// Enables or disables GitHub Issue creation for a specific repository.
    public static func setIssueCreationEnabled(_ enabled: Bool, forRepo repoFullName: String) {
        let key = repoFullName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let canonical = ProjectRepo.canonicalKey(fullName: repoFullName).lowercased()
        guard !key.isEmpty else { return }
        var disabled = disabledRepoFullNames
        if enabled {
            disabled.remove(key)
            if !canonical.isEmpty { disabled.remove(canonical) }
        } else {
            disabled.insert(key)
            if !canonical.isEmpty { disabled.insert(canonical) }
        }
        disabledRepoFullNames = disabled
    }

    /// Enables or disables GitHub Issue creation for a list of repository full names or canonical keys.
    public static func setAllIssueCreationEnabled(_ enabled: Bool, forRepoFullNames names: [String]) {
        var disabled = disabledRepoFullNames
        if enabled {
            if names.isEmpty {
                disabled.removeAll()
            } else {
                for name in names {
                    let key = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                    let canonical = ProjectRepo.canonicalKey(fullName: name).lowercased()
                    disabled.remove(key)
                    if !canonical.isEmpty { disabled.remove(canonical) }
                }
            }
        } else {
            for name in names {
                let key = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                let canonical = ProjectRepo.canonicalKey(fullName: name).lowercased()
                if !key.isEmpty { disabled.insert(key) }
                if !canonical.isEmpty { disabled.insert(canonical) }
            }
        }
        disabledRepoFullNames = disabled
    }

    /// Enables or disables GitHub Issue creation for a list of repositories at once.
    public static func setAllIssueCreationEnabled(_ enabled: Bool, forRepos repos: [ProjectRepo]) {
        setAllIssueCreationEnabled(enabled, forRepoFullNames: repos.map { $0.fullName })
    }

    /// Asynchronously creates a GitHub Issue for a task if allowed and conditions are met.
    @MainActor
    @discardableResult
    public static func createIssueForTask(task: ProgTask, modelContext: ModelContext) async -> GitHubIssueDTO? {
        guard task.gitHubIssueNumber == nil else { return nil }
        guard task.isEffectivelyGitHubIssueEnabled else { return nil }
        guard let repoFullName = task.repoFullName?.trimmingCharacters(in: .whitespacesAndNewlines), !repoFullName.isEmpty else { return nil }
        guard GitHubService.shared.isAuthenticated || GitHubService.shared.hasValidPAT(forRepo: repoFullName) else { return nil }

        // Check if an issue with the same title already exists on GitHub to avoid duplicate issue creation!
        let existingIssues = await GitHubService.shared.fetchIssues(repoFullName: repoFullName, state: "all")
        let normTaskTitle = task.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let normCleanTitle = normTaskTitle.replacingOccurrences(of: #"^\[[^\]]+\]\s*"#, with: "", options: .regularExpression)

        if let existing = existingIssues.first(where: {
            let remoteTitle = $0.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let remoteClean = remoteTitle.replacingOccurrences(of: #"^\[[^\]]+\]\s*"#, with: "", options: .regularExpression)
            return remoteTitle == normTaskTitle ||
                   remoteClean == normCleanTitle ||
                   remoteTitle == "[\(task.category.rawValue.lowercased())] \(normCleanTitle)"
        }) {
            task.gitHubIssueNumber = existing.number
            task.gitHubIssueState = existing.state
            task.gitHubIssueStateReason = existing.stateReason
            task.gitHubAuthor = existing.user?.login
            task.gitHubAuthorAvatarURL = existing.user?.avatarUrl
            task.gitHubCommentsCount = existing.comments
            task.gitHubHTMLURL = existing.htmlUrl
            if let labels = existing.labels, !labels.isEmpty,
               let data = try? JSONEncoder().encode(labels), let str = String(data: data, encoding: .utf8) {
                task.gitHubLabelsJSON = str
            }
            task.updatedAt = Date()
            unmarkIssueAsDeleted(repoFullName: repoFullName, issueNumber: existing.number)
            try? modelContext.save()
            NotificationCenter.default.post(name: .gitHubIssueSettingsChanged, object: nil)
            print("🔗 [GitHubIssueService] Re-linked task '\(task.title)' to existing GitHub Issue #\(existing.number)")
            return existing
        }

        let issueTitle = "[\(task.category.rawValue)] \(task.title)"
        let issueBody = task.taskDetails.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Created automatically via ProgList." : task.taskDetails

        let createdIssue = await GitHubService.shared.createIssue(
            repoFullName: repoFullName,
            title: issueTitle,
            body: issueBody
        )

        if let issue = createdIssue {
            task.gitHubIssueNumber = issue.number
            task.updatedAt = Date()
            unmarkIssueAsDeleted(repoFullName: repoFullName, issueNumber: issue.number)
            try? modelContext.save()
            NotificationCenter.default.post(name: .gitHubIssueSettingsChanged, object: nil)
            return issue
        }

        return nil
    }

    // MARK: - Tombstone Mechanism for Deleted Issues

    public static let deletedIssuesKey = "proglist_deleted_github_issues_v1"

    /// Returns the set of issue numbers that were deleted by the user for a given repository.
    public static func deletedIssueNumbers(forRepo repoFullName: String) -> Set<Int> {
        let repoKey = repoFullName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !repoKey.isEmpty else { return [] }
        let dict = UserDefaults.standard.dictionary(forKey: deletedIssuesKey) as? [String: [Int]] ?? [:]
        return Set(dict[repoKey] ?? [])
    }

    /// All tombstoned deleted GitHub issues grouped by repository canonical name.
    public static var allDeletedIssues: [String: [Int]] {
        return UserDefaults.standard.dictionary(forKey: deletedIssuesKey) as? [String: [Int]] ?? [:]
    }

    /// Merges remote tombstoned issues into local storage without data loss.
    public static func mergeDeletedIssues(_ remote: [String: [Int]]) {
        guard !remote.isEmpty else { return }
        var current = allDeletedIssues
        var didChange = false
        for (repo, nums) in remote {
            let key = repo.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !key.isEmpty else { continue }
            var set = Set(current[key] ?? [])
            let initialCount = set.count
            set.formUnion(nums)
            if set.count > initialCount {
                current[key] = Array(set)
                didChange = true
            }
        }
        if didChange {
            UserDefaults.standard.set(current, forKey: deletedIssuesKey)
            print("🛡️ [GitHubIssueService] Merged remote tombstoned issues into local storage.")
        }
    }

    /// Automatically clears tombstones for any issues that currently exist as active ProgTasks in SwiftData,
    /// self-healing any past accidental duplicate-deletion tombstones.
    public static func cleanupActiveIssueTombstones(tasks: [ProgTask]) {
        var current = allDeletedIssues
        guard !current.isEmpty else { return }
        var didChange = false
        for task in tasks {
            guard let num = task.gitHubIssueNumber, num > 0,
                  let repo = task.repoFullName?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !repo.isEmpty else { continue }
            let canonical = ProjectRepo.canonicalKey(fullName: repo).lowercased()
            for key in [repo, canonical] where !key.isEmpty {
                if var list = current[key], list.contains(num) {
                    list.removeAll { $0 == num }
                    current[key] = list
                    didChange = true
                    print("🔓 [GitHubIssueService] Healed tombstone for active issue #\(num) on '\(key)'")
                }
            }
        }
        if didChange {
            UserDefaults.standard.set(current, forKey: deletedIssuesKey)
        }
    }

    /// Marks an issue as deleted in local persistent storage so sync will never resurrect it as a task.
    public static func markIssueAsDeleted(repoFullName: String, issueNumber: Int) {
        let repoKey = repoFullName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !repoKey.isEmpty else { return }
        var dict = UserDefaults.standard.dictionary(forKey: deletedIssuesKey) as? [String: [Int]] ?? [:]
        var list = Set(dict[repoKey] ?? [])
        list.insert(issueNumber)
        dict[repoKey] = Array(list)
        UserDefaults.standard.set(dict, forKey: deletedIssuesKey)
        print("🛡️ [GitHubIssueService] Tombstoned issue #\(issueNumber) for repo '\(repoKey)'")
    }

    /// Checks whether an issue has been deleted by the user in ProgList.
    public static func isIssueMarkedAsDeleted(repoFullName: String, issueNumber: Int) -> Bool {
        return deletedIssueNumbers(forRepo: repoFullName).contains(issueNumber)
    }

    /// Clears the tombstone when an issue is explicitly re-created or restored.
    public static func unmarkIssueAsDeleted(repoFullName: String, issueNumber: Int) {
        let repoKey = repoFullName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !repoKey.isEmpty else { return }
        var dict = UserDefaults.standard.dictionary(forKey: deletedIssuesKey) as? [String: [Int]] ?? [:]
        var list = Set(dict[repoKey] ?? [])
        if list.contains(issueNumber) {
            list.remove(issueNumber)
            dict[repoKey] = Array(list)
            UserDefaults.standard.set(dict, forKey: deletedIssuesKey)
            print("🔓 [GitHubIssueService] Untombstoned issue #\(issueNumber) for repo '\(repoKey)'")
        }
    }

    /// Clears tombstones for a repository or globally to restore full issue visibility
    public static func clearAllTombstones(forRepo repoFullName: String? = nil) {
        if let repo = repoFullName?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !repo.isEmpty {
            var dict = allDeletedIssues
            dict.removeValue(forKey: repo)
            let canonical = ProjectRepo.canonicalKey(fullName: repo).lowercased()
            dict.removeValue(forKey: canonical)
            UserDefaults.standard.set(dict, forKey: deletedIssuesKey)
            print("🔓 [GitHubIssueService] Cleared all tombstones for repository '\(repo)'")
        } else {
            UserDefaults.standard.removeObject(forKey: deletedIssuesKey)
            print("🔓 [GitHubIssueService] Cleared all issue tombstones globally.")
        }
    }

    /// One-time self-healing to wipe past accidental issue tombstones generated by duplicate title grouping
    public static func healPoisonedTombstones() {
        let key = "proglist_tombstones_healed_v2"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.removeObject(forKey: deletedIssuesKey)
        UserDefaults.standard.set(true, forKey: key)
        print("✨ [GitHubIssueService] Cleared poisoned issue tombstones. All GitHub issues will now sync cleanly.")
    }

    /// Synchronizes GitHub Issues for a linked repository: pulls open issues from GitHub into ProgTasks,
    /// and pushes any pending local tasks with gitHubIssueEnabled to GitHub.
    @MainActor
    public static func syncIssuesForRepository(project: ProjectRepo, modelContext: ModelContext) async {
        // Strict Prerequisites: Must not be local and must be linked
        guard !project.isLocal, project.isLinked else { return }

        // Step 0: Clean up any existing duplicates first
        ProgTask.cleanupDuplicates(in: modelContext)

        let repoFullName = project.fullName

        // Clean up tombstones for active tasks so they are never accidentally treated as deleted
        if let currentTasks = try? modelContext.fetch(FetchDescriptor<ProgTask>()) {
            cleanupActiveIssueTombstones(tasks: currentTasks)
        }

        // 1. Fetch all issues (both open and closed) from GitHub for this repository
        let allIssues = await GitHubService.shared.fetchIssues(repoFullName: repoFullName, state: "all")

        // 2. Fetch all local tasks for this repository using canonical matching (handles casing / missing owner)
        do {
            let allTasks = try modelContext.fetch(FetchDescriptor<ProgTask>())
            let localTasks = allTasks.filter { project.matchesRepo(fullName: $0.repoFullName ?? "") }

            // Normalize repoFullName on all matched local tasks
            for task in localTasks {
                if task.repoFullName != repoFullName {
                    task.repoFullName = repoFullName
                }
            }

            var tasksByIssueNumber: [Int: ProgTask] = [:]
            for task in localTasks {
                if let num = task.gitHubIssueNumber {
                    tasksByIssueNumber[num] = task
                }
            }

            var hasChanges = false
            let isoFormatter = ISO8601DateFormatter()

            // Deduplicate incoming issues by issue number
            var seenIssueNumbers: Set<Int> = []
            var dedupedIssues: [GitHubIssueDTO] = []
            for issue in allIssues {
                guard !seenIssueNumbers.contains(issue.number) else { continue }
                seenIssueNumbers.insert(issue.number)
                dedupedIssues.append(issue)
            }

            // 3. Import / Sync all issues (past & present, open & closed) from GitHub into ProgList
            for issue in dedupedIssues {
                // If GitHub returned this issue, ensure it is not suppressed by any past accidental duplicate-tombstones
                unmarkIssueAsDeleted(repoFullName: repoFullName, issueNumber: issue.number)

                let issueCreatedAt = issue.createdAt.flatMap { isoFormatter.date(from: $0) } ?? Date()
                let issueUpdatedAt = issue.updatedAt.flatMap { isoFormatter.date(from: $0) } ?? Date()
                let issueClosedAt = issue.closedAt.flatMap { isoFormatter.date(from: $0) }

                let isClosed = (issue.state.lowercased() == "closed")
                let isNotPlanned = (issue.stateReason?.lowercased() == "not_planned")
                let targetStatus: TaskStatus = isClosed ? (isNotPlanned ? .cancelled : .completed) : .pending

                var labelsJson: String? = nil
                if let labels = issue.labels, !labels.isEmpty {
                    if let data = try? JSONEncoder().encode(labels), let str = String(data: data, encoding: .utf8) {
                        labelsJson = str
                    }
                }

                if let existingTask = tasksByIssueNumber[issue.number] {
                    if !existingTask.gitHubIssueEnabled {
                        existingTask.gitHubIssueEnabled = true
                        hasChanges = true
                    }

                    // Task Status Reconciliation:
                    if isClosed {
                        if existingTask.status != targetStatus {
                            existingTask.status = targetStatus
                            existingTask.gitHubIssueState = issue.state
                            existingTask.gitHubIssueStateReason = issue.stateReason
                            existingTask.updatedAt = issueUpdatedAt
                            hasChanges = true
                        }
                    } else {
                        // Remote GitHub issue is open
                        let localIsClosed = (existingTask.status == .completed || existingTask.status == .cancelled)
                        if localIsClosed {
                            // Local task was marked completed/cancelled by user in ProgList.
                            // NEVER overwrite local completion to .pending just because GitHub issue is still open!
                            if issue.stateReason == "reopened" && issueUpdatedAt > existingTask.updatedAt {
                                existingTask.status = .pending
                                existingTask.gitHubIssueState = "open"
                                existingTask.gitHubIssueStateReason = "reopened"
                                existingTask.updatedAt = issueUpdatedAt
                                hasChanges = true
                            } else if GitHubService.shared.hasValidPAT(forRepo: repoFullName) {
                                // Push local completion to GitHub so GitHub stays synchronized
                                GitHubService.shared.syncTaskStatus(task: existingTask)
                            }
                        } else {
                            existingTask.gitHubIssueState = issue.state
                            existingTask.gitHubIssueStateReason = issue.stateReason
                        }
                    }

                    if existingTask.taskDetails.isEmpty && !(issue.body ?? "").isEmpty {
                        existingTask.taskDetails = issue.body ?? ""
                        hasChanges = true
                    }

                    if existingTask.gitHubIssueState != issue.state {
                        existingTask.gitHubIssueState = issue.state
                        hasChanges = true
                    }
                    if existingTask.gitHubIssueStateReason != issue.stateReason {
                        existingTask.gitHubIssueStateReason = issue.stateReason
                        hasChanges = true
                    }
                    if existingTask.gitHubAuthor != issue.user?.login {
                        existingTask.gitHubAuthor = issue.user?.login
                        hasChanges = true
                    }
                    if existingTask.gitHubAuthorAvatarURL != issue.user?.avatarUrl {
                        existingTask.gitHubAuthorAvatarURL = issue.user?.avatarUrl
                        hasChanges = true
                    }
                    if existingTask.gitHubCommentsCount != issue.comments {
                        existingTask.gitHubCommentsCount = issue.comments
                        hasChanges = true
                    }
                    if existingTask.gitHubClosedAt != issueClosedAt {
                        existingTask.gitHubClosedAt = issueClosedAt
                        hasChanges = true
                    }
                    if existingTask.gitHubHTMLURL != issue.htmlUrl {
                        existingTask.gitHubHTMLURL = issue.htmlUrl
                        hasChanges = true
                    }
                    if existingTask.gitHubLabelsJSON != labelsJson {
                        existingTask.gitHubLabelsJSON = labelsJson
                        hasChanges = true
                    }
                    if existingTask.createdAt > issueCreatedAt {
                        existingTask.createdAt = issueCreatedAt
                        hasChanges = true
                    }
                } else {
                    let rawTitle = issue.title.trimmingCharacters(in: .whitespacesAndNewlines)
                    var parsedCategory: TaskCategory = .feature
                    var cleanTitle = rawTitle

                    // Extract bracketed category prefix if present, e.g. "[Feature] Add search" or "[Bug] Fix crash"
                    if rawTitle.hasPrefix("["), let closingBracket = rawTitle.firstIndex(of: "]") {
                        let categoryString = String(rawTitle[rawTitle.index(after: rawTitle.startIndex)..<closingBracket]).trimmingCharacters(in: .whitespacesAndNewlines)
                        if let matched = TaskCategory.allCases.first(where: {
                            $0.rawValue.lowercased() == categoryString.lowercased() ||
                            $0.displayName.lowercased() == categoryString.lowercased()
                        }) {
                            parsedCategory = matched
                        }
                        cleanTitle = String(rawTitle[rawTitle.index(after: closingBracket)...]).trimmingCharacters(in: .whitespacesAndNewlines)
                    }

                    let normClean = cleanTitle.lowercased()
                    let normRaw = rawTitle.lowercased()

                    // Check if there is an unlinked local task with matching title
                    if let matchingTask = localTasks.first(where: { task in
                        guard task.gitHubIssueNumber == nil else { return false }
                        let t = task.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                        let tClean = t.replacingOccurrences(of: #"^\[[^\]]+\]\s*"#, with: "", options: .regularExpression)
                        return t == normClean || t == normRaw || tClean == normClean
                    }) {
                        matchingTask.gitHubIssueNumber = issue.number
                        matchingTask.gitHubIssueEnabled = true
                        matchingTask.gitHubIssueState = issue.state
                        matchingTask.gitHubIssueStateReason = issue.stateReason
                        matchingTask.gitHubAuthor = issue.user?.login
                        matchingTask.gitHubAuthorAvatarURL = issue.user?.avatarUrl
                        matchingTask.gitHubCommentsCount = issue.comments
                        matchingTask.gitHubClosedAt = issueClosedAt
                        matchingTask.gitHubHTMLURL = issue.htmlUrl
                        matchingTask.gitHubLabelsJSON = labelsJson
                        if isClosed && matchingTask.status != .completed && matchingTask.status != .cancelled {
                            matchingTask.status = targetStatus
                        }
                        matchingTask.updatedAt = Date()
                        tasksByIssueNumber[issue.number] = matchingTask
                        hasChanges = true
                    } else {
                        // Create a new ProgTask from the GitHub issue (with complete history & info)!
                        let newTask = ProgTask(
                            title: cleanTitle.isEmpty ? rawTitle : cleanTitle,
                            taskDetails: issue.body ?? "",
                            category: parsedCategory,
                            priority: .medium,
                            status: targetStatus,
                            repoFullName: repoFullName,
                            gitHubIssueNumber: issue.number,
                            createdAt: issueCreatedAt,
                            updatedAt: issueUpdatedAt,
                            llmExportable: true,
                            gitHubIssueEnabled: true,
                            gitHubIssueState: issue.state,
                            gitHubIssueStateReason: issue.stateReason,
                            gitHubAuthor: issue.user?.login,
                            gitHubAuthorAvatarURL: issue.user?.avatarUrl,
                            gitHubClosedAt: issueClosedAt,
                            gitHubCommentsCount: issue.comments,
                            gitHubLabelsJSON: labelsJson,
                            gitHubHTMLURL: issue.htmlUrl
                        )
                        modelContext.insert(newTask)
                        tasksByIssueNumber[issue.number] = newTask
                        hasChanges = true
                    }
                }
            }

            // 4. Push any local tasks that have gitHubIssueEnabled == true but no issue number yet to GitHub
            // This is strictly guarded by isIssueCreationEnabled so users control automatic issue creation.
            if isIssueCreationEnabled(forRepo: repoFullName) {
                for task in localTasks {
                    if task.gitHubIssueNumber == nil && task.isEffectivelyGitHubIssueEnabled {
                        // Check if allIssues already has this task before calling createIssueForTask!
                        let normTitle = task.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                        let normCleanTitle = normTitle.replacingOccurrences(of: #"^\[[^\]]+\]\s*"#, with: "", options: .regularExpression)

                        if let existingIssue = allIssues.first(where: {
                            let remoteTitle = $0.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                            let remoteClean = remoteTitle.replacingOccurrences(of: #"^\[[^\]]+\]\s*"#, with: "", options: .regularExpression)
                            return remoteTitle == normTitle ||
                                   remoteClean == normCleanTitle ||
                                   remoteTitle == "[\(task.category.rawValue.lowercased())] \(normCleanTitle)"
                        }) {
                            task.gitHubIssueNumber = existingIssue.number
                            task.gitHubIssueState = existingIssue.state
                            task.gitHubIssueStateReason = existingIssue.stateReason
                            task.gitHubAuthor = existingIssue.user?.login
                            task.gitHubAuthorAvatarURL = existingIssue.user?.avatarUrl
                            task.gitHubCommentsCount = existingIssue.comments
                            task.gitHubHTMLURL = existingIssue.htmlUrl
                            if let labels = existingIssue.labels, !labels.isEmpty,
                               let data = try? JSONEncoder().encode(labels), let str = String(data: data, encoding: .utf8) {
                                task.gitHubLabelsJSON = str
                            }
                            task.updatedAt = Date()
                            tasksByIssueNumber[existingIssue.number] = task
                            hasChanges = true
                        } else {
                            await createIssueForTask(task: task, modelContext: modelContext)
                        }
                    }
                }
            }

            // Run duplicate cleanup at the end as well
            ProgTask.cleanupDuplicates(in: modelContext)

            if hasChanges {
                try modelContext.save()
                NotificationCenter.default.post(name: Notification.Name("ProgListTasksUpdated"), object: nil)
            }
        } catch {
            print("Failed to sync issues for repository \(repoFullName): \(error)")
        }
    }

    /// Asynchronously deletes or closes the issue on GitHub when a task is deleted or unlinked.
    @discardableResult
    public static func removeIssueForTask(repoFullName: String?, issueNumber: Int?) async -> IssueDeleteResult {
        guard let repo = repoFullName?.trimmingCharacters(in: .whitespacesAndNewlines), !repo.isEmpty,
              let number = issueNumber else {
            return .failed("Δεν υπάρχουν στοιχεία issue.")
        }

        // 1. Immediately mark issue as deleted locally (tombstone) to permanently prevent any sync resurrection
        markIssueAsDeleted(repoFullName: repo, issueNumber: number)

        guard GitHubService.shared.isAuthenticated || GitHubService.shared.activeToken(forRepo: repo) != nil else {
            return .failed("Μη συνδεδεμένος χρήστης.")
        }

        print("🗑️ [GitHubIssueService] Removing issue #\(number) from GitHub for repo \(repo)...")
        let result = await GitHubService.shared.deleteIssueFromGitHub(repoFullName: repo, issueNumber: number)
        print("🏁 [GitHubIssueService] Remove issue result: \(result)")
        NotificationCenter.default.post(name: .gitHubIssueSettingsChanged, object: nil)
        return result
    }
}

extension Notification.Name {
    public static let gitHubIssueSettingsChanged = Notification.Name("proglist_github_issue_settings_changed")
}
