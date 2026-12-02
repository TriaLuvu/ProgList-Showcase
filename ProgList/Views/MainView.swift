//
//  MainView.swift
//  ProgList
//

import SwiftUI
import SwiftData

enum SettingsRoute: Hashable {
    case gitHubRepos
}

public struct MainView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @State private var sidebarSelection: SidebarSelection? = .localFolder

    @Query private var folders: [ProjectFolder]

    @State private var showingGlobalAddTaskSheet: Bool = false
    @State private var showingGlobalAddProjectSheet: Bool = false

    public init() {}

    private var defaultLocalFolder: ProjectFolder? {
        folders.first(where: { $0.isDefault })
    }

    public var body: some View {
        #if os(macOS)
        macOSLayout
            .onAppear {
                GitHubIssueService.healPoisonedTombstones()
                LocalPeerSyncService.shared.start(context: modelContext)
                SyncCoordinatorService.shared.startPeriodicSync(context: modelContext)
                Task(priority: .utility) {
                    ProgTask.cleanupDuplicates(in: modelContext)
                    LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                }
            }
            .onDisappear {
                SyncCoordinatorService.shared.stopPeriodicSync()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    Task {
                        await SyncCoordinatorService.shared.syncAll(context: modelContext)
                    }
                }
            }
            .task {
                await SyncCoordinatorService.shared.syncAll(context: modelContext)
            }
            .onReceive(NotificationCenter.default.publisher(for: Notification.Name("SwitchToSettingsTab"))) { _ in
                sidebarSelection = .settings
            }
            .onReceive(NotificationCenter.default.publisher(for: Notification.Name("SyncNowShortcut"))) { _ in
                Task {
                    await SyncCoordinatorService.shared.syncAll(context: modelContext)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: Notification.Name("AddNewTaskShortcut"))) { _ in
                showingGlobalAddTaskSheet = true
            }
            .onReceive(NotificationCenter.default.publisher(for: Notification.Name("AddNewProjectShortcut"))) { _ in
                showingGlobalAddProjectSheet = true
            }
            .sheet(isPresented: $showingGlobalAddTaskSheet) {
                let repoName: String? = {
                    if case .project(let p) = sidebarSelection {
                        return p.fullName
                    }
                    return nil
                }()
                TaskEditView(initialRepoFullName: repoName)
            }
            .sheet(isPresented: $showingGlobalAddProjectSheet) {
                LocalProjectEditSheet()
            }
        #else
        if horizontalSizeClass == .compact {
            iOSCompactLayout
                .onAppear {
                    GitHubIssueService.healPoisonedTombstones()
                    LocalPeerSyncService.shared.start(context: modelContext)
                    SyncCoordinatorService.shared.startPeriodicSync(context: modelContext)
                    Task(priority: .utility) {
                        ProgTask.cleanupDuplicates(in: modelContext)
                        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                    }
                }
                .onDisappear {
                    SyncCoordinatorService.shared.stopPeriodicSync()
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        Task {
                            await SyncCoordinatorService.shared.syncAll(context: modelContext)
                        }
                    }
                }
                .task {
                    await SyncCoordinatorService.shared.syncAll(context: modelContext)
                }
        } else {
            macOSLayout
                .onAppear {
                    GitHubIssueService.healPoisonedTombstones()
                    LocalPeerSyncService.shared.start(context: modelContext)
                    SyncCoordinatorService.shared.startPeriodicSync(context: modelContext)
                    Task(priority: .utility) {
                        ProgTask.cleanupDuplicates(in: modelContext)
                        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                    }
                }
                .onDisappear {
                    SyncCoordinatorService.shared.stopPeriodicSync()
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        Task {
                            await SyncCoordinatorService.shared.syncAll(context: modelContext)
                        }
                    }
                }
                .task {
                    await SyncCoordinatorService.shared.syncAll(context: modelContext)
                }
                .onReceive(NotificationCenter.default.publisher(for: Notification.Name("SwitchToSettingsTab"))) { _ in
                    sidebarSelection = .settings
                }
        }
        #endif
    }

    // Split View Layout (macOS & iPad)
    private var macOSLayout: some View {
        NavigationSplitView {
            SidebarView(selection: $sidebarSelection)
                #if os(macOS)
                .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 320)
                #endif
        } detail: {
            switch sidebarSelection {
            case .localFolder, .none:
                FolderDetailView(folder: defaultLocalFolder, isGitHubFolder: false) { project in
                    sidebarSelection = .project(project)
                }
            case .gitHubFolder:
                FolderDetailView(folder: nil, isGitHubFolder: true) { project in
                    sidebarSelection = .project(project)
                }
            case .customFolder(let folder):
                FolderDetailView(folder: folder, isGitHubFolder: false) { project in
                    sidebarSelection = .project(project)
                }
            case .project(let project):
                ProjectTaskPanel(project: project)
                    .id(project.fullName)
            case .gitHubProjectsPanel:
                NavigationStack {
                    GitHubProjectsPanelView()
                        .navigationDestination(for: SideMenuRoute.self) { route in
                            SideMenuView.destinationView(for: route)
                        }
                }
            case .gitHubRepos:
                NavigationStack {
                    GitHubRepositoriesView()
                        .navigationDestination(for: SideMenuRoute.self) { route in
                            SideMenuView.destinationView(for: route)
                        }
                }
            case .gitHubSettings:
                NavigationStack {
                    GitHubView()
                        .navigationDestination(for: SideMenuRoute.self) { route in
                            SideMenuView.destinationView(for: route)
                        }
                }
            case .appearance:
                NavigationStack {
                    AppearanceSettingsView()
                }
            case .account, .settings:
                NavigationStack {
                    AccountSettingsView()
                }
            case .info:
                NavigationStack {
                    InfoAboutView()
                }
            }
        }
    }

    // Single Project Panel Layout (iPhone - No TabBar)
    private var iOSCompactLayout: some View {
        ProjectFoldersListView()
    }
}
