//
//  LocalPeerSyncService.swift
//  ProgList
//

import Foundation
import MultipeerConnectivity
import SwiftData
import Observation
import CryptoKit

@MainActor
@Observable
public final class LocalPeerSyncService: NSObject {
    public static let shared = LocalPeerSyncService()

    public var isRunning: Bool = false
    public var connectedPeers: [MCPeerID] = []
    public var connectedDeviceNames: [String] {
        connectedPeers.map { $0.displayName }
    }
    public var hasConnectedPeers: Bool {
        !connectedPeers.isEmpty
    }
    public var lastPeerSyncDate: Date? = nil
    public var statusText: String = "Αναμονή για κοντινές συσκευές..."

    /// Deterministic authentication hash derived from user handle & email.
    /// Ensures only devices belonging to the same user can discover, pair, and exchange data.
    public var currentUserHash: String {
        let handle = (UserDefaults.standard.string(forKey: "userHandle") ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let email = (UserDefaults.standard.string(forKey: "userEmail") ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !email.isEmpty || !handle.isEmpty else { return "unauth_\(UUID().uuidString.prefix(8))" }
        let combined = "\(handle):\(email)"
        let digest = SHA256.hash(data: Data(combined.utf8))
        return digest.prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    private let serviceType = "proglist-sync"
    private var myPeerId: MCPeerID!
    private var session: MCSession!
    private var advertiser: MCNearbyServiceAdvertiser!
    private var browser: MCNearbyServiceBrowser!
    private var modelContext: ModelContext?

    private var isStarted = false

    private override init() {
        super.init()
        let deviceName = ProgListCloudPayload.currentDeviceName()
        self.myPeerId = MCPeerID(displayName: deviceName)
        self.session = MCSession(peer: myPeerId, securityIdentity: nil, encryptionPreference: .required)
        let discovery = ["userHash": currentUserHash]
        self.advertiser = MCNearbyServiceAdvertiser(peer: myPeerId, discoveryInfo: discovery, serviceType: serviceType)
        self.browser = MCNearbyServiceBrowser(peer: myPeerId, serviceType: serviceType)
    }

    public func start(context: ModelContext) {
        self.modelContext = context
        guard AuthSessionManager.shared.isAuthenticated else {
            print("Notice: [LocalPeerSync] Cannot start while user is unauthenticated")
            return
        }
        guard !isStarted else { return }
        isStarted = true
        isRunning = true

        let deviceName = ProgListCloudPayload.currentDeviceName()
        if myPeerId == nil || myPeerId.displayName != deviceName {
            myPeerId = MCPeerID(displayName: deviceName)
        }

        let discovery = ["userHash": currentUserHash]
        self.session = MCSession(peer: myPeerId, securityIdentity: nil, encryptionPreference: .required)
        self.advertiser = MCNearbyServiceAdvertiser(peer: myPeerId, discoveryInfo: discovery, serviceType: serviceType)
        self.browser = MCNearbyServiceBrowser(peer: myPeerId, serviceType: serviceType)

        self.session.delegate = self
        self.advertiser.delegate = self
        self.browser.delegate = self

        self.advertiser.startAdvertisingPeer()
        self.browser.startBrowsingForPeers()
        self.statusText = "Αναζήτηση συσκευών ProgList στο τοπικό δίκτυο..."
    }

    public func stop() {
        guard isStarted else { return }
        isStarted = false
        isRunning = false
        advertiser.stopAdvertisingPeer()
        browser.stopBrowsingForPeers()
        session.disconnect()
        connectedPeers.removeAll()
    }

    // MARK: - Packet Structure
    private enum PeerPacket: Codable {
        case payload(ProgListCloudPayload)
    }

    private var lastBroadcastDate: Date = .distantPast
    private var pendingBroadcastTask: Task<Void, Never>?

    // MARK: - Broadcast Local State to Connected Peers
    public func broadcastCurrentState(context: ModelContext? = nil) {
        guard hasConnectedPeers else { return }
        let now = Date()
        let elapsed = now.timeIntervalSince(lastBroadcastDate)

        // Trailing debounce: If called within 0.2s, schedule a trailing broadcast
        if elapsed < 0.2 {
            pendingBroadcastTask?.cancel()
            let delay = 0.2 - elapsed
            pendingBroadcastTask = Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                guard !Task.isCancelled else { return }
                self?.broadcastCurrentState(context: context)
            }
            return
        }

        lastBroadcastDate = now
        pendingBroadcastTask?.cancel()
        pendingBroadcastTask = nil

        guard let ctx = context ?? modelContext else { return }

        let tasks = (try? ctx.fetch(FetchDescriptor<ProgTask>())) ?? []
        let folders = (try? ctx.fetch(FetchDescriptor<ProjectFolder>())) ?? []
        let repos = (try? ctx.fetch(FetchDescriptor<ProjectRepo>())) ?? []

        let localProfile = UserProfileDTO(
            fullName: UserDefaults.standard.string(forKey: "userFullName") ?? "",
            userHandle: UserDefaults.standard.string(forKey: "userHandle") ?? "",
            userEmail: UserDefaults.standard.string(forKey: "userEmail") ?? "",
            avatarColorHex: UserDefaults.standard.string(forKey: "userAvatarColorHex") ?? "blue",
            customAvatarData: UserDefaults.standard.data(forKey: "userAvatarImageData")
        )

        var repoLLM: [String: Bool] = [:]
        var repoIssues: [String: Bool] = [:]
        for repo in repos {
            repoLLM[repo.fullName] = LLMBridgeService.isAIExportEnabled(forRepo: repo.fullName)
            repoIssues[repo.fullName] = GitHubIssueService.isIssueCreationEnabled(forRepo: repo.fullName)
        }

        let localSettings = AppSettingsDTO(
            appColorScheme: UserDefaults.standard.string(forKey: "appColorScheme") ?? "system",
            appLanguage: UserDefaults.standard.string(forKey: "appLanguage") ?? "system",
            llmGloballyEnabled: UserDefaults.standard.object(forKey: LLMBridgeService.globalSettingKey) as? Bool ?? true,
            gitHubIssuesGloballyEnabled: UserDefaults.standard.object(forKey: GitHubIssueService.globalSettingKey) as? Bool ?? true,
            repoLLMSettings: repoLLM,
            repoIssueSettings: repoIssues
        )

        let freshPayload = ProgListCloudPayload(
            version: 2,
            lastSyncTimestamp: Date(),
            tasks: tasks,
            folders: folders,
            repos: repos,
            deletedTaskIds: SyncCoordinatorService.allDeletedTaskIds,
            deletedRepoIds: SyncCoordinatorService.allDeletedRepoIds,
            deletedRepoCanonicalKeys: SyncCoordinatorService.allDeletedRepoKeys,
            deletedFolderIds: SyncCoordinatorService.allDeletedFolderIds,
            deletedFolderNames: SyncCoordinatorService.allDeletedFolderNames,
            userProfile: localProfile,
            appSettings: localSettings
        )

        sendPacket(.payload(freshPayload))
    }

    private func sendPacket(_ packet: PeerPacket, to specificPeer: MCPeerID? = nil) {
        guard let session = session else { return }
        let targets = specificPeer != nil ? [specificPeer!] : session.connectedPeers
        guard !targets.isEmpty else { return }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(packet) else { return }

        do {
            try session.send(data, toPeers: targets, with: .reliable)
        } catch {
            print("Notice: [LocalPeerSync] Send error: \(error.localizedDescription)")
        }
    }

    // MARK: - Process Incoming Packet
    fileprivate func handleIncomingData(_ data: Data, from peer: MCPeerID) {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        guard let packet = try? decoder.decode(PeerPacket.self, from: data) else { return }

        switch packet {
        case .payload(let payload):
            if let ctx = self.modelContext {
                let counts = SyncCoordinatorService.shared.mergeRemotePayload(payload, in: ctx)
                self.lastPeerSyncDate = Date()
                let details = (counts.inserted > 0 || counts.updated > 0) ? " (+\(counts.inserted), \(counts.updated) αλλαγές)" : ""
                self.statusText = "Συγχρονίστηκε άμεσα από \(payload.deviceName)\(details)"
                // Note: Do NOT broadcast back to peer! The peer already has this state.
            }
        }
    }

    fileprivate func updatePeerList() {
        self.connectedPeers = session.connectedPeers
        if connectedPeers.isEmpty {
            self.statusText = "Αναζήτηση συσκευών ProgList στο τοπικό δίκτυο..."
        } else {
            let names = connectedPeers.map { $0.displayName }.joined(separator: ", ")
            self.statusText = "Συνδεδεμένο σε πραγματικό χρόνο με: \(names)"
        }
    }

    fileprivate func onPeerConnected(_ peer: MCPeerID) {
        updatePeerList()
        // Send our latest state so peer syncs immediately
        if let ctx = modelContext {
            broadcastCurrentState(context: ctx)
        }
    }
}

// MARK: - MCSessionDelegate
extension LocalPeerSyncService: MCSessionDelegate {
    public nonisolated func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        Task { @MainActor in
            switch state {
            case .connected:
                LocalPeerSyncService.shared.onPeerConnected(peerID)
            case .notConnected, .connecting:
                LocalPeerSyncService.shared.updatePeerList()
            @unknown default:
                break
            }
        }
    }

    public nonisolated func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        Task { @MainActor in
            LocalPeerSyncService.shared.handleIncomingData(data, from: peerID)
        }
    }

