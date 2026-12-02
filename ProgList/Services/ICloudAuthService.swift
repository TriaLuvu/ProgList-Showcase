//
//  ICloudAuthService.swift
//  ProgList
//

import Foundation
import CloudKit
import Observation
import SwiftUI
import Security
import AuthenticationServices
import SwiftData
#if os(macOS)
import OpenDirectory
#endif
#if canImport(Contacts)
import Contacts
#endif

@MainActor
@Observable
public final class ICloudAuthService {
    public static let shared = ICloudAuthService()

    public var isAuthenticated: Bool = false
    public var accountStatus: CKAccountStatus = .available
    public var userRecordName: String?
    public var appleUserId: String?
    public var userEmail: String?
    public var isLoading: Bool = false
    public var errorMessage: String?

    private let loggedInKey = "isICloudAuthenticated_v4"
    private let userRecordNameKey = "userRecordName_v4"
    private let appleUserIdKey = "proglist_apple_user_id_v1"
    private let appleUserEmailKey = "proglist_apple_user_email_v1"

    private var isPreview: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

    private init() {
        if UserDefaults.standard.object(forKey: loggedInKey) == nil {
            UserDefaults.standard.set(false, forKey: loggedInKey)
            self.isAuthenticated = false
        } else {
            self.isAuthenticated = UserDefaults.standard.bool(forKey: loggedInKey)
        }
        self.userRecordName = UserDefaults.standard.string(forKey: userRecordNameKey)
        self.appleUserId = UserDefaults.standard.string(forKey: appleUserIdKey)
        self.userEmail = UserDefaults.standard.string(forKey: "userEmail")
    }

    public var hasCloudKitEntitlement: Bool {
        #if os(macOS)
        guard let task = SecTaskCreateFromSelf(nil) else { return false }
        var error: Unmanaged<CFError>?
        if let entitlement = SecTaskCopyValueForEntitlement(task, "com.apple.developer.icloud-container-identifiers" as CFString, &error) {
            if let identifiers = entitlement as? [String], !identifiers.isEmpty {
                return true
            }
        }
        return false
        #elseif os(iOS)
        if let provisionPath = Bundle.main.path(forResource: "embedded", ofType: "mobileprovision"),
           let data = try? Data(contentsOf: URL(fileURLWithPath: provisionPath)),
           let contentString = String(data: data, encoding: .ascii) {
            return contentString.contains("com.apple.developer.icloud-container-identifiers")
        }
        return false
        #else
        return false
        #endif
    }

    public var isCloudKitEntitlementAvailable: Bool {
        hasCloudKitEntitlement && accountStatus == .available
    }

    public var accountStatusDescription: String {
        guard hasCloudKitEntitlement else {
            return "Μη Διαθέσιμος (Τοπική Λειτουργία & Multi-Cloud)"
        }
        switch accountStatus {
        case .available:
            return "Ενεργός (Συγχρονισμός CloudKit)"
        case .noAccount:
            return "Χωρίς Λογαριασμό iCloud"
        case .restricted:
            return "Περιορισμένος Λογαριασμός"
        case .couldNotDetermine:
            return "Μη Διαθέσιμος (Τοπική Λειτουργία & Multi-Cloud)"
        case .temporarilyUnavailable:
            return "Προσωρινά Μη Διαθέσιμος"
        @unknown default:
            return "Άγνωστη Κατάσταση"
        }
    }

    public func checkStatus() async {
        guard !isPreview else {
            self.accountStatus = .available
            return
        }

        // Safety check: Verify CloudKit entitlement exists before invoking CKContainer.default()
        guard hasCloudKitEntitlement else {
            self.accountStatus = .couldNotDetermine
            return
        }

        do {
            let container = CKContainer.default()
            let status = try await container.accountStatus()
            self.accountStatus = status
            
            if status == .available {
                if let recordID = try? await container.userRecordID() {
                    self.userRecordName = recordID.recordName
                    UserDefaults.standard.set(recordID.recordName, forKey: userRecordNameKey)
                }
            }
        } catch {
            print("Notice: CloudKit status check error: \(error.localizedDescription)")
            self.accountStatus = .couldNotDetermine
        }
    }

    // MARK: - Sign in with Apple Protocol & iCloud Handling

