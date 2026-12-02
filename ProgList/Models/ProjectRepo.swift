//
//  ProjectRepo.swift
//  ProgList
//

import Foundation
import SwiftData

@Model
public final class ProjectRepo {
    public var id: UUID = UUID()
    public var name: String = ""
    public var fullName: String = ""
    public var repoDescription: String? = nil
    public var owner: String = "Local"
    public var defaultBranch: String = "main"
    public var localFolderPath: String? = nil
    public var isLocal: Bool = false
    public var folderId: UUID? = nil
    public var openIssuesCount: Int = 0
    public var starsCount: Int = 0
    public var isLinked: Bool = false
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()
    public var pushedAt: Date? = nil

    public var lastCommitDate: Date {
        pushedAt ?? updatedAt
    }

    public init(
        id: UUID = UUID(),
        name: String,
        fullName: String,
        repoDescription: String? = nil,
        owner: String = "Local",
        defaultBranch: String = "main",
        localFolderPath: String? = nil,
        isLocal: Bool = false,
        folderId: UUID? = nil,
        openIssuesCount: Int = 0,
        starsCount: Int = 0,
        isLinked: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        pushedAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.fullName = fullName
        self.repoDescription = repoDescription
        self.owner = owner
        self.defaultBranch = defaultBranch
        self.localFolderPath = localFolderPath
        self.isLocal = isLocal
        self.folderId = folderId
        self.openIssuesCount = openIssuesCount
        self.starsCount = starsCount
        self.isLinked = isLinked
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.pushedAt = pushedAt
    }

    public var isAIExportEnabled: Bool {
        get {
            LLMBridgeService.isAIExportEnabled(forRepo: self.fullName)
        }
        set {
            LLMBridgeService.setAIExportEnabled(newValue, forRepo: self.fullName)
        }
    }

    public var isGitHubIssuesEnabled: Bool {
        get {
            GitHubIssueService.isIssueCreationEnabled(forRepo: self.fullName)
        }
        set {
            GitHubIssueService.setIssueCreationEnabled(newValue, forRepo: self.fullName)
        }
    }

    public func pendingTasksCount(in tasks: [ProgTask]) -> Int {
        tasks.filter { self.matchesRepo(fullName: $0.repoFullName ?? "") && ($0.status == .pending || $0.status == .inProgress) }.count
    }

    public func completedTasksCount(in tasks: [ProgTask]) -> Int {
        tasks.filter { self.matchesRepo(fullName: $0.repoFullName ?? "") && $0.status == .completed }.count
    }

    public func totalTasksCount(in tasks: [ProgTask]) -> Int {
        tasks.filter { self.matchesRepo(fullName: $0.repoFullName ?? "") }.count
    }
}

