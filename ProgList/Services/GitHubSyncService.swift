//
//  GitHubSyncService.swift
//  ProgList
//

import Foundation
import Observation

@MainActor
@Observable
public final class GitHubSyncService {
    public static let shared = GitHubSyncService()

    public var isSyncing: Bool = false
    public var lastSyncDate: Date? {
        didSet {
            if let date = lastSyncDate {
                UserDefaults.standard.set(date, forKey: lastSyncKey)
            }
        }
    }
    public var errorMessage: String?

    private let gistCacheKey = "proglist_github_sync_gist_id_v1"
    private let lastSyncKey = "proglist_github_sync_last_date_v1"
    private let syncFileName = "proglist_sync.json"
    private let gistDescription = "ProgList_Sync_Payload"

    private init() {
        self.lastSyncDate = UserDefaults.standard.object(forKey: lastSyncKey) as? Date
    }

    public var isAvailable: Bool {
        if let token = getValidToken(), !token.isEmpty {
            return true
        }
        return false
    }

    private func getValidToken() -> String? {
        if let token = GitHubService.shared.activeToken(),
           !token.hasPrefix("web_session_"),
           !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return token
        }
        return nil
    }

    // MARK: - Find Gist
    public func findGistId() async throws -> String? {
        if let cached = UserDefaults.standard.string(forKey: gistCacheKey), !cached.isEmpty {
            return cached
        }

        guard let token = getValidToken() else { return nil }
        let timestamp = Int(Date().timeIntervalSince1970)
        guard let url = URL(string: "https://api.github.com/gists?per_page=100&_t=\(timestamp)") else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = 12.0
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.httpMethod = "GET"
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.addValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.addValue("ProgListApp", forHTTPHeaderField: "User-Agent")
        request.addValue("no-cache", forHTTPHeaderField: "Cache-Control")
        request.addValue("no-cache", forHTTPHeaderField: "Pragma")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            return nil
        }

        if let gists = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] {
            for gist in gists {
                guard let id = gist["id"] as? String else { continue }
                let desc = gist["description"] as? String
                let files = gist["files"] as? [String: Any]
                if desc == gistDescription || (files?.keys.contains(syncFileName) == true) {
                    UserDefaults.standard.set(id, forKey: gistCacheKey)
                    return id
                }
            }
        }
        return nil
    }

    // MARK: - Upload Payload
    public func uploadPayload(_ payload: ProgListCloudPayload) async throws {
        guard let token = getValidToken() else {
            throw NSError(domain: "GitHubSync", code: 401, userInfo: [NSLocalizedDescriptionKey: "Δεν βρέθηκε έγκυρο GitHub token σύνδεσης."])
        }

        isSyncing = true
        errorMessage = nil
        defer { isSyncing = false }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let jsonData = try encoder.encode(payload)
        guard let jsonString = String(data: jsonData, encoding: .utf8) else {
            throw NSError(domain: "GitHubSync", code: 500, userInfo: [NSLocalizedDescriptionKey: "Σφάλμα κωδικοποίησης δεδομένων συγχρονισμού."])
        }

        let existingGistId = try await findGistId()

        if let gistId = existingGistId {
            // Update existing Gist
            guard let url = URL(string: "https://api.github.com/gists/\(gistId)") else { return }
            var request = URLRequest(url: url)
            request.timeoutInterval = 12.0
            request.httpMethod = "PATCH"
            request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.addValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.addValue("ProgListApp", forHTTPHeaderField: "User-Agent")
            request.addValue("application/json", forHTTPHeaderField: "Content-Type")

            let body: [String: Any] = [
                "description": gistDescription,
                "files": [
                    syncFileName: [
                        "content": jsonString
                    ]
                ]
            ]
            request.httpBody = try JSONSerialization.data(withJSONObject: body)

            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 200 {
                    self.lastSyncDate = Date()
                    return
                } else if httpResponse.statusCode == 404 || httpResponse.statusCode == 403 {
                    // Gist was deleted on GitHub or belongs to a different account/token, clear cache and re-create below
                    UserDefaults.standard.removeObject(forKey: gistCacheKey)
                } else {
                    throw NSError(domain: "GitHubSync", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: "GitHub Gist PATCH error (Code \(httpResponse.statusCode))"])
                }
            }
        }

        // Create new private Gist
        guard let url = URL(string: "https://api.github.com/gists") else { return }
        var request = URLRequest(url: url)
        request.timeoutInterval = 12.0
        request.httpMethod = "POST"
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.addValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.addValue("ProgListApp", forHTTPHeaderField: "User-Agent")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "description": gistDescription,
            "public": false,
            "files": [
                syncFileName: [
                    "content": jsonString
                ]
            ]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, (200...201).contains(httpResponse.statusCode) else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 500
            throw NSError(domain: "GitHubSync", code: statusCode, userInfo: [NSLocalizedDescriptionKey: "Αποτυχία δημιουργίας GitHub Gist (Code \(statusCode))"])
        }

        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let newId = json["id"] as? String {
            UserDefaults.standard.set(newId, forKey: gistCacheKey)
        }

        self.lastSyncDate = Date()
    }

    // MARK: - Download Payload
    public func downloadPayload() async throws -> ProgListCloudPayload? {
        guard let token = getValidToken() else { return nil }
        guard let gistId = try await findGistId() else { return nil }

        isSyncing = true
        errorMessage = nil
        defer { isSyncing = false }

        let timestamp = Int(Date().timeIntervalSince1970)
        guard let url = URL(string: "https://api.github.com/gists/\(gistId)?_t=\(timestamp)") else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 12.0
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.httpMethod = "GET"
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.addValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.addValue("ProgListApp", forHTTPHeaderField: "User-Agent")
        request.addValue("no-cache", forHTTPHeaderField: "Cache-Control")
        request.addValue("no-cache", forHTTPHeaderField: "Pragma")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            if let code = (response as? HTTPURLResponse)?.statusCode, code == 404 || code == 403 {
                UserDefaults.standard.removeObject(forKey: gistCacheKey)
            }
            return nil
        }

        var jsonString: String? = nil
        if let gistJson = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
           let files = gistJson["files"] as? [String: Any],
           let syncFile = files[syncFileName] as? [String: Any] {
            if let content = syncFile["content"] as? String, !content.isEmpty {
                jsonString = content
            } else if let rawUrlString = syncFile["raw_url"] as? String, let rawUrl = URL(string: rawUrlString) {
                var rawReq = URLRequest(url: rawUrl)
                rawReq.timeoutInterval = 12.0
                rawReq.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                if let (rawData, rawResp) = try? await URLSession.shared.data(for: rawReq),
                   (rawResp as? HTTPURLResponse)?.statusCode == 200 {
                    jsonString = String(data: rawData, encoding: .utf8)
                }
            }
        }

        guard let validJson = jsonString, let contentData = validJson.data(using: .utf8) else {
            return nil
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload = try decoder.decode(ProgListCloudPayload.self, from: contentData)
        self.lastSyncDate = Date()
        return payload
    }

    // MARK: - Delete Sync Gist from GitHub
    public func deleteSyncGist() async {
        guard let token = getValidToken(), !token.isEmpty else { return }
        let gistId: String?
        if let cached = UserDefaults.standard.string(forKey: gistCacheKey), !cached.isEmpty {
            gistId = cached
        } else {
            gistId = try? await findGistId()
        }
        guard let validGistId = gistId, !validGistId.isEmpty, let url = URL(string: "https://api.github.com/gists/\(validGistId)") else {
            UserDefaults.standard.removeObject(forKey: gistCacheKey)
            UserDefaults.standard.removeObject(forKey: lastSyncKey)
            self.lastSyncDate = nil
            return
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 10.0
        request.httpMethod = "DELETE"
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.addValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.addValue("ProgListApp", forHTTPHeaderField: "User-Agent")

        do {
            _ = try await URLSession.shared.data(for: request)
            print("Notice: Successfully deleted sync gist on GitHub: \(validGistId)")
        } catch {
            print("Notice: Error deleting sync gist on GitHub: \(error.localizedDescription)")
        }

        UserDefaults.standard.removeObject(forKey: gistCacheKey)
        UserDefaults.standard.removeObject(forKey: lastSyncKey)
        self.lastSyncDate = nil
    }
}
