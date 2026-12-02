//
//  LLMBridgeService.swift
//  ProgList
//

import Foundation
import SwiftData

public struct LLMTaskExportPayload: Codable {
    public var id: String
    public var title: String
    public var details: String
    public var category: String
    public var priority: String
    public var status: String
    public var repoFullName: String?
    public var gitHubIssueNumber: Int?
    public var createdAt: String
    public var updatedAt: String
    public var llmNotes: String?
}

public struct LLMProjectBridgeExport: Codable {
    public var app: String = "ProgList"
    public var version: String = "1.0"
    public var exportedAt: String
    public var rules: String = "You may inspect all pending tasks. Work on tasks individually one by one unless the user instructs you to perform a batch run."
    public var tasks: [LLMTaskExportPayload]
}

public struct LLMBridgeService {
    
    // MARK: - Multi-Level AI / LLM Export Settings

    public static let globalSettingKey = "proglist_llm_export_globally_enabled"
    public static let disabledReposKey = "proglist_llm_export_disabled_repos"

    /// Global kill-switch: Whether the AI / LLM Export feature is enabled across the app.
    public static var isGloballyEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: globalSettingKey) == nil {
                return true // Default: enabled
            }
            return UserDefaults.standard.bool(forKey: globalSettingKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: globalSettingKey)
            NotificationCenter.default.post(name: .llmSettingsChanged, object: nil)
        }
    }

    /// Set of repository canonical fullNames (lowercased) where AI / LLM Export is explicitly disabled.
    public static var disabledRepoFullNames: Set<String> {
        get {
            let list = UserDefaults.standard.stringArray(forKey: disabledReposKey) ?? []
            return Set(list.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
        }
        set {
            UserDefaults.standard.set(Array(newValue), forKey: disabledReposKey)
            NotificationCenter.default.post(name: .llmSettingsChanged, object: nil)
        }
    }

    /// Checks if AI / LLM Export is enabled for a given repository.
    public static func isAIExportEnabled(forRepo repoFullName: String?) -> Bool {
        guard isGloballyEnabled else { return false }
        guard let fullName = repoFullName?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !fullName.isEmpty else {
            return true
        }
        return !disabledRepoFullNames.contains(fullName)
    }

    /// Enables or disables AI / LLM Export for a specific repository.
    public static func setAIExportEnabled(_ enabled: Bool, forRepo repoFullName: String) {
        let key = repoFullName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !key.isEmpty else { return }
        var disabled = disabledRepoFullNames
        if enabled {
            disabled.remove(key)
        } else {
            disabled.insert(key)
        }
        disabledRepoFullNames = disabled
    }

    // MARK: - Prompt Generation
    public static func generateSingleTaskPrompt(task: ProgTask, repo: ProjectRepo?) -> String {
        let repoContext = repo?.fullName ?? task.repoFullName ?? "Current Project"
        let isoFormatter = ISO8601DateFormatter()
        
        var prompt = """
        [ProgList AI Coding Task]
        Project: \(repoContext)
        Task ID: \(task.id.uuidString)
        Category: \(task.category.displayName) (\(task.category.rawValue))
        Priority: \(task.priority.displayName) (\(task.priority.rawValue))
        Status: \(task.status.displayName)
        Title: \(task.title)
        Created: \(isoFormatter.string(from: task.createdAt))

        --- TASK INSTRUCTIONS & DETAILS ---
        \(task.taskDetails.isEmpty ? "No detailed description provided." : task.taskDetails)

        """
        
        if let notes = task.llmNotes, !notes.isEmpty {
            prompt += """
            
            --- PREVIOUS LLM NOTES ---
            \(notes)
            """
        }
        
        prompt += """
        
        --- AI AGENT DIRECTIVE ---
        1. Inspect the codebase and locate the relevant files for this \(task.category.rawValue.lowercased()).
        2. Implement the necessary code changes or bug fix.
        3. Verify the changes by building or running tests if applicable.
        4. When completed, confirm the resolution and summarize the exact changes made.
        """
        
        return prompt
    }
    
    public static func generateBatchTasksPrompt(tasks: [ProgTask], repoName: String) -> String {
        let pendingTasks = tasks.filter { $0.status != .completed }
        
        var prompt = """
        [ProgList AI Coding Project Overview]
        Repository / Project: \(repoName)
        Total Pending Tasks: \(pendingTasks.count)
        
        Default Rule: Below is the complete list of logged tasks (Bugs, Features, Fixes). By default, inspect all tasks to understand project context, then process the top priority task first unless instructed otherwise.
        
        """
        
        for (index, task) in pendingTasks.enumerated() {
            prompt += """
            
            ### Task #\(index + 1): [\(task.category.rawValue.uppercased())] \(task.title)
            - Priority: \(task.priority.displayName)
            - ID: \(task.id.uuidString)
            - Details: \(task.taskDetails.isEmpty ? "N/A" : task.taskDetails)
            """
        }
        
        return prompt
    }
    
    // MARK: - Git Safety (.gitignore protection for GitHub Repositories)
    public static func ensureGitIgnoreContainsProgList(targetFolderPath: String) {
        let gitignoreURL = URL(fileURLWithPath: targetFolderPath).appendingPathComponent(".gitignore")
        let entry = "\n# ProgList LLM Local Data\n.proglist/\n.proglist_llm_data.json\n"

        let fileManager = FileManager.default
        if fileManager.fileExists(atPath: gitignoreURL.path) {
            if let content = try? String(contentsOf: gitignoreURL, encoding: .utf8) {
                if !content.contains(".proglist") {
                    let updated = content + entry
                    try? updated.write(to: gitignoreURL, atomically: true, encoding: .utf8)
                }
            }
        } else {
            // Create .gitignore containing .proglist/
            try? entry.trimmingCharacters(in: .whitespacesAndNewlines).write(to: gitignoreURL, atomically: true, encoding: .utf8)
        }
    }
    
    // MARK: - Workspace File Export (.proglist/tasks.json)
    public static func exportTasksToProjectFolder(tasks: [ProgTask], targetFolderPath: String, repoFullName: String? = nil) throws -> String {
        guard isGloballyEnabled else {
            throw NSError(domain: "LLMBridgeService", code: 1, userInfo: [NSLocalizedDescriptionKey: "Η λειτουργία AI / LLM Export είναι απενεργοποιημένη καθολικά."])
        }
        if let repo = repoFullName, !isAIExportEnabled(forRepo: repo) {
            throw NSError(domain: "LLMBridgeService", code: 2, userInfo: [NSLocalizedDescriptionKey: "Η λειτουργία AI / LLM Export είναι απενεργοποιημένη για αυτό το repository."])
        }

        let fileManager = FileManager.default
        let folderURL = URL(fileURLWithPath: targetFolderPath).appendingPathComponent(".proglist")
        
        if !fileManager.fileExists(atPath: folderURL.path) {
            try fileManager.createDirectory(at: folderURL, withIntermediateDirectories: true, attributes: nil)
        }
        
        // Ensure .proglist/ is in .gitignore so LLM data is NEVER uploaded to GitHub
        ensureGitIgnoreContainsProgList(targetFolderPath: targetFolderPath)
        
        let jsonFileURL = folderURL.appendingPathComponent("tasks.json")
        
        let exportableTasks = tasks.filter { $0.llmExportable && isAIExportEnabled(forRepo: $0.repoFullName) }.map { task in
            LLMTaskExportPayload(
                id: task.id.uuidString,
                title: task.title,
                details: task.taskDetails,
                category: task.category.rawValue,
                priority: task.priority.rawValue,
                status: task.status.rawValue,
                repoFullName: task.repoFullName,
                gitHubIssueNumber: task.gitHubIssueNumber,
                createdAt: ISO8601DateFormatter().string(from: task.createdAt),
                updatedAt: ISO8601DateFormatter().string(from: task.updatedAt),
                llmNotes: task.llmNotes
            )
        }
        
        let payload = LLMProjectBridgeExport(
            exportedAt: ISO8601DateFormatter().string(from: Date()),
            tasks: exportableTasks
        )
        
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(payload)
        try data.write(to: jsonFileURL, options: .atomic)
        
        return jsonFileURL.path
    }

    // MARK: - Background Auto-Sync All Projects
    public static func syncAutoExportAll(modelContext: ModelContext) {
        guard isGloballyEnabled else { return }

        let repoDescriptor = FetchDescriptor<ProjectRepo>()
        guard let repos = try? modelContext.fetch(repoDescriptor) else { return }

        let taskDescriptor = FetchDescriptor<ProgTask>(
            predicate: #Predicate<ProgTask> { $0.llmExportable == true }
        )
        guard let allTasks = try? modelContext.fetch(taskDescriptor) else { return }

        for repo in repos {
            guard isAIExportEnabled(forRepo: repo.fullName) else { continue }
            guard let folderPath = repo.localFolderPath?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !folderPath.isEmpty else { continue }

            let repoTasks = allTasks.filter { task in
                if let fullName = task.repoFullName, !fullName.isEmpty {
                    return fullName == repo.fullName || fullName == repo.name
                }
                return true
            }

            _ = try? exportTasksToProjectFolder(tasks: repoTasks, targetFolderPath: folderPath, repoFullName: repo.fullName)
        }

        // Export to accessible App Documents folder (for mobile LLM, iOS Files, & local automation)
        if let docsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            let bridgeDir = docsURL.appendingPathComponent(".proglist", isDirectory: true)
            try? FileManager.default.createDirectory(at: bridgeDir, withIntermediateDirectories: true)
            let fileURL = bridgeDir.appendingPathComponent("tasks.json")

            let exportableTasks = allTasks.filter { isAIExportEnabled(forRepo: $0.repoFullName) }.map { task in
                LLMTaskExportPayload(
                    id: task.id.uuidString,
                    title: task.title,
                    details: task.taskDetails,
                    category: task.category.rawValue,
                    priority: task.priority.rawValue,
                    status: task.status.rawValue,
                    repoFullName: task.repoFullName,
                    gitHubIssueNumber: task.gitHubIssueNumber,
                    createdAt: ISO8601DateFormatter().string(from: task.createdAt),
                    updatedAt: ISO8601DateFormatter().string(from: task.updatedAt),
                    llmNotes: task.llmNotes
                )
            }
            let payload = LLMProjectBridgeExport(
                exportedAt: ISO8601DateFormatter().string(from: Date()),
                tasks: exportableTasks
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            if let data = try? encoder.encode(payload) {
                try? data.write(to: fileURL, options: .atomic)
            }
        }
    }
}

extension Notification.Name {
    public static let llmSettingsChanged = Notification.Name("proglist_llm_settings_changed")
}
