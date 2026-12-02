//
//  SideMenuView.swift
//  ProgList
//

import SwiftUI
import SwiftData
#if os(iOS)
import UIKit
#endif

public enum SideMenuRoute: Hashable {
    case account
    case gitHubProjectsPanel
    case gitHubRepos(accountOwner: String? = nil)
    case gitHubSettings
    case gitHubAccountDetail(GitHubAccount)
    case appearance
    case info
}

public typealias SideMenuDestination = SideMenuRoute

public struct SideMenuView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var savedRepos: [ProjectRepo]

    @AppStorage("userFullName") private var fullName: String = ""
    @AppStorage("userHandle") private var userHandle: String = ""
    @AppStorage("userAvatarColorHex") private var avatarColorHex: String = "blue"
    @AppStorage("userAvatarImageData") private var customAvatarData: Data = Data()

    @Bindable private var gitHubService = GitHubService.shared

    @Binding var isAtRoot: Bool
    @State private var navigationPath: [SideMenuRoute] = []
    @State private var lastPopTime: Date = Date.distantPast

    let onSelectDestination: ((SideMenuDestination) -> Void)?
    let onClose: (() -> Void)?
    let onSignOut: () -> Void

    public init(
        isAtRoot: Binding<Bool> = .constant(true),
        onSelectDestination: ((SideMenuDestination) -> Void)? = nil,
        onClose: (() -> Void)? = nil,
        onSignOut: @escaping () -> Void = {}
    ) {
        self._isAtRoot = isAtRoot
        self.onSelectDestination = onSelectDestination
        self.onClose = onClose
        self.onSignOut = onSignOut
    }

    private func navigate(to route: SideMenuRoute) {
        isAtRoot = false
        navigationPath.append(route)
    }

    private func popRoute() {
        guard !navigationPath.isEmpty else { return }
        let now = Date()
        guard now.timeIntervalSince(lastPopTime) > 0.35 else { return }
        lastPopTime = now
        withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
            _ = navigationPath.removeLast()
            if navigationPath.isEmpty {
                isAtRoot = true
            }
        }
    }

    private var reposCountBadgeText: String {
        let linked = savedRepos.filter({ !$0.isLocal && $0.isLinked })
        guard (gitHubService.isAuthenticated && !gitHubService.accounts.isEmpty) || !linked.isEmpty else {
            return "0/0"
        }
        var seen = Set<String>()
        var unique: [ProjectRepo] = []
        for p in linked {
            let key = p.canonicalKey
            if !seen.contains(key) {
                seen.insert(key)
                unique.append(p)
            }
        }
        let savedCount = unique.count
        let totalCount = max(gitHubService.userRepos.count, savedRepos.filter { !$0.isLocal }.count)
        return "\(savedCount)/\(totalCount)"
    }

    public var body: some View {
        NavigationStack(path: $navigationPath) {
            mainMenuView
                .navigationDestination(for: SideMenuRoute.self) { route in
                    Self.destinationView(for: route)
                        .simultaneousGesture(
                            DragGesture(minimumDistance: 20, coordinateSpace: .local)
                                .onEnded { value in
                                    let horizontal = value.translation.width
                                    let vertical = value.translation.height
                                    if horizontal > 50 && horizontal > abs(vertical) * 1.2 {
                                        popRoute()
                                    }
                                }
                        )
                }
        }
        .background(Color.clear)
        .simultaneousGesture(
            DragGesture(minimumDistance: 15, coordinateSpace: .local)
                .onEnded { value in
                    let horizontal = value.translation.width
                    let vertical = value.translation.height
                    // Detect slide right: horizontal drag from left to right
                    if horizontal > 50 && horizontal > abs(vertical) * 1.2 {
                        popRoute()
                    }
                }
        )
        .onChange(of: navigationPath) { _, newPath in
            let atRoot = newPath.isEmpty
            if isAtRoot != atRoot {
                isAtRoot = atRoot
            }
        }
        .onAppear {
            isAtRoot = navigationPath.isEmpty
        }
    }

    private var mainMenuView: some View {
        GeometryReader { geometry in
            let menuWidth = min(geometry.size.width * 0.84, 350)

            HStack(spacing: 0) {
                // 1. Root Menu Drawer (Left Side: width 350)
                VStack(spacing: 0) {
                    // Header: Profile Summary
                    VStack(spacing: 12) {
                        HStack(spacing: 14) {
                            UserAvatarView(
                                size: 54,
                                fullName: fullName,
                                colorHex: avatarColorHex,
                                customImageData: customAvatarData
                            )

                            VStack(alignment: .leading, spacing: 2) {
                                Text(fullName.isEmpty ? "Χρήστης ProgList" : fullName)
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .lineLimit(1)

                                if !userHandle.isEmpty {
                                    Text("@\(userHandle)")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                } else {
                                    Text("Developer")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                            }

                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 16)

                        Divider()
                            .padding(.top, 8)
                    }

                    // Menu Items List
                    List {
                        Section(header: Text(gitHubService.isAuthenticated ? "Προφίλ & Repositories" : "Προφίλ").font(.caption).fontWeight(.bold)) {
                            Button {
                                navigate(to: .account)
                            } label: {
                                HStack {
                                    Label("Λογαριασμός", systemImage: "person.crop.circle.fill")
                                        .foregroundColor(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if gitHubService.isAuthenticated || !savedRepos.filter({ !$0.isLocal && $0.isLinked }).isEmpty {
                                Button {
                                    navigate(to: .gitHubProjectsPanel)
                                } label: {
                                    HStack(spacing: 12) {
                                        GitHubLogoShape()
                                            .fill(Color.primary)
                                            .frame(width: 18, height: 18)

                                        Text("GitHub Projects Panel")
                                            .foregroundColor(.primary)

                                        Spacer()

                                        Text(reposCountBadgeText)
                                            .font(.caption2)
                                            .fontWeight(.bold)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.secondary.opacity(0.12))
                                            .foregroundColor(.secondary)
                                            .clipShape(Capsule())

                                        Image(systemName: "chevron.right")
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Section(header: Text("Εμφάνιση & Πληροφορίες").font(.caption).fontWeight(.bold)) {
                            Button {
                                navigate(to: .appearance)
                            } label: {
                                HStack {
                                    Label("Εμφάνιση & Θέματα", systemImage: "paintpalette.fill")
                                        .foregroundColor(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                navigate(to: .info)
                            } label: {
                                HStack {
                                    Label("Σχετικά με το ProgList", systemImage: "info.circle.fill")
                                        .foregroundColor(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }

                        Section {
                            Button(role: .destructive) {
                                onSignOut()
                                if let onClose = onClose {
                                    onClose()
                                } else {
                                    dismiss()
                                }
                            } label: {
                                Label("Αποσύνδεση", systemImage: "rectangle.portrait.and.arrow.right")
                                    .foregroundColor(.red)
                            }
                        }
                    }
                    #if os(iOS)
                    .listStyle(.insetGrouped)
                    #else
                    .listStyle(.automatic)
                    #endif
                }
                .frame(width: menuWidth)
                .frame(maxHeight: .infinity)
                #if os(iOS)
                .background(Color(uiColor: .systemBackground))
                #else
                .background(Color(nsColor: .windowBackgroundColor))
                #endif
                .shadow(color: Color.black.opacity(0.3), radius: 12, x: 6, y: 0)

                // 2. Dimmed Space on the right ("το κενό που έχει")
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if let onClose = onClose {
                            onClose()
                        } else {
                            dismiss()
                        }
                    }
            }
        }
        .background(ClearBackgroundView())
        .navigationTitle("Μενού")
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }

    @ViewBuilder
    public static func destinationView(for route: SideMenuRoute) -> some View {
        Group {
            switch route {
            case .account:
                AccountSettingsView()
                    .navigationTitle("Λογαριασμός")
            case .gitHubProjectsPanel:
                GitHubProjectsPanelView()
            case .gitHubRepos(let owner):
                GitHubRepositoriesView(accountOwner: owner, isPushed: true, isModalSheet: false)
                    .navigationTitle("GitHub Repositories")
            case .gitHubSettings:
                GitHubView()
                    .navigationTitle("Ρυθμίσεις & AI Export")
            case .gitHubAccountDetail(let account):
                GitHubAccountDetailSettingsView(account: account)
            case .appearance:
                AppearanceSettingsView()
                    .navigationTitle("Εμφάνιση & Θέματα")
            case .info:
                InfoAboutView()
                    .navigationTitle("Πληροφορίες")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        #if os(iOS)
        .background(Color(uiColor: .systemGroupedBackground))
        #else
        .background(Color(nsColor: .windowBackgroundColor))
        #endif
    }
}

#Preview {
    SideMenuView()
}

// MARK: - Transparent UIKit Background Helper for NavigationStack Root
#if os(iOS)
public struct ClearBackgroundView: UIViewRepresentable {
    public init() {}

    public func makeUIView(context: Context) -> ClearUIView {
        ClearUIView()
    }

    public func updateUIView(_ uiView: ClearUIView, context: Context) {
        uiView.clearHierarchy()
    }
}

public final class ClearUIView: UIView {
    override public func didMoveToWindow() {
        super.didMoveToWindow()
        clearHierarchy()
    }

    override public func didMoveToSuperview() {
        super.didMoveToSuperview()
        clearHierarchy()
    }

    override public func layoutSubviews() {
        super.layoutSubviews()
        clearHierarchy()
    }

    public func clearHierarchy() {
        self.backgroundColor = .clear
        var current: UIView? = self.superview
        while let v = current {
            v.backgroundColor = .clear
            current = v.superview
        }
        var responder: UIResponder? = self
        while let r = responder {
            if let vc = r as? UIViewController {
                vc.view.backgroundColor = .clear
            }
            responder = r.next
        }
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.backgroundColor = .clear
            var c: UIView? = self.superview
            while let v = c {
                v.backgroundColor = .clear
                c = v.superview
            }
            var resp: UIResponder? = self
            while let r = resp {
                if let vc = r as? UIViewController {
                    vc.view.backgroundColor = .clear
                }
                resp = r.next
            }
        }
    }
}
#else
public struct ClearBackgroundView: View {
    public init() {}
    public var body: some View {
        Color.clear
    }
}
#endif

