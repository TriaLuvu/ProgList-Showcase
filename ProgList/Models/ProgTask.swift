//
//  ProgTask.swift
//  ProgList
//

import Foundation
import SwiftData

@Model
public final class ProgTask {
    public var id: UUID = UUID()
    public var title: String = ""
    public var taskDetails: String = ""
    public var categoryRaw: String = TaskCategory.feature.rawValue
    public var priorityRaw: String = TaskPriority.medium.rawValue
    public var statusRaw: String = TaskStatus.pending.rawValue
    public var repoFullName: String? = nil
    public var gitHubIssueNumber: Int? = nil
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()
    public var llmExportable: Bool = true
    public var llmNotes: String? = nil
    public var gitHubIssueEnabled: Bool = true

    // GitHub Issue Extended Metadata
    public var gitHubIssueState: String? = nil
    public var gitHubIssueStateReason: String? = nil
    public var gitHubAuthor: String? = nil
    public var gitHubAuthorAvatarURL: String? = nil
    public var gitHubClosedAt: Date? = nil
    public var gitHubCommentsCount: Int? = nil
    public var gitHubLabelsJSON: String? = nil
    public var gitHubHTMLURL: String? = nil

    public init(
        id: UUID = UUID(),
        title: String,
        taskDetails: String = "",
        category: TaskCategory = .feature,
        priority: TaskPriority = .medium,
        status: TaskStatus = .pending,
        repoFullName: String? = nil,
        gitHubIssueNumber: Int? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        llmExportable: Bool = true,
        llmNotes: String? = nil,
        gitHubIssueEnabled: Bool = true,
        gitHubIssueState: String? = nil,
        gitHubIssueStateReason: String? = nil,
        gitHubAuthor: String? = nil,
        gitHubAuthorAvatarURL: String? = nil,
        gitHubClosedAt: Date? = nil,
        gitHubCommentsCount: Int? = nil,
        gitHubLabelsJSON: String? = nil,
        gitHubHTMLURL: String? = nil
    ) {
        self.id = id
        self.title = title
        self.taskDetails = taskDetails
        self.categoryRaw = category.rawValue
        self.priorityRaw = priority.rawValue
        self.statusRaw = status.rawValue
        self.repoFullName = repoFullName
        self.gitHubIssueNumber = gitHubIssueNumber
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.llmExportable = llmExportable
        self.llmNotes = llmNotes
        self.gitHubIssueEnabled = gitHubIssueEnabled
        self.gitHubIssueState = gitHubIssueState
        self.gitHubIssueStateReason = gitHubIssueStateReason
        self.gitHubAuthor = gitHubAuthor
        self.gitHubAuthorAvatarURL = gitHubAuthorAvatarURL
        self.gitHubClosedAt = gitHubClosedAt
        self.gitHubCommentsCount = gitHubCommentsCount
        self.gitHubLabelsJSON = gitHubLabelsJSON
        self.gitHubHTMLURL = gitHubHTMLURL
    }

    public var gitHubLabels: [GitHubIssueLabelDTO] {
        guard let json = gitHubLabelsJSON, let data = json.data(using: .utf8) else { return [] }
        return (try? JSONDecoder().decode([GitHubIssueLabelDTO].self, from: data)) ?? []
    }

    public func setGitHubLabels(_ labels: [GitHubIssueLabelDTO]) {
        guard !labels.isEmpty else {
            gitHubLabelsJSON = nil
            return
        }
        if let data = try? JSONEncoder().encode(labels), let str = String(data: data, encoding: .utf8) {
            gitHubLabelsJSON = str
        }
    }

    public var category: TaskCategory {
        get {
            if let cat = TaskCategory(rawValue: categoryRaw) {
                return cat
            }
            if categoryRaw.lowercased() == "note" || categoryRaw.lowercased() == "σημείωση" {
                return .note
            }
            return .feature
        }
        set { categoryRaw = newValue.rawValue }
    }

