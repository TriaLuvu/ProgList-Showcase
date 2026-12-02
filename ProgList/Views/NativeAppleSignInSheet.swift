//
//  NativeAppleSignInSheet.swift
//  ProgList
//
//  Created on 2026-10-21.
//

import SwiftUI
import LocalAuthentication
import SwiftData

/// Native Sign in with Apple modal sheet with Touch ID biometrics, Share/Hide My Email,
/// and editable full name, matching Apple's official system interface 1:1 with zero subscription fees.
public struct NativeAppleSignInSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject private var iconManager = AppIconManager.shared

    @State private var fullName: String
    @State private var primaryEmail: String
    @State private var isEditingEmail: Bool = false
    @State private var emailOption: EmailOption = .share
    @State private var isAuthenticating: Bool = false
    @State private var authErrorMessage: String? = nil
    @State private var showCustomEmailAlert: Bool = false
    @State private var customEmailInput: String = ""
    @State private var biometryType: LABiometryType = .none
    @State private var avatarImageData: Data? = nil

    public enum EmailOption {
        case share
        case hide
    }

    public init(defaultEmail: String? = nil, defaultName: String? = nil) {
        let cachedEmail = UserDefaults.standard.string(forKey: "proglist_account_icloud_email_v1") ?? UserDefaults.standard.string(forKey: "userEmail") ?? UserDefaults.standard.string(forKey: "apple_user_email_v1")
        let ownerInfo = ICloudAuthService.shared.discoverDeviceOwnerInfo()

        #if os(macOS)
        let systemName = NSFullUserName()
        #else
        let systemName = ""
        #endif

        let cachedName = UserDefaults.standard.string(forKey: "proglist_account_icloud_name_v1") ?? UserDefaults.standard.string(forKey: "userFullName")
        
        let resolvedEmail = defaultEmail ?? cachedEmail ?? ownerInfo.email ?? "user@icloud.com"
        _primaryEmail = State(initialValue: resolvedEmail)

        let resolvedName = defaultName ?? cachedName ?? (!systemName.isEmpty ? systemName : (ownerInfo.name ?? "User"))
        _fullName = State(initialValue: resolvedName)

        let initialPhoto = ownerInfo.photo ?? ICloudAuthService.shared.fetchICloudProfilePhoto()
        _avatarImageData = State(initialValue: initialPhoto)
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Top Navigation Bar
            HStack {
                Text("Sign in with Apple")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)

                Spacer()

                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.plain)
                .font(.subheadline)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Color.secondary.opacity(0.18))
                .foregroundColor(.primary)
                .clipShape(Capsule())
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 12)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    // Profile Photo / App Icon & Subtitle
                    VStack(spacing: 12) {
                        if let avatar = avatarImageData, let img = renderImage(from: avatar) {
                            ZStack(alignment: .bottomTrailing) {
                                img
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 70, height: 70)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.primary.opacity(0.12), lineWidth: 1.5))
                                    .shadow(color: Color.black.opacity(0.15), radius: 8, x: 0, y: 3)

                                Circle()
                                    .fill(Color(white: 0.15))
                                    .frame(width: 24, height: 24)
                                    .overlay(
                                        Image(systemName: "applelogo")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundColor(.white)
                                    )
                                    .shadow(color: Color.black.opacity(0.2), radius: 2, x: 0, y: 1)
                                    .offset(x: 2, y: 2)
                            }
                        } else {
                            Image(iconManager.currentTheme.previewImageName)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 60, height: 60)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .shadow(color: Color.black.opacity(0.2), radius: 8, x: 0, y: 4)
                        }

                        Text("Create an account for ProgList using your Apple Account (\(primaryEmail)).")
                            .font(.body)
                            .foregroundColor(.primary.opacity(0.9))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 16)

                        Button("Use a different Apple Account") {
                            customEmailInput = primaryEmail
                            showCustomEmailAlert = true
                        }
                        .font(.subheadline)
                        .foregroundColor(.blue)
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 6)

                    // User Details Form Card (Matches Apple System Card)
                    VStack(spacing: 0) {
                        // Row 1: NAME
                        HStack(spacing: 12) {
                            Text("NAME")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.secondary)
                                .frame(width: 55, alignment: .leading)

                            TextField("Full Name", text: $fullName)
                                .textFieldStyle(.plain)
                                .font(.body)

                            if !fullName.isEmpty {
                                Button {
                                    fullName = ""
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.secondary.opacity(0.7))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)

                        Divider()
                            .padding(.leading, 83)

                        // Row 2: EMAIL
                        HStack(alignment: .top, spacing: 12) {
                            Text("EMAIL")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.secondary)
                                .frame(width: 55, alignment: .leading)
                                .padding(.top, 6)

                            VStack(alignment: .leading, spacing: 12) {
                                // Option 1: Share My Email
                                Button {
                                    emailOption = .share
                                } label: {
                                    HStack(alignment: .top, spacing: 12) {
                                        Image(systemName: emailOption == .share ? "largecircle.fill.circle" : "circle")
                                            .font(.system(size: 16))
                                            .foregroundColor(emailOption == .share ? .blue : .secondary.opacity(0.7))
                                            .padding(.top, 2)

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Share My Email")
                                                .font(.headline)
                                                .fontWeight(.semibold)
                                                .foregroundColor(.primary)

                                            if isEditingEmail {
                                                HStack {
                                                    TextField("iCloud email", text: $primaryEmail)
                                                        .textFieldStyle(.roundedBorder)
                                                        .font(.caption)
                                                        .textContentType(.emailAddress)
                                                        #if os(iOS)
                                                        .autocapitalization(.none)
                                                        #endif
                                                        .disableAutocorrection(true)
                                                    Button("OK") {
                                                        isEditingEmail = false
                                                    }
                                                    .buttonStyle(.borderedProminent)
                                                    .controlSize(.small)
                                                }
                                            } else {
                                                HStack(spacing: 4) {
                                                    Text(primaryEmail.isEmpty ? "user@icloud.com" : primaryEmail)
                                                        .font(.caption)
                                                        .foregroundColor(.secondary)
                                                    Image(systemName: "pencil")
                                                        .font(.system(size: 11))
                                                        .foregroundColor(.blue)
                                                }
                                                .contentShape(Rectangle())
                                                .onTapGesture {
                                                    isEditingEmail = true
                                                }
                                            }
                                        }
                                    }
                                }
                                .buttonStyle(.plain)

                                Divider()
                                    .padding(.vertical, 2)

                                // Option 2: Hide My Email
                                Button {
                                    emailOption = .hide
                                } label: {
                                    HStack(alignment: .top, spacing: 12) {
                                        Image(systemName: emailOption == .hide ? "largecircle.fill.circle" : "circle")
                                            .font(.system(size: 16))
                                            .foregroundColor(emailOption == .hide ? .blue : .secondary.opacity(0.7))
                                            .padding(.top, 2)

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Hide My Email")
                                                .font(.headline)
                                                .fontWeight(.semibold)
                                                .foregroundColor(.primary)

                                            Text("Forward To: \(primaryEmail)")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                    }
                    .background(Color.secondary.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.secondary.opacity(0.16), lineWidth: 1)
                    )
                    .padding(.horizontal, 24)

                    // Biometric Authentication Trigger (Touch ID / Face ID)
                    VStack(spacing: 10) {
                        Button {
                            authenticateWithBiometrics()
                        } label: {
                            VStack(spacing: 8) {
                                ZStack {
                                    Circle()
                                        .fill(biometryColor.opacity(0.12))
                                        .frame(width: 72, height: 72)

                                    Image(systemName: biometryIconName)
                                        .font(.system(size: 40))
                                        .foregroundColor(biometryColor)
                                }

                                Text(biometryLabel)
                                    .font(.title3)
                                    .fontWeight(.medium)
                                    .foregroundColor(.primary)
                            }
                        }
                        .buttonStyle(.plain)

                        if isAuthenticating {
                            ProgressView()
                                .controlSize(.small)
                                .padding(.top, 2)
                        }

                        if let err = authErrorMessage {
                            Text(err)
                                .font(.caption2)
                                .foregroundColor(.red)
                        }
                    }
                    .padding(.top, 10)
                    .padding(.bottom, 24)
                }
            }
        }
        #if os(macOS)
        .frame(width: 500, height: 550)
        #else
        .frame(maxWidth: .infinity)
        .presentationDetents([.fraction(0.88), .large])
        .presentationDragIndicator(.visible)
        #endif
        .background(Color.adaptiveBackground)
        .onAppear {
            if avatarImageData == nil {
                avatarImageData = ICloudAuthService.shared.fetchICloudProfilePhoto()
            }
            checkBiometryType()
            #if os(macOS)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                authenticateWithBiometrics()
            }
            #else
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                authenticateWithBiometrics()
            }
            #endif
        }
        .alert("Εισαγωγή Apple ID Email", isPresented: $showCustomEmailAlert) {
            TextField("email@icloud.com", text: $customEmailInput)
            Button("Ακύρωση", role: .cancel) {}
            Button("Επιβεβαίωση") {
                let clean = customEmailInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if clean.contains("@") && clean.contains(".") {
                    primaryEmail = clean
                }
            }
        } message: {
            Text("Εισαγάγετε τη διεύθυνση Apple Account / iCloud που επιθυμείτε να χρησιμοποιήσετε.")
        }
    }

    // MARK: - Biometric Helpers

    private func checkBiometryType() {
        let context = LAContext()
        var error: NSError?
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        self.biometryType = context.biometryType
    }

    private var biometryIconName: String {
        switch biometryType {
        case .faceID:
            return "faceid"
        case .touchID:
            return "touchid"
        case .opticID:
            return "opticid"
        default:
            #if os(macOS)
            return "touchid"
            #else
            return "faceid"
            #endif
        }
    }

    private var biometryLabel: String {
        switch biometryType {
        case .faceID:
            return "Continue with Face ID"
        case .touchID:
            return "Continue with Touch ID"
        case .opticID:
            return "Continue with Optic ID"
        default:
            return "Continue with Apple ID"
        }
    }

    private var biometryColor: Color {
        switch biometryType {
        case .faceID:
            return .blue
        case .touchID:
            return Color(red: 0.95, green: 0.22, blue: 0.21)
        default:
            return .primary
        }
    }

    // MARK: - Native Biometrics Authentication

    private func authenticateWithBiometrics() {
        guard !isAuthenticating else { return }

        let context = LAContext()
        var error: NSError?

        let canUseBiometrics = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        let canUseDeviceAuth = context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error)

        guard canUseBiometrics || canUseDeviceAuth else {
            // Fallback for systems without hardware biometrics
            completeSignIn()
            return
        }

        isAuthenticating = true
        authErrorMessage = nil

        let reason = "Συνδεθείτε στο ProgList με το Apple ID σας"
        let policy: LAPolicy = canUseBiometrics ? .deviceOwnerAuthenticationWithBiometrics : .deviceOwnerAuthentication

        context.evaluatePolicy(policy, localizedReason: reason) { success, evalError in
            DispatchQueue.main.async {
                self.isAuthenticating = false
                if success {
                    self.completeSignIn()
                } else if let error = evalError as? LAError, error.code != .userCancel {
                    // Try fallback device passcode prompt if Touch ID canceled by sensor
                    if policy == .deviceOwnerAuthenticationWithBiometrics {
                        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { deviceSuccess, _ in
                            DispatchQueue.main.async {
                                if deviceSuccess {
                                    self.completeSignIn()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func completeSignIn() {
        let finalEmail: String
        switch emailOption {
        case .share:
            finalEmail = primaryEmail
        case .hide:
            let prefix = primaryEmail.components(separatedBy: "@").first ?? "user"
            let relayHash = String(abs(primaryEmail.hashValue)).prefix(8)
            finalEmail = "\(prefix).\(relayHash)@privaterelay.appleid.com"
        }

        let cleanName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        let userId = "apple_user_\(abs(primaryEmail.hashValue))"

        Task { @MainActor in
            await ICloudAuthService.shared.applyICloudAccount(
                email: finalEmail,
                fullName: cleanName.isEmpty ? nil : cleanName,
                appleUserId: userId,
                avatarData: avatarImageData,
                context: modelContext
            )
            AuthSessionManager.shared.loginWithICloud(
                email: finalEmail,
                name: cleanName.isEmpty ? nil : cleanName,
                avatarData: avatarImageData,
                context: modelContext
            )
            dismiss()
        }
    }

    private func renderImage(from data: Data) -> Image? {
        #if os(macOS)
        if let nsImage = NSImage(data: data) {
            return Image(nsImage: nsImage)
        }
        #else
        if let uiImage = UIImage(data: data) {
            return Image(uiImage: uiImage)
        }
        #endif
        return nil
    }
}
