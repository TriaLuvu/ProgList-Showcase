//
//  ProjectTaskPanel.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct ProjectTaskPanel: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    let project: ProjectRepo

    @Query private var allTasks: [ProgTask]
    @State private var showingEditProjectSheet: Bool = false
    @State private var showingAddTaskSheet: Bool = false
    @State private var showingWebLoginSheet: Bool = false
    @State private var isRefreshingIssues: Bool = false
    private var gitHubService = GitHubService.shared

    public init(project: ProjectRepo) {
        self.project = project
    }

    private var projectTasks: [ProgTask] {
        allTasks.filter { project.matchesRepo(fullName: $0.repoFullName ?? "") }
    }

    private var pendingCount: Int {
        projectTasks.filter { $0.status == .pending }.count
    }

    private var inProgressCount: Int {
        projectTasks.filter { $0.status == .inProgress }.count
    }

    private var completedCount: Int {
        projectTasks.filter { $0.status == .completed }.count
    }

    private var cancelledCount: Int {
        projectTasks.filter { $0.status == .cancelled }.count
    }

    private var totalIssuesCount: Int {
        projectTasks.filter { $0.gitHubIssueNumber != nil }.count
    }

    private var openIssuesCount: Int {
        projectTasks.filter { $0.gitHubIssueNumber != nil && !$0.status.isCompleted }.count
    }

    private var closedIssuesCount: Int {
        projectTasks.filter { $0.gitHubIssueNumber != nil && $0.status.isCompleted }.count
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Adaptive Project Header Bar
            headerContent

            if !project.isLocal && !gitHubService.hasValidPAT(forRepo: project.fullName) {
                HStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                        .font(.system(size: 14, weight: .semibold))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(gitHubService.isTokenExpired ? "Η σύνδεση GitHub έληξε" : "Απαιτείται 1-Click Σύνδεση GitHub")
                            .font(.caption.weight(.semibold))
                        Text(gitHubService.isTokenExpired ? "Πατήστε Επανασύνδεση για να συγχρονιστούν τα παλαιά & νέα issues." : "Για αυτόματη διαγραφή & συγχρονισμό GitHub Issues.")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Button(gitHubService.isTokenExpired ? "Επανασύνδεση" : "Σύνδεση") {
                        showingWebLoginSheet = true
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color.orange.opacity(0.12))
            }

            Divider()

            // Scoped Task List for this Project
            TaskListView(repoFilter: project.fullName)
                .id(project.fullName)
        }
        .navigationTitle(project.name)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingAddTaskSheet = true
                } label: {
                    Image(systemName: "plus")
                }
                .help("Νέα Εργασία")
            }
        }
        .sheet(isPresented: $showingEditProjectSheet) {
            LocalProjectEditSheet(projectToEdit: project)
        }
        .sheet(isPresented: $showingAddTaskSheet) {
            TaskEditView(initialRepoFullName: project.fullName)
        }
        .sheet(isPresented: $showingWebLoginSheet) {
            GitHubTokenLoginSheet()
        }
        .task(id: project.fullName) {
            await GitHubIssueService.syncIssuesForRepository(project: project, modelContext: modelContext)
        }
    }

    @ViewBuilder
    private var headerContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            ViewThatFits(in: .horizontal) {
                // Wide Layout: Title/Info on Left, Buttons on Right
                HStack(alignment: .center, spacing: 12) {
                    projectInfoSection
                    Spacer(minLength: 8)
                    projectActionButtons
                }

                // Compact Layout: Title/Info on Top Row, Action Buttons on Second Row
                VStack(alignment: .leading, spacing: 8) {
                    projectInfoSection
                    HStack(spacing: 8) {
                        projectActionButtons
                        Spacer(minLength: 0)
                    }
                }
            }

            // Optional Description (compact 1-line)
            if let desc = project.repoDescription, !desc.isEmpty {
                Text(desc)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            // Bottom Row: Calm Progress & Status Summary
            if !projectTasks.isEmpty {
                HStack(spacing: 8) {
                    let total = projectTasks.count
                    let progress = total > 0 ? Double(completedCount) / Double(total) : 0.0

                    ProgressView(value: progress)
                        .progressViewStyle(.linear)
                        .frame(width: 60)
                        .tint(completedCount == total ? .green : .blue)

                    Text("\(completedCount)/\(total) ολοκληρωμένες")
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)

                    if pendingCount > 0 {
                        Text("•")
                            .font(.caption2)
                            .foregroundColor(.secondary.opacity(0.4))
                        Text("\(pendingCount) σε εκκρεμότητα")
                            .font(.caption2)
                            .foregroundColor(.orange)
                    }

                    if inProgressCount > 0 {
                        Text("•")
                            .font(.caption2)
                            .foregroundColor(.secondary.opacity(0.4))
                        Text("\(inProgressCount) σε εξέλιξη")
                            .font(.caption2)
                            .foregroundColor(.blue)
                    }

                    if !project.isLocal && openIssuesCount > 0 {
                        Text("•")
                            .font(.caption2)
                            .foregroundColor(.secondary.opacity(0.4))
                        HStack(spacing: 3) {
                            Image(systemName: "circle.circle.fill")
                                .font(.system(size: 8))
                            Text("\(openIssuesCount) issues")
                                .font(.caption2)
                        }
                        .foregroundColor(.green)
                    }

                    Spacer(minLength: 0)
                }
                .padding(.top, 2)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.adaptiveBackground)
    }

    @ViewBuilder
    private var projectInfoSection: some View {
        HStack(alignment: .center, spacing: 10) {
            if project.isLocal {
                Image(systemName: "desktopcomputer")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.orange)
                    .frame(width: 34, height: 34)
                    .background(Color.orange.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                GitHubLogoShape()
                    .fill(Color.blue)
                    .frame(width: 18, height: 18)
                    .frame(width: 34, height: 34)
                    .background(Color.blue.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(project.name)
                        .font(.headline)
                        .fontWeight(.bold)
                        .lineLimit(1)

                    Text(project.isLocal ? "Local" : "GitHub Repo")
                        .font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(project.isLocal ? Color.orange.opacity(0.12) : Color.blue.opacity(0.12))
                        .foregroundColor(project.isLocal ? .orange : .blue)
                        .clipShape(Capsule())
                }

                if let path = project.localFolderPath, !path.isEmpty {
                    Text(path)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                } else if !project.isLocal {
                    Text(project.fullName)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
        }
    }

    @ViewBuilder
    private var projectActionButtons: some View {
        HStack(spacing: 8) {
            if project.isLocal {
                if let path = project.localFolderPath, !path.isEmpty {
                    Button {
                        #if os(macOS)
                        let url = URL(fileURLWithPath: path)
                        NSWorkspace.shared.open(url)
                        #else
                        if let url = URL(string: "shareddocuments://\(path)") {
                            UIApplication.shared.open(url)
                        }
                        #endif
                    } label: {
                        Label("Finder", systemImage: "folder")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(horizontalSizeClass == .compact ? .small : .regular)
                    .help("Άνοιγμα φακέλου στο Finder")
                }

                Button {
                    showingEditProjectSheet = true
                } label: {
                    Label("Επεξεργασία", systemImage: "pencil")
                }
                .buttonStyle(.bordered)
                .controlSize(horizontalSizeClass == .compact ? .small : .regular)
                .help("Επεξεργασία Project")
            } else {
                Button {
                    Task {
                        isRefreshingIssues = true
                        await GitHubIssueService.syncIssuesForRepository(project: project, modelContext: modelContext)
                        isRefreshingIssues = false
                    }
                } label: {
                    Label(isRefreshingIssues ? "..." : "Ανανέωση Issues", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)
                .controlSize(horizontalSizeClass == .compact ? .small : .regular)
                .disabled(isRefreshingIssues)
                .help("Άμεσος συγχρονισμός ανοιχτών & κλειστών GitHub Issues")

                if let url = URL(string: "https://github.com/\(project.fullName)") {
                    Link(destination: url) {
                        Label("GitHub", systemImage: "arrow.up.right.square")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(horizontalSizeClass == .compact ? .small : .regular)
                    .help("Άνοιγμα στο GitHub")
                }
            }

            #if os(macOS)
            // Prominent Primary Action: New Task (macOS split-view detail)
            Button {
                showingAddTaskSheet = true
            } label: {
                Label("Νέα Εργασία", systemImage: "plus")
                    .fontWeight(.semibold)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)
            .help("Νέα Εργασία")
            #endif
        }
    }
}

// Helper badge component for Task statistics inside the panel
struct StatBadge: View {
    let title: String
    let count: Int
    let color: Color
    let icon: String

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 8))
                .foregroundColor(color)
            Text("\(count)")
                .font(.caption2)
                .fontWeight(.bold)
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 5))
    }
}
