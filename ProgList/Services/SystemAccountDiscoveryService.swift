//
//  SystemAccountDiscoveryService.swift
//  ProgList
//

import Foundation
import Observation

public struct DiscoveredAccount: Identifiable, Hashable {
    public var id: String { email.lowercased() }
    public let email: String
    public let name: String
    public let source: String

    public init(email: String, name: String, source: String) {
        self.email = email
        self.name = name
        self.source = source
    }
}

@MainActor
@Observable
public final class SystemAccountDiscoveryService {
    public static let shared = SystemAccountDiscoveryService()

    public private(set) var accounts: [DiscoveredAccount] = []

    private let rememberedAccountsKey = "proglist_remembered_accounts_v1"

    private init() {
        refresh()
    }

    public func refresh() {
        self.accounts = discoverAccounts()
    }

    public func discoverAccounts() -> [DiscoveredAccount] {
        var accountsDict: [String: DiscoveredAccount] = [:]

        func add(email: String?, name: String?, source: String) {
            guard let raw = email?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !raw.isEmpty,
                  raw.contains("@"),
                  raw.contains("."),
                  !raw.contains("noreply") else { return }

            let cleanEmail = raw.lowercased()
            guard !cleanEmail.hasSuffix("@icloud.com"),
                  !cleanEmail.hasSuffix("@me.com"),
                  !cleanEmail.hasSuffix("@mac.com"),
                  !cleanEmail.hasSuffix("@privaterelay.appleid.com") else { return }

            let cleanName = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let fallbackName = cleanEmail.components(separatedBy: "@").first?.capitalized ?? "User"
            let resolvedName = cleanName.isEmpty ? fallbackName : cleanName

            if let existing = accountsDict[cleanEmail] {
                if (existing.name == fallbackName || existing.name.contains("User")) && !resolvedName.contains("User") {
                    accountsDict[cleanEmail] = DiscoveredAccount(email: cleanEmail, name: resolvedName, source: source)
                }
            } else {
                accountsDict[cleanEmail] = DiscoveredAccount(email: cleanEmail, name: resolvedName, source: source)
            }
        }

        // 1. Read git config from real user home (/Users/<username>/.gitconfig)
        #if os(macOS)
        let currentMacUser = NSUserName()
        let possiblePaths = [
            "/Users/\(currentMacUser)/.gitconfig",
            FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".gitconfig").path,
            NSHomeDirectory() + "/.gitconfig"
        ]
        for path in possiblePaths {
            if let content = try? String(contentsOfFile: path, encoding: .utf8), !content.isEmpty {
                var gitName = ""
                var gitEmail = ""
                for line in content.components(separatedBy: "\n") {
                    let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                    if trimmed.starts(with: "email") && trimmed.contains("=") {
                        gitEmail = trimmed.components(separatedBy: "=").dropFirst().joined(separator: "=").trimmingCharacters(in: .whitespacesAndNewlines)
                    } else if trimmed.starts(with: "name") && trimmed.contains("=") {
                        gitName = trimmed.components(separatedBy: "=").dropFirst().joined(separator: "=").trimmingCharacters(in: .whitespacesAndNewlines)
                    }
                }
                if !gitEmail.isEmpty {
                    add(email: gitEmail, name: gitName.isEmpty ? nil : gitName, source: "Mac (\(gitName.isEmpty ? "Git" : gitName))")
                    break
                }
            }
        }
        #endif

        // 2. Previously remembered / used Google accounts in ProgList
        var remembered = UserDefaults.standard.array(forKey: rememberedAccountsKey) as? [[String: String]] ?? []
        // Clean out any legacy non-Google or iCloud entries from storage
        let filteredRemembered = remembered.filter { item in
            guard let em = item["email"]?.lowercased() else { return false }
            return !em.hasSuffix("@icloud.com") && !em.hasSuffix("@me.com") && !em.hasSuffix("@mac.com") && !em.hasSuffix("@privaterelay.appleid.com")
        }
        if filteredRemembered.count != remembered.count {
            UserDefaults.standard.set(filteredRemembered, forKey: rememberedAccountsKey)
            remembered = filteredRemembered
        }
        for item in remembered {
            if let em = item["email"] {
                add(email: em, name: item["name"], source: "Πρόσφατο")
            }
        }

        // 3. Stored Google Auth accounts
        let googleEmail = UserDefaults.standard.string(forKey: "google_user_email_v1")
        let googleName = UserDefaults.standard.string(forKey: "proglist_google_auth_name_v1")
        add(email: googleEmail, name: googleName, source: "Google")

        let authEmail = UserDefaults.standard.string(forKey: "proglist_google_auth_email_v1")
        add(email: authEmail, name: googleName, source: "Google")

        // 4. Stored app user profile (only if Google)
        if AuthSessionManager.shared.primaryProvider == .google {
            let userEmail = UserDefaults.standard.string(forKey: "userEmail")
            let profileName = UserDefaults.standard.string(forKey: "fullName") ?? UserDefaults.standard.string(forKey: "userFullName")
            add(email: userEmail, name: profileName, source: "Προφίλ")
        }

        // Sort: Gmail / Google addresses first, then alphabetically
        let sorted = accountsDict.values.sorted { a1, a2 in
            let a1IsGmail = a1.email.hasSuffix("@gmail.com") || a1.email.contains("google")
            let a2IsGmail = a2.email.hasSuffix("@gmail.com") || a2.email.contains("google")
            if a1IsGmail && !a2IsGmail { return true }
            if !a1IsGmail && a2IsGmail { return false }
            return a1.email < a2.email
        }

        return sorted
    }

    public func rememberAccount(email: String, name: String?) {
        guard let clean = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() as String?,
              clean.contains("@") else { return }

        var remembered = UserDefaults.standard.array(forKey: rememberedAccountsKey) as? [[String: String]] ?? []
        remembered.removeAll { $0["email"]?.lowercased() == clean }

        var item: [String: String] = ["email": clean]
        if let n = name?.trimmingCharacters(in: .whitespacesAndNewlines), !n.isEmpty {
            item["name"] = n
        }
        remembered.insert(item, at: 0)

        if remembered.count > 10 {
            remembered = Array(remembered.prefix(10))
        }
        UserDefaults.standard.set(remembered, forKey: rememberedAccountsKey)
        refresh()
    }
}
