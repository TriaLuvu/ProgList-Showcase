//
//  HeadlessGitHubAuthManager.swift
//  ProgList
//
//  Decommissioned: Invisible / headless token scraping is permanently disabled for user privacy & security.
//

import Foundation
import Observation

@MainActor
@Observable
public final class HeadlessGitHubAuthManager {
    public static let shared = HeadlessGitHubAuthManager()
    private init() {}
    public func stop() {}
}
