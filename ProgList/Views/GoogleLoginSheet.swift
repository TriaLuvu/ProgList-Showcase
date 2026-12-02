//
//  GoogleLoginSheet.swift
//  ProgList
//

import SwiftUI
import SwiftData
import WebKit

public enum GoogleLoginSheetMode {
    case accountChooser
    case webBrowser
}

#if os(macOS)
public struct GoogleWebLoginView: NSViewRepresentable {
    let url: URL
    let accounts: [DiscoveredAccount]
    @Binding var emailToFill: String?
    let onAccountSelected: (String, String?, String?) -> Void
    var onStatusChange: ((String) -> Void)? = nil

    public func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = WKWebsiteDataStore.default()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.autoresizingMask = [.width, .height]
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Safari/605.1.15"
        webView.navigationDelegate = context.coordinator

        let request = URLRequest(url: self.url)
        webView.load(request)
        return webView
    }

    public func updateNSView(_ nsView: WKWebView, context: Context) {
        if let email = emailToFill, !email.isEmpty {
            let script = "if (window._proglist_fill_email) { window._proglist_fill_email('\(email)', true); }"
            nsView.evaluateJavaScript(script, completionHandler: nil)
            DispatchQueue.main.async {
                emailToFill = nil
            }
        }
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(accounts: accounts, onAccountSelected: onAccountSelected, onStatusChange: onStatusChange)
    }

    public class Coordinator: NSObject, WKNavigationDelegate {
        let accounts: [DiscoveredAccount]
        let onAccountSelected: (String, String?, String?) -> Void
        let onStatusChange: ((String) -> Void)?
        private var timer: Timer?
        private var isProcessing: Bool = false

        init(
            accounts: [DiscoveredAccount],
            onAccountSelected: @escaping (String, String?, String?) -> Void,
            onStatusChange: ((String) -> Void)? = nil
        ) {
            self.accounts = accounts
            self.onAccountSelected = onAccountSelected
            self.onStatusChange = onStatusChange
        }

        deinit {
            timer?.invalidate()
        }

        public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            startAccountDetection(in: webView)
        }

        public func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            startAccountDetection(in: webView)
        }

        private func startAccountDetection(in webView: WKWebView) {
            guard !isProcessing else { return }
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self, weak webView] _ in
                guard let self = self, let webView = webView, !self.isProcessing else { return }

                let accountsJson = self.accountsJsonString()
                let script = """
                window._proglist_accounts = \(accountsJson);
                \(GoogleWebLoginScript.detectionScript)
                """

                webView.evaluateJavaScript(script) { result, _ in
                    guard let jsonStr = result as? String,
                          let data = jsonStr.data(using: .utf8),
                          let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                          let isAuth = dict["isAuthenticated"] as? Bool, isAuth,
                          let email = dict["email"] as? String, !email.isEmpty,
                          !self.isProcessing else {
                        return
                    }

                    self.isProcessing = true
                    self.timer?.invalidate()
                    self.timer = nil

                    let name = dict["name"] as? String
                    let avatar = dict["avatar"] as? String

                    DispatchQueue.main.async {
                        self.onAccountSelected(email, name, avatar)
                    }
                }
            }
        }

        private func accountsJsonString() -> String {
            let list: [[String: String]] = accounts.map { [
                "email": $0.email,
                "name": $0.name,
                "source": $0.source
            ]}
            if let data = try? JSONSerialization.data(withJSONObject: list),
               let str = String(data: data, encoding: .utf8) {
                return str
            }
            return "[]"
        }
    }
}
#else
public struct GoogleWebLoginView: UIViewRepresentable {
    let url: URL
    let accounts: [DiscoveredAccount]
    @Binding var emailToFill: String?
    let onAccountSelected: (String, String?, String?) -> Void
    var onStatusChange: ((String) -> Void)? = nil

    public func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = WKWebsiteDataStore.default()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1"
        webView.navigationDelegate = context.coordinator

