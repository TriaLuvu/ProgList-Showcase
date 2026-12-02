//
//  GitHubView.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct GitHubView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var savedRepos: [ProjectRepo]

    @AppStorage("userFullName") private var fullName: String = ""
    @AppStorage("userHandle") private var userHandle: String = ""
    @AppStorage("userAvatarColorHex") private var avatarColorHex: String = "blue"
    @AppStorage("userAvatarImageData") private var customAvatarData: Data = Data()

    @Bindable private var gitHubService = GitHubService.shared

    @State private var showTokenLoginSheet: Bool = false
    @State private var showWebLoginSheet: Bool = false
    @State private var showAddByUsernameAlert: Bool = false
    @State private var newUsernameInput: String = ""
    @State private var showAddByTokenAlert: Bool = false
    @State private var newTokenInput: String = ""
    @State private var accountToDisconnect: GitHubAccount? = nil
    @State private var showDisconnectConfirmAlert: Bool = false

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

    public var body: some View {
        Group {
            if gitHubService.isAuthenticated && gitHubService.accounts.count > 1 {
                multiAccountView
            } else if gitHubService.isAuthenticated, let singleAccount = gitHubService.activeAccount ?? gitHubService.accounts.first {
                singleAccountView(account: singleAccount)
            } else if gitHubService.isAuthenticated {
                legacySingleAccountView
            } else {
                notSignedInView
            }
        }
        .navigationTitle("GitHub")
        .sheet(isPresented: $showTokenLoginSheet) {
            GitHubTokenLoginSheet()
        }
        .sheet(isPresented: $showWebLoginSheet) {
            GitHubWebLoginSheet()
        }
        .alert("Προσθήκη Λογαριασμού GitHub", isPresented: $showAddByUsernameAlert) {
            TextField("username ή organization", text: $newUsernameInput)
            Button("Προσθήκη") {
                let clean = newUsernameInput.trimmingCharacters(in: .whitespacesAndNewlines)
                if !clean.isEmpty {
                    Task {
                        _ = await gitHubService.addAccountByUsername(clean, context: modelContext, existingProjects: savedRepos)
                        newUsernameInput = ""
                    }
                }
            }
            Button("Ακύρωση", role: .cancel) {
                newUsernameInput = ""
            }
        } message: {
            Text("Εισάγετε το username του λογαριασμού GitHub που θέλετε να προσθέσετε.")
        }
        .alert("Σύνδεση με Personal Access Token (PAT)", isPresented: $showAddByTokenAlert) {
            SecureField("ghp_...", text: $newTokenInput)
            Button("Σύνδεση") {
                let clean = newTokenInput.trimmingCharacters(in: .whitespacesAndNewlines)
                if !clean.isEmpty {
                    Task {
                        let success = await gitHubService.login(token: clean)
                        if success {
                            await gitHubService.fetchUserRepositories()
                            await MainActor.run {
                                gitHubService.syncReposToSwiftData(context: modelContext, existingProjects: savedRepos)
                                ProjectRepo.cleanupDuplicates(in: modelContext, projects: savedRepos)
                                NotificationCenter.default.post(name: Notification.Name("GitHubAccountsChanged"), object: nil)
                                NotificationCenter.default.post(name: Notification.Name("GitHubReposUpdated"), object: nil)
                            }
                            await SyncCoordinatorService.shared.syncAll(context: modelContext)
                        }
                        newTokenInput = ""
                    }
                }
            }
            Button("Ακύρωση", role: .cancel) {
                newTokenInput = ""
            }
        } message: {
            Text("Εισάγετε ένα έγκυρο Personal Access Token με δικαιώματα repo και user.")
        }
        .alert("Αποσύνδεση Λογαριασμού GitHub", isPresented: $showDisconnectConfirmAlert) {
            Button("Αποσύνδεση", role: .destructive) {
                if let account = accountToDisconnect {
                    Task {
                        await gitHubService.removeAccount(id: account.id, context: modelContext)
                        ProjectRepo.cleanupDuplicates(in: modelContext, projects: savedRepos)
                    }
                } else {
                    gitHubService.logout(context: modelContext)
                    ProjectRepo.cleanupDuplicates(in: modelContext, projects: savedRepos)
                }
            }
            Button("Ακύρωση", role: .cancel) {}
        } message: {
            if let account = accountToDisconnect {
                Text("Είστε βέβαιοι ότι θέλετε να αποσυνδέσετε τον λογαριασμό @\(account.username) από το ProgList;")
            } else {
                Text("Είστε βέβαιοι ότι θέλετε να αποσυνδεθείτε από το GitHub; Τα μη-τοπικά repositories θα εκκαθαριστούν.")
            }
        }
        .onAppear {
            ProjectRepo.cleanupDuplicates(in: modelContext, projects: savedRepos)
            gitHubService.sanitizeAccounts()
            if gitHubService.isAuthenticated {
                Task {
                    await gitHubService.fetchAuthenticatedUser()
                    await gitHubService.fetchUserRepositories()
                    await MainActor.run {
                        gitHubService.syncReposToSwiftData(context: modelContext, existingProjects: savedRepos)
                        ProjectRepo.cleanupDuplicates(in: modelContext, projects: savedRepos)
                    }
                }
            }
        }
    }

    // MARK: - Multi-Account Selection View
    private var multiAccountView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                tokenExpiredAlertBanner
                // Section: Unified Accounts Card
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Συνδεδεμένοι Λογαριασμοί")
                            .font(.headline)
                            .foregroundColor(.secondary)

                        Spacer()

                        Text("\(gitHubService.accounts.count)")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.12))
                            .foregroundColor(.secondary)
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, 4)

                    VStack(spacing: 0) {
                        ForEach(Array(gitHubService.accounts.enumerated()), id: \.element.id) { idx, account in
                            let isActive = (account.id == (gitHubService.activeAccountId ?? "").lowercased())
                            UnifiedGitHubAccountRow(
                                account: account,
                                isActive: isActive,
                                onActivate: {
                                    Task {
                                        await gitHubService.switchAccount(to: account.id)
                                    }
                                }
                            )

                            if idx < gitHubService.accounts.count - 1 {
                                Divider()
                                    .padding(.leading, 64)
                            }
                        }

                        Divider()

                        // Add new account row
                        HStack {
                            Button {
                                if GitHubOAuthService.shared.isConfigured {
                                    GitHubOAuthService.shared.startOAuthFlow(context: modelContext)
                                } else {
                                    showWebLoginSheet = true
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(.blue)
                                        .font(.subheadline)
                                    Text("Προσθήκη Λογαριασμού GitHub")
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                        .foregroundColor(.blue)
                                }
                            }
                            .buttonStyle(.plain)

                            Spacer()

                            Menu {
                                Button {
                                    showAddByTokenAlert = true
                                } label: {
                                    Label("Σύνδεση με Token (PAT)", systemImage: "key.fill")
                                }
                                Button {
                                    showAddByUsernameAlert = true
                                } label: {
                                    Label("Προσθήκη με Username", systemImage: "person.crop.circle")
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(.plain)
                            .menuIndicator(.hidden)
                        }
                        .padding(14)
                    }
                    .background(Color.adaptiveCardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.adaptiveCardBorder, lineWidth: 1)
                    )
                }

                // AI & LLM Settings Card
                GitHubLLMSettingsCard()

                // GitHub Issues Settings Card
                GitHubIssuesSettingsCard()
            }
            .padding(16)
        }
    }

    // MARK: - Single Account View (When only 1 account exists)
    private func singleAccountView(account: GitHubAccount) -> some View {
        let safeHandle: String = {
            if account.username.lowercased() != "user" { return account.username }
            if let login = gitHubService.currentUser?.login, !login.isEmpty, login.lowercased() != "user" { return login }
            return "github_user"
        }()
        let safeName: String = {
            if let n = account.name, !n.isEmpty, n.lowercased() != "user" { return n }
            if account.username.lowercased() != "user" { return account.username }
            if let n = gitHubService.currentUser?.name, !n.isEmpty, n.lowercased() != "user" { return n }
            return safeHandle
        }()

        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                tokenExpiredAlertBanner
                // Card layout
                VStack(alignment: .leading, spacing: 8) {
                    Text("Συνδεδεμένος Λογαριασμός")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 4)

                    VStack(spacing: 0) {
                        // User Info Row
                        HStack(spacing: 14) {
                            accountAvatar(for: account, size: 46)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(safeName.uppercased())
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.primary)

                                Text("@\(safeHandle)")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            Button(role: .destructive) {
                                accountToDisconnect = account
                                showDisconnectConfirmAlert = true
                            } label: {
                                Text("Αποσύνδεση")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.red)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.red.opacity(0.1))
                                    .cornerRadius(8)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(16)

                        if account.isWebSession || !gitHubService.hasValidPAT(forAccount: account) {
                            Button {
                                showTokenLoginSheet = true
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "key.fill")
                                        .foregroundColor(.orange)
                                        .font(.subheadline)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Σύνδεση με Personal Access Token (PAT)")
                                            .font(.caption)
                                            .fontWeight(.bold)
                                            .foregroundColor(.primary)
                                        Text("Απαιτείται για αυτόματη δημιουργία Issues & συγχρονισμό")
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                .padding(10)
                                .background(Color.orange.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(Color.orange.opacity(0.3), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 12)
                        }

                        Divider()
                            .padding(.leading, 16)

                        // GitHub Repositories Link Row
                        NavigationLink(value: SideMenuRoute.gitHubRepos(accountOwner: account.username)) {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color.blue.opacity(0.12))
                                        .frame(width: 40, height: 40)

                                    Image(systemName: "folder.badge.gearshape")
                                        .font(.title2)
                                        .foregroundColor(.blue)
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("GitHub Repositories")
                                        .font(.headline)
                                        .fontWeight(.bold)
                                        .foregroundColor(.primary)

                                    Text("Διαχείριση και επιλογή repositories")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                HStack(spacing: 4) {
                                    Text(reposCountBadgeText)
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.secondary)

                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.secondary.opacity(0.7))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.secondary.opacity(0.12))
                                .clipShape(Capsule())
                            }
                            .padding(16)
                        }
                        .buttonStyle(.plain)
                    }
                    .background(Color.adaptiveCardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.adaptiveCardBorder, lineWidth: 1)
                    )
                }

                // AI & LLM Settings Card
                GitHubLLMSettingsCard(accountFilter: account.username)

                // GitHub Issues Settings Card
                GitHubIssuesSettingsCard(accountFilter: account.username)
            }
            .padding(16)
        }
    }

    // MARK: - Legacy Single Account View
    private var legacySingleAccountView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Συνδεδεμένος Λογαριασμός")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 4)

                    VStack(spacing: 0) {
                        HStack(spacing: 14) {
                            AsyncImage(url: URL(string: gitHubService.currentUser?.avatarUrl ?? "")) { image in
                                image.resizable()
                                     .aspectRatio(contentMode: .fill)
                                     .frame(width: 46, height: 46)
                                     .clipShape(Circle())
                            } placeholder: {
                                Image(systemName: "person.circle.fill")
                                    .resizable()
                                    .frame(width: 46, height: 46)
                                    .foregroundColor(.secondary)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(gitHubService.currentUser?.name?.uppercased() ?? "GITHUB USER")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.primary)

                                Text("@\(gitHubService.currentUser?.login ?? "user")")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            Button(role: .destructive) {
                                accountToDisconnect = nil
                                showDisconnectConfirmAlert = true
                            } label: {
                                Text("Αποσύνδεση")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.red)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.red.opacity(0.1))
                                    .cornerRadius(8)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(16)

                        Divider()
                            .padding(.leading, 16)

                        NavigationLink(value: SideMenuRoute.gitHubRepos()) {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color.blue.opacity(0.12))
                                        .frame(width: 40, height: 40)

                                    Image(systemName: "folder.badge.gearshape")
                                        .font(.title2)
                                        .foregroundColor(.blue)
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("GitHub Repositories")
                                        .font(.headline)
                                        .fontWeight(.bold)
                                        .foregroundColor(.primary)

                                    Text("Διαχείριση και επιλογή repositories")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                HStack(spacing: 4) {
                                    Text(reposCountBadgeText)
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.secondary)

                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.secondary.opacity(0.7))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.secondary.opacity(0.12))
                                .clipShape(Capsule())
                            }
                            .padding(16)
                        }
                        .buttonStyle(.plain)
                    }
                    .background(Color.adaptiveCardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.adaptiveCardBorder, lineWidth: 1)
                    )
                }

                // AI & LLM Settings Card
                GitHubLLMSettingsCard()

                // GitHub Issues Settings Card
                GitHubIssuesSettingsCard()
            }
            .padding(16)
        }
    }

    // MARK: - Not Signed In View
    private var notSignedInView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Σύνδεση GitHub")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 4)

                    VStack(spacing: 0) {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Συνδεθείτε με τον λογαριασμό σας στο GitHub για αυτόματο συγχρονισμό repositories και εργασιών.")
                                .font(.subheadline)
                                .foregroundColor(.secondary)

                            GitHubConnectButton(title: "Connect to GitHub") {
                                showTokenLoginSheet = true
                            }

                            Menu {
                                Button {
                                    showAddByTokenAlert = true
                                } label: {
                                    Label("Σύνδεση με Personal Access Token (PAT)", systemImage: "key.fill")
                                }
                                Button {
                                    showAddByUsernameAlert = true
                                } label: {
                                    Label("Προσθήκη με GitHub Username", systemImage: "person.crop.circle")
                                }
                            } label: {
                                HStack {
                                    Image(systemName: "ellipsis.circle")
                                    Text("Εναλλακτικοί τρόποι σύνδεσης (Token / Username)...")
                                }
                                .font(.subheadline)
                                .foregroundColor(.blue)
                            }
                            .buttonStyle(.plain)
                            .menuIndicator(.hidden)
                            .padding(.top, 4)

                            if let error = gitHubService.errorMessage {
                                Text(error)
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }
                        .padding(20)
                    }
                    .background(Color.adaptiveCardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.adaptiveCardBorder, lineWidth: 1)
                    )
                }

                // AI & LLM Settings Card (allows toggling AI even before GitHub sign in)
                GitHubLLMSettingsCard()

                // GitHub Issues Settings Card (allows toggling issues even before GitHub sign in)
                GitHubIssuesSettingsCard()
            }
            .padding(16)
        }
    }

    @ViewBuilder
    private var tokenExpiredAlertBanner: some View {
        if gitHubService.isTokenExpired || !gitHubService.expiredAccountUsernames.isEmpty {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)
                    .font(.title3)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Η σύνδεση GitHub απαιτεί επαλήθευση (401)")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)

                    Text("Το GitHub token έχει ανακληθεί ή λήξει. Εισάγετε ένα Personal Access Token (PAT) για άμεση επαναφορά και πλήρη συγχρονισμό των issues.")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Button {
                        showTokenLoginSheet = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "key.fill")
                            Text("Σύνδεση με Personal Access Token (PAT)")
                        }
                        .font(.caption.weight(.bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.blue)
                        .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }

                Spacer()
            }
            .padding(14)
            .background(Color.orange.opacity(0.12))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.orange.opacity(0.3), lineWidth: 1)
            )
        }
    }

    // MARK: - Helper Avatar View
    private func accountAvatar(for account: GitHubAccount, size: CGFloat) -> some View {
        let safeHandle = (account.username.lowercased() != "user") ? account.username : (gitHubService.currentUser?.login ?? userHandle)
        let safeName = ((account.name ?? account.username).lowercased() != "user") ? (account.name ?? account.username) : fullName
        let avatarUrl: String? = {
            if account.username.lowercased() != "user", let url = account.avatarUrl, !url.contains("/User.png") {
                return url
            }
            if let currentUrl = gitHubService.currentUser?.avatarUrl, !currentUrl.contains("/User.png") {
                return currentUrl
            }
            return "https://github.com/\(safeHandle).png"
        }()

        return AsyncImage(url: URL(string: avatarUrl ?? "https://github.com/\(safeHandle).png")) { image in
            image.resizable()
                 .aspectRatio(contentMode: .fill)
                 .frame(width: size, height: size)
                 .clipShape(Circle())
        } placeholder: {
            UserAvatarView(
                size: size,
                fullName: safeName,
                colorHex: "blue"
            )
        }
    }
}

