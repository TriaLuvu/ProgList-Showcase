//
//  AppThemeHelper.swift
//  ProgList
//

import SwiftUI

#if os(iOS)
import UIKit
#endif

// MARK: - Device Color Scheme Environment Key
private struct DeviceColorSchemeKey: EnvironmentKey {
    static let defaultValue: ColorScheme = .light
}

extension EnvironmentValues {
    public var deviceColorScheme: ColorScheme {
        get { self[DeviceColorSchemeKey.self] }
        set { self[DeviceColorSchemeKey.self] = newValue }
    }
}

public enum AppThemeHelper {
    public static var selectedColorScheme: ColorScheme? {
        let style = UserDefaults.standard.string(forKey: "appColorScheme") ?? "system"
        switch style {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    /// Returns the true physical OS / device theme (Dark vs Light),
    /// completely independent of any internal in-app override.
    public static var isDeviceDarkMode: Bool {
        #if os(macOS)
        if let style = CFPreferencesCopyAppValue("AppleInterfaceStyle" as CFString, kCFPreferencesAnyApplication) as? String {
            return style.caseInsensitiveCompare("dark") == .orderedSame
        }
        return NSApplication.shared.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        #elseif os(iOS)
        for scene in UIApplication.shared.connectedScenes {
            if let windowScene = scene as? UIWindowScene {
                let sceneStyle = windowScene.traitCollection.userInterfaceStyle
                if sceneStyle == .dark { return true }
                if sceneStyle == .light { return false }
                for window in windowScene.windows {
                    let winStyle = window.traitCollection.userInterfaceStyle
                    if winStyle == .dark { return true }
                    if winStyle == .light { return false }
                }
            }
        }
        return UITraitCollection.current.userInterfaceStyle == .dark
        #else
        return false
        #endif
    }

    #if os(macOS)
    private static var isObservingSystemAppearance = false

    public static func startObservingSystemAppearance() {
        guard !isObservingSystemAppearance else { return }
        isObservingSystemAppearance = true
        DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("AppleInterfaceThemeChangedNotification"),
            object: nil,
            queue: .main
        ) { _ in
            NotificationCenter.default.post(name: Notification.Name("ProgListSystemAppearanceChanged"), object: nil)
        }
    }
    #endif

    public static func applyStyle(_ style: String) {
        // App styling is driven by SwiftUI's .environment(\.colorScheme, ...).
        // UIWindow.overrideUserInterfaceStyle is left untouched (.unspecified)
        // so the underlying device trait collection remains 100% authentic.
    }
}
