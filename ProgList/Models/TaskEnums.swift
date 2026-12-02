//
//  TaskEnums.swift
//  ProgList
//

import Foundation
import SwiftUI

public enum TaskCategory: String, Codable, CaseIterable, Identifiable {
    case feature = "Feature"
    case fix = "Fix"
    case bug = "Bug"
    case note = "Note"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .feature: return String(localized: "Feature")
        case .fix: return String(localized: "Fix")
        case .bug: return String(localized: "Bug")
        case .note: return String(localized: "Note")
        }
    }

    public var iconName: String {
        switch self {
        case .feature: return "sparkles"
        case .fix: return "wrench.and.screwdriver.fill"
        case .bug: return "ladybug.fill"
        case .note: return "note.text"
        }
    }

    public var color: Color {
        switch self {
        case .feature: return .purple
        case .fix: return .blue
        case .bug: return .red
        case .note: return .yellow
        }
    }
}

public enum TaskPriority: String, Codable, CaseIterable, Identifiable, Comparable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    case urgent = "Urgent"

    public static var selectableCases: [TaskPriority] {
        [.low, .high, .urgent]
    }

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .low: return String(localized: "Χαμηλή")
        case .medium: return String(localized: "Μεσαία")
        case .high: return String(localized: "Υψηλή")
        case .urgent: return String(localized: "Επείγον")
        }
    }

    public var sortOrder: Int {
        switch self {
        case .low: return 1
        case .medium: return 2
        case .high: return 3
        case .urgent: return 4
        }
    }

    public static func < (lhs: TaskPriority, rhs: TaskPriority) -> Bool {
        return lhs.sortOrder < rhs.sortOrder
    }

    public var color: Color {
        switch self {
        case .low: return .gray
        case .medium: return .blue
        case .high: return .orange
        case .urgent: return .red
        }
    }

    public var iconName: String {
        switch self {
        case .low: return "arrow.down"
        case .medium: return "minus"
        case .high: return "arrow.up"
        case .urgent: return "exclamationmark.triangle.fill"
        }
    }
}

public enum TaskStatus: String, Codable, CaseIterable, Identifiable {
    case pending = "Pending"
    case inProgress = "InProgress"
    case completed = "Completed"
    case cancelled = "Cancelled"

    public static var creationCases: [TaskStatus] {
        [.pending, .inProgress, .completed]
    }

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .pending: return String(localized: "Περιμένει")
        case .inProgress: return String(localized: "Δουλεύεται")
        case .completed: return String(localized: "Ολοκληρώθηκε")
        case .cancelled: return String(localized: "Ακυρώθηκε")
        }
    }

    public var sortOrder: Int {
        switch self {
        case .inProgress: return 1
        case .pending: return 2
        case .completed: return 3
        case .cancelled: return 4
        }
    }

    public var isCompleted: Bool {
        self == .completed || self == .cancelled
    }

    public var nextActiveStatus: TaskStatus {
        switch self {
        case .pending: return .inProgress
        case .inProgress: return .pending
        case .completed: return .pending
        case .cancelled: return .pending
        }
    }

    public var iconName: String {
        switch self {
        case .pending: return "clock.fill"
        case .inProgress: return "play.circle.fill"
        case .completed: return "checkmark.circle.fill"
        case .cancelled: return "slash.circle.fill"
        }
    }

    public var color: Color {
        switch self {
        case .pending: return .orange
        case .inProgress: return .blue
        case .completed: return .green
        case .cancelled: return .gray
        }
    }
}
