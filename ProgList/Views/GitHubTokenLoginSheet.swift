//
//  GitHubTokenLoginSheet.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct GitHubTokenLoginSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [ProjectRepo]

    @State private var tokenInput: String = ""
    @State private var isConnecting: Bool = false
    @State private var errorMessage: String?
    @State private var clipboardCandidate: String? = nil

    private var gitHubService = GitHubService.shared

    public init(initialToken: String = "") {
        _tokenInput = State(initialValue: initialToken)
    }

    public var body: some View {
        #if os(macOS)
        content
            .frame(width: 490, height: 490)
            .background(Color.adaptiveBackground)
        #else
        NavigationStack {
            content
                .background(Color.adaptiveBackground)
                .navigationTitle("Σύνδεση με Token")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Κλείσιμο") {
                            dismiss()
                        }
                    }
                }
        }
        #endif
    }

    private var content: some View {
        VStack(spacing: 20) {
            // Header
            VStack(spacing: 10) {
                GitHubLogoShape()
                    .fill(Color.primary)
                    .frame(width: 44, height: 44)

                Text("Σύνδεση με GitHub Token")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("Εισάγετε ένα Personal Access Token (classic) για πλήρη διαχείριση GitHub Issues και συγχρονισμό μεταξύ Mac και iPhone.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
            }
            .padding(.top, 16)

            // Step 1: Create token in Safari helper card
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "safari")
                        .foregroundColor(.blue)
                        .font(.headline)
                    Text("Βήμα 1: Δημιουργία Token")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Spacer()
                }

                Text("Ανοίξτε το GitHub στο Safari. Τα απαραίτητα δικαιώματα (repo, user, gist) είναι ήδη προεπιλεγμένα. Πατήστε «Generate token» και αντιγράψτε το.")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(3)

                Button {
                    openGitHubTokenCreationInSafari()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.up.forward.app")
                        Text("Άνοιγμα στο Safari (με έτοιμα δικαιώματα)")
                            .fontWeight(.medium)
                    }
                    .font(.caption)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.bordered)
            }
            .padding(14)
            .background(Color.adaptiveCardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.adaptiveCardBorder, lineWidth: 1)
            )
            .padding(.horizontal, 20)

            // Step 2: Paste token card
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: "key.fill")
                        .foregroundColor(.orange)
                        .font(.headline)
                    Text("Βήμα 2: Επικόλληση Token")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Spacer()

                    Button {
                        pasteFromClipboard()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "doc.on.clipboard")
                            Text("Επικόλληση")
                        }
                        .font(.caption2)
                    }
                    .buttonStyle(.bordered)
                }

                HStack(spacing: 8) {
                    TextField("ghp_...", text: $tokenInput)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(.body, design: .monospaced))
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        #endif

                    if !tokenInput.isEmpty {
                        Button {
                            tokenInput = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if let candidate = clipboardCandidate, tokenInput.isEmpty {
                    Button {
                        tokenInput = candidate
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "sparkles")
                                .foregroundColor(.blue)
                            Text("Χρήση token από το πρόχειρο: \(candidate.prefix(10))...")
                                .font(.caption2)
                                .foregroundColor(.blue)
                        }
                    }
                    .buttonStyle(.plain)
                }

                if let err = errorMessage {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                        Text(err)
                            .font(.caption2)
                            .foregroundColor(.red)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(14)
            .background(Color.adaptiveCardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.adaptiveCardBorder, lineWidth: 1)
            )
            .padding(.horizontal, 20)

            Spacer()

            // Bottom Actions
            VStack(spacing: 8) {
                if isConnecting {
                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                        Text("Επαλήθευση token & συγχρονισμός...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.bottom, 4)
                }

                HStack(spacing: 12) {
                    #if os(macOS)
                    Button("Ακύρωση") {
                        dismiss()
                    }
                    .buttonStyle(.bordered)
                    .disabled(isConnecting)
                    #endif

                    Button {
                        handleConnect()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Σύνδεση & Ενεργοποίηση")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(tokenInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isConnecting)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .onAppear {
            inspectClipboard()
        }
    }

    private func inspectClipboard() {
        let pasted: String?
        #if os(macOS)
        pasted = NSPasteboard.general.string(forType: .string)
        #else
        pasted = UIPasteboard.general.string
        #endif

        if let text = pasted?.trimmingCharacters(in: .whitespacesAndNewlines),
           text.starts(with: "ghp_") || text.starts(with: "github_pat_") {
            clipboardCandidate = text
            if tokenInput.isEmpty {
                tokenInput = text
            }
        }
    }

    private func pasteFromClipboard() {
        let pasted: String?
        #if os(macOS)
        pasted = NSPasteboard.general.string(forType: .string)
        #else
        pasted = UIPasteboard.general.string
        #endif

        if let text = pasted?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
            tokenInput = text
            errorMessage = nil
        }
    }

    private func openGitHubTokenCreationInSafari() {
        let suffix = String(Int(Date().timeIntervalSince1970).description.suffix(5))
        let desc = "ProgList \(suffix)"
        let encodedDesc = desc.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "ProgList"
        guard let url = URL(string: "https://github.com/settings/tokens/new?scopes=repo,user,gist&description=\(encodedDesc)") else { return }

        #if os(macOS)
        NSWorkspace.shared.open(url)
        #else
        UIApplication.shared.open(url)
        #endif
    }

    private func handleConnect() {
        let cleanToken = tokenInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanToken.isEmpty else { return }

        isConnecting = true
        errorMessage = nil

        Task {
            let success = await gitHubService.login(token: cleanToken)
            if success {
                await gitHubService.fetchUserRepositories()
                await MainActor.run {
                    gitHubService.syncReposToSwiftData(context: modelContext, existingProjects: projects)
                    ProjectRepo.cleanupDuplicates(in: modelContext, projects: projects)
                }
                await SyncCoordinatorService.shared.syncAll(context: modelContext)
                await MainActor.run {
                    dismiss()
                }
            } else {
                await MainActor.run {
                    isConnecting = false
                    errorMessage = gitHubService.errorMessage ?? "Μη έγκυρο Personal Access Token. Ελέγξτε αν είναι έγκυρο και αν έχει δικαιώματα repo, user και gist."
                }
            }
        }
    }
}
