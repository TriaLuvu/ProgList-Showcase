//
//  UserAvatarView.swift
//  ProgList
//

import SwiftUI

public struct UserAvatarView: View {
    let size: CGFloat
    let fullName: String
    let colorHex: String
    let customImageData: Data

    public init(
        size: CGFloat = 36,
        fullName: String = "",
        colorHex: String = "blue",
        customImageData: Data = Data()
    ) {
        self.size = size
        self.fullName = fullName
        self.colorHex = colorHex
        self.customImageData = customImageData
    }

    public var body: some View {
        ZStack {
            if !customImageData.isEmpty,
               let platformImage = renderImage(from: customImageData) {
                platformImage
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: size, height: size)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(colorFromHex(colorHex).gradient)
                    .frame(width: size, height: size)

                Text(initials(from: fullName))
                    .font(.system(size: size * 0.38, weight: .bold))
                    .foregroundColor(.white)
            }
        }
    }

    private func renderImage(from data: Data) -> Image? {
        #if os(macOS)
        if let nsImage = NSImage(data: data) {
            return Image(nsImage: nsImage)
        }
        return nil
        #else
        if let uiImage = UIImage(data: data) {
            return Image(uiImage: uiImage)
        }
        return nil
        #endif
    }

    private func initials(from name: String) -> String {
        let parts = name.split(separator: " ")
        if parts.count >= 2 {
            let first = parts[0].prefix(1)
            let second = parts[1].prefix(1)
            return "\(first)\(second)".uppercased()
        } else if let first = parts.first?.prefix(2) {
            return String(first).uppercased()
        }
        return "PL"
    }

    private func colorFromHex(_ name: String) -> Color {
        switch name {
        case "purple": return .purple
        case "cyan": return .cyan
        case "orange": return .orange
        case "green": return .green
        case "pink": return .pink
        default: return .blue
        }
    }
}

#Preview {
    UserAvatarView(size: 60)
}