// MARK: - Account Detail Settings View (Exact matching design as requested)
public struct GitHubAccountDetailSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var savedRepos: [ProjectRepo]
    @Bindable private var gitHubService = GitHubService.shared

    let account: GitHubAccount
    @State private var showSignOutConfirm: Bool = false

    public init(account: GitHubAccount) {
        self.account = account
    }

    private var isActiveAccount: Bool {
        account.id == (gitHubService.activeAccountId ?? "").lowercased()
    }

    private var accountReposCountBadgeText: String {
        var seen = Set<String>()
        var unique: [ProjectRepo] = []
        for p in savedRepos.filter({ !$0.isLocal && $0.isLinked }) {
            let key = p.canonicalKey
            if !seen.contains(key) {
                seen.insert(key)
                unique.append(p)
            }
        }
        let accountSavedCount = unique.filter {
            $0.owner.lowercased() == account.username.lowercased() || $0.fullName.lowercased().hasPrefix("\(account.username.lowercased())/")
        }.count
        let totalCount = max(
            accountSavedCount,
            gitHubService.userRepos.filter {
                $0.owner.login.lowercased() == account.username.lowercased() || $0.fullName.lowercased().hasPrefix("\(account.username.lowercased())/")
            }.count
        )
        return "\(accountSavedCount)/\(totalCount)"
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Exact Card layout as original GitHub panel
                VStack(alignment: .leading, spacing: 8) {
                    Text("Στοιχεία Λογαριασμού")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 4)

                    VStack(spacing: 0) {
                        // User Info Row
                        HStack(spacing: 14) {
                            AsyncImage(url: URL(string: account.avatarUrl ?? "https://github.com/\(account.username).png")) { image in
                                image.resizable()
                                     .aspectRatio(contentMode: .fill)
                                     .frame(width: 46, height: 46)
                                     .clipShape(Circle())
                            } placeholder: {
                                UserAvatarView(
                                    size: 46,
                                    fullName: account.name ?? account.username,
                                    colorHex: "blue"
                                )
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text((account.name ?? account.username).uppercased())
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.primary)

                                Text("@\(account.username)")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            Button(role: .destructive) {
                                showSignOutConfirm = true
                            } label: {
                                Text("Αποσύνδεση")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.red)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.red.opacity(0.1))
                                    .cornerRadius(8)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(16)

                        Divider()
                            .padding(.leading, 16)

                        // GitHub Repositories Link Row
                        NavigationLink(value: SideMenuRoute.gitHubRepos(accountOwner: account.username)) {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color.blue.opacity(0.12))
                                        .frame(width: 40, height: 40)

                                    Image(systemName: "folder.badge.gearshape")
                                        .font(.title2)
                                        .foregroundColor(.blue)
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("GitHub Repositories")
                                        .font(.headline)
                                        .fontWeight(.bold)
                                        .foregroundColor(.primary)

                                    Text("Διαχείριση και επιλογή repositories")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                HStack(spacing: 4) {
                                    Text(accountReposCountBadgeText)
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.secondary)

                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.secondary.opacity(0.7))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.secondary.opacity(0.12))
                                .clipShape(Capsule())
                            }
                            .padding(16)
                        }
                        .buttonStyle(.plain)
                    }
                    .background(Color.adaptiveCardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.adaptiveCardBorder, lineWidth: 1)
                    )
                }

                // AI & LLM Settings Card for this account
                GitHubLLMSettingsCard(accountFilter: account.username)

                // GitHub Issues Settings Card for this account
                GitHubIssuesSettingsCard(accountFilter: account.username)

                // If not currently active, offer quick switch
                if !isActiveAccount {
                    Button {
                        Task {
                            await gitHubService.switchAccount(to: account.id)
                        }
                    } label: {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Ορισμός ως Ενεργός Λογαριασμός")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .navigationTitle("Ρυθμίσεις @\(account.username)")
        .alert("Αποσύνδεση Λογαριασμού", isPresented: $showSignOutConfirm) {
            Button("Αποσύνδεση", role: .destructive) {
                Task {
                    await gitHubService.removeAccount(id: account.id, context: modelContext)
                    dismiss()
                }
            }
            Button("Ακύρωση", role: .cancel) {}
        } message: {
            Text("Είστε βέβαιοι ότι θέλετε να αποσυνδέσετε τον λογαριασμό @\(account.username) από το ProgList;")
        }
    }
}

