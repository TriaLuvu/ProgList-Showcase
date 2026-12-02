//
//  BrandLogos.swift
//  ProgList
//

import SwiftUI

/// Vector-drawn official 4-color Google "G" logo
public struct GoogleLogoView: View {
    public var size: CGFloat

    public init(size: CGFloat = 20) {
        self.size = size
    }

    public var body: some View {
        Canvas { context, canvasSize in
            let s = canvasSize.width / 24.0

            // 1. Red (Top)
            var red = Path()
            red.move(to: CGPoint(x: 12.0 * s, y: 4.75 * s))
            red.addCurve(to: CGPoint(x: 16.6 * s, y: 6.55 * s), control1: CGPoint(x: 13.77 * s, y: 4.75 * s), control2: CGPoint(x: 15.35 * s, y: 5.36 * s))
            red.addLine(to: CGPoint(x: 20.02 * s, y: 3.13 * s))
            red.addCurve(to: CGPoint(x: 12.0 * s, y: 0.0 * s), control1: CGPoint(x: 17.95 * s, y: 1.19 * s), control2: CGPoint(x: 15.24 * s, y: 0.0 * s))
            red.addCurve(to: CGPoint(x: 1.25 * s, y: 6.58 * s), control1: CGPoint(x: 7.33 * s, y: 0.0 * s), control2: CGPoint(x: 3.26 * s, y: 2.64 * s))
            red.addLine(to: CGPoint(x: 5.28 * s, y: 9.73 * s))
            red.addCurve(to: CGPoint(x: 12.0 * s, y: 4.75 * s), control1: CGPoint(x: 6.23 * s, y: 6.9 * s), control2: CGPoint(x: 8.88 * s, y: 4.75 * s))
            red.closeSubpath()
            context.fill(red, with: .color(Color(red: 234/255, green: 67/255, blue: 53/255)))

            // 2. Yellow (Left)
            var yellow = Path()
            yellow.move(to: CGPoint(x: 5.28 * s, y: 14.27 * s))
            yellow.addCurve(to: CGPoint(x: 4.9 * s, y: 12.0 * s), control1: CGPoint(x: 5.03 * s, y: 13.55 * s), control2: CGPoint(x: 4.9 * s, y: 12.78 * s))
            yellow.addCurve(to: CGPoint(x: 5.28 * s, y: 9.73 * s), control1: CGPoint(x: 4.9 * s, y: 11.22 * s), control2: CGPoint(x: 5.03 * s, y: 10.45 * s))
            yellow.addLine(to: CGPoint(x: 1.25 * s, y: 6.58 * s))
            yellow.addCurve(to: CGPoint(x: 0.0 * s, y: 12.0 * s), control1: CGPoint(x: 0.45 * s, y: 8.18 * s), control2: CGPoint(x: 0.0 * s, y: 10.03 * s))
            yellow.addCurve(to: CGPoint(x: 1.25 * s, y: 17.42 * s), control1: CGPoint(x: 0.0 * s, y: 13.97 * s), control2: CGPoint(x: 0.45 * s, y: 15.82 * s))
            yellow.addLine(to: CGPoint(x: 5.28 * s, y: 14.27 * s))
            yellow.closeSubpath()
            context.fill(yellow, with: .color(Color(red: 251/255, green: 188/255, blue: 5/255)))

            // 3. Green (Bottom)
            var green = Path()
            green.move(to: CGPoint(x: 12.0 * s, y: 24.0 * s))
            green.addCurve(to: CGPoint(x: 19.93 * s, y: 21.09 * s), control1: CGPoint(x: 15.24 * s, y: 24.0 * s), control2: CGPoint(x: 17.95 * s, y: 22.92 * s))
            green.addLine(to: CGPoint(x: 16.05 * s, y: 18.04 * s))
            green.addCurve(to: CGPoint(x: 12.0 * s, y: 19.2 * s), control1: CGPoint(x: 14.97 * s, y: 18.76 * s), control2: CGPoint(x: 13.6 * s, y: 19.2 * s))
            green.addCurve(to: CGPoint(x: 5.28 * s, y: 14.27 * s), control1: CGPoint(x: 8.88 * s, y: 19.2 * s), control2: CGPoint(x: 6.23 * s, y: 17.1 * s))
            green.addLine(to: CGPoint(x: 1.25 * s, y: 17.42 * s))
            green.addCurve(to: CGPoint(x: 12.0 * s, y: 24.0 * s), control1: CGPoint(x: 3.26 * s, y: 21.36 * s), control2: CGPoint(x: 7.33 * s, y: 24.0 * s))
            green.closeSubpath()
            context.fill(green, with: .color(Color(red: 52/255, green: 168/255, blue: 83/255)))

            // 4. Blue (Right & Center)
            var blue = Path()
            blue.move(to: CGPoint(x: 23.75 * s, y: 12.27 * s))
            blue.addCurve(to: CGPoint(x: 23.56 * s, y: 10.2 * s), control1: CGPoint(x: 23.75 * s, y: 11.57 * s), control2: CGPoint(x: 23.69 * s, y: 10.87 * s))
            blue.addLine(to: CGPoint(x: 12.0 * s, y: 10.2 * s))
            blue.addLine(to: CGPoint(x: 12.0 * s, y: 14.71 * s))
            blue.addLine(to: CGPoint(x: 18.6 * s, y: 14.71 * s))
            blue.addCurve(to: CGPoint(x: 16.2 * s, y: 18.39 * s), control1: CGPoint(x: 18.31 * s, y: 16.23 * s), control2: CGPoint(x: 17.46 * s, y: 17.53 * s))
            blue.addLine(to: CGPoint(x: 20.08 * s, y: 21.44 * s))
            blue.addCurve(to: CGPoint(x: 23.75 * s, y: 12.27 * s), control1: CGPoint(x: 22.35 * s, y: 19.35 * s), control2: CGPoint(x: 23.75 * s, y: 16.27 * s))
            blue.closeSubpath()
            context.fill(blue, with: .color(Color(red: 66/255, green: 133/255, blue: 244/255)))
        }
        .frame(width: size, height: size)
    }
}

/// Vector-drawn official GitHub Octocat logo
public struct GitHubLogoView: View {
    public var size: CGFloat
    public var color: Color

    public init(size: CGFloat = 20, color: Color = .primary) {
        self.size = size
        self.color = color
    }

    public var body: some View {
        GitHubLogoShape()
            .fill(color)
            .frame(width: size, height: size)
    }
}
