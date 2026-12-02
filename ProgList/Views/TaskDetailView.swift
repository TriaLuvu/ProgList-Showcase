//
//  TaskDetailView.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct TaskDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    @Bindable var task: ProgTask
    @Query private var allTasks: [ProgTask]
    @Query private var availableRepos: [ProjectRepo]
    @State private var showingEditSheet = false
    @State private var isCreatingIssue = false
    @State private var isDeletingIssue = false
    @State private var isVerifyingIssue = false
    @State private var gitHubIssueState: String? = nil
    @State private var gitHubStateReason: String? = nil
    @State private var issueCreatedMessage: String?
    @State private var copiedPromptToast: Bool = false
    @State private var showingDeleteConfirmation: Bool = false
    @State private var showingTokenAlert: Bool = false
    @State private var patTokenInput: String = ""
    @State private var llmSettingsRefresh: UUID = UUID()
    @State private var gitHubIssueSettingsRefresh: UUID = UUID()

    private var gitHubService = GitHubService.shared

    private var issueOrder: Int? {
        guard let repo = task.repoFullName, !repo.isEmpty, let _ = task.gitHubIssueNumber else { return nil }
        let repoTasks = allTasks
            .filter { $0.repoFullName == repo && $0.gitHubIssueNumber != nil }
            .sorted { ($0.gitHubIssueNumber ?? 0) < ($1.gitHubIssueNumber ?? 0) }
        if let idx = repoTasks.firstIndex(where: { $0.persistentModelID == task.persistentModelID }) {
            return idx + 1
        }
        return nil
    }

    public init(task: ProgTask) {
        self.task = task
    }

    public var body: some View {
        VStack(spacing: 0) {
            #if os(iOS)
            // Custom Navigation Header with 100% visibly separated buttons
            HStack(alignment: .center) {
                Button {
                    dismiss()
                } label: {
                    Text("Κλείσιμο")
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(.primary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color.secondary.opacity(0.12))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                Text("Λεπτομέρειες")
                    .font(.headline.weight(.semibold))

                Spacer()

                HStack(spacing: 8) {
                    Button(role: .destructive) {
                        showingDeleteConfirmation = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.red)
                            .frame(width: 32, height: 32)
                            .background(Color.red.opacity(0.12))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Διαγραφή Εργασίας")

                    Button {
                        showingEditSheet = true
                    } label: {
                        Text("Επεξεργασία")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.blue)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Color.blue.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 8)
            #endif

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                // Header Metadata Badges
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        categoryBadgeMenu
                        priorityBadgeMenu
                        Spacer(minLength: 4)
                        statusBadgeMenu
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            categoryBadgeMenu
                            priorityBadgeMenu
                            Spacer(minLength: 4)
                        }
                        statusBadgeMenu
                    }
                }

                // Title with Completion Checkbox Circle
                HStack(alignment: .top, spacing: 12) {
                    Button {
                        #if os(iOS)
                        if task.status == .completed {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        } else {
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                        }
                        #endif
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            if task.status == .completed || task.status == .cancelled {
                                task.status = .pending
                                if task.gitHubIssueNumber != nil {
                                    gitHubIssueState = "open"
                                    gitHubStateReason = nil
                                }
                            } else {
                                task.status = .completed
                                if task.gitHubIssueNumber != nil {
                                    gitHubIssueState = "closed"
                                    gitHubStateReason = "completed"
                                }
                            }
                            task.updatedAt = Date()
                        }
                        try? modelContext.save()
                        GitHubService.shared.syncTaskStatus(task: task)
                        SyncCoordinatorService.shared.recordLocalMutation()
                        SyncCoordinatorService.shared.scheduleSync(context: modelContext)
                        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                    } label: {
                        let isDone = (task.status == .completed)
                        let isCancelled = (task.status == .cancelled)
                        ZStack {
                            Circle()
                                .fill(Color.primary.opacity(0.001))
                                .frame(width: 28, height: 28)
                            Image(systemName: isCancelled ? "slash.circle.fill" : (isDone ? "checkmark.circle.fill" : "circle"))
                                .font(.system(size: 28, weight: .medium))
                                .foregroundColor(isCancelled ? .gray : (isDone ? .green : .secondary.opacity(0.7)))
                        }
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle())
                        .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel((task.status == .completed || task.status == .cancelled) ? "Σήμανση ως μη ολοκληρωμένη" : "Σήμανση ως ολοκληρωμένη")

                    Text(task.title)
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor((task.status == .completed || task.status == .cancelled) ? .secondary : .primary)
                        .strikethrough(task.status == .completed || task.status == .cancelled)
                }

                // Repo metadata & Dates
                HStack {
                    Menu {
                        let localProjects = availableRepos.filter { $0.isLocal }
                        let gitHubProjects = availableRepos.filter { !$0.isLocal && $0.isLinked }

                        if task.repoFullName != nil && !task.repoFullName!.isEmpty {
                            Button {
                                moveTask(to: nil)
                            } label: {
                                Label("Χωρίς Project (Local)", systemImage: "tray")
                            }
                            Divider()
                        }

                        if !localProjects.isEmpty {
                            Section("Local Projects") {
                                ForEach(localProjects) { repo in
                                    Button {
                                        moveTask(to: repo.fullName)
                                    } label: {
                                        HStack {
                                            Label(repo.name, systemImage: "folder.fill")
                                            if task.repoFullName == repo.fullName {
                                                Image(systemName: "checkmark")
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        if !gitHubProjects.isEmpty {
                            Section("GitHub Repositories") {
                                ForEach(gitHubProjects) { repo in
                                    Button {
                                        moveTask(to: repo.fullName)
                                    } label: {
                                        HStack {
                                            Label(repo.fullName, systemImage: "square.stack.3d.up.fill")
                                            if task.repoFullName == repo.fullName {
                                                Image(systemName: "checkmark")
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: task.repoFullName != nil ? "square.stack.3d.up.fill" : "tray")
                                .font(.caption)
                            Text(task.repoFullName ?? "Local Project (Χωρίς Repo)")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Image(systemName: "chevron.down")
                                .font(.caption2)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.secondary.opacity(0.12))
                        .foregroundColor(.primary)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .help("Μετακίνηση σε άλλο project")

                    Spacer()

                    Text("Δημιουργήθηκε: \(task.createdAt.formatted(date: .abbreviated, time: .shortened))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.bottom, 5)

                Divider()


                // GitHub Issue Section (Adaptive & Compact)
                if let repo = task.repoFullName, !repo.isEmpty, gitHubService.isAuthenticated {
                    VStack(alignment: .leading, spacing: 6) {
                        // Header Row: Logo, Title, Status & Toggle Button
                        HStack(alignment: .center, spacing: 8) {
                            gitHubHeaderTitleArea(repo: repo)
                            Spacer(minLength: 8)
                            gitHubIssueToggleSwitch(repo: repo)
                        }

                        if !GitHubIssueService.isGloballyEnabled {
                            HStack(spacing: 6) {
                                Image(systemName: "exclamationmark.circle")
                                Text("Η δημιουργία GitHub Issues είναι απενεργοποιημένη καθολικά στις ρυθμίσεις GitHub.")
                            }
                            .font(.caption2)
                            .foregroundColor(.orange)
                        } else if !GitHubIssueService.isIssueCreationEnabled(forRepo: repo) && !task.gitHubIssueEnabled && task.gitHubIssueNumber == nil {
                            HStack(spacing: 6) {
                                Image(systemName: "info.circle")
                                Text("Η αυτόματη δημιουργία issues είναι ανενεργή για το repo στις ρυθμίσεις.")
                            }
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        } else if !gitHubService.hasValidPAT(forRepo: repo) {
                            HStack(spacing: 6) {
                                Image(systemName: "key.fill")
                                Text("Απαιτείται Personal Access Token (PAT) για διαχείριση Issues.")
                                    .lineLimit(1)
                                Spacer()
                                Button("Εισαγωγή") {
                                    showingTokenAlert = true
                                }
                                .font(.caption2)
                                .fontWeight(.bold)
                            }
                            .font(.caption2)
                            .foregroundColor(.orange)
                        }

                        // Content & Actions Area
                        if let issueNumber = task.gitHubIssueNumber {
                            VStack(alignment: .leading, spacing: 8) {
                                // Top row: Status Badge, Heading & Action buttons
                                HStack(alignment: .center, spacing: 8) {
                                    let isCancelled = task.status == .cancelled
                                    let isCompleted = task.status == .completed

                                    HStack(spacing: 4) {
                                        Image(systemName: isCancelled ? "slash.circle.fill" : (isCompleted ? "checkmark.circle.fill" : "circle.circle.fill"))
                                            .font(.caption2)
                                        Text(isCancelled ? "Ακυρώθηκε (Not Planned)" : (isCompleted ? "Κλειστό (Completed)" : "Ανοιχτό Issue"))
                                            .font(.caption2)
                                            .fontWeight(.bold)
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3.5)
                                    .background((isCancelled ? Color.gray : (isCompleted ? Color.purple : Color.green)).opacity(0.15))
                                    .foregroundColor(isCancelled ? .gray : (isCompleted ? .purple : .green))
                                    .clipShape(Capsule())

                                    let issueHeadingKey: LocalizedStringKey = {
                                        if let order = issueOrder {
                                            return "\(order)ο Issue (#\(issueNumber))"
                                        } else {
                                            return "#\(issueNumber)"
                                        }
                                    }()
                                    Text(issueHeadingKey)
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.secondary)

                                    Spacer(minLength: 4)

                                    gitHubIssueActionButtons(repo: repo, issueNumber: issueNumber)
                                        .layoutPriority(1)
                                }

                                // Secondary Info: Author, Created Date, Closed Date, Comments
                                HStack(spacing: 12) {
                                    if let author = task.gitHubAuthor, !author.isEmpty {
                                        HStack(spacing: 3) {
                                            Image(systemName: "person.circle.fill")
                                                .font(.caption2)
                                            Text("@\(author)")
                                                .font(.caption2)
                                                .fontWeight(.medium)
                                        }
                                        .foregroundColor(.secondary)
                                    }

                                    HStack(spacing: 3) {
                                        Image(systemName: "calendar")
                                            .font(.caption2)
                                        Text(task.createdAt, style: .date)
                                            .font(.caption2)
                                    }
                                    .foregroundColor(.secondary)

                                    if let closedAt = task.gitHubClosedAt {
                                        HStack(spacing: 3) {
                                            Image(systemName: "checkmark.seal.fill")
                                                .font(.caption2)
                                                .foregroundColor(.purple)
                                            Text("Έκλεισε: \(closedAt, style: .date)")
                                                .font(.caption2)
                                                .foregroundColor(.purple)
                                        }
                                    }

                                    if let comments = task.gitHubCommentsCount, comments > 0 {
                                        HStack(spacing: 3) {
                                            Image(systemName: "bubble.left.and.bubble.right.fill")
                                                .font(.caption2)
                                            Text("\(comments) \(comments == 1 ? "σχόλιο" : "σχόλια")")
                                                .font(.caption2)
                                        }
                                        .foregroundColor(.secondary)
                                    }
                                }

                                // Labels row if any
                                if !task.gitHubLabels.isEmpty {
                                    HStack(spacing: 6) {
                                        Text("Ετικέτες:")
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                        ScrollView(.horizontal, showsIndicators: false) {
                                            HStack(spacing: 5) {
                                                ForEach(task.gitHubLabels) { label in
                                                    Text(label.name)
                                                        .font(.caption2)
                                                        .fontWeight(.medium)
                                                        .padding(.horizontal, 7)
                                                        .padding(.vertical, 2.5)
                                                        .background(label.displayColor.opacity(0.18))
                                                        .foregroundColor(label.displayColor)
                                                        .clipShape(Capsule())
                                                }
                                            }
                                        }
                                    }
                                    .padding(.top, 2)
                                }
                            }
                        } else if task.gitHubIssueEnabled {
                            if gitHubService.isTokenExpired || !gitHubService.hasValidPAT(forRepo: repo) {
                                HStack(spacing: 6) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundColor(.orange)
                                    Text("Απαιτείται Personal Access Token (PAT).")
                                        .font(.caption2)
                                        .foregroundColor(.orange)
                                    Spacer()
                                    Button("Σύνδεση") {
                                        showingTokenAlert = true
                                    }
                                    .font(.caption2.weight(.bold))
                                }
                                .padding(.vertical, 2)
                            }

                            HStack(spacing: 8) {
                                Text("Δεν έχει αναρτηθεί ακόμα στο GitHub.")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)

                                Spacer()

                                Button {
                                    createGitHubIssue(repoFullName: repo)
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: isCreatingIssue ? "arrow.clockwise" : "plus")
                                            .font(.system(size: 9, weight: .bold))
                                        Text(isCreatingIssue ? "Δημιουργία..." : "Δημιουργία Issue")
                                            .font(.caption2)
                                            .fontWeight(.semibold)
                                    }
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(Color.blue)
                                    .foregroundColor(.white)
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                                .disabled(isCreatingIssue)
                            }
                        } else {
                            HStack(spacing: 6) {
                                Image(systemName: "note.text")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                Text("Απλή σημείωση (χωρίς Issue). Ενεργοποιήστε τον διακόπτη παραπάνω για να γίνει GitHub Issue.")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.vertical, 2)
                        }

                        if let issueMsg = issueCreatedMessage {
                            Text(issueMsg)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .padding(.top, 1)
                                .transition(.opacity)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color.adaptiveCardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.adaptiveCardBorder, lineWidth: 1)
                    )
                    .id(gitHubIssueSettingsRefresh)
                    .onReceive(NotificationCenter.default.publisher(for: .gitHubIssueSettingsChanged)) { _ in
                        gitHubIssueSettingsRefresh = UUID()
                    }
                }

                // AI Action Section (Clean Native Card)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .center, spacing: 8) {
                        Label("AI & LLM Work Mode", systemImage: "sparkles")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(.purple)
                            .lineLimit(1)

                        Spacer(minLength: 8)

                        aiStatusCapsuleButton
                    }

                    if !LLMBridgeService.isGloballyEnabled {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.circle")
                            Text("Το AI Export είναι απενεργοποιημένο καθολικά στις ρυθμίσεις GitHub.")
                        }
                        .font(.caption2)
                        .foregroundColor(.orange)
                    } else if let repo = task.repoFullName, !repo.isEmpty, !LLMBridgeService.isAIExportEnabled(forRepo: repo) {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.circle")
                            Text("Το AI Export είναι απενεργοποιημένο για το repo '\(repo)' στις ρυθμίσεις GitHub.")
                        }
                        .font(.caption2)
                        .foregroundColor(.orange)
                    }

                    HStack(spacing: 8) {
                        Button {
                            copyLLMPrompt()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: copiedPromptToast ? "checkmark" : "doc.on.doc")
                                    .font(.caption)
                                Text(copiedPromptToast ? "Αντιγράφηκε!" : "Αντιγραφή Prompt για LLM")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(task.isEffectivelyAIExportable ? Color.purple : Color.secondary.opacity(0.12))
                            .foregroundColor(task.isEffectivelyAIExportable ? .white : .secondary)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .disabled(!task.isEffectivelyAIExportable)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Color.adaptiveCardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.adaptiveCardBorder, lineWidth: 1)
                )
                .id(llmSettingsRefresh)
                .onReceive(NotificationCenter.default.publisher(for: .llmSettingsChanged)) { _ in
                    llmSettingsRefresh = UUID()
                }

                // Task Details Section
                VStack(alignment: .leading, spacing: 8) {
                    Text("Λεπτομέρειες & Περιγραφή")
                        .font(.headline)

                    if task.taskDetails.isEmpty {
                        Text("Δεν έχει προστεθεί ακόμα αναλυτική περιγραφή.")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .italic()
                    } else {
                        Text(task.taskDetails)
                            .font(.body)
                            .textSelection(.enabled)
                    }
                }
                .padding(.top, 4)

                // LLM Notes / Output Section
                if let notes = task.llmNotes, !notes.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Σημειώσεις από LLM")
                            .font(.headline)

                        Text(notes)
                            .font(.callout)
                            .fontDesign(.monospaced)
                            .padding()
                            .background(Color.secondary.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }


            }
            .padding()
        }
        }
        #if os(macOS)
        .navigationTitle("Λεπτομέρειες")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Κλείσιμο") {
                    dismiss()
                }
            }

            ToolbarItem(placement: .primaryAction) {
                HStack(spacing: 10) {
                    Button(role: .destructive) {
                        showingDeleteConfirmation = true
                    } label: {
                        Image(systemName: "trash")
                            .foregroundColor(.red)
                    }
                    .buttonStyle(.bordered)
                    .help("Διαγραφή Εργασίας")

                    Button("Επεξεργασία") {
                        showingEditSheet = true
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        #else
        .toolbar(.hidden, for: .navigationBar)
        #endif
        .confirmationDialog(
            "Διαγραφή Εργασίας",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Διαγραφή", role: .destructive) {
                deleteEntireTask()
            }
            Button("Ακύρωση", role: .cancel) {}
        } message: {
            if task.gitHubIssueNumber != nil {
                Text("Η εργασία και το αντίστοιχο GitHub Issue θα διαγραφούν οριστικά.")
            } else {
                Text("Η εργασία θα διαγραφεί οριστικά.")
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            TaskEditView(taskToEdit: task)
        }
        .alert("Σύνδεση με Personal Access Token (PAT)", isPresented: $showingTokenAlert) {
            SecureField("ghp_...", text: $patTokenInput)
            Button("Σύνδεση") {
                let clean = patTokenInput.trimmingCharacters(in: .whitespacesAndNewlines)
                if !clean.isEmpty {
                    Task {
                        _ = await gitHubService.login(token: clean)
                        patTokenInput = ""
                        await verifyGitHubIssue(showFeedback: true, forceRefresh: true)
                    }
                }
            }
            Button("Ακύρωση", role: .cancel) {
                patTokenInput = ""
            }
        } message: {
            Text("Εισάγετε ένα έγκυρο Personal Access Token με δικαιώματα repo και user.")
        }
        #if os(macOS)
        .frame(minWidth: 560, idealWidth: 650, minHeight: 480, idealHeight: 620)
        #endif
        .task {
            // Check immediately on appear
            await verifyGitHubIssue(showFeedback: false, isBackgroundPoll: false)

            // Intelligent adaptive polling: fast initial check, then graceful backoff
            var delaySeconds: Double = 3.5
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(delaySeconds * 1_000_000_000))
                guard !Task.isCancelled else { break }
                #if os(iOS)
                if scenePhase != .active {
                    try? await Task.sleep(nanoseconds: 5_000_000_000)
                    continue
                }
                #endif
                await verifyGitHubIssue(showFeedback: false, isBackgroundPoll: true)
                // Gradually back off to 15s max to preserve GitHub API quotas and device battery
                if delaySeconds < 15.0 {
                    delaySeconds = min(delaySeconds * 1.5, 15.0)
                }
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                Task {
                    await verifyGitHubIssue(showFeedback: false, isBackgroundPoll: true)
                }
            }
        }
    }

    private func moveTask(to targetRepo: String?) {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif
        Task {
            await TaskMoveService.moveTask(task, toRepo: targetRepo, modelContext: modelContext)
        }
    }

    private func verifyGitHubIssue(showFeedback: Bool = false, isBackgroundPoll: Bool = false, forceRefresh: Bool = false) async {
        guard let repo = task.repoFullName, !repo.isEmpty,
              let issueNumber = task.gitHubIssueNumber else { return }

        if !isBackgroundPoll {
            await MainActor.run { isVerifyingIssue = true }
        }

        let result = await gitHubService.checkIssueStatus(repoFullName: repo, issueNumber: issueNumber, forceRefresh: forceRefresh)

        await MainActor.run {
            if !isBackgroundPoll {
                isVerifyingIssue = false
            }

            switch result {
            case .notModified:
                if showFeedback {
                    let isOpen = (gitHubIssueState == "open")
                    let stateLabel: String
                    if !isOpen {
                        stateLabel = (gitHubStateReason == "not_planned" ? String(localized: "Κλειστό (Not Planned)") : String(localized: "Κλειστό (Completed)"))
                    } else {
                        stateLabel = String(localized: "Ανοιχτό (Open)")
                    }
                    issueCreatedMessage = String(localized: "Το Issue #\(issueNumber) είναι συγχρονισμένο [\(stateLabel)].")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                        withAnimation { issueCreatedMessage = nil }
                    }
                }

            case .deletedOrNotFound:
                // NEVER wipe task.gitHubIssueNumber automatically! A 404/410 can occur due to
                // private repository permissions, unauthenticated mobile sessions, or temporary network glitches.
                // We preserve the user's issue number and show an informative message.
                issueCreatedMessage = String(localized: "Το Issue #\(issueNumber) δεν βρέθηκε στο GitHub. Ελέγξτε τη σύνδεση ή τα δικαιώματα.")
                DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                    withAnimation {
                        issueCreatedMessage = nil
                    }
                }

            case .exists(let isOpen, let state, let stateReason):
                withAnimation {
                    gitHubIssueState = state
                    gitHubStateReason = stateReason
                }
                if !isOpen {
                    if stateReason == "not_planned" {
                        if task.status != .cancelled {
                            #if os(iOS)
                            UINotificationFeedbackGenerator().notificationOccurred(.warning)
                            #endif
                            withAnimation(.easeInOut(duration: 0.35)) {
                                task.status = .cancelled
                                task.updatedAt = Date()
                            }
                            try? modelContext.save()
                            LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                            issueCreatedMessage = String(localized: "Το Issue έκλεισε ως Not Planned στο GitHub ➔ Η εργασία σημειώθηκε ως Ακυρώθηκε!")
                            DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
                                withAnimation { issueCreatedMessage = nil }
                            }
                        }
                    } else {
                        if task.status != .completed {
                            #if os(iOS)
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                            #endif
                            withAnimation(.easeInOut(duration: 0.35)) {
                                task.status = .completed
                                task.updatedAt = Date()
                            }
                            try? modelContext.save()
                            LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                            issueCreatedMessage = String(localized: "Το Issue έκλεισε στο GitHub ➔ Η εργασία σημειώθηκε ως Ολοκληρώθηκε!")
                            DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
                                withAnimation { issueCreatedMessage = nil }
                            }
                        }
                    }
                } else if isOpen && (task.status == .completed || task.status == .cancelled) {
                    if !isBackgroundPoll && stateReason == "reopened" {
                        #if os(iOS)
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        #endif
                        withAnimation(.easeInOut(duration: 0.35)) {
                            task.status = .pending
                            task.gitHubIssueState = "open"
                            task.gitHubIssueStateReason = "reopened"
                            task.updatedAt = Date()
                        }
                        try? modelContext.save()
                        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                        issueCreatedMessage = String(localized: "Το Issue άνοιξε ξανά στο GitHub ➔ Η εργασία επανήλθε σε Περιμένει!")
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
                            withAnimation { issueCreatedMessage = nil }
                        }
                    } else if gitHubService.hasValidPAT(forRepo: repo) {
                        // Remote is open but task was completed locally: push closure to GitHub so GitHub matches local state
                        gitHubService.syncTaskStatus(task: task)
                    }
                } else if showFeedback {
                    let stateLabel: String
                    if !isOpen {
                        stateLabel = (stateReason == "not_planned" ? String(localized: "Κλειστό (Not Planned)") : String(localized: "Κλειστό (Completed)"))
                    } else {
                        stateLabel = String(localized: "Ανοιχτό (Open)")
                    }
                    issueCreatedMessage = String(localized: "Το Issue #\(issueNumber) είναι \(stateLabel) στο GitHub.")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                        withAnimation { issueCreatedMessage = nil }
                    }
                }

            case .unknown:
                if showFeedback {
                    issueCreatedMessage = String(localized: "Δεν ήταν δυνατός ο έλεγχος του Issue στο GitHub.")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                        withAnimation { issueCreatedMessage = nil }
                    }
                }
            }
        }
    }


    private func createGitHubIssue(repoFullName: String) {
        guard gitHubService.hasValidPAT(forRepo: repoFullName) else {
            showingTokenAlert = true
            return
        }

        isCreatingIssue = true
        issueCreatedMessage = nil

        Task {
            let issue = await gitHubService.createIssue(
                repoFullName: repoFullName,
                title: "[\(task.category.rawValue)] \(task.title)",
                body: task.taskDetails
            )

            await MainActor.run {
                isCreatingIssue = false
                if let issue = issue {
                    task.gitHubIssueNumber = issue.number
                    gitHubIssueState = "open"
                    issueCreatedMessage = String(localized: "Δημιουργήθηκε επιτυχώς GitHub Issue #\(issue.number)!")
                } else {
                    if gitHubService.isTokenExpired || !gitHubService.hasValidPAT(forRepo: repoFullName) {
                        showingTokenAlert = true
                    }
                    issueCreatedMessage = String(localized: "Αποτυχία δημιουργίας GitHub Issue. Ελέγξτε τη σύνδεση.")
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    withAnimation {
                        issueCreatedMessage = nil
                    }
                }
            }
        }
    }

    private func deleteGitHubIssue(repoFullName: String, issueNumber: Int) {
        guard gitHubService.hasValidPAT(forRepo: repoFullName) else {
            showingTokenAlert = true
            return
        }

        isDeletingIssue = true
        issueCreatedMessage = nil
        GitHubIssueService.markIssueAsDeleted(repoFullName: repoFullName, issueNumber: issueNumber)

        Task {
            let result = await gitHubService.deleteIssueFromGitHub(
                repoFullName: repoFullName,
                issueNumber: issueNumber
            )

            await MainActor.run {
                isDeletingIssue = false
                switch result {
                case .permanentlyDeleted:
                    #if os(iOS)
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    #endif
                    withAnimation {
                        task.gitHubIssueNumber = nil
                        task.updatedAt = Date()
                    }
                    try? modelContext.save()
                    LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                    issueCreatedMessage = String(localized: "Το Issue #\(issueNumber) διαγράφηκε οριστικά από το GitHub!")

                case .closed:
                    #if os(iOS)
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    #endif
                    withAnimation {
                        task.gitHubIssueNumber = nil
                        task.updatedAt = Date()
                    }
                    try? modelContext.save()
                    LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
                    issueCreatedMessage = String(localized: "Το Issue #\(issueNumber) έκλεισε επιτυχώς στο GitHub!")

                case .failed(let errorReason):
                    issueCreatedMessage = String(localized: "Αποτυχία: \(errorReason)")
                }

                DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
                    withAnimation {
                        issueCreatedMessage = nil
                    }
                }
            }
        }
    }

    private func deleteEntireTask() {
        #if os(iOS)
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        #endif

        let repo = task.repoFullName
        let issueNum = task.gitHubIssueNumber
        let taskId = task.id
        SyncCoordinatorService.markTaskAsDeleted(taskId)

        dismiss()

        withAnimation {
            modelContext.delete(task)
            try? modelContext.save()
            SyncCoordinatorService.shared.scheduleSync(context: modelContext)
            LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
        }

        if let repo = repo, let issueNum = issueNum {
            Task {
                await GitHubIssueService.removeIssueForTask(repoFullName: repo, issueNumber: issueNum)
            }
        }
    }

    private func updateCategory(to newCategory: TaskCategory) {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif

        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            task.category = newCategory
            task.updatedAt = Date()
        }

        try? modelContext.save()
        SyncCoordinatorService.shared.scheduleSync(context: modelContext)
        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
    }

    private func updatePriority(to newPriority: TaskPriority) {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif

        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            task.priority = newPriority
            task.updatedAt = Date()
        }

        try? modelContext.save()
        SyncCoordinatorService.shared.scheduleSync(context: modelContext)
        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
    }

    private func updateStatus(to newStatus: TaskStatus) {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif

        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            task.status = newStatus
            if task.gitHubIssueNumber != nil {
                if newStatus == .cancelled {
                    gitHubIssueState = "closed"
                    gitHubStateReason = "not_planned"
                } else if newStatus == .completed {
                    gitHubIssueState = "closed"
                    gitHubStateReason = "completed"
                } else {
                    gitHubIssueState = "open"
                    gitHubStateReason = nil
                }
            }
            task.updatedAt = Date()
        }

        try? modelContext.save()
        GitHubService.shared.syncTaskStatus(task: task)
        SyncCoordinatorService.shared.scheduleSync(context: modelContext)
        LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
    }

    @ViewBuilder
    private func gitHubIssueActionButtons(repo: String, issueNumber: Int) -> some View {
        HStack(spacing: 8) {
            if let url = URL(string: "https://github.com/\(repo)/issues/\(issueNumber)") {
                Link(destination: url) {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up.right.square")
                            .font(.caption)
                        Text("Άνοιγμα")
                            .font(.caption)
                            .fontWeight(.medium)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.blue.opacity(0.12))
                    .foregroundColor(.blue)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .fixedSize(horizontal: true, vertical: true)
            }

            Button(role: .destructive) {
                deleteGitHubIssue(repoFullName: repo, issueNumber: issueNumber)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: isDeletingIssue ? "arrow.clockwise" : "trash")
                        .font(.caption)
                    Text(isDeletingIssue ? "..." : "Διαγραφή")
                        .font(.caption)
                        .fontWeight(.medium)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.red.opacity(0.1))
                .foregroundColor(.red)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
            .disabled(isDeletingIssue)
            .fixedSize(horizontal: true, vertical: true)
        }
    }

    @ViewBuilder
    private var categoryBadgeMenu: some View {
        Menu {
            ForEach(TaskCategory.allCases) { cat in
                Button {
                    updateCategory(to: cat)
                } label: {
                    HStack {
                        Label(cat.displayName, systemImage: cat.iconName)
                        if task.category == cat {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: task.category.iconName)
                Text(task.category.displayName)
                    .fontWeight(.semibold)
                    .lineLimit(1)
            }
            .font(.subheadline)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(task.category.color.opacity(0.15))
            .foregroundColor(task.category.color)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .fixedSize()
    }

    @ViewBuilder
    private var priorityBadgeMenu: some View {
        Menu {
            ForEach(TaskPriority.allCases) { prio in
                Button {
                    updatePriority(to: prio)
                } label: {
                    HStack {
                        Label(prio.displayName, systemImage: prio.iconName)
                        if task.priority == prio {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: task.priority.iconName)
                Text(task.priority.displayName)
                    .fontWeight(.bold)
                    .lineLimit(1)
            }
            .font(.subheadline)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(task.priority.color.opacity(0.15))
            .foregroundColor(task.priority.color)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .fixedSize()
    }

    @ViewBuilder
    private var statusBadgeMenu: some View {
        Menu {
            ForEach(TaskStatus.allCases) { stat in
                Button {
                    updateStatus(to: stat)
                } label: {
                    HStack {
                        Label(stat.displayName, systemImage: stat.iconName)
                        if task.status == stat {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: task.status.iconName)
                Text(task.status.displayName)
                    .fontWeight(.medium)
                    .lineLimit(1)
            }
            .font(.subheadline)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(task.status.color.opacity(0.15))
            .foregroundColor(task.status.color)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .fixedSize()
    }

    private func copyLLMPrompt() {
        let prompt = LLMBridgeService.generateSingleTaskPrompt(task: task, repo: nil)
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(prompt, forType: .string)
        #else
        UIPasteboard.general.string = prompt
        #endif

        withAnimation {
            copiedPromptToast = true
        }

        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            await MainActor.run {
                withAnimation {
                    copiedPromptToast = false
                }
            }
        }
    }

    // MARK: - GitHub Issue & AI Adaptive Helpers

    @ViewBuilder
    private func gitHubHeaderTitleArea(repo: String) -> some View {
        HStack(alignment: .center, spacing: 8) {
            GitHubLogoShape()
                .fill(Color.blue)
                .frame(width: 20, height: 20)

            Text("GitHub Issue")
                .font(.subheadline)
                .fontWeight(.bold)
                .lineLimit(1)

            if task.gitHubIssueNumber != nil {
                let isNotPlanned = (gitHubStateReason == "not_planned" || task.status == .cancelled)
                let isClosed = (gitHubIssueState == "closed" || task.status == .completed || isNotPlanned)

                HStack(spacing: 3) {
                    if isNotPlanned {
                        Image(systemName: "slash.circle.fill")
                            .font(.system(size: 8))
                        Text("Not Planned")
                            .font(.system(size: 10, weight: .semibold))
                    } else if isClosed {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 8))
                        Text("Κλειστό")
                            .font(.system(size: 10, weight: .semibold))
                    } else {
                        Image(systemName: "circle.circle.fill")
                            .font(.system(size: 8))
                        Text("Ανοιχτό")
                            .font(.system(size: 10, weight: .semibold))
                    }
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(isNotPlanned ? Color.gray.opacity(0.15) : (isClosed ? Color.purple.opacity(0.12) : Color.green.opacity(0.15)))
                .foregroundColor(isNotPlanned ? .gray : (isClosed ? .purple : .green))
                .clipShape(Capsule())
                .fixedSize()

                if isVerifyingIssue {
                    ProgressView()
                        .scaleEffect(0.55)
                        .frame(width: 12, height: 12)
                } else {
                    Button {
                        Task {
                            await verifyGitHubIssue(showFeedback: true, isBackgroundPoll: false, forceRefresh: true)
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("Έλεγχος κατάστασης στο GitHub")
                }
            }
        }
    }

    @ViewBuilder
    private func gitHubIssueToggleSwitch(repo: String) -> some View {
        let isLinkedToIssue = (task.gitHubIssueNumber != nil) || task.gitHubIssueEnabled

        HStack(spacing: 8) {
            Text(isLinkedToIssue ? "Με Issue" : "Χωρίς Issue")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(isLinkedToIssue ? .blue : .secondary)

            Toggle("", isOn: Binding(
                get: {
                    (task.gitHubIssueNumber != nil) || task.gitHubIssueEnabled
                },
                set: { newValue in
                    let oldIssueNum = task.gitHubIssueNumber
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        task.gitHubIssueEnabled = newValue
                        task.updatedAt = Date()
                        if !newValue {
                            task.gitHubIssueNumber = nil
                        }
                    }
                    try? modelContext.save()
                    SyncCoordinatorService.shared.recordLocalMutation()
                    SyncCoordinatorService.shared.scheduleSync(context: modelContext)

                    if newValue {
                        if task.gitHubIssueNumber == nil && GitHubIssueService.isGloballyEnabled {
                            createGitHubIssue(repoFullName: repo)
                        }
                    } else if let num = oldIssueNum {
                        deleteGitHubIssue(repoFullName: repo, issueNumber: num)
                    }

                    #if os(iOS)
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    #endif
                }
            ))
            .labelsHidden()
            .toggleStyle(.switch)
            .tint(.blue)
            .fixedSize()
        }
        .help("Διακόπτης: ενεργοποιεί ή αφαιρεί αυτή τη σημείωση από τα GitHub Issues")
    }

    @ViewBuilder
    private func createIssueButton(repo: String) -> some View {
        Button {
            if !task.gitHubIssueEnabled {
                task.gitHubIssueEnabled = true
                task.updatedAt = Date()
                try? modelContext.save()
                SyncCoordinatorService.shared.scheduleSync(context: modelContext)
            }
            createGitHubIssue(repoFullName: repo)
        } label: {
            HStack(spacing: 5) {
                Image(systemName: isCreatingIssue ? "arrow.clockwise" : "plus.circle.fill")
                    .font(.caption)
                Text(isCreatingIssue ? "Δημιουργία..." : "Δημιουργία Issue")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(GitHubIssueService.isGloballyEnabled ? Color.blue : Color.secondary.opacity(0.35))
            .foregroundColor(.white)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: true, vertical: false)
        .disabled(isCreatingIssue || !GitHubIssueService.isGloballyEnabled)
    }

    @ViewBuilder
    private var aiStatusCapsuleButton: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                task.llmExportable.toggle()
                task.updatedAt = Date()
            }
            try? modelContext.save()
            SyncCoordinatorService.shared.scheduleSync(context: modelContext)
            LLMBridgeService.syncAutoExportAll(modelContext: modelContext)
            #if os(iOS)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            #endif
        } label: {
            HStack(spacing: 5) {
                Image(systemName: task.isEffectivelyAIExportable ? "checkmark.circle.fill" : "circle")
                    .font(.caption)
                Text(aiStatusButtonTitle)
                    .font(.caption)
                    .fontWeight(.bold)
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(task.isEffectivelyAIExportable ? Color.purple.opacity(0.18) : Color.secondary.opacity(0.12))
            .foregroundColor(task.isEffectivelyAIExportable ? .purple : .secondary)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: true, vertical: false)
        .help("Εναλλαγή διαθεσιμότητας για AI / LLM Export")
    }

    private var aiStatusButtonTitle: LocalizedStringKey {
        if task.isEffectivelyAIExportable {
            return "AI Ready"
        } else if !task.llmExportable {
            return "Χωρίς AI"
        } else if !LLMBridgeService.isGloballyEnabled {
            return "Ανενεργό Καθολικά"
        } else {
            return "Ανενεργό στο Repo"
        }
    }
}
