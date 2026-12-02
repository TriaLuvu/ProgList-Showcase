//
//  KeychainService.swift
//  ProgList
//

import Foundation
import Security

public enum KeychainError: Error {
    case duplicateEntry
    case unknown(OSStatus)
    case itemNotFound
}

public struct KeychainService {
    private static let serviceName = "com.proglist.app.github"

    public static func saveToken(_ token: String, account: String = "github_pat") throws {
        // Security Hardening: Never store credentials in UserDefaults.
        // Purge any legacy plaintext token if previously stored.
        UserDefaults.standard.removeObject(forKey: "proglist_github_token_\(account)")

        guard let data = token.data(using: .utf8) else { return }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: account,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecValueData as String: data
        ]

        SecItemDelete(query as CFDictionary)
        let status = SecItemAdd(query as CFDictionary, nil)
        if status != errSecSuccess && status != errSecDuplicateItem {
            throw KeychainError.unknown(status)
        }
    }

    public static func getToken(account: String = "github_pat") -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var dataTypeRef: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &dataTypeRef)

        if status == errSecSuccess, let data = dataTypeRef as? Data, let token = String(data: data, encoding: .utf8), !token.isEmpty {
            return token
        }

        // Automatic One-Time Migration:
        // If legacy token exists in UserDefaults, migrate to Keychain and immediately purge from UserDefaults
        let legacyKey = "proglist_github_token_\(account)"
        if let legacyToken = UserDefaults.standard.string(forKey: legacyKey), !legacyToken.isEmpty {
            try? saveToken(legacyToken, account: account)
            UserDefaults.standard.removeObject(forKey: legacyKey)
            return legacyToken
        }

        return nil
    }

    public static func deleteToken(account: String = "github_pat") {
        UserDefaults.standard.removeObject(forKey: "proglist_github_token_\(account)")
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: account
        ]

        SecItemDelete(query as CFDictionary)
    }

    public static func deleteAllTokens() {
        // 1. Mass deletion query
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName
        ]
        SecItemDelete(query as CFDictionary)

        // 2. Query and delete each item individually to guarantee no orphaned credentials survive
        let findQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecReturnAttributes as String: true,
            kSecMatchLimit as String: kSecMatchLimitAll
        ]
        var result: AnyObject?
        if SecItemCopyMatching(findQuery as CFDictionary, &result) == errSecSuccess,
           let items = result as? [[String: Any]] {
            for item in items {
                if let acct = item[kSecAttrAccount as String] as? String {
                    deleteToken(account: acct)
                }
            }
        }
    }
}