    public var priority: TaskPriority {
        get { TaskPriority(rawValue: priorityRaw) ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }

    public var status: TaskStatus {
        get { TaskStatus(rawValue: statusRaw) ?? .pending }
        set { statusRaw = newValue.rawValue }
    }

    public var isEffectivelyAIExportable: Bool {
        LLMBridgeService.isGloballyEnabled &&
        LLMBridgeService.isAIExportEnabled(forRepo: repoFullName) &&
        llmExportable
    }

    public var isEffectivelyGitHubIssueEnabled: Bool {
        guard let repo = repoFullName, !repo.isEmpty else { return false }
        return GitHubIssueService.isGloballyEnabled && gitHubIssueEnabled
    }

    /// Automatically cleans up duplicate tasks in SwiftData (identical GitHub Issue numbers or identical titles within the same repository).
    @MainActor
    public static func cleanupDuplicates(in context: ModelContext) {
        let tasks = (try? context.fetch(FetchDescriptor<ProgTask>())) ?? []
        guard !tasks.isEmpty else { return }

        var didChange = false

        // 1. Group tasks by canonical repo + issue number for tasks linked to a GitHub Issue
        var tasksByRepoAndIssue: [String: [ProgTask]] = [:]
        for task in tasks {
            if let issueNum = task.gitHubIssueNumber, issueNum > 0 {
                let repoKey = ProjectRepo.canonicalKey(fullName: task.repoFullName ?? "")
                let compositeKey = "\(repoKey)#\(issueNum)"
                tasksByRepoAndIssue[compositeKey, default: []].append(task)
            }
        }

        for (compositeKey, group) in tasksByRepoAndIssue where group.count > 1 {
            let sorted = group.sorted { t1, t2 in
                if t1.status == .completed && t2.status != .completed { return true }
                if t2.status == .completed && t1.status != .completed { return false }
                if t1.taskDetails.count != t2.taskDetails.count {
                    return t1.taskDetails.count > t2.taskDetails.count
                }
                return t1.updatedAt > t2.updatedAt
            }
            let primary = sorted[0]
            if let issueNum = primary.gitHubIssueNumber, let repo = primary.repoFullName {
                GitHubIssueService.unmarkIssueAsDeleted(repoFullName: repo, issueNumber: issueNum)
            }
            for dup in sorted.dropFirst() {
                if primary.taskDetails.isEmpty && !dup.taskDetails.isEmpty {
                    primary.taskDetails = dup.taskDetails
                }
                if (primary.llmNotes == nil || primary.llmNotes?.isEmpty == true) && (dup.llmNotes?.isEmpty == false) {
                    primary.llmNotes = dup.llmNotes
                }
                if primary.gitHubAuthor == nil && dup.gitHubAuthor != nil {
                    primary.gitHubAuthor = dup.gitHubAuthor
                }
                if primary.gitHubClosedAt == nil && dup.gitHubClosedAt != nil {
                    primary.gitHubClosedAt = dup.gitHubClosedAt
                }
                if primary.gitHubCommentsCount == nil && dup.gitHubCommentsCount != nil {
                    primary.gitHubCommentsCount = dup.gitHubCommentsCount
                }
                if primary.gitHubLabelsJSON == nil && dup.gitHubLabelsJSON != nil {
                    primary.gitHubLabelsJSON = dup.gitHubLabelsJSON
                }
                if primary.gitHubHTMLURL == nil && dup.gitHubHTMLURL != nil {
                    primary.gitHubHTMLURL = dup.gitHubHTMLURL
                }
                if primary.gitHubIssueState == nil && dup.gitHubIssueState != nil {
                    primary.gitHubIssueState = dup.gitHubIssueState
                }
                SyncCoordinatorService.markTaskAsDeleted(dup.id)
                context.delete(dup)
                didChange = true
            }
        }

        // 2. Fetch remaining unlinked local tasks (gitHubIssueNumber == nil) to group by canonical repo + normalized title
        let remainingTasks = (try? context.fetch(FetchDescriptor<ProgTask>())) ?? []
        var tasksByRepoAndTitle: [String: [ProgTask]] = [:]
        for task in remainingTasks {
            // NEVER group or delete tasks that have distinct GitHub Issue numbers!
            // Each GitHub Issue is an independent ticket on GitHub, even if titles are identical.
            guard task.gitHubIssueNumber == nil else { continue }
            let repoKey = ProjectRepo.canonicalKey(fullName: task.repoFullName ?? "")
            let cleanTitle = task.title
                .replacingOccurrences(of: #"^\[[^\]]+\]\s*"#, with: "", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            guard !cleanTitle.isEmpty else { continue }
            let compositeKey = "\(repoKey)::\(cleanTitle)"
            tasksByRepoAndTitle[compositeKey, default: []].append(task)
        }

        for (_, group) in tasksByRepoAndTitle where group.count > 1 {
            let sorted = group.sorted { t1, t2 in
                // 1. Prefer active / pending task over cancelled
                if t1.status != .cancelled && t2.status == .cancelled { return true }
                if t2.status != .cancelled && t1.status == .cancelled { return false }
                // 2. Prefer task with longer details
                if t1.taskDetails.count != t2.taskDetails.count {
                    return t1.taskDetails.count > t2.taskDetails.count
                }
                // 3. Prefer most recently updated
                return t1.updatedAt > t2.updatedAt
            }
            let primary = sorted[0]
            for dup in sorted.dropFirst() {
                if primary.taskDetails.isEmpty && !dup.taskDetails.isEmpty {
                    primary.taskDetails = dup.taskDetails
                }
                if (primary.llmNotes == nil || primary.llmNotes?.isEmpty == true) && (dup.llmNotes?.isEmpty == false) {
                    primary.llmNotes = dup.llmNotes
                }
                // Tombstone task ID in sync coordinator so peer devices also delete it
                SyncCoordinatorService.markTaskAsDeleted(dup.id)
                // Delete duplicate task from SwiftData
                context.delete(dup)
                didChange = true
            }
        }

        if didChange {
            try? context.save()
            print("🧹 [ProgTask.cleanupDuplicates] Cleaned up duplicate issues & tasks in SwiftData.")
        }
    }
}
