//
//  LocalProjectEditSheet.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct LocalProjectEditSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query private var folders: [ProjectFolder]

    var projectToEdit: ProjectRepo?
    var initialFolderId: UUID?

    @State private var name: String = ""
    @State private var projectDescription: String = ""
    @State private var localFolderPath: String = ""
    @State private var selectedFolderId: UUID? = nil
    @State private var isAIExportEnabled: Bool = true
    @State private var isGitHubIssuesEnabled: Bool = true
    @State private var showingDeleteConfirmation: Bool = false

    public init(projectToEdit: ProjectRepo? = nil, initialFolderId: UUID? = nil) {
        self.projectToEdit = projectToEdit
        self.initialFolderId = initialFolderId

        _name = State(initialValue: projectToEdit?.name ?? "")
        _projectDescription = State(initialValue: projectToEdit?.repoDescription ?? "")
        _localFolderPath = State(initialValue: projectToEdit?.localFolderPath ?? "")
        _selectedFolderId = State(initialValue: projectToEdit?.folderId ?? initialFolderId ?? ProjectFolder.localFolderID)
        _isAIExportEnabled = State(initialValue: projectToEdit?.isAIExportEnabled ?? true)
        _isGitHubIssuesEnabled = State(initialValue: projectToEdit?.isGitHubIssuesEnabled ?? true)
    }

    private var availableFolders: [ProjectFolder] {
        folders
            .filter { !$0.isGitHubFolder }
            .sorted {
                if $0.isDefault != $1.isDefault {
                    return $0.isDefault && !$1.isDefault
                }
                if $0.sortOrder != $1.sortOrder {
                    return $0.sortOrder < $1.sortOrder
                }
                return $0.createdAt < $1.createdAt
            }
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Στοιχεία Project")) {
                    TextField("Όνομα Project (π.χ. ProgList App)", text: $name)
                    TextField("Περιγραφή (προαιρετικά)", text: $projectDescription)
                }

                Section(
                    header: Text("Διαδρομή Φακέλου Project & Αρχείων LLM"),
                    footer: Text("Στον τοπικό αυτό φάκελο θα αποθηκεύονται τα δεδομένα LLM (.proglist/tasks.json). Σε περίπτωση που χρησιμοποιείτε Git/GitHub, η διαδρομή αυτή προστατεύεται αυτόματα μέσω .gitignore ώστε να μην ανέβει ποτέ στο GitHub.")
                ) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            TextField("/Users/username/Projects/...", text: $localFolderPath)
                                .textFieldStyle(.roundedBorder)

                            #if os(macOS)
                            Button {
                                selectFolderFromDisk()
                            } label: {
                                Label("Επιλογή...", systemImage: "folder.badge.plus")
                            }
                            .buttonStyle(.borderedProminent)
                            #endif
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section(header: Text("Κατηγορία / Φάκελος")) {
                    Picker("Φάκελος", selection: $selectedFolderId) {
                        if availableFolders.isEmpty {
                            HStack {
                                Image(systemName: "desktopcomputer")
                                Text("Local Projects \(String(localized: "(Προεπιλογή)"))")
                            }
                            .tag(Optional<UUID>(ProjectFolder.localFolderID))
                        } else {
                            ForEach(availableFolders) { folder in
                                HStack {
                                    Image(systemName: folder.iconName)
                                    Text(folder.isDefault ? "\(folder.name) \(String(localized: "(Προεπιλογή)"))" : folder.name)
                                }
                                .tag(Optional<UUID>(folder.id))
                            }
                        }
                    }
                }

                Section(header: Text("AI / LLM Export")) {
                    Toggle("Ενεργοποίηση AI / LLM Export για αυτό το Project", isOn: $isAIExportEnabled)
                        .tint(.purple)

                    if !LLMBridgeService.isGloballyEnabled {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundColor(.orange)
                            Text("Σημείωση: Το AI Export είναι απενεργοποιημένο καθολικά στις ρυθμίσεις GitHub.")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                    }
                }

                Section(header: Text("GitHub Issues")) {
                    Toggle("Ενεργοποίηση GitHub Issues για αυτό το Project", isOn: $isGitHubIssuesEnabled)
                        .tint(.blue)

                    if !GitHubIssueService.isGloballyEnabled {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundColor(.orange)
                            Text("Σημείωση: Η δημιουργία GitHub Issues είναι απενεργοποιημένη καθολικά στις ρυθμίσεις GitHub.")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                    }
                }

                if let project = projectToEdit {
                    Section {
                        Button(role: .destructive) {
                            showingDeleteConfirmation = true
                        } label: {
                            HStack {
                                Spacer()
                                Label("Διαγραφή Project", systemImage: "trash")
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(projectToEdit == nil ? "Νέο Project" : "Επεξεργασία Project")
            .confirmationDialog(
                "Είστε βέβαιοι ότι θέλετε να διαγράψετε το project «\(name)» και όλες τις εργασίες του;",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Διαγραφή Project", role: .destructive) {
                    if let project = projectToEdit {
                        ProjectRepo.deleteProject(project, in: modelContext)
                        dismiss()
                    }
                }
                Button("Ακύρωση", role: .cancel) {}
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Ακύρωση") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Αποθήκευση") {
                        saveProject()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 400)
        #endif
    }

    #if os(macOS)
    private func selectFolderFromDisk() {
        let openPanel = NSOpenPanel()
        openPanel.canChooseFiles = false
        openPanel.canChooseDirectories = true
        openPanel.allowsMultipleSelection = false
        openPanel.prompt = String(localized: "Επιλογή Φακέλου Project")

        if openPanel.runModal() == .OK, let url = openPanel.url {
            localFolderPath = url.path
            if name.isEmpty {
                name = url.lastPathComponent
            }
        }
    }
    #endif

    private func saveProject() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }

        let cleanPath = localFolderPath.trimmingCharacters(in: .whitespacesAndNewlines)
        let formattedFullName = "local/\(cleanName.lowercased().replacingOccurrences(of: " ", with: "-"))"

        // Ensure .gitignore safety if localFolderPath is provided
        if !cleanPath.isEmpty {
            LLMBridgeService.ensureGitIgnoreContainsProgList(targetFolderPath: cleanPath)
        }

        let folderToAssign = selectedFolderId ?? ProjectFolder.localFolderID

        if let project = projectToEdit {
            project.name = cleanName
            project.fullName = formattedFullName
            project.repoDescription = projectDescription.isEmpty ? nil : projectDescription
            project.localFolderPath = cleanPath.isEmpty ? nil : cleanPath
            project.folderId = folderToAssign
            project.isAIExportEnabled = isAIExportEnabled
            project.isGitHubIssuesEnabled = isGitHubIssuesEnabled
            project.updatedAt = Date()
        } else {
            let newProject = ProjectRepo(
                name: cleanName,
                fullName: formattedFullName,
                repoDescription: projectDescription.isEmpty ? nil : projectDescription,
                owner: "Local",
                defaultBranch: "main",
                localFolderPath: cleanPath.isEmpty ? nil : cleanPath,
                isLocal: true,
                folderId: folderToAssign,
                openIssuesCount: 0,
                starsCount: 0,
                isLinked: true
            )
            newProject.isAIExportEnabled = isAIExportEnabled
            newProject.isGitHubIssuesEnabled = isGitHubIssuesEnabled
            modelContext.insert(newProject)
        }

        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
        try? modelContext.save()
        SyncCoordinatorService.shared.scheduleSync(context: modelContext)
        dismiss()
    }
}