// MARK: - Repository Normalization & Deduplication
extension ProjectRepo {
    /// Resolves the default account owner username
    public static func defaultAccountOwner() -> String {
        let configured = (UserDefaults.standard.string(forKey: "userHandle") ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !configured.isEmpty && configured != "user" {
            return configured
        }
        if let currentLogin = GitHubService.shared.currentUser?.login.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
           !currentLogin.isEmpty && currentLogin != "user" {
            return currentLogin
        }
        if let firstAccount = GitHubService.shared.accounts.first?.username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
           !firstAccount.isEmpty && firstAccount != "user" {
            return firstAccount
        }
        return ""
    }

    /// Returns a normalized key in lowercase "owner/repo" format
    public static func canonicalKey(fullName: String, owner: String = "") -> String {
        let cleanFull = fullName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !cleanFull.isEmpty else { return "" }
        if cleanFull.contains("/") {
            let parts = cleanFull.split(separator: "/")
            if parts.count >= 2 {
                let o = parts[0].trimmingCharacters(in: .whitespacesAndNewlines)
                let r = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
                if !o.isEmpty && !r.isEmpty {
                    return "\(o)/\(r)"
                }
            }
            return cleanFull
        }
        let cleanOwner = owner.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !cleanOwner.isEmpty && cleanOwner != "local" && cleanOwner != "user" && cleanOwner != "github" {
            return "\(cleanOwner)/\(cleanFull)"
        }
        let fallback = defaultAccountOwner()
        if !fallback.isEmpty {
            return "\(fallback)/\(cleanFull)"
        }
        return cleanFull
    }

    /// Canonical lowercase key for this project
    public var canonicalKey: String {
        Self.canonicalKey(fullName: fullName, owner: owner)
    }

    /// Precise canonical matching with graceful fallback for legacy records missing owner prefix
    public func matchesRepo(fullName otherFullName: String, owner otherOwner: String = "") -> Bool {
        let cleanSelf = self.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanOther = otherFullName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanSelf.isEmpty && !cleanOther.isEmpty else { return false }

        let k1 = self.canonicalKey
        let k2 = Self.canonicalKey(fullName: cleanOther, owner: otherOwner)
        guard !k1.isEmpty && !k2.isEmpty else { return false }
        if k1 == k2 { return true }

        let n1 = (k1.split(separator: "/").last.map(String.init) ?? k1).lowercased()
        let n2 = (k2.split(separator: "/").last.map(String.init) ?? k2).lowercased()
        let o1 = k1.contains("/") ? (k1.split(separator: "/").first.map(String.init) ?? "").lowercased() : ""
        let o2 = k2.contains("/") ? (k2.split(separator: "/").first.map(String.init) ?? "").lowercased() : ""

        // If repo names match and one record genuinely lacks an owner prefix, allow match.
        // If both records specify owners and they differ, they represent different repositories and MUST NOT match!
        if n1 == n2 && !n1.isEmpty {
            if o1.isEmpty || o2.isEmpty {
                return true
            }
            if o1 == o2 {
                return true
            }
        }
        return false
    }

    /// Cleans up duplicate GitHub repos in SwiftData and heals fullName formatting
    @MainActor
    public static func cleanupDuplicates(in context: ModelContext, projects: [ProjectRepo]) {
        let gitHubRepos = projects.filter { !$0.isLocal }
        var groupsByCanonicalKey: [String: [ProjectRepo]] = [:]
        for repo in gitHubRepos {
            let key = repo.canonicalKey
            guard !key.isEmpty else { continue }
            groupsByCanonicalKey[key, default: []].append(repo)
        }
        let groups = Array(groupsByCanonicalKey.values)

        var didChange = false
        let fallbackOwner = defaultAccountOwner()

        for group in groups {
            let sortedGroup = group.sorted { $0.updatedAt > $1.updatedAt }
            guard let primary = sortedGroup.first else { continue }

            var bestOwner = ""
            var bestFullName = ""
            var bestPushedAt: Date? = nil
            var bestUpdatedAt: Date? = primary.updatedAt
            var bestStars = 0
            var bestIssues = 0
            var bestDescription: String? = nil

            let bestLinked = primary.isLinked

            for repo in sortedGroup {
                if repo.fullName.contains("/") {
                    bestFullName = repo.fullName
                    let parts = repo.fullName.split(separator: "/")
                    if let first = parts.first, !first.isEmpty {
                        bestOwner = String(first)
                    }
                }
                if bestOwner.isEmpty && !repo.owner.isEmpty && repo.owner.lowercased() != "local" && repo.owner.lowercased() != "user" && repo.owner.lowercased() != "github" {
                    bestOwner = repo.owner
                }
                if let p = repo.pushedAt {
                    if let current = bestPushedAt {
                        if p > current { bestPushedAt = p }
                    } else {
                        bestPushedAt = p
                    }
                }
                let u = repo.updatedAt
                if let current = bestUpdatedAt {
                    if u > current { bestUpdatedAt = u }
                } else {
                    bestUpdatedAt = u
                }
                if repo.starsCount > bestStars { bestStars = repo.starsCount }
                if repo.openIssuesCount > bestIssues { bestIssues = repo.openIssuesCount }
                if let d = repo.repoDescription, !d.isEmpty { bestDescription = d }
            }

            if bestOwner.isEmpty {
                bestOwner = fallbackOwner
            }
            if bestFullName.isEmpty || !bestFullName.contains("/") {
                bestFullName = !bestOwner.isEmpty ? "\(bestOwner)/\(primary.name)" : primary.name
            }

            if primary.fullName != bestFullName {
                primary.fullName = bestFullName
                didChange = true
            }
            if primary.owner != bestOwner && !bestOwner.isEmpty {
                primary.owner = bestOwner
                didChange = true
            }
            if primary.isLinked != bestLinked {
                primary.isLinked = bestLinked
                didChange = true
            }
            if let p = bestPushedAt, primary.pushedAt != p {
                primary.pushedAt = p
                didChange = true
            }
            if let u = bestUpdatedAt, primary.updatedAt != u {
                primary.updatedAt = u
                didChange = true
            }
            if primary.starsCount != bestStars {
                primary.starsCount = bestStars
                didChange = true
            }
            if primary.openIssuesCount != bestIssues {
                primary.openIssuesCount = bestIssues
                didChange = true
            }
            if primary.repoDescription == nil && bestDescription != nil {
                primary.repoDescription = bestDescription
                didChange = true
            }

            if sortedGroup.count > 1 {
                for dup in sortedGroup.dropFirst() {
                    context.delete(dup)
                    didChange = true
                }
            }
        }

        if didChange {
            try? context.save()
        }
    }

    // MARK: - Cascading Safe Deletion
    @MainActor
    public static func deleteProject(_ project: ProjectRepo, in context: ModelContext, deleteAssociatedTasks: Bool = true) {
        // 1. Delete and tombstone all tasks belonging to this project so they don't linger or resurrect
        if deleteAssociatedTasks {
            let allTasks = (try? context.fetch(FetchDescriptor<ProgTask>())) ?? []
            let matchedTasks = allTasks.filter { project.matchesRepo(fullName: $0.repoFullName ?? "") }
            for task in matchedTasks {
                if let num = task.gitHubIssueNumber, let repo = task.repoFullName {
                    GitHubIssueService.markIssueAsDeleted(repoFullName: repo, issueNumber: num)
                }
                SyncCoordinatorService.markTaskAsDeleted(task.id)
                context.delete(task)
            }
        }

        // 2. Tombstone the project ID, canonical key, and name in SyncCoordinatorService
        SyncCoordinatorService.markProjectAsDeleted(project.id, canonicalKey: project.canonicalKey, name: project.name)

        // 3. Delete the project from SwiftData
        context.delete(project)
        try? context.save()

        // 4. Record local mutation & trigger immediate cloud & peer sync
        SyncCoordinatorService.shared.recordLocalMutation()
        SyncCoordinatorService.shared.scheduleSync(context: context, delaySeconds: 0.1)
        LocalPeerSyncService.shared.broadcastCurrentState(context: context)

        // 5. Notify all views across the app
        NotificationCenter.default.post(name: Notification.Name("GitHubReposUpdated"), object: nil)
        NotificationCenter.default.post(name: Notification.Name("ProgListTasksUpdated"), object: nil)
        NotificationCenter.default.post(name: Notification.Name("ProgListFoldersUpdated"), object: nil)
    }
}
