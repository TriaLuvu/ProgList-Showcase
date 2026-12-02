//
//  FirebaseSyncService.swift
//  ProgList
//
//

import Foundation
import Observation

@MainActor
@Observable
public final class FirebaseSyncService {
    public static let shared = FirebaseSyncService()

    public var isSyncing: Bool = false
    public var lastSyncDate: Date? {
        didSet {
            if let date = lastSyncDate {
                UserDefaults.standard.set(date, forKey: lastSyncKey)
            }
        }
    }
    public var errorMessage: String?
    public var statusText: String = ""

    // MARK: - Real-time Streaming (SSE)
    private var sseTask: Task<Void, Never>?
    public var onRemotePayloadReceived: ((ProgListCloudPayload) -> Void)?
    public private(set) var isListeningSSE: Bool = false

    // Configuration keys
    public static let dbUrlKey = "proglist_firebase_db_url_v1"
    public static let dbSecretKey = "proglist_firebase_secret_v1"
    public static let isEnabledKey = "proglist_firebase_enabled_v1"
    private let lastSyncKey = "proglist_firebase_last_date_v1"

    public static let defaultDatabaseUrl = "https://your-project-default-rtdb.firebaseio.com"

    private init() {
        self.lastSyncDate = UserDefaults.standard.object(forKey: lastSyncKey) as? Date
    }

