//
//  AccountSettingsView.swift
//  ProgList
//

import SwiftUI
import SwiftData
import PhotosUI
import AuthenticationServices

public struct AccountSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Query private var savedRepos: [ProjectRepo]

    @AppStorage("userFullName") private var fullName: String = ""
    @AppStorage("userHandle") private var userHandle: String = ""
    @AppStorage("userEmail") private var userEmail: String = ""
    @AppStorage("userAvatarColorHex") private var avatarColorHex: String = "blue"
    @AppStorage("userAvatarImageData") private var customAvatarData: Data = Data()

    @Bindable private var gitHubService = GitHubService.shared
    @Bindable private var googleAuth = GoogleAuthService.shared
    @Bindable private var oauthService = GoogleOAuthService.shared
    @Bindable private var iCloudAuth = ICloudAuthService.shared
    @Bindable private var authManager = AuthSessionManager.shared

    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var showPhotoDialog: Bool = false
    @State private var showPhotosPicker: Bool = false
    @State private var showCamera: Bool = false

    @State private var showSaveSuccessAlert: Bool = false

    // Authentication Sheets & Alerts
    @State private var showNativeAppleSignInSheet: Bool = false
    @State private var showICloudSheet: Bool = false
    @State private var showGoogleLoginSheet: Bool = false
    @State private var showWebLoginSheet: Bool = false
    @State private var webLoginUrl: URL = GitHubWebLoginSheet.defaultLoginUrl
    @State private var showAddByUsernameAlert: Bool = false
    @State private var newUsernameInput: String = ""
    @State private var showAddByTokenAlert: Bool = false
    @State private var showTokenLoginSheet: Bool = false
    @State private var newTokenInput: String = ""
    @State private var showSignOutConfirmation: Bool = false
    @State private var showDeleteAccountConfirmation: Bool = false
    @State private var isDeletingAccount: Bool = false
    @State private var accountToDisconnect: GitHubAccount? = nil
    @State private var showDisconnectAccountAlert: Bool = false

    private let availableColors: [String] = ["blue", "purple", "cyan", "orange", "green", "pink"]

    public init() {}

    public var body: some View {
        Form {
            // Section 1: Profile Avatar & Basic Info
            Section(header: Text("Εικονίδιο & Στοιχεία Προφίλ")) {
                HStack(spacing: 18) {
                    Button {
                        showPhotoDialog = true
                    } label: {
                        ZStack(alignment: .bottomTrailing) {
                            UserAvatarView(
                                size: 70,
                                fullName: fullName,
                                colorHex: avatarColorHex,
                                customImageData: customAvatarData
                            )

                            Image(systemName: "person.crop.circle.fill")
                                .font(.system(size: 24))
                                .foregroundColor(.blue)
                                .background(Circle().fill(Color.white).frame(width: 20, height: 20))
                                .offset(x: 2, y: 2)
                        }
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(fullName.isEmpty ? "Χρήστης ProgList" : fullName)
                            .font(.headline)
                        Text("@\(userHandle)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text(userEmail)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.vertical, 8)

                if customAvatarData.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Χρώμα Εικονιδίου:")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        HStack(spacing: 12) {
                            ForEach(availableColors, id: \.self) { colorName in
                                Circle()
                                    .fill(colorFromHex(colorName))
                                    .frame(width: 28, height: 28)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.primary, lineWidth: avatarColorHex == colorName ? 2.5 : 0)
                                    )
                                    .onTapGesture {
                                        avatarColorHex = colorName
                                        AuthSessionManager.shared.saveCurrentProfile(
                                            name: fullName,
                                            handle: userHandle,
                                            avatarColor: colorName,
                                            avatarData: customAvatarData
                                        )
                                    }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }

                LabeledContent("Ονοματεπώνυμο") {
                    TextField("Ονοματεπώνυμο", text: $fullName)
                        .textFieldStyle(.roundedBorder)
                }

                LabeledContent("Handle (@username)") {
                    TextField("Handle (@username)", text: $userHandle)
                        .textFieldStyle(.roundedBorder)
                }

                Button {
                    AuthSessionManager.shared.saveCurrentProfile(
                        name: fullName,
                        handle: userHandle,
                        avatarColor: avatarColorHex,
                        avatarData: customAvatarData
                    )
                    showSaveSuccessAlert = true
                } label: {
                    HStack {
                        Spacer()
                        Text("Αποθήκευση Στοιχείων")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.accentColor)
                        Spacer()
                    }
                }
                .padding(.vertical, 4)
            }

            // Section 2: Connected Accounts (Συνδεδεμένοι Λογαριασμοί)
            Section(header: Text("Συνδεδεμένοι Λογαριασμοί")) {
                if authManager.primaryProvider == .google {
                    // --- CASE: Signed in with Google (Primary Identity) ---
                    HStack(spacing: 14) {
                        GoogleLogoView(size: 24)
                            .frame(width: 24)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text("Google (Gmail)")
                                    .font(.headline)
                                Text("Κύριος Λογαριασμός")
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.blue.opacity(0.15))
                                    .foregroundColor(.blue)
                                    .clipShape(Capsule())
                            }
                            Text(googleAuth.userEmail ?? "")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Button("Αποσύνδεση", role: .destructive) {
                            authManager.signOutPrimary()
                        }
                        .font(.caption)
                    }
                    .padding(.vertical, 4)

                    // Note: Apple ID / iCloud is COMPLETELY HIDDEN when user signs in with Google,
                    // as it does not serve cloud sync in Google workspace.

                } else {
                    // --- CASE: Signed in with Apple ID / iCloud (Primary Identity) ---
                    // 1. Apple ID / iCloud Primary Row
                    appleIdRow

                    // 2. Google Drive (Cloud Sync) - STRICTLY for cloud sync!
                    googleDriveSyncRow
                }

                // 3. GitHub Accounts
                if gitHubService.isAuthenticated {
                    ForEach(gitHubService.accounts) { account in
                        let isActive = (account.id == (gitHubService.activeAccountId ?? "").lowercased())
                        gitHubAccountRow(account: account, isActive: isActive)
                    }

                    HStack {
                        Button {
                            if GitHubOAuthService.shared.isConfigured {
                                GitHubOAuthService.shared.startOAuthFlow(context: modelContext)
                            } else {
                                webLoginUrl = GitHubWebLoginSheet.defaultLoginUrl
                                showWebLoginSheet = true
                            }
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundColor(.blue)
                                    .font(.headline)
                                Text("Προσθήκη Λογαριασμού GitHub")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundColor(.blue)
                            }
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Menu {
                            Button {
                                showTokenLoginSheet = true
                            } label: {
                                Label("Σύνδεση με Token (PAT)", systemImage: "key.fill")
                            }
                            Button {
                                showAddByUsernameAlert = true
                            } label: {
                                Label("Προσθήκη με Username", systemImage: "person.crop.circle")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.title3)
                                .foregroundColor(.secondary)
                                .padding(4)
                        }
                        .buttonStyle(.borderless)
                        .menuIndicator(.hidden)
                    }
                    .padding(.vertical, 4)
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        Button {
                            if GitHubOAuthService.shared.isConfigured {
                                GitHubOAuthService.shared.startOAuthFlow(context: modelContext)
                            } else {
                                webLoginUrl = GitHubWebLoginSheet.defaultLoginUrl
                                showWebLoginSheet = true
                            }
                        } label: {
                            HStack(spacing: 14) {
                                GitHubLogoView(size: 24)
                                    .frame(width: 24)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("GitHub")
                                        .font(.headline)
                                        .foregroundColor(.primary)
                                    Text("Μη συνδεδεμένος - Πατήστε για σύνδεση")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                Text("Σύνδεση")
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.blue)

                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)

                        Menu {
                            Button {
                                showTokenLoginSheet = true
                            } label: {
                                Label("Σύνδεση με Personal Access Token (PAT)", systemImage: "key.fill")
                            }
                            Button {
                                showAddByUsernameAlert = true
                            } label: {
                                Label("Προσθήκη με GitHub Username", systemImage: "person.crop.circle")
                            }
                        } label: {
                            Text("Εναλλακτικοί τρόποι σύνδεσης (Token / Username)...")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                        .padding(.leading, 38)
                    }
                }
            }

            // Section: App Information
            Section(header: Text("Πληροφορίες Εφαρμογής")) {
                HStack {
                    Label("Έκδοση ProgList", systemImage: "info.circle")
                        .foregroundColor(.primary)
                    Spacer()
                    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
                    let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
                    Text("v\(version) (Build \(build))")
                        .foregroundColor(.secondary)
                        .font(.subheadline)
                }
            }

            // Section 3: Account Actions (Sign Out & Delete Account)
            Section {
                Button(role: .destructive) {
                    showSignOutConfirmation = true
                } label: {
                    HStack {
                        Spacer()
                        Label("Αποσύνδεση από το ProgList", systemImage: "rectangle.portrait.and.arrow.right")
                            .font(.body)
                            .fontWeight(.medium)
                            .foregroundColor(.orange)
                        Spacer()
                    }
                }

                Button(role: .destructive) {
                    showDeleteAccountConfirmation = true
                } label: {
                    HStack {
                        Spacer()
                        Label("Διαγραφή Λογαριασμού", systemImage: "trash.fill")
                            .font(.body)
                            .fontWeight(.semibold)
                            .foregroundColor(.red)
                        Spacer()
                    }
                }
            } footer: {
                Text("Η διαγραφή λογαριασμού εξαλείφει οριστικά όλες τις εργασίες, τα projects, τις συνδέσεις και τα δεδομένα συγχρονισμού από τη συσκευή και το cloud.")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Λογαριασμός")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        #endif
        .overlay {
            if isDeletingAccount {
                ZStack {
                    Color.black.opacity(0.4)
                        .ignoresSafeArea()

                    VStack(spacing: 14) {
                        ProgressView()
                            .scaleEffect(1.2)
                        Text("Οριστική διαγραφή λογαριασμού & δεδομένων...")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)
                    }
                    .padding(24)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                    .shadow(radius: 12)
                }
            }
        }
        .alert(
            "Οριστική Διαγραφή Λογαριασμού;",
            isPresented: $showDeleteAccountConfirmation
        ) {
            Button("Διαγραφή Λογαριασμού & Δεδομένων", role: .destructive) {
                Task {
                    isDeletingAccount = true
                    await AppResetService.shared.resetAllDataAndAccounts(context: modelContext)
                    isDeletingAccount = false
                }
            }
            Button("Ακύρωση", role: .cancel) {}
        } message: {
            Text("Είστε βέβαιοι ότι θέλετε να διαγράψετε οριστικά τον λογαριασμό σας;\n\nΌλες οι εργασίες, τα projects, τα διαπιστευτήρια και τα δεδομένα cloud (Firebase, GitHub Gist) θα διαγραφούν πλήρως και αμετάκλητα. Η εφαρμογή θα επανέλθει στην αρχική κατάσταση.")
        }
        .alert(
            "Αποσύνδεση από το ProgList",
            isPresented: $showSignOutConfirmation
        ) {
            Button("Αποσύνδεση", role: .destructive) {
                AuthSessionManager.shared.signOutPrimary()
                gitHubService.logout(context: modelContext)
            }
            Button("Ακύρωση", role: .cancel) {}
        } message: {
            Text("Θα αποσυνδεθείτε από την εφαρμογή και θα επιστρέψετε στην αρχική οθόνη εισόδου.")
        }
        .alert(
            "Αποσύνδεση Λογαριασμού GitHub",
            isPresented: $showDisconnectAccountAlert
        ) {
            Button("Αποσύνδεση", role: .destructive) {
                if let account = accountToDisconnect {
                    Task {
                        await gitHubService.removeAccount(id: account.id, context: modelContext)
                    }
                }
            }
            Button("Ακύρωση", role: .cancel) {}
        } message: {
            Text("Είστε βέβαιοι ότι θέλετε να αποσυνδέσετε τον λογαριασμό @\(accountToDisconnect?.username ?? "") από το ProgList;")
        }
        .sheet(isPresented: $showPhotoDialog) {
            photoOptionsSheet
        }
        .photosPicker(isPresented: $showPhotosPicker, selection: $selectedPhotoItem, matching: .images)
        .onChange(of: selectedPhotoItem) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                    await MainActor.run {
                        customAvatarData = data
                        AuthSessionManager.shared.saveCurrentProfile(
                            name: fullName,
                            handle: userHandle,
                            avatarColor: avatarColorHex,
                            avatarData: data
                        )
                    }
                }
            }
        }
        .sheet(isPresented: $showCamera) {
            CameraPickerView { capturedData in
                customAvatarData = capturedData
                AuthSessionManager.shared.saveCurrentProfile(
                    name: fullName,
                    handle: userHandle,
                    avatarColor: avatarColorHex,
                    avatarData: capturedData
                )
            }
        }
        .sheet(isPresented: $showNativeAppleSignInSheet) {
            NativeAppleSignInSheet()
        }
        .sheet(isPresented: $showICloudSheet) {
            ICloudLoginSheet()
        }
        .sheet(isPresented: $showGoogleLoginSheet) {
            GoogleLoginSheet(isPrimaryLogin: false)
        }
        .sheet(isPresented: $showWebLoginSheet) {
            GitHubWebLoginSheet(url: webLoginUrl)
        }
        .sheet(isPresented: $showTokenLoginSheet) {
            GitHubTokenLoginSheet()
        }
        .alert("Προσθήκη Λογαριασμού GitHub", isPresented: $showAddByUsernameAlert) {
            TextField("username ή organization", text: $newUsernameInput)
            Button("Προσθήκη") {
                let clean = newUsernameInput.trimmingCharacters(in: .whitespacesAndNewlines)
                if !clean.isEmpty {
                    Task {
                        _ = await gitHubService.addAccountByUsername(clean, context: modelContext, existingProjects: savedRepos)
                        newUsernameInput = ""
                    }
                }
            }
            Button("Ακύρωση", role: .cancel) {
                newUsernameInput = ""
            }
        } message: {
            Text("Εισάγετε το username του λογαριασμού GitHub που θέλετε να προσθέσετε.")
        }
        .alert("Σύνδεση με Personal Access Token (PAT)", isPresented: $showAddByTokenAlert) {
            SecureField("ghp_...", text: $newTokenInput)
            Button("Σύνδεση") {
                let clean = newTokenInput.trimmingCharacters(in: .whitespacesAndNewlines)
                if !clean.isEmpty {
                    Task {
                        let ok = await gitHubService.login(token: clean)
                        if ok {
                            await gitHubService.fetchUserRepositories()
                            await MainActor.run {
                                gitHubService.syncReposToSwiftData(context: modelContext, existingProjects: savedRepos)
                                ProjectRepo.cleanupDuplicates(in: modelContext, projects: savedRepos)
                                NotificationCenter.default.post(name: Notification.Name("GitHubAccountsChanged"), object: nil)
                                NotificationCenter.default.post(name: Notification.Name("GitHubReposUpdated"), object: nil)
                            }
                            await SyncCoordinatorService.shared.syncAll(context: modelContext)
                        }
                        newTokenInput = ""
                    }
                }
            }
            Button("Ακύρωση", role: .cancel) {
                newTokenInput = ""
            }
        } message: {
            Text("Εισάγετε ένα έγκυρο Personal Access Token με δικαιώματα repo και user.")
        }
        .alert("Τα στοιχεία ενημερώθηκαν!", isPresented: $showSaveSuccessAlert) {
            Button("OK", role: .cancel) {}
        }
    }

    // MARK: - Photo Options Sheet
    private var photoOptionsSheet: some View {
        VStack(spacing: 16) {
            Text("Αλλαγή Εικόνας Προφίλ")
                .font(.headline)
                .foregroundColor(.secondary)
                .padding(.top, 16)

            VStack(spacing: 10) {
                Button {
                    showPhotoDialog = false
                    showPhotosPicker = true
                } label: {
                    HStack {
                        Image(systemName: "photo.on.rectangle.angled")
                            .foregroundColor(.blue)
                            .font(.title3)
                        Text("Επιλογή από Συλλογή")
                            .foregroundColor(.primary)
                        Spacer()
                    }
                    .padding(14)
                    .background(Color.secondary.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)

                #if os(iOS)
                Button {
                    showPhotoDialog = false
                    showCamera = true
                } label: {
                    HStack {
                        Image(systemName: "camera.fill")
                            .foregroundColor(.blue)
                            .font(.title3)
                        Text("Λήψη από Κάμερα")
                            .foregroundColor(.primary)
                        Spacer()
                    }
                    .padding(14)
                    .background(Color.secondary.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                #endif

                if !customAvatarData.isEmpty {
                    Button {
                        showPhotoDialog = false
                        customAvatarData = Data()
                        selectedPhotoItem = nil
                    } label: {
                        HStack {
                            Image(systemName: "trash.fill")
                                .foregroundColor(.red)
                                .font(.title3)
                            Text("Επαναφορά Προεπιλεγμένης Εικόνας")
                                .foregroundColor(.red)
                            Spacer()
                        }
                        .padding(14)
                        .background(Color.red.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)

            Spacer(minLength: 0)
        }
        .presentationDetents([.height(!customAvatarData.isEmpty ? 280 : 220)])
        .presentationDragIndicator(.visible)
    }


    // MARK: - GitHub Account Row (iOS-optimized, non-crowded)
    @ViewBuilder
    private func gitHubAccountRow(account: GitHubAccount, isActive: Bool) -> some View {
        HStack(spacing: 12) {
            GitHubAccountAvatarView(account: account, size: 36)
                .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text((account.name?.isEmpty == false ? account.name : nil) ?? account.username)
                        .font(.body)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                        .lineLimit(1)

                    if isActive {
                        Text("Ενεργός")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.15))
                            .foregroundColor(.blue)
                            .clipShape(Capsule())
                    }
                }

                HStack(spacing: 6) {
                    Text("@\(account.username)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)

                    if account.isWebSession || !gitHubService.hasValidPAT(forAccount: account) {
                        Button {
                            if GitHubOAuthService.shared.isConfigured {
                                GitHubOAuthService.shared.startOAuthFlow(context: modelContext)
                            } else {
                                showTokenLoginSheet = true
                            }
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: "bolt.shield.fill")
                                Text("Ενεργοποίηση")
                            }
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .foregroundColor(.orange)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.12))
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Spacer(minLength: 8)

            Menu {
                if !isActive {
                    Button {
                        Task {
                            await gitHubService.switchAccount(to: account.id)
                        }
                    } label: {
                        Label("Ορισμός ως Ενεργός", systemImage: "checkmark.circle")
                    }
                }

                if account.isWebSession || !gitHubService.hasValidPAT(forAccount: account) {
                    Button {
                        if GitHubOAuthService.shared.isConfigured {
                            GitHubOAuthService.shared.startOAuthFlow(context: modelContext)
                        } else {
                            webLoginUrl = GitHubWebLoginSheet.tokenActivationUrl
                            showWebLoginSheet = true
                        }
                    } label: {
                        Label("Ενεργοποίηση Issues & Sync", systemImage: "bolt.shield.fill")
                    }
                }

                Divider()

                Button(role: .destructive) {
                    accountToDisconnect = account
                    showDisconnectAccountAlert = true
                } label: {
                    Label("Αποσύνδεση Λογαριασμού", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.secondary)
                    .frame(width: 30, height: 30)
                    .background(Color.secondary.opacity(0.12))
                    .clipShape(Circle())
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            if !isActive {
                Task {
                    await gitHubService.switchAccount(to: account.id)
                }
            }
        }
        .contextMenu {
            if !isActive {
                Button {
                    Task {
                        await gitHubService.switchAccount(to: account.id)
                    }
                } label: {
                    Label("Ορισμός ως Ενεργός", systemImage: "checkmark.circle")
                }
            }

            if account.isWebSession || !gitHubService.hasValidPAT(forAccount: account) {
                Button {
                    if GitHubOAuthService.shared.isConfigured {
                        GitHubOAuthService.shared.startOAuthFlow(context: modelContext)
                    } else {
                        showTokenLoginSheet = true
                    }
                } label: {
                    Label("Ενεργοποίηση Issues & Sync", systemImage: "bolt.shield.fill")
                }
            }

            Divider()

            Button(role: .destructive) {
                accountToDisconnect = account
                showDisconnectAccountAlert = true
            } label: {
                Label("Αποσύνδεση Λογαριασμού", systemImage: "trash")
            }
        }
        #if os(iOS)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                accountToDisconnect = account
                showDisconnectAccountAlert = true
            } label: {
                Label("Αποσύνδεση", systemImage: "trash")
            }
        }
        #endif
    }

    @ViewBuilder
    private var appleIdRow: some View {
        HStack(spacing: 14) {
            Image(systemName: "apple.logo")
                .font(.title2)
                .foregroundColor(.primary)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("Apple ID / iCloud")
                        .font(.headline)
                    Text("Κύριος Λογαριασμός")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.15))
                        .foregroundColor(.green)
                        .clipShape(Capsule())
                }
                let appleEmail = UserDefaults.standard.string(forKey: "proglist_apple_user_email_v1") ?? iCloudAuth.userEmail ?? ""
                Text(appleEmail.isEmpty ? "Ενεργό (iCloud Sync)" : appleEmail)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button("Αποσύνδεση", role: .destructive) {
                authManager.signOutPrimary()
            }
            .font(.caption)
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var googleDriveSyncRow: some View {
        HStack(spacing: 14) {
            GoogleLogoView(size: 24)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("Google Drive (Cloud Sync)")
                        .font(.headline)
                    if googleAuth.isAuthenticated {
                        Text("Συνδεδεμένο")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.15))
                            .foregroundColor(.green)
                            .clipShape(Capsule())
                    }
                }
                if googleAuth.isAuthenticated {
                    Text(googleAuth.userEmail ?? "")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    Text("Σύνδεση Gmail για backup στο Google Drive")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            if googleAuth.isAuthenticated {
                Button("Αποσύνδεση", role: .destructive) {
                    googleAuth.signOut()
                }
                .font(.caption)
            } else if oauthService.isAuthenticating {
                ProgressView()
                    .controlSize(.small)
            } else {
                Button {
                    if oauthService.isConfigured {
                        oauthService.startOAuthFlow(context: modelContext, isPrimaryLogin: false)
                    } else {
                        showGoogleLoginSheet = true
                    }
                } label: {
                    Text("Σύνδεση")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.blue)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }

    private func colorFromHex(_ name: String) -> Color {
        switch name {
        case "purple": return .purple
        case "cyan": return .cyan
        case "orange": return .orange
        case "green": return .green
        case "pink": return .pink
        default: return .blue
        }
    }
}

#Preview {
    NavigationStack {
        AccountSettingsView()
    }
}
