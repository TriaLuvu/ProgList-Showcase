//
//  ProjectFoldersListView.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct ProjectFoldersListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @Query private var folders: [ProjectFolder]
    @Query private var projects: [ProjectRepo]
    @Query private var tasks: [ProgTask]

    @AppStorage("userFullName") private var fullName: String = ""
    @AppStorage("userAvatarColorHex") private var avatarColorHex: String = "blue"
    @AppStorage("userAvatarImageData") private var customAvatarData: Data = Data()

    @State private var searchText: String = ""
    @State private var showingAddFolderSheet: Bool = false
    @State private var showingFolderManagerSheet: Bool = false
    @State private var folderToEdit: ProjectFolder? = nil
    @State private var showingAddLocalProjectSheet: Bool = false
    @State private var targetFolderForNewProject: UUID? = nil
    @State private var showingSideMenu: Bool = false
    @State private var isSideMenuAtRoot: Bool = true

    @Bindable private var gitHubService = GitHubService.shared

    public init() {}

    private var defaultLocalFolder: ProjectFolder? {
        folders.first(where: { $0.isDefault })
    }

    private var sortedFoldersList: [ProjectFolder] {
        folders
            .filter { !$0.isGitHubFolder }
            .sorted {
                if $0.sortOrder != $1.sortOrder {
                    return $0.sortOrder < $1.sortOrder
                }
                return $0.createdAt < $1.createdAt
            }
    }

    private var localProjects: [ProjectRepo] {
        projects.filter { $0.isLocal && ($0.folderId == nil || $0.folderId == ProjectFolder.localFolderID) }
    }

    private var gitHubProjects: [ProjectRepo] {
        let linked = projects.filter { !$0.isLocal && $0.isLinked }
        guard (gitHubService.isAuthenticated && !gitHubService.accounts.isEmpty) || !linked.isEmpty else {
            return []
        }
        var seen = Set<String>()
        var unique: [ProjectRepo] = []
        for p in linked {
            let key = p.canonicalKey
            if !seen.contains(key) {
                seen.insert(key)
                unique.append(p)
            }
        }
        return unique
    }

    private var searchQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // Search filter for Local Projects Folder
    private var shouldShowLocalFolder: Bool {
        if searchQuery.isEmpty { return true }
        let name = defaultLocalFolder?.name ?? "Local Projects"
        if name.localizedCaseInsensitiveContains(searchQuery) { return true }
        return localProjects.contains { p in
            p.name.localizedCaseInsensitiveContains(searchQuery) ||
            p.fullName.localizedCaseInsensitiveContains(searchQuery)
        }
    }

    // Search filter for GitHub Repositories Folder
    private var shouldShowGitHubFolder: Bool {
        if searchQuery.isEmpty { return true }
        if "GitHub Repositories".localizedCaseInsensitiveContains(searchQuery) || "GitHub".localizedCaseInsensitiveContains(searchQuery) {
            return true
        }
        return gitHubProjects.contains { p in
            p.name.localizedCaseInsensitiveContains(searchQuery) ||
            p.fullName.localizedCaseInsensitiveContains(searchQuery)
        }
    }

    private func shouldShowFolder(_ folder: ProjectFolder) -> Bool {
        if searchQuery.isEmpty { return true }
        if folder.name.localizedCaseInsensitiveContains(searchQuery) { return true }
        if folder.isDefault {
            return shouldShowLocalFolder
        }
        let folderProjects = projects.filter { $0.folderId == folder.id && ($0.isLocal || $0.isLinked) }
        return folderProjects.contains { p in
            p.name.localizedCaseInsensitiveContains(searchQuery) ||
            p.fullName.localizedCaseInsensitiveContains(searchQuery)
        }
    }

    private static let relativeDateFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter
    }()

    private struct TaskAggregates {
        var pending: Int = 0
        var total: Int = 0
        var latestDate: Date = .distantPast
    }

    private var projectStatsMap: [String: TaskAggregates] {
        var map: [String: TaskAggregates] = [:]
        for task in tasks {
            guard let repo = task.repoFullName, !repo.isEmpty else { continue }
            var agg = map[repo] ?? TaskAggregates()
            agg.total += 1
            if task.status == .pending || task.status == .inProgress {
                agg.pending += 1
            }
            if task.updatedAt > agg.latestDate {
                agg.latestDate = task.updatedAt
            }
            map[repo] = agg
        }
        return map
    }

    private func latestActivityDate(for project: ProjectRepo) -> Date {
        let stats = projectStatsMap
        if let agg = stats[project.fullName], agg.latestDate != .distantPast {
            return max(project.updatedAt, agg.latestDate)
        }
        return project.updatedAt
    }

    private func taskCounts(for repos: [ProjectRepo]) -> (pending: Int, total: Int) {
        let stats = projectStatsMap
        var pending = 0
        var total = 0
        for p in repos {
            if let agg = stats[p.fullName] {
                pending += agg.pending
                total += agg.total
            }
        }
        return (pending, total)
    }

    private func taskCounts(forRepoFullName fullName: String) -> (pending: Int, total: Int) {
        let stats = projectStatsMap
        if let agg = stats[fullName] {
            return (agg.pending, agg.total)
        }
        return (0, 0)
    }

    private var sortedProjectsByRecentWork: [ProjectRepo] {
        let stats = projectStatsMap
        let filtered = projects.filter { $0.isLocal || $0.isLinked }
        let sorted = filtered.sorted { p1, p2 in
            let d1 = (stats[p1.fullName]?.latestDate ?? .distantPast)
            let act1 = d1 != .distantPast ? max(p1.updatedAt, d1) : p1.updatedAt
            let d2 = (stats[p2.fullName]?.latestDate ?? .distantPast)
            let act2 = d2 != .distantPast ? max(p2.updatedAt, d2) : p2.updatedAt
            return act1 > act2
        }

        if searchQuery.isEmpty {
            return sorted
        } else {
            return sorted.filter { p in
                p.name.localizedCaseInsensitiveContains(searchQuery) ||
                p.fullName.localizedCaseInsensitiveContains(searchQuery) ||
                (p.repoDescription?.localizedCaseInsensitiveContains(searchQuery) ?? false)
            }
        }
    }

    private func relativeTimeString(for date: Date) -> String {
        Self.relativeDateFormatter.localizedString(for: date, relativeTo: Date())
    }

    public var body: some View {
        LeftDrawerContainer(isPresented: $showingSideMenu, isAtMenuRoot: $isSideMenuAtRoot) {
            NavigationStack {
                VStack(spacing: 0) {
            // Always-Visible Search Bar (Searches BOTH Folders & Projects)
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                    .font(.system(size: 14))
                TextField("Αναζήτηση φακέλων & projects...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.subheadline)

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                            .font(.system(size: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.adaptiveCardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Color.adaptiveCardBorder, lineWidth: 1)
            )
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 6)

            List {
                // Section 1: Project Folders (GitHub Repositories is ALWAYS FIRST)
                Section(header: Text("Φάκελοι Projects").font(.headline)) {
                    // 1. GitHub Repositories Folder (FIRST!)
                    if shouldShowGitHubFolder && (gitHubService.isAuthenticated || !gitHubProjects.isEmpty) {
                        NavigationLink {
                            FolderDetailView(folder: nil, isGitHubFolder: true)
                        } label: {
                            HStack(spacing: 12) {
                                GitHubLogoShape()
                                    .fill(Color.blue)
                                    .frame(width: 18, height: 18)
                                    .frame(width: 32, height: 32)
                                    .background(Color.blue.opacity(0.12))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text("GitHub Repositories")
                                            .font(.headline)
                                        Image(systemName: "lock.fill")
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }
                                    let unlinkedCount = projects.filter { !$0.isLocal && !$0.isLinked }.count
                                    let totalGHCount = max(gitHubProjects.count + unlinkedCount, gitHubService.userRepos.count)
                                    if totalGHCount > gitHubProjects.count && gitHubProjects.count > 0 {
                                        Text("\(gitHubProjects.count)/\(totalGHCount) repos")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    } else if gitHubProjects.count > 0 {
                                        Text("\(gitHubProjects.count) repos")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    } else if totalGHCount > 0 {
                                        Text("\(totalGHCount) repos (πατήστε για επιλογή)")
                                            .font(.caption)
                                            .foregroundColor(.orange)
                                    } else {
                                        Text("0 repos")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }

                                Spacer()

                                let (gitHubPending, gitHubTotal) = taskCounts(for: gitHubProjects)
                                PendingTaskBadge(pendingCount: gitHubPending, totalCount: gitHubTotal, compact: true)
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    // 2. Local Projects & Custom Folders (Sorted by custom sortOrder)
                    ForEach(sortedFoldersList) { folder in
                        if shouldShowFolder(folder) {
                            if folder.isDefault {
                                let localFolderName = folder.name
                                let localFolderIcon = folder.iconName
                                let localFolderColor = folder.folderColor

                                NavigationLink {
                                    FolderDetailView(folder: folder, isGitHubFolder: false)
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: localFolderIcon)
                                            .font(.title3)
                                            .foregroundColor(localFolderColor)
                                            .frame(width: 32, height: 32)
                                            .background(localFolderColor.opacity(0.12))
                                            .clipShape(RoundedRectangle(cornerRadius: 8))

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(localFolderName)
                                                .font(.headline)
                                            Text("\(localProjects.count) projects")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }

                                        Spacer()

                                        let (localPending, localTotal) = taskCounts(for: localProjects)
                                        PendingTaskBadge(pendingCount: localPending, totalCount: localTotal, compact: true)
                                    }
                                    .padding(.vertical, 4)
                                }
                                .contextMenu {
                                    Button {
                                        targetFolderForNewProject = nil
                                        showingAddLocalProjectSheet = true
                                    } label: {
                                        Label("Νέο Local Project", systemImage: "plus")
                                    }

                                    Button {
                                        folderToEdit = folder
                                    } label: {
                                        Label("Επεξεργασία Εικονιδίου / Ονόματος", systemImage: "pencil")
                                    }
                                }
                            } else {
                                let folderProjects = projects.filter { $0.folderId == folder.id && ($0.isLocal || $0.isLinked) }
                                NavigationLink {
                                    FolderDetailView(folder: folder, isGitHubFolder: false)
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: folder.iconName)
                                            .font(.title3)
                                            .foregroundColor(folder.folderColor)
                                            .frame(width: 32, height: 32)
                                            .background(folder.folderColor.opacity(0.12))
                                            .clipShape(RoundedRectangle(cornerRadius: 8))

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(folder.name)
                                                .font(.headline)
                                            Text("\(folderProjects.count) projects")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }

                                        Spacer()

                                        let (folderPending, folderTotal) = taskCounts(for: folderProjects)
                                        PendingTaskBadge(pendingCount: folderPending, totalCount: folderTotal, compact: true)
                                    }
                                    .padding(.vertical, 4)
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
                            }
                        }
                    }
                }

                // Section 2: Quick Access Recent Projects Section (Top 5 Most Recent)
                let recentProjects = Array(sortedProjectsByRecentWork.prefix(5))
                if !recentProjects.isEmpty {
                    Section(header: Text("Πρόσφατα Projects (\(recentProjects.count))")) {
                        ForEach(recentProjects) { p in
                            NavigationLink {
                                ProjectTaskPanel(project: p)
                                    .id(p.fullName)
                            } label: {
                                HStack {
                                    if p.isLocal {
                                        Image(systemName: "desktopcomputer")
                                            .font(.title3)
                                            .foregroundColor(.orange)
                                            .frame(width: 32, height: 32)
                                            .background(Color.orange.opacity(0.12))
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                    } else {
                                        GitHubLogoShape()
                                            .fill(Color.blue)
                                            .frame(width: 18, height: 18)
                                            .frame(width: 32, height: 32)
                                            .background(Color.blue.opacity(0.12))
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                    }

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(p.name)
                                            .font(.headline)
                                        Text(p.isLocal ? "Local Project" : p.fullName)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }

                                    Spacer()

                                    let (pPending, pTotal) = taskCounts(forRepoFullName: p.fullName)
                                    VStack(alignment: .trailing, spacing: 4) {
                                        PendingTaskBadge(pendingCount: pPending, totalCount: pTotal, compact: true)

                                        HStack(spacing: 3) {
                                            Image(systemName: p.isLocal ? "clock" : "arrow.triangle.pull")
                                                .font(.caption2)
                                            Text(relativeTimeString(for: latestActivityDate(for: p)))
                                                .font(.caption2)
                                        }
                                        .foregroundColor(.secondary)
                                    }
                                }
                            }
                            .contextMenu {
                                if p.isLocal {
                                    Button(role: .destructive) {
                                        ProjectRepo.deleteProject(p, in: modelContext)
                                    } label: {
                                        Label("Διαγραφή Project", systemImage: "trash")
                                    }
                                }
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                if p.isLocal {
                                    Button(role: .destructive) {
                                        ProjectRepo.deleteProject(p, in: modelContext)
                                    } label: {
                                        Label("Διαγραφή", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                } else if !searchQuery.isEmpty && sortedFoldersList.filter({ shouldShowFolder($0) }).isEmpty && !shouldShowGitHubFolder {
                    VStack(spacing: 12) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary)
                        Text("Δεν βρέθηκαν φακέλοι ή projects")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                }
            }
            .refreshable {
                await gitHubService.fetchUserRepositories()
                syncGitHubRepos()
                await SyncCoordinatorService.shared.syncAll(context: modelContext)
            }
        }
        .navigationTitle("Projects")
        .toolbar {
            #if os(iOS)
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                        showingSideMenu.toggle()
                    }
                } label: {
                    UserAvatarView(
                        size: 32,
                        fullName: fullName,
                        colorHex: avatarColorHex,
                        customImageData: customAvatarData
                    )
                }
            }
            #else
            ToolbarItem(placement: .navigation) {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                        showingSideMenu.toggle()
                    }
                } label: {
                    UserAvatarView(
                        size: 32,
                        fullName: fullName,
                        colorHex: avatarColorHex,
                        customImageData: customAvatarData
                    )
                }
            }
            #endif

            ToolbarItem(placement: .primaryAction) {
                HStack(spacing: 12) {
                    Button {
                        showingFolderManagerSheet = true
                    } label: {
                        Image(systemName: "pencil")
                    }
                    .help("Διαχείριση Φακέλων")

                    Button {
                        showingAddFolderSheet = true
                    } label: {
                        Image(systemName: "folder.badge.plus")
                    }
                    .help("Νέος Φάκελος")
                }
            }
        }
        .sheet(isPresented: $showingAddFolderSheet) {
            FolderEditSheet()
        }
        .sheet(isPresented: $showingFolderManagerSheet) {
            FolderManagerSheet()
        }
        .sheet(item: $folderToEdit) { folder in
            FolderEditSheet(folderToEdit: folder)
        }
        .sheet(isPresented: $showingAddLocalProjectSheet) {
            LocalProjectEditSheet(initialFolderId: targetFolderForNewProject)
        }
        .onAppear {
            ensureDefaultLocalFolderExists()
        }
        .onChange(of: gitHubService.isAuthenticated) { _, isAuth in
            if isAuth {
                Task {
                    await gitHubService.fetchUserRepositories()
                    syncGitHubRepos()
                    await SyncCoordinatorService.shared.syncAll(context: modelContext)
                }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task {
                    await gitHubService.checkAuthStatus()
                }
            }
        }
        }
        } drawerContent: {
            SideMenuView(
                isAtRoot: $isSideMenuAtRoot,
                onClose: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                        showingSideMenu = false
                    }
                },
                onSignOut: {
                    AuthSessionManager.shared.signOutPrimary()
                    gitHubService.logout(context: modelContext)
                }
            )
        }
    }

    private func initials(from name: String) -> String {
        let parts = name.split(separator: " ")
        if parts.count >= 2 {
            let first = parts[0].prefix(1)
            let second = parts[1].prefix(1)
            return "\(first)\(second)".uppercased()
        } else if let first = parts.first?.prefix(2) {
            return String(first).uppercased()
        }
        return "TL"
    }

    private func colorFromHex(_ name: String) -> Color {
        switch name {
        case "purple": return .purple
        case "cyan": return .cyan
        case "orange": return .orange
        case "green": return .green
        case "pink": return .pink
        default: return .blue
        }
    }

    private func ensureDefaultLocalFolderExists() {
        if !folders.contains(where: { $0.isDefault }) {
            let defaultFolder = ProjectFolder(
                id: ProjectFolder.localFolderID,
                name: "Local Projects",
                iconName: "desktopcomputer",
                colorHex: "orange",
                isGitHubFolder: false,
                isDefault: true,
                sortOrder: 0
            )
            modelContext.insert(defaultFolder)
        }
    }

    private func syncGitHubRepos() {
        gitHubService.syncReposToSwiftData(context: modelContext, existingProjects: projects)
        ProjectRepo.cleanupDuplicates(in: modelContext, projects: projects)
    }
}