    /// Processes the result from Apple's native ASAuthorizationController / SignInWithAppleButton.
    public func handleSignInWithApple(result: Result<ASAuthorization, Error>, context: ModelContext? = nil) async {
        self.isLoading = true
        self.errorMessage = nil

        switch result {
        case .success(let authorization):
            if let appleCredential = authorization.credential as? ASAuthorizationAppleIDCredential {
                let userId = appleCredential.user
                
                // 1. Extract email: from credential directly, or fallback to JWT identityToken decoding, or cached Apple email
                var extractedEmail = appleCredential.email?.trimmingCharacters(in: .whitespacesAndNewlines)
                if extractedEmail == nil || extractedEmail?.isEmpty == true {
                    if let tokenData = appleCredential.identityToken,
                       let jwtEmail = decodeEmailFromAppleJWT(tokenData) {
                        extractedEmail = jwtEmail
                    }
                }
                if extractedEmail == nil || extractedEmail?.isEmpty == true {
                    extractedEmail = UserDefaults.standard.string(forKey: appleUserEmailKey)
                }

                // 2. Extract full name from Apple credential if provided
                var extractedFullName: String? = nil
                if let personName = appleCredential.fullName {
                    let formatter = PersonNameComponentsFormatter()
                    let formatted = formatter.string(from: personName).trimmingCharacters(in: .whitespacesAndNewlines)
                    if !formatted.isEmpty {
                        extractedFullName = formatted
                    }
                }

                if let tokenData = appleCredential.identityToken,
                   let tokenStr = String(data: tokenData, encoding: .utf8) {
                    await FirebaseAuthService.shared.signInWithApple(identityToken: tokenStr)
                }

                await applyICloudAccount(
                    email: extractedEmail,
                    fullName: extractedFullName,
                    appleUserId: userId,
                    context: context
                )
            } else {
                self.isLoading = false
                self.errorMessage = "Μη υποστηριζόμενος τύπος διαπιστευτηρίων Apple."
            }

        case .failure(let error):
            self.isLoading = false
            let nsError = error as NSError
            if nsError.domain == ASAuthorizationError.errorDomain && nsError.code == ASAuthorizationError.canceled.rawValue {
                // User intentionally canceled authorization prompt - no error needed
                self.errorMessage = nil
            } else {
                self.errorMessage = error.localizedDescription
            }
        }
    }

    /// Connects to iCloud directly using the user's selected iCloud email and extracts all required account details.
    public func connectWithICloudEmail(
        email: String,
        customName: String? = nil,
        context: ModelContext? = nil
    ) async {
        self.isLoading = true
        self.errorMessage = nil

        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard cleanEmail.contains("@") && cleanEmail.contains(".") else {
            self.isLoading = false
            self.errorMessage = "Παρακαλούμε εισαγάγετε ένα έγκυρο iCloud / Apple ID email."
            return
        }

        await applyICloudAccount(
            email: cleanEmail,
            fullName: customName,
            appleUserId: self.appleUserId ?? UUID().uuidString,
            context: context
        )
    }

    /// Internal logic: applies email, extracts required profile fields (name, handle, email, avatar), saves credentials, and activates sync.
    public func applyICloudAccount(
        email: String?,
        fullName: String?,
        appleUserId: String?,
        avatarData: Data? = nil,
        context: ModelContext? = nil
    ) async {
        let cleanEmail = email?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        
        // 1. Account Details Extraction from email if not already set or provided
        let derived = deriveAccountDetails(from: cleanEmail)

        // Email
        if !cleanEmail.isEmpty {
            UserDefaults.standard.set(cleanEmail, forKey: "userEmail")
            UserDefaults.standard.set(cleanEmail, forKey: appleUserEmailKey)
            self.userEmail = cleanEmail
        }

        // Full Name
        let resolvedName: String
        if let custom = fullName?.trimmingCharacters(in: .whitespacesAndNewlines), !custom.isEmpty {
            resolvedName = custom
        } else {
            let savedICloudName = UserDefaults.standard.string(forKey: "proglist_account_icloud_name_v1")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            resolvedName = savedICloudName.isEmpty ? derived.fullName : savedICloudName
        }
        if !resolvedName.isEmpty {
            UserDefaults.standard.set(resolvedName, forKey: "userFullName")
            UserDefaults.standard.set(resolvedName, forKey: "proglist_account_icloud_name_v1")
        }

        // Handle (@username)
        let savedICloudHandle = UserDefaults.standard.string(forKey: "proglist_account_icloud_handle_v1")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let resolvedHandle = savedICloudHandle.isEmpty ? derived.handle : savedICloudHandle
        if !resolvedHandle.isEmpty {
            UserDefaults.standard.set(resolvedHandle, forKey: "userHandle")
            UserDefaults.standard.set(resolvedHandle, forKey: "proglist_account_icloud_handle_v1")
        }

        // Apple User ID
        if let uid = appleUserId, !uid.isEmpty {
            self.appleUserId = uid
            UserDefaults.standard.set(uid, forKey: appleUserIdKey)
            self.userRecordName = uid
            UserDefaults.standard.set(uid, forKey: userRecordNameKey)
        }

        // Avatar extraction & application
        var resolvedAvatar = avatarData
        if resolvedAvatar == nil || resolvedAvatar?.isEmpty == true {
            resolvedAvatar = fetchICloudProfilePhoto()
        }
        if let data = resolvedAvatar, !data.isEmpty {
            UserDefaults.standard.set(data, forKey: "userAvatarImageData")
            UserDefaults.standard.set(data, forKey: "customAvatarData")
            UserDefaults.standard.set(data, forKey: "proglist_account_icloud_avatar_v1")
        }

        // Activate authentication state
        UserDefaults.standard.set(true, forKey: loggedInKey)
        self.isLoading = false
        self.errorMessage = nil
        withAnimation(.easeInOut(duration: 0.35)) {
            self.isAuthenticated = true
        }

        // Establish iCloud as Primary Identity Provider in AuthSessionManager
        AuthSessionManager.shared.loginWithICloud(
            email: cleanEmail,
            name: resolvedName,
            avatarData: resolvedAvatar,
            context: context
        )

        // Background CloudKit check & multi-cloud sync
        Task {
            await self.checkStatus()
            if let ctx = context {
                await SyncCoordinatorService.shared.syncAll(context: ctx)
            }
        }
    }

