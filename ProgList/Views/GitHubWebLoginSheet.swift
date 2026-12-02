//
//  GitHubWebLoginSheet.swift
//  ProgList
//

import SwiftUI
import SwiftData
import WebKit

#if os(macOS)
public struct DirectWebLoginView: NSViewRepresentable {
    let url: URL
    let onTokenExtracted: (String) -> Void
    var onUserAuthenticated: ((String, [String]) -> Void)? = nil
    var onStatusChange: ((String) -> Void)? = nil

    public func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let dataStore = WKWebsiteDataStore.default()
        configuration.websiteDataStore = dataStore
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.autoresizingMask = [.width, .height]
        webView.navigationDelegate = context.coordinator
        
        let request = URLRequest(url: self.url)
        webView.load(request)
        return webView
    }

    public func updateNSView(_ nsView: WKWebView, context: Context) {}

    public func makeCoordinator() -> Coordinator {
        Coordinator(onTokenExtracted: onTokenExtracted, onUserAuthenticated: onUserAuthenticated, onStatusChange: onStatusChange)
    }

    public class Coordinator: NSObject, WKNavigationDelegate {
        let onTokenExtracted: (String) -> Void
        let onUserAuthenticated: ((String, [String]) -> Void)?
        let onStatusChange: ((String) -> Void)?
        private var timer: Timer?
        private var isProcessing: Bool = false

        init(
            onTokenExtracted: @escaping (String) -> Void,
            onUserAuthenticated: ((String, [String]) -> Void)? = nil,
            onStatusChange: ((String) -> Void)? = nil
        ) {
            self.onTokenExtracted = onTokenExtracted
            self.onUserAuthenticated = onUserAuthenticated
            self.onStatusChange = onStatusChange
        }

        deinit {
            timer?.invalidate()
        }

        public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            startCheckingUserSession(in: webView)
        }

        private func startCheckingUserSession(in webView: WKWebView) {
            guard !isProcessing else { return }
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self, weak webView] _ in
                guard let self = self, let webView = webView, !self.isProcessing else { return }

                let script = """
                (function() {
                    var pathname = window.location.pathname;

                    // 1. Check if token is rendered anywhere on page (e.g. at /settings/tokens)
                    var tokenEl = document.getElementById('new-token-value') ||
                                  document.querySelector('code.token-value') ||
                                  document.querySelector('clipboard-copy[for="new-token-value"]') ||
                                  document.querySelector('clipboard-copy[value^="ghp_"]') ||
                                  document.querySelector('clipboard-copy[value^="github_pat_"]') ||
                                  document.querySelector('span[id*="token"]');
                    var tokenVal = tokenEl ? (tokenEl.getAttribute('value') || tokenEl.textContent || tokenEl.innerText || '').trim() : '';

                    if (!tokenVal || (!tokenVal.startsWith('ghp_') && !tokenVal.startsWith('github_pat_'))) {
                        var codeElements = document.querySelectorAll('code, span, div, p, clipboard-copy');
                        for (var i = 0; i < codeElements.length; i++) {
                            var elTxt = (codeElements[i].getAttribute('value') || codeElements[i].innerText || codeElements[i].textContent || '').trim();
                            var m = elTxt.match(/\\b(ghp_[A-Za-z0-9]{30,45}|github_pat_[A-Za-z0-9_]{40,90})\\b/);
                            if (m) {
                                tokenVal = m[1];
                                break;
                            }
                        }
                    }

                    if (!tokenVal) {
                        var match = (document.body.innerText || '').match(/\\b(ghp_[A-Za-z0-9]{30,45}|github_pat_[A-Za-z0-9_]{40,90})\\b/);
                        if (match) {
                            tokenVal = match[1];
                        }
                    }

                    if (tokenVal && (tokenVal.startsWith('ghp_') || tokenVal.startsWith('github_pat_'))) {
                        return JSON.stringify({ type: 'token', token: tokenVal });
                    }

                    // 2. Check if we are on /settings/tokens/new
                    if (pathname.indexOf('/settings/tokens/new') !== -1) {
                        // Handle "Note has already been taken" flash error
                        var errorMsg = document.querySelector('.flash-error, .flash-warn, .note-error');
                        if (errorMsg && errorMsg.textContent && errorMsg.textContent.toLowerCase().includes('taken')) {
                            var descInput = document.getElementById('oauth_access_description') || document.querySelector('input[name="oauth_access[description]"]');
                            if (descInput) {
                                descInput.value = 'ProgList ' + Math.floor(Math.random() * 1000000);
                                descInput.dispatchEvent(new Event('input', { bubbles: true }));
                                descInput.dispatchEvent(new Event('change', { bubbles: true }));
                                window._proglist_submitting = false;
                            }
                        }

                        // Ensure checkboxes for repo, user, and gist are checked
                        var checkboxes = document.querySelectorAll('input[type="checkbox"]');
                        checkboxes.forEach(function(cb) {
                            if (cb.value === 'repo' || cb.value === 'user' || cb.value === 'gist') {
                                if (!cb.checked) {
                                    cb.checked = true;
                                    cb.dispatchEvent(new Event('change', { bubbles: true }));
                                }
                            }
                        });

                        // Ensure description is filled
                        var desc = document.getElementById('oauth_access_description') || document.querySelector('input[name="oauth_access[description]"]');
                        if (desc && (!desc.value || desc.value.trim() === '')) {
                            desc.value = 'ProgList ' + Math.floor(Math.random() * 1000000);
                            desc.dispatchEvent(new Event('input', { bubbles: true }));
                            desc.dispatchEvent(new Event('change', { bubbles: true }));
                        }

                        // Highlight and scroll the submit button into view for the user to press
                        var submitBtn = document.querySelector('form[action*="/settings/tokens"] button[type="submit"]') ||
                                        Array.from(document.querySelectorAll('button[type="submit"]')).find(function(b) {
                                            return (b.textContent || '').toLowerCase().includes('generate token');
                                        });

                        if (submitBtn && !window._proglist_button_styled) {
                            window._proglist_button_styled = true;
                            submitBtn.scrollIntoView({ behavior: 'smooth', block: 'center' });
                        }
                        return JSON.stringify({ type: 'on_new_token_page' });
                    }

                    // If we are currently on the tokens page, stay and wait for token generation
                    if (pathname.indexOf('/settings/tokens') !== -1) {
                        return JSON.stringify({ type: 'waiting_for_token' });
                    }

                    // 3. Check if user is logged in
                    var userMeta = document.querySelector('meta[name="user-login"]');
                    var username = userMeta && userMeta.content ? userMeta.content.trim() : '';

                    var isAuthPage = pathname === '/login' ||
                                     pathname.indexOf('/sessions') !== -1 ||
                                     pathname.indexOf('/two-factor') !== -1 ||
                                     pathname.indexOf('/password_reset') !== -1 ||
                                     pathname.indexOf('/settings') !== -1;

                    if (username && !isAuthPage) {
                        if (!window._proglist_scrape_started) {
                            window._proglist_scrape_started = true;
                            window._proglist_repos = [];

                            // Check repositories present in current DOM
                            var domLinks = document.querySelectorAll('a[itemprop*="codeRepository"], a[data-hovercard-type="repository"]');
                            domLinks.forEach(function(a) {
                                var href = (a.getAttribute('href') || '').trim();
                                while (href.charAt(0) === '/') { href = href.substring(1); }
                                while (href.charAt(href.length - 1) === '/') { href = href.substring(0, href.length - 1); }
                                var parts = href.split('/');
                                if (parts.length === 2 && !href.includes('settings') && !href.includes('organizations')) {
                                    if (!window._proglist_repos.includes(href)) window._proglist_repos.push(href);
                                }
                            });

                            // Scrape repositories from user profile asynchronously
                            fetch('https://github.com/' + encodeURIComponent(username) + '?tab=repositories&type=all')
                                .then(function(res) { return res.text(); })
                                .then(function(html) {
                                    var parser = new DOMParser();
                                    var doc = parser.parseFromString(html, 'text/html');
                                    var scraped = doc.querySelectorAll('a[itemprop*="codeRepository"], a[href*="/' + username + '/"]');
                                    scraped.forEach(function(a) {
                                        var href = (a.getAttribute('href') || '').trim();
                                        while (href.charAt(0) === '/') { href = href.substring(1); }
                                        while (href.charAt(href.length - 1) === '/') { href = href.substring(0, href.length - 1); }
                                        var parts = href.split('/');
                                        if (parts.length === 2 && parts[0].toLowerCase() === username.toLowerCase()) {
                                            if (!window._proglist_repos.includes(href)) window._proglist_repos.push(href);
                                        }
                                    });
                                    window._proglist_auth_ready = true;
                                })
                                .catch(function() {
                                    window._proglist_auth_ready = true;
                                });

                            // Safety fallback timer so user is never blocked more than 1.2s
                            setTimeout(function() {
                                window._proglist_auth_ready = true;
                            }, 1200);
                        }

                        if (window._proglist_auth_ready) {
                            return JSON.stringify({
                                type: 'authenticated',
                                username: username,
                                repos: window._proglist_repos || []
                            });
                        }

                        return JSON.stringify({ type: 'authenticating', username: username });
                    }

                    return JSON.stringify({ type: 'login_needed' });
                })();
                """

                webView.evaluateJavaScript(script) { result, _ in
                    guard let jsonStr = result as? String,
                          let data = jsonStr.data(using: .utf8),
                          let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                          let type = dict["type"] as? String else {
                        return
                    }

                    if type == "token", let token = dict["token"] as? String, !token.isEmpty, !self.isProcessing {
                        self.isProcessing = true
                        self.timer?.invalidate()
                        self.timer = nil
                        DispatchQueue.main.async {
                            self.onTokenExtracted(token)
                        }
                    } else if type == "redirecting_to_token" || type == "status_update" {
                        let msg = dict["message"] as? String ?? "Αυτόματη ενεργοποίηση Cloud Sync..."
                        DispatchQueue.main.async {
                            self.onStatusChange?(msg)
                        }
                    } else if type == "authenticated", let username = dict["username"] as? String, !username.isEmpty, !self.isProcessing {
                        self.isProcessing = true
                        self.timer?.invalidate()
                        self.timer = nil
                        let repos = dict["repos"] as? [String] ?? []
                        DispatchQueue.main.async {
                            self.onUserAuthenticated?(username, repos)
                        }
                    }
                }
            }
        }
    }
}
#else
public struct DirectWebLoginView: UIViewRepresentable {
    let url: URL
    let onTokenExtracted: (String) -> Void
    var onUserAuthenticated: ((String, [String]) -> Void)? = nil
    var onStatusChange: ((String) -> Void)? = nil

