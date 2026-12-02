//
//  AppIconManager.swift
//  ProgList
//
//  Created for ProgList.
//

import SwiftUI
import Combine
#if canImport(UIKit)
import UIKit
#endif
#if canImport(AppKit)
import AppKit
#endif

public enum AppIconTheme: String, CaseIterable, Identifiable {
    case classic = "classic"
    case cobalt = "cobalt"
    case matrix = "matrix"
    case purple = "purple"
    case carbon = "carbon"
    case checkmark = "checkmark"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .classic: return "Classic Amber"
        case .cobalt: return "Developer Cobalt"
        case .matrix: return "Neon Matrix"
        case .purple: return "Royal Purple"
        case .carbon: return "Carbon Stealth"
        case .checkmark: return "Liquid Checkmark"
        }
    }

    public var subtitle: String {
        switch self {
        case .classic: return "Apple Pages Heritage"
        case .cobalt: return "Apple Royal Blue & Cyan"
        case .matrix: return "Terminal Emerald Hacker"
        case .purple: return "Swift & Synthwave"
        case .carbon: return "Monochrome Minimalist"
        case .checkmark: return "Developer Verification"
        }
    }

    public var appIconSetName: String {
        switch self {
        case .classic: return "AppIcon"
        case .cobalt: return "AppIcon-Cobalt"
        case .matrix: return "AppIcon-Matrix"
        case .purple: return "AppIcon-Purple"
        case .carbon: return "AppIcon-Carbon"
        case .checkmark: return "AppIcon-Checkmark"
        }
    }

    public func previewImageName(isDark: Bool) -> String {
        "IconPreview-\(rawValue)-\(isDark ? "dark" : "light")"
    }

    public var previewImageName: String {
        "IconPreview-\(rawValue)"
    }
}

public final class AppIconManager: ObservableObject {
    public static let shared = AppIconManager()

    @Published public private(set) var currentTheme: AppIconTheme
    public var isChangingIcon: Bool = false

    private let storageKey = "appIconTheme"

    private init() {
        let savedRaw = UserDefaults.standard.string(forKey: storageKey) ?? AppIconTheme.classic.rawValue
        self.currentTheme = AppIconTheme(rawValue: savedRaw) ?? .classic

        #if os(iOS)
        UIViewController.enableIconAlertSuppression()
        #endif
    }

    public func setIcon(to theme: AppIconTheme) {
        #if os(iOS)
        guard UIApplication.shared.supportsAlternateIcons else {
            self.applyThemeLocally(theme)
            return
        }

        let targetName: String? = (theme == .classic) ? nil : theme.appIconSetName

        guard UIApplication.shared.alternateIconName != targetName else {
            applyThemeLocally(theme)
            return
        }

        self.isChangingIcon = true

        // 1. Revolut-style present & dismiss trick:
        // Puts the view controller into transition so UIKit automatically aborts the system alert
        if let topVC = self.getTopViewController() {
            let tempVC = UIViewController()
            tempVC.view.backgroundColor = .clear
            tempVC.modalPresentationStyle = .overFullScreen

            topVC.present(tempVC, animated: false) {
                tempVC.dismiss(animated: false, completion: nil)
            }
        }

        // 2. Call system icon change
        UIApplication.shared.setAlternateIconName(targetName) { [weak self] error in
            DispatchQueue.main.async {
                if let error = error {
                    print("[AppIconManager] Alternate icon error: \(error.localizedDescription)")
                }
                self?.applyThemeLocally(theme)
                
                // Keep suppression active for a moment to absorb any delayed springboard event
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    self?.isChangingIcon = false
                }
            }
        }

        #elseif os(macOS)
        if theme == .classic {
            NSApplication.shared.applicationIconImage = nil
        } else {
            let previewName = theme.previewImageName(isDark: AppThemeHelper.isDeviceDarkMode)
            if let img = NSImage(named: previewName) ?? NSImage(named: theme.previewImageName) {
                NSApplication.shared.applicationIconImage = img
            }
        }
        applyThemeLocally(theme)

        #else
        applyThemeLocally(theme)
        #endif
    }

    #if os(iOS)
    private func getTopViewController() -> UIViewController? {
        guard let windowScene = (UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive })
            ?? UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first) else {
            return nil
        }
        guard let root = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController
            ?? windowScene.windows.first?.rootViewController else {
            return nil
        }
        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        return top
    }
    #endif

    private func applyThemeLocally(_ theme: AppIconTheme) {
        currentTheme = theme
        UserDefaults.standard.set(theme.rawValue, forKey: storageKey)
    }
}

#if os(iOS)
// MARK: - Method Swizzling for Alert Suppression (Revolut pattern)
extension UIViewController {
    private static var hasSwizzled = false

    static func enableIconAlertSuppression() {
        guard !hasSwizzled else { return }
        hasSwizzled = true

        let originalSelector = #selector(UIViewController.present(_:animated:completion:))
        let swizzledSelector = #selector(UIViewController.proglist_suppressed_present(_:animated:completion:))

        guard let orig = class_getInstanceMethod(UIViewController.self, originalSelector),
              let swiz = class_getInstanceMethod(UIViewController.self, swizzledSelector) else {
            return
        }

        method_exchangeImplementations(orig, swiz)
    }

    @objc private func proglist_suppressed_present(_ vc: UIViewController, animated flag: Bool, completion: (() -> Void)? = nil) {
        if let alert = vc as? UIAlertController {
            // Check if alert is the system icon change confirmation
            let isIconChangeActive = AppIconManager.shared.isChangingIcon
            let messageMatches = alert.message?.contains("icon") == true || alert.message?.contains("ProgList") == true
            let titleMatches = alert.title?.contains("icon") == true || alert.title?.contains("ProgList") == true

            if isIconChangeActive || messageMatches || titleMatches {
                // Drop the alert silently!
                completion?()
                return
            }
        }
        proglist_suppressed_present(vc, animated: flag, completion: completion)
    }
}
#endif