    public nonisolated func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}

    public nonisolated func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {}

    public nonisolated func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}

// MARK: - MCNearbyServiceAdvertiserDelegate
extension LocalPeerSyncService: MCNearbyServiceAdvertiserDelegate {
    public nonisolated func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        Task { @MainActor in
            // Security Verification: Require valid authentication hash matching local user account
            guard let context = context,
                  let receivedHash = String(data: context, encoding: .utf8),
                  receivedHash == LocalPeerSyncService.shared.currentUserHash else {
                print("⚠️ [LocalPeerSync] Blocked unauthenticated connection attempt from peer: \(peerID.displayName)")
                invitationHandler(false, nil)
                return
            }

            // Accept verified peer over encrypted TLS session
            invitationHandler(true, LocalPeerSyncService.shared.session)
        }
    }

    public nonisolated func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: Error) {
        print("Notice: [LocalPeerSync] Advertiser error: \(error.localizedDescription)")
    }
}

// MARK: - MCNearbyServiceBrowserDelegate
extension LocalPeerSyncService: MCNearbyServiceBrowserDelegate {
    public nonisolated func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String : String]?) {
        Task { @MainActor in
            // Security Verification: Only invite peers that broadcast matching userHash
            guard let info = info,
                  let peerHash = info["userHash"],
                  peerHash == LocalPeerSyncService.shared.currentUserHash else {
                print("Notice: [LocalPeerSync] Ignoring unverified or foreign peer: \(peerID.displayName)")
                return
            }

            guard let session = LocalPeerSyncService.shared.session else { return }
            if !session.connectedPeers.contains(peerID) {
                let authContext = LocalPeerSyncService.shared.currentUserHash.data(using: .utf8)
                browser.invitePeer(peerID, to: session, withContext: authContext, timeout: 10)
            }
        }
    }

    public nonisolated func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        Task { @MainActor in
            LocalPeerSyncService.shared.updatePeerList()
        }
    }

    public nonisolated func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {
        print("Notice: [LocalPeerSync] Browser error: \(error.localizedDescription)")
    }
}