    public func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let dataStore = WKWebsiteDataStore.default()
        configuration.websiteDataStore = dataStore
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.navigationDelegate = context.coordinator
        
        let request = URLRequest(url: self.url)
        webView.load(request)
        return webView
    }

    public func updateUIView(_ uiView: WKWebView, context: Context) {}

    public func makeCoordinator() -> Coordinator {
        Coordinator(onTokenExtracted: onTokenExtracted, onUserAuthenticated: onUserAuthenticated, onStatusChange: onStatusChange)
    }

    public class Coordinator: NSObject, WKNavigationDelegate {
        let onTokenExtracted: (String) -> Void
        let onUserAuthenticated: ((String, [String]) -> Void)?
        let onStatusChange: ((String) -> Void)?
        private var timer: Timer?
        private var isProcessing: Bool = false

        init(
            onTokenExtracted: @escaping (String) -> Void,
            onUserAuthenticated: ((String, [String]) -> Void)? = nil,
            onStatusChange: ((String) -> Void)? = nil
        ) {
            self.onTokenExtracted = onTokenExtracted
            self.onUserAuthenticated = onUserAuthenticated
            self.onStatusChange = onStatusChange
        }

        deinit {
            timer?.invalidate()
        }

        public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            startCheckingUserSession(in: webView)
        }

        private func startCheckingUserSession(in webView: WKWebView) {
            guard !isProcessing else { return }
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self, weak webView] _ in
                guard let self = self, let webView = webView, !self.isProcessing else { return }

                let script = """
                (function() {
                    var pathname = window.location.pathname;

                    // 1. Check if token is rendered anywhere on page (e.g. at /settings/tokens)
                    var tokenEl = document.getElementById('new-token-value') ||
                                  document.querySelector('code.token-value') ||
                                  document.querySelector('clipboard-copy[for="new-token-value"]') ||
                                  document.querySelector('clipboard-copy[value^="ghp_"]') ||
                                  document.querySelector('clipboard-copy[value^="github_pat_"]') ||
                                  document.querySelector('span[id*="token"]');
                    var tokenVal = tokenEl ? (tokenEl.getAttribute('value') || tokenEl.textContent || tokenEl.innerText || '').trim() : '';

                    if (!tokenVal || (!tokenVal.startsWith('ghp_') && !tokenVal.startsWith('github_pat_'))) {
                        var codeElements = document.querySelectorAll('code, span, div, p, clipboard-copy');
                        for (var i = 0; i < codeElements.length; i++) {
                            var elTxt = (codeElements[i].getAttribute('value') || codeElements[i].innerText || codeElements[i].textContent || '').trim();
                            var m = elTxt.match(/\\b(ghp_[A-Za-z0-9]{30,45}|github_pat_[A-Za-z0-9_]{40,90})\\b/);
                            if (m) {
                                tokenVal = m[1];
                                break;
                            }
                        }
                    }

                    if (!tokenVal) {
                        var match = (document.body.innerText || '').match(/\\b(ghp_[A-Za-z0-9]{30,45}|github_pat_[A-Za-z0-9_]{40,90})\\b/);
                        if (match) {
                            tokenVal = match[1];
                        }
                    }

                    if (tokenVal && (tokenVal.startsWith('ghp_') || tokenVal.startsWith('github_pat_'))) {
                        return JSON.stringify({ type: 'token', token: tokenVal });
                    }

                    // 2. Check if we are on /settings/tokens/new
                    if (pathname.indexOf('/settings/tokens/new') !== -1) {
                        // Handle "Note has already been taken" flash error
                        var errorMsg = document.querySelector('.flash-error, .flash-warn, .note-error');
                        if (errorMsg && errorMsg.textContent && errorMsg.textContent.toLowerCase().includes('taken')) {
                            var descInput = document.getElementById('oauth_access_description') || document.querySelector('input[name="oauth_access[description]"]');
                            if (descInput) {
                                descInput.value = 'ProgList ' + Math.floor(Math.random() * 1000000);
                                descInput.dispatchEvent(new Event('input', { bubbles: true }));
                                descInput.dispatchEvent(new Event('change', { bubbles: true }));
                                window._proglist_submitting = false;
                            }
                        }

                        // Ensure checkboxes for repo, user, and gist are checked
                        var checkboxes = document.querySelectorAll('input[type="checkbox"]');
                        checkboxes.forEach(function(cb) {
                            if (cb.value === 'repo' || cb.value === 'user' || cb.value === 'gist') {
                                if (!cb.checked) {
                                    cb.checked = true;
                                    cb.dispatchEvent(new Event('change', { bubbles: true }));
                                }
                            }
                        });

                        // Ensure description is filled
                        var desc = document.getElementById('oauth_access_description') || document.querySelector('input[name="oauth_access[description]"]');
                        if (desc && (!desc.value || desc.value.trim() === '')) {
                            desc.value = 'ProgList ' + Math.floor(Math.random() * 1000000);
                            desc.dispatchEvent(new Event('input', { bubbles: true }));
                            desc.dispatchEvent(new Event('change', { bubbles: true }));
                        }

                        // Highlight and scroll the submit button into view for the user to press
                        var submitBtn = document.querySelector('form[action*="/settings/tokens"] button[type="submit"]') ||
                                        Array.from(document.querySelectorAll('button[type="submit"]')).find(function(b) {
                                            return (b.textContent || '').toLowerCase().includes('generate token');
                                        });

                        if (submitBtn && !window._proglist_button_styled) {
                            window._proglist_button_styled = true;
                            submitBtn.scrollIntoView({ behavior: 'smooth', block: 'center' });
                        }
                        return JSON.stringify({ type: 'on_new_token_page' });
                    }

                    // If we are currently on the tokens page, stay and wait for token generation
                    if (pathname.indexOf('/settings/tokens') !== -1) {
                        return JSON.stringify({ type: 'waiting_for_token' });
                    }

                    // 3. Check if user is logged in
                    var userMeta = document.querySelector('meta[name="user-login"]');
                    var username = userMeta && userMeta.content ? userMeta.content.trim() : '';

                    var isAuthPage = pathname === '/login' ||
                                     pathname.indexOf('/sessions') !== -1 ||
                                     pathname.indexOf('/two-factor') !== -1 ||
                                     pathname.indexOf('/password_reset') !== -1 ||
                                     pathname.indexOf('/settings') !== -1;

                    if (username && !isAuthPage) {
                        if (!window._proglist_scrape_started) {
                            window._proglist_scrape_started = true;
                            window._proglist_repos = [];

                            // Check repositories present in current DOM
                            var domLinks = document.querySelectorAll('a[itemprop*="codeRepository"], a[data-hovercard-type="repository"]');
                            domLinks.forEach(function(a) {
                                var href = (a.getAttribute('href') || '').trim();
                                while (href.charAt(0) === '/') { href = href.substring(1); }
                                while (href.charAt(href.length - 1) === '/') { href = href.substring(0, href.length - 1); }
                                var parts = href.split('/');
                                if (parts.length === 2 && !href.includes('settings') && !href.includes('organizations')) {
                                    if (!window._proglist_repos.includes(href)) window._proglist_repos.push(href);
                                }
                            });

                            // Scrape repositories from user profile asynchronously
                            fetch('https://github.com/' + encodeURIComponent(username) + '?tab=repositories&type=all')
                                .then(function(res) { return res.text(); })
                                .then(function(html) {
                                    var parser = new DOMParser();
                                    var doc = parser.parseFromString(html, 'text/html');
                                    var scraped = doc.querySelectorAll('a[itemprop*="codeRepository"], a[href*="/' + username + '/"]');
                                    scraped.forEach(function(a) {
                                        var href = (a.getAttribute('href') || '').trim();
                                        while (href.charAt(0) === '/') { href = href.substring(1); }
                                        while (href.charAt(href.length - 1) === '/') { href = href.substring(0, href.length - 1); }
                                        var parts = href.split('/');
                                        if (parts.length === 2 && parts[0].toLowerCase() === username.toLowerCase()) {
                                            if (!window._proglist_repos.includes(href)) window._proglist_repos.push(href);
                                        }
                                    });
                                    window._proglist_auth_ready = true;
                                })
                                .catch(function() {
                                    window._proglist_auth_ready = true;
                                });

                            // Safety fallback timer so user is never blocked more than 1.2s
                            setTimeout(function() {
                                window._proglist_auth_ready = true;
                            }, 1200);
                        }

                        if (window._proglist_auth_ready) {
                            return JSON.stringify({
                                type: 'authenticated',
                                username: username,
                                repos: window._proglist_repos || []
                            });
                        }

                        return JSON.stringify({ type: 'authenticating', username: username });
                    }

                    return JSON.stringify({ type: 'login_needed' });
                })();
                """

                webView.evaluateJavaScript(script) { result, _ in
                    guard let jsonStr = result as? String,
                          let data = jsonStr.data(using: .utf8),
                          let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                          let type = dict["type"] as? String else {
                        return
                    }

                    if type == "token", let token = dict["token"] as? String, !token.isEmpty, !self.isProcessing {
                        self.isProcessing = true
                        self.timer?.invalidate()
                        self.timer = nil
                        DispatchQueue.main.async {
                            self.onTokenExtracted(token)
                        }
                    } else if type == "redirecting_to_token" || type == "status_update" {
                        let msg = dict["message"] as? String ?? "Αυτόματη ενεργοποίηση Cloud Sync..."
                        DispatchQueue.main.async {
                            self.onStatusChange?(msg)
                        }
                    } else if type == "authenticated", let username = dict["username"] as? String, !username.isEmpty, !self.isProcessing {
                        self.isProcessing = true
                        self.timer?.invalidate()
                        self.timer = nil
                        let repos = dict["repos"] as? [String] ?? []
                        DispatchQueue.main.async {
                            self.onUserAuthenticated?(username, repos)
                        }
                    }
                }
            }
        }
    }
}
#endif

