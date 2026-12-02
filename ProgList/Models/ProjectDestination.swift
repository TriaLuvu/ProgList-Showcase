//
//  ProjectDestination.swift
//  ProgList
//

import Foundation

public enum ProjectDestination: Hashable, Sendable {
    case gitHubFolder
    case folder(UUID)
    case project(UUID)
    case settings
}
