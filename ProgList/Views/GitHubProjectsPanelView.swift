//
//  GitHubProjectsPanelView.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct GitHubProjectsPanelView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var savedRepos: [ProjectRepo]

    @AppStorage("userFullName") private var fullName: String = ""
    @AppStorage("userHandle") private var userHandle: String = ""
    @AppStorage(LLMBridgeService.globalSettingKey) private var isAIGloballyEnabled: Bool = true

    @Bindable private var gitHubService = GitHubService.shared

    public init() {}

    private var linkedSavedGitHubRepos: [ProjectRepo] {
        let linked = savedRepos.filter({ !$0.isLocal && $0.isLinked })
        guard (gitHubService.isAuthenticated && !gitHubService.accounts.isEmpty) || !linked.isEmpty else {
            return []
        }
        var seen = Set<String>()
        var unique: [ProjectRepo] = []
        for p in linked {
            let key = p.canonicalKey
            if !seen.contains(key) {
                seen.insert(key)
                unique.append(p)
            }
        }
        return unique
    }

    private var reposCountBadgeText: String {
        let savedCount = linkedSavedGitHubRepos.count
        let totalCount = max(gitHubService.userRepos.count, savedRepos.filter { !$0.isLocal }.count)
        if !gitHubService.isAuthenticated && savedCount == 0 && totalCount == 0 {
            return "0/0"
        }
        return "\(savedCount)/\(totalCount)"
    }

    private var activeAccount: GitHubAccount? {
        gitHubService.activeAccount ?? gitHubService.accounts.first
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header Summary Card
                accountSummaryCard

                // Subsection 1: GitHub Repositories Card
                NavigationLink(value: SideMenuRoute.gitHubRepos()) {
                    subsectionCard(
                        iconName: "folder.badge.gearshape",
                        iconColor: .blue,
                        title: "GitHub Repositories",
                        subtitle: "Επιλογή, αναζήτηση και διαχείριση των repositories που συνδέονται με τις εργασίες σας.",
                        badgeText: LocalizedStringKey(reposCountBadgeText),
                        badgeColor: .blue
                    )
                }
                .buttonStyle(.plain)

                // Subsection 2: Ρυθμίσεις & AI Export Card
                NavigationLink(value: SideMenuRoute.gitHubSettings) {
                    subsectionCard(
                        iconName: "sparkles",
                        iconColor: .purple,
                        title: "Ρυθμίσεις & AI Export",
                        subtitle: "Διαχείριση συνδέσεων GitHub, εναλλαγή λογαριασμών και καθολικός/ανά-repo έλεγχος AI & LLM.",
                        badgeText: isAIGloballyEnabled ? "AI Ενεργό" : "AI Ανενεργό",
                        badgeColor: isAIGloballyEnabled ? .purple : .red
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(16)
        }
        .navigationTitle("GitHub Projects Panel")
    }

    // MARK: - Account Summary Card
    private var accountSummaryCard: some View {
        HStack(spacing: 14) {
            if let active = activeAccount, gitHubService.isAuthenticated {
                let safeHandle = active.username
                let safeName = active.name ?? active.username
                let avatarUrl = active.avatarUrl ?? "https://github.com/\(safeHandle).png"

                AsyncImage(url: URL(string: avatarUrl)) { image in
                    image.resizable()
                         .aspectRatio(contentMode: .fill)
                         .frame(width: 48, height: 48)
                         .clipShape(Circle())
                } placeholder: {
                    ZStack {
                        Circle()
                            .fill(Color.blue.opacity(0.15))
                            .frame(width: 48, height: 48)
                        GitHubLogoShape()
                            .fill(Color.blue)
                            .frame(width: 22, height: 22)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(safeName.uppercased())
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)

                        Text("Συνδεδεμένο")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.15))
                            .foregroundColor(.green)
                            .clipShape(Capsule())
                    }

                    Text("@\(safeHandle)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if gitHubService.accounts.count > 1 {
                    HStack(spacing: 4) {
                        Image(systemName: "person.2.fill")
                            .font(.caption2)
                        Text("\(gitHubService.accounts.count) Accounts")
                            .font(.caption2)
                            .fontWeight(.semibold)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.secondary.opacity(0.12))
                    .foregroundColor(.secondary)
                    .clipShape(Capsule())
                }
            } else {
                ZStack {
                    Circle()
                        .fill(Color.secondary.opacity(0.15))
                        .frame(width: 48, height: 48)
                    GitHubLogoShape()
                        .fill(Color.primary)
                        .frame(width: 24, height: 24)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("GitHub")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)

                    Text("Μη συνδεδεμένος")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                NavigationLink(value: SideMenuRoute.gitHubSettings) {
                    Text("Σύνδεση")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background(Color.adaptiveCardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.adaptiveCardBorder, lineWidth: 1)
        )
    }

    // MARK: - Subsection Card Builder
    @ViewBuilder
    private func subsectionCard(
        iconName: String,
        iconColor: Color,
        title: LocalizedStringKey,
        subtitle: LocalizedStringKey,
        badgeText: LocalizedStringKey,
        badgeColor: Color
    ) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(iconColor.opacity(0.12))
                    .frame(width: 46, height: 46)

                Image(systemName: iconName)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(iconColor)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(title)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)

                    Text(badgeText)
                        .font(.caption2)
                        .fontWeight(.bold)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(badgeColor.opacity(0.15))
                        .foregroundColor(badgeColor)
                        .clipShape(Capsule())
                }

                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.secondary.opacity(0.7))
        }
        .padding(16)
        .background(Color.adaptiveCardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.adaptiveCardBorder, lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

#Preview {
    NavigationStack {
        GitHubProjectsPanelView()
    }
}