        let request = URLRequest(url: self.url)
        webView.load(request)
        return webView
    }

    public func updateUIView(_ uiView: WKWebView, context: Context) {
        if let email = emailToFill, !email.isEmpty {
            let script = "if (window._proglist_fill_email) { window._proglist_fill_email('\(email)', true); }"
            uiView.evaluateJavaScript(script, completionHandler: nil)
            DispatchQueue.main.async {
                emailToFill = nil
            }
        }
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(accounts: accounts, onAccountSelected: onAccountSelected, onStatusChange: onStatusChange)
    }

    public class Coordinator: NSObject, WKNavigationDelegate {
        let accounts: [DiscoveredAccount]
        let onAccountSelected: (String, String?, String?) -> Void
        let onStatusChange: ((String) -> Void)?
        private var timer: Timer?
        private var isProcessing: Bool = false

        init(
            accounts: [DiscoveredAccount],
            onAccountSelected: @escaping (String, String?, String?) -> Void,
            onStatusChange: ((String) -> Void)? = nil
        ) {
            self.accounts = accounts
            self.onAccountSelected = onAccountSelected
            self.onStatusChange = onStatusChange
        }

        deinit {
            timer?.invalidate()
        }

        public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            startAccountDetection(in: webView)
        }

        public func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            startAccountDetection(in: webView)
        }

        private func startAccountDetection(in webView: WKWebView) {
            guard !isProcessing else { return }
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self, weak webView] _ in
                guard let self = self, let webView = webView, !self.isProcessing else { return }

                let accountsJson = self.accountsJsonString()
                let script = """
                window._proglist_accounts = \(accountsJson);
                \(GoogleWebLoginScript.detectionScript)
                """

                webView.evaluateJavaScript(script) { result, _ in
                    guard let jsonStr = result as? String,
                          let data = jsonStr.data(using: .utf8),
                          let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                          let isAuth = dict["isAuthenticated"] as? Bool, isAuth,
                          let email = dict["email"] as? String, !email.isEmpty,
                          !self.isProcessing else {
                        return
                    }

                    self.isProcessing = true
                    self.timer?.invalidate()
                    self.timer = nil

                    let name = dict["name"] as? String
                    let avatar = dict["avatar"] as? String

                    DispatchQueue.main.async {
                        self.onAccountSelected(email, name, avatar)
                    }
                }
            }
        }

        private func accountsJsonString() -> String {
            let list: [[String: String]] = accounts.map { [
                "email": $0.email,
                "name": $0.name,
                "source": $0.source
            ]}
            if let data = try? JSONSerialization.data(withJSONObject: list),
               let str = String(data: data, encoding: .utf8) {
                return str
            }
            return "[]"
        }
    }
}
#endif

