//
//  ProgListCloudPayload.swift
//  ProgList
//

import Foundation
import SwiftData

#if os(macOS)
import AppKit
#else
import UIKit
#endif

public struct ProgTaskDTO: Codable, Identifiable {
    public var id: UUID
    public var title: String
    public var taskDetails: String
    public var categoryRaw: String
    public var priorityRaw: String
    public var statusRaw: String
    public var repoFullName: String?
    public var gitHubIssueNumber: Int?
    public var createdAt: Date
    public var updatedAt: Date
    public var llmExportable: Bool
    public var llmNotes: String?
    public var gitHubIssueEnabled: Bool? = true
    public var gitHubIssueState: String?
    public var gitHubIssueStateReason: String?
    public var gitHubAuthor: String?
    public var gitHubAuthorAvatarURL: String?
    public var gitHubClosedAt: Date?
    public var gitHubCommentsCount: Int?
    public var gitHubLabelsJSON: String?
    public var gitHubHTMLURL: String?

    public init(from task: ProgTask) {
        self.id = task.id
        self.title = task.title
        self.taskDetails = task.taskDetails
        self.categoryRaw = task.categoryRaw
        self.priorityRaw = task.priorityRaw
        self.statusRaw = task.statusRaw
        self.repoFullName = task.repoFullName
        self.gitHubIssueNumber = task.gitHubIssueNumber
        self.createdAt = task.createdAt
        self.updatedAt = task.updatedAt
        self.llmExportable = task.llmExportable
        self.llmNotes = task.llmNotes
        self.gitHubIssueEnabled = task.gitHubIssueEnabled
        self.gitHubIssueState = task.gitHubIssueState
        self.gitHubIssueStateReason = task.gitHubIssueStateReason
        self.gitHubAuthor = task.gitHubAuthor
        self.gitHubAuthorAvatarURL = task.gitHubAuthorAvatarURL
        self.gitHubClosedAt = task.gitHubClosedAt
        self.gitHubCommentsCount = task.gitHubCommentsCount
        self.gitHubLabelsJSON = task.gitHubLabelsJSON
        self.gitHubHTMLURL = task.gitHubHTMLURL
    }

    public func apply(to task: ProgTask) {
        task.title = self.title
        task.taskDetails = self.taskDetails
        task.categoryRaw = self.categoryRaw
        task.priorityRaw = self.priorityRaw
        task.statusRaw = self.statusRaw
        task.repoFullName = self.repoFullName
        task.gitHubIssueNumber = self.gitHubIssueNumber
        task.createdAt = self.createdAt
        task.updatedAt = self.updatedAt
        task.llmExportable = self.llmExportable
        task.llmNotes = self.llmNotes
        task.gitHubIssueEnabled = self.gitHubIssueEnabled ?? true
        task.gitHubIssueState = self.gitHubIssueState
        task.gitHubIssueStateReason = self.gitHubIssueStateReason
        task.gitHubAuthor = self.gitHubAuthor
        task.gitHubAuthorAvatarURL = self.gitHubAuthorAvatarURL
        task.gitHubClosedAt = self.gitHubClosedAt
        task.gitHubCommentsCount = self.gitHubCommentsCount
        task.gitHubLabelsJSON = self.gitHubLabelsJSON
        task.gitHubHTMLURL = self.gitHubHTMLURL
    }

    public func toModel() -> ProgTask {
        let task = ProgTask(
            id: self.id,
            title: self.title,
            taskDetails: self.taskDetails,
            category: TaskCategory(rawValue: self.categoryRaw) ?? ((self.categoryRaw.lowercased() == "note" || self.categoryRaw.lowercased() == "σημείωση") ? .note : .feature),
            priority: TaskPriority(rawValue: self.priorityRaw) ?? .medium,
            status: TaskStatus(rawValue: self.statusRaw) ?? .pending,
            repoFullName: self.repoFullName,
            gitHubIssueNumber: self.gitHubIssueNumber,
            createdAt: self.createdAt,
            updatedAt: self.updatedAt,
            llmExportable: self.llmExportable,
            llmNotes: self.llmNotes,
            gitHubIssueEnabled: self.gitHubIssueEnabled ?? true,
            gitHubIssueState: self.gitHubIssueState,
            gitHubIssueStateReason: self.gitHubIssueStateReason,
            gitHubAuthor: self.gitHubAuthor,
            gitHubAuthorAvatarURL: self.gitHubAuthorAvatarURL,
            gitHubClosedAt: self.gitHubClosedAt,
            gitHubCommentsCount: self.gitHubCommentsCount,
            gitHubLabelsJSON: self.gitHubLabelsJSON,
            gitHubHTMLURL: self.gitHubHTMLURL
        )
        return task
    }
}

public struct ProjectFolderDTO: Codable, Identifiable {
    public var id: UUID
    public var name: String
    public var iconName: String
    public var colorHex: String
    public var isGitHubFolder: Bool
    public var isDefault: Bool
    public var sortOrder: Int
    public var createdAt: Date