    /// Whether Firebase sync is explicitly enabled
    public var isEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: Self.isEnabledKey) == nil {
                return true
            }
            return UserDefaults.standard.bool(forKey: Self.isEnabledKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: Self.isEnabledKey)
        }
    }

    /// Configured Realtime Database URL
    public var databaseUrl: String {
        get {
            let url = UserDefaults.standard.string(forKey: Self.dbUrlKey)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return url.isEmpty ? Self.defaultDatabaseUrl : url
        }
        set {
            var clean = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if clean.hasSuffix("/") {
                clean = String(clean.dropLast())
            }
            UserDefaults.standard.set(clean, forKey: Self.dbUrlKey)
        }
    }

    /// Database Secret or Auth Token stored securely in Apple Keychain
    public var authToken: String {
        get {
            if let keychainToken = KeychainService.getToken(account: "firebase_secret"), !keychainToken.isEmpty {
                return keychainToken
            }
            return UserDefaults.standard.string(forKey: Self.dbSecretKey)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        }
        set {
            let clean = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if clean.isEmpty {
                KeychainService.deleteToken(account: "firebase_secret")
                UserDefaults.standard.removeObject(forKey: Self.dbSecretKey)
            } else {
                try? KeychainService.saveToken(clean, account: "firebase_secret")
                UserDefaults.standard.removeObject(forKey: Self.dbSecretKey)
            }
        }
    }

    /// Resolved user email (partitioned strictly by Primary Auth Provider)
    public var currentUserEmail: String {
        switch AuthSessionManager.shared.primaryProvider {
        case .google:
            let googleEmail = UserDefaults.standard.string(forKey: "proglist_account_google_email_v1")?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
            if !googleEmail.isEmpty { return googleEmail }
            let legacyGoogle = UserDefaults.standard.string(forKey: "google_user_email_v1")?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
            if !legacyGoogle.isEmpty { return legacyGoogle }
            let userEmail = UserDefaults.standard.string(forKey: "userEmail")?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
            if !userEmail.isEmpty && userEmail != "user@example.com" { return userEmail }
        case .icloud:
            let icloudEmail = UserDefaults.standard.string(forKey: "proglist_account_icloud_email_v1")?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
            if !icloudEmail.isEmpty { return icloudEmail }
            let legacyApple = UserDefaults.standard.string(forKey: "proglist_apple_user_email_v1")?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
            if !legacyApple.isEmpty { return legacyApple }
            let userEmail = UserDefaults.standard.string(forKey: "userEmail")?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
            if !userEmail.isEmpty && userEmail != "user@example.com" { return userEmail }
        case .none:
            break
        }
        let configured = UserDefaults.standard.string(forKey: "userEmail")?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        if !configured.isEmpty && configured != "user@example.com" {
            return configured
        }
        return ""
    }

    /// Safe Firebase path key derived from user email
    public var currentUserKey: String {
        Self.safeUserKey(for: currentUserEmail)
    }

    /// Effective user key for Firebase partitioning:
    /// Prioritizes authenticated Firebase UID (auth.uid), falling back to sanitized email key
    public var activeUserKey: String {
        if let uid = FirebaseAuthService.shared.currentUID, !uid.isEmpty {
            return uid
        }
        return currentUserKey
    }

    public static func safeUserKey(for email: String) -> String {
        let clean = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !clean.isEmpty else { return "default_user" }
        return clean
            .replacingOccurrences(of: "@", with: "__at__")
            .replacingOccurrences(of: ".", with: "_")
            .replacingOccurrences(of: "+", with: "_plus_")
            .replacingOccurrences(of: "$", with: "_")
            .replacingOccurrences(of: "#", with: "_")
            .replacingOccurrences(of: "[", with: "_")
            .replacingOccurrences(of: "]", with: "_")
            .replacingOccurrences(of: "/", with: "_")
    }

    /// Availability check: Enabled and has a valid database URL
    public var isAvailable: Bool {
        guard isEnabled else { return false }
        guard !currentUserEmail.isEmpty || FirebaseAuthService.shared.isAuthenticated else { return false }
        let url = databaseUrl
        return !url.isEmpty && (url.hasPrefix("https://") || url.hasPrefix("http://"))
    }

    /// Delete user's data from Firebase Realtime Database
    public func deleteRemoteUserData() async {
        guard isAvailable else { return }
        guard let url = await endpointURL(for: "users/\(activeUserKey)") else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.timeoutInterval = 10

        do {
            _ = try await URLSession.shared.data(for: request)
            print("Notice: Successfully deleted remote Firebase user data for key \(activeUserKey)")
        } catch {
            print("Notice: Error deleting Firebase user data: \(error.localizedDescription)")
        }
    }

    // MARK: - Construct Endpoint URL
    private func endpointURL(for path: String) async -> URL? {
        var base = databaseUrl
        if base.hasSuffix("/") {
            base = String(base.dropLast())
        }
        var urlStr = "\(base)/\(path).json"

        // Priority 1: User-scoped Firebase JWT from FirebaseAuthService
        if let userToken = await FirebaseAuthService.shared.validToken(), !userToken.isEmpty {
            urlStr += "?auth=\(userToken)"
        } else {
            // Priority 2: Admin/Secret token from Keychain if configured
            let token = authToken
            if !token.isEmpty {
                urlStr += "?auth=\(token)"
            }
        }
        return URL(string: urlStr)
    }

    // MARK: - Upload Payload (PUT to Firebase)
    public func uploadPayload(_ payload: ProgListCloudPayload) async throws {
        guard isAvailable else { return }

        guard let url = await endpointURL(for: "users/\(activeUserKey)/proglist_payload") else {
            throw NSError(domain: "FirebaseSync", code: 400, userInfo: [NSLocalizedDescriptionKey: "Μη έγκυρο Firebase Database URL."])
        }

        isSyncing = true
        errorMessage = nil
        defer { isSyncing = false }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        let jsonData = try encoder.encode(payload)

        var request = URLRequest(url: url)
        request.timeoutInterval = 12.0
        request.httpMethod = "PUT"
        request.addValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.httpBody = jsonData

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NSError(domain: "FirebaseSync", code: 500, userInfo: [NSLocalizedDescriptionKey: "Άγνωστη απόκριση από το Firebase."])
        }

        if httpResponse.statusCode == 200 {
            self.lastSyncDate = Date()
            self.statusText = "Επιτυχής συγχρονισμός με Firebase Database"
        } else {
            let errorBody = String(data: data, encoding: .utf8) ?? "HTTP \(httpResponse.statusCode)"
            let msg = "Firebase Error (\(httpResponse.statusCode)): \(errorBody)"
            self.errorMessage = msg
            throw NSError(domain: "FirebaseSync", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: msg])
        }
    }

    // MARK: - Download Payload (GET from Firebase)
    public func downloadPayload() async throws -> ProgListCloudPayload? {
        guard isAvailable else { return nil }

        guard let url = await endpointURL(for: "users/\(activeUserKey)/proglist_payload") else {
            return nil
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 12.0
        request.httpMethod = "GET"
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.addValue("no-cache", forHTTPHeaderField: "Cache-Control")
        request.addValue("no-cache", forHTTPHeaderField: "Pragma")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else { return nil }

        if httpResponse.statusCode == 200 {
            let text = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if text.isEmpty || text == "null" {
                // No payload in cloud yet
                return nil
            }

            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .custom { decoder in
                let container = try decoder.singleValueContainer()
                if let str = try? container.decode(String.self) {
                    let formatter = ISO8601DateFormatter()
                    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
                    if let d = formatter.date(from: str) { return d }
                    formatter.formatOptions = [.withInternetDateTime]
                    if let d = formatter.date(from: str) { return d }
                    if let ts = Double(str) { return Date(timeIntervalSince1970: ts) }
                }
                if let ts = try? container.decode(Double.self) {
                    return Date(timeIntervalSince1970: ts)
                }
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid date in Firebase payload")
            }

            let payload = try decoder.decode(ProgListCloudPayload.self, from: data)
            self.lastSyncDate = Date()
            return payload
        } else {
            if httpResponse.statusCode == 401 || httpResponse.statusCode == 403 {
                self.errorMessage = "Firebase: Απαιτούνται δικαιώματα ανάγνωσης/εγγραφής (Security Rules)."
            }
            return nil
        }
    }

    // MARK: - Test Connection
    public func testConnection() async -> (success: Bool, message: String) {
        guard let url = await endpointURL(for: "users/\(activeUserKey)/_test_ping") else {
            return (false, "Μη έγκυρο Database URL.")
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 8.0
        request.httpMethod = "PUT"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        let pingJson = "{\"ping\": \"ok\", \"timestamp\": \(Date().timeIntervalSince1970)}"
        request.httpBody = pingJson.data(using: .utf8)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse {
                if http.statusCode == 200 {
                    return (true, "Σύνδεση επιτυχής! Το Firebase Database ανταποκρίνεται κανονικά.")
                } else if http.statusCode == 401 || http.statusCode == 403 {
                    return (false, "Σφάλμα \(http.statusCode): Απορρίφθηκε η πρόσβαση. Ελέγξτε το Database Secret ή τα Security Rules στο Firebase Console.")
                } else {
                    let body = String(data: data, encoding: .utf8) ?? ""
                    return (false, "Σφάλμα \(http.statusCode): \(body)")
                }
            }
            return (false, "Δεν ελήφθη απάντηση από το διακομιστή.")
        } catch {
            return (false, "Σφάλμα σύνδεσης: \(error.localizedDescription)")
        }
    }

    // MARK: - Real-time SSE Listener
    public func startRealtimeListener() {
        guard sseTask == nil else { return }
        guard isAvailable else { return }

        sseTask = Task { @MainActor [weak self] in
            guard let self = self else { return }
            self.isListeningSSE = true
            await self.runSSELoop()
            self.isListeningSSE = false
        }
    }

    public func stopRealtimeListener() {
        sseTask?.cancel()
        sseTask = nil
        isListeningSSE = false
    }

    public func restartRealtimeListener() {
        stopRealtimeListener()
        startRealtimeListener()
    }

    private func runSSELoop() async {
        var backoffSeconds: Double = 1.0
        while !Task.isCancelled {
            guard isAvailable else {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                continue
            }

            guard let url = await endpointURL(for: "users/\(activeUserKey)/proglist_payload") else {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                continue
            }

            var request = URLRequest(url: url)
            request.timeoutInterval = 3600 // Continuous SSE connection
            request.httpMethod = "GET"
            request.addValue("text/event-stream", forHTTPHeaderField: "Accept")
            request.addValue("no-cache", forHTTPHeaderField: "Cache-Control")

            do {
                let (bytes, response) = try await URLSession.shared.bytes(for: request)
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw NSError(domain: "FirebaseSSE", code: 500, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])
                }

                if httpResponse.statusCode == 200 {
                    backoffSeconds = 1.0
                    var currentEvent = "message"

                    for try await line in bytes.lines {
                        guard !Task.isCancelled else { break }
                        let trimmed = line.trimmingCharacters(in: .whitespaces)
                        if trimmed.hasPrefix("event:") {
                            currentEvent = String(trimmed.dropFirst(6)).trimmingCharacters(in: .whitespaces)
                        } else if trimmed.hasPrefix("data:") {
                            let dataStr = String(trimmed.dropFirst(5)).trimmingCharacters(in: .whitespaces)
                            if currentEvent == "put" || currentEvent == "patch" {
                                await self.handleIncomingSSEData(dataStr)
                            } else if currentEvent == "cancel" || currentEvent == "auth_revoked" {
                                print("Notice: [Firebase SSE] Stream revoked/cancelled (\(currentEvent)). Will reconnect.")
                                break
                            }
                        } else if trimmed.isEmpty {
                            currentEvent = "message"
                        }
                    }
                } else if httpResponse.statusCode == 401 || httpResponse.statusCode == 403 {
                    print("Notice: [Firebase SSE] Auth required (HTTP \(httpResponse.statusCode)). Retrying after delay.")
                    backoffSeconds = min(backoffSeconds * 1.5, 30.0)
                } else {
                    print("Notice: [Firebase SSE] HTTP \(httpResponse.statusCode). Reconnecting...")
                    backoffSeconds = min(backoffSeconds * 1.5, 10.0)
                }
            } catch {
                if !Task.isCancelled {
                    print("Notice: [Firebase SSE] Stream error: \(error.localizedDescription). Reconnecting in \(Int(backoffSeconds))s...")
                }
            }

            guard !Task.isCancelled else { break }
            try? await Task.sleep(nanoseconds: UInt64(backoffSeconds * 1_000_000_000))
            backoffSeconds = min(backoffSeconds * 1.5, 10.0)
        }
    }

    private func handleIncomingSSEData(_ dataStr: String) async {
        guard !dataStr.isEmpty, dataStr != "null" else { return }
        guard let data = dataStr.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return
        }

        let path = json["path"] as? String ?? ""
        guard let innerData = json["data"], !(innerData is NSNull) else { return }

        if path == "/" || path.isEmpty {
            guard let innerDict = innerData as? [String: Any],
                  let payloadData = try? JSONSerialization.data(withJSONObject: innerDict) else {
                return
            }

            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .custom { decoder in
                let container = try decoder.singleValueContainer()
                if let str = try? container.decode(String.self) {
                    let formatter = ISO8601DateFormatter()
                    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
                    if let d = formatter.date(from: str) { return d }
                    formatter.formatOptions = [.withInternetDateTime]
                    if let d = formatter.date(from: str) { return d }
                    if let ts = Double(str) { return Date(timeIntervalSince1970: ts) }
                }
                if let ts = try? container.decode(Double.self) {
                    return Date(timeIntervalSince1970: ts)
                }
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid date in Firebase SSE payload")
            }

            do {
                let payload = try decoder.decode(ProgListCloudPayload.self, from: payloadData)
                // Skip if this payload originated from this device and has already been uploaded
                if payload.deviceName == ProgListCloudPayload.currentDeviceName() && payload.lastSyncTimestamp <= SyncCoordinatorService.shared.lastUploadedMutationDate {
                    return
                }

                self.lastSyncDate = Date()
                self.onRemotePayloadReceived?(payload)
            } catch {
                print("Notice: [Firebase SSE] Decode error: \(error.localizedDescription)")
            }
        } else {
            // Partial path update: fetch complete payload asynchronously
            Task { [weak self] in
                guard let self = self else { return }
                if let full = try? await self.downloadPayload() {
                    if full.deviceName != ProgListCloudPayload.currentDeviceName() || full.lastSyncTimestamp > SyncCoordinatorService.shared.lastUploadedMutationDate {
                        self.onRemotePayloadReceived?(full)
                    }
                }
            }
        }
    }
}