/// Shared JavaScript extraction and injection script for Google Account detection & autofill
public enum GoogleWebLoginScript {
    public static let detectionScript = """
    (function() {
        var url = window.location.href;
        var host = window.location.hostname;
        var pathname = window.location.pathname;

        function clean(str) {
            if (!str) return '';
            return str.trim().replace(/^[\\s"'\\(\\)]+|[\\s"'\\(\\)]+$/g, '');
        }

        // Global autofill helper callable from native or web page
        window._proglist_fill_email = function(email, autoClickNext) {
            if (autoClickNext === undefined) autoClickNext = true;
            var input = document.querySelector('input[type="email"], #identifierId, input[name="identifier"]');
            if (!input) return false;

            input.focus();
            try {
                var nativeSetter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, "value").set;
                nativeSetter.call(input, email);
            } catch (e) {
                input.value = email;
            }
            input.dispatchEvent(new Event('input', { bubbles: true }));
            input.dispatchEvent(new Event('change', { bubbles: true }));

            if (autoClickNext) {
                setTimeout(function() {
                    var nextBtn = document.querySelector('#identifierNext button, #identifierNext, button[jsname="LgbsSe"]');
                    if (nextBtn) {
                        nextBtn.click();
                    }
                }, 200);
            }
            return true;
        };

        // In-page injection of computer accounts directly into Google's sign-in form
        if (host.indexOf('accounts.google.com') !== -1 && window._proglist_accounts && window._proglist_accounts.length > 0) {
            var identifierInput = document.querySelector('#identifierId, input[name="identifier"], input[type="email"]');
            if (identifierInput && !document.getElementById('proglist-inpage-suggestions')) {
                var formCard = identifierInput.closest('form') || identifierInput.parentElement;
                if (formCard) {
                    var container = document.createElement('div');
                    container.id = 'proglist-inpage-suggestions';
                    container.style.cssText = 'margin: 14px 0 16px 0; padding: 12px 14px; background: rgba(66, 133, 244, 0.08); border: 1px solid rgba(66, 133, 244, 0.28); border-radius: 12px; font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif; text-align: left;';

                    var header = document.createElement('div');
                    header.style.cssText = 'font-size: 12px; font-weight: 600; color: #1a73e8; margin-bottom: 8px; display: flex; align-items: center; gap: 6px;';
                    header.innerHTML = '<span>💻</span> <span>Λογαριασμοί στον υπολογιστή σας:</span>';
                    container.appendChild(header);

                    var list = document.createElement('div');
                    list.style.cssText = 'display: flex; flex-direction: column; gap: 6px;';

                    window._proglist_accounts.forEach(function(acc) {
                        var btn = document.createElement('div');
                        btn.style.cssText = 'padding: 8px 12px; background: rgba(128, 128, 128, 0.1); border: 1px solid rgba(128, 128, 128, 0.2); border-radius: 8px; cursor: pointer; display: flex; align-items: center; justify-content: space-between; transition: all 0.2s;';
                        btn.onmouseover = function() { this.style.borderColor = '#1a73e8'; this.style.background = 'rgba(66, 133, 244, 0.15)'; };
                        btn.onmouseout = function() { this.style.borderColor = 'rgba(128, 128, 128, 0.2)'; this.style.background = 'rgba(128, 128, 128, 0.1)'; };
                        btn.onclick = function(e) {
                            e.preventDefault();
                            window._proglist_fill_email(acc.email, true);
                        };

                        var info = document.createElement('div');
                        info.innerHTML = '<div style="font-size: 13px; font-weight: bold; color: inherit;">' + (acc.name || acc.email) + '</div>' +
                                         '<div style="font-size: 11px; opacity: 0.75;">' + acc.email + '</div>';

                        var action = document.createElement('div');
                        action.style.cssText = 'font-size: 11px; font-weight: 600; color: #1a73e8; padding: 4px 8px; background: rgba(66, 133, 244, 0.12); border-radius: 6px;';
                        action.innerText = 'Σύνδεση →';

                        btn.appendChild(info);
                        btn.appendChild(action);
                        list.appendChild(btn);
                    });

                    container.appendChild(list);

                    var targetParent = identifierInput.parentElement;
                    while (targetParent && targetParent !== formCard && targetParent.parentElement !== formCard) {
                        targetParent = targetParent.parentElement;
                    }
                    if (targetParent && targetParent.parentElement) {
                        targetParent.parentElement.insertBefore(container, targetParent.nextSibling);
                    } else {
                        formCard.insertBefore(container, formCard.firstChild);
                    }
                }
            }
        }

        var extractedEmail = '';
        var extractedName = '';
        var extractedAvatar = '';

        // 1. Google internal state (WIZ_global_data)
        if (window.WIZ_global_data && typeof window.WIZ_global_data.o6ZaF === 'string') {
            var raw = window.WIZ_global_data.o6ZaF.trim();
            if (raw.indexOf('@') !== -1) {
                extractedEmail = raw;
            }
        }

        // 2. Google Account header badge / avatar button (present on all modern Google pages)
        var headerBtn = document.querySelector('header a[href*="SignOutOptions"], a[aria-label*="@"], button[aria-label*="@"], div[aria-label*="@"], [role="button"][aria-label*="@"]');
        if (headerBtn) {
            var label = headerBtn.getAttribute('aria-label') || headerBtn.getAttribute('title') || '';
            var emailMatch = label.match(/([a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,})/);
            if (emailMatch) {
                extractedEmail = emailMatch[1].trim();
                var colonIdx = label.indexOf(':');
                var rawName = colonIdx !== -1 ? label.substring(colonIdx + 1) : label;
                rawName = rawName.split(/[\\n\\r(]/)[0];
                rawName = clean(rawName);
                if (rawName && rawName.length > 1 && rawName.indexOf('@') === -1) {
                    extractedName = rawName;
                }
            }
            var img = headerBtn.querySelector('img');
            if (img && img.src && img.src.indexOf('data:image/svg') === -1) {
                extractedAvatar = img.src;
            }
        }

        // 3. Deep extraction on myaccount.google.com
        if (host.indexOf('myaccount.google.com') !== -1) {
            // Extract Full Name from Name section
            if (!extractedName) {
                var nameAnchors = document.querySelectorAll('a[href*="/name"], a[href*="personal-info/name"]');
                for (var i = 0; i < nameAnchors.length; i++) {
                    var lines = (nameAnchors[i].innerText || '').split('\\n').map(clean).filter(function(s) { return s.length > 0; });
                    for (var j = 0; j < lines.length; j++) {
                        var l = lines[j];
                        var low = l.toLowerCase();
                        if (low !== 'όνομα' && low !== 'name' && low !== 'basic info' && low.indexOf('επεξεργασία') === -1 && l.indexOf('@') === -1 && l.length > 1) {
                            extractedName = l;
                            break;
                        }
                    }
                    if (extractedName) break;
                }
            }

            // Extract Email from Email section
            if (!extractedEmail) {
                var emailAnchors = document.querySelectorAll('a[href*="/email"], a[href*="personal-info/email"]');
                for (var i = 0; i < emailAnchors.length; i++) {
                    var m = (emailAnchors[i].innerText || '').match(/([a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,})/);
                    if (m) {
                        extractedEmail = m[1].trim();
                        break;
                    }
                }
            }

            // Extract Profile Image
            if (!extractedAvatar) {
                var avatarImg = document.querySelector('img[src*="googleusercontent.com"]');
                if (avatarImg && avatarImg.src) {
                    extractedAvatar = avatarImg.src;
                }
            }
        }

        // 4. Click tracker for AccountChooser list items
        if (host.indexOf('accounts.google.com') !== -1) {
            var accountItems = document.querySelectorAll('li, div[role="link"], div[data-email], div[data-identifier]');
            for (var i = 0; i < accountItems.length; i++) {
                var it = accountItems[i];
                if (!it._proglist_bound) {
                    it._proglist_bound = true;
                    it.addEventListener('click', function() {
                        var em = this.getAttribute('data-email') || this.getAttribute('data-identifier');
                        if (!em) {
                            var emMatch = (this.innerText || '').match(/([a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,})/);
                            if (emMatch) em = emMatch[1];
                        }
                        var lines = (this.innerText || '').split('\\n').map(clean).filter(function(s) { return s.length > 0; });
                        var nm = '';
                        for (var k = 0; k < lines.length; k++) {
                            if (lines[k].indexOf('@') === -1 && lines[k].length > 1) {
                                nm = lines[k];
                                break;
                            }
                        }
                        if (em) {
                            window._proglist_clicked_account = { email: em.trim(), name: nm };
                        }
                    });
                }
            }

            var identHeader = document.querySelector('#profileIdentifier, [data-profile-identifier]');
            if (identHeader) {
                var identText = identHeader.innerText || identHeader.getAttribute('data-profile-identifier') || '';
                var m = identText.match(/([a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,})/);
                if (m && !extractedEmail) {
                    extractedEmail = m[1].trim();
                }
            }
        }

        // Fallback to clicked account if available
        if (!extractedEmail && window._proglist_clicked_account) {
            extractedEmail = window._proglist_clicked_account.email;
            if (!extractedName) extractedName = window._proglist_clicked_account.name;
        }

        var isAuthenticated = false;
        if (extractedEmail && extractedEmail.indexOf('@') !== -1 && extractedEmail.indexOf('.') !== -1) {
            if (host.indexOf('myaccount.google.com') !== -1 || pathname.indexOf('/CheckCookie') !== -1) {
                isAuthenticated = true;
            }
            if (extractedName && pathname.indexOf('/signin') === -1 && pathname.indexOf('/identifier') === -1) {
                isAuthenticated = true;
            }
        }

        return JSON.stringify({
            isAuthenticated: isAuthenticated,
            email: extractedEmail,
            name: extractedName,
            avatar: extractedAvatar,
            url: url,
            host: host
        });
    })();
    """
}