    public init(from folder: ProjectFolder) {
        self.id = folder.id
        self.name = folder.name
        self.iconName = folder.iconName
        self.colorHex = folder.colorHex
        self.isGitHubFolder = folder.isGitHubFolder
        self.isDefault = folder.isDefault
        self.sortOrder = folder.sortOrder
        self.createdAt = folder.createdAt
    }

    public func apply(to folder: ProjectFolder) {
        folder.name = self.name
        folder.iconName = self.iconName
        folder.colorHex = self.colorHex
        folder.isGitHubFolder = self.isGitHubFolder
        folder.isDefault = self.isDefault
        folder.sortOrder = self.sortOrder
        folder.createdAt = self.createdAt
    }

    public func toModel() -> ProjectFolder {
        ProjectFolder(
            id: self.id,
            name: self.name,
            iconName: self.iconName,
            colorHex: self.colorHex,
            isGitHubFolder: self.isGitHubFolder,
            isDefault: self.isDefault,
            sortOrder: self.sortOrder,
            createdAt: self.createdAt
        )
    }
}

public struct ProjectRepoDTO: Codable, Identifiable {
    public var id: UUID
    public var name: String
    public var fullName: String
    public var repoDescription: String?
    public var owner: String
    public var defaultBranch: String
    public var isLocal: Bool
    public var folderId: UUID?
    public var isLinked: Bool
    public var openIssuesCount: Int = 0
    public var createdAt: Date
    public var updatedAt: Date

    public init(from repo: ProjectRepo) {
        self.id = repo.id
        self.name = repo.name
        self.fullName = repo.fullName
        self.repoDescription = repo.repoDescription
        self.owner = repo.owner
        self.defaultBranch = repo.defaultBranch
        self.isLocal = repo.isLocal
        self.folderId = repo.folderId
        self.isLinked = repo.isLinked
        self.openIssuesCount = repo.openIssuesCount
        self.createdAt = repo.createdAt
        self.updatedAt = repo.updatedAt
    }

    public func apply(to repo: ProjectRepo) {
        repo.name = self.name
        repo.fullName = self.fullName
        repo.repoDescription = self.repoDescription
        repo.owner = self.owner
        repo.defaultBranch = self.defaultBranch
        repo.isLocal = self.isLocal
        repo.folderId = self.folderId
        repo.isLinked = self.isLinked
        repo.openIssuesCount = self.openIssuesCount
        repo.createdAt = self.createdAt
        repo.updatedAt = self.updatedAt
    }

    public func toModel() -> ProjectRepo {
        ProjectRepo(
            id: self.id,
            name: self.name,
            fullName: self.fullName,
            repoDescription: self.repoDescription,
            owner: self.owner,
            defaultBranch: self.defaultBranch,
            localFolderPath: nil,
            isLocal: self.isLocal,
            folderId: self.folderId,
            openIssuesCount: self.openIssuesCount,
            starsCount: 0,
            isLinked: self.isLinked,
            createdAt: self.createdAt,
            updatedAt: self.updatedAt
        )
    }
}

public struct UserProfileDTO: Codable {
    public var fullName: String
    public var userHandle: String
    public var userEmail: String
    public var avatarColorHex: String
    public var customAvatarDataBase64: String?

    public init(
        fullName: String,
        userHandle: String,
        userEmail: String,
        avatarColorHex: String,
        customAvatarData: Data? = nil
    ) {
        self.fullName = fullName
        self.userHandle = userHandle
        self.userEmail = userEmail
        self.avatarColorHex = avatarColorHex
        if let data = customAvatarData, !data.isEmpty {
            self.customAvatarDataBase64 = data.base64EncodedString()
        } else {
            self.customAvatarDataBase64 = nil
        }
    }
}

public struct AppSettingsDTO: Codable {
    public var appColorScheme: String
    public var appLanguage: String
    public var llmGloballyEnabled: Bool
    public var gitHubIssuesGloballyEnabled: Bool
    public var repoLLMSettings: [String: Bool]
    public var repoIssueSettings: [String: Bool]

    public init(
        appColorScheme: String = "system",
        appLanguage: String = "system",
        llmGloballyEnabled: Bool = true,
        gitHubIssuesGloballyEnabled: Bool = true,
        repoLLMSettings: [String: Bool] = [:],
        repoIssueSettings: [String: Bool] = [:]
    ) {
        self.appColorScheme = appColorScheme
        self.appLanguage = appLanguage
        self.llmGloballyEnabled = llmGloballyEnabled
        self.gitHubIssuesGloballyEnabled = gitHubIssuesGloballyEnabled
        self.repoLLMSettings = repoLLMSettings
        self.repoIssueSettings = repoIssueSettings
    }
}

