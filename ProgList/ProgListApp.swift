//
//  ProgListApp.swift
//  ProgList
//

import SwiftUI
import SwiftData

#if os(macOS)
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}
#endif

@main
struct ProgListApp: App {
    #if os(macOS)
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    #endif

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            ProgTask.self,
            ProjectRepo.self,
            ProjectFolder.self,
        ])

        // Ensure Library/Application Support directory exists prior to SwiftData initialization
        if let appSupportURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            try? FileManager.default.createDirectory(at: appSupportURL, withIntermediateDirectories: true, attributes: nil)
        }

        // Try initializing SwiftData with CloudKit automatic synchronization
        let cloudConfig = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .automatic
        )

        do {
            return try ModelContainer(for: schema, configurations: [cloudConfig])
        } catch {
            print("Notice: SwiftData CloudKit sync unavailable (\(error.localizedDescription)). Falling back to local store...")
            let localConfig = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .none
            )

            do {
                return try ModelContainer(for: schema, configurations: [localConfig])
            } catch {
                print("Failed to initialize local ModelContainer (\(error)). Resetting store files...")
                let storeURL = localConfig.url
                let shmURL = storeURL.deletingPathExtension().appendingPathExtension("store-shm")
                let walURL = storeURL.deletingPathExtension().appendingPathExtension("store-wal")

                try? FileManager.default.removeItem(at: storeURL)
                try? FileManager.default.removeItem(at: shmURL)
                try? FileManager.default.removeItem(at: walURL)

                do {
                    return try ModelContainer(for: schema, configurations: [localConfig])
                } catch {
                    fatalError("Could not create ModelContainer after store reset: \(error)")
                }
            }
        }
    }()

    var body: some Scene {
        #if os(macOS)
        Window("ProgList", id: "mainWindow") {
            ContentView()
                .frame(minWidth: 850, minHeight: 550)
                .onOpenURL { url in
                    handleIncomingURL(url)
                }
                .handlesExternalEvents(preferring: Set(["*"]), allowing: Set(["*"]))
        }
        .modelContainer(sharedModelContainer)
        .defaultSize(width: 1100, height: 720)
        .commands {
            SidebarCommands()
            CommandGroup(replacing: .newItem) {
                Button("Νέα Εργασία") {
                    NotificationCenter.default.post(name: Notification.Name("AddNewTaskShortcut"), object: nil)
                }
                .keyboardShortcut("n", modifiers: [.command])

                Button("Νέο Local Project") {
                    NotificationCenter.default.post(name: Notification.Name("AddNewProjectShortcut"), object: nil)
                }
                .keyboardShortcut("n", modifiers: [.command, .shift])

                Divider()

                Button("Συγχρονισμός Τώρα") {
                    NotificationCenter.default.post(name: Notification.Name("SyncNowShortcut"), object: nil)
                }
                .keyboardShortcut("r", modifiers: [.command])
            }
            CommandGroup(after: .textEditing) {
                Divider()
                Button("Εύρεση Εργασιών...") {
                    NotificationCenter.default.post(name: Notification.Name("FocusSearchShortcut"), object: nil)
                }
                .keyboardShortcut("f", modifiers: [.command])
            }
        }
        #else
        WindowGroup {
            ContentView()
                .onOpenURL { url in
                    handleIncomingURL(url)
                }
        }
        .modelContainer(sharedModelContainer)
        #endif
    }

    private func handleIncomingURL(_ url: URL) {
        Task { @MainActor in
            #if os(macOS)
            // Ensure the application is activated and the primary window is frontmost
            NSApplication.shared.activate(ignoringOtherApps: true)
            // If any secondary or duplicate window was opened by the system, close it
            let windows = NSApplication.shared.windows.filter { $0.canBecomeKey && $0.isVisible }
            if windows.count > 1, let primary = windows.first {
                for extra in windows.dropFirst() {
                    extra.close()
                }
                primary.makeKeyAndOrderFront(nil)
            }
            #endif

            if url.scheme?.lowercased() == "proglist" {
                await GitHubOAuthService.shared.handleCallbackURL(url, context: sharedModelContainer.mainContext)
            }
        }
    }
}