    /// Extracts the user's iCloud / Apple ID profile photo from macOS OpenDirectory or Contacts.
    public func fetchICloudProfilePhoto() -> Data? {
        #if os(macOS)
        do {
            let session = ODSession.default()
            let node = try ODNode(session: session, type: ODNodeType(kODNodeTypeLocalNodes))
            let userRecord = try node.record(
                withRecordType: kODRecordTypeUsers,
                name: NSUserName(),
                attributes: [kODAttributeTypeJPEGPhoto]
            )
            if let values = try userRecord.values(forAttribute: kODAttributeTypeJPEGPhoto) as? [Data],
               let photoData = values.first, !photoData.isEmpty {
                return photoData
            }
        } catch {
            print("[ICloudAuth] OpenDirectory photo notice: \(error.localizedDescription)")
        }
        #endif

        #if os(macOS)
        #if canImport(Contacts)
        let status = CNContactStore.authorizationStatus(for: .contacts)
        if status == .authorized {
            let store = CNContactStore()
            let keys = [CNContactImageDataKey as CNKeyDescriptor, CNContactThumbnailImageDataKey as CNKeyDescriptor]
            if let me = try? store.unifiedMeContactWithKeys(toFetch: keys) {
                if let data = me.imageData ?? me.thumbnailImageData, !data.isEmpty {
                    return data
                }
            }
        }
        #endif
        #endif

        if let cached = UserDefaults.standard.data(forKey: "proglist_account_icloud_avatar_v1"), !cached.isEmpty {
            return cached
        }
        if let avatar = UserDefaults.standard.data(forKey: "userAvatarImageData"), !avatar.isEmpty {
            return avatar
        }

        return nil
    }

    /// Discovers device owner information (name, email, photo) from Contacts or device properties
    public func discoverDeviceOwnerInfo() -> (name: String?, email: String?, photo: Data?) {
        #if os(macOS)
        #if canImport(Contacts)
        let status = CNContactStore.authorizationStatus(for: .contacts)
        if status == .authorized {
            let store = CNContactStore()
            let keys = [
                CNContactGivenNameKey as CNKeyDescriptor,
                CNContactFamilyNameKey as CNKeyDescriptor,
                CNContactEmailAddressesKey as CNKeyDescriptor,
                CNContactImageDataKey as CNKeyDescriptor,
                CNContactThumbnailImageDataKey as CNKeyDescriptor
            ]
            if let me = try? store.unifiedMeContactWithKeys(toFetch: keys) {
                let fullName = "\(me.givenName) \(me.familyName)".trimmingCharacters(in: .whitespacesAndNewlines)
                let email = me.emailAddresses.first?.value as String?
                let photo = me.imageData ?? me.thumbnailImageData
                return (fullName.isEmpty ? nil : fullName, email, photo)
            }
        }
        #endif
        #elseif os(iOS)
        let devName = UIDevice.current.name
        if devName.contains("’s") || devName.contains("'s") {
            let parts = devName.components(separatedBy: CharacterSet(charactersIn: "’'"))
            if let first = parts.first?.trimmingCharacters(in: .whitespacesAndNewlines), !first.isEmpty {
                return (first, nil, nil)
            }
        }
        #endif

        return (nil, nil, nil)
    }