public struct ProgListCloudPayload: Codable {
    public var version: Int = 2
    public var lastSyncTimestamp: Date
    public var deviceName: String
    public var tasks: [ProgTaskDTO]
    public var folders: [ProjectFolderDTO]
    public var linkedRepos: [ProjectRepoDTO]
    public var localProjects: [ProjectRepoDTO] = []
    public var linkedRepoCanonicalKeys: [String] = []
    public var deletedTaskIds: [UUID] = []
    public var deletedRepoIds: [UUID] = []
    public var deletedRepoCanonicalKeys: [String] = []
    public var deletedFolderIds: [UUID] = []
    public var deletedFolderNames: [String] = []
    public var deletedGitHubIssues: [String: [Int]] = [:]
    public var userProfile: UserProfileDTO? = nil
    public var appSettings: AppSettingsDTO? = nil

    private enum CodingKeys: String, CodingKey {
        case version, lastSyncTimestamp, deviceName, tasks, folders, linkedRepos, localProjects
        case linkedRepoCanonicalKeys, deletedTaskIds, deletedRepoIds, deletedRepoCanonicalKeys
        case deletedFolderIds, deletedFolderNames, deletedGitHubIssues
        case userProfile, appSettings
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.version = try container.decodeIfPresent(Int.self, forKey: .version) ?? 2
        self.lastSyncTimestamp = try container.decodeIfPresent(Date.self, forKey: .lastSyncTimestamp) ?? Date()
        self.deviceName = try container.decodeIfPresent(String.self, forKey: .deviceName) ?? "Unknown"
        self.tasks = try container.decodeIfPresent([ProgTaskDTO].self, forKey: .tasks) ?? []
        self.folders = try container.decodeIfPresent([ProjectFolderDTO].self, forKey: .folders) ?? []
        self.linkedRepos = try container.decodeIfPresent([ProjectRepoDTO].self, forKey: .linkedRepos) ?? []
        self.localProjects = try container.decodeIfPresent([ProjectRepoDTO].self, forKey: .localProjects) ?? []
        self.linkedRepoCanonicalKeys = try container.decodeIfPresent([String].self, forKey: .linkedRepoCanonicalKeys) ?? []
        self.deletedTaskIds = try container.decodeIfPresent([UUID].self, forKey: .deletedTaskIds) ?? []
        self.deletedRepoIds = try container.decodeIfPresent([UUID].self, forKey: .deletedRepoIds) ?? []
        self.deletedRepoCanonicalKeys = try container.decodeIfPresent([String].self, forKey: .deletedRepoCanonicalKeys) ?? []
        self.deletedFolderIds = try container.decodeIfPresent([UUID].self, forKey: .deletedFolderIds) ?? []
        self.deletedFolderNames = try container.decodeIfPresent([String].self, forKey: .deletedFolderNames) ?? []
        self.deletedGitHubIssues = try container.decodeIfPresent([String: [Int]].self, forKey: .deletedGitHubIssues) ?? [:]
        self.userProfile = try container.decodeIfPresent(UserProfileDTO.self, forKey: .userProfile)
        self.appSettings = try container.decodeIfPresent(AppSettingsDTO.self, forKey: .appSettings)
    }

    public init(
        version: Int = 2,
        lastSyncTimestamp: Date = Date(),
        deviceName: String = ProgListCloudPayload.currentDeviceName(),
        tasks: [ProgTask] = [],
        folders: [ProjectFolder] = [],
        repos: [ProjectRepo] = [],
        overrideLinkedRepos: [ProjectRepoDTO]? = nil,
        overrideLinkedRepoCanonicalKeys: [String]? = nil,
        deletedTaskIds: [UUID] = [],
        deletedRepoIds: [UUID] = [],
        deletedRepoCanonicalKeys: [String] = [],
        deletedFolderIds: [UUID] = [],
        deletedFolderNames: [String] = [],
        deletedGitHubIssues: [String: [Int]]? = nil,
        userProfile: UserProfileDTO? = nil,
        appSettings: AppSettingsDTO? = nil
    ) {
        self.version = version
        self.lastSyncTimestamp = lastSyncTimestamp
        self.deviceName = deviceName
        self.tasks = tasks.map { ProgTaskDTO(from: $0) }
        self.folders = folders.map { ProjectFolderDTO(from: $0) }
        self.linkedRepos = overrideLinkedRepos ?? repos.filter { !$0.isLocal && $0.isLinked }.map { ProjectRepoDTO(from: $0) }
        self.localProjects = repos.filter { $0.isLocal }.map { ProjectRepoDTO(from: $0) }
        self.linkedRepoCanonicalKeys = overrideLinkedRepoCanonicalKeys ?? repos.filter { !$0.isLocal && $0.isLinked }.map { $0.canonicalKey }
        self.deletedTaskIds = deletedTaskIds
        self.deletedRepoIds = deletedRepoIds
        self.deletedRepoCanonicalKeys = deletedRepoCanonicalKeys
        self.deletedFolderIds = deletedFolderIds
        self.deletedFolderNames = deletedFolderNames
        self.deletedGitHubIssues = deletedGitHubIssues ?? GitHubIssueService.allDeletedIssues
        self.userProfile = userProfile
        self.appSettings = appSettings
    }

    public static func currentDeviceName() -> String {
        #if os(macOS)
        return Host.current().localizedName ?? "Mac"
        #else
        return UIDevice.current.name
        #endif
    }
}