public struct GoogleLoginSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Bindable private var googleAuth = GoogleAuthService.shared
    @Bindable private var discoveryService = SystemAccountDiscoveryService.shared
    @Bindable private var oauthService = GoogleOAuthService.shared

    @State private var mode: GoogleLoginSheetMode = .accountChooser
    @State private var webViewId = UUID()
    @State private var currentUrl: URL
    @State private var statusMessage: String = "Σύνδεση με το Google..."
    @State private var emailToFill: String? = nil
    @State private var connectedUser: (name: String, email: String, avatar: String?)? = nil
    @State private var showManualFallback: Bool = false
    @State private var manualEmail: String = ""
    @State private var manualDisplayName: String = ""

    // OAuth 2.0 State
    @State private var showOAuthSetup: Bool = false
    @State private var clientIdInput: String = ""
    @State private var clientSecretInput: String = ""
    @State private var showConsoleInstructions: Bool = false
    @State private var copiedRedirectUri: Bool = false

    public var isPrimaryLogin: Bool

    public static var defaultAccountChooserUrl: URL {
        URL(string: "https://accounts.google.com/AccountChooser?service=accountsettings&continue=https%3A%2F%2Fmyaccount.google.com%2Fpersonal-info&hl=el")!
    }

    public static var selectAccountForceUrl: URL {
        URL(string: "https://accounts.google.com/AccountChooser?prompt=select_account&service=accountsettings&continue=https%3A%2F%2Fmyaccount.google.com%2Fpersonal-info&hl=el")!
    }

    public init(initialUrl: URL = GoogleLoginSheet.defaultAccountChooserUrl, isPrimaryLogin: Bool = false) {
        _currentUrl = State(initialValue: initialUrl)
        self.isPrimaryLogin = isPrimaryLogin
    }

    public var body: some View {
        #if os(macOS)
        content
            .frame(width: 540, height: 680)
            .background(Color.adaptiveBackground)
            .onAppear {
                setupInitialMode()
            }
        #else
        NavigationStack {
            content
                .background(Color.adaptiveBackground)
                .navigationTitle(mode == .accountChooser ? "Επιλογή Λογαριασμού" : "Σύνδεση με Google")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Κλείσιμο") {
                            dismiss()
                        }
                    }

                    if mode == .webBrowser && !discoveryService.accounts.isEmpty {
                        ToolbarItem(placement: .primaryAction) {
                            Button {
                                withAnimation {
                                    mode = .accountChooser
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "person.crop.circle")
                                    Text("Λογαριασμοί")
                                }
                            }
                        }
                    }
                }
                .onAppear {
                    setupInitialMode()
                }
        }
        #endif
    }

    private func setupInitialMode() {
        discoveryService.refresh()
        clientIdInput = oauthService.clientId
        clientSecretInput = oauthService.clientSecret
        if discoveryService.accounts.isEmpty && !oauthService.isConfigured {
            mode = .accountChooser
        } else {
            mode = .accountChooser
        }
    }

    private var content: some View {
        ZStack {
            if mode == .accountChooser && !discoveryService.accounts.isEmpty {
                accountChooserView
                    .transition(.asymmetric(insertion: .opacity, removal: .move(edge: .leading)))
            } else {
                webBrowserView
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .opacity))
            }

            // Success Confirmation Overlay
            if let user = connectedUser {
                VStack(spacing: 18) {
                    ZStack {
                        Circle()
                            .fill(Color.green.opacity(0.15))
                            .frame(width: 80, height: 80)

                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 48))
                            .foregroundColor(.green)
                    }

                    VStack(spacing: 6) {
                        Text("Επιτυχής Σύνδεση!")
                            .font(.title2)
                            .fontWeight(.bold)

                        Text(user.name)
                            .font(.headline)
                            .foregroundColor(.primary)

                        Text(user.email)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    HStack(spacing: 6) {
                        ProgressView()
                            .controlSize(.small)
                        Text("Αυτόματη ρύθμιση προφίλ & συγχρονισμός...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 4)
                }
                .padding(28)
                .background(Color.adaptiveCardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.adaptiveCardBorder, lineWidth: 1.5)
                )
                .shadow(color: Color.black.opacity(0.2), radius: 20, x: 0, y: 8)
                .transition(.scale.combined(with: .opacity))
                .frame(maxWidth: 420)
            }
        }
    }

    // MARK: - 1. Google Account Chooser View (Default)
    private var accountChooserView: some View {
        VStack(spacing: 0) {
            #if os(macOS)
            // macOS Top Bar
            HStack {
                Spacer()
                Button("Κλείσιμο") {
                    dismiss()
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            #endif

            ScrollView {
                VStack(spacing: 20) {
                    // Header with official Google Logo
                    VStack(spacing: 10) {
                        GoogleLogoView(size: 46)

                        Text(isPrimaryLogin ? "Επιλέξτε λογαριασμό" : "Σύνδεση Google Drive")
                            .font(.title2)
                            .fontWeight(.bold)

                        Text(isPrimaryLogin ? "για να συνδεθείτε στο ProgList" : "για συγχρονισμό Google Drive (Cloud Sync)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 12)

                    // Error banner if any
                    if let error = oauthService.errorMessage {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.primary)
                            Spacer()
                            Button {
                                oauthService.errorMessage = nil
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(12)
                        .background(Color.red.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .padding(.horizontal, 24)
                    }

                    // --- SECTION 1: OFFICIAL GOOGLE OAUTH 2.0 (ASWebAuthenticationSession) ---
                    VStack(spacing: 12) {
                        if oauthService.isConfigured && !showOAuthSetup {
                            // Primary OAuth 2.0 Sign-In Button
                            Button {
                                oauthService.startOAuthFlow(context: modelContext, isPrimaryLogin: isPrimaryLogin) { success in
                                    if success {
                                        dismiss()
                                    }
                                }
                            } label: {
                                HStack(spacing: 14) {
                                    GoogleLogoView(size: 26)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(isPrimaryLogin ? "Επίσημη Σύνδεση Google" : "Σύνδεση με Google Drive")
                                            .font(.headline)
                                            .foregroundColor(.primary)

                                        Text("Άνοιγμα accounts.google.com (Safari Session)")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }

                                    Spacer()

                                    if oauthService.isAuthenticating {
                                        ProgressView()
                                            .controlSize(.small)
                                    } else {
                                        Image(systemName: "arrow.up.forward.app.fill")
                                            .font(.system(size: 16))
                                            .foregroundColor(.blue)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)
                                .background(Color.blue.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.blue.opacity(0.25), lineWidth: 1)
                                 )
                            }
                            .buttonStyle(.plain)

                            if isPrimaryLogin || !oauthService.isConfigured {
                                HStack {
                                    Spacer()
                                    Button("Ρυθμίσεις OAuth Client ID") {
                                        withAnimation {
                                            showOAuthSetup = true
                                        }
                                    }
                                    .font(.caption2)
                                    .foregroundColor(.blue)
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 4)
                            }
                        } else {
                            // OAuth 2.0 Setup Card
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Image(systemName: "key.fill")
                                        .foregroundColor(.blue)
                                    Text("Ρύθμιση Google OAuth 2.0")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                    Spacer()
                                    if oauthService.isConfigured {
                                        Button("Απόκρυψη") {
                                            withAnimation {
                                                showOAuthSetup = false
                                            }
                                        }
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .buttonStyle(.plain)
                                    }
                                }

                                Text("Εισάγετε το OAuth Client ID από το Google Cloud Console για να εμφανίζεται η επίσημη σελίδα της Google με τους λογαριασμούς του Safari σας.")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)

                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Client ID:")
                                        .font(.caption2)
                                        .fontWeight(.semibold)

                                    TextField("π.χ. xxxx.apps.googleusercontent.com", text: $clientIdInput)
                                        .textFieldStyle(.roundedBorder)
                                        .font(.system(size: 12, design: .monospaced))
                                }

                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Client Secret (Προαιρετικό):")
                                        .font(.caption2)
                                        .fontWeight(.semibold)

                                    SecureField("Προαιρετικό για native clients", text: $clientSecretInput)
                                        .textFieldStyle(.roundedBorder)
                                        .font(.system(size: 12, design: .monospaced))
                                }

                                // Redirect URI Info
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Authorized Redirect URI:")
                                            .font(.caption2)
                                            .fontWeight(.semibold)
                                        Text(oauthService.effectiveRedirectUri)
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Button {
                                        #if os(macOS)
                                        NSPasteboard.general.clearContents()
                                        NSPasteboard.general.setString(oauthService.effectiveRedirectUri, forType: .string)
                                        #else
                                        UIPasteboard.general.string = oauthService.effectiveRedirectUri
                                        #endif
                                        copiedRedirectUri = true
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                            copiedRedirectUri = false
                                        }
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: copiedRedirectUri ? "checkmark" : "doc.on.doc")
                                            Text(copiedRedirectUri ? "Αντιγράφηκε" : "Αντιγραφή")
                                        }
                                        .font(.caption2)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.secondary.opacity(0.12))
                                        .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(8)
                                .background(Color.adaptiveBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 8))

                                // Save & Launch Button
                                Button {
                                    oauthService.clientId = clientIdInput.trimmingCharacters(in: .whitespacesAndNewlines)
                                    oauthService.clientSecret = clientSecretInput.trimmingCharacters(in: .whitespacesAndNewlines)
                                    showOAuthSetup = false
                                    oauthService.startOAuthFlow(context: modelContext, isPrimaryLogin: isPrimaryLogin) { success in
                                        if success {
                                            dismiss()
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Spacer()
                                        Text("Αποθήκευση & Σύνδεση με Google")
                                            .font(.subheadline)
                                            .fontWeight(.bold)
                                        Spacer()
                                    }
                                    .padding(.vertical, 10)
                                    .background(clientIdInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.gray.opacity(0.3) : Color.blue)
                                    .foregroundColor(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                                .buttonStyle(.plain)
                                .disabled(clientIdInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                                // Instructions Toggle
                                Button {
                                    withAnimation {
                                        showConsoleInstructions.toggle()
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: showConsoleInstructions ? "chevron.down" : "chevron.right")
                                            .font(.caption2)
                                        Text(showConsoleInstructions ? "Απόκρυψη οδηγιών Google Console" : "Οδηγίες δημιουργίας Client ID στο Google Console")
                                            .font(.caption2)
                                    }
                                    .foregroundColor(.blue)
                                }
                                .buttonStyle(.plain)

                                if showConsoleInstructions {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("1. Επισκεφθείτε το [console.cloud.google.com](https://console.cloud.google.com) και δημιουργήστε ένα Project.")
                                        Text("2. Μεταβείτε στο **APIs & Services > Credentials**.")
                                        Text("3. Πατήστε **Create Credentials > OAuth client ID**.")
                                        Text("4. Επιλέξτε Application type: **iOS** (Bundle ID: `com.triantafyllos.ProgList`) ή **Desktop app** (Redirect URI: `proglist:/oauth2redirect`).")
                                        Text("5. Αντιγράψτε το **Client ID** και επικολλήστε το παραπάνω.")
                                    }
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                    .padding(10)
                                    .background(Color.adaptiveBackground)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                            .padding(14)
                            .background(Color.adaptiveCardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.adaptiveCardBorder, lineWidth: 1)
                            )
                        }
                    }
                    .padding(.horizontal, 24)

                    // --- SECTION 2: LOCAL DETECTED ACCOUNTS ---
                    if !discoveryService.accounts.isEmpty {
                        HStack {
                            Rectangle()
                                .fill(Color.secondary.opacity(0.2))
                                .frame(height: 1)
                            Text("ή επιλέξτε λογαριασμό υπολογιστή")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Rectangle()
                                .fill(Color.secondary.opacity(0.2))
                                .frame(height: 1)
                        }
                        .padding(.horizontal, 24)

                        // Connected Accounts Card
                        VStack(spacing: 0) {
                            ForEach(Array(discoveryService.accounts.enumerated()), id: \.element.id) { index, acc in
                                Button {
                                    handleAccountDetected(email: acc.email, name: acc.name, avatar: nil)
                                } label: {
                                    HStack(spacing: 16) {
                                        UserAvatarView(size: 44, fullName: acc.name)

                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(acc.name)
                                                .font(.headline)
                                                .foregroundColor(.primary)

                                            Text(acc.email)
                                                .font(.subheadline)
                                                .foregroundColor(.secondary)
                                        }

                                        Spacer()

                                        Text("Σύνδεση")
                                            .font(.caption)
                                            .fontWeight(.semibold)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(Color.blue.opacity(0.12))
                                            .foregroundColor(.blue)
                                            .clipShape(Capsule())
                                    }
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 14)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Divider()
                                    .padding(.leading, 78)
                            }

                            // Use another account row
                            Button {
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    mode = .webBrowser
                                }
                            } label: {
                                HStack(spacing: 16) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.secondary.opacity(0.12))
                                            .frame(width: 44, height: 44)
                                        Image(systemName: "person.badge.plus")
                                            .font(.system(size: 18))
                                            .foregroundColor(.primary)
                                    }

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("Χρήση άλλου λογαριασμού")
                                            .font(.headline)
                                            .foregroundColor(.primary)

                                        Text("Σύνδεση με διαφορετικό λογαριασμό Google")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding(.horizontal, 18)
                                .padding(.vertical, 14)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .background(Color.adaptiveCardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.adaptiveCardBorder, lineWidth: 1)
                        )
                        .padding(.horizontal, 24)
                    }

                    // Footer note
                    HStack(spacing: 6) {
                        Image(systemName: "lock.shield.fill")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Text("Ασφαλής σύνδεση μέσω Google OAuth 2.0 & Keychain.")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }
            }
        }
    }

    // MARK: - 2. Google Web Browser View (For New Account Entry)
    private var webBrowserView: some View {
        VStack(spacing: 0) {
            // Header Info Banner
            HStack(spacing: 12) {
                #if os(macOS)
                if !discoveryService.accounts.isEmpty {
                    Button {
                        withAnimation {
                            mode = .accountChooser
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Πίσω")
                        }
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.secondary.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                }
                #endif

                GoogleLogoView(size: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Σύνδεση με Google (Gmail)")
                        .font(.subheadline)
                        .fontWeight(.bold)
                    Text("Εισαγάγετε το Gmail σας για σύνδεση")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                Spacer()

                #if os(macOS)
                Button {
                    switchAccount()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.caption2)
                        Text("Ανανέωση")
                            .font(.caption2)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.12))
                    .foregroundColor(.blue)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                Button("Κλείσιμο") {
                    dismiss()
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
                .padding(.leading, 6)
                #endif
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.adaptiveCardBackground)

            Divider()

            // Quick suggestion strip
            if !discoveryService.accounts.isEmpty {
                HStack(spacing: 8) {
                    Text("Προτάσεις:")
                        .font(.caption2)
                        .foregroundColor(.secondary)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(discoveryService.accounts) { acc in
                                Button {
                                    fillEmailIntoBrowser(acc.email)
                                } label: {
                                    HStack(spacing: 4) {
                                        Text(acc.email)
                                            .font(.caption2)
                                        Image(systemName: "arrow.down.right.circle.fill")
                                            .font(.system(size: 10))
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.blue.opacity(0.1))
                                    .foregroundColor(.blue)
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(Color.blue.opacity(0.04))

                Divider()
            }

            // Main Web View
            GoogleWebLoginView(
                url: currentUrl,
                accounts: discoveryService.accounts,
                emailToFill: $emailToFill,
                onAccountSelected: { email, name, avatar in
                    handleAccountDetected(email: email, name: name, avatar: avatar)
                },
                onStatusChange: { msg in
                    self.statusMessage = msg
                }
            )
            .id(webViewId)

            // Bottom Bar: Manual Fallback Toggle
            HStack {
                Button {
                    withAnimation {
                        showManualFallback.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: showManualFallback ? "chevron.down" : "chevron.right")
                            .font(.caption2)
                        Text(showManualFallback ? "Απόκρυψη χειροκίνητης εισαγωγής" : "Χειροκίνητη εισαγωγή (προαιρετικά)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                .buttonStyle(.plain)

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.adaptiveCardBackground)

            // Optional Manual Fallback Form
            if showManualFallback {
                VStack(spacing: 10) {
                    HStack(spacing: 10) {
                        TextField("Gmail (π.χ. user@gmail.com)", text: $manualEmail)
                            .textFieldStyle(.roundedBorder)
                            #if os(iOS)
                            .textInputAutocapitalization(.never)
                            .keyboardType(.emailAddress)
                            #endif

                        TextField("Ονοματεπώνυμο", text: $manualDisplayName)
                            .textFieldStyle(.roundedBorder)

                        Button("Σύνδεση") {
                            let clean = manualEmail.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard clean.contains("@") && clean.contains(".") else { return }
                            handleAccountDetected(
                                email: clean,
                                name: manualDisplayName.isEmpty ? nil : manualDisplayName,
                                avatar: nil
                            )
                        }
                        .disabled(manualEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
                .background(Color.adaptiveCardBackground)
            }
        }
    }

    private func fillEmailIntoBrowser(_ email: String) {
        self.emailToFill = email
    }

    private func switchAccount() {
        currentUrl = GoogleLoginSheet.selectAccountForceUrl
        webViewId = UUID()
    }

    private func handleAccountDetected(email: String, name: String?, avatar: String?) {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedName: String
        if let n = name?.trimmingCharacters(in: .whitespacesAndNewlines), !n.isEmpty {
            resolvedName = n
        } else {
            resolvedName = cleanEmail.components(separatedBy: "@").first?.capitalized ?? "Google User"
        }

        // Remember account for future quick suggestions
        discoveryService.rememberAccount(email: cleanEmail, name: resolvedName)

        withAnimation(.spring()) {
            self.connectedUser = (name: resolvedName, email: cleanEmail, avatar: avatar)
        }

        if isPrimaryLogin && AuthSessionManager.shared.primaryProvider != .icloud {
            // Primary Google Account Login
            AuthSessionManager.shared.loginWithGoogle(
                email: cleanEmail,
                name: resolvedName,
                avatarUrl: avatar,
                context: modelContext
            )
        } else {
            // Secondary Cloud Sync connection for Google Drive
            googleAuth.connectGoogleDrive(
                email: cleanEmail,
                token: nil
            )
        }

        Task {
            await SyncCoordinatorService.shared.syncAll(context: modelContext)
        }

        // Smooth automatic dismissal after brief confirmation
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            dismiss()
        }
    }
}
