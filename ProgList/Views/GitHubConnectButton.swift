//
//  GitHubConnectButton.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct GitHubLogoShape: Shape {
    public func path(in rect: CGRect) -> Path {
        var path = Path()
        let scaleX = rect.width / 24.0
        let scaleY = rect.height / 24.0
        
        path.move(to: CGPoint(x: 12 * scaleX, y: 0 * scaleY))
        path.addCurve(to: CGPoint(x: 0, y: 12 * scaleY), control1: CGPoint(x: 5.37 * scaleX, y: 0), control2: CGPoint(x: 0, y: 5.37 * scaleY))
        path.addCurve(to: CGPoint(x: 8.205 * scaleX, y: 23.385 * scaleY), control1: CGPoint(x: 0, y: 17.31 * scaleY), control2: CGPoint(x: 3.435 * scaleX, y: 21.795 * scaleY))
        path.addLine(to: CGPoint(x: 9.03 * scaleX, y: 22.815 * scaleY))
        path.addLine(to: CGPoint(x: 9.015 * scaleX, y: 20.58 * scaleY))
        path.addCurve(to: CGPoint(x: 5.025 * scaleX, y: 18.345 * scaleY), control1: CGPoint(x: 6.0 * scaleX, y: 21.135 * scaleY), control2: CGPoint(x: 5.22 * scaleX, y: 19.845 * scaleY))
        path.addCurve(to: CGPoint(x: 3.795 * scaleX, y: 16.65 * scaleY), control1: CGPoint(x: 4.89 * scaleX, y: 18.0 * scaleY), control2: CGPoint(x: 4.305 * scaleX, y: 16.935 * scaleY))
        path.addCurve(to: CGPoint(x: 3.78 * scaleX, y: 15.855 * scaleY), control1: CGPoint(x: 3.375 * scaleX, y: 16.425 * scaleY), control2: CGPoint(x: 2.775 * scaleX, y: 15.87 * scaleY))
        path.addCurve(to: CGPoint(x: 5.625 * scaleX, y: 17.085 * scaleY), control1: CGPoint(x: 4.725 * scaleX, y: 15.84 * scaleY), control2: CGPoint(x: 5.4 * scaleX, y: 16.725 * scaleY))
        path.addCurve(to: CGPoint(x: 9.12 * scaleX, y: 18.075 * scaleY), control1: CGPoint(x: 6.705 * scaleX, y: 18.9 * scaleY), control2: CGPoint(x: 8.43 * scaleX, y: 18.39 * scaleY))
        path.addCurve(to: CGPoint(x: 9.885 * scaleX, y: 16.47 * scaleY), control1: CGPoint(x: 9.225 * scaleX, y: 17.295 * scaleY), control2: CGPoint(x: 9.54 * scaleX, y: 16.77 * scaleY))
        path.addCurve(to: CGPoint(x: 4.41 * scaleX, y: 10.545 * scaleY), control1: CGPoint(x: 7.215 * scaleX, y: 16.17 * scaleY), control2: CGPoint(x: 4.41 * scaleX, y: 15.135 * scaleY))
        path.addCurve(to: CGPoint(x: 5.64 * scaleX, y: 7.32 * scaleY), control1: CGPoint(x: 4.41 * scaleX, y: 9.24 * scaleY), control2: CGPoint(x: 4.875 * scaleX, y: 8.16 * scaleY))
        path.addCurve(to: CGPoint(x: 5.76 * scaleX, y: 4.14 * scaleY), control1: CGPoint(x: 5.52 * scaleX, y: 7.02 * scaleY), control2: CGPoint(x: 5.1 * scaleX, y: 5.79 * scaleY))
        path.addCurve(to: CGPoint(x: 9.06 * scaleX, y: 5.37 * scaleY), control1: CGPoint(x: 5.76 * scaleX, y: 4.14 * scaleY), control2: CGPoint(x: 6.765 * scaleX, y: 3.825 * scaleY))
        path.addCurve(to: CGPoint(x: 12.06 * scaleX, y: 4.965 * scaleY), control1: CGPoint(x: 10.02 * scaleX, y: 5.1 * scaleY), control2: CGPoint(x: 11.04 * scaleX, y: 4.965 * scaleY))
        path.addCurve(to: CGPoint(x: 15.06 * scaleX, y: 5.37 * scaleY), control1: CGPoint(x: 13.08 * scaleX, y: 4.965 * scaleY), control2: CGPoint(x: 14.1 * scaleX, y: 5.1 * scaleY))
        path.addCurve(to: CGPoint(x: 18.36 * scaleX, y: 4.14 * scaleY), control1: CGPoint(x: 17.355 * scaleX, y: 3.825 * scaleY), control2: CGPoint(x: 18.36 * scaleX, y: 4.14 * scaleY))
        path.addCurve(to: CGPoint(x: 18.48 * scaleX, y: 7.32 * scaleY), control1: CGPoint(x: 19.02 * scaleX, y: 5.79 * scaleY), control2: CGPoint(x: 18.6 * scaleX, y: 7.02 * scaleY))
        path.addCurve(to: CGPoint(x: 19.71 * scaleX, y: 10.545 * scaleY), control1: CGPoint(x: 20.245 * scaleX, y: 8.16 * scaleY), control2: CGPoint(x: 20.71 * scaleX, y: 9.24 * scaleY))
        path.addCurve(to: CGPoint(x: 14.235 * scaleX, y: 16.47 * scaleY), control1: CGPoint(x: 19.71 * scaleX, y: 15.15 * scaleY), control2: CGPoint(x: 16.905 * scaleX, y: 16.17 * scaleY))
        path.addCurve(to: CGPoint(x: 15.045 * scaleX, y: 18.69 * scaleY), control1: CGPoint(x: 14.67 * scaleX, y: 16.845 * scaleY), control2: CGPoint(x: 15.045 * scaleX, y: 17.565 * scaleY))
        path.addLine(to: CGPoint(x: 15.03 * scaleX, y: 21.99 * scaleY))
        path.addCurve(to: CGPoint(x: 15.855 * scaleX, y: 22.56 * scaleY), control1: CGPoint(x: 15.03 * scaleX, y: 22.305 * scaleY), control2: CGPoint(x: 15.255 * scaleX, y: 22.68 * scaleY))
        path.addCurve(to: CGPoint(x: 24.0 * scaleX, y: 12.0 * scaleY), control1: CGPoint(x: 20.565 * scaleX, y: 21.795 * scaleY), control2: CGPoint(x: 24.0 * scaleX, y: 17.31 * scaleY))
        path.addCurve(to: CGPoint(x: 12.0 * scaleX, y: 0), control1: CGPoint(x: 24.0 * scaleX, y: 5.37 * scaleY), control2: CGPoint(x: 18.63 * scaleX, y: 0))
        path.closeSubpath()
        
        return path
    }
}

