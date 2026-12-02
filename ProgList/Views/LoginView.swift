//
//  LoginView.swift
//  ProgList
//

import SwiftUI
import CloudKit
import SwiftData
import AuthenticationServices

public struct LoginView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Bindable private var iCloudAuthService = ICloudAuthService.shared
    @Bindable private var googleAuth = GoogleAuthService.shared
    @Bindable private var googleOAuth = GoogleOAuthService.shared
    @ObservedObject private var appleSignInManager = AppleSignInManager.shared
    @ObservedObject private var iconManager = AppIconManager.shared

    @State private var showGoogleLoginSheet: Bool = false
    @State private var showGitHubLoginSheet: Bool = false
    @State private var showICloudSheet: Bool = false
    @State private var showNativeAppleSignInSheet: Bool = false

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 28) {
                // Header & Branding
                VStack(spacing: 12) {
                    Image(iconManager.currentTheme.previewImageName)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 80, height: 80)
                        .shadow(color: Color.black.opacity(0.18), radius: 12, x: 0, y: 6)
                    
                    Text("ProgList")
                        .font(.largeTitle)
                        .fontWeight(.heavy)
                    
                    Text("Developer Task Manager & Cloud Sync")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }

                // Main Auth Card
                VStack(spacing: 18) {
                    VStack(spacing: 6) {
                        Text("Σύνδεση & Συγχρονισμός")
                            .font(.title3)
                            .fontWeight(.bold)
                        
                        Text("Επιλέξτε τρόπο σύνδεσης για να συγχρονίζονται οι εργασίες σας αυτόματα μεταξύ Mac και iPhone.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    // Error display if needed
                    if let errorMessage = iCloudAuthService.errorMessage ?? googleOAuth.errorMessage {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundColor(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(Color.orange.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    VStack(spacing: 10) {
                        // 1. Google (Gmail) Sign-In Button
                        Button {
                            if googleOAuth.isConfigured {
                                googleOAuth.startOAuthFlow(context: modelContext, isPrimaryLogin: true)
                            } else {
                                showGoogleLoginSheet = true
                            }
                        } label: {
                            HStack(spacing: 12) {
                                GoogleLogoView(size: 20)

                                Text("Σύνδεση μέσω Google (Gmail)")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.primary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(colorScheme == .dark ? Color.white.opacity(0.12) : Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.secondary.opacity(0.25), lineWidth: 1)
                            )
                            .shadow(color: Color.black.opacity(0.06), radius: 4, x: 0, y: 2)
                        }
                        .buttonStyle(.plain)

                        // 2. GitHub Sign-In Button
                        Button {
                            if GitHubOAuthService.shared.isConfigured {
                                GitHubOAuthService.shared.startOAuthFlow(context: modelContext)
                            } else {
                                showGitHubLoginSheet = true
                            }
                        } label: {
                            HStack(spacing: 12) {
                                GitHubLogoView(size: 20, color: .white)

                                Text("Σύνδεση μέσω GitHub")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color(red: 36/255, green: 41/255, blue: 47/255))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .shadow(color: Color.black.opacity(0.15), radius: 5, x: 0, y: 2)
                        }
                        .buttonStyle(.plain)

                        // 3. Apple Sign-In Button (Native System Sheet with Touch ID & Share/Hide My Email)
                        Button {
                            showNativeAppleSignInSheet = true
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "apple.logo")
                                    .font(.title3)

                                Text("Sign in with Apple")
                                    .font(.headline)
                                    .fontWeight(.bold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(colorScheme == .dark ? Color.white : Color.black)
                            .foregroundColor(colorScheme == .dark ? Color.black : Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .shadow(color: (colorScheme == .dark ? Color.white : Color.black).opacity(0.15), radius: 6, x: 0, y: 3)
                        }
                        .buttonStyle(.plain)
                    }

                    // Always allow offline / local login fallback
                    VStack(spacing: 8) {
                        HStack {
                            Rectangle()
                                .fill(Color.secondary.opacity(0.2))
                                .frame(height: 1)
                            Text("ή")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Rectangle()
                                .fill(Color.secondary.opacity(0.2))
                                .frame(height: 1)
                        }
                        .padding(.vertical, 2)

                        Button {
                            AuthSessionManager.shared.loginWithICloud()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "person.crop.circle")
                                    .font(.subheadline)
                                Text("Συνέχεια με Τοπικό Λογαριασμό (Offline)")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                            }
                            .foregroundColor(.blue)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(24)
                .background(Color.adaptiveCardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.adaptiveCardBorder, lineWidth: 1)
                )
                .frame(maxWidth: 440)

                // Info footer
                VStack(spacing: 6) {
                    Label("Ασφαλής & Ιδιωτικός Συγχρονισμός", systemImage: "lock.shield.fill")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                    
                    Text("Τα δεδομένα σας αποθηκεύονται αποκλειστικά στους προσωπικούς σας λογαριασμούς (Google Drive, GitHub Gists, iCloud).")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: 400)
            }
            .padding(24)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            iCloudAuthService.errorMessage = nil
            Task {
                await iCloudAuthService.checkStatus()
            }
        }
        #if os(macOS)
        .background(Color(NSColor.windowBackgroundColor))
        #else
        .background(Color(UIColor.systemBackground))
        #endif
        .sheet(isPresented: $showGoogleLoginSheet) {
            GoogleLoginSheet(isPrimaryLogin: true)
        }
        .onChange(of: googleAuth.isAuthenticated) { _, isAuth in
            if isAuth {
                Task {
                    await SyncCoordinatorService.shared.syncAll(context: modelContext)
                }
            }
        }
        .sheet(isPresented: $showGitHubLoginSheet) {
            GitHubWebLoginSheet()
        }
        .sheet(isPresented: $showICloudSheet) {
            ICloudLoginSheet()
        }
        .sheet(isPresented: $showNativeAppleSignInSheet) {
            NativeAppleSignInSheet()
        }
    }
}

#Preview {
    LoginView()
}
