//
//  TaskMoveService.swift
//  ProgList
//

import Foundation
import SwiftData
import SwiftUI

public struct TaskMoveService {

    /// Asynchronously moves a task to a target project (repoFullName) or Local (nil).
    /// Disposes of any GitHub issue on the old repo and provisions a new GitHub issue on the target repo if applicable.
    @MainActor
    public static func moveTask(_ task: ProgTask, toRepo targetRepoFullName: String?, modelContext: ModelContext) async {
        let oldRepo = task.repoFullName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let newRepoClean = targetRepoFullName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let newRepo = (newRepoClean?.isEmpty == false) ? newRepoClean : nil

        // If target repo is identical to current repo, no action needed
        if oldRepo == newRepo {
            return
        }

        print("📦 [TaskMoveService] Moving task '\(task.title)' from '\(oldRepo ?? "Local")' to '\(newRepo ?? "Local")'...")

        // 1. Dispose of existing issue on old repository if it existed
        if let oldRepoName = oldRepo, !oldRepoName.isEmpty, let oldIssueNum = task.gitHubIssueNumber {
            print("🗑️ [TaskMoveService] Disposing old GitHub issue #\(oldIssueNum) on '\(oldRepoName)'...")
            await GitHubIssueService.removeIssueForTask(repoFullName: oldRepoName, issueNumber: oldIssueNum)
            task.gitHubIssueNumber = nil
        }

        // 2. Update task repository assignment
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            task.repoFullName = newRepo
            task.updatedAt = Date()
        }

        // 3. Provision new issue on target GitHub repository if applicable
        if let targetRepoName = newRepo, !targetRepoName.isEmpty {
            if task.gitHubIssueEnabled && task.isEffectivelyGitHubIssueEnabled {
                print("🆕 [TaskMoveService] Creating new GitHub Issue for task '\(task.title)' on target repo '\(targetRepoName)'...")
                await GitHubIssueService.createIssueForTask(task: task, modelContext: modelContext)
            }
        }

        // 4. Save model context & notify system components
        try? modelContext.save()
        SyncCoordinatorService.shared.recordLocalMutation()
        SyncCoordinatorService.shared.scheduleSync(context: modelContext)
        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
        NotificationCenter.default.post(name: .taskMoved, object: task)
        NotificationCenter.default.post(name: .gitHubIssueSettingsChanged, object: nil)
        NotificationCenter.default.post(name: .llmSettingsChanged, object: nil)
    }
}

extension Notification.Name {
    public static let taskMoved = Notification.Name("proglist_task_moved")
}
