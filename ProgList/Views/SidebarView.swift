//
//  SidebarView.swift
//  ProgList
//

import SwiftUI
import SwiftData

public enum SidebarSelection: Hashable {
    case localFolder
    case gitHubFolder
    case customFolder(ProjectFolder)
    case project(ProjectRepo)
    case gitHubProjectsPanel
    case gitHubRepos
    case gitHubSettings
    case appearance
    case account
    case info
    case settings
}

public struct SidebarView: View {
    @Environment(\.modelContext) private var modelContext
    @Binding var selection: SidebarSelection?

    @Query private var folders: [ProjectFolder]
    @Query private var projects: [ProjectRepo]
    @Query private var tasks: [ProgTask]

    @AppStorage("userFullName") private var fullName: String = ""
    @AppStorage("userHandle") private var userHandle: String = ""
    @AppStorage("userAvatarColorHex") private var avatarColorHex: String = "blue"
    @AppStorage("userAvatarImageData") private var customAvatarData: Data = Data()

    @State private var showingAddFolderSheet: Bool = false
    @State private var folderToEdit: ProjectFolder? = nil
    @State private var showingAddLocalProjectSheet: Bool = false
    @State private var targetFolderForNewProject: UUID? = nil

    @State private var isGitHubExpanded: Bool = true
    @State private var isLocalExpanded: Bool = true
    @State private var customFolderExpanded: [UUID: Bool] = [:]
    @State private var lastNonNilSelection: SidebarSelection = .localFolder
    @State private var folderClickTask: Task<Void, Never>? = nil
    @State private var lastClickedFolderKey: String? = nil

    @Bindable private var gitHubService = GitHubService.shared

