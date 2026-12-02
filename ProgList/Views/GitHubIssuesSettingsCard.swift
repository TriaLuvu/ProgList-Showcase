//
//  GitHubIssuesSettingsCard.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct GitHubIssuesSettingsCard: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var savedRepos: [ProjectRepo]

    @AppStorage(GitHubIssueService.globalSettingKey) private var isGloballyEnabled: Bool = true
    @State private var refreshID: UUID = UUID()

    public let accountFilter: String?

    public init(accountFilter: String? = nil) {
        self.accountFilter = accountFilter
    }

    /// Deduplicated list of repositories to display (only connected / linked repos with fallback to all GitHub repos)
    private var displayRepos: [ProjectRepo] {
        guard GitHubService.shared.isAuthenticated && !GitHubService.shared.accounts.isEmpty else {
            return []
        }
        var seen = Set<String>()
        var unique: [ProjectRepo] = []
        let sourceRepos: [ProjectRepo]

        if let filter = accountFilter?.lowercased(), !filter.isEmpty {
            let linked = savedRepos.filter {
                !$0.isLocal && $0.isLinked && ($0.owner.lowercased() == filter || $0.fullName.lowercased().hasPrefix("\(filter)/"))
            }
            if !linked.isEmpty {
                sourceRepos = linked
            } else {
                sourceRepos = savedRepos.filter {
                    !$0.isLocal && ($0.owner.lowercased() == filter || $0.fullName.lowercased().hasPrefix("\(filter)/"))
                }
            }
        } else {
            let linked = savedRepos.filter { !$0.isLocal && $0.isLinked }
            sourceRepos = !linked.isEmpty ? linked : savedRepos.filter { !$0.isLocal }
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
                Image(systemName: "exclamationmark.bubble.fill")
                    .foregroundColor(.blue)
                    .font(.title3)

                Text("GitHub Issues Ρυθμίσεις")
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
                        .background(Color.blue.opacity(0.15))
                        .foregroundColor(.blue)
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

            Text("Διαχειριστείτε τη δυνατότητα αυτόματης δημιουργίας GitHub Issues για τις νέες και υπάρχουσες εργασίες σας.")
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
                                    .fill(Color.blue.opacity(0.15))
                                    .frame(width: 32, height: 32)
                                Image(systemName: "exclamationmark.bubble")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.blue)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Γενική Ενεργοποίηση GitHub Issues")
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.primary)

                                Text("Απενεργοποίηση για πλήρη αναστολή της δημιουργίας issues σε όλα τα projects.")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .tint(.blue)
                    .padding(14)
                    .onChange(of: isGloballyEnabled) { _, newValue in
                        GitHubIssueService.isGloballyEnabled = newValue
                        refreshID = UUID()
                    }
                }

                // Per-Repository Toggles Section
                if isGloballyEnabled {
                    Divider()
                        .padding(.horizontal, 14)

                    VStack(alignment: .leading, spacing: 12) {
                        // Header with stats
                        HStack(alignment: .center) {
                            Text("Διαθεσιμότητα ανά Repository")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)

                            Spacer()

                            Text("\(displayRepos.filter { GitHubIssueService.isIssueCreationEnabled(forRepo: $0.fullName) }.count)/\(displayRepos.count) ενεργά")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                        }
                        .padding(.horizontal, 14)
                        .padding(.top, 12)

                        // Dedicated Full-Width Bulk Action Buttons
                        HStack(spacing: 10) {
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                    var names = displayRepos.map { $0.fullName }
                                    if names.isEmpty {
                                        names = savedRepos.filter { !$0.isLocal }.map { $0.fullName }
                                    }
                                    if names.isEmpty {
                                        names = GitHubService.shared.userRepos.map { $0.fullName }
                                    }
                                    GitHubIssueService.setAllIssueCreationEnabled(true, forRepoFullNames: names)
                                    NotificationCenter.default.post(name: .gitHubIssueSettingsChanged, object: nil)
                                    refreshID = UUID()
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 13, weight: .bold))
                                    Text("Όλα Ενεργά")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(Color.blue.opacity(0.14))
                                .foregroundColor(.blue)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                            .help("Ενεργοποίηση αυτόματης δημιουργίας GitHub Issues σε όλα τα repositories")

                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                    var names = displayRepos.map { $0.fullName }
                                    if names.isEmpty {
                                        names = savedRepos.filter { !$0.isLocal }.map { $0.fullName }
                                    }
                                    if names.isEmpty {
                                        names = GitHubService.shared.userRepos.map { $0.fullName }
                                    }
                                    GitHubIssueService.setAllIssueCreationEnabled(false, forRepoFullNames: names)
                                    NotificationCenter.default.post(name: .gitHubIssueSettingsChanged, object: nil)
                                    refreshID = UUID()
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 13, weight: .bold))
                                    Text("Όλα Ανενεργά")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(Color.secondary.opacity(0.14))
                                .foregroundColor(.secondary)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                            .help("Απενεργοποίηση αυτόματης δημιουργίας GitHub Issues σε όλα τα repositories")
                        }
                        .padding(.horizontal, 14)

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

                        Text("Η δημιουργία GitHub Issues είναι πλήρως ανενεργή για όλα τα repositories και tasks.")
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
        .onReceive(NotificationCenter.default.publisher(for: .gitHubIssueSettingsChanged)) { _ in
            refreshID = UUID()
        }
    }

    @ViewBuilder
    private func repoRow(_ repo: ProjectRepo) -> some View {
        let isEnabled = GitHubIssueService.isIssueCreationEnabled(forRepo: repo.fullName)

        HStack(spacing: 12) {
            Image(systemName: repo.isLocal ? "desktopcomputer" : "folder.fill")
                .foregroundColor(isEnabled ? .blue : .secondary)
                .font(.system(size: 15))
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text(repo.fullName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(isEnabled ? .primary : .secondary)
                    .lineLimit(1)

                Text(isEnabled ? "Αυτόματη δημιουργία issues: Ενεργή" : "Αυτόματη δημιουργία issues: Ανενεργή")
                    .font(.caption2)
                    .foregroundColor(isEnabled ? .blue : .secondary)
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { GitHubIssueService.isIssueCreationEnabled(forRepo: repo.fullName) },
                set: { newValue in
                    GitHubIssueService.setIssueCreationEnabled(newValue, forRepo: repo.fullName)
                    refreshID = UUID()
                }
            ))
            .labelsHidden()
            .toggleStyle(.switch)
            .tint(.blue)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(isEnabled ? Color.blue.opacity(0.04) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
