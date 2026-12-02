//
//  LLMBridgeView.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct LLMBridgeView: View {
    @Query(filter: #Predicate<ProgTask> { $0.llmExportable == true }, sort: \ProgTask.priorityRaw) private var aiTasks: [ProgTask]
    @Query private var repos: [ProjectRepo]

    @State private var selectedRepoFilter: String = "Όλα"
    @State private var targetFolderPath: String = ""
    @State private var exportStatusMessage: String?
    @State private var copiedBatchPrompt: Bool = false
    @State private var copiedTaskIds: Set<UUID> = []
    @State private var llmRefresh: UUID = UUID()

    public init() {}

    private var filteredTasks: [ProgTask] {
        guard LLMBridgeService.isGloballyEnabled else { return [] }
        let exportable = aiTasks.filter { $0.isEffectivelyAIExportable }
        if selectedRepoFilter == "Όλα" {
            return exportable
        }
        return exportable.filter { $0.repoFullName == selectedRepoFilter }
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header Banner
                LLMBridgeHeaderView()

                if !LLMBridgeService.isGloballyEnabled {
                    HStack(spacing: 12) {
                        Image(systemName: "exclamationmark.octagon.fill")
                            .foregroundColor(.white)
                            .font(.title2)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Το AI / LLM Export είναι απενεργοποιημένο καθολικά")
                                .font(.headline)
                                .foregroundColor(.white)
                            Text("Μπορείτε να το ενεργοποιήσετε ξανά από τις ρυθμίσεις του GitHub στην εφαρμογή.")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.85))
                        }

                        Spacer()
                    }
                    .padding(14)
                    .background(Color.red.opacity(0.85))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                // Default LLM Execution Rule Banner
                LLMSafetyRuleBanner()

                // Section 1: Workspace JSON Export (.proglist/tasks.json)
                LLMWorkspaceExportCard(
                    targetFolderPath: $targetFolderPath,
                    exportStatusMessage: exportStatusMessage,
                    onSelectFolder: selectFolderWithNativePicker,
                    onExport: exportWorkspaceJSON
                )

                // Section 2: Quick Batch Prompt Generator
                LLMPromptGeneratorCard(
                    taskCount: filteredTasks.count,
                    selectedRepoFilter: $selectedRepoFilter,
                    repos: repos,
                    copiedBatchPrompt: copiedBatchPrompt,
                    onCopyBatchPrompt: copyAllTasksPrompt
                )

                // Section 3: Single Tasks Inspection List
                LLMTaskPromptListCard(
                    tasks: filteredTasks,
                    copiedTaskIds: copiedTaskIds,
                    onCopySinglePrompt: copySinglePrompt
                )
            }
            .padding()
        }
        .id(llmRefresh)
        .onReceive(NotificationCenter.default.publisher(for: .llmSettingsChanged)) { _ in
            llmRefresh = UUID()
        }
        .navigationTitle("LLM Bridge")
    }

    // MARK: - Actions
    #if os(macOS)
    private func selectFolderWithNativePicker() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            targetFolderPath = url.path
        }
    }
    #else
    private func selectFolderWithNativePicker() {}
    #endif

    private func exportWorkspaceJSON() {
        let cleanPath = targetFolderPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanPath.isEmpty else { return }

        do {
            let path = try LLMBridgeService.exportTasksToProjectFolder(tasks: filteredTasks, targetFolderPath: cleanPath)
            exportStatusMessage = "Εξήχθη επιτυχώς στο: \(path)"
        } catch {
            exportStatusMessage = "Σφάλμα κατά την εξαγωγή: \(error.localizedDescription)"
        }
    }

    private func copyAllTasksPrompt() {
        let prompt = LLMBridgeService.generateBatchTasksPrompt(tasks: filteredTasks, repoName: selectedRepoFilter)
        copyToClipboard(text: prompt)

        withAnimation {
            copiedBatchPrompt = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation {
                copiedBatchPrompt = false
            }
        }
    }

    private func copySinglePrompt(_ task: ProgTask) {
        let prompt = LLMBridgeService.generateSingleTaskPrompt(task: task, repo: nil)
        copyToClipboard(text: prompt)

        withAnimation {
            _ = copiedTaskIds.insert(task.id)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation {
                _ = copiedTaskIds.remove(task.id)
            }
        }
    }

    private func copyToClipboard(text: String) {
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #else
        UIPasteboard.general.string = text
        #endif
    }
}

// MARK: - Subviews

