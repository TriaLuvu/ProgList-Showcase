//
//  GitHubAccount.swift
//  ProgList
//

import Foundation

public struct GitHubAccount: Codable, Identifiable, Equatable, Hashable, Sendable {
    public var id: String { username.lowercased() }
    public var username: String
    public var name: String?
    public var avatarUrl: String?
    public var isWebSession: Bool
    public var dateAdded: Date

    public init(
        username: String,
        name: String? = nil,
        avatarUrl: String? = nil,
        isWebSession: Bool = true,
        dateAdded: Date = Date()
    ) {
        self.username = username
        self.name = name
        self.avatarUrl = avatarUrl
        self.isWebSession = isWebSession
        self.dateAdded = dateAdded
    }

    public var keychainAccountKey: String {
        "github_account_\(id)"
    }
}
