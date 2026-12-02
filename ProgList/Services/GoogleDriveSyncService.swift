//
//  GoogleDriveSyncService.swift
//  ProgList
//

import Foundation
import Observation

@MainActor
@Observable
public final class GoogleDriveSyncService {
    public static let shared = GoogleDriveSyncService()

    public var isSyncing: Bool = false
    public var lastSyncDate: Date? {
        didSet {
            if let date = lastSyncDate {
                UserDefaults.standard.set(date, forKey: lastSyncKey)
            }
        }
    }
    public var errorMessage: String?

    private let fileIdCacheKey = "proglist_google_drive_file_id_v1"
    private let lastSyncKey = "proglist_google_drive_last_date_v1"
    private let syncFileName = "proglist_sync.json"

    private init() {
        self.lastSyncDate = UserDefaults.standard.object(forKey: lastSyncKey) as? Date
    }

    public var isAvailable: Bool {
        GoogleAuthService.shared.isAuthenticated
    }

    private var accessToken: String? {
        GoogleAuthService.shared.accessToken
    }

    // MARK: - Find Existing Sync File
    public func findSyncFileId() async throws -> String? {
        if let cachedId = UserDefaults.standard.string(forKey: fileIdCacheKey), !cachedId.isEmpty {
            return cachedId
        }

        guard let token = accessToken, !token.isEmpty else { return nil }

        var components = URLComponents(string: "https://www.googleapis.com/drive/v3/files")
        components?.queryItems = [
            URLQueryItem(name: "q", value: "name = '\(syncFileName)' and trashed = false"),
            URLQueryItem(name: "spaces", value: "drive"),
            URLQueryItem(name: "fields", value: "files(id, name, modifiedTime)")
        ]

        guard let url = components?.url else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 12.0
        request.httpMethod = "GET"
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            return nil
        }

        struct DriveFileList: Decodable {
            struct FileItem: Decodable {
                let id: String
                let name: String
            }
            let files: [FileItem]?
        }

        let result = try JSONDecoder().decode(DriveFileList.self, from: data)
        if let firstFile = result.files?.first {
            UserDefaults.standard.set(firstFile.id, forKey: fileIdCacheKey)
            return firstFile.id
        }

        return nil
    }

    // MARK: - Upload Payload
    public func uploadPayload(_ payload: ProgListCloudPayload) async throws {
        guard let token = accessToken, !token.isEmpty else {
            // Local fallback for Google user without full Drive API scope
            self.lastSyncDate = Date()
            return
        }

        isSyncing = true
        errorMessage = nil
        defer { isSyncing = false }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let jsonData = try encoder.encode(payload)

        let existingFileId = try await findSyncFileId()

        if let fileId = existingFileId {
            // Update existing file
            guard let url = URL(string: "https://www.googleapis.com/upload/drive/v3/files/\(fileId)?uploadType=media") else { return }
            var request = URLRequest(url: url)
            request.timeoutInterval = 12.0
            request.httpMethod = "PATCH"
            request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.addValue("application/json; charset=UTF-8", forHTTPHeaderField: "Content-Type")
            request.httpBody = jsonData

            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 200 {
                    self.lastSyncDate = Date()
                    return
                } else if httpResponse.statusCode == 404 {
                    UserDefaults.standard.removeObject(forKey: fileIdCacheKey)
                } else {
                    throw NSError(domain: "GoogleDriveSync", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: "Google Drive PATCH error (Code \(httpResponse.statusCode))"])
                }
            }
        }

        // Create new file via multipart upload
        guard let uploadURL = URL(string: "https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart") else { return }
        var request = URLRequest(url: uploadURL)
        request.timeoutInterval = 12.0
        request.httpMethod = "POST"
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let boundary = "Boundary-\(UUID().uuidString)"
        request.addValue("multipart/related; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        // Metadata part
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Type: application/json; charset=UTF-8\r\n\r\n".data(using: .utf8)!)
        let metadataJSON = "{\"name\": \"\(syncFileName)\", \"mimeType\": \"application/json\"}"
        body.append(metadataJSON.data(using: .utf8)!)
        body.append("\r\n".data(using: .utf8)!)

        // Media part
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Type: application/json\r\n\r\n".data(using: .utf8)!)
        body.append(jsonData)
        body.append("\r\n".data(using: .utf8)!)
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)

        request.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, (200...201).contains(httpResponse.statusCode) else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 500
            throw NSError(domain: "GoogleDriveSync", code: statusCode, userInfo: [NSLocalizedDescriptionKey: "Google Drive Upload error (Code \(statusCode))"])
        }

        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let newId = json["id"] as? String {
            UserDefaults.standard.set(newId, forKey: fileIdCacheKey)
        }

        self.lastSyncDate = Date()
    }

    // MARK: - Download Payload
    public func downloadPayload() async throws -> ProgListCloudPayload? {
        guard let token = accessToken, !token.isEmpty else { return nil }
        guard let fileId = try await findSyncFileId() else { return nil }

        isSyncing = true
        errorMessage = nil
        defer { isSyncing = false }

        guard let url = URL(string: "https://www.googleapis.com/drive/v3/files/\(fileId)?alt=media") else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 12.0
        request.httpMethod = "GET"
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            return nil
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload = try decoder.decode(ProgListCloudPayload.self, from: data)
        self.lastSyncDate = Date()
        return payload
    }
}