private struct LLMBridgeHeaderView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Image(systemName: "cpu.fill")
                    .font(.system(size: 32))
                    .foregroundColor(.purple)

                VStack(alignment: .leading, spacing: 2) {
                    Text("LLM Bridge & Vibe Coding Center")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text("Διάυλος επικοινωνίας AI (Cursor, Antigravity, Claude Code) με το codebase")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Text("Δώστε στο LLM σας άμεση πρόσβαση στις αναβαθμίσεις, τα bugs και τις διορθώσεις της εφαρμογής σας.")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.purple.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

private struct LLMSafetyRuleBanner: View {
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "shield.checkmark.fill")
                .font(.title2)
                .foregroundColor(.purple)

            VStack(alignment: .leading, spacing: 2) {
                Text("Κανόνας Ασφαλούς Εκτέλεσης AI")
                    .font(.headline)
                Text("Το LLM μπορεί να διαβάσει όλες τις σημειώσεις σας, αλλά από προεπιλογή εκτελεί 1 task τη φορά για να διατηρείται ο έλεγχος των αλλαγών.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.purple.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

private struct LLMWorkspaceExportCard: View {
    @Binding var targetFolderPath: String
    var exportStatusMessage: String?
    var onSelectFolder: () -> Void
    var onExport: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Εξαγωγή `.proglist/tasks.json` σε Τοπικό Φάκελο Project", systemImage: "folder.badge.gearshape")
                .font(.headline)

            Text("Εξάγει τις εκκρεμείς εργασίες σε αρχείο JSON ώστε το LLM να τις διαβάζει απευθείας από το codebase.")
                .font(.caption)
                .foregroundColor(.secondary)

            HStack {
                TextField("Μονοπάτι φακέλου (π.χ. /Users/.../MyProject)", text: $targetFolderPath)
                    .textFieldStyle(.roundedBorder)

                #if os(macOS)
                Button("Επιλογή...") {
                    onSelectFolder()
                }
                .buttonStyle(.bordered)
                #endif

                Button("Εξαγωγή JSON") {
                    onExport()
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)
                .disabled(targetFolderPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            if let msg = exportStatusMessage {
                HStack(spacing: 6) {
                    Image(systemName: msg.contains("Σφάλμα") ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                    Text(msg)
                }
                .font(.caption)
                .foregroundColor(msg.contains("Σφάλμα") ? .red : .green)
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct LLMPromptGeneratorCard: View {
    var taskCount: Int
    @Binding var selectedRepoFilter: String
    var repos: [ProjectRepo]
    var copiedBatchPrompt: Bool
    var onCopyBatchPrompt: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Γρήγορη Παραγωγή AI Prompts", systemImage: "text.badge.plus")
                    .font(.headline)

                Spacer()

                Text("\(taskCount) tasks")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.purple.opacity(0.15))
                    .foregroundColor(.purple)
                    .clipShape(Capsule())

                let activeRepos = repos.filter { ($0.isLocal || $0.isLinked) && LLMBridgeService.isAIExportEnabled(forRepo: $0.fullName) }
                Picker("Repo Filter", selection: $selectedRepoFilter) {
                    Text("Όλα τα Repos").tag("Όλα")
                    ForEach(activeRepos) { repo in
                        Text(repo.name).tag(repo.fullName)
                    }
                }
                .pickerStyle(.menu)
            }

            Button {
                onCopyBatchPrompt()
            } label: {
                HStack {
                    Image(systemName: copiedBatchPrompt ? "checkmark.circle.fill" : "doc.on.doc.fill")
                    Text(copiedBatchPrompt ? "Αντιγράφηκε το Συνολικό Prompt!" : "Αντιγραφή Prompt Όλων των Εργασιών")
                }
                .font(.subheadline)
                .fontWeight(.semibold)
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.purple)
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
        }
        .padding()
        .background(Color.secondary.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct LLMTaskPromptListCard: View {
    var tasks: [ProgTask]
    var copiedTaskIds: Set<UUID>
    var onCopySinglePrompt: (ProgTask) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Επιλογή Μεμονωμένης Εργασίας για AI Focus Mode", systemImage: "target")
                .font(.headline)

            if tasks.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 6) {
                        Image(systemName: "tray")
                            .font(.title)
                            .foregroundColor(.secondary)
                        Text("Δεν υπάρχουν διαθέσιμες εργασίες επισημασμένες για AI.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(.vertical, 20)
            } else {
                ForEach(tasks) { task in
                    LLMTaskPromptRow(
                        task: task,
                        isCopied: copiedTaskIds.contains(task.id),
                        onCopy: { onCopySinglePrompt(task) }
                    )
                }
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct LLMTaskPromptRow: View {
    let task: ProgTask
    let isCopied: Bool
    let onCopy: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(task.category.rawValue.uppercased())
                        .font(.caption2)
                        .fontWeight(.bold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(task.category.color.opacity(0.15))
                        .foregroundColor(task.category.color)
                        .clipShape(RoundedRectangle(cornerRadius: 4))

                    Text(task.priority.displayName)
                        .font(.caption2)
                        .foregroundColor(.secondary)

                    Text(task.title)
                        .font(.headline)
                        .lineLimit(1)
                }

                if !task.taskDetails.isEmpty {
                    Text(task.taskDetails)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Button {
                onCopy()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                    Text(isCopied ? "Copied" : "Copy Prompt")
                }
                .font(.caption)
            }
            .buttonStyle(.bordered)
            .tint(isCopied ? .green : .purple)
        }
        .padding(10)
        .background(Color.secondary.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
