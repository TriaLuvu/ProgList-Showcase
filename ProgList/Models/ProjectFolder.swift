//
//  ProjectFolder.swift
//  ProgList
//

import SwiftUI
import SwiftData

@Model
public final class ProjectFolder {
    public var id: UUID = UUID()
    public var name: String = ""
    public var iconName: String = "folder.fill"
    public var colorHex: String = "blue"
    public var isGitHubFolder: Bool = false
    public var isDefault: Bool = false
    public var sortOrder: Int = 0
    public var createdAt: Date = Date()

    public init(
        id: UUID = UUID(),
        name: String,
        iconName: String = "folder.fill",
        colorHex: String = "blue",
        isGitHubFolder: Bool = false,
        isDefault: Bool = false,
        sortOrder: Int = 0,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.colorHex = colorHex
        self.isGitHubFolder = isGitHubFolder
        self.isDefault = isDefault
        self.sortOrder = sortOrder
        self.createdAt = createdAt
    }

    public var folderColor: Color {
        switch colorHex.lowercased() {
        case "blue", "#007aff": return .blue
        case "orange", "#ff9500": return .orange
        case "purple", "#af52de": return .purple
        case "green", "#34c759": return .green
        case "red", "#ff3b30": return .red
        case "pink", "#ff2d55": return .pink
        case "indigo", "#5856d6": return .indigo
        case "teal", "#30b0c7": return .teal
        case "mint", "#00c7be": return .mint
        case "yellow", "#ffcc00": return .yellow
        case "gray", "#8e8e93": return .gray
        default:
            if colorHex.hasPrefix("#") {
                return Color(hex: colorHex)
            }
            return .blue
        }
    }

    public static let localFolderID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
    public static let gitHubFolderID = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!

    // MARK: - Cascading Safe Deletion
    @MainActor
    public static func deleteFolder(_ folder: ProjectFolder, in context: ModelContext) {
        guard !folder.isDefault else { return } // Protect default folders

        let folderId = folder.id
        let folderName = folder.name

        // 1. Reassign projects belonging to this folder to the default local folder
        let allRepos = (try? context.fetch(FetchDescriptor<ProjectRepo>())) ?? []
        for repo in allRepos where repo.folderId == folderId {
            repo.folderId = ProjectFolder.localFolderID
            repo.updatedAt = Date()
        }

        // 2. Tombstone the folder ID and name
        SyncCoordinatorService.markFolderAsDeleted(folderId, name: folderName)

        // 3. Delete from SwiftData
        context.delete(folder)
        try? context.save()

        // 4. Record mutation, schedule sync, and broadcast to peers
        SyncCoordinatorService.shared.recordLocalMutation()
        SyncCoordinatorService.shared.scheduleSync(context: context, delaySeconds: 0.1)
        LocalPeerSyncService.shared.broadcastCurrentState(context: context)

        NotificationCenter.default.post(name: Notification.Name("ProgListFoldersUpdated"), object: nil)
    }
}

extension Color {
    init(hex: String) {
        let cleanHex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleanHex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch cleanHex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 122, 255)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
