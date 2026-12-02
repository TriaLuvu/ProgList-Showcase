//
//  GitHubService.swift
//  ProgList
//

import Foundation
import SwiftUI
import Observation
import SwiftData
import WebKit

public struct GitHubUserDTO: Codable, Identifiable {
    public var id: Int?
    public var login: String
    public var name: String?
    public var avatarUrl: String?

    enum CodingKeys: String, CodingKey {
        case id
        case login
        case name
        case avatarUrl = "avatar_url"
    }
}

public struct GitHubRepositoryDTO: Codable, Identifiable {
    public var id: Int
    public var name: String
    public var fullName: String
    public var repoDescription: String?
    public var stargazersCount: Int
    public var openIssuesCount: Int
    public var defaultBranch: String
    public var owner: GitHubUserDTO
    public var pushedAt: String?
    public var updatedAt: String?

    public var lastCommitDate: Date
    public var lastActivityDate: Date

    public var canonicalKey: String {
        ProjectRepo.canonicalKey(fullName: fullName, owner: owner.login)
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case fullName = "full_name"
        case repoDescription = "description"
        case stargazersCount = "stargazers_count"
        case openIssuesCount = "open_issues_count"
        case defaultBranch = "default_branch"
        case owner
        case pushedAt = "pushed_at"
        case updatedAt = "updated_at"
    }

    private static let sharedISO8601FractionalFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private static let sharedISO8601StandardFormatter: ISO8601DateFormatter = ISO8601DateFormatter()

    private static func parseDate(from string: String?) -> Date? {
        guard let str = string else { return nil }
        return sharedISO8601FractionalFormatter.date(from: str) ?? sharedISO8601StandardFormatter.date(from: str)
    }

    public init(
        id: Int,
        name: String,
        fullName: String,
        repoDescription: String? = nil,
        stargazersCount: Int = 0,
        openIssuesCount: Int = 0,
        defaultBranch: String = "main",
        owner: GitHubUserDTO,
        pushedAt: String? = nil,
        updatedAt: String? = nil,
        lastCommitDate: Date? = nil,
        lastActivityDate: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.fullName = fullName
        self.repoDescription = repoDescription
        self.stargazersCount = stargazersCount
        self.openIssuesCount = openIssuesCount
        self.defaultBranch = defaultBranch
        self.owner = owner
        self.pushedAt = pushedAt
        self.updatedAt = updatedAt

        let parsedPushed = Self.parseDate(from: pushedAt)
        let parsedUpdated = Self.parseDate(from: updatedAt)

        let resolvedActivity = parsedPushed ?? parsedUpdated ?? Date(timeIntervalSince1970: 0)
        let resolvedCommit = parsedPushed ?? resolvedActivity

        self.lastActivityDate = lastActivityDate ?? resolvedActivity
        self.lastCommitDate = lastCommitDate ?? resolvedCommit
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(Int.self, forKey: .id)
        self.name = try container.decode(String.self, forKey: .name)
        self.fullName = try container.decode(String.self, forKey: .fullName)
        self.repoDescription = try container.decodeIfPresent(String.self, forKey: .repoDescription)
        self.stargazersCount = try container.decodeIfPresent(Int.self, forKey: .stargazersCount) ?? 0
        self.openIssuesCount = try container.decodeIfPresent(Int.self, forKey: .openIssuesCount) ?? 0
        self.defaultBranch = try container.decodeIfPresent(String.self, forKey: .defaultBranch) ?? "main"
        self.owner = try container.decode(GitHubUserDTO.self, forKey: .owner)
        self.pushedAt = try container.decodeIfPresent(String.self, forKey: .pushedAt)
        self.updatedAt = try container.decodeIfPresent(String.self, forKey: .updatedAt)

        let parsedPushed = Self.parseDate(from: self.pushedAt)
        let parsedUpdated = Self.parseDate(from: self.updatedAt)

        let resolvedActivity = parsedPushed ?? parsedUpdated ?? Date(timeIntervalSince1970: 0)
        let resolvedCommit = parsedPushed ?? resolvedActivity

        self.lastActivityDate = resolvedActivity
        self.lastCommitDate = resolvedCommit
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(fullName, forKey: .fullName)
        try container.encodeIfPresent(repoDescription, forKey: .repoDescription)
        try container.encode(stargazersCount, forKey: .stargazersCount)
        try container.encode(openIssuesCount, forKey: .openIssuesCount)
        try container.encode(defaultBranch, forKey: .defaultBranch)
        try container.encode(owner, forKey: .owner)
        try container.encodeIfPresent(pushedAt, forKey: .pushedAt)
        try container.encodeIfPresent(updatedAt, forKey: .updatedAt)
    }
}

public enum IssueDeleteResult: Sendable {
    case permanentlyDeleted
    case closed
    case failed(String)
}

public enum IssueStatusResult: Sendable {
    case exists(isOpen: Bool, state: String, stateReason: String?)
    case notModified
    case deletedOrNotFound
    case unknown
}

public struct GitHubIssueLabelDTO: Codable, Identifiable, Hashable {
    public var id: Int?
    public var name: String
    public var color: String?
    public var labelDescription: String?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case color
        case labelDescription = "description"
    }

    public init(id: Int? = nil, name: String, color: String? = nil, labelDescription: String? = nil) {
        self.id = id
        self.name = name
        self.color = color
        self.labelDescription = labelDescription
    }

    public var displayColor: Color {
        guard let hex = color?.trimmingCharacters(in: .whitespacesAndNewlines), !hex.isEmpty else {
            return .secondary
        }
        let cleanHex = hex.replacingOccurrences(of: "#", with: "")
        if cleanHex.count == 6, let intVal = UInt64(cleanHex, radix: 16) {
            let r = Double((intVal >> 16) & 0xFF) / 255.0
            let g = Double((intVal >> 8) & 0xFF) / 255.0
            let b = Double(intVal & 0xFF) / 255.0
            return Color(red: r, green: g, blue: b)
        }
        return .secondary
    }
}

public struct GitHubIssueUserDTO: Codable, Identifiable {
    public var id: Int?
    public var login: String
    public var avatarUrl: String?
    public var htmlUrl: String?

    enum CodingKeys: String, CodingKey {
        case id
        case login
        case avatarUrl = "avatar_url"
        case htmlUrl = "html_url"
    }

    public init(id: Int? = nil, login: String, avatarUrl: String? = nil, htmlUrl: String? = nil) {
        self.id = id
        self.login = login
        self.avatarUrl = avatarUrl
        self.htmlUrl = htmlUrl
    }
}