    /// Derives default display name and handle from an email address according to standard Apple / iOS conventions.
    public func deriveAccountDetails(from email: String) -> (fullName: String, handle: String) {
        guard let localPart = email.components(separatedBy: "@").first, !localPart.isEmpty else {
            return (fullName: "Χρήστης ProgList", handle: "user")
        }

        // Handle: clean lowercase alphanumeric + underscore
        let cleanHandle = localPart.lowercased()
            .replacingOccurrences(of: ".", with: "_")
            .replacingOccurrences(of: "-", with: "_")
            .filter { $0.isLetter || $0.isNumber || $0 == "_" }

        // If private relay email, default to clean generic placeholder
        if email.contains("privaterelay.appleid.com") {
            return (fullName: "iCloud User", handle: "icloud_user")
        }

        // Full Name: split by separators and capitalize components
        let separators = CharacterSet(charactersIn: "._-")
        let components = localPart.components(separatedBy: separators).filter { !$0.isEmpty }
        let capitalized = components.map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }.joined(separator: " ")
        let cleanName = capitalized.isEmpty ? localPart.capitalized : capitalized

        return (fullName: cleanName, handle: cleanHandle.isEmpty ? "user" : cleanHandle)
    }

    /// Decodes the payload of an Apple Identity Token (JWT) to extract the email claim.
    private func decodeEmailFromAppleJWT(_ tokenData: Data) -> String? {
        guard let tokenString = String(data: tokenData, encoding: .utf8) else { return nil }
        let parts = tokenString.components(separatedBy: ".")
        guard parts.count >= 2 else { return nil }

        var base64 = parts[1]
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = base64.count % 4
        if remainder > 0 {
            base64 += String(repeating: "=", count: 4 - remainder)
        }

        guard let payloadData = Data(base64Encoded: base64),
              let json = try? JSONSerialization.jsonObject(with: payloadData) as? [String: Any],
              let email = json["email"] as? String else {
            return nil
        }
        return email
    }

    public func login() async {
        self.isLoading = true
        self.errorMessage = nil

        await checkStatus()

        switch accountStatus {
        case .available:
            UserDefaults.standard.set(true, forKey: loggedInKey)
            self.isLoading = false
            withAnimation(.easeInOut(duration: 0.35)) {
                self.isAuthenticated = true
            }
        case .noAccount:
            self.isLoading = false
            self.errorMessage = "Δεν εντοπίστηκε ενεργός λογαριασμός Apple ID / iCloud στη συσκευή. Παρακαλούμε συνδεθείτε από τις Ρυθμίσεις Συστήματος."
        case .restricted:
            self.isLoading = false
            self.errorMessage = "Η πρόσβαση στο iCloud είναι περιορισμένη από τις ρυθμίσεις γονικού ελέγχου ή διαχειριστή."
        case .couldNotDetermine, .temporarilyUnavailable:
            UserDefaults.standard.set(true, forKey: loggedInKey)
            self.isLoading = false
            withAnimation(.easeInOut(duration: 0.35)) {
                self.isAuthenticated = true
            }
        @unknown default:
            UserDefaults.standard.set(true, forKey: loggedInKey)
            self.isLoading = false
            withAnimation(.easeInOut(duration: 0.35)) {
                self.isAuthenticated = true
            }
        }
    }

    public func requestICloudLogin() async {
        await login()
    }

    public func confirmLogin() {
        UserDefaults.standard.set(true, forKey: loggedInKey)
        withAnimation(.easeInOut(duration: 0.35)) {
            self.isAuthenticated = true
        }
    }

    public func logout(clearPrimary: Bool = true) {
        UserDefaults.standard.set(false, forKey: loggedInKey)
        UserDefaults.standard.removeObject(forKey: userRecordNameKey)
        UserDefaults.standard.removeObject(forKey: appleUserIdKey)
        UserDefaults.standard.removeObject(forKey: appleUserEmailKey)
        self.userRecordName = nil
        self.appleUserId = nil
        self.userEmail = nil
        withAnimation(.easeInOut(duration: 0.35)) {
            self.isAuthenticated = false
        }
        if clearPrimary && AuthSessionManager.shared.primaryProvider == .icloud {
            AuthSessionManager.shared.primaryProvider = .none
        }
    }
}