// MARK: - GitHub Account Avatar View
public struct GitHubAccountAvatarView: View {
    let account: GitHubAccount
    let size: CGFloat

    public init(account: GitHubAccount, size: CGFloat = 40) {
        self.account = account
        self.size = size
    }

    public var body: some View {
        let safeHandle = (account.username.lowercased() != "user") ? account.username : "github_user"
        let safeName = ((account.name ?? account.username).lowercased() != "user") ? (account.name ?? account.username) : safeHandle
        let hasValidAvatar = (account.username.lowercased() != "user") && (account.avatarUrl.map { !$0.contains("/User.png") } ?? false)
        let avatarUrl = hasValidAvatar ? account.avatarUrl : "https://github.com/\(safeHandle).png"

        AsyncImage(url: URL(string: avatarUrl ?? "https://github.com/\(safeHandle).png")) { image in
            image.resizable()
                 .aspectRatio(contentMode: .fill)
                 .frame(width: size, height: size)
                 .clipShape(Circle())
        } placeholder: {
            UserAvatarView(
                size: size,
                fullName: safeName,
                colorHex: "blue"
            )
        }
    }
}

// MARK: - Unified GitHub Account Row
public struct UnifiedGitHubAccountRow: View {
    let account: GitHubAccount
    let isActive: Bool
    let onActivate: () -> Void