public struct GitHubConnectButton: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @State private var showWebLoginSheet: Bool = false

    let title: String
    let onConnectTap: (() -> Void)?

    public init(title: String = "Connect to GitHub", onConnectTap: (() -> Void)? = nil) {
        self.title = title
        self.onConnectTap = onConnectTap
    }

    public var body: some View {
        Button {
            if let onConnectTap = onConnectTap {
                onConnectTap()
            } else {
                if GitHubOAuthService.shared.isConfigured {
                    GitHubOAuthService.shared.startOAuthFlow(context: modelContext)
                } else {
                    showWebLoginSheet = true
                }
            }
        } label: {
            HStack(spacing: 12) {
                GitHubLogoShape()
                    .fill(buttonTextColor)
                    .frame(width: 22, height: 22)

                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(buttonTextColor)

                Spacer()

                Image(systemName: "arrow.up.forward.app")
                    .font(.subheadline)
                    .foregroundColor(buttonTextColor.opacity(0.8))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(buttonBackgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .shadow(color: .black.opacity(0.12), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showWebLoginSheet) {
            GitHubWebLoginSheet()
        }
    }

    private var buttonBackgroundColor: Color {
        #if os(macOS)
        return colorScheme == .dark ? Color.white.opacity(0.15) : Color(nsColor: .labelColor)
        #else
        return colorScheme == .dark ? Color.white.opacity(0.15) : Color(uiColor: .label)
        #endif
    }

    private var buttonTextColor: Color {
        #if os(macOS)
        return colorScheme == .dark ? .white : Color(nsColor: .windowBackgroundColor)
        #else
        return colorScheme == .dark ? .white : Color(uiColor: .systemBackground)
        #endif
    }
}

#Preview {
    GitHubConnectButton(onConnectTap: {})
        .padding()
}