    private func handleFolderClick(
        key: String,
        onSingleClick: @escaping () -> Void,
        onDoubleClick: @escaping () -> Void
    ) {
        if let task = folderClickTask, !task.isCancelled, lastClickedFolderKey == key {
            task.cancel()
            folderClickTask = nil
            lastClickedFolderKey = nil
            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                onDoubleClick()
            }
        } else {
            folderClickTask?.cancel()
            lastClickedFolderKey = key
            folderClickTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 180_000_000)
                if !Task.isCancelled {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                        onSingleClick()
                    }
                }
                folderClickTask = nil
                lastClickedFolderKey = nil
            }
        }
    }

    public init(selection: Binding<SidebarSelection?>) {
        self._selection = selection
    }

    private var defaultLocalFolder: ProjectFolder? {
        folders.first(where: { $0.isDefault })
    }

    private var userCustomFolders: [ProjectFolder] {
        folders
            .filter { !$0.isGitHubFolder && !$0.isDefault }
            .sorted {
                if $0.sortOrder != $1.sortOrder {
                    return $0.sortOrder < $1.sortOrder
                }
                return $0.createdAt < $1.createdAt
            }
    }

    private func latestActivityDate(for project: ProjectRepo) -> Date {
        let projectTasks = tasks.filter { $0.repoFullName == project.fullName }
        let latestTaskDate = projectTasks.map { $0.updatedAt }.max()
        if let taskDate = latestTaskDate {
            return max(project.updatedAt, taskDate)
        }
        return project.updatedAt
    }

    private var localProjects: [ProjectRepo] {
        projects
            .filter { $0.isLocal && ($0.folderId == nil || $0.folderId == ProjectFolder.localFolderID) }
            .sorted { latestActivityDate(for: $0) > latestActivityDate(for: $1) }
    }

    private var gitHubProjects: [ProjectRepo] {
        let linked = projects.filter { !$0.isLocal && $0.isLinked }
        guard (gitHubService.isAuthenticated && !gitHubService.accounts.isEmpty) || !linked.isEmpty else {
            return []
        }
        var seen = Set<String>()
        var unique: [ProjectRepo] = []
        let sorted = linked
            .sorted {
                if $0.lastCommitDate != $1.lastCommitDate {
                    return $0.lastCommitDate > $1.lastCommitDate
                }
                return $0.fullName.localizedCaseInsensitiveCompare($1.fullName) == .orderedAscending
            }
        for p in sorted {
            let key = p.canonicalKey
            if !seen.contains(key) {
                seen.insert(key)
                unique.append(p)
            }
        }
        return unique
    }

    private static let relativeDateFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter
    }()

    private var sortedProjectsByRecentWork: [ProjectRepo] {
        var latestTaskDateByRepo: [String: Date] = [:]
        for task in tasks {
            guard let repo = task.repoFullName, !repo.isEmpty else { continue }
            if let existing = latestTaskDateByRepo[repo] {
                if task.updatedAt > existing {
                    latestTaskDateByRepo[repo] = task.updatedAt
                }
            } else {
                latestTaskDateByRepo[repo] = task.updatedAt
            }
        }

        func projectActivityDate(_ p: ProjectRepo) -> Date {
            if let taskDate = latestTaskDateByRepo[p.fullName] {
                return max(p.updatedAt, taskDate)
            }
            return p.updatedAt
        }

        var seen = Set<String>()
        var unique: [ProjectRepo] = []
        let sorted = projects
            .filter { $0.isLocal || $0.isLinked }
            .sorted { projectActivityDate($0) > projectActivityDate($1) }
        for p in sorted {
            let key = p.isLocal ? p.id.uuidString : p.canonicalKey
            if !seen.contains(key) {
                seen.insert(key)
                unique.append(p)
            }
        }
        return unique
    }

    private func relativeTimeString(for date: Date) -> String {
        Self.relativeDateFormatter.localizedString(for: date, relativeTo: Date())
    }

    public var body: some View {
        VStack(spacing: 0) {
            #if os(macOS)
            Color.clear
                .frame(height: 44)
            #endif

            List(selection: $selection) {
                // Profile Summary Header
                Section {
                    Button {
                        selection = .account
                    } label: {
                        HStack(spacing: 10) {
                            UserAvatarView(
                                size: 34,
                                fullName: fullName,
                                colorHex: avatarColorHex,
                                customImageData: customAvatarData
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(fullName.isEmpty ? "ProgList" : fullName)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.primary)
                                    .lineLimit(1)
                                if !userHandle.isEmpty {
                                    Text("@\(userHandle)")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                } else {
                                    Text("Developer")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundColor(.secondary.opacity(0.6))
                        }
                        .padding(.vertical, 3)
                        #if os(macOS)
                        .padding(.top, 4)
                        #endif
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

            // Section 1: Projects & Folders
            Section(header: HStack {
                Text("Φάκελοι Projects")
                Spacer()
                Menu {
                    Button {
                        targetFolderForNewProject = nil
                        showingAddLocalProjectSheet = true
                    } label: {
                        Label("Νέο Local Project", systemImage: "plus")
                    }

                    Button {
                        showingAddFolderSheet = true
                    } label: {
                        Label("Νέος Φάκελος", systemImage: "folder.badge.plus")
                    }
                } label: {
                    Image(systemName: "plus.circle")
                        .font(.caption)
                }
                .buttonStyle(.plain)
            }) {
                // 1. GitHub Folder (Expandable)
                if gitHubService.isAuthenticated || !gitHubProjects.isEmpty {
                    let isGitHubSelected = selection == .gitHubFolder

                    HStack(spacing: 6) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(isGitHubSelected ? .white.opacity(0.8) : .secondary.opacity(0.8))
                            .rotationEffect(.degrees(isGitHubExpanded ? 90 : 0))
                            .animation(.spring(response: 0.32, dampingFraction: 0.82), value: isGitHubExpanded)
                            .frame(width: 14, height: 14)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                                    isGitHubExpanded.toggle()
                                }
                            }

                        GitHubLogoShape()
                            .fill(isGitHubSelected ? Color.white : Color.blue)
                            .frame(width: 14, height: 14)

                        Text("GitHub Repositories")
                            .fontWeight(.medium)
                            .foregroundColor(isGitHubSelected ? .white : .primary)

                        Spacer()

                        if gitHubService.isAuthenticated && !gitHubService.accounts.isEmpty {
                            Text("\(gitHubProjects.count)")
                                .font(.caption2)
                                .fontWeight(isGitHubSelected ? .semibold : .regular)
                                .foregroundColor(isGitHubSelected ? .white.opacity(0.85) : .secondary)
                        }
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(isGitHubSelected ? Color.accentColor : Color.clear)
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        handleFolderClick(
                            key: "github",
                            onSingleClick: {
                                isGitHubExpanded.toggle()
                            },
                            onDoubleClick: {
                                isGitHubExpanded = true
                                selection = .gitHubFolder
                                NotificationCenter.default.post(name: Notification.Name("ResetGitHubFolderView"), object: nil)
                            }
                        )
                    }
                    .contextMenu {
                        Button {
                            Task {
                                await gitHubService.fetchUserRepositories()
                                syncGitHubRepos()
                            }
                        } label: {
                            Label("Ανανέωση Repositories", systemImage: "arrow.clockwise")
                        }

                        Button {
                            selection = .gitHubRepos
                        } label: {
                            Label("Διαχείριση Repositories", systemImage: "folder.badge.gearshape")
                        }
                    }

                    if isGitHubExpanded {
                        Group {
                            if !gitHubService.isAuthenticated {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Μη συνδεδεμένος")
                                        .font(.caption)
                                        .foregroundColor(.secondary)

                                    Button {
                                        selection = .account
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: "plus.circle.fill")
                                                .font(.caption2)
                                            Text("Σύνδεση με GitHub")
                                                .font(.caption)
                                                .foregroundColor(.blue)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.leading, 24)
                                .padding(.vertical, 4)
                            } else if gitHubProjects.isEmpty {
                                let hasReposInAccount = !gitHubService.userRepos.isEmpty || projects.contains(where: { !$0.isLocal })
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(hasReposInAccount ? "Δεν έχουν επιλεγεί repos" : "Δεν βρέθηκαν repos")
                                        .font(.caption)
                                        .foregroundColor(.secondary)

                                    Button {
                                        selection = .gitHubRepos
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: "slider.horizontal.3")
                                                .font(.caption2)
                                            Text("Επιλογή Repositories")
                                                .font(.caption)
                                                .foregroundColor(.blue)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.leading, 24)
                                .padding(.vertical, 2)
                            } else {
                                let topProjects = Array(gitHubProjects.prefix(5))
                                let displayedProjects: [ProjectRepo] = {
                                    if case .project(let current) = selection, !current.isLocal && current.isLinked, !topProjects.contains(where: { $0.id == current.id }) {
                                        return topProjects + [current]
                                    }
                                    return topProjects
                                }()

                                ForEach(displayedProjects) { p in
                                    NavigationLink(value: SidebarSelection.project(p)) {
                                        HStack(spacing: 6) {
                                            GitHubLogoShape()
                                                .fill(Color.blue)
                                                .frame(width: 12, height: 12)
                                            Text(p.name)
                                                .font(.subheadline)
                                                .lineLimit(1)
                                            Spacer()
                                            let pTaskCount = tasks.filter { $0.repoFullName == p.fullName && ($0.status == .pending || $0.status == .inProgress) }.count
                                            let totalCount = tasks.filter { $0.repoFullName == p.fullName }.count
                                            PendingTaskBadge(pendingCount: pTaskCount, totalCount: totalCount, compact: true)
                                        }
                                        .padding(.leading, 16)
                                    }
                                }

                                if gitHubProjects.count > 5 {
                                    Button {
                                        selection = .gitHubFolder
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "ellipsis")
                                                .font(.system(size: 11))
                                                .foregroundColor(.secondary)
                                                .frame(width: 12, height: 12)
                                            Text("Περισσότερα (\(gitHubProjects.count))...")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .font(.system(size: 9))
                                                .foregroundColor(.secondary.opacity(0.6))
                                        }
                                        .padding(.leading, 16)
                                        .padding(.vertical, 4)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .help("Εμφάνιση όλων των repositories στα δεξιά")
                                }
                            }
                        }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }

                // 2. Default Local Folder (Expandable)
                let localFolderName = defaultLocalFolder?.name ?? "Local Projects"
                let localFolderIcon = defaultLocalFolder?.iconName ?? "desktopcomputer"
                let isLocalSelected = selection == .localFolder

                HStack(spacing: 6) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(isLocalSelected ? .white.opacity(0.8) : .secondary.opacity(0.8))
                        .rotationEffect(.degrees(isLocalExpanded ? 90 : 0))
                        .animation(.spring(response: 0.32, dampingFraction: 0.82), value: isLocalExpanded)
                        .frame(width: 14, height: 14)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                                isLocalExpanded.toggle()
                            }
                        }

                    Image(systemName: localFolderIcon)
                        .font(.system(size: 13))
                        .foregroundColor(isLocalSelected ? .white : .orange)

                    Text(localFolderName)
                        .fontWeight(.medium)
                        .foregroundColor(isLocalSelected ? .white : .primary)

                    Spacer()

                    Text("\(localProjects.count)")
                        .font(.caption2)
                        .fontWeight(isLocalSelected ? .semibold : .regular)
                        .foregroundColor(isLocalSelected ? .white.opacity(0.85) : .secondary)
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 6)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isLocalSelected ? Color.accentColor : Color.clear)
                )
                .contentShape(Rectangle())
                .onTapGesture {
                    handleFolderClick(
                        key: "local",
                        onSingleClick: {
                            isLocalExpanded.toggle()
                        },
                        onDoubleClick: {
                            isLocalExpanded = true
                            selection = .localFolder
                        }
                    )
                }
                .contextMenu {
                    Button {
                        targetFolderForNewProject = nil
                        showingAddLocalProjectSheet = true
                    } label: {
                        Label("Νέο Local Project", systemImage: "plus")
                    }

                    if let folder = defaultLocalFolder {
                        Button {
                            folderToEdit = folder
                        } label: {
                            Label("Επεξεργασία Εικονιδίου / Ονόματος", systemImage: "pencil")
                        }
                    }
                }

                if isLocalExpanded {
                    Group {
                        if localProjects.isEmpty {
                            Text("Δεν υπάρχουν local projects")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.leading, 24)
                        } else {
                            let topLocal = Array(localProjects.prefix(5))
                            let displayedLocal: [ProjectRepo] = {
                                if case .project(let current) = selection, current.isLocal, !topLocal.contains(where: { $0.id == current.id }) {
                                    return topLocal + [current]
                                }
                                return topLocal
                            }()

                            ForEach(displayedLocal) { p in
                                NavigationLink(value: SidebarSelection.project(p)) {
                                    HStack(spacing: 6) {
                                        Image(systemName: "desktopcomputer")
                                            .font(.system(size: 12))
                                            .foregroundColor(.orange)
                                        Text(p.name)
                                            .font(.subheadline)
                                            .lineLimit(1)
                                        Spacer()
                                        let pTaskCount = tasks.filter { $0.repoFullName == p.fullName && ($0.status == .pending || $0.status == .inProgress) }.count
                                        let totalCount = tasks.filter { $0.repoFullName == p.fullName }.count
                                        PendingTaskBadge(pendingCount: pTaskCount, totalCount: totalCount, compact: true)
                                    }
                                    .padding(.leading, 16)
                                }
                            }

                            if localProjects.count > 5 {
                                Button {
                                    selection = .localFolder
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "ellipsis")
                                            .font(.system(size: 11))
                                            .foregroundColor(.secondary)
                                            .frame(width: 12, height: 12)
                                        Text("Περισσότερα (\(localProjects.count))...")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 9))
                                            .foregroundColor(.secondary.opacity(0.6))
                                    }
                                    .padding(.leading, 16)
                                    .padding(.vertical, 4)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .help("Εμφάνιση όλων των local projects στα δεξιά")
                            }
                        }
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                // 3. User Custom Folders
                ForEach(userCustomFolders) { folder in
                    let folderProjects = projects
                        .filter { $0.folderId == folder.id && ($0.isLocal || $0.isLinked) }
                        .sorted { latestActivityDate(for: $0) > latestActivityDate(for: $1) }
                    let isExpanded = customFolderExpanded[folder.id] ?? true
                    let isFolderSelected: Bool = {
                        if case .customFolder(let f) = selection {
                            return f.id == folder.id
                        }
                        return false
                    }()

                    HStack(spacing: 6) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(isFolderSelected ? .white.opacity(0.8) : .secondary.opacity(0.8))
                            .rotationEffect(.degrees(isExpanded ? 90 : 0))
                            .animation(.spring(response: 0.32, dampingFraction: 0.82), value: isExpanded)
                            .frame(width: 14, height: 14)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                                    customFolderExpanded[folder.id] = !isExpanded
                                }
                            }

                        Image(systemName: folder.iconName)
                            .font(.system(size: 13))
                            .foregroundColor(isFolderSelected ? .white : folder.folderColor)

                        Text(folder.name)
                            .fontWeight(.medium)
                            .foregroundColor(isFolderSelected ? .white : .primary)

                        Spacer()

                        Text("\(folderProjects.count)")
                            .font(.caption2)
                            .fontWeight(isFolderSelected ? .semibold : .regular)
                            .foregroundColor(isFolderSelected ? .white.opacity(0.85) : .secondary)
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(isFolderSelected ? Color.accentColor : Color.clear)
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        handleFolderClick(
                            key: "folder_\(folder.id.uuidString)",
                            onSingleClick: {
                                customFolderExpanded[folder.id] = !isExpanded
                            },
                            onDoubleClick: {
                                customFolderExpanded[folder.id] = true
                                selection = .customFolder(folder)
                            }
                        )
                    }
                    .contextMenu {
                        Button {
                            targetFolderForNewProject = folder.id
                            showingAddLocalProjectSheet = true
                        } label: {
                            Label("Προσθήκη Project", systemImage: "plus")
                        }

                        Button {
                            folderToEdit = folder
                        } label: {
                            Label("Επεξεργασία Φακέλου", systemImage: "pencil")
                        }

                        Button(role: .destructive) {
                            ProjectFolder.deleteFolder(folder, in: modelContext)
                        } label: {
                            Label("Διαγραφή Φακέλου", systemImage: "trash")
                        }
                    }

                    if isExpanded {
                        Group {
                            if folderProjects.isEmpty {
                                Text("Κενός φάκελος")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .padding(.leading, 24)
                            } else {
                                let topFolder = Array(folderProjects.prefix(5))
                                let displayedFolder: [ProjectRepo] = {
                                    if case .project(let current) = selection, current.folderId == folder.id, !topFolder.contains(where: { $0.id == current.id }) {
                                        return topFolder + [current]
                                    }
                                    return topFolder
                                }()

                                ForEach(displayedFolder) { p in
                                    NavigationLink(value: SidebarSelection.project(p)) {
                                        HStack(spacing: 6) {
                                            Image(systemName: p.isLocal ? "desktopcomputer" : "square.stack.3d.up.fill")
                                                .font(.system(size: 12))
                                                .foregroundColor(folder.folderColor)
                                            Text(p.name)
                                                .font(.subheadline)
                                                .lineLimit(1)
                                            Spacer()
                                            let pTaskCount = tasks.filter { $0.repoFullName == p.fullName && ($0.status == .pending || $0.status == .inProgress) }.count
                                            let totalCount = tasks.filter { $0.repoFullName == p.fullName }.count
                                            PendingTaskBadge(pendingCount: pTaskCount, totalCount: totalCount, compact: true)
                                        }
                                        .padding(.leading, 16)
                                    }
                                }

                                if folderProjects.count > 5 {
                                    Button {
                                        selection = .customFolder(folder)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "ellipsis")
                                                .font(.system(size: 11))
                                                .foregroundColor(.secondary)
                                                .frame(width: 12, height: 12)
                                            Text("Περισσότερα (\(folderProjects.count))...")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .font(.system(size: 9))
                                                .foregroundColor(.secondary.opacity(0.6))
                                        }
                                        .padding(.leading, 16)
                                        .padding(.vertical, 4)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .help("Εμφάνιση όλων των projects του φακέλου στα δεξιά")
                                }
                            }
                        }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
            }

            // Section 2: Recent Projects (Πρόσφατα Projects - Top 5)
            let recentProjects = Array(sortedProjectsByRecentWork.prefix(5))
            if !recentProjects.isEmpty {
                Section(header: Text("Πρόσφατα Projects (\(recentProjects.count))")) {
                    ForEach(recentProjects) { p in
                        NavigationLink(value: SidebarSelection.project(p)) {
                            HStack(spacing: 8) {
                                if p.isLocal {
                                    Image(systemName: "desktopcomputer")
                                        .font(.system(size: 12))
                                        .foregroundColor(.orange)
                                } else {
                                    GitHubLogoShape()
                                        .fill(Color.blue)
                                        .frame(width: 13, height: 13)
                                }

                                VStack(alignment: .leading, spacing: 1) {
                                    Text(p.name)
                                        .font(.subheadline)
                                        .lineLimit(1)
                                    Text(relativeTimeString(for: latestActivityDate(for: p)))
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                let pTaskCount = tasks.filter { $0.repoFullName == p.fullName && $0.status != .completed && $0.status != .cancelled }.count
                                if pTaskCount > 0 {
                                    Text("\(pTaskCount)")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
            }

            // Section 3: Tools & Services (Εργαλεία & Υπηρεσίες)
            Section(header: Text("Εργαλεία & Υπηρεσίες")) {
                if gitHubService.isAuthenticated || !gitHubProjects.isEmpty {
                    NavigationLink(value: SidebarSelection.gitHubProjectsPanel) {
                        HStack(spacing: 8) {
                            GitHubLogoShape()
                                .fill(Color.primary)
                                .frame(width: 14, height: 14)
                            Text("GitHub Projects Panel")
                        }
                    }
                }

                NavigationLink(value: SidebarSelection.appearance) {
                    Label("Εμφάνιση & Θέματα", systemImage: "paintbrush.fill")
                }

                NavigationLink(value: SidebarSelection.info) {
                    Label("Πληροφορίες", systemImage: "info.circle.fill")
                }
            }
        }
        .listStyle(.sidebar)
    }
        .navigationTitle("ProgList")
        .sheet(isPresented: $showingAddFolderSheet) {
            FolderEditSheet()
        }
        .sheet(item: $folderToEdit) { folder in
            FolderEditSheet(folderToEdit: folder)
        }
        .sheet(isPresented: $showingAddLocalProjectSheet) {
            LocalProjectEditSheet(initialFolderId: targetFolderForNewProject)
        }
        .onAppear {
            ensureDefaultLocalFolderExists()
            ProjectRepo.cleanupDuplicates(in: modelContext, projects: projects)
            Task {
                await gitHubService.checkAuthStatus()
                syncGitHubRepos()
            }
        }
        .onChange(of: gitHubService.isAuthenticated) { _, isAuth in
            if isAuth {
                Task {
                    await gitHubService.fetchUserRepositories()
                    syncGitHubRepos()
                }
            }
        }
        .onChange(of: selection) { _, newSelection in
            guard let newSelection = newSelection else {
                selection = lastNonNilSelection
                return
            }
            lastNonNilSelection = newSelection
            switch newSelection {
            case .gitHubFolder:
                if !isGitHubExpanded {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isGitHubExpanded = true
                    }
                }
            case .localFolder:
                if !isLocalExpanded {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isLocalExpanded = true
                    }
                }
            case .customFolder(let folder):
                if customFolderExpanded[folder.id] == false {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        customFolderExpanded[folder.id] = true
                    }
                }
            case .project(let project):
                expandFolderContaining(project: project)
            default:
                break
            }
        }
    }

    private func expandFolderContaining(project: ProjectRepo) {
        if !project.isLocal && project.isLinked {
            if !isGitHubExpanded {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isGitHubExpanded = true
                }
            }
        } else if project.isLocal && (project.folderId == nil || project.folderId == ProjectFolder.localFolderID) {
            if !isLocalExpanded {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isLocalExpanded = true
                }
            }
        } else if let folderId = project.folderId {
            if customFolderExpanded[folderId] == false {
                withAnimation(.easeInOut(duration: 0.2)) {
                    customFolderExpanded[folderId] = true
                }
            }
        }
    }

    private func ensureDefaultLocalFolderExists() {
        if !folders.contains(where: { $0.isDefault }) {
            let defaultFolder = ProjectFolder(
                id: ProjectFolder.localFolderID,
                name: "Local Projects",
                iconName: "desktopcomputer",
                isGitHubFolder: false,
                isDefault: true
            )
            modelContext.insert(defaultFolder)
        }
    }

    private func syncGitHubRepos() {
        gitHubService.syncReposToSwiftData(context: modelContext, existingProjects: projects)
        ProjectRepo.cleanupDuplicates(in: modelContext, projects: projects)
    }
}
