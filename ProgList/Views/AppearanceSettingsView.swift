//
//  AppearanceSettingsView.swift
//  ProgList
//

import SwiftUI
import SwiftData

public struct AppearanceSettingsView: View {
    @AppStorage("appColorScheme") private var appColorScheme: String = "system"
    @AppStorage("appLanguage") private var appLanguage: String = "system"
    @AppStorage("introVideoEnabled") private var introVideoEnabled: Bool = true
    @State private var showingIntroPreview: Bool = false
    @ObservedObject private var iconManager = AppIconManager.shared
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var modelContext
    @Environment(\.deviceColorScheme) private var deviceColorScheme

    private var isDeviceDarkMode: Bool {
        #if os(iOS)
        return deviceColorScheme == .dark || AppThemeHelper.isDeviceDarkMode
        #else
        return AppThemeHelper.isDeviceDarkMode
        #endif
    }

    private var effectiveAppColorScheme: ColorScheme {
        if appColorScheme == "dark" {
            return .dark
        } else if appColorScheme == "light" {
            return .light
        } else {
            return isDeviceDarkMode ? .dark : .light
        }
    }

    public init() {}

    public var body: some View {
        Form {
            Section(header: Text("Γλώσσα Εφαρμογής")) {
                Picker("Γλώσσα", selection: $appLanguage) {
                    Text("Σύστημα").tag("system")
                    Text("Ελληνικά").tag("el")
                    Text("English").tag("en")
                }
                #if os(macOS)
                .pickerStyle(.segmented)
                #else
                .pickerStyle(.inline)
                #endif
            }

            Section(header: Text("Θέμα Εμφάνισης")) {
                Picker("Επιλογή Εμφάνισης", selection: $appColorScheme) {
                    Label("Σύστημα", systemImage: "macwindow").tag("system")
                    Label("Φωτεινό", systemImage: "sun.max.fill").tag("light")
                    Label("Σκοτεινό", systemImage: "moon.fill").tag("dark")
                }
                #if os(macOS)
                .pickerStyle(.segmented)
                #else
                .pickerStyle(.inline)
                #endif
            }

            Section(header: Text("Εισαγωγικό Βίντεο")) {
                Toggle("Αναπαραγωγή στην εκκίνηση", isOn: $introVideoEnabled)

                Button(action: {
                    withAnimation(.easeIn(duration: 0.2)) {
                        showingIntroPreview = true
                    }
                }) {
                    HStack {
                        Label("Προεπισκόπηση εισαγωγικού", systemImage: "play.circle.fill")
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }

            Section {
                ForEach(AppIconTheme.allCases) { theme in
                    Button(action: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            iconManager.setIcon(to: theme)
                        }
                    }) {
                        HStack(spacing: 16) {
                            Image(theme.previewImageName(isDark: isDeviceDarkMode))
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 52, height: 52)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .shadow(color: Color.black.opacity(0.14), radius: 4, x: 0, y: 2)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(iconManager.currentTheme == theme ? Color.accentColor : Color.clear, lineWidth: 2)
                                )
                                .animation(.easeInOut(duration: 0.2), value: isDeviceDarkMode)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(LocalizedStringKey(theme.displayName))
                                    .font(.headline)
                                    .foregroundColor(.primary)

                                Text(LocalizedStringKey(theme.subtitle))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            if iconManager.currentTheme == theme {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.title3)
                                    .foregroundColor(.accentColor)
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                Text("Εικονίδιο Εφαρμογής")
            } footer: {
                Text("Η επιλογή αλλάζει το εικονίδιο στην Αρχική Οθόνη του iPhone και στο Dock του Mac.")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Εμφάνιση & Θέματα")
        .onChange(of: appColorScheme) { _, newValue in
            AppThemeHelper.applyStyle(newValue)
            SyncCoordinatorService.shared.recordLocalMutation()
            SyncCoordinatorService.shared.scheduleSync(context: modelContext)
        }
        .overlay {
            if showingIntroPreview {
                IntroVideoSplashView {
                    withAnimation(.easeOut(duration: 0.35)) {
                        showingIntroPreview = false
                    }
                }
                .environment(\.deviceColorScheme, isDeviceDarkMode ? .dark : .light)
                .environment(\.colorScheme, isDeviceDarkMode ? .dark : .light)
                .id(UUID())
                .transition(.opacity)
                .zIndex(999)
            }
        }
    }
}

#Preview {
    NavigationStack {
        AppearanceSettingsView()
    }
}
