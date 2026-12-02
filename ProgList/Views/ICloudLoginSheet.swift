//
//  ICloudLoginSheet.swift
//  ProgList
//

import SwiftUI
import SwiftData
import WebKit

#if os(macOS)
public struct ICloudWebLoginView: NSViewRepresentable {
    let url: URL
    let onAccountSelected: (String, String?) -> Void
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

    public func updateNSView(_ nsView: WKWebView, context: Context) {}

    public func makeCoordinator() -> Coordinator {
        Coordinator(onAccountSelected: onAccountSelected, onStatusChange: onStatusChange)
    }

    public class Coordinator: NSObject, WKNavigationDelegate {
        let onAccountSelected: (String, String?) -> Void
        let onStatusChange: ((String) -> Void)?
        private var timer: Timer?
        private var isProcessing: Bool = false

        init(
            onAccountSelected: @escaping (String, String?) -> Void,
            onStatusChange: ((String) -> Void)? = nil
        ) {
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

                let script = ICloudWebLoginScript.detectionScript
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

                    DispatchQueue.main.async {
                        self.onAccountSelected(email, name)
                    }
                }
            }
        }
    }
}
#else
public struct ICloudWebLoginView: UIViewRepresentable {
    let url: URL
    let onAccountSelected: (String, String?) -> Void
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

    public func updateUIView(_ uiView: WKWebView, context: Context) {}

    public func makeCoordinator() -> Coordinator {
        Coordinator(onAccountSelected: onAccountSelected, onStatusChange: onStatusChange)
    }

    public class Coordinator: NSObject, WKNavigationDelegate {
        let onAccountSelected: (String, String?) -> Void
        let onStatusChange: ((String) -> Void)?
        private var timer: Timer?
        private var isProcessing: Bool = false

        init(
            onAccountSelected: @escaping (String, String?) -> Void,
            onStatusChange: ((String) -> Void)? = nil
        ) {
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

                let script = ICloudWebLoginScript.detectionScript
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

                    DispatchQueue.main.async {
                        self.onAccountSelected(email, name)
                    }
                }
            }
        }
    }
}
#endif

/// Shared JavaScript extraction script for Apple ID & iCloud Account detection
public enum ICloudWebLoginScript {
    public static let detectionScript = """
    (function() {
        var url = window.location.href;
        var host = window.location.hostname;
        var pathname = window.location.pathname;

        function clean(str) {
            if (!str) return '';
            return str.trim().replace(/^[\\s"'\\(\\)]+|[\\s"'\\(\\)]+$/g, '');
        }

        var extractedEmail = '';
        var extractedName = '';

        // 1. Capture email entered in Apple ID sign-in fields
        var emailInputs = document.querySelectorAll('input[type="email"], input[id*="account"], input[id*="apple-id"], input[name*="account"], input[name*="appleId"]');
        for (var i = 0; i < emailInputs.length; i++) {
            var val = (emailInputs[i].value || '').trim();
            if (val.indexOf('@') !== -1 && val.indexOf('.') !== -1) {
                window._proglist_entered_apple_email = val;
            }
        }

        // 2. Inspect logged-in elements on account.apple.com & appleid.apple.com
        var emailEls = document.querySelectorAll('[aria-label*="@"], [title*="@"], span[class*="email"], div[class*="email"], span[class*="apple-id"], div[class*="apple-id"]');
        for (var i = 0; i < emailEls.length; i++) {
            var el = emailEls[i];
            var txt = el.getAttribute('aria-label') || el.getAttribute('title') || el.innerText || '';
            var m = txt.match(/([a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,})/);
            if (m) {
                extractedEmail = m[1].trim();
                break;
            }
        }

        // 3. User Name detection on Apple Account portal
        var nameEls = document.querySelectorAll('h1, h2, [class*="landing-title"], [class*="greeting"], [class*="user-name"], [class*="account-name"]');
        for (var i = 0; i < nameEls.length; i++) {
            var t = clean(nameEls[i].innerText || '');
            if (t && t.length > 1 && t.indexOf('@') === -1 && t.toLowerCase().indexOf('sign in') === -1 && t.toLowerCase().indexOf('apple account') === -1 && t.toLowerCase().indexOf('σύνδεση') === -1 && t.toLowerCase().indexOf('λογαριασμός apple') === -1) {
                extractedName = t;
                break;
            }
        }

        // 4. Fallback to captured email if authenticated
        if (!extractedEmail && window._proglist_entered_apple_email) {
            extractedEmail = window._proglist_entered_apple_email;
        }

        // 5. Authentication state determination
        var isAuthenticated = false;
        if (extractedEmail && extractedEmail.indexOf('@') !== -1 && extractedEmail.indexOf('.') !== -1) {
            // If user has navigated past the login page (e.g. landing, manage, personal info, or icloud home)
            if (pathname.indexOf('/manage') !== -1 || pathname.indexOf('/account') !== -1 || pathname.indexOf('/personal-info') !== -1 || host.indexOf('icloud.com') !== -1) {
                isAuthenticated = true;
            }
            if (extractedName && pathname.indexOf('/sign-in') === -1 && pathname.indexOf('/signin') === -1) {
                isAuthenticated = true;
            }
        }

        return JSON.stringify({
            isAuthenticated: isAuthenticated,
            email: extractedEmail,
            name: extractedName,
            url: url,
            host: host
        });
    })();
    """
}

