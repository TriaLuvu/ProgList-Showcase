//
//  FolderDetailView.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct FolderDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    let folder: ProjectFolder?
    let isGitHubFolder: Bool

    @Query private var projects: [ProjectRepo]
    @Query private var tasks: [ProgTask]
    @Query private var customFolders: [ProjectFolder]

    @State private var searchText: String = ""
    @State private var showingAddLocalProjectSheet: Bool = false
    @State private var showingEditFolderSheet: Bool = false
    @State private var selectedAccountFilter: String? = nil
    @AppStorage("secondaryGitHubAccount") private var secondaryAccount: String = ""
    @State private var showAddAccountAlert: Bool = false
    @State private var newAccountInput: String = ""
    @State private var showingGitHubHubSheet: Bool = false
    @State private var showingReposManagerSheet: Bool = false
    @State private var selectedSortOption: ProjectSortOption = .mostPendingTasks
    @State private var selectedFilterOption: ProjectFilterOption = .all

    private var gitHubService = GitHubService.shared
    var onSelectProject: ((ProjectRepo) -> Void)? = nil

    public init(
        folder: ProjectFolder? = nil,
        isGitHubFolder: Bool = false,
        onSelectProject: ((ProjectRepo) -> Void)? = nil
    ) {
        self.folder = folder
        self.isGitHubFolder = isGitHubFolder
        self.onSelectProject = onSelectProject
    }

    private func accountFor(project: ProjectRepo) -> String {
        let trimmedOwner = project.owner.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedOwner.isEmpty && trimmedOwner != "Local" && trimmedOwner.lowercased() != "user" {
            return trimmedOwner
        }
        if project.fullName.contains("/") {
            let parts = project.fullName.split(separator: "/")
            if let first = parts.first, !first.isEmpty && first.lowercased() != "user" {
                return String(first)
            }
        }
        if let current = gitHubService.currentUser?.login, !current.isEmpty, current.lowercased() != "user" {
            return current
        }
        return gitHubService.activeAccount?.username ?? ""
    }

    private var linkedGitHubProjects: [ProjectRepo] {
        let linked = projects.filter({ !$0.isLocal && $0.isLinked })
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

    private var allGitHubAccounts: [String] {
        var accounts = Set<String>()
        for p in linkedGitHubProjects {
            let acc = accountFor(project: p)
            if !acc.isEmpty && acc.lowercased() != "user" {
                accounts.insert(acc)
            }
        }
        if let currentLogin = gitHubService.currentUser?.login, !currentLogin.isEmpty, currentLogin.lowercased() != "user" {
            accounts.insert(currentLogin)
        }
        for repo in gitHubService.userRepos {
            let owner = repo.owner.login.trimmingCharacters(in: .whitespacesAndNewlines)
            if !owner.isEmpty && owner.lowercased() != "user" {
                accounts.insert(owner)
            }
        }
        for account in gitHubService.accounts {
            let user = account.username.trimmingCharacters(in: .whitespacesAndNewlines)
            if !user.isEmpty && user.lowercased() != "user" {
                accounts.insert(user)
            }
        }
        let trimmedSecondary = secondaryAccount.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedSecondary.isEmpty && trimmedSecondary.lowercased() != "user" {
            accounts.insert(trimmedSecondary)
        }
        return accounts.sorted()
    }

    private var folderName: String {
        if isGitHubFolder {
            return "GitHub Repositories"
        }
        return folder?.name ?? "Local Projects"
    }

    private var folderIcon: String {
        if isGitHubFolder {
            return "square.stack.3d.up.fill"
        }
        return folder?.iconName ?? "desktopcomputer"
    }

    private var folderThemeColor: Color {
        if isGitHubFolder {
            return .blue
        }
        return folder?.folderColor ?? .orange
    }

    private var folderToEditForSheet: ProjectFolder? {
        if let folder = folder {
            return folder
        }
        return customFolders.first(where: { $0.isDefault })
    }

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

    private func latestActivityDate(for project: ProjectRepo, stats: [String: TaskAggregates]? = nil) -> Date {
        let s = stats ?? projectStatsMap
        if let agg = s[project.fullName], agg.latestDate != .distantPast {
            return max(project.updatedAt, agg.latestDate)
        }
        return project.updatedAt
    }

    private var filteredProjects: [ProjectRepo] {
        let stats = projectStatsMap
        let baseList: [ProjectRepo]
        if isGitHubFolder {
            let allLinked = linkedGitHubProjects
            if let filter = selectedAccountFilter {
                baseList = allLinked.filter { accountFor(project: $0).lowercased() == filter.lowercased() }
            } else {
                baseList = allLinked
            }
        } else if let folder = folder {
            var seen = Set<String>()
            var unique: [ProjectRepo] = []
            for p in projects.filter({ $0.folderId == folder.id && ($0.isLocal || $0.isLinked) }) {
                let key = p.isLocal ? p.id.uuidString : p.canonicalKey
                if !seen.contains(key) {
                    seen.insert(key)
                    unique.append(p)
                }
            }
            baseList = unique
        } else {
            baseList = projects.filter { $0.isLocal && ($0.folderId == nil || $0.folderId == ProjectFolder.localFolderID) }
        }

        // Apply Pending Filter if active
        var resultList = baseList
        if selectedFilterOption == .onlyWithPending {
            resultList = resultList.filter { p in
                (stats[p.fullName]?.pending ?? 0) > 0 || p.openIssuesCount > 0
            }
        }

        // Apply Sorting
        let sorted = resultList.sorted { p1, p2 in
            switch selectedSortOption {
            case .mostPendingTasks:
                let pCount1 = stats[p1.fullName]?.pending ?? 0
                let pCount2 = stats[p2.fullName]?.pending ?? 0
                let count1 = pCount1 > 0 ? pCount1 : p1.openIssuesCount
                let count2 = pCount2 > 0 ? pCount2 : p2.openIssuesCount
                if count1 != count2 {
                    return count1 > count2
                }
                return latestActivityDate(for: p1, stats: stats) > latestActivityDate(for: p2, stats: stats)

            case .mostRecentCommit:
                return latestActivityDate(for: p1, stats: stats) > latestActivityDate(for: p2, stats: stats)

            case .name:
                return p1.name.localizedCaseInsensitiveCompare(p2.name) == .orderedAscending
            }
        }

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if query.isEmpty {
            return sorted
        } else {
            return sorted.filter { p in
                p.name.localizedCaseInsensitiveContains(query) ||
                p.fullName.localizedCaseInsensitiveContains(query) ||
                (p.repoDescription?.localizedCaseInsensitiveContains(query) ?? false)
            }
        }
    }

    private var reposManagerButton: some View {
        Button {
            showingReposManagerSheet = true
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "slider.horizontal.3")
                    .font(.caption2)
                Text("Επιλογή Repositories")
                    .font(.caption2)
                    .fontWeight(.medium)
            }
        }
        .buttonStyle(.bordered)
        .controlSize(horizontalSizeClass == .compact ? .small : .regular)
    }

    private var refreshReposButton: some View {
        Button {
            Task {
                await gitHubService.fetchUserRepositories()
                syncGitHubRepos()
                for p in linkedGitHubProjects {
                    await GitHubIssueService.syncIssuesForRepository(project: p, modelContext: modelContext)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "arrow.clockwise")
                    .font(.caption2)
                Text("Ανανέωση")
                    .font(.caption2)
                    .fontWeight(.medium)
            }
        }
        .buttonStyle(.bordered)
        .controlSize(horizontalSizeClass == .compact ? .small : .regular)
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                // GitHub Profile Header (if GitHub folder - compact)
                if isGitHubFolder {
                    if let user = gitHubService.currentUser {
                        HStack(spacing: 8) {
                            AsyncImage(url: URL(string: user.avatarUrl ?? "")) { image in
                                image.resizable().aspectRatio(contentMode: .fill)
                            } placeholder: {
                                Image(systemName: "person.circle.fill")
                                    .font(.system(size: 24))
                                    .foregroundColor(.gray)
                            }
                            .frame(width: 24, height: 24)
                            .clipShape(Circle())

                            Text("@\(user.login)")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)
                                .lineLimit(1)

                            Spacer(minLength: 4)

                            Text("\(linkedGitHubProjects.count) επιλεγμένα")
                                .font(.caption2)
                                .fontWeight(.medium)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.blue.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    } else if !gitHubService.isAuthenticated {
                        HStack {
                            Text("Δεν έχετε συνδεθεί στο GitHub.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            GitHubConnectButton(title: "Σύνδεση")
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.secondary.opacity(0.06))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }

                    // Account Filter Chips (when inside GitHub folder and multiple accounts exist)
                    if allGitHubAccounts.count > 1 {
                        let totalRepoCount = linkedGitHubProjects.count
                        let bothOrAllLabel: LocalizedStringKey = allGitHubAccounts.count == 2 ? "Και τα δύο" : "Όλα"

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                // "Και τα δύο" / "Όλα" Chip
                                Button {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                        selectedAccountFilter = nil
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "square.stack.3d.up.fill")
                                            .font(.system(size: 11))
                                        Text(bothOrAllLabel)
                                            .font(.caption)
                                            .fontWeight(selectedAccountFilter == nil ? .bold : .medium)

                                        Text("\(totalRepoCount)")
                                            .font(.system(size: 10, weight: .bold))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(selectedAccountFilter == nil ? Color.white.opacity(0.25) : Color.secondary.opacity(0.12))
                                            .clipShape(Capsule())
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(selectedAccountFilter == nil ? Color.blue : Color.secondary.opacity(0.08))
                                    .foregroundColor(selectedAccountFilter == nil ? .white : .primary)
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)

                                // Individual Account Chips
                                ForEach(allGitHubAccounts, id: \.self) { account in
                                    let isSelected = selectedAccountFilter?.lowercased() == account.lowercased()
                                    let accountRepoCount = linkedGitHubProjects.filter { accountFor(project: $0).lowercased() == account.lowercased() }.count

                                    Button {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                            if isSelected {
                                                selectedAccountFilter = nil
                                            } else {
                                                selectedAccountFilter = account
                                            }
                                        }
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "person.crop.circle.fill")
                                                .font(.system(size: 12))
                                                .foregroundColor(isSelected ? .white : .blue)

                                            Text("@\(account)")
                                                .font(.caption)
                                                .fontWeight(isSelected ? .bold : .medium)

                                            Text("\(accountRepoCount)")
                                                .font(.system(size: 10, weight: .bold))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(isSelected ? Color.white.opacity(0.25) : Color.secondary.opacity(0.12))
                                                .clipShape(Capsule())
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(isSelected ? Color.blue : Color.secondary.opacity(0.08))
                                        .foregroundColor(isSelected ? .white : .primary)
                                        .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }

                                // Add Account Button
                                Button {
                                    newAccountInput = ""
                                    showAddAccountAlert = true
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "plus")
                                            .font(.caption2)
                                            .fontWeight(.bold)
                                        Text("Account")
                                            .font(.caption2)
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 6)
                                    .background(Color.secondary.opacity(0.08))
                                    .foregroundColor(.secondary)
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                                .help("Προσθήκη άλλου GitHub account")
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                // Compact Unified Search & Filter Bar
                HStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                            .font(.system(size: 13))
                        TextField("Αναζήτηση project...", text: $searchText)
                            .textFieldStyle(.plain)
                            .font(.subheadline)

                        if !searchText.isEmpty {
                            Button {
                                searchText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                                    .font(.system(size: 13))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(Color.adaptiveCardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color.adaptiveCardBorder, lineWidth: 1)
                    )

                    // Sort Option Menu
                    Menu {
                        ForEach(ProjectSortOption.allCases) { opt in
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                    selectedSortOption = opt
                                }
                            } label: {
                                HStack {
                                    Label(opt.displayName, systemImage: opt.iconName)
                                    if selectedSortOption == opt {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: selectedSortOption.iconName)
                                .font(.caption)
                            Text(selectedSortOption.displayName)
                                .font(.caption)
                                .fontWeight(.medium)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 8)
                        .background(Color.adaptiveCardBackground)
                        .foregroundColor(.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(Color.adaptiveCardBorder, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .menuIndicator(.hidden)

                    // Quick Toggle: Only Projects With Pending Tasks
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                            selectedFilterOption = (selectedFilterOption == .onlyWithPending) ? .all : .onlyWithPending
                        }
                    } label: {
                        Image(systemName: selectedFilterOption == .onlyWithPending ? "exclamationmark.triangle.fill" : "line.3.horizontal.decrease.circle")
                            .font(.system(size: 14))
                            .foregroundColor(selectedFilterOption == .onlyWithPending ? .orange : .secondary)
                            .frame(width: 34, height: 34)
                            .background(selectedFilterOption == .onlyWithPending ? Color.orange.opacity(0.15) : Color.adaptiveCardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(selectedFilterOption == .onlyWithPending ? Color.orange.opacity(0.3) : Color.adaptiveCardBorder, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .help(selectedFilterOption == .onlyWithPending ? "Εμφάνιση όλων" : "Μόνο με εκκρεμότητες")
                }

                // Projects List / Grid
                VStack(alignment: .leading, spacing: 10) {
                    if filteredProjects.isEmpty {
                        if isGitHubFolder {
                            let unlinkedCount = projects.filter { !$0.isLocal && !$0.isLinked }.count
                            let totalReposCount = max(unlinkedCount, gitHubService.userRepos.count)
                            VStack(spacing: 16) {
                                Image(systemName: "square.stack.3d.up.fill")
                                    .font(.system(size: 44))
                                    .foregroundColor(.blue.opacity(0.8))

                                if totalReposCount > 0 {
                                    Text("Βρέθηκαν \(totalReposCount) Repositories στο GitHub")
                                        .font(.headline)
                                    Text("Επιλέξτε ποια repositories θέλετε να εμφανίζονται στα ενεργά projects σας.")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                        .multilineTextAlignment(.center)
                                        .padding(.horizontal, 24)

                                    HStack(spacing: 12) {
                                        Button {
                                            gitHubService.syncReposToSwiftData(context: modelContext, existingProjects: projects)
                                            let allGHProjects = (try? modelContext.fetch(FetchDescriptor<ProjectRepo>()))?.filter { !$0.isLocal } ?? []
                                            for p in allGHProjects {
                                                p.isLinked = true
                                                p.updatedAt = Date()
                                            }
                                            try? modelContext.save()
                                            NotificationCenter.default.post(name: Notification.Name("GitHubReposUpdated"), object: nil)
                                            Task {
                                                await SyncCoordinatorService.shared.syncAll(context: modelContext)
                                                for p in allGHProjects {
                                                    await GitHubIssueService.syncIssuesForRepository(project: p, modelContext: modelContext)
                                                }
                                            }
                                        } label: {
                                            Label("Επιλογή Όλων", systemImage: "checkmark.circle.fill")
                                                .fontWeight(.semibold)
                                        }
                                        .buttonStyle(.borderedProminent)

                                        Button {
                                            showingReposManagerSheet = true
                                        } label: {
                                            Label("Διαχείριση Repositories", systemImage: "folder.badge.gearshape")
                                        }
                                        .buttonStyle(.bordered)
                                    }
                                } else {
                                    Text(gitHubService.isLoading ? "Φόρτωση repositories από το GitHub..." : "Δεν βρέθηκαν repositories στο GitHub.")
                                        .font(.headline)

                                    if gitHubService.isLoading {
                                        ProgressView()
                                            .controlSize(.regular)
                                    } else {
                                        Text("Πατήστε παρακάτω για να ανανεώσετε τα repositories ή να ανοίξετε τη διαχείριση.")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                            .multilineTextAlignment(.center)

                                        HStack(spacing: 12) {
                                            Button {
                                                Task {
                                                    await gitHubService.fetchUserRepositories()
                                                    await MainActor.run {
                                                        gitHubService.syncReposToSwiftData(context: modelContext, existingProjects: projects)
                                                        ProjectRepo.cleanupDuplicates(in: modelContext, projects: projects)
                                                        NotificationCenter.default.post(name: Notification.Name("GitHubReposUpdated"), object: nil)
                                                    }
                                                }
                                            } label: {
                                                Label("Ανανέωση Repositories", systemImage: "arrow.clockwise")
                                                    .fontWeight(.semibold)
                                            }
                                            .buttonStyle(.borderedProminent)

                                            Button {
                                                showingReposManagerSheet = true
                                            } label: {
                                                Label("Διαχείριση / Προσθήκη", systemImage: "plus.circle")
                                            }
                                            .buttonStyle(.bordered)
                                        }
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 36)
                        } else {
                            VStack(spacing: 12) {
                                Image(systemName: "folder.badge.plus")
                                    .font(.system(size: 40))
                                    .foregroundColor(.secondary)
                                Text(searchText.isEmpty ? "Δεν υπάρχουν projects σε αυτόν τον φάκελο." : "Δεν βρέθηκε project με αυτό το όνομα.")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                        }
                    } else {
                        #if os(macOS)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 320, maximum: 520), spacing: 14)], spacing: 14) {
                            ForEach(filteredProjects) { project in
                                projectCardButton(project)
                            }
                        }
                        #else
                        LazyVStack(spacing: 12) {
                            ForEach(filteredProjects) { project in
                                projectCardButton(project)
                            }
                        }
                        #endif
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 20)
        }
        .navigationTitle(folderName)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            if !isGitHubFolder {
                ToolbarItem(placement: .primaryAction) {
                    HStack(spacing: 14) {
                        Button {
                            showingEditFolderSheet = true
                        } label: {
                            Image(systemName: "pencil")
                        }

                        Button {
                            showingAddLocalProjectSheet = true
                        } label: {
                            Image(systemName: "folder.badge.plus")
                        }
                    }
                }
            } else {
                ToolbarItem(placement: .primaryAction) {
                    HStack(spacing: 12) {
                        Button {
                            showingReposManagerSheet = true
                        } label: {
                            Image(systemName: "folder.badge.gearshape")
                        }
                        .help("Διαχείριση Repositories")

                        Menu {
                            Button {
                                Task {
                                    await gitHubService.fetchUserRepositories()
                                    await MainActor.run {
                                        syncGitHubRepos()
                                    }
                                }
                            } label: {
                                Label("Ανανέωση Repositories", systemImage: "arrow.clockwise")
                            }

                            Button {
                                showingGitHubHubSheet = true
                            } label: {
                                Label("Ρυθμίσεις & AI Export", systemImage: "gearshape")
                            }

                            Divider()

                            Button(role: .destructive) {
                                Task {
                                    await MainActor.run {
                                        gitHubService.purgeGitHubRepos(context: modelContext)
                                    }
                                    await gitHubService.fetchUserRepositories()
                                    await MainActor.run {
                                        syncGitHubRepos()
                                    }
                                }
                            } label: {
                                Label("Καθαρισμός Cache & Επανασυγχρονισμός", systemImage: "arrow.triangle.2.circlepath")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                        .menuStyle(.borderlessButton)
                        .menuIndicator(.hidden)
                        .help("Επιλογές GitHub")
                    }
                }
            }
        }
        .onAppear {
            ProjectRepo.cleanupDuplicates(in: modelContext, projects: projects)
            if isGitHubFolder && gitHubService.isAuthenticated {
                Task {
                    if !gitHubService.isWebSessionOnly {
                        await gitHubService.fetchAuthenticatedUser()
                    }
                    await gitHubService.fetchUserRepositories()
                    syncGitHubRepos()
                    for p in linkedGitHubProjects {
                        await GitHubIssueService.syncIssuesForRepository(project: p, modelContext: modelContext)
                    }
                }
            }
        }
        .refreshable {
            await SyncCoordinatorService.shared.syncAll(context: modelContext)
            if isGitHubFolder && gitHubService.isAuthenticated {
                if !gitHubService.isWebSessionOnly {
                    await gitHubService.fetchAuthenticatedUser()
                }
                await gitHubService.fetchUserRepositories()
                syncGitHubRepos()
                for p in linkedGitHubProjects {
                    await GitHubIssueService.syncIssuesForRepository(project: p, modelContext: modelContext)
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("ResetGitHubFolderView"))) { _ in
            if isGitHubFolder {
                withAnimation {
                    searchText = ""
                    selectedAccountFilter = nil
                }
            }
        }
        .sheet(isPresented: $showingReposManagerSheet) {
            NavigationStack {
                GitHubRepositoriesView(accountOwner: nil, isModalSheet: true)
            }
            #if os(macOS)
            .frame(minWidth: 620, minHeight: 520)
            #endif
        }
        .sheet(isPresented: $showingGitHubHubSheet) {
            NavigationStack {
                GitHubView()
                    .navigationDestination(for: SideMenuRoute.self) { route in
                        SideMenuView.destinationView(for: route)
                    }
            }
            #if os(macOS)
            .frame(minWidth: 620, minHeight: 520)
            #endif
        }
        .sheet(isPresented: $showingAddLocalProjectSheet) {
            LocalProjectEditSheet(initialFolderId: folder?.id)
        }
        .sheet(isPresented: $showingEditFolderSheet) {
            FolderEditSheet(folderToEdit: folderToEditForSheet)
        }
        .alert("Προσθήκη GitHub Account", isPresented: $showAddAccountAlert) {
            TextField("π.χ. username ή organization", text: $newAccountInput)
            Button("Προσθήκη") {
                let clean = newAccountInput.trimmingCharacters(in: .whitespacesAndNewlines)
                if !clean.isEmpty {
                    secondaryAccount = clean
                    withAnimation {
                        selectedAccountFilter = clean
                    }
                }
            }
            Button("Ακύρωση", role: .cancel) {
                newAccountInput = ""
            }
        } message: {
            Text("Εισάγετε το όνομα του δεύτερου GitHub account ή organization για να φιλτράρετε τα αντίστοιχα repositories.")
        }
    }

    private func syncGitHubRepos() {
        gitHubService.syncReposToSwiftData(context: modelContext, existingProjects: projects)
        ProjectRepo.cleanupDuplicates(in: modelContext, projects: projects)
    }

    @ViewBuilder
    private func projectCardButton(_ project: ProjectRepo, stats: [String: TaskAggregates]? = nil) -> some View {
        let s = stats ?? projectStatsMap
        let pTaskCount = s[project.fullName]?.total ?? 0
        let pPendingCount = s[project.fullName]?.pending ?? 0
        let pLatestDate = latestActivityDate(for: project, stats: s)

        if let onSelectProject = onSelectProject {
            Button {
                onSelectProject(project)
            } label: {
                ProjectCardRow(
                    project: project,
                    taskCount: pTaskCount,
                    pendingCount: pPendingCount,
                    latestDate: pLatestDate
                )
            }
            .buttonStyle(.plain)
            .contextMenu {
                projectContextMenu(for: project)
            }
        } else {
            NavigationLink {
                ProjectTaskPanel(project: project)
                    .id(project.fullName)
            } label: {
                ProjectCardRow(
                    project: project,
                    taskCount: pTaskCount,
                    pendingCount: pPendingCount,
                    latestDate: pLatestDate
                )
            }
            .buttonStyle(.plain)
            .contextMenu {
                projectContextMenu(for: project)
            }
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                if project.isLocal {
                    Button(role: .destructive) {
                        ProjectRepo.deleteProject(project, in: modelContext)
                    } label: {
                        Label("Διαγραφή", systemImage: "trash")
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func projectContextMenu(for project: ProjectRepo) -> some View {
        if let onSelectProject = onSelectProject {
            Button {
                onSelectProject(project)
            } label: {
                Label("Άνοιγμα Project", systemImage: "arrow.right.circle")
            }
        }

        #if os(macOS)
        if project.isLocal, let path = project.localFolderPath, !path.isEmpty {
            Button {
                let url = URL(fileURLWithPath: path)
                NSWorkspace.shared.open(url)
            } label: {
                Label("Άνοιγμα στο Finder", systemImage: "folder")
            }
        } else if !project.isLocal, let url = URL(string: "https://github.com/\(project.fullName)") {
            Button {
                NSWorkspace.shared.open(url)
            } label: {
                Label("Άνοιγμα στο GitHub", systemImage: "safari")
            }
        }
        #endif

        if project.isLocal {
            Button(role: .destructive) {
                ProjectRepo.deleteProject(project, in: modelContext)
            } label: {
                Label("Διαγραφή Project", systemImage: "trash")
            }
        }
    }
}

// Project Card Row component inside Folder Detail
struct ProjectCardRow: View {
    let project: ProjectRepo
    let taskCount: Int
    var pendingCount: Int = 0
    var latestDate: Date = Date()

    @State private var isHovered: Bool = false

    private static let relativeDateFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter
    }()

    private var relativeTimeStr: String {
        Self.relativeDateFormatter.localizedString(for: latestDate, relativeTo: Date())
    }

    var body: some View {
        HStack(spacing: 14) {
            if project.isLocal {
                Image(systemName: "desktopcomputer")
                    .font(.title2)
                    .foregroundColor(.orange)
                    .frame(width: 40, height: 40)
                    .background(Color.orange.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            } else {
                GitHubLogoShape()
                    .fill(Color.blue)
                    .frame(width: 20, height: 20)
                    .frame(width: 40, height: 40)
                    .background(Color.blue.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(project.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .lineLimit(1)

                    if !project.isLocal {
                        let owner = !project.owner.isEmpty && project.owner != "Local" ? project.owner : String(project.fullName.split(separator: "/").first ?? "")
                        if !owner.isEmpty {
                            Text("@\(owner)")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.blue)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.blue.opacity(0.1))
                                .clipShape(Capsule())
                        }
                    }

                    Spacer()

                    PendingTaskBadge(pendingCount: pendingCount, totalCount: taskCount)
                }

                HStack {
                    if let desc = project.repoDescription, !desc.isEmpty {
                        Text(desc)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    } else if let path = project.localFolderPath, !path.isEmpty {
                        Text(path)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    HStack(spacing: 3) {
                        Image(systemName: project.isLocal ? "clock" : "arrow.triangle.pull")
                            .font(.caption2)
                        Text(relativeTimeStr)
                            .font(.caption2)
                    }
                    .foregroundColor(.secondary)
                }
            }

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(isHovered ? .primary : .secondary.opacity(0.6))
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isHovered ? Color.adaptiveCardBackground.opacity(0.85) : Color.adaptiveCardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isHovered ? Color.accentColor.opacity(0.4) : Color.adaptiveCardBorder, lineWidth: isHovered ? 1.5 : 1)
        )
        .shadow(color: Color.black.opacity(isHovered ? 0.06 : 0.02), radius: isHovered ? 6 : 2, x: 0, y: isHovered ? 3 : 1)
        .scaleEffect(isHovered ? 1.008 : 1.0)
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
            #if os(macOS)
            if hovering {
                NSCursor.pointingHand.push()
            } else {
                NSCursor.pop()
            }
            #endif
        }
    }
}
