//
//  AppleSignInButton.swift
//  ProgList
//
//  Created on 2026-10-20.
//

import SwiftUI
import AuthenticationServices

#if os(macOS)
import AppKit

/// Native AppKit wrapper for Apple's ASAuthorizationAppleIDButton
public struct NativeAppleIDButton: NSViewRepresentable {
    public typealias NSViewType = ASAuthorizationAppleIDButton

    public var type: ASAuthorizationAppleIDButton.ButtonType = .signIn
    public var style: ASAuthorizationAppleIDButton.Style = .black
    public var cornerRadius: CGFloat = 12
    public var onAction: () -> Void

    public init(
        type: ASAuthorizationAppleIDButton.ButtonType = .signIn,
        style: ASAuthorizationAppleIDButton.Style = .black,
        cornerRadius: CGFloat = 12,
        onAction: @escaping () -> Void
    ) {
        self.type = type
        self.style = style
        self.cornerRadius = cornerRadius
        self.onAction = onAction
    }

    public func makeNSView(context: Context) -> ASAuthorizationAppleIDButton {
        let button = ASAuthorizationAppleIDButton(authorizationButtonType: type, authorizationButtonStyle: style)
        button.cornerRadius = cornerRadius
        button.target = context.coordinator
        button.action = #selector(Coordinator.buttonTapped)
        return button
    }

    public func updateNSView(_ nsView: ASAuthorizationAppleIDButton, context: Context) {}

    public func makeCoordinator() -> Coordinator {
        Coordinator(onAction: onAction)
    }

    public class Coordinator: NSObject {
        let onAction: () -> Void
        init(onAction: @escaping () -> Void) {
            self.onAction = onAction
        }
        @objc func buttonTapped() {
            onAction()
        }
    }
}

#else
import UIKit

/// Native UIKit wrapper for Apple's ASAuthorizationAppleIDButton
public struct NativeAppleIDButton: UIViewRepresentable {
    public typealias UIViewType = ASAuthorizationAppleIDButton

    public var type: ASAuthorizationAppleIDButton.ButtonType = .signIn
    public var style: ASAuthorizationAppleIDButton.Style = .black
    public var cornerRadius: CGFloat = 12
    public var onAction: () -> Void

    public init(
        type: ASAuthorizationAppleIDButton.ButtonType = .signIn,
        style: ASAuthorizationAppleIDButton.Style = .black,
        cornerRadius: CGFloat = 12,
        onAction: @escaping () -> Void
    ) {
        self.type = type
        self.style = style
        self.cornerRadius = cornerRadius
        self.onAction = onAction
    }

    public func makeUIView(context: Context) -> ASAuthorizationAppleIDButton {
        let button = ASAuthorizationAppleIDButton(type: type, style: style)
        button.cornerRadius = cornerRadius
        button.addTarget(context.coordinator, action: #selector(Coordinator.buttonTapped), for: .touchUpInside)
        return button
    }

    public func updateUIView(_ uiView: ASAuthorizationAppleIDButton, context: Context) {}

    public func makeCoordinator() -> Coordinator {
        Coordinator(onAction: onAction)
    }

    public class Coordinator: NSObject {
        let onAction: () -> Void
        init(onAction: @escaping () -> Void) {
            self.onAction = onAction
        }
        @objc func buttonTapped() {
            onAction()
        }
    }
}
#endif
