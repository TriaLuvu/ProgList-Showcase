//
//  ThemeExtensions.swift
//  ProgList
//

import SwiftUI

extension Color {
    public static var adaptiveCardBackground: Color {
        let style = UserDefaults.standard.string(forKey: "appColorScheme") ?? "system"
        if style == "dark" {
            return Color(red: 28/255, green: 28/255, blue: 30/255)
        } else if style == "light" {
            return Color(red: 245/255, green: 245/255, blue: 247/255)
        }
        #if os(iOS)
        return Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(red: 28/255, green: 28/255, blue: 30/255, alpha: 1.0)
                : UIColor(red: 245/255, green: 245/255, blue: 247/255, alpha: 1.0)
        })
        #else
        return Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(red: 28/255, green: 28/255, blue: 30/255, alpha: 1.0)
                : NSColor(red: 245/255, green: 245/255, blue: 247/255, alpha: 1.0)
        }))
        #endif
    }

    public static var adaptiveBackground: Color {
        let style = UserDefaults.standard.string(forKey: "appColorScheme") ?? "system"
        if style == "dark" {
            return Color.black
        } else if style == "light" {
            #if os(iOS)
            return Color(uiColor: .systemGroupedBackground)
            #else
            return Color(white: 0.98)
            #endif
        }
        #if os(iOS)
        return Color(uiColor: .systemBackground)
        #else
        return Color(nsColor: .windowBackgroundColor)
        #endif
    }

    public static var adaptiveCardBorder: Color {
        let style = UserDefaults.standard.string(forKey: "appColorScheme") ?? "system"
        if style == "dark" {
            return Color.white.opacity(0.12)
        } else if style == "light" {
            return Color.black.opacity(0.06)
        }
        #if os(iOS)
        return Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(white: 1.0, alpha: 0.12)
                : UIColor(white: 0.0, alpha: 0.06)
        })
        #else
        return Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(white: 1.0, alpha: 0.12)
                : NSColor(white: 0.0, alpha: 0.06)
        }))
        #endif
    }
}
