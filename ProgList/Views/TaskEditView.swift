//
//  TaskEditView.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct TaskEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var taskToEdit: ProgTask?
    var initialRepoFullName: String?

    @State private var title: String = ""
    @State private var taskDetails: String = ""
    @State private var category: TaskCategory = .feature
    @State private var priority: TaskPriority = .low
    @State private var status: TaskStatus = .pending
    @State private var repoFullName: String = ""
    @State private var llmExportable: Bool = true
    @State private var gitHubIssueEnabled: Bool = true

    private var availablePriorities: [TaskPriority] {
        if let task = taskToEdit, task.priority == .medium {
            return [.low, .medium, .high, .urgent]
        }
        return TaskPriority.selectableCases
    }

    private var availableStatuses: [TaskStatus] {
        if let task = taskToEdit, task.status == .cancelled {
            return [.pending, .inProgress, .completed, .cancelled]
        }
        return TaskStatus.creationCases
    }

    public init(taskToEdit: ProgTask? = nil, initialRepoFullName: String? = nil) {
        self.taskToEdit = taskToEdit
        self.initialRepoFullName = initialRepoFullName
        let initialRepo = taskToEdit?.repoFullName ?? initialRepoFullName ?? ""
        _repoFullName = State(initialValue: initialRepo)
        if let t = taskToEdit {
            _llmExportable = State(initialValue: t.llmExportable)
            _gitHubIssueEnabled = State(initialValue: t.gitHubIssueEnabled)
        } else {
            let defaultExportable = LLMBridgeService.isGloballyEnabled && (initialRepo.isEmpty || LLMBridgeService.isAIExportEnabled(forRepo: initialRepo))
            _llmExportable = State(initialValue: defaultExportable)
            let defaultIssue = GitHubIssueService.isGloballyEnabled && (initialRepo.isEmpty || GitHubIssueService.isIssueCreationEnabled(forRepo: initialRepo))
            _gitHubIssueEnabled = State(initialValue: defaultIssue)
        }
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Βασικά Στοιχεία")) {
                    TextField("Τίτλος (π.χ. Προσθήκη Dark Mode)", text: $title)
                        .font(.headline)

                    Picker("Κατηγορία", selection: $category) {
                        ForEach(TaskCategory.allCases) { cat in
                            Label(cat.displayName, systemImage: cat.iconName)
                                .tag(cat)
                        }
                    }

                    Picker("Προτεραιότητα", selection: $priority) {
                        ForEach(availablePriorities) { prio in
                            Label(prio.displayName, systemImage: prio.iconName)
                                .tag(prio)
                        }
                    }

                    Picker("Κατάσταση", selection: $status) {
                        ForEach(availableStatuses) { stat in
                            Label(stat.displayName, systemImage: stat.iconName)
                                .tag(stat)
                        }
                    }
                }

                Section(header: Text("Λεπτομέρειες & Prompt για LLM")) {
                    TextField("Πληκτρολογήστε λεπτομέρειες, βήματα υλοποίησης ή prompt για AI...", text: $taskDetails, axis: .vertical)
                        .lineLimit(4...10)
                        .font(.body)
                    
                    VStack(alignment: .leading, spacing: 6) {
                        Toggle("Διαθέσιμο για AI / LLM Export", isOn: $llmExportable)
                            .tint(.purple)

                        let targetRepo = repoFullName.trimmingCharacters(in: .whitespacesAndNewlines)

                        if !LLMBridgeService.isGloballyEnabled {
                            HStack(spacing: 4) {
                                Image(systemName: "info.circle")
                                Text("Το AI Export είναι απενεργοποιημένο καθολικά στις ρυθμίσεις GitHub.")
                            }
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        } else if !targetRepo.isEmpty && !LLMBridgeService.isAIExportEnabled(forRepo: targetRepo) {
                            HStack(spacing: 4) {
                                Image(systemName: "info.circle")
                                Text("Το AI Export είναι απενεργοποιημένο για το repo '\(targetRepo)' στις ρυθμίσεις.")
                            }
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        }

                        if !targetRepo.isEmpty && GitHubIssueService.isGloballyEnabled && GitHubIssueService.isIssueCreationEnabled(forRepo: targetRepo) {
                            Toggle("Αυτόματη δημιουργία GitHub Issue", isOn: $gitHubIssueEnabled)
                                .tint(.blue)
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(taskToEdit == nil ? "Νέα Εργασία" : "Επεξεργασία Εργασίας")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Ακύρωση") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Αποθήκευση") {
                        saveTask()
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let task = taskToEdit {
                    title = task.title
                    taskDetails = task.taskDetails
                    category = task.category
                    priority = task.priority
                    status = task.status
                    repoFullName = task.repoFullName ?? ""
                    llmExportable = task.llmExportable
                    gitHubIssueEnabled = task.gitHubIssueEnabled
                }
            }
            .onChange(of: repoFullName) { _, newRepo in
                if taskToEdit == nil {
                    let target = newRepo.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !target.isEmpty {
                        gitHubIssueEnabled = GitHubIssueService.isGloballyEnabled && GitHubIssueService.isIssueCreationEnabled(forRepo: target)
                        llmExportable = LLMBridgeService.isGloballyEnabled && LLMBridgeService.isAIExportEnabled(forRepo: target)
                    }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 500, idealWidth: 580, minHeight: 460, idealHeight: 560)
        #endif
    }

    private func saveTask() {
        let finalRepo = repoFullName.trimmingCharacters(in: .whitespacesAndNewlines)
        let targetRepo = finalRepo.isEmpty ? nil : finalRepo

        if let task = taskToEdit {
            let oldRepo = task.repoFullName
            task.title = title
            task.taskDetails = taskDetails
            task.category = category
            task.priority = priority
            task.status = status
            task.llmExportable = llmExportable
            task.gitHubIssueEnabled = gitHubIssueEnabled
            task.updatedAt = Date()

            if oldRepo != targetRepo {
                Task {
                    await TaskMoveService.moveTask(task, toRepo: targetRepo, modelContext: modelContext)
                }
            } else if task.gitHubIssueNumber == nil && targetRepo != nil && gitHubIssueEnabled && task.isEffectivelyGitHubIssueEnabled {
                Task {
                    await GitHubIssueService.createIssueForTask(task: task, modelContext: modelContext)
                }
            }
        } else {
            let newTask = ProgTask(
                title: title,
                taskDetails: taskDetails,
                category: category,
                priority: priority,
                status: status,
                repoFullName: targetRepo,
                llmExportable: llmExportable,
                gitHubIssueEnabled: gitHubIssueEnabled
            )
            modelContext.insert(newTask)

            // Automatically provision GitHub Issue if enabled and repo is linked
            if targetRepo != nil && gitHubIssueEnabled && newTask.isEffectivelyGitHubIssueEnabled {
                Task {
                    await GitHubIssueService.createIssueForTask(task: newTask, modelContext: modelContext)
                }
            }
        }

        try? modelContext.save()
        SyncCoordinatorService.shared.scheduleSync(context: modelContext)

        if let targetTask = taskToEdit {
            GitHubService.shared.syncTaskStatus(task: targetTask)
        }

        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
    }
}
