//
//  GitHubLLMSettingsCard.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct GitHubLLMSettingsCard: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var savedRepos: [ProjectRepo]

    @AppStorage(LLMBridgeService.globalSettingKey) private var isGloballyEnabled: Bool = true
    @State private var refreshID: UUID = UUID()

    public let accountFilter: String?

    public init(accountFilter: String? = nil) {
        self.accountFilter = accountFilter
    }

    /// Deduplicated list of repositories to display (only connected / linked repos)
    private var displayRepos: [ProjectRepo] {
        guard GitHubService.shared.isAuthenticated && !GitHubService.shared.accounts.isEmpty else {
            return []
        }
        var seen = Set<String>()
        var unique: [ProjectRepo] = []
        let sourceRepos: [ProjectRepo]

        if let filter = accountFilter?.lowercased(), !filter.isEmpty {
            sourceRepos = savedRepos.filter {
                !$0.isLocal && $0.isLinked && ($0.owner.lowercased() == filter || $0.fullName.lowercased().hasPrefix("\(filter)/"))
            }
        } else {
            sourceRepos = savedRepos.filter { !$0.isLocal && $0.isLinked }
        }

        for p in sourceRepos {
            let key = p.canonicalKey
            if !seen.contains(key) {
                seen.insert(key)
                unique.append(p)
            }
        }

        return unique.sorted {
            $0.fullName.localizedCaseInsensitiveCompare($1.fullName) == .orderedAscending
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header
            HStack(spacing: 8) {
                Image(systemName: "cpu.fill")
                    .foregroundColor(.purple)
                    .font(.title3)

                Text("AI / LLM Export Ρυθμίσεις")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)

                Spacer()

                if isGloballyEnabled {
                    Text("Ενεργό")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.purple.opacity(0.15))
                        .foregroundColor(.purple)
                        .clipShape(Capsule())
                } else {
                    Text("Ανενεργό Καθολικά")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.red.opacity(0.15))
                        .foregroundColor(.red)
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 4)

            Text("Διαχειριστείτε τη δυνατότητα εξαγωγής εργασιών για μοντέλα τεχνητής νοημοσύνης (Cursor, Copilot, Gemini κλπ.).")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                // Master Global Toggle Row
                VStack(alignment: .leading, spacing: 6) {
                    Toggle(isOn: $isGloballyEnabled) {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.purple.opacity(0.15))
                                    .frame(width: 32, height: 32)
                                Image(systemName: "sparkles")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.purple)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Γενική Ενεργοποίηση AI Export")
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.primary)

                                Text("Απενεργοποίηση για πλήρη αναστολή της λειτουργίας σε όλη την εφαρμογή.")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .tint(.purple)
                    .padding(14)
                    .onChange(of: isGloballyEnabled) { _, newValue in
                        LLMBridgeService.isGloballyEnabled = newValue
                        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                        refreshID = UUID()
                    }
                }

                // Per-Repository Toggles Section
                if isGloballyEnabled {
                    Divider()
                        .padding(.horizontal, 14)

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Διαθεσιμότητα ανά Repository")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)

                            Spacer()

                            Text("\(displayRepos.filter { LLMBridgeService.isAIExportEnabled(forRepo: $0.fullName) }.count)/\(displayRepos.count) ενεργά")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.top, 12)

                        if displayRepos.isEmpty {
                            HStack {
                                Image(systemName: "tray")
                                    .foregroundColor(.secondary)
                                Text("Δεν βρέθηκαν συνδεδεμένα repositories.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.horizontal, 14)
                            .padding(.bottom, 14)
                        } else {
                            VStack(spacing: 8) {
                                ForEach(displayRepos) { repo in
                                    repoRow(repo)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.bottom, 14)
                        }
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                            .font(.subheadline)

                        Text("Η εξαγωγή AI είναι πλήρως ανενεργή για όλα τα repositories και tasks.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.orange.opacity(0.08))
                }
            }
            .background(Color.adaptiveCardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.adaptiveCardBorder, lineWidth: 1)
            )
        }
        .id(refreshID)
        .onReceive(NotificationCenter.default.publisher(for: .llmSettingsChanged)) { _ in
            refreshID = UUID()
        }
    }

    @ViewBuilder
    private func repoRow(_ repo: ProjectRepo) -> some View {
        let isEnabled = LLMBridgeService.isAIExportEnabled(forRepo: repo.fullName)

        HStack(spacing: 12) {
            Image(systemName: repo.isLocal ? "desktopcomputer" : "folder.fill")
                .foregroundColor(isEnabled ? .purple : .secondary)
                .font(.system(size: 15))
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text(repo.fullName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(isEnabled ? .primary : .secondary)
                    .lineLimit(1)

                Text(isEnabled ? "Επιτρέπεται η εξαγωγή AI" : "Απαγορεύεται η εξαγωγή AI")
                    .font(.caption2)
                    .foregroundColor(isEnabled ? .secondary : .red.opacity(0.8))
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: {
                    LLMBridgeService.isAIExportEnabled(forRepo: repo.fullName)
                },
                set: { val in
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                        LLMBridgeService.setAIExportEnabled(val, forRepo: repo.fullName)
                        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                        refreshID = UUID()
                    }
                }
            ))
            .labelsHidden()
            .tint(.purple)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(isEnabled ? Color.clear : Color.red.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
