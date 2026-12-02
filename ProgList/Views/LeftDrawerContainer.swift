//
//  LeftDrawerContainer.swift
//  ProgList
//

import SwiftUI
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

public struct LeftDrawerContainer<Content: View, DrawerContent: View>: View {
    @Binding var isPresented: Bool
    @Binding var isAtMenuRoot: Bool
    @ViewBuilder let content: () -> Content
    @ViewBuilder let drawerContent: () -> DrawerContent

    @State private var dragOffset: CGFloat = 0

    private let drawerWidthFraction: CGFloat = 0.84
    private let maxDrawerWidth: CGFloat = 350

    public init(
        isPresented: Binding<Bool>,
        isAtMenuRoot: Binding<Bool> = .constant(true),
        @ViewBuilder content: @escaping () -> Content,
        @ViewBuilder drawerContent: @escaping () -> DrawerContent
    ) {
        self._isPresented = isPresented
        self._isAtMenuRoot = isAtMenuRoot
        self.content = content
        self.drawerContent = drawerContent
    }

    public var body: some View {
        GeometryReader { geometry in
            let drawerWidth = geometry.size.width
            let menuWidth = min(drawerWidth * drawerWidthFraction, maxDrawerWidth)

            // Calculate precise X offset:
            // When open: at 0, tracking negative drag (slide left to close)
            // When closed: at -menuWidth, tracking positive drag (slide right from left edge to open)
            let finalX: CGFloat = isPresented
                ? min(0, dragOffset)
                : -menuWidth + max(0, dragOffset)

            // Dimmed overlay opacity calculation:
            // Smoothly tracks from 0.0 to 0.40 proportionally with dragOffset
            let overlayOpacity: Double = {
                if isPresented {
                    return max(0, 0.40 * (1.0 + Double(dragOffset / menuWidth)))
                } else if dragOffset > 0 {
                    return min(0.40, max(0, 0.40 * Double(dragOffset / menuWidth)))
                } else {
                    return 0
                }
            }()

            ZStack(alignment: .leading) {
                // 1. Main Base View
                content()
                    .disabled(isPresented)

                // 2. Dimmed Background Overlay ("το κενό που έχει")
                Color.black.opacity(overlayOpacity)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .allowsHitTesting(isPresented)
                    .onTapGesture {
                        // Tapping the empty space ONLY dismisses to home if at root of menu!
                        guard isAtMenuRoot else { return }
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                            isPresented = false
                            dragOffset = 0
                        }
                    }

                // 3. Left-to-Right Side Drawer Panel
                drawerContent()
                    .frame(width: drawerWidth)
                    .frame(maxHeight: .infinity)
                    .background(Color.clear)
                    .offset(x: finalX)
                    .allowsHitTesting(isPresented || dragOffset > 0)
                    .ignoresSafeArea(edges: .vertical)
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 20, coordinateSpace: .global)
                    .onChanged { value in
                        if !isPresented {
                            // Slide from left edge towards the right:
                            // Touch down within 60 points of left edge, moving right horizontally
                            guard value.startLocation.x <= 60 else { return }
                            let isMovingRight = value.translation.width > 0
                            let isHorizontal = abs(value.translation.width) > abs(value.translation.height) * 0.7
                            if isMovingRight && isHorizontal {
                                dragOffset = min(menuWidth, value.translation.width)
                            }
                        } else {
                            if isAtMenuRoot {
                                // Slide left to close ONLY when at menu root
                                if value.translation.width < 0 {
                                    dragOffset = max(-menuWidth, min(0, value.translation.width))
                                }
                            } else {
                                // In a submenu: slide left does NOTHING!
                                dragOffset = 0
                            }
                        }
                    }
                    .onEnded { value in
                        let translation = value.translation.width
                        let velocity = value.predictedEndTranslation.width

                        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                            if !isPresented {
                                let isFromLeftEdge = value.startLocation.x <= 65
                                if isFromLeftEdge && (translation > 50 || velocity > 120) {
                                    isPresented = true
                                }
                            } else {
                                if isAtMenuRoot {
                                    if translation < -50 || velocity < -120 {
                                        isPresented = false
                                    }
                                }
                            }
                            dragOffset = 0
                        }
                    }
            )
        }
    }
}