public struct GitHubIssueDTO: Codable, Identifiable {
    public var id: Int
    public var nodeId: String?
    public var number: Int
    public var title: String
    public var body: String?
    public var state: String
    public var stateReason: String?
    public var htmlUrl: String?
    public var user: GitHubIssueUserDTO?
    public var labels: [GitHubIssueLabelDTO]?
    public var comments: Int?
    public var createdAt: String?
    public var updatedAt: String?
    public var closedAt: String?

    enum CodingKeys: String, CodingKey {
        case id
        case nodeId = "node_id"
        case number
        case title
        case body
        case state
        case stateReason = "state_reason"
        case htmlUrl = "html_url"
        case user
        case labels
        case comments
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case closedAt = "closed_at"
    }
}

@Observable
public final class GitHubService {
    public static let shared = GitHubService()

    public var currentUser: GitHubUserDTO?
    public var userRepos: [GitHubRepositoryDTO] = []
    public var isLoading: Bool = false
    public var errorMessage: String?
    public var isAuthenticated: Bool = false
    public var isGuestMode: Bool = false
    public var isTokenExpired: Bool = false
    public var expiredAccountUsernames: Set<String> = []
    private let etagLock = NSLock()
    private var etagCache: [String: String] = [:]

    @MainActor
    public func markTokenExpired(forRepo repoFullName: String? = nil) {
        if let repo = repoFullName?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
            let owner = repo.split(separator: "/").first.map(String.init) ?? repo
            self.expiredAccountUsernames.insert(owner)
            if let active = activeAccount, active.username.lowercased() == owner {
                self.isTokenExpired = true
            }
        } else {
            self.isTokenExpired = true
        }
        self.errorMessage = "Η σύνδεση GitHub έληξε (Bad credentials). Απαιτείται επανασύνδεση."
    }

    @MainActor
    public func clearTokenExpired(forRepo repoFullName: String? = nil) {
        if let repo = repoFullName?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
            let owner = repo.split(separator: "/").first.map(String.init) ?? repo
            self.expiredAccountUsernames.remove(owner)
        }
        if self.expiredAccountUsernames.isEmpty {
            self.isTokenExpired = false
            self.errorMessage = nil
        }
    }

    public func getCachedETag(for key: String) -> String? {
        etagLock.lock()
        defer { etagLock.unlock() }
        return etagCache[key]
    }

    public func setCachedETag(_ etag: String?, for key: String) {
        etagLock.lock()
        defer { etagLock.unlock() }
        if let etag = etag {
            etagCache[key] = etag
        } else {
            etagCache.removeValue(forKey: key)
        }
    }

    public func clearETagCache() {
        etagLock.lock()
        defer { etagLock.unlock() }
        etagCache.removeAll()
    }

    public var accounts: [GitHubAccount] = []
    public var activeAccountId: String?

    public var activeAccount: GitHubAccount? {
        if let id = activeAccountId {
            return accounts.first { $0.id == id }
        }
        return accounts.first
    }

    public static let isConnectedKey = "proglist_github_is_connected_v1"
    private let accountsKey = "proglist_github_accounts_v1"
    private let activeAccountKey = "proglist_github_active_account_v1"

    public func saveAccounts() {
        if let data = try? JSONEncoder().encode(accounts) {
            UserDefaults.standard.set(data, forKey: accountsKey)
        } else {
            UserDefaults.standard.removeObject(forKey: accountsKey)
        }
        UserDefaults.standard.set(activeAccountId, forKey: activeAccountKey)
        let hasValidConnection = !accounts.isEmpty && (isAuthenticated || activeToken() != nil)
        UserDefaults.standard.set(hasValidConnection, forKey: Self.isConnectedKey)
    }

    public var isWebSessionOnly: Bool {
        guard let token = activeToken(), !token.isEmpty else { return false }
        return token.hasPrefix("web_session_")
    }

    /// Resolves the most appropriate GitHub token for a given repository or active account, prioritizing real Personal Access Tokens (PAT).
    public func activeToken(forRepo repoFullName: String? = nil) -> String? {
        // 1. Try account matching repo owner with a real PAT
        if let identifier = repoFullName?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !identifier.isEmpty {
            let owner: String
            if let slashIdx = identifier.firstIndex(of: "/") {
                owner = String(identifier[..<slashIdx])
            } else {
                owner = identifier
            }
            if let matched = accounts.first(where: { $0.username.lowercased() == owner }) {
                if let token = KeychainService.getToken(account: matched.keychainAccountKey),
                   !token.isEmpty, !token.hasPrefix("web_session_") {
                    return token
                }
            }
        }

        // 2. Try active account if it has a real PAT
        if let active = activeAccount {
            if let token = KeychainService.getToken(account: active.keychainAccountKey),
               !token.isEmpty, !token.hasPrefix("web_session_") {
                return token
            }
        }

        // 3. Try any stored account with a real PAT
        for acc in accounts {
            if let token = KeychainService.getToken(account: acc.keychainAccountKey),
               !token.isEmpty, !token.hasPrefix("web_session_") {
                return token
            }
        }

        // 4. Try default PAT token in Keychain (classic ghp_... / github_pat_...)
        if let defaultToken = KeychainService.getToken(),
           !defaultToken.isEmpty, !defaultToken.hasPrefix("web_session_") {
            return defaultToken
        }

        // 5. Fallback to active account web session (read-only fallback)
        if let active = activeAccount,
           let token = KeychainService.getToken(account: active.keychainAccountKey),
           !token.isEmpty {
            return token
        }

        // 6. Fallback to any account's token if available
        for acc in accounts {
            if let token = KeychainService.getToken(account: acc.keychainAccountKey), !token.isEmpty {
                return token
            }
        }

        return nil
    }

    /// Checks if a valid Personal Access Token (not a web session placeholder) is available for the given repository.
    public func hasValidPAT(forRepo repoFullName: String? = nil) -> Bool {
        if let repo = repoFullName?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
            let owner = repo.split(separator: "/").first.map(String.init) ?? repo
            if expiredAccountUsernames.contains(owner) { return false }
        } else if isTokenExpired && expiredAccountUsernames.isEmpty {
            return false
        }
        guard let token = activeToken(forRepo: repoFullName), !token.isEmpty else { return false }
        return !token.hasPrefix("web_session_")
    }

    /// Checks if a specific GitHub account has a valid Personal Access Token.
    public func hasValidPAT(forAccount account: GitHubAccount) -> Bool {
        if expiredAccountUsernames.contains(account.username.lowercased()) { return false }
        if account.isWebSession { return false }
        if let token = KeychainService.getToken(account: account.keychainAccountKey),
           !token.isEmpty, !token.hasPrefix("web_session_") {
            return true
        }
        if let defToken = KeychainService.getToken(),
           !defToken.isEmpty, !defToken.hasPrefix("web_session_") {
            return true
        }
        return false
    }

    private init() {
        // 1. Load accounts from UserDefaults
        if let data = UserDefaults.standard.data(forKey: accountsKey),
           let savedAccounts = try? JSONDecoder().decode([GitHubAccount].self, from: data) {
            self.accounts = savedAccounts.filter { $0.id != "user" && $0.username.lowercased() != "user" }
        } else {
            self.accounts = []
        }

        // Strict Opt-In Security Protocol:
        // If no accounts exist (e.g. fresh install or after explicit sign out), never restore authenticated state.
        guard !self.accounts.isEmpty else {
            self.activeAccountId = nil
            self.currentUser = nil
            self.isAuthenticated = false
            UserDefaults.standard.set(false, forKey: Self.isConnectedKey)
            return
        }

        // 2. Load activeAccountId
        let savedActive = UserDefaults.standard.string(forKey: activeAccountKey)?.lowercased()
        if let savedActive = savedActive, savedActive != "user", self.accounts.contains(where: { $0.id == savedActive }) {
            self.activeAccountId = savedActive
        } else {
            self.activeAccountId = self.accounts.first?.id
        }

        sanitizeAccounts()

        // 3. Resolve token for active account (or any saved account) from Keychain
        var resolvedToken: String? = nil
        if let active = self.activeAccount {
            resolvedToken = KeychainService.getToken(account: active.keychainAccountKey)
        }
        if (resolvedToken == nil || resolvedToken?.isEmpty == true) {
            for acc in self.accounts {
                if let tok = KeychainService.getToken(account: acc.keychainAccountKey), !tok.isEmpty {
                    resolvedToken = tok
                    self.activeAccountId = acc.id
                    break
                }
            }
        }
        if (resolvedToken == nil || resolvedToken?.isEmpty == true) {
            resolvedToken = KeychainService.getToken()
        }

        // 4. If token exists, restore authenticated state immediately so UI and checks never flicker or disconnect across updates
        if let active = self.activeAccount,
           let token = resolvedToken,
           !token.isEmpty {
            self.currentUser = GitHubUserDTO(
                id: 1,
                login: active.username,
                name: active.name ?? active.username,
                avatarUrl: active.avatarUrl ?? "https://github.com/\(active.username).png"
            )
            self.isAuthenticated = true
            UserDefaults.standard.set(true, forKey: Self.isConnectedKey)
        } else {
            self.currentUser = nil
            self.isAuthenticated = false
            UserDefaults.standard.set(false, forKey: Self.isConnectedKey)
        }
    }

    public func sanitizeAccounts() {
        var modified = false
        // Purge dummy "user" accounts
        if self.accounts.contains(where: { $0.id == "user" || $0.username.lowercased() == "user" }) {
            self.accounts.removeAll { $0.id == "user" || $0.username.lowercased() == "user" }
            modified = true
        }

        // Remove duplicates
        var unique: [GitHubAccount] = []
        var seen = Set<String>()
        for acc in accounts {
            if !seen.contains(acc.id) {
                seen.insert(acc.id)
                unique.append(acc)
            } else {
                modified = true
            }
        }
        self.accounts = unique

        if activeAccountId == "user" || activeAccountId == nil || !accounts.contains(where: { $0.id == activeAccountId }) {
            self.activeAccountId = accounts.first?.id
            modified = true
        }

        // Only maintain current user if already actively authenticated
        if self.isAuthenticated, let active = self.activeAccount {
            if self.currentUser == nil || self.currentUser?.login.lowercased() == "user" {
                self.currentUser = GitHubUserDTO(
                    id: 1,
                    login: active.username,
                    name: active.name ?? active.username,
                    avatarUrl: active.avatarUrl ?? "https://github.com/\(active.username).png"
                )
            }
        } else if !self.isAuthenticated {
            self.currentUser = nil
        }

        if modified {
            saveAccounts()
        }
    }

    @MainActor
    public func addAccountByUsername(
        _ username: String,
        context: ModelContext? = nil,
        existingProjects: [ProjectRepo] = []
    ) async -> Bool {
        let clean = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return false }

        var name = clean
        var avatarUrl = "https://github.com/\(clean).png"

        if let url = URL(string: "https://api.github.com/users/\(clean)") {
            var request = URLRequest(url: url)
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("ProgList-App", forHTTPHeaderField: "User-Agent")
            if let (data, response) = try? await URLSession.shared.data(for: request),
               let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
               let dto = try? JSONDecoder().decode(GitHubUserDTO.self, from: data) {
                if let n = dto.name, !n.isEmpty { name = n }
                if let a = dto.avatarUrl, !a.isEmpty { avatarUrl = a }
            }
        }

        let account = GitHubAccount(
            username: clean,
            name: name,
            avatarUrl: avatarUrl,
            isWebSession: true
        )

        let token = "web_session_\(clean)"
        try? KeychainService.saveToken(token, account: account.keychainAccountKey)

        if let idx = accounts.firstIndex(where: { $0.id == account.id }) {
            accounts[idx] = account
        } else {
            accounts.append(account)
        }
        activeAccountId = account.id
        self.currentUser = GitHubUserDTO(id: 1, login: clean, name: name, avatarUrl: avatarUrl)
        self.isAuthenticated = true
        self.errorMessage = nil
        UserDefaults.standard.set(true, forKey: Self.isConnectedKey)
        saveAccounts()

        await fetchUserRepositories()
        if let context = context {
            syncReposToSwiftData(context: context, existingProjects: existingProjects)
        }
        return true
    }

    @MainActor
    public func switchAccount(to id: String) async {
        let cleanId = id.lowercased()
        guard let account = accounts.first(where: { $0.id == cleanId }) else { return }
        self.activeAccountId = account.id
        self.currentUser = GitHubUserDTO(
            id: 1,
            login: account.username,
            name: account.name ?? account.username,
            avatarUrl: account.avatarUrl ?? "https://github.com/\(account.username).png"
        )
        self.isAuthenticated = true
        self.errorMessage = nil
        saveAccounts()

        // Sync legacy token key ONLY if it is a real PAT (never overwrite default PAT with web_session)
        if let token = KeychainService.getToken(account: account.keychainAccountKey),
           !token.isEmpty, !token.hasPrefix("web_session_") {
            try? KeychainService.saveToken(token)
            self.clearTokenExpired(forRepo: account.username)
        }

        await fetchUserRepositories()
    }

    @MainActor
    public func purgeGitHubRepos(context: ModelContext, forAccount accountUsername: String? = nil) {
        do {
            let descriptor = FetchDescriptor<ProjectRepo>(predicate: #Predicate { !$0.isLocal })
            let allGitHub = try context.fetch(descriptor)
            var deletedCount = 0
            for repo in allGitHub {
                if let username = accountUsername?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !username.isEmpty {
                    if repo.owner.lowercased() == username || repo.fullName.lowercased().hasPrefix("\(username)/") {
                        context.delete(repo)
                        deletedCount += 1
                    }
                } else {
                    context.delete(repo)
                    deletedCount += 1
                }
            }
            if deletedCount > 0 {
                try context.save()
            }
            if let accountUsername = accountUsername {
                let uname = accountUsername.lowercased()
                self.userRepos.removeAll { $0.owner.login.lowercased() == uname || $0.fullName.lowercased().hasPrefix("\(uname)/") }
            } else {
                self.userRepos = []
            }
        } catch {
            print("Failed to purge GitHub repos from SwiftData: \(error)")
        }
    }

    @MainActor
    public func removeAccount(id: String, context: ModelContext? = nil) async {
        let cleanId = id.lowercased()
        guard let index = accounts.firstIndex(where: { $0.id == cleanId }) else { return }
        let removed = accounts.remove(at: index)
        KeychainService.deleteToken(account: removed.keychainAccountKey)

        if let ctx = context {
            purgeGitHubRepos(context: ctx, forAccount: removed.username)
        }

        if accounts.isEmpty {
            UserDefaults.standard.set(false, forKey: Self.isConnectedKey)
            activeAccountId = nil
            currentUser = nil
            userRepos = []
            isAuthenticated = false
            KeychainService.deleteAllTokens()
        } else if activeAccountId == cleanId {
            if let next = accounts.first {
                await switchAccount(to: next.id)
            } else {
                activeAccountId = nil
                currentUser = nil
                userRepos = []
                isAuthenticated = false
                KeychainService.deleteAllTokens()

                HTTPCookieStorage.shared.removeCookies(since: Date.distantPast)
                let dataStore = WKWebsiteDataStore.default()
                let records = await dataStore.dataRecords(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes())
                let githubRecords = records.filter { $0.displayName.lowercased().contains("github") }
                await dataStore.removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), for: githubRecords)
            }
        }
        saveAccounts()
    }

    public func checkAuthStatus() async {
        guard !accounts.isEmpty else {
            await MainActor.run {
                self.isAuthenticated = false
                self.currentUser = nil
                UserDefaults.standard.set(false, forKey: Self.isConnectedKey)
            }
            return
        }

        let token = activeToken() ?? (activeAccount.flatMap { KeychainService.getToken(account: $0.keychainAccountKey) }) ?? KeychainService.getToken()
        guard let token = token, !token.isEmpty else {
            await MainActor.run {
                self.isAuthenticated = false
                self.currentUser = nil
                UserDefaults.standard.set(false, forKey: Self.isConnectedKey)
            }
            return
        }

        await MainActor.run {
            self.isAuthenticated = true
            UserDefaults.standard.set(true, forKey: Self.isConnectedKey)
            if self.currentUser == nil, let active = self.activeAccount {
                self.currentUser = GitHubUserDTO(
                    id: 1,
                    login: active.username,
                    name: active.name ?? active.username,
                    avatarUrl: active.avatarUrl ?? "https://github.com/\(active.username).png"
                )
            }
        }

        if token.hasPrefix("web_session_") {
            let username = String(token.dropFirst("web_session_".count))
            await MainActor.run {
                self.currentUser = GitHubUserDTO(id: 1, login: username, name: username, avatarUrl: "https://github.com/\(username).png")
            }
            await fetchUserRepositories()
        } else {
            await fetchAuthenticatedUser()
            await fetchUserRepositories()
        }
    }

    @MainActor
    public func loginWithWebUser(
        username: String,
        avatarUrl: String? = nil,
        scrapedRepos: [String] = [],
        context: ModelContext? = nil,
        existingProjects: [ProjectRepo] = []
    ) async {
        let cleanUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanUsername.isEmpty else { return }

        let user = GitHubUserDTO(
            id: 1,
            login: cleanUsername,
            name: cleanUsername,
            avatarUrl: avatarUrl ?? "https://github.com/\(cleanUsername).png"
        )
        let token = "web_session_\(cleanUsername)"
        let account = GitHubAccount(
            username: cleanUsername,
            name: cleanUsername,
            avatarUrl: user.avatarUrl,
            isWebSession: true
        )

        try? KeychainService.saveToken(token, account: account.keychainAccountKey)
        // CRITICAL: NEVER save web_session into the default Keychain slot; default slot is reserved for PAT!

        self.accounts.removeAll { $0.id == "user" || $0.username.lowercased() == "user" }
        if let idx = accounts.firstIndex(where: { $0.id == account.id }) {
            accounts[idx] = account
        } else {
            accounts.append(account)
        }
        activeAccountId = account.id
        self.currentUser = user
        self.isAuthenticated = true
        self.isGuestMode = false
        self.errorMessage = nil
        UserDefaults.standard.set(true, forKey: Self.isConnectedKey)
        saveAccounts()

        await fetchUserRepositories()

        if let context = context {
            importWebSessionRepos(
                username: cleanUsername,
                repoFullNames: scrapedRepos,
                context: context,
                existingProjects: existingProjects
            )
            syncReposToSwiftData(context: context, existingProjects: existingProjects)
            await SyncCoordinatorService.shared.syncAll(context: context)
        }
    }

    @MainActor
    public func importWebSessionRepos(
        username: String,
        repoFullNames: [String],
        context: ModelContext,
        existingProjects: [ProjectRepo]
    ) {
        var extraDTOs: [GitHubRepositoryDTO] = []
        for fullName in repoFullNames {
            let parts = fullName.split(separator: "/")
            guard parts.count == 2 else { continue }
            let name = String(parts[1])
            let owner = String(parts[0])

            let targetKey = ProjectRepo.canonicalKey(fullName: fullName, owner: owner)
            let matches = existingProjects.filter { !$0.isLocal && $0.canonicalKey == targetKey }
            if let existing = matches.first {
                if !existing.fullName.contains("/") {
                    existing.fullName = fullName
                }
                if existing.owner.isEmpty || existing.owner.lowercased() == "local" || existing.owner.lowercased() == "user" {
                    existing.owner = owner
                }
                if matches.count > 1 {
                    for dup in matches.dropFirst() {
                        context.delete(dup)
                    }
                }
            } else {
                let newRepo = ProjectRepo(
                    name: name,
                    fullName: fullName,
                    repoDescription: nil,
                    owner: owner,
                    defaultBranch: "main",
                    isLocal: false,
                    openIssuesCount: 0,
                    starsCount: 0,
                    isLinked: false,
                    createdAt: Date(),
                    updatedAt: Date.distantPast,
                    pushedAt: Date()
                )
                context.insert(newRepo)
            }

            if !self.userRepos.contains(where: { $0.fullName.lowercased() == fullName.lowercased() }) {
                let dto = GitHubRepositoryDTO(
                    id: abs(fullName.hashValue),
                    name: name,
                    fullName: fullName,
                    repoDescription: nil,
                    stargazersCount: 0,
                    openIssuesCount: 0,
                    defaultBranch: "main",
                    owner: GitHubUserDTO(id: 1, login: owner, name: owner, avatarUrl: nil),
                    pushedAt: nil,
                    updatedAt: nil
                )
                extraDTOs.append(dto)
            }
        }
        if !extraDTOs.isEmpty {
            self.userRepos.append(contentsOf: extraDTOs)
        }
        try? context.save()
    }

    public func login(token: String) async -> Bool {
        let cleanToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanToken.isEmpty else {
            await MainActor.run {
                self.errorMessage = "Παρακαλώ εισάγετε ένα έγκυρο GitHub Token."
            }
            return false
        }

        await MainActor.run {
            self.isLoading = true
            self.errorMessage = nil
        }

        guard let url = URL(string: "https://api.github.com/user") else {
            await MainActor.run { self.isLoading = false }
            return false
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(cleanToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("ProgList-App", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                await MainActor.run {
                    self.errorMessage = "Αποτυχία αυθεντικοποίησης. Ελέγξτε το token σας."
                    self.isLoading = false
                }
                return false
            }

            let user = try JSONDecoder().decode(GitHubUserDTO.self, from: data)
            let account = GitHubAccount(
                username: user.login,
                name: user.name ?? user.login,
                avatarUrl: user.avatarUrl,
                isWebSession: false
            )
            try? KeychainService.saveToken(cleanToken, account: account.keychainAccountKey)
            try KeychainService.saveToken(cleanToken)

            await MainActor.run {
                self.isTokenExpired = false
                self.expiredAccountUsernames.remove(account.id)
                self.expiredAccountUsernames.remove(account.username.lowercased())
                self.accounts.removeAll { $0.id == "user" || $0.username.lowercased() == "user" }
                if let idx = self.accounts.firstIndex(where: { $0.id == account.id }) {
                    self.accounts[idx] = account
                } else {
                    self.accounts.append(account)
                }
                self.activeAccountId = account.id
                self.currentUser = user
                self.isAuthenticated = true
                self.isGuestMode = false
                self.isLoading = false
                self.errorMessage = nil
                UserDefaults.standard.set(true, forKey: Self.isConnectedKey)
                self.saveAccounts()
            }
            return true
        } catch {
            await MainActor.run {
                self.errorMessage = "Σφάλμα σύνδεσης: \(error.localizedDescription)"
                self.isLoading = false
            }
            return false
        }
    }

    @MainActor
    public func logout(context: ModelContext? = nil) {
        logoutAll(context: context)
    }

    @MainActor
    public func logoutAll(context: ModelContext? = nil) {
        UserDefaults.standard.set(false, forKey: Self.isConnectedKey)
        UserDefaults.standard.removeObject(forKey: accountsKey)
        UserDefaults.standard.removeObject(forKey: activeAccountKey)

        if let ctx = context {
            purgeGitHubRepos(context: ctx)
        }

        for account in accounts {
            KeychainService.deleteToken(account: account.keychainAccountKey)
        }
        self.accounts.removeAll()
        self.activeAccountId = nil
        self.currentUser = nil
        self.userRepos = []
        self.isAuthenticated = false
        self.isGuestMode = false
        self.errorMessage = nil
        self.saveAccounts()

        KeychainService.deleteAllTokens()
        UserDefaults.standard.removeObject(forKey: "proglist_github_sync_gist_id")

        HTTPCookieStorage.shared.removeCookies(since: Date.distantPast)
        let dataStore = WKWebsiteDataStore.default()
        Task { @MainActor in
            let records = await dataStore.dataRecords(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes())
            await dataStore.removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), for: records)
        }

        NotificationCenter.default.post(name: Notification.Name("GitHubAccountsChanged"), object: nil)
        NotificationCenter.default.post(name: Notification.Name("GitHubReposUpdated"), object: nil)
    }

    public func continueAsGuest() {
        self.isGuestMode = true
        self.errorMessage = nil
    }

    public func fetchAuthenticatedUser() async {
        guard let token = activeToken(), !token.isEmpty else {
            self.errorMessage = "Δεν βρέθηκε GitHub Token."
            self.currentUser = nil
            return
        }

        if token.hasPrefix("web_session_") {
            let rawUsername = String(token.dropFirst("web_session_".count)).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !rawUsername.isEmpty, rawUsername.lowercased() != "user" else {
                self.errorMessage = "Μη έγκυρο GitHub session."
                return
            }
            let username = rawUsername
            let displayName = username

            await MainActor.run {
                self.currentUser = GitHubUserDTO(id: 1, login: username, name: displayName, avatarUrl: "https://github.com/\(username).png")
                self.isAuthenticated = true
                self.isLoading = false

                self.accounts.removeAll { $0.id == "user" || $0.username.lowercased() == "user" }
                if let idx = self.accounts.firstIndex(where: { $0.id == username.lowercased() }) {
                    self.accounts[idx].name = displayName
                    self.accounts[idx].avatarUrl = "https://github.com/\(username).png"
                } else {
                    let acc = GitHubAccount(
                        username: username,
                        name: displayName,
                        avatarUrl: "https://github.com/\(username).png",
                        isWebSession: true
                    )
                    self.accounts.insert(acc, at: 0)
                }
                self.activeAccountId = username.lowercased()
                self.saveAccounts()
            }
            return
        }

        await MainActor.run {
            self.isLoading = true
            self.errorMessage = nil
        }

        guard let url = URL(string: "https://api.github.com/user") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("ProgList-App", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, http.statusCode == 401 {
                print("❌ [GitHubService] 401 Unauthorized fetching user profile. Token is expired or revoked.")
                await MainActor.run {
                    self.markTokenExpired()
                    self.isLoading = false
                }
                return
            }
            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                await MainActor.run {
                    self.errorMessage = "Αποτυχία αυθεντικοποίησης στο GitHub."
                    self.isLoading = false
                }
                return
            }

            let user = try JSONDecoder().decode(GitHubUserDTO.self, from: data)
            await MainActor.run {
                self.currentUser = user
                self.accounts.removeAll { $0.id == "user" || $0.username.lowercased() == "user" }

                if let idx = self.accounts.firstIndex(where: { $0.id == user.login.lowercased() }) {
                    self.accounts[idx].name = user.name ?? user.login
                    self.accounts[idx].avatarUrl = user.avatarUrl
                } else {
                    let acc = GitHubAccount(
                        username: user.login,
                        name: user.name ?? user.login,
                        avatarUrl: user.avatarUrl,
                        isWebSession: false
                    )
                    try? KeychainService.saveToken(token, account: acc.keychainAccountKey)
                    self.accounts.insert(acc, at: 0)
                }
                self.activeAccountId = user.login.lowercased()
                self.saveAccounts()
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }

    public func fetchUserRepositories() async {
        guard let token = activeToken(), !token.isEmpty else { return }

        await MainActor.run { self.isLoading = true }

        let isWebSession = token.hasPrefix("web_session_")
        var fetchedRepos: [GitHubRepositoryDTO] = []
        var page = 1
        var hasMorePages = true

        while hasMorePages && page <= 10 {
            let urlString: String
            if isWebSession, let username = currentUser?.login {
                urlString = "https://api.github.com/users/\(username)/repos?sort=pushed&per_page=100&page=\(page)&type=all"
            } else {
                urlString = "https://api.github.com/user/repos?visibility=all&affiliation=owner,collaborator,organization_member&sort=pushed&per_page=100&page=\(page)"
            }

            guard let url = URL(string: urlString) else { break }
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            if !isWebSession {
                request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            }
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("ProgList-App", forHTTPHeaderField: "User-Agent")

            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                if let http = response as? HTTPURLResponse, http.statusCode == 401 {
                    print("❌ [GitHubService] 401 Unauthorized fetching repositories. Token is expired or revoked.")
                    await MainActor.run {
                        self.markTokenExpired()
                        self.isLoading = false
                    }
                    return
                }
                guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                    if page == 1 {
                        await MainActor.run {
                            self.errorMessage = "Αποτυχία ανάκτησης repositories."
                            self.isLoading = false
                        }
                        return
                    }
                    break
                }

                let pageRepos = try JSONDecoder().decode([GitHubRepositoryDTO].self, from: data)
                if pageRepos.isEmpty {
                    hasMorePages = false
                } else {
                    fetchedRepos.append(contentsOf: pageRepos)
                    if pageRepos.count < 100 {
                        hasMorePages = false
                    } else {
                        page += 1
                    }
                }
            } catch {
                if page == 1 {
                    await MainActor.run {
                        self.errorMessage = error.localizedDescription
                        self.isLoading = false
                    }
                    return
                }
                break
            }
        }

        var uniqueRepos: [GitHubRepositoryDTO] = []
        var seenIds = Set<Int>()
        for repo in fetchedRepos {
            if !seenIds.contains(repo.id) {
                seenIds.insert(repo.id)
                uniqueRepos.append(repo)
            }
        }

        let sortedRepos = uniqueRepos.sorted { $0.lastCommitDate > $1.lastCommitDate }
        await MainActor.run {
            var combined = sortedRepos
            for existing in self.userRepos {
                if !combined.contains(where: { $0.fullName.lowercased() == existing.fullName.lowercased() }) {
                    combined.append(existing)
                }
            }
            self.userRepos = combined
            self.isLoading = false
        }
    }

    @MainActor
    public func syncReposToSwiftData(context: ModelContext, existingProjects: [ProjectRepo]) {
        guard isAuthenticated else { return }

        // Clean up duplicate entries in SwiftData and heal fullName
        ProjectRepo.cleanupDuplicates(in: context, projects: existingProjects)

        var matchedProjectIds = Set<UUID>()
        let isInitialOnboardingDone = UserDefaults.standard.bool(forKey: "proglist_github_initial_onboarding_done")

        for repoDTO in userRepos {
            let commitDate = repoDTO.lastCommitDate
            let targetKey = repoDTO.canonicalKey
            guard !targetKey.isEmpty else { continue }
            let matches = existingProjects.filter { !$0.isLocal && $0.canonicalKey == targetKey && !matchedProjectIds.contains($0.id) }
            if let primary = matches.first {
                matchedProjectIds.insert(primary.id)
                primary.pushedAt = commitDate
                // Do not override primary.updatedAt with commitDate!
                // commitDate is git commit history; primary.updatedAt is the local ProgList mutation timestamp!
                primary.openIssuesCount = repoDTO.openIssuesCount
                primary.name = repoDTO.name
                primary.fullName = repoDTO.fullName
                primary.owner = repoDTO.owner.login
                if let desc = repoDTO.repoDescription, !desc.isEmpty {
                    primary.repoDescription = desc
                }

                // Preserve existing user/cloud isLinked state strictly without ever auto-linking!

                if matches.count > 1 {
                    for dup in matches.dropFirst() {
                        context.delete(dup)
                    }
                }
            } else {
                // Newly discovered repos:
                // Only default to linked if the app has NEVER completed initial onboarding AND has no existing repos at all.
                // Once onboarding is done, any new repo discovered defaults strictly to unlinked (isLinked: false)
                // so the user has full manual control over which repositories appear.
                let defaultLinked = !isInitialOnboardingDone && existingProjects.isEmpty
                let newRepo = ProjectRepo(
                    name: repoDTO.name,
                    fullName: repoDTO.fullName,
                    repoDescription: repoDTO.repoDescription,
                    owner: repoDTO.owner.login,
                    defaultBranch: repoDTO.defaultBranch,
                    isLocal: false,
                    openIssuesCount: repoDTO.openIssuesCount,
                    starsCount: repoDTO.stargazersCount,
                    isLinked: defaultLinked,
                    updatedAt: commitDate ?? Date.distantPast,
                    pushedAt: commitDate
                )
                context.insert(newRepo)
            }
        }

        if !isInitialOnboardingDone && !userRepos.isEmpty {
            UserDefaults.standard.set(true, forKey: "proglist_github_initial_onboarding_done")
        }

        try? context.save()
        NotificationCenter.default.post(name: Notification.Name("GitHubReposUpdated"), object: nil)

        // Automatically sync issues for all linked repositories
        let allProjects = (try? context.fetch(FetchDescriptor<ProjectRepo>())) ?? existingProjects
        for repo in allProjects where !repo.isLocal && repo.isLinked {
            Task {
                await GitHubIssueService.syncIssuesForRepository(project: repo, modelContext: context)
            }
        }
    }

    public func createIssue(repoFullName: String, title: String, body: String) async -> GitHubIssueDTO? {
        guard let token = activeToken(forRepo: repoFullName), !token.isEmpty, !token.hasPrefix("web_session_") else {
            print("⚠️ [GitHubService] Cannot create issue: A Personal Access Token (PAT) with 'repo' scope is required.")
            return nil
        }

        guard let url = URL(string: "https://api.github.com/repos/\(repoFullName)/issues") else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("ProgList-App", forHTTPHeaderField: "User-Agent")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")

        let payload: [String: String] = [
            "title": title,
            "body": body
        ]

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, http.statusCode == 401 {
                print("❌ [GitHubService] 401 Unauthorized creating issue for \(repoFullName). Token is expired or revoked.")
                await MainActor.run {
                    self.markTokenExpired(forRepo: repoFullName)
                }
                return nil
            }
            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                return nil
            }
            return try JSONDecoder().decode(GitHubIssueDTO.self, from: data)
        } catch {
            return nil
        }
    }

    public func deleteIssueFromGitHub(repoFullName: String, issueNumber: Int) async -> IssueDeleteResult {
        guard let token = activeToken(forRepo: repoFullName), !token.isEmpty, !token.hasPrefix("web_session_") else {
            print("❌ [GitHubService] Cannot delete issue #\(issueNumber): A Personal Access Token (PAT) with 'repo' scope is required.")
            return .failed("Απαιτείται Personal Access Token (PAT) με δικαιώματα repo.")
        }

        let cacheKey = "\(repoFullName)/\(issueNumber)"

        // 1. Fetch the GraphQL node_id for the issue via REST
        guard let issueURL = URL(string: "https://api.github.com/repos/\(repoFullName)/issues/\(issueNumber)") else {
            return .failed("Μη έγκυρο URL.")
        }

        var getReq = URLRequest(url: issueURL)
        getReq.httpMethod = "GET"
        getReq.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        getReq.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        getReq.setValue("ProgList-App", forHTTPHeaderField: "User-Agent")
        getReq.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")

        var nodeId: String? = nil
        if let (data, response) = try? await URLSession.shared.data(for: getReq),
           let httpResponse = response as? HTTPURLResponse {
            if httpResponse.statusCode == 401 {
                print("❌ [GitHubService] 401 Unauthorized deleting issue for \(repoFullName).")
                await MainActor.run {
                    self.markTokenExpired(forRepo: repoFullName)
                }
                return .failed("Η σύνδεση GitHub έληξε (401 Bad credentials).")
            }
            if httpResponse.statusCode == 404 || httpResponse.statusCode == 410 {
                // Issue is already deleted or not found on GitHub!
                setCachedETag(nil, for: cacheKey)
                return .permanentlyDeleted
            }
            if (200...299).contains(httpResponse.statusCode),
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                nodeId = json["node_id"] as? String
            }
        }

        // 2. Attempt Permanent Deletion via GraphQL mutation deleteIssue
        if let nodeId = nodeId, let graphqlURL = URL(string: "https://api.github.com/graphql") {
            var graphReq = URLRequest(url: graphqlURL)
            graphReq.httpMethod = "POST"
            graphReq.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            graphReq.setValue("application/json", forHTTPHeaderField: "Content-Type")
            graphReq.setValue("ProgList-App", forHTTPHeaderField: "User-Agent")

            let query = """
            mutation DeleteIssue($input: DeleteIssueInput!) {
              deleteIssue(input: $input) {
                clientMutationId
              }
            }
            """
            let mutationId = UUID().uuidString
            let variables: [String: Any] = [
                "input": [
                    "issueId": nodeId,
                    "clientMutationId": mutationId
                ]
            ]
            let body: [String: Any] = [
                "query": query,
                "variables": variables
            ]

            if let bodyData = try? JSONSerialization.data(withJSONObject: body) {
                graphReq.httpBody = bodyData
                if let (gData, gResponse) = try? await URLSession.shared.data(for: graphReq),
                   let gHttp = gResponse as? HTTPURLResponse, (200...299).contains(gHttp.statusCode),
                   let gJson = try? JSONSerialization.jsonObject(with: gData) as? [String: Any] {

                    let errors = gJson["errors"] as? [[String: Any]]
                    let hasErrors = (errors != nil && !(errors?.isEmpty ?? true))

                    if !hasErrors,
                       let dataObj = gJson["data"] as? [String: Any],
                       let _ = dataObj["deleteIssue"] as? [String: Any] {
                        print("✅ [GitHubService] Issue #\(issueNumber) in \(repoFullName) permanently deleted via GraphQL.")
                        setCachedETag(nil, for: cacheKey)
                        return .permanentlyDeleted
                    } else if let errList = errors {
                        print("⚠️ [GitHubService] GraphQL deleteIssue errors: \(errList). Proceeding to fallback closure.")
                    }
                }
            }
        }

        // 3. Fallback: Close the issue via REST API if token/repo does not allow permanent issue deletion
        print("🔄 [GitHubService] Fallback: Closing issue #\(issueNumber) on GitHub with state_reason 'not_planned'...")
        let closedSuccess = await updateIssueState(
            repoFullName: repoFullName,
            issueNumber: issueNumber,
            isClosed: true,
            stateReason: "not_planned"
        )
        if closedSuccess {
            print("✅ [GitHubService] Issue #\(issueNumber) in \(repoFullName) closed successfully on GitHub.")
            setCachedETag(nil, for: cacheKey)
            return .closed
        }

        print("❌ [GitHubService] Failed to delete or close issue #\(issueNumber) on GitHub.")
        return .failed("Αποτυχία διαγραφής/κλεισίματος στο GitHub.")
    }

    /// Fetches GitHub issues (open, closed, or all) for a repository, filtering out pull requests.
    /// Supports automatic pagination (up to 500 issues) to load past and closed issues completely.
    public func fetchIssues(repoFullName: String, state: String = "all") async -> [GitHubIssueDTO] {
        var allIssues: [GitHubIssueDTO] = []
        var page = 1
        let maxPages = 5 // Up to 500 issues

        while page <= maxPages {
            let timestamp = Int(Date().timeIntervalSince1970)
            guard let url = URL(string: "https://api.github.com/repos/\(repoFullName)/issues?state=\(state)&per_page=100&page=\(page)&sort=created&direction=desc&_t=\(timestamp)") else {
                break
            }

            var request = URLRequest(url: url)
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.httpMethod = "GET"
            if let token = activeToken(forRepo: repoFullName), !token.isEmpty, !token.hasPrefix("web_session_") {
                request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            }
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("ProgList-App", forHTTPHeaderField: "User-Agent")
            request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
            request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
            request.setValue("no-cache", forHTTPHeaderField: "Pragma")

            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                if let http = response as? HTTPURLResponse, http.statusCode == 401 {
                    print("❌ [GitHubService] 401 Unauthorized fetching issues for \(repoFullName). Token is expired or revoked.")
                    await MainActor.run {
                        self.markTokenExpired(forRepo: repoFullName)
                    }
                    break
                }
                guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                    break
                }

                guard let array = try JSONSerialization.jsonObject(with: data) as? [[String: Any]], !array.isEmpty else {
                    break
                }

                // Exclude pull requests (GitHub REST includes pull requests in issues endpoint)
                let pureIssues = array.filter { $0["pull_request"] == nil }
                if !pureIssues.isEmpty {
                    let pureData = try JSONSerialization.data(withJSONObject: pureIssues)
                    let decoded = try JSONDecoder().decode([GitHubIssueDTO].self, from: pureData)
                    allIssues.append(contentsOf: decoded)
                }

                // If less than 100 raw items returned, this was the last page
                if array.count < 100 {
                    break
                }

                page += 1
            } catch {
                print("⚠️ [GitHubService] Failed to fetch issues (page \(page)) for \(repoFullName): \(error)")
                break
            }
        }

        return allIssues
    }

    /// Fetches all open GitHub issues for a repository, filtering out pull requests.
    public func fetchOpenIssues(repoFullName: String) async -> [GitHubIssueDTO] {
        return await fetchIssues(repoFullName: repoFullName, state: "open")
    }

    public func updateIssueState(repoFullName: String, issueNumber: Int, isClosed: Bool, stateReason: String? = nil) async -> Bool {
        guard let token = activeToken(forRepo: repoFullName), !token.isEmpty, !token.hasPrefix("web_session_") else {
            print("⚠️ [GitHubService] Cannot update issue state: A Personal Access Token (PAT) with 'repo' scope is required.")
            return false
        }

        let cacheKey = "\(repoFullName)/\(issueNumber)"
        setCachedETag(nil, for: cacheKey)

        guard let url = URL(string: "https://api.github.com/repos/\(repoFullName)/issues/\(issueNumber)") else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("ProgList-App", forHTTPHeaderField: "User-Agent")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")

        var payload: [String: String] = [
            "state": isClosed ? "closed" : "open"
        ]
        if let reason = stateReason {
            payload["state_reason"] = reason
        }

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                return false
            }
            if httpResponse.statusCode == 401 {
                print("❌ [GitHubService] 401 Unauthorized updating issue for \(repoFullName).")
                await MainActor.run {
                    self.markTokenExpired(forRepo: repoFullName)
                }
                return false
            }
            if httpResponse.statusCode == 404 || httpResponse.statusCode == 410 {
                setCachedETag(nil, for: cacheKey)
                return true
            }
            guard (200...299).contains(httpResponse.statusCode) else {
                return false
            }
            await MainActor.run {
                self.clearTokenExpired(forRepo: repoFullName)
            }
            if let newETag = httpResponse.value(forHTTPHeaderField: "ETag") {
                setCachedETag(newETag, for: cacheKey)
            }
            return true
        } catch {
            return false
        }
    }

    public func closeIssue(repoFullName: String, issueNumber: Int) async -> Bool {
        let result = await deleteIssueFromGitHub(repoFullName: repoFullName, issueNumber: issueNumber)
        switch result {
        case .permanentlyDeleted, .closed:
            return true
        case .failed:
            return false
        }
    }

    public func syncTaskStatus(task: ProgTask) {
        guard let repo = task.repoFullName, !repo.isEmpty,
              let issueNumber = task.gitHubIssueNumber else { return }

        let cacheKey = "\(repo)/\(issueNumber)"
        setCachedETag(nil, for: cacheKey) // Invalidate ETag cache so status checks fetch fresh data

        let isClosed = (task.status == .completed || task.status == .cancelled)
        let stateReason: String?
        if task.status == .cancelled {
            stateReason = "not_planned"
        } else if task.status == .completed {
            stateReason = "completed"
        } else {
            stateReason = "reopened"
        }

        task.gitHubIssueState = isClosed ? "closed" : "open"
        task.gitHubIssueStateReason = stateReason
        task.updatedAt = Date()

        Task {
            _ = await updateIssueState(repoFullName: repo, issueNumber: issueNumber, isClosed: isClosed, stateReason: stateReason)
        }
    }

    public func checkIssueStatus(repoFullName: String, issueNumber: Int, forceRefresh: Bool = false) async -> IssueStatusResult {
        guard let issueURL = URL(string: "https://api.github.com/repos/\(repoFullName)/issues/\(issueNumber)") else {
            return .unknown
        }

        let cacheKey = "\(repoFullName)/\(issueNumber)"
        var request = URLRequest(url: issueURL)
        request.httpMethod = "GET"
        request.cachePolicy = .reloadIgnoringLocalCacheData // CRITICAL: bypass local URLCache so updates are instant

        if let token = activeToken(forRepo: repoFullName), !token.isEmpty, !token.hasPrefix("web_session_") {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("ProgList-App", forHTTPHeaderField: "User-Agent")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")

        if !forceRefresh, let cachedETag = getCachedETag(for: cacheKey) {
            request.setValue(cachedETag, forHTTPHeaderField: "If-None-Match")
        }

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else { return .unknown }

            #if DEBUG
            print("📡 [GitHubSync] \(repoFullName)#\(issueNumber) HTTP Status: \(httpResponse.statusCode)")
            #endif

            if httpResponse.statusCode == 304 {
                return .notModified
            }

            if httpResponse.statusCode == 404 || httpResponse.statusCode == 410 {
                setCachedETag(nil, for: cacheKey)
                return .deletedOrNotFound
            }

            guard (200...299).contains(httpResponse.statusCode) else {
                #if DEBUG
                print("⚠️ [GitHubSync] \(repoFullName)#\(issueNumber) unexpected status code: \(httpResponse.statusCode)")
                #endif
                return .unknown
            }

            await MainActor.run {
                self.clearTokenExpired(forRepo: repoFullName)
            }

            if let newETag = httpResponse.value(forHTTPHeaderField: "ETag") {
                setCachedETag(newETag, for: cacheKey)
            }

            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let state = json["state"] as? String {
                let isOpen = (state.lowercased() == "open")
                let stateReason = json["state_reason"] as? String
                return .exists(isOpen: isOpen, state: state.lowercased(), stateReason: stateReason?.lowercased())
            }

            return .unknown
        } catch {
            #if DEBUG
            print("❌ [GitHubSync] \(repoFullName)#\(issueNumber) error: \(error)")
            #endif
            return .unknown
        }
    }
}
