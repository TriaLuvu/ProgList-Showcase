//
//  ProjectSortOptions.swift
//  ProgList
//

import Foundation
import SwiftUI

public enum ProjectSortOption: String, CaseIterable, Identifiable, Codable {
    case mostPendingTasks = "pendingTasks"
    case mostRecentCommit = "recentCommit"
    case name = "alphabetical"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .mostPendingTasks:
            return "Περισσότερες Εκκρεμότητες"
        case .mostRecentCommit:
            return "Πρόσφατο Commit / Δραστηριότητα"
        case .name:
            return "Αλφαβητικά (A-Z)"
        }
    }

    public var iconName: String {
        switch self {
        case .mostPendingTasks:
            return "exclamationmark.triangle.fill"
        case .mostRecentCommit:
            return "clock.arrow.circlepath"
        case .name:
            return "textformat.abc"
        }
    }
}

public enum ProjectFilterOption: String, CaseIterable, Identifiable, Codable {
    case all = "all"
    case onlyWithPending = "onlyPending"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .all:
            return "Όλα τα Projects"
        case .onlyWithPending:
            return "Μόνο με Εκκρεμότητες"
        }
    }
}
