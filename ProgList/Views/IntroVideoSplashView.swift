//
//  IntroVideoSplashView.swift
//  ProgList
//
//  Created for ProgList intro splash video.
//

import SwiftUI
import AVFoundation

#if os(iOS)
import UIKit

/// Custom UIView holding AVPlayerLayer for seamless borderless playback on iOS
final class UIVideoSplashContainerView: UIView {
    var playerLayer: AVPlayerLayer?

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        playerLayer?.frame = bounds
        CATransaction.commit()
    }
}

struct VideoSplashPlayerLayerRepresentable: UIViewRepresentable {
    let player: AVPlayer
    var videoGravity: AVLayerVideoGravity = .resizeAspectFill

    func makeUIView(context: Context) -> UIVideoSplashContainerView {
        let view = UIVideoSplashContainerView()
        view.backgroundColor = .clear

        let layer = AVPlayerLayer(player: player)
        layer.videoGravity = videoGravity
        layer.frame = view.bounds
        view.layer.addSublayer(layer)
        view.playerLayer = layer

        return view
    }

    func updateUIView(_ uiView: UIVideoSplashContainerView, context: Context) {
        uiView.playerLayer?.player = player
        uiView.playerLayer?.videoGravity = videoGravity
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        uiView.playerLayer?.frame = uiView.bounds
        CATransaction.commit()
    }
}

#elseif os(macOS)
import AppKit
import AVKit

/// Native AVPlayerView representable on macOS for rock-solid playback without controls
struct VideoSplashPlayerLayerRepresentable: NSViewRepresentable {
    let player: AVPlayer
    var videoGravity: AVLayerVideoGravity = .resizeAspectFill

    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView()
        view.player = player
        view.controlsStyle = .none
        view.videoGravity = videoGravity
        return view
    }

    func updateNSView(_ nsView: AVPlayerView, context: Context) {
        if nsView.player !== player {
            nsView.player = player
        }
        nsView.videoGravity = videoGravity
    }
}
#endif

public struct IntroVideoSplashView: View {
    @ObservedObject private var iconManager = AppIconManager.shared
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.deviceColorScheme) private var deviceColorScheme

    var onFinished: () -> Void

    @State private var player: AVPlayer?
    @State private var hasFinished: Bool = false
    @State private var currentVideoName: String = ""
    @State private var fallbackTask: Task<Void, Never>?
    @State private var endObserver: NSObjectProtocol?

    public init(onFinished: @escaping () -> Void) {
        self.onFinished = onFinished
    }

    private var isDarkMode: Bool {
        #if os(iOS)
        return deviceColorScheme == .dark || systemColorScheme == .dark || AppThemeHelper.isDeviceDarkMode
        #else
        return AppThemeHelper.isDeviceDarkMode
        #endif
    }

    private var currentLogoId: String {
        iconManager.currentTheme.rawValue
    }

    private var backgroundColor: Color {
        isDarkMode ? Color.black : Color.white
    }

    public var body: some View {
        GeometryReader { geometry in
            let isPortrait = geometry.size.height > geometry.size.width
            let theme = isDarkMode ? "dark" : "light"
            let orientation = isPortrait ? "portrait" : "landscape"
            let logo = currentLogoId
            let targetKey = "\(logo)-\(theme)-\(orientation)"

            ZStack {
                backgroundColor
                    .ignoresSafeArea()

                if let player = player {
                    VideoSplashPlayerLayerRepresentable(player: player, videoGravity: .resizeAspectFill)
                        .ignoresSafeArea()
                }
            }
            .contentShape(Rectangle())
            .onAppear {
                setupAndPlay(logo: logo, theme: theme, orientation: orientation)
            }
            .onChange(of: targetKey) { _, _ in
                if !hasFinished {
                    setupAndPlay(logo: logo, theme: theme, orientation: orientation)
                }
            }
            .onDisappear {
                cleanupPlayer()
            }
        }
        #if os(macOS)
        .toolbar(.hidden, for: .windowToolbar)
        #endif
    }

    private func resolveVideoURL(logo: String, theme: String, orientation: String) -> (url: URL, resolvedName: String)? {
        // 1. Specific logo with theme & orientation: ProgList-Splash-{logo}-{theme}-{orientation}.mp4
        let specificName = "ProgList-Splash-\(logo)-\(theme)-\(orientation)"
        if let url = Bundle.main.url(forResource: specificName, withExtension: "mp4") {
            return (url, specificName)
        }
        // 2. Generic with theme & orientation: ProgList-Splash-{theme}-{orientation}.mp4
        let genericName = "ProgList-Splash-\(theme)-\(orientation)"
        if let url = Bundle.main.url(forResource: genericName, withExtension: "mp4") {
            return (url, genericName)
        }
        // 3. Specific logo with portrait fallback: ProgList-Splash-{logo}-{theme}-portrait.mp4
        let fallbackSpecificPortrait = "ProgList-Splash-\(logo)-\(theme)-portrait"
        if let url = Bundle.main.url(forResource: fallbackSpecificPortrait, withExtension: "mp4") {
            return (url, fallbackSpecificPortrait)
        }
        // 4. Generic portrait fallback: ProgList-Splash-{theme}-portrait.mp4
        let fallbackGenericPortrait = "ProgList-Splash-\(theme)-portrait"
        if let url = Bundle.main.url(forResource: fallbackGenericPortrait, withExtension: "mp4") {
            return (url, fallbackGenericPortrait)
        }
        return nil
    }

    private func setupAndPlay(logo: String, theme: String, orientation: String) {
        guard let resolved = resolveVideoURL(logo: logo, theme: theme, orientation: orientation) else {
            print("Notice: Intro video for logo '\(logo)' [\(theme)-\(orientation)] not found in bundle. Skipping intro.")
            finishIntro()
            return
        }

        print("🎬 [IntroVideoSplashView] isDarkMode: \(isDarkMode), logo: \(logo), theme: \(theme), playing: \(resolved.resolvedName)")
        hasFinished = false
        currentVideoName = resolved.resolvedName

        cleanupPlayer()

        #if os(iOS)
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
        #endif

        let asset = AVURLAsset(url: resolved.url)
        let playerItem = AVPlayerItem(asset: asset)
        let newPlayer = AVPlayer(playerItem: playerItem)
        newPlayer.isMuted = true
        newPlayer.actionAtItemEnd = .none

        self.player = newPlayer

        // Listen for end of playback notification
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: playerItem,
            queue: .main
        ) { _ in
            finishIntro()
        }

        newPlayer.defaultRate = 1.25
        newPlayer.playImmediately(atRate: 1.25)

        // Fallback safety timeout: 3.0 seconds (~2.8s at 1.25x rate + buffer)
        fallbackTask?.cancel()
        fallbackTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            if !Task.isCancelled {
                finishIntro()
            }
        }
    }

    private func finishIntro() {
        guard !hasFinished else { return }
        hasFinished = true
        cleanupPlayer()
        onFinished()
    }

    private func cleanupPlayer() {
        fallbackTask?.cancel()
        fallbackTask = nil

        if let observer = endObserver {
            NotificationCenter.default.removeObserver(observer)
            endObserver = nil
        }

        player?.pause()
        player = nil
    }
}
