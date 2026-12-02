//
//  FolderEditSheet.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct FolderEditSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var folderToEdit: ProjectFolder?

    @State private var name: String = ""
    @State private var selectedIcon: String = "folder.fill"
    @State private var selectedColorHex: String = "blue"
    @State private var showingDeleteConfirmation: Bool = false

    private let colorPresets: [(name: String, hex: String, color: Color)] = [
        ("Blue", "blue", .blue),
        ("Orange", "orange", .orange),
        ("Purple", "purple", .purple),
        ("Green", "green", .green),
        ("Red", "red", .red),
        ("Pink", "pink", .pink),
        ("Indigo", "indigo", .indigo),
        ("Teal", "teal", .teal),
        ("Mint", "mint", .mint),
        ("Yellow", "yellow", .yellow)
    ]

    private let availableIcons = [
        "folder.fill",
        "desktopcomputer",
        "laptopcomputer",
        "terminal.fill",
        "briefcase.fill",
        "code",
        "cpu",
        "hammer.fill",
        "wrench.and.screwdriver.fill",
        "cube.fill",
        "star.fill",
        "tray.2.fill",
        "archivebox.fill",
        "externaldrive.fill",
        "internaldrive.fill",
        "gearshape.fill",
        "cloud.fill",
        "globe",
        "sparkles",
        "gamecontroller.fill",
        "app.fill",
        "shippingbox.fill",
        "server.rack",
        "play.square.fill"
    ]

    public init(folderToEdit: ProjectFolder? = nil) {
        self.folderToEdit = folderToEdit
        _name = State(initialValue: folderToEdit?.name ?? "")
        _selectedIcon = State(initialValue: folderToEdit?.iconName ?? "folder.fill")
        _selectedColorHex = State(initialValue: folderToEdit?.colorHex ?? "blue")
    }

    private var currentColor: Color {
        switch selectedColorHex.lowercased() {
        case "blue": return .blue
        case "orange": return .orange
        case "purple": return .purple
        case "green": return .green
        case "red": return .red
        case "pink": return .pink
        case "indigo": return .indigo
        case "teal": return .teal
        case "mint": return .mint
        case "yellow": return .yellow
        default:
            if selectedColorHex.hasPrefix("#") {
                return Color(hex: selectedColorHex)
            }
            return .blue
        }
    }

    public var body: some View {
        NavigationStack {
            Form {
                // Live Preview Header
                Section {
                    HStack(spacing: 16) {
                        Image(systemName: selectedIcon)
                            .font(.system(size: 32))
                            .foregroundColor(currentColor)
                            .frame(width: 56, height: 56)
                            .background(currentColor.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 4) {
                            Text(name.isEmpty ? "Όνομα Φακέλου" : name)
                                .font(.title3)
                                .fontWeight(.bold)
                            Text("Προεπισκόπηση εικονιδίου & χρώματος")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section(header: Text("Όνομα Φακέλου")) {
                    TextField("π.χ. Client Projects, Personal, Work", text: $name)
                }

                Section(header: Text("Χρώμα Φακέλου")) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 40))], spacing: 12) {
                        ForEach(colorPresets, id: \.hex) { preset in
                            Button {
                                selectedColorHex = preset.hex
                            } label: {
                                Circle()
                                    .fill(preset.color)
                                    .frame(width: 36, height: 36)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.primary.opacity(selectedColorHex == preset.hex ? 0.8 : 0), lineWidth: 3)
                                    )
                                    .scaleEffect(selectedColorHex == preset.hex ? 1.15 : 1.0)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 8)
                }

                Section(header: Text("Εικονίδιο Φακέλου")) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 48))], spacing: 12) {
                        ForEach(availableIcons, id: \.self) { icon in
                            Button {
                                selectedIcon = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.title2)
                                    .frame(width: 48, height: 48)
                                    .background(selectedIcon == icon ? currentColor.opacity(0.2) : Color.secondary.opacity(0.1))
                                    .foregroundColor(selectedIcon == icon ? currentColor : .primary)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(selectedIcon == icon ? currentColor : Color.clear, lineWidth: 2)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 8)
                }

                if let folder = folderToEdit, !folder.isGitHubFolder {
                    Section {
                        Button(role: .destructive) {
                            showingDeleteConfirmation = true
                        } label: {
                            HStack {
                                Spacer()
                                Label("Διαγραφή Φακέλου", systemImage: "trash")
                                    .foregroundColor(.red)
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(folderToEdit == nil ? "Νέος Φάκελος" : "Επεξεργασία Φακέλου")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Ακύρωση") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Αποθήκευση") {
                        saveFolder()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .confirmationDialog("Είστε σίγουροι ότι θέλετε να διαγράψετε αυτόν τον φάκελο;", isPresented: $showingDeleteConfirmation, titleVisibility: .visible) {
                Button("Διαγραφή Φακέλου", role: .destructive) {
                    if let folder = folderToEdit {
                        ProjectFolder.deleteFolder(folder, in: modelContext)
                    }
                    dismiss()
                }
                Button("Ακύρωση", role: .cancel) {}
            } message: {
                Text("Τα projects μέσα στο φάκελο δεν θα διαγραφούν.")
            }
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 460)
        #endif
    }

    private func saveFolder() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }

        if let folder = folderToEdit {
            folder.name = cleanName
            folder.iconName = selectedIcon
            folder.colorHex = selectedColorHex
        } else {
            let newFolder = ProjectFolder(
                name: cleanName,
                iconName: selectedIcon,
                colorHex: selectedColorHex,
                isGitHubFolder: false,
                isDefault: false
            )
            modelContext.insert(newFolder)
        }
        try? modelContext.save()
        SyncCoordinatorService.shared.scheduleSync(context: modelContext)
        dismiss()
    }
}
