//
//  GitHubRepositoriesView.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct GitHubRepositoriesView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Query private var savedRepos: [ProjectRepo]
    @Query private var tasks: [ProgTask]
    @Bindable private var gitHubService = GitHubService.shared

    @State private var searchText: String = ""
    @State private var showAddRepoAlert: Bool = false
    @State private var manualRepoInput: String = ""
    @State private var selectedAccountFilter: String? = nil
    @State private var selectedSortOption: ProjectSortOption = .mostPendingTasks
    @State private var selectedFilterOption: ProjectFilterOption = .all
    
    // Instant UI state tracking for selected repo canonical keys
    @State private var selectedRepoKeys: Set<String> = []

    public let accountOwner: String?
    public let isPushed: Bool
    public let isModalSheet: Bool

    public init(accountOwner: String? = nil, isPushed: Bool = false, isModalSheet: Bool = false) {
        self.accountOwner = accountOwner
        self.isPushed = isPushed
        self.isModalSheet = isModalSheet
        self._selectedAccountFilter = State(initialValue: accountOwner)
    }

    private var savedGitHubRepos: [ProjectRepo] {
        savedRepos.filter { !$0.isLocal }
    }

    /// All unique repositories gathered from both active network cache and local SwiftData
    private var allDisplayRepos: [GitHubRepositoryDTO] {
        guard (gitHubService.isAuthenticated && !gitHubService.accounts.isEmpty) || !savedGitHubRepos.isEmpty else {
            return []
        }
        var repoDict: [String: GitHubRepositoryDTO] = [:]

        for dto in gitHubService.userRepos {
            repoDict[dto.canonicalKey] = dto
        }

        for saved in savedGitHubRepos {
            let key = saved.canonicalKey
            if repoDict[key] == nil {
                let ownerName = !saved.owner.isEmpty && saved.owner.lowercased() != "local" ? saved.owner : String(saved.fullName.split(separator: "/").first ?? "GitHub")
                let canonicalFullName = saved.fullName.contains("/") ? saved.fullName : "\(ownerName)/\(saved.name)"
                let lastDate = saved.pushedAt ?? saved.updatedAt
                let dto = GitHubRepositoryDTO(
                    id: abs(canonicalFullName.hashValue),
                    name: saved.name,
                    fullName: canonicalFullName,
                    repoDescription: saved.repoDescription,
                    stargazersCount: saved.starsCount,
                    openIssuesCount: saved.openIssuesCount,
                    defaultBranch: saved.defaultBranch.isEmpty ? "main" : saved.defaultBranch,
                    owner: GitHubUserDTO(id: 1, login: ownerName, name: ownerName, avatarUrl: nil),
                    pushedAt: nil,
                    updatedAt: nil,
                    lastCommitDate: lastDate,
                    lastActivityDate: lastDate
                )
                repoDict[key] = dto
            }
        }

        return repoDict.values.sorted {
            if $0.lastCommitDate != $1.lastCommitDate {
                return $0.lastCommitDate > $1.lastCommitDate
            }
            return $0.fullName.localizedCaseInsensitiveCompare($1.fullName) == .orderedAscending
        }
    }

    /// All accounts and organizations found among the repositories
    private var allAccountFilters: [String] {
        var accounts = Set<String>()
        for repo in allDisplayRepos {
            let parts = repo.fullName.split(separator: "/")
            if let first = parts.first, !first.isEmpty {
                accounts.insert(String(first))
            } else if !repo.owner.login.isEmpty {
                accounts.insert(repo.owner.login)
            }
        }
        for acc in gitHubService.accounts {
            if !acc.username.isEmpty && acc.username.lowercased() != "user" {
                accounts.insert(acc.username)
            }
        }
        if let currentLogin = gitHubService.currentUser?.login, !currentLogin.isEmpty, currentLogin.lowercased() != "user" {
            accounts.insert(currentLogin)
        }
        return accounts.sorted()
    }

    private struct TaskAggregates {
        var pending: Int = 0
        var total: Int = 0
    }

    private var projectStatsMap: [String: TaskAggregates] {
        var map: [String: TaskAggregates] = [:]
        for task in tasks {
            guard let repo = task.repoFullName?.lowercased(), !repo.isEmpty else { continue }
            var agg = map[repo] ?? TaskAggregates()
            agg.total += 1
            if task.status == .pending || task.status == .inProgress {
                agg.pending += 1
            }
            map[repo] = agg
        }
        return map
    }

    /// Filtered & sorted list based on selected account chip, search query, filter option, and sort option
    private var currentFiltered: [GitHubRepositoryDTO] {
        var list = allDisplayRepos
        if let filter = selectedAccountFilter, !filter.isEmpty {
            list = list.filter {
                $0.owner.login.lowercased() == filter.lowercased() ||
                $0.fullName.lowercased().hasPrefix("\(filter.lowercased())/")
            }
        }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !query.isEmpty {
            list = list.filter {
                $0.fullName.localizedCaseInsensitiveContains(query) ||
                ($0.repoDescription?.localizedCaseInsensitiveContains(query) ?? false)
            }
        }
        let stats = projectStatsMap
        if selectedFilterOption == .onlyWithPending {
            list = list.filter { dto in
                let pendingCount = stats[dto.fullName.lowercased()]?.pending ?? 0
                return pendingCount > 0 || dto.openIssuesCount > 0
            }
        }
        list.sort { dto1, dto2 in
            let pCount1 = stats[dto1.fullName.lowercased()]?.pending ?? 0
            let pCount2 = stats[dto2.fullName.lowercased()]?.pending ?? 0

            switch selectedSortOption {
            case .mostPendingTasks:
                let count1 = pCount1 > 0 ? pCount1 : dto1.openIssuesCount
                let count2 = pCount2 > 0 ? pCount2 : dto2.openIssuesCount
                if count1 != count2 {
                    return count1 > count2
                }
                return dto1.lastCommitDate > dto2.lastCommitDate
            case .mostRecentCommit:
                return dto1.lastCommitDate > dto2.lastCommitDate
            case .name:
                return dto1.name.localizedCaseInsensitiveCompare(dto2.name) == .orderedAscending
            }
        }
        return list
    }

    public var body: some View {
        let filtered = currentFiltered
        let selectedFilteredCount = filtered.filter { selectedRepoKeys.contains($0.canonicalKey.lowercased()) || selectedRepoKeys.contains($0.fullName.lowercased()) }.count
        let areAllSelected = !filtered.isEmpty && selectedFilteredCount == filtered.count
        let areSomeSelected = selectedFilteredCount > 0 && selectedFilteredCount < filtered.count

        VStack(spacing: 0) {
            topControls(
                filtered: filtered,
                selectedFilteredCount: selectedFilteredCount,
                areAllSelected: areAllSelected,
                areSomeSelected: areSomeSelected
            )

            Divider()

            repositoriesList(filtered: filtered)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle(accountOwner.map { "Repos @\($0)" } ?? "Διαχείριση GitHub Repositories")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            if isModalSheet {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Τέλος") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .alert("Χειροκίνητη Προσθήκη Repository", isPresented: $showAddRepoAlert) {
            TextField("π.χ. username/repository-name", text: $manualRepoInput)
            Button("Προσθήκη") {
                addManualRepo(manualRepoInput)
            }
            Button("Ακύρωση", role: .cancel) {
                manualRepoInput = ""
            }
        } message: {
            Text("Εισάγετε το πλήρες όνομα του repository (owner/name) για να προστεθεί στη συλλογή σας.")
        }
        .onAppear {
            ProjectRepo.cleanupDuplicates(in: modelContext, projects: savedRepos)
            syncSelectedStateFromSwiftData()
            if gitHubService.isAuthenticated && gitHubService.userRepos.isEmpty {
                refreshRepos()
            }
        }
        .onChange(of: savedRepos) { _, _ in
            syncSelectedStateFromSwiftData()
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("GitHubReposUpdated"))) { _ in
            syncSelectedStateFromSwiftData()
        }
        .onReceive(NotificationCenter.default.publisher(for: .gitHubIssueSettingsChanged)) { _ in
            syncSelectedStateFromSwiftData()
        }
        .onReceive(NotificationCenter.default.publisher(for: .llmSettingsChanged)) { _ in
            syncSelectedStateFromSwiftData()
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private func topControls(
        filtered: [GitHubRepositoryDTO],
        selectedFilteredCount: Int,
        areAllSelected: Bool,
        areSomeSelected: Bool
    ) -> some View {
        VStack(spacing: 8) {
            searchAndActionsBar

            if allAccountFilters.count > 1 {
                accountChipsBar
            }

            // Compact Bulk & Filter Bar
            HStack(spacing: 8) {
                // Select All toggle
                Button {
                    toggleSelectAll(filtered, areAllSelected: areAllSelected)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: areAllSelected ? "checkmark.square.fill" : (areSomeSelected ? "minus.square.fill" : "square"))
                            .font(.system(size: 14))
                            .foregroundColor(areAllSelected || areSomeSelected ? .blue : .secondary)

                        Text(areAllSelected ? "Αποεπιλογή" : "Επιλογή Όλων")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Color.secondary.opacity(0.08))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                // Selected Count Badge
                Text("\(selectedFilteredCount)/\(filtered.count)")
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(Color.secondary.opacity(0.08))
                    .clipShape(Capsule())

                Spacer(minLength: 4)

                // Sort Menu
                sortPickerMenu

                // Filter toggle: Pending
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                        selectedFilterOption = (selectedFilterOption == .onlyWithPending) ? .all : .onlyWithPending
                    }
                } label: {
                    Image(systemName: selectedFilterOption == .onlyWithPending ? "exclamationmark.triangle.fill" : "line.3.horizontal.decrease.circle")
                        .font(.system(size: 13))
                        .foregroundColor(selectedFilterOption == .onlyWithPending ? .orange : .secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(selectedFilterOption == .onlyWithPending ? Color.orange.opacity(0.15) : Color.secondary.opacity(0.08))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .help(selectedFilterOption == .onlyWithPending ? "Εμφάνιση όλων" : "Μόνο με εκκρεμότητες")

                // Bulk Issues Menu
                Menu {
                    Button {
                        withAnimation {
                            let names = filtered.map { $0.fullName }
                            GitHubIssueService.setAllIssueCreationEnabled(true, forRepoFullNames: names)
                        }
                    } label: {
                        Label("Ενεργοποίηση Issues σε Όλα", systemImage: "checkmark.circle.fill")
                    }

                    Button {
                        withAnimation {
                            let names = filtered.map { $0.fullName }
                            GitHubIssueService.setAllIssueCreationEnabled(false, forRepoFullNames: names)
                        }
                    } label: {
                        Label("Απενεργοποίηση Issues σε Όλα", systemImage: "xmark.circle")
                    }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "exclamationmark.bubble")
                            .font(.system(size: 12))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8))
                    }
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Color.secondary.opacity(0.08))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .help("Μαζικές ρυθμίσεις αυτόματων GitHub Issues")
            }
        }
        .padding(.horizontal, horizontalSizeClass == .compact ? 12 : 16)
        #if os(macOS)
        .padding(.top, isModalSheet ? 12 : 56)
        #else
        .padding(.top, 10)
        #endif
        .padding(.bottom, 8)
        .background(Color.adaptiveBackground)
        .frame(maxWidth: .infinity)
    }

    private var sortPickerMenu: some View {
        Menu {
            ForEach(ProjectSortOption.allCases) { option in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        selectedSortOption = option
                    }
                } label: {
                    HStack {
                        Label(option.displayName, systemImage: option.iconName)
                        if selectedSortOption == option {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: selectedSortOption.iconName)
                    .font(.caption)
                    .foregroundColor(.blue)
                Text(selectedSortOption.displayName)
                    .font(.caption)
                    .fontWeight(.medium)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(Color.secondary.opacity(0.08))
            .foregroundColor(.primary)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
                .font(.system(size: 13))

            TextField("Αναζήτηση repositories...", text: $searchText)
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
        .padding(.vertical, 7)
        .background(Color.adaptiveCardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.adaptiveCardBorder, lineWidth: 1)
        )
    }

    private var actionButtons: some View {
        HStack(spacing: 6) {
            Button {
                showAddRepoAlert = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .bold))
                    Text("Προσθήκη")
                        .font(.subheadline)
                }
            }
            .buttonStyle(.bordered)
            .controlSize(horizontalSizeClass == .compact ? .small : .regular)
            .help("Χειροκίνητη προσθήκη repository (owner/repo)")

            Button {
                refreshRepos()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12))
                    Text("Ανανέωση")
                        .font(.subheadline)
                }
            }
            .buttonStyle(.bordered)
            .controlSize(horizontalSizeClass == .compact ? .small : .regular)
            .disabled(gitHubService.isLoading)
            .help("Ανανέωση repositories από το GitHub")

            Menu {
                Button(role: .destructive) {
                    purgeAndResync()
                } label: {
                    Label("Καθαρισμός Cache & Επανασυγχρονισμός", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 15))
                    .foregroundColor(.secondary)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .help("Επιλογές και ρυθμίσεις repositories")
        }
    }

    private var searchAndActionsBar: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                searchField
                    .frame(minWidth: 220)
                actionButtons
            }
            VStack(spacing: 8) {
                searchField
                    .frame(maxWidth: .infinity)
                HStack(spacing: 8) {
                    actionButtons
                    Spacer(minLength: 0)
                }
            }
        }
    }

    private var accountChipsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                let totalCount = allDisplayRepos.count
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                        selectedAccountFilter = nil
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "square.stack.3d.up.fill")
                            .font(.system(size: 10))
                        Text("Όλα")
                            .font(.caption)
                            .fontWeight(selectedAccountFilter == nil ? .bold : .medium)

                        Text("\(totalCount)")
                            .font(.system(size: 9, weight: .bold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(selectedAccountFilter == nil ? Color.white.opacity(0.25) : Color.secondary.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(selectedAccountFilter == nil ? Color.blue : Color.secondary.opacity(0.08))
                    .foregroundColor(selectedAccountFilter == nil ? .white : .primary)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                ForEach(allAccountFilters, id: \.self) { acc in
                    let isSelected = selectedAccountFilter?.lowercased() == acc.lowercased()
                    let count = allDisplayRepos.filter {
                        $0.owner.login.lowercased() == acc.lowercased() ||
                        $0.fullName.lowercased().hasPrefix("\(acc.lowercased())/")
                    }.count

                    Button {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                            if isSelected {
                                selectedAccountFilter = nil
                            } else {
                                selectedAccountFilter = acc
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.system(size: 10))
                                .foregroundColor(isSelected ? .white : .blue)
                            Text("@\(acc)")
                                .font(.caption)
                                .fontWeight(isSelected ? .bold : .medium)

                            Text("\(count)")
                                .font(.system(size: 9, weight: .bold))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(isSelected ? Color.white.opacity(0.25) : Color.secondary.opacity(0.12))
                                .clipShape(Capsule())
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(isSelected ? Color.blue : Color.secondary.opacity(0.08))
                        .foregroundColor(isSelected ? .white : .primary)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }



    @ViewBuilder
    private func repositoriesList(filtered: [GitHubRepositoryDTO]) -> some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                if gitHubService.isLoading && allDisplayRepos.isEmpty {
                    VStack(spacing: 14) {
                        ProgressView()
                            .controlSize(.regular)
                        Text("Φόρτωση repositories από το GitHub...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 50)
                } else if allDisplayRepos.isEmpty {
                    VStack(spacing: 14) {
                        Image(systemName: "folder.badge.questionmark")
                            .font(.system(size: 44))
                            .foregroundColor(.secondary)

                        Text("Δεν βρέθηκαν repositories")
                            .font(.headline)

                        Text("Βεβαιωθείτε ότι είστε συνδεδεμένος στο GitHub ή πατήστε 'Προσθήκη' για χειροκίνητη εισαγωγή.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)

                        HStack(spacing: 12) {
                            Button("Ανανέωση") { refreshRepos() }
                                .buttonStyle(.borderedProminent)

                            Button("Προσθήκη Repo") { showAddRepoAlert = true }
                                .buttonStyle(.bordered)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 50)
                } else if filtered.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 36))
                            .foregroundColor(.secondary)

                        Text("Δεν βρέθηκαν repositories")
                            .font(.headline)

                        Text("Κανένα repository δεν ταιριάζει με τα κριτήρια αναζήτησης.")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        if !searchText.isEmpty {
                            Button("Καθαρισμός αναζήτησης") {
                                searchText = ""
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                } else {
                    let stats = projectStatsMap
                    ForEach(filtered, id: \.canonicalKey) { repoDTO in
                        let repoStats = stats[repoDTO.fullName.lowercased()]
                        GitHubRepoManageRow(
                            repo: repoDTO,
                            isSelected: selectedRepoKeys.contains(repoDTO.canonicalKey.lowercased()) || selectedRepoKeys.contains(repoDTO.fullName.lowercased()),
                            pendingCount: repoStats?.pending ?? 0,
                            totalCount: repoStats?.total ?? 0,
                            onToggle: {
                                toggleSaveRepoInstant(repoDTO)
                            }
                        )
                    }
                }
            }
            .padding(.horizontal, horizontalSizeClass == .compact ? 12 : 16)
            .padding(.vertical, 12)
        }
    }

    private func syncSelectedStateFromSwiftData() {
        var linkedKeys = Set<String>()
        for repo in savedRepos where !repo.isLocal && repo.isLinked {
            linkedKeys.insert(repo.canonicalKey.lowercased())
            linkedKeys.insert(repo.fullName.lowercased())
            let simpleName = repo.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if !simpleName.isEmpty {
                linkedKeys.insert(simpleName)
            }
        }
        if selectedRepoKeys != linkedKeys {
            selectedRepoKeys = linkedKeys
        }
    }

    private func toggleSaveRepoInstant(_ repoDTO: GitHubRepositoryDTO) {
        let repoKey = repoDTO.canonicalKey
        let isCurrentlySelected = selectedRepoKeys.contains(repoKey)
        let targetState = !isCurrentlySelected

        if targetState {
            selectedRepoKeys.insert(repoKey)
        } else {
            selectedRepoKeys.remove(repoKey)
        }

        let matching = savedRepos.filter { !$0.isLocal && $0.canonicalKey.lowercased() == repoKey.lowercased() }
        let now = Date()
        if !matching.isEmpty {
            for existing in matching {
                existing.isLinked = targetState
                existing.updatedAt = now
                existing.fullName = repoDTO.fullName
                existing.owner = repoDTO.owner.login
                existing.name = repoDTO.name
            }
            if matching.count > 1 {
                for dup in matching.dropFirst() {
                    modelContext.delete(dup)
                }
            }
        } else {
            let newRepo = ProjectRepo(
                name: repoDTO.name,
                fullName: repoDTO.fullName,
                repoDescription: repoDTO.repoDescription,
                owner: repoDTO.owner.login,
                defaultBranch: repoDTO.defaultBranch,
                isLocal: false,
                openIssuesCount: repoDTO.openIssuesCount,
                starsCount: repoDTO.stargazersCount,
                isLinked: targetState,
                updatedAt: now,
                pushedAt: repoDTO.lastCommitDate
            )
            modelContext.insert(newRepo)
        }
        try? modelContext.save()

        if targetState, let primary = matching.first ?? savedRepos.first(where: { $0.fullName.lowercased() == repoDTO.fullName.lowercased() }) {
            Task {
                await GitHubIssueService.syncIssuesForRepository(project: primary, modelContext: modelContext)
            }
        }
        SyncCoordinatorService.shared.recordLocalMutation()
        SyncCoordinatorService.shared.scheduleSync(context: modelContext, delaySeconds: 0.5)
    }

    private func toggleSelectAll(_ currentFiltered: [GitHubRepositoryDTO], areAllSelected: Bool) {
        let targetState = !areAllSelected
        let now = Date()

        for repoDTO in currentFiltered {
            let key = repoDTO.canonicalKey
            if targetState {
                selectedRepoKeys.insert(key)
            } else {
                selectedRepoKeys.remove(key)
            }

            let matching = savedRepos.filter { !$0.isLocal && $0.canonicalKey.lowercased() == key.lowercased() }
            if !matching.isEmpty {
                for existing in matching {
                    existing.isLinked = targetState
                    existing.updatedAt = now
                    existing.fullName = repoDTO.fullName
                    existing.owner = repoDTO.owner.login
                    existing.name = repoDTO.name
                }
                if matching.count > 1 {
                    for dup in matching.dropFirst() {
                        modelContext.delete(dup)
                    }
                }
            } else {
                let newRepo = ProjectRepo(
                    name: repoDTO.name,
                    fullName: repoDTO.fullName,
                    repoDescription: repoDTO.repoDescription,
                    owner: repoDTO.owner.login,
                    defaultBranch: repoDTO.defaultBranch,
                    isLocal: false,
                    openIssuesCount: repoDTO.openIssuesCount,
                    starsCount: repoDTO.stargazersCount,
                    isLinked: targetState,
                    updatedAt: now,
                    pushedAt: repoDTO.lastCommitDate
                )
                modelContext.insert(newRepo)
            }
        }
        try? modelContext.save()
        if targetState {
            for repoDTO in currentFiltered {
                if let primary = savedRepos.first(where: { $0.fullName.lowercased() == repoDTO.fullName.lowercased() }) {
                    Task {
                        await GitHubIssueService.syncIssuesForRepository(project: primary, modelContext: modelContext)
                    }
                }
            }
        }
        SyncCoordinatorService.shared.recordLocalMutation()
        SyncCoordinatorService.shared.scheduleSync(context: modelContext, delaySeconds: 0.5)
    }

    private func addManualRepo(_ fullName: String) {
        let clean = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let parts = clean.split(separator: "/")
        let name = parts.count >= 2 ? String(parts[1]) : clean
        let configuredHandle = UserDefaults.standard.string(forKey: "userHandle")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let defaultHandle = !configuredHandle.isEmpty ? configuredHandle : (gitHubService.currentUser?.login ?? "")
        let owner = parts.count >= 2 ? String(parts[0]) : (gitHubService.currentUser?.login ?? defaultHandle)
        let full = parts.count >= 2 ? clean : "\(owner)/\(clean)"
        let fullKey = ProjectRepo.canonicalKey(fullName: full, owner: owner)

        selectedRepoKeys.insert(fullKey)

        let now = Date()
        let matching = savedGitHubRepos.filter { $0.canonicalKey.lowercased() == fullKey.lowercased() }
        if let existing = matching.first {
            existing.isLinked = true
            existing.updatedAt = now
            existing.fullName = full
            existing.owner = owner
            existing.name = name
            if matching.count > 1 {
                for dup in matching.dropFirst() {
                    modelContext.delete(dup)
                }
            }
        } else {
            let newRepo = ProjectRepo(
                name: name,
                fullName: full,
                repoDescription: nil,
                owner: owner,
                defaultBranch: "main",
                isLocal: false,
                openIssuesCount: 0,
                starsCount: 0,
                isLinked: true,
                createdAt: now,
                updatedAt: now,
                pushedAt: now
            )
            modelContext.insert(newRepo)
        }
        try? modelContext.save()
        SyncCoordinatorService.shared.recordLocalMutation()
        SyncCoordinatorService.shared.scheduleSync(context: modelContext, delaySeconds: 0.5)

        if !gitHubService.userRepos.contains(where: { $0.canonicalKey.lowercased() == fullKey.lowercased() }) {
            let dto = GitHubRepositoryDTO(
                id: abs(full.hashValue),
                name: name,
                fullName: full,
                repoDescription: nil,
                stargazersCount: 0,
                openIssuesCount: 0,
                defaultBranch: "main",
                owner: GitHubUserDTO(id: 1, login: owner, name: owner, avatarUrl: nil),
                pushedAt: nil,
                updatedAt: nil,
                lastCommitDate: now,
                lastActivityDate: now
            )
            gitHubService.userRepos.append(dto)
        }
        manualRepoInput = ""
    }

    private func refreshRepos() {
        Task {
            await gitHubService.fetchUserRepositories()
            await MainActor.run {
                gitHubService.syncReposToSwiftData(context: modelContext, existingProjects: savedRepos)
                ProjectRepo.cleanupDuplicates(in: modelContext, projects: savedRepos)
                syncSelectedStateFromSwiftData()
            }
        }
    }

    private func purgeAndResync() {
        Task {
            await MainActor.run {
                gitHubService.purgeGitHubRepos(context: modelContext)
                selectedRepoKeys.removeAll()
            }
            await gitHubService.fetchUserRepositories()
            await MainActor.run {
                gitHubService.syncReposToSwiftData(context: modelContext, existingProjects: savedRepos)
                ProjectRepo.cleanupDuplicates(in: modelContext, projects: savedRepos)
                syncSelectedStateFromSwiftData()
            }
        }
    }
}

// MARK: - Mac Native Repository Management Row
struct GitHubRepoManageRow: View {
    let repo: GitHubRepositoryDTO
    let isSelected: Bool
    var pendingCount: Int = 0
    var totalCount: Int = 0
    let onToggle: () -> Void

    @State private var isHovered: Bool = false
    @State private var isIssuesEnabled: Bool = true

    private static let relativeDateFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter
    }()

    private var relativeTimeStr: String {
        Self.relativeDateFormatter.localizedString(for: repo.lastCommitDate, relativeTo: Date())
    }

    var body: some View {
        HStack(spacing: 12) {
            // Main clickable area: Checkbox + Icon + Info
            Button(action: onToggle) {
                HStack(spacing: 12) {
                    // Checkbox
                    Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                        .font(.system(size: 20))
                        .foregroundColor(isSelected ? .blue : .gray.opacity(0.8))
                        .frame(width: 24, height: 24)

                    // Repo Icon
                    GitHubLogoShape()
                        .fill(isSelected ? Color.blue : Color.secondary)
                        .frame(width: 16, height: 16)
                        .frame(width: 32, height: 32)
                        .background((isSelected ? Color.blue : Color.secondary).opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                    // Metadata Column
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(repo.name)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                                .truncationMode(.tail)

                            let owner = repo.owner.login
                            if !owner.isEmpty {
                                Text("@\(owner)")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(.blue)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1.5)
                                    .background(Color.blue.opacity(0.1))
                                    .clipShape(Capsule())
                                    .layoutPriority(1)
                            }

                            Spacer(minLength: 0)
                        }

                        if let desc = repo.repoDescription, !desc.isEmpty {
                            Text(desc)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }

                        metadataDetails
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            #if os(macOS)
            if isHovered, let url = URL(string: "https://github.com/\(repo.fullName)") {
                Button {
                    NSWorkspace.shared.open(url)
                } label: {
                    Image(systemName: "safari")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help("Άνοιγμα στο GitHub")
            }
            #endif

            // Trailing: Dedicated Issue Creation Toggle Switch
            VStack(alignment: .center, spacing: 3) {
                Toggle("", isOn: Binding(
                    get: {
                        isIssuesEnabled
                    },
                    set: { newValue in
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                            isIssuesEnabled = newValue
                            GitHubIssueService.setIssueCreationEnabled(newValue, forRepo: repo.fullName)
                        }
                    }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(.blue)

                Text(isIssuesEnabled ? "Issues On" : "Issues Off")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(isIssuesEnabled ? .blue : .secondary)
            }
            .fixedSize()
            .help(isIssuesEnabled ? "Αυτόματη δημιουργία GitHub Issues: Ενεργή" : "Αυτόματη δημιουργία GitHub Issues: Ανενεργή")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isSelected ? Color.blue.opacity(isHovered ? 0.12 : 0.06) : (isHovered ? Color.secondary.opacity(0.06) : Color.adaptiveCardBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(isSelected ? Color.blue.opacity(0.3) : (isHovered ? Color.secondary.opacity(0.2) : Color.adaptiveCardBorder), lineWidth: 1)
        )
        .contextMenu {
            Button {
                let current = GitHubIssueService.isIssueCreationEnabled(forRepo: repo.fullName)
                GitHubIssueService.setIssueCreationEnabled(!current, forRepo: repo.fullName)
            } label: {
                Label(
                    GitHubIssueService.isIssueCreationEnabled(forRepo: repo.fullName) ? "Απενεργοποίηση Αυτόματων Issues" : "Ενεργοποίηση Αυτόματων Issues",
                    systemImage: "exclamationmark.bubble"
                )
            }

            Button {
                let current = LLMBridgeService.isAIExportEnabled(forRepo: repo.fullName)
                LLMBridgeService.setAIExportEnabled(!current, forRepo: repo.fullName)
            } label: {
                Label(
                    LLMBridgeService.isAIExportEnabled(forRepo: repo.fullName) ? "Απενεργοποίηση AI / LLM Export" : "Ενεργοποίηση AI / LLM Export",
                    systemImage: "cpu"
                )
            }
        }
        .onHover { hovering in
            isHovered = hovering
        }
        .onAppear {
            isIssuesEnabled = GitHubIssueService.isIssueCreationEnabled(forRepo: repo.fullName)
        }
        .onReceive(NotificationCenter.default.publisher(for: .gitHubIssueSettingsChanged)) { _ in
            isIssuesEnabled = GitHubIssueService.isIssueCreationEnabled(forRepo: repo.fullName)
        }
    }

    private var badgesGroup: some View {
        HStack(spacing: 6) {
            if totalCount > 0 {
                PendingTaskBadge(pendingCount: pendingCount, totalCount: totalCount, compact: true)
            }

            if repo.stargazersCount > 0 {
                Label("\(repo.stargazersCount)", systemImage: "star.fill")
                    .font(.caption2)
                    .foregroundColor(.orange)
                    .lineLimit(1)
            }

            if repo.openIssuesCount > 0 {
                Label("\(repo.openIssuesCount)", systemImage: "exclamationmark.circle")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Label(repo.defaultBranch, systemImage: "arrow.triangle.branch")
                .font(.caption2)
                .foregroundColor(.secondary)
                .lineLimit(1)

            if !LLMBridgeService.isAIExportEnabled(forRepo: repo.fullName) {
                HStack(spacing: 3) {
                    Image(systemName: "cpu")
                    Text("AI Off")
                }
                .font(.caption2)
                .foregroundColor(.orange)
                .lineLimit(1)
            }
        }
    }

    private var dateView: some View {
        Text("Ενημέρωση \(relativeTimeStr)")
            .font(.caption2)
            .foregroundColor(.secondary.opacity(0.8))
            .lineLimit(1)
    }

    private var metadataDetails: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                badgesGroup
                Spacer(minLength: 4)
                dateView
            }
            VStack(alignment: .leading, spacing: 4) {
                badgesGroup
                dateView
            }
        }
    }
}

#Preview {
    NavigationStack {
        GitHubRepositoriesView()
    }
}

