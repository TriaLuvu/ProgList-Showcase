//
//  ContentView.swift
//  ProgList
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Bindable private var authManager = AuthSessionManager.shared
    @Bindable private var googleAuth = GoogleAuthService.shared
    @Bindable private var iCloudAuth = ICloudAuthService.shared
    @AppStorage("appColorScheme") private var appColorScheme: String = "system"
    @AppStorage("appLanguage") private var appLanguage: String = "system"
    @AppStorage("introVideoEnabled") private var introVideoEnabled: Bool = true
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var systemColorScheme
    @State private var isShowingSplash: Bool = true

    private var selectedColorScheme: ColorScheme? {
        AppThemeHelper.selectedColorScheme
    }

    private var effectiveAppColorScheme: ColorScheme {
        selectedColorScheme ?? systemColorScheme
    }

    private var appLocale: Locale {
        switch appLanguage {
        case "el": return Locale(identifier: "el")
        case "en": return Locale(identifier: "en")
        default: return Locale.autoupdatingCurrent
        }
    }

    var body: some View {
        Group {
            if introVideoEnabled && isShowingSplash {
                IntroVideoSplashView {
                    withAnimation(.easeOut(duration: 0.35)) {
                        isShowingSplash = false
                    }
                }
                .environment(\.colorScheme, systemColorScheme)
                .environment(\.deviceColorScheme, systemColorScheme)
                .transition(.opacity)
            } else {
                Group {
                    if authManager.isAuthenticated {
                        MainView()
                    } else {
                        LoginView()
                    }
                }
                .environment(\.colorScheme, effectiveAppColorScheme)
                .transition(.opacity)
            }
        }
        .environment(\.deviceColorScheme, systemColorScheme)
        .environment(\.locale, appLocale)
        .onChange(of: appColorScheme, initial: true) { _, newValue in
            AppThemeHelper.applyStyle(newValue)
        }
    }
}

#Preview("ContentView") {
    ContentView()
        .modelContainer(for: [ProgTask.self, ProjectRepo.self], inMemory: true)
}

#Preview("MainView Direct") {
    MainView()
        .modelContainer(for: [ProgTask.self, ProjectRepo.self], inMemory: true)
}

#Preview("LoginView Direct") {
    LoginView()
}