public struct ICloudLoginSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Bindable private var iCloudAuth = ICloudAuthService.shared

    @State private var webViewId = UUID()
    @State private var currentUrl: URL
    @State private var statusMessage: String = "Σύνδεση με το Apple ID / iCloud..."
    @State private var connectedUser: (name: String, email: String)? = nil
    @State private var showManualFallback: Bool = false
    @State private var manualEmail: String = ""
    @State private var manualDisplayName: String = ""

    public static var defaultAppleAccountUrl: URL {
        URL(string: "https://account.apple.com")!
    }

    public static var iCloudPortalUrl: URL {
        URL(string: "https://www.icloud.com")!
    }

    public init(initialUrl: URL = ICloudLoginSheet.defaultAppleAccountUrl) {
        _currentUrl = State(initialValue: initialUrl)
    }

    public var body: some View {
        #if os(macOS)
        sheetContent
            .frame(width: 580, height: 720)
            .background(Color.adaptiveBackground)
        #else
        NavigationStack {
            sheetContent
                .background(Color.adaptiveBackground)
                .navigationTitle("Σύνδεση με iCloud")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Κλείσιμο") {
                            dismiss()
                        }
                    }

                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            switchUrl()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                Text("iCloud.com")
                            }
                        }
                    }
                }
        }
        #endif
    }

    private var sheetContent: some View {
        VStack(spacing: 0) {
            // Header Info Banner
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(colorScheme == .dark ? Color.white.opacity(0.12) : Color.black.opacity(0.06))
                        .frame(width: 32, height: 32)
                    Image(systemName: "apple.logo")
                        .font(.system(size: 16))
                        .foregroundColor(.primary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Σύνδεση με Apple ID / iCloud")
                        .font(.headline)
                        .fontWeight(.bold)
                    Text("Συνδεθείτε με το Apple ID σας στο παράθυρο παρακάτω. Τα στοιχεία θα αντληθούν αυτόματα.")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }

                Spacer()

                #if os(macOS)
                Button {
                    switchUrl()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.caption)
                        Text("iCloud.com")
                            .font(.caption)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.secondary.opacity(0.12))
                    .foregroundColor(.primary)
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
            .padding(.vertical, 12)
            .background(Color.adaptiveCardBackground)

            Divider()

            // Main Web View with Overlays
            ZStack {
                ICloudWebLoginView(
                    url: currentUrl,
                    onAccountSelected: { email, name in
                        handleAccountDetected(email: email, name: name)
                    },
                    onStatusChange: { msg in
                        self.statusMessage = msg
                    }
                )
                .id(webViewId)

                // Success Confirmation Overlay
                if let user = connectedUser {
                    ZStack {
                        Color.black.opacity(0.4)
                            .ignoresSafeArea()

                        VStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .fill(Color.green)
                                    .frame(width: 56, height: 56)
                                Image(systemName: "checkmark")
                                    .font(.title)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                            }

                            VStack(spacing: 6) {
                                Text("Συνδέθηκε επιτυχώς!")
                                    .font(.title3)
                                    .fontWeight(.bold)

                                Text(user.name)
                                    .font(.headline)
                                    .foregroundColor(.primary)

                                Text(user.email)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            HStack(spacing: 6) {
                                ProgressView()
                                    .controlSize(.small)
                                Text("Συγχρονισμός εργασιών...")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(28)
                        .background(Color.adaptiveCardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .shadow(color: Color.black.opacity(0.2), radius: 16, x: 0, y: 8)
                        .padding(.horizontal, 40)
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
                }
            }

            Divider()

            // Bottom Action Bar & Manual Fallback Option
            HStack(spacing: 12) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showManualFallback.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: showManualFallback ? "chevron.up" : "keyboard")
                            .font(.caption)
                        Text(showManualFallback ? "Απόκρυψη" : "Χειροκίνητη Σύνδεση με Mail")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .foregroundColor(.blue)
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
                        TextField("iCloud Email (π.χ. user@icloud.com)", text: $manualEmail)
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
                                name: manualDisplayName.isEmpty ? nil : manualDisplayName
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

    private func switchUrl() {
        if currentUrl == Self.defaultAppleAccountUrl {
            currentUrl = Self.iCloudPortalUrl
        } else {
            currentUrl = Self.defaultAppleAccountUrl
        }
        webViewId = UUID()
    }

    private func handleAccountDetected(email: String, name: String?) {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedName: String
        if let n = name?.trimmingCharacters(in: .whitespacesAndNewlines), !n.isEmpty {
            resolvedName = n
        } else {
            resolvedName = cleanEmail.components(separatedBy: "@").first?.capitalized ?? "iCloud User"
        }

        withAnimation(.spring()) {
            self.connectedUser = (name: resolvedName, email: cleanEmail)
        }

        Task {
            await iCloudAuth.connectWithICloudEmail(
                email: cleanEmail,
                customName: resolvedName,
                context: modelContext
            )
            AuthSessionManager.shared.loginWithICloud(
                email: cleanEmail,
                name: resolvedName,
                context: modelContext
            )
            await SyncCoordinatorService.shared.syncAll(context: modelContext)
        }

        // Smooth automatic dismissal after brief confirmation
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            dismiss()
        }
    }
}