public struct GitHubWebLoginSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [ProjectRepo]

    @State private var isConnecting: Bool = false
    @State private var statusMessage: String = "Σύνδεση με το GitHub..."
    private var gitHubService = GitHubService.shared

    public static var defaultLoginUrl: URL {
        tokenActivationUrl
    }

    public static var tokenActivationUrl: URL {
        let suffix = String(Int(Date().timeIntervalSince1970).description.suffix(5))
        let desc = "ProgList \(suffix)"
        let encodedDesc = desc.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "ProgList"
        return URL(string: "https://github.com/settings/tokens/new?scopes=repo,user,gist&description=\(encodedDesc)")!
    }

    public let url: URL

    public init(url: URL = GitHubWebLoginSheet.defaultLoginUrl) {
        self.url = url
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Helpful guidance banner
                HStack(spacing: 12) {
                    Image(systemName: "hand.tap.fill")
                        .font(.title3)
                        .foregroundColor(.blue)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Έγκριση Δικαιωμάτων ProgList")
                            .font(.caption)
                            .fontWeight(.bold)
                        Text("Συνδεθείτε (αν χρειάζεται), ελέγξτε τις άδειες και πατήστε το πράσινο κουμπί «Generate token» στο τέλος.")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }

                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.blue.opacity(0.08))

                Divider()

                ZStack {
                    DirectWebLoginView(
                        url: url,
                        onTokenExtracted: { token in
                            handleTokenExtracted(token: token)
                        },
                        onUserAuthenticated: { username, scrapedRepos in
                            handleUserAuthenticated(username: username, scrapedRepos: scrapedRepos)
                        },
                        onStatusChange: { msg in
                            self.statusMessage = msg
                        }
                    )

                    if isConnecting {
                        VStack(spacing: 16) {
                            ProgressView()
                                .controlSize(.large)
                            Text(statusMessage)
                                .font(.headline)
                            Text("Ανάκτηση repositories & δικαιωμάτων API...")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        #if os(macOS)
                        .background(Color(NSColor.windowBackgroundColor))
                        #else
                        .background(Color(UIColor.systemBackground))
                        #endif
                    }
                }
            }
            .navigationTitle("Σύνδεση & Εξουσιοδότηση GitHub")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Ακύρωση") {
                        dismiss()
                    }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 550, idealWidth: 680, maxWidth: 850, minHeight: 620, idealHeight: 740, maxHeight: 900)
        #endif
    }

    private func handleTokenExtracted(token: String) {
        guard !isConnecting else { return }
        isConnecting = true
        statusMessage = "Αυθεντικοποίηση API..."

        Task {
            let success = await gitHubService.login(token: token)
            if success {
                await MainActor.run {
                    statusMessage = "Συγχρονισμός repositories..."
                }
                await gitHubService.fetchUserRepositories()
                await MainActor.run {
                    gitHubService.syncReposToSwiftData(context: modelContext, existingProjects: projects)
                    ProjectRepo.cleanupDuplicates(in: modelContext, projects: projects)
                }
                await SyncCoordinatorService.shared.syncAll(context: modelContext)
                await MainActor.run {
                    dismiss()
                }
            } else {
                await MainActor.run {
                    isConnecting = false
                }
            }
        }
    }

    private func handleUserAuthenticated(username: String, scrapedRepos: [String]) {
        guard !isConnecting else { return }
        isConnecting = true
        statusMessage = "Σύνδεση..."

        Task {
            await gitHubService.loginWithWebUser(
                username: username,
                scrapedRepos: scrapedRepos,
                context: modelContext,
                existingProjects: projects
            )
            await SyncCoordinatorService.shared.syncAll(context: modelContext)
            await MainActor.run {
                dismiss()
            }
        }
    }
}
