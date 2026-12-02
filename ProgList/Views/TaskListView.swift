//
//  TaskListView.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct TaskListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @Query(sort: \ProgTask.createdAt, order: .reverse) private var allTasks: [ProgTask]

    public enum TaskIssueFilterOption: String, CaseIterable, Identifiable {
        case all = "Όλα"
        case onlyIssues = "Όλα τα Issues"
        case openIssues = "Ανοιχτά Issues"
        case closedIssues = "Κλειστά Issues"

        public var id: String { rawValue }
    }

    public let repoFilter: String?

    @State private var searchText: String = ""
    @FocusState private var isSearchFocused: Bool
    @State private var selectedCategory: TaskCategory? = nil
    @State private var selectedStatus: TaskStatus? = nil
    @State private var selectedIssueFilter: TaskIssueFilterOption = .all
    @State private var showingAddSheet: Bool = false
    @State private var selectedTaskForDetail: ProgTask? = nil

    public init(categoryFilter: TaskCategory? = nil, repoFilter: String? = nil, initialSearchText: String = "") {
        self.repoFilter = repoFilter
        _selectedCategory = State(initialValue: categoryFilter)
        _searchText = State(initialValue: initialSearchText)
    }

    private var navTitle: String {
        if let repo = repoFilter {
            if repo == "Unassigned" {
                return "Γενικές Εργασίες"
            }
            return repo
        }
        return "Όλες οι Εργασίες"
    }

    private var filteredTasks: [ProgTask] {
        let cleanQuery = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNumQuery = cleanQuery.replacingOccurrences(of: "#", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = allTasks.filter { task in
            let matchesSearch: Bool
            if cleanQuery.isEmpty {
                matchesSearch = true
            } else {
                let matchesIssueNum: Bool
                if let issueNum = task.gitHubIssueNumber, !cleanNumQuery.isEmpty, String(issueNum) == cleanNumQuery || String(issueNum).contains(cleanNumQuery) {
                    matchesIssueNum = true
                } else {
                    matchesIssueNum = false
                }
                matchesSearch = task.title.localizedCaseInsensitiveContains(cleanQuery) ||
                    task.taskDetails.localizedCaseInsensitiveContains(cleanQuery) ||
                    (task.repoFullName?.localizedCaseInsensitiveContains(cleanQuery) ?? false) ||
                    matchesIssueNum
            }

            let matchesCategory = selectedCategory == nil || task.category == selectedCategory
            let matchesStatus = selectedStatus == nil || task.status == selectedStatus
            let matchesRepo: Bool
            if let repoFilter = repoFilter {
                if repoFilter == "Unassigned" {
                    matchesRepo = task.repoFullName == nil || task.repoFullName?.isEmpty == true
                } else {
                    let r1 = ProjectRepo.canonicalKey(fullName: task.repoFullName ?? "")
                    let r2 = ProjectRepo.canonicalKey(fullName: repoFilter)
                    if !r1.isEmpty && !r2.isEmpty && r1 == r2 {
                        matchesRepo = true
                    } else {
                        let name1 = (task.repoFullName?.split(separator: "/").last.map(String.init) ?? task.repoFullName ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                        let name2 = (repoFilter.split(separator: "/").last.map(String.init) ?? repoFilter).trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                        let hasExplicitOwner1 = (task.repoFullName ?? "").contains("/")
                        let hasExplicitOwner2 = repoFilter.contains("/")
                        if hasExplicitOwner1 && hasExplicitOwner2 {
                            matchesRepo = false
                        } else {
                            matchesRepo = !name1.isEmpty && name1 == name2
                        }
                    }
                }
            } else {
                matchesRepo = true
            }

            let matchesIssue: Bool
            switch selectedIssueFilter {
            case .all:
                matchesIssue = true
            case .onlyIssues:
                matchesIssue = task.gitHubIssueNumber != nil
            case .openIssues:
                matchesIssue = task.gitHubIssueNumber != nil && !task.status.isCompleted
            case .closedIssues:
                matchesIssue = task.gitHubIssueNumber != nil && task.status.isCompleted
            }

            return matchesSearch && matchesCategory && matchesStatus && matchesRepo && matchesIssue
        }

        return filtered.sorted { t1, t2 in
            let isT1Active = !t1.status.isCompleted
            let isT2Active = !t2.status.isCompleted

            // Active tasks at top, Completed/Cancelled tasks below
            if isT1Active != isT2Active {
                return isT1Active && !isT2Active
            }

            // Within Active tasks: inProgress first, then pending, then by createdAt DESC
            if isT1Active {
                if t1.status.sortOrder != t2.status.sortOrder {
                    return t1.status.sortOrder < t2.status.sortOrder
                }
                return t1.createdAt > t2.createdAt
            }

            // Within Completed tasks: maintain original chronological order (createdAt DESC)
            return t1.createdAt > t2.createdAt
        }
    }

    private var repoIssuesOrder: [PersistentIdentifier: Int] {
        var dict: [PersistentIdentifier: Int] = [:]
        let grouped = Dictionary(grouping: allTasks.filter { $0.gitHubIssueNumber != nil }, by: { $0.repoFullName ?? "" })
        for (_, tasks) in grouped {
            let sorted = tasks.sorted { ($0.gitHubIssueNumber ?? 0) < ($1.gitHubIssueNumber ?? 0) }
            for (i, t) in sorted.enumerated() {
                dict[t.persistentModelID] = i + 1
            }
        }
        return dict
    }

    private var hasActiveAdvancedFilters: Bool {
        selectedCategory != nil || selectedIssueFilter != .all
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Streamlined Search & Quick Filter Bar
            VStack(spacing: 8) {
                // Search Input Field
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                        .font(.system(size: 14))
                    TextField("Αναζήτηση εργασίας...", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.subheadline)
                        .focused($isSearchFocused)
                        .onSubmit {
                            isSearchFocused = false
                        }
                        .onKeyPress(.escape) {
                            if !searchText.isEmpty {
                                searchText = ""
                                return .handled
                            } else if isSearchFocused {
                                isSearchFocused = false
                                return .handled
                            }
                            return .ignored
                        }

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

                // Compact Quick Status Chips + Advanced Filter Menu
                HStack(spacing: 6) {
                    // Quick Status Filter Chips
                    quickStatusChip(title: "Όλα", status: nil)
                    quickStatusChip(title: "Περιμένει", status: .pending)
                    quickStatusChip(title: "Δουλεύεται", status: .inProgress)
                    quickStatusChip(title: "Ολοκληρώθηκε", status: .completed)

                    Spacer(minLength: 4)

                    // Advanced Filter Menu (Category & Issues)
                    Menu {
                        if hasActiveAdvancedFilters || selectedStatus != nil {
                            Button(role: .destructive) {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                    selectedStatus = nil
                                    selectedCategory = nil
                                    selectedIssueFilter = .all
                                }
                            } label: {
                                Label("Καθαρισμός όλων των φίλτρων", systemImage: "xmark.circle")
                            }
                            Divider()
                        }

                        Menu("Κατηγορία") {
                            Button {
                                withAnimation { selectedCategory = nil }
                            } label: {
                                HStack {
                                    Text("Όλες οι κατηγορίες")
                                    if selectedCategory == nil { Image(systemName: "checkmark") }
                                }
                            }
                            ForEach(TaskCategory.allCases) { cat in
                                Button {
                                    withAnimation { selectedCategory = (selectedCategory == cat) ? nil : cat }
                                } label: {
                                    HStack {
                                        Label(cat.displayName, systemImage: cat.iconName)
                                        if selectedCategory == cat { Image(systemName: "checkmark") }
                                    }
                                }
                            }
                        }

                        Menu("GitHub Issues") {
                            ForEach(TaskIssueFilterOption.allCases) { opt in
                                Button {
                                    withAnimation { selectedIssueFilter = opt }
                                } label: {
                                    HStack {
                                        Text(opt.rawValue)
                                        if selectedIssueFilter == opt { Image(systemName: "checkmark") }
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: hasActiveAdvancedFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                                .font(.system(size: 13))
                            if hasActiveAdvancedFilters {
                                Text("Φίλτρα")
                                    .font(.caption2)
                                    .fontWeight(.semibold)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(hasActiveAdvancedFilters ? Color.blue.opacity(0.12) : Color.secondary.opacity(0.08))
                        .foregroundColor(hasActiveAdvancedFilters ? .blue : .secondary)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .menuIndicator(.hidden)
                    .help("Φίλτρα κατηγορίας και GitHub Issues")
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 8)
            .background(Color.adaptiveBackground)

            // Main List
            if filteredTasks.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "tray")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text(searchText.isEmpty ? "Δεν βρέθηκαν εργασίες" : "Δεν βρέθηκε εργασία με αυτό τον όρο αναζήτησης")
                        .font(.headline)
                        .foregroundColor(.secondary)

                    if repoFilter == nil {
                        Button("Νέα Εργασία") {
                            showingAddSheet = true
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.vertical, 40)
            } else {
                List {
                    ForEach(Array(filteredTasks.enumerated()), id: \.element.id) { index, task in
                        TaskCardView(
                            task: task,
                            index: index + 1,
                            totalCount: filteredTasks.count,
                            issueOrder: repoIssuesOrder[task.persistentModelID],
                            onSelect: {
                                selectedTaskForDetail = task
                            }
                        )
                            .listRowInsets(EdgeInsets(top: 6, leading: 14, bottom: 6, trailing: 14))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .leading) {
                                if task.status == .pending {
                                    Button {
                                        withAnimation {
                                            task.status = .inProgress
                                            task.updatedAt = Date()
                                        }
                                        try? modelContext.save()
                                        GitHubService.shared.syncTaskStatus(task: task)
                                        SyncCoordinatorService.shared.recordLocalMutation()
                                        SyncCoordinatorService.shared.scheduleSync(context: modelContext)
                                        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                                    } label: {
                                        Label("Δουλεύεται", systemImage: "play.circle.fill")
                                    }
                                    .tint(.blue)
                                } else {
                                    Button {
                                        withAnimation {
                                            task.status = .pending
                                            task.updatedAt = Date()
                                        }
                                        try? modelContext.save()
                                        GitHubService.shared.syncTaskStatus(task: task)
                                        SyncCoordinatorService.shared.recordLocalMutation()
                                        SyncCoordinatorService.shared.scheduleSync(context: modelContext)
                                        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                                    } label: {
                                        Label("Περιμένει", systemImage: "clock.fill")
                                    }
                                    .tint(.orange)
                                }
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                     let repo = task.repoFullName
                                     let issueNum = task.gitHubIssueNumber
                                     let taskId = task.id
                                     SyncCoordinatorService.markTaskAsDeleted(taskId)
                                     withAnimation {
                                         modelContext.delete(task)
                                         try? modelContext.save()
                                         SyncCoordinatorService.shared.scheduleSync(context: modelContext)
                                         LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                                     }
                                    if let repo = repo, let issueNum = issueNum {
                                        Task {
                                            await GitHubIssueService.removeIssueForTask(repoFullName: repo, issueNumber: issueNum)
                                        }
                                    }
                                } label: {
                                    Label("Διαγραφή", systemImage: "trash")
                                }

                                Button {
                                    withAnimation {
                                        if task.status == .completed {
                                            task.status = .pending
                                        } else {
                                            task.status = .completed
                                        }
                                        task.updatedAt = Date()
                                    }
                                    try? modelContext.save()
                                    GitHubService.shared.syncTaskStatus(task: task)
                                    SyncCoordinatorService.shared.recordLocalMutation()
                                    SyncCoordinatorService.shared.scheduleSync(context: modelContext)
                                    LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                                } label: {
                                    Label(task.status == .completed ? "Επαναφορά" : "Ολοκλήρωση",
                                          systemImage: task.status == .completed ? "arrow.uturn.backward" : "checkmark.circle.fill")
                                }
                                .tint(.green)
                            }
                    }
                }
                .listStyle(.plain)
                .animation(.spring(response: 0.35, dampingFraction: 0.7), value: filteredTasks.map { "\($0.id.uuidString)-\($0.statusRaw)" })
                .refreshable {
                    await SyncCoordinatorService.shared.syncAll(context: modelContext)
                    await refreshGitHubIssuesStatus()
                }
            }
        }
        .navigationTitle(navTitle)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            if repoFilter == nil {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            TaskEditView(initialRepoFullName: repoFilter)
        }
        .sheet(item: $selectedTaskForDetail) { task in
            NavigationStack {
                TaskDetailView(task: task)
            }
        }
        .task(id: repoFilter) {
            await refreshGitHubIssuesStatus()
        }
        .task {
            await refreshGitHubIssuesStatus()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 30_000_000_000) // Poll every 30.0 seconds
                guard !Task.isCancelled else { break }
                #if os(iOS)
                if scenePhase != .active {
                    try? await Task.sleep(nanoseconds: 5_000_000_000)
                    continue
                }
                #endif
                await refreshGitHubIssuesStatus()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("FocusSearchShortcut"))) { _ in
            isSearchFocused = true
        }
        .onChange(of: repoFilter) { _, _ in
            searchText = ""
            selectedCategory = nil
            selectedStatus = nil
            selectedIssueFilter = .all
            Task {
                await refreshGitHubIssuesStatus()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                Task {
                    await refreshGitHubIssuesStatus()
                }
            }
        }
    }

    private func refreshGitHubIssuesStatus() async {
        let candidateTasks: [ProgTask]
        if let repoFilter = repoFilter {
            let r2 = ProjectRepo.canonicalKey(fullName: repoFilter)
            let name2 = (repoFilter.split(separator: "/").last.map(String.init) ?? repoFilter).trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            candidateTasks = allTasks.filter { task in
                let r1 = ProjectRepo.canonicalKey(fullName: task.repoFullName ?? "")
                if r1 == r2 { return true }
                let name1 = (task.repoFullName?.split(separator: "/").last.map(String.init) ?? task.repoFullName ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                return !name1.isEmpty && name1 == name2
            }
        } else {
            candidateTasks = allTasks
        }
        let tasksWithIssues = candidateTasks.compactMap { task -> (PersistentIdentifier, String, Int)? in
            guard let repo = task.repoFullName, !repo.isEmpty, let issueNum = task.gitHubIssueNumber else { return nil }
            return (task.persistentModelID, repo, issueNum)
        }
        guard !tasksWithIssues.isEmpty else { return }

        let results = await withTaskGroup(of: (PersistentIdentifier, IssueStatusResult).self) { group in
            for (taskId, repo, issueNum) in tasksWithIssues {
                group.addTask {
                    let status = await GitHubService.shared.checkIssueStatus(repoFullName: repo, issueNumber: issueNum)
                    return (taskId, status)
                }
            }
            var items: [(PersistentIdentifier, IssueStatusResult)] = []
            for await item in group {
                items.append(item)
            }
            return items
        }

        await MainActor.run {
            var didChange = false
            for (taskId, statusResult) in results {
                guard let task = modelContext.model(for: taskId) as? ProgTask else { continue }

                // Protect recent local user edits (within 15 seconds) from being overwritten by background GitHub polling
                if Date().timeIntervalSince(task.updatedAt) < 15.0 {
                    continue
                }

                switch statusResult {
                case .notModified, .unknown, .deletedOrNotFound:
                    // Never wipe task.gitHubIssueNumber in background polling (e.g. offline, rate-limited, private repos)
                    break
                case .exists(let isOpen, _, let stateReason):
                    if !isOpen {
                        if stateReason == "not_planned" {
                            if task.status != .cancelled {
                                withAnimation(.easeInOut(duration: 0.35)) {
                                    task.status = .cancelled
                                }
                                task.gitHubIssueState = "closed"
                                task.gitHubIssueStateReason = "not_planned"
                                didChange = true
                            }
                        } else {
                            if task.status != .completed {
                                withAnimation(.easeInOut(duration: 0.35)) {
                                    task.status = .completed
                                }
                                task.gitHubIssueState = "closed"
                                task.gitHubIssueStateReason = "completed"
                                didChange = true
                            }
                        }
                    }
                    // CRITICAL: NEVER automatically revert .completed or .cancelled tasks to .pending in background polling.
                    // Local user completion is authoritative and must never be overturned by routine background checks.
                }
            }

            if didChange {
                try? modelContext.save()
                SyncCoordinatorService.shared.recordLocalMutation()
                SyncCoordinatorService.shared.scheduleSync(context: modelContext)
                LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
            }
        }
    }

    @ViewBuilder
    private func quickStatusChip(title: String, status: TaskStatus?) -> some View {
        let isSelected = selectedStatus == status
        Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                selectedStatus = status
            }
        } label: {
            HStack(spacing: 4) {
                if let status = status {
                    Circle()
                        .fill(status.color)
                        .frame(width: 5, height: 5)
                }
                Text(title)
                    .font(.caption)
                    .fontWeight(isSelected ? .semibold : .medium)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 4.5)
            .background(isSelected ? Color.primary : Color.secondary.opacity(0.08))
            .foregroundColor(isSelected ? Color.adaptiveCardBackground : .primary)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func deleteTasks(offsets: IndexSet) {
        for index in offsets {
            let task = filteredTasks[index]
            let repo = task.repoFullName
            let issueNum = task.gitHubIssueNumber
            if let repo = repo, let issueNum = issueNum {
                GitHubIssueService.markIssueAsDeleted(repoFullName: repo, issueNumber: issueNum)
                Task {
                    await GitHubIssueService.removeIssueForTask(repoFullName: repo, issueNumber: issueNum)
                }
            }
            SyncCoordinatorService.markTaskAsDeleted(task.id)
            modelContext.delete(task)
        }
        try? modelContext.save()
        SyncCoordinatorService.shared.scheduleSync(context: modelContext)
        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
    }
}

struct FilterChip: View {
    let title: String
    var icon: String? = nil
    var color: Color = .blue
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered: Bool = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.caption)
                }
                Text(title)
                    .font(.caption)
                    .fontWeight(isSelected ? .bold : .medium)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(isSelected ? Color.primary : (isHovered ? Color.secondary.opacity(0.14) : Color.secondary.opacity(0.08)))
            .foregroundColor(isSelected ? Color.adaptiveCardBackground : .primary)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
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
