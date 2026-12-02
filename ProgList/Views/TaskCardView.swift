//
//  TaskCardView.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct TaskCardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var availableRepos: [ProjectRepo]

    @Bindable var task: ProgTask
    var index: Int?
    var totalCount: Int?
    var issueOrder: Int?
    var onSelect: (() -> Void)?
    var onStatusToggle: (() -> Void)?

    @State private var isHovered: Bool = false
    @State private var llmRevision: UUID = UUID()

    public init(
        task: ProgTask,
        index: Int? = nil,
        totalCount: Int? = nil,
        issueOrder: Int? = nil,
        onSelect: (() -> Void)? = nil,
        onStatusToggle: (() -> Void)? = nil
    ) {
        self.task = task
        self.index = index
        self.totalCount = totalCount
        self.issueOrder = issueOrder
        self.onSelect = onSelect
        self.onStatusToggle = onStatusToggle
    }

    private var backgroundColor: Color {
        Color.adaptiveCardBackground
    }

    @ViewBuilder
    private var statusIndicator: some View {
        let isDone = (task.status == .completed)
        let isCancelled = (task.status == .cancelled)
        let isInProgress = (task.status == .inProgress)

        ZStack {
            Color.clear
                .frame(width: 32, height: 32)

            if isDone {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.green)
            } else if isCancelled {
                Image(systemName: "slash.circle.fill")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(.gray)
            } else if isInProgress {
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.blue)
            } else {
                Circle()
                    .strokeBorder(Color.secondary.opacity(0.4), lineWidth: 1.5)
                    .background(Circle().fill(Color.primary.opacity(0.001)))
                    .frame(width: 20, height: 20)
            }
        }
        .frame(width: 32, height: 32)
        .contentShape(Rectangle())
        .contentTransition(.symbolEffect(.replace))
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // 1. Completion / Status Toggle
            Button {
                toggleCompleted()
            } label: {
                statusIndicator
            }
            .buttonStyle(.borderless)
            .accessibilityLabel((task.status == .completed || task.status == .cancelled) ? "Σήμανση ως μη ολοκληρωμένη" : "Σήμανση ως ολοκληρωμένη")

            // 2. Task Content & Meta
            VStack(alignment: .leading, spacing: 5) {
                // Title + Priority flag
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(task.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor((task.status == .completed || task.status == .cancelled) ? .secondary : .primary)
                        .strikethrough(task.status == .completed || task.status == .cancelled)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    if task.priority == .urgent {
                        HStack(spacing: 3) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .font(.system(size: 10, weight: .bold))
                            Text("Επείγον")
                                .font(.system(size: 9, weight: .bold))
                        }
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Color.red.opacity(0.12))
                        .foregroundColor(.red)
                        .clipShape(Capsule())
                        .layoutPriority(1)
                    } else if task.priority == .high {
                        HStack(spacing: 3) {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.system(size: 10, weight: .bold))
                            Text("Υψηλή")
                                .font(.system(size: 9, weight: .semibold))
                        }
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Color.orange.opacity(0.12))
                        .foregroundColor(.orange)
                        .clipShape(Capsule())
                        .layoutPriority(1)
                    }

                    Spacer(minLength: 0)
                }

                // Details preview (if any)
                if !task.taskDetails.isEmpty {
                    Text(task.taskDetails)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                // Compact, Restful Metadata Bottom Row
                HStack(spacing: 6) {
                    HStack(spacing: 6) {
                        // Category (subtle)
                        HStack(spacing: 3) {
                            Image(systemName: task.category.iconName)
                                .font(.system(size: 9))
                            Text(task.category.displayName)
                                .font(.system(size: 10, weight: .medium))
                        }
                        .foregroundColor(.secondary)

                        // Repo / Project Name
                        if let repo = task.repoFullName, !repo.isEmpty {
                            Text("•")
                                .font(.caption2)
                                .foregroundColor(.secondary.opacity(0.4))

                            HStack(spacing: 3) {
                                Image(systemName: "folder")
                                    .font(.system(size: 9))
                                Text(repo)
                                    .font(.system(size: 10))
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                            }
                            .foregroundColor(.secondary)
                        }

                        // GitHub Issue
                        if let issueNum = task.gitHubIssueNumber {
                            Text("•")
                                .font(.caption2)
                                .foregroundColor(.secondary.opacity(0.4))

                            HStack(spacing: 3) {
                                Image(systemName: task.status.isCompleted ? "checkmark.circle.fill" : "circle.circle.fill")
                                    .font(.system(size: 8))
                                Text("#\(issueNum)")
                                    .font(.system(size: 10, weight: .semibold))
                            }
                            .foregroundColor(task.status.isCompleted ? .purple : .green)
                        }

                        if task.isEffectivelyAIExportable {
                            Text("•")
                                .font(.caption2)
                                .foregroundColor(.secondary.opacity(0.4))

                            Image(systemName: "sparkles")
                                .font(.system(size: 9))
                                .foregroundColor(.purple)
                                .help("AI Ready")
                        }
                    }

                    Spacer(minLength: 4)

                    // Status Dropdown / Pill
                    Menu {
                        ForEach(TaskStatus.allCases) { stat in
                            Button {
                                updateStatus(to: stat)
                            } label: {
                                HStack {
                                    Label(stat.displayName, systemImage: stat.iconName)
                                    if task.status == stat {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(task.status.color)
                                .frame(width: 5, height: 5)
                            Text(task.status.displayName)
                                .font(.system(size: 10, weight: .medium))
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(task.status.color.opacity(0.12))
                        .foregroundColor(task.status.color)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.borderless)
                    .menuIndicator(.hidden)
                }
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture {
                onSelect?()
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isHovered ? backgroundColor.opacity(0.85) : backgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isHovered ? Color.accentColor.opacity(0.35) : Color.adaptiveCardBorder, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(isHovered ? 0.05 : 0.02), radius: isHovered ? 4 : 2, x: 0, y: 1)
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
        .contextMenu {
            Menu("Κατάσταση") {
                ForEach(TaskStatus.allCases) { stat in
                    Button {
                        updateStatus(to: stat)
                    } label: {
                        HStack {
                            Label(stat.displayName, systemImage: stat.iconName)
                            if task.status == stat {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            }

            Menu("Κατηγορία") {
                ForEach(TaskCategory.allCases) { cat in
                    Button {
                        updateCategory(to: cat)
                    } label: {
                        Label(cat.displayName, systemImage: cat.iconName)
                    }
                }
            }

            Menu("Προτεραιότητα") {
                ForEach(TaskPriority.allCases) { prio in
                    Button {
                        updatePriority(to: prio)
                    } label: {
                        Label(prio.displayName, systemImage: prio.iconName)
                    }
                }
            }

            Menu("Μετακίνηση σε Project") {
                let localProjects = availableRepos.filter { $0.isLocal }
                let gitHubProjects = availableRepos.filter { !$0.isLocal && $0.isLinked }

                if let repoFullName = task.repoFullName, !repoFullName.isEmpty {
                    Button {
                        moveTask(to: nil)
                    } label: {
                        Label("Χωρίς Project (Local)", systemImage: "tray")
                    }
                    Divider()
                }

                if !localProjects.isEmpty {
                    Section("Local Projects") {
                        ForEach(localProjects) { repo in
                            Button {
                                moveTask(to: repo.fullName)
                            } label: {
                                HStack {
                                    Label(repo.name, systemImage: "folder.fill")
                                    if task.repoFullName == repo.fullName {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    }
                }

                if !gitHubProjects.isEmpty {
                    Section("GitHub Repositories") {
                        ForEach(gitHubProjects) { repo in
                            Button {
                                moveTask(to: repo.fullName)
                            } label: {
                                HStack {
                                    Label(repo.fullName, systemImage: "square.stack.3d.up.fill")
                                    if task.repoFullName == repo.fullName {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Divider()

            Button {
                toggleLLMExportable()
            } label: {
                Label(
                    task.llmExportable ? "Απενεργοποίηση AI Ready" : "Ενεργοποίηση AI Ready",
                    systemImage: task.llmExportable ? "cpu.fill" : "cpu"
                )
            }

            if let repo = task.repoFullName, !repo.isEmpty {
                Button {
                    toggleGitHubIssue()
                } label: {
                    Label(
                        task.gitHubIssueEnabled ? "Απενεργοποίηση GitHub Issue" : "Ενεργοποίηση GitHub Issue",
                        systemImage: task.gitHubIssueEnabled ? "exclamationmark.bubble.fill" : "exclamationmark.bubble"
                    )
                }
            }

            if let repo = task.repoFullName, !repo.isEmpty, let issueNum = task.gitHubIssueNumber {
                Divider()
                Button(role: .destructive) {
                    deleteGitHubIssue(repo: repo, issueNumber: issueNum)
                } label: {
                    Label("Διαγραφή Issue #\(issueNum) από GitHub", systemImage: "xmark.bin")
                }
            }

            Divider()

            Button(role: .destructive) {
                deleteTask()
            } label: {
                Label("Διαγραφή Εργασίας", systemImage: "trash")
            }
        }
        .id(llmRevision)
        .onReceive(NotificationCenter.default.publisher(for: .llmSettingsChanged)) { _ in
            llmRevision = UUID()
        }
        .onReceive(NotificationCenter.default.publisher(for: .gitHubIssueSettingsChanged)) { _ in
            llmRevision = UUID()
        }
        .onReceive(NotificationCenter.default.publisher(for: .taskMoved)) { _ in
            llmRevision = UUID()
        }
    }

    private func moveTask(to targetRepo: String?) {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif
        Task {
            await TaskMoveService.moveTask(task, toRepo: targetRepo, modelContext: modelContext)
        }
    }

    private func toggleLLMExportable() {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif

        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            task.llmExportable.toggle()
            task.updatedAt = Date()
        }

        try? modelContext.save()
        SyncCoordinatorService.shared.recordLocalMutation()
        SyncCoordinatorService.shared.scheduleSync(context: modelContext)
        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
    }

    private func toggleGitHubIssue() {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif

        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            task.gitHubIssueEnabled.toggle()
            task.updatedAt = Date()
            if !task.gitHubIssueEnabled && task.gitHubIssueNumber != nil {
                task.gitHubIssueNumber = nil
            }
        }

        try? modelContext.save()
        SyncCoordinatorService.shared.recordLocalMutation()
        SyncCoordinatorService.shared.scheduleSync(context: modelContext)
        if let repo = task.repoFullName, !repo.isEmpty, task.gitHubIssueEnabled && task.gitHubIssueNumber == nil && task.isEffectivelyGitHubIssueEnabled && GitHubService.shared.isAuthenticated {
            Task {
                await GitHubIssueService.createIssueForTask(task: task, modelContext: modelContext)
            }
        }
    }

    private func toggleCompleted() {
        #if os(iOS)
        if task.status == .completed {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } else {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        #endif

        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            if task.status == .completed || task.status == .cancelled {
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
        onStatusToggle?()
    }

    private func updateStatus(to newStatus: TaskStatus) {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif

        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            task.status = newStatus
            task.updatedAt = Date()
        }

        try? modelContext.save()
        GitHubService.shared.syncTaskStatus(task: task)
        SyncCoordinatorService.shared.recordLocalMutation()
        SyncCoordinatorService.shared.scheduleSync(context: modelContext)
        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
        onStatusToggle?()
    }

    private func updateCategory(to newCategory: TaskCategory) {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif

        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            task.category = newCategory
            task.updatedAt = Date()
        }

        try? modelContext.save()
        SyncCoordinatorService.shared.recordLocalMutation()
        SyncCoordinatorService.shared.scheduleSync(context: modelContext)
        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
        onStatusToggle?()
    }

    private func updatePriority(to newPriority: TaskPriority) {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif

        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            task.priority = newPriority
            task.updatedAt = Date()
        }

        try? modelContext.save()
        SyncCoordinatorService.shared.recordLocalMutation()
        SyncCoordinatorService.shared.scheduleSync(context: modelContext)
        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
        onStatusToggle?()
    }

    private func deleteGitHubIssue(repo: String, issueNumber: Int) {
        GitHubIssueService.markIssueAsDeleted(repoFullName: repo, issueNumber: issueNumber)
        Task {
            let result = await GitHubService.shared.deleteIssueFromGitHub(repoFullName: repo, issueNumber: issueNumber)
            await MainActor.run {
                switch result {
                case .permanentlyDeleted, .closed:
                    #if os(iOS)
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    #endif
                    withAnimation {
                        task.gitHubIssueNumber = nil
                        task.updatedAt = Date()
                    }
                    try? modelContext.save()
                    SyncCoordinatorService.shared.recordLocalMutation()
                    SyncCoordinatorService.shared.scheduleSync(context: modelContext)
                    LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                case .failed:
                    #if os(iOS)
                    UINotificationFeedbackGenerator().notificationOccurred(.error)
                    #endif
                }
            }
        }
    }

    private func deleteTask() {
        #if os(iOS)
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        #endif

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

        onStatusToggle?()
    }
}