    public init(account: GitHubAccount, isActive: Bool, onActivate: @escaping () -> Void) {
        self.account = account
        self.isActive = isActive
        self.onActivate = onActivate
    }

    public var body: some View {
        HStack(spacing: 12) {
            GitHubAccountAvatarView(account: account, size: 40)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(account.name ?? account.username)
                        .font(.headline)
                        .foregroundColor(.primary)

                    if isActive {
                        Text("Ενεργός")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.15))
                            .foregroundColor(.green)
                            .clipShape(Capsule())
                    }
                }

                Text("@\(account.username)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Spacer()

            if !isActive {
                Button(action: onActivate) {
                    Text("Ενεργοποίηση")
                        .font(.caption)
                        .fontWeight(.medium)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.blue.opacity(0.12))
                        .foregroundColor(.blue)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            NavigationLink(value: SideMenuRoute.gitHubAccountDetail(account)) {
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.secondary.opacity(0.6))
                    .padding(6)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

// MARK: - Account Active Selection Row (Step 1)
public struct AccountActiveSelectionRow: View {
    let account: GitHubAccount
    let isActive: Bool
    let onSelect: () -> Void

    public init(account: GitHubAccount, isActive: Bool, onSelect: @escaping () -> Void) {
        self.account = account
        self.isActive = isActive
        self.onSelect = onSelect
    }

    public var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                GitHubAccountAvatarView(account: account, size: 42)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(account.name ?? account.username)
                            .font(.headline)
                            .foregroundColor(.primary)

                        if isActive {
                            Text("ΕΝΕΡΓΟ")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.green.opacity(0.15))
                                .foregroundColor(.green)
                                .clipShape(Capsule())
                        }
                    }

                    Text("@\(account.username)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Image(systemName: isActive ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundColor(isActive ? .green : .secondary.opacity(0.5))
            }
            .padding(12)
            .background(isActive ? Color.green.opacity(0.06) : Color.secondary.opacity(0.06))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isActive ? Color.green.opacity(0.35) : Color.clear, lineWidth: 1.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Account Settings Selection Row (Step 2)
public struct AccountSettingsSelectionRow: View {
    let account: GitHubAccount
    let isActive: Bool

    public init(account: GitHubAccount, isActive: Bool) {
        self.account = account
        self.isActive = isActive
    }

    public var body: some View {
        NavigationLink(value: SideMenuRoute.gitHubAccountDetail(account)) {
            HStack(spacing: 12) {
                GitHubAccountAvatarView(account: account, size: 42)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(account.name ?? account.username)
                            .font(.headline)
                            .foregroundColor(.primary)

                        if isActive {
                            Text("Ενεργό")
                                .font(.caption2)
                                .fontWeight(.medium)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.blue.opacity(0.12))
                                .foregroundColor(.blue)
                                .clipShape(Capsule())
                        }
                    }

                    Text("Ρυθμίσεις @\(account.username)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                HStack(spacing: 6) {
                    Image(systemName: "gearshape")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.secondary.opacity(0.7))
                }
            }
            .padding(12)
            .background(Color.secondary.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        GitHubView()
    }
}

