//
//  FolderManagerSheet.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct FolderManagerSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query private var folders: [ProjectFolder]

    @State private var folderToEdit: ProjectFolder? = nil
    @State private var folderToDelete: ProjectFolder? = nil
    @State private var showingAddFolderSheet: Bool = false
    @State private var showingDeleteConfirmation: Bool = false

    #if os(iOS)
    @State private var editMode: EditMode = .active
    #endif

    public init() {}

    private var sortedFolders: [ProjectFolder] {
        folders
            .filter { !$0.isGitHubFolder }
            .sorted {
                if $0.sortOrder != $1.sortOrder {
                    return $0.sortOrder < $1.sortOrder
                }
                return $0.createdAt < $1.createdAt
            }
    }

    public var body: some View {
        NavigationStack {
            List {
                Section(
                    header: Text("Σειρά Εμφάνισης Φακέλων"),
                    footer: Text("Σύρετε τις δεξιές λαβές (☰) προς τα πάνω ή κάτω για να αλλάξετε τη σειρά των φακέλων.")
                ) {
                    if sortedFolders.isEmpty {
                        Text("Δεν υπάρχουν διαθέσιμοι φάκελοι.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(sortedFolders) { folder in
                            HStack(spacing: 12) {
                                Image(systemName: folder.iconName)
                                    .font(.title3)
                                    .foregroundColor(folder.folderColor)
                                    .frame(width: 32, height: 32)
                                    .background(folder.folderColor.opacity(0.12))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(folder.name)
                                            .font(.headline)

                                        if folder.isDefault {
                                            Text("Default")
                                                .font(.caption2)
                                                .fontWeight(.bold)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(folder.folderColor.opacity(0.15))
                                                .foregroundColor(folder.folderColor)
                                                .clipShape(Capsule())
                                        }
                                    }
                                }

                                Button {
                                    folderToEdit = folder
                                } label: {
                                    Image(systemName: "pencil")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.blue)
                                        .padding(7)
                                        .background(Color.blue.opacity(0.12))
                                        .clipShape(Circle())
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 4)
                        }
                        .onMove(perform: moveFolders)
                        .onDelete(perform: deleteFolders)
                    }
                }
            }
            #if os(iOS)
            .environment(\.editMode, $editMode)
            #endif
            .navigationTitle("Επεξεργασία & Σειρά Φακέλων")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Τέλος") {
                        dismiss()
                    }
                }
            }
            .sheet(item: $folderToEdit) { folder in
                FolderEditSheet(folderToEdit: folder)
            }
            .sheet(isPresented: $showingAddFolderSheet) {
                FolderEditSheet()
            }
            .confirmationDialog("Είστε σίγουροι ότι θέλετε να διαγράψετε αυτόν τον φάκελο;", isPresented: $showingDeleteConfirmation, titleVisibility: .visible) {
                Button("Διαγραφή Φακέλου", role: .destructive) {
                    if let folder = folderToDelete {
                        ProjectFolder.deleteFolder(folder, in: modelContext)
                    }
                }
                Button("Ακύρωση", role: .cancel) {}
            } message: {
                Text("Τα projects μέσα στο φάκελο δεν θα διαγραφούν.")
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 400)
        #endif
    }

    private func moveFolders(from source: IndexSet, to destination: Int) {
        var updatedList = sortedFolders
        updatedList.move(fromOffsets: source, toOffset: destination)
        for (index, folder) in updatedList.enumerated() {
            folder.sortOrder = index
        }
    }

    private func deleteFolders(offsets: IndexSet) {
        let currentSorted = sortedFolders
        for index in offsets {
            let folder = currentSorted[index]
            ProjectFolder.deleteFolder(folder, in: modelContext)
        }
    }
}
