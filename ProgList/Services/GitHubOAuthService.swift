//
//  GitHubOAuthService.swift
//  ProgList
//

import Foundation
import AuthenticationServices
import Observation
import SwiftData

@Observable
public final class GitHubOAuthService: NSObject, ASWebAuthenticationPresentationContextProviding {
    public static let shared = GitHubOAuthService()

    public var isAuthenticating: Bool = false
    public var errorMessage: String?

    // GitHub OAuth App Credentials (Stubbed for public portfolio showcase)
    // Register your own OAuth App at: https://github.com/settings/developers -> OAuth Apps
    public var clientId: String = "YOUR_GITHUB_OAUTH_CLIENT_ID"
    public var clientSecret: String = "YOUR_GITHUB_OAUTH_CLIENT_SECRET"
    public let callbackURLScheme: String = "proglist"

    public var isConfigured: Bool {
        !clientId.isEmpty && !clientSecret.isEmpty
    }

    private var gitHubService = GitHubService.shared
    private var activeAuthSession: ASWebAuthenticationSession?
    private var savedContext: ModelContext?

    private override init() {
        super.init()
    }

    @MainActor
    public func startOAuthFlow(context: ModelContext? = nil) {
        self.savedContext = context
        // Cancel any lingering previous session to prevent locks
        activeAuthSession?.cancel()
        activeAuthSession = nil
        self.isAuthenticating = true
        self.errorMessage = nil

        let scope = "repo,user,gist"
        let authURLString = "https://github.com/login/oauth/authorize?client_id=\(clientId)&scope=\(scope)&redirect_uri=\(callbackURLScheme)://oauth-callback"

        guard let authURL = URL(string: authURLString) else {
            self.isAuthenticating = false
            self.errorMessage = "Μη έγκυρο URL αυθεντικοποίησης."
            return
        }

        #if os(macOS)
        // On macOS, open directly in the user's default browser (Safari, Chrome, etc.)
        // This guarantees an authentic browser tab with existing cookies, 2FA, and password manager.
        NSWorkspace.shared.open(authURL)
        #else
        let session = ASWebAuthenticationSession(
            url: authURL,
            callbackURLScheme: callbackURLScheme
        ) { [weak self] callbackURL, error in
            Task { @MainActor in
                self?.activeAuthSession = nil
                self?.isAuthenticating = false
                if let error = error {
                    if (error as NSError).code != ASWebAuthenticationSessionError.canceledLogin.rawValue {
                        self?.errorMessage = "Αποτυχία σύνδεσης: \(error.localizedDescription)"
                    }
                    return
                }

                if let callbackURL = callbackURL {
                    await self?.handleCallbackURL(callbackURL, context: context)
                }
            }
        }

        session.presentationContextProvider = self
        session.prefersEphemeralWebBrowserSession = false
        self.activeAuthSession = session

        let started = session.start()
        if !started {
            self.isAuthenticating = false
            self.activeAuthSession = nil
            UIApplication.shared.open(authURL)
        }
        #endif
    }

    @MainActor
    public func handleCallbackURL(_ url: URL, context: ModelContext? = nil) async {
        guard url.scheme?.lowercased() == callbackURLScheme.lowercased(),
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let code = components.queryItems?.first(where: { $0.name == "code" })?.value else {
            return
        }
        let targetContext = context ?? self.savedContext
        await exchangeCodeForToken(code: code, context: targetContext)
    }

    @MainActor
    private func exchangeCodeForToken(code: String, context: ModelContext? = nil) async {
        self.isAuthenticating = true
        guard let tokenURL = URL(string: "https://github.com/login/oauth/access_token") else { return }

        var request = URLRequest(url: tokenURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let body: [String: String] = [
            "client_id": clientId,
            "client_secret": clientSecret,
            "code": code
        ]

        guard let jsonData = try? JSONSerialization.data(withJSONObject: body) else { return }
        request.httpBody = jsonData

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                self.isAuthenticating = false
                self.errorMessage = "Αποτυχία ανταλλαγής token."
                return
            }

            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let accessToken = json["access_token"] as? String {
                let success = await gitHubService.login(token: accessToken)
                if success {
                    await gitHubService.fetchAuthenticatedUser()
                    await gitHubService.fetchUserRepositories()
                    if let ctx = context {
                        let existing = (try? ctx.fetch(FetchDescriptor<ProjectRepo>())) ?? []
                        gitHubService.syncReposToSwiftData(context: ctx, existingProjects: existing)
                        ProjectRepo.cleanupDuplicates(in: ctx, projects: existing)
                        await SyncCoordinatorService.shared.syncAll(context: ctx)
                    }
                    ICloudAuthService.shared.confirmLogin()
                    NotificationCenter.default.post(name: Notification.Name("GitHubAccountsChanged"), object: nil)
                    NotificationCenter.default.post(name: Notification.Name("GitHubReposUpdated"), object: nil)
                } else {
                    self.errorMessage = "Αποτυχία ταυτοποίησης χρήστη."
                }
            } else {
                self.errorMessage = "Μη έγκυρη απάντηση token από το GitHub."
            }
        } catch {
            self.errorMessage = error.localizedDescription
        }

        self.isAuthenticating = false
    }

    public func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        #if os(macOS)
        if let window = NSApplication.shared.keyWindow ?? NSApplication.shared.windows.first(where: { $0.isVisible }) ?? NSApplication.shared.windows.first {
            return window
        }
        return NSWindow(contentRect: .zero, styleMask: [], backing: .buffered, defer: false)
        #else
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let targetScene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first

        guard let scene = targetScene else {
            fatalError("No UIWindowScene available for ASWebAuthenticationSession presentation.")
        }

        if let window = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first {
            return window
        }
        return UIWindow(windowScene: scene)
        #endif
    }
}
