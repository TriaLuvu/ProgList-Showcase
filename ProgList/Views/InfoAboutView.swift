//
//  InfoAboutView.swift
//  ProgList
//

import SwiftUI

public struct InfoAboutView: View {
    public init() {}

    @ObservedObject private var iconManager = AppIconManager.shared

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // App Logo & Brand Header
                VStack(spacing: 12) {
                    Image(iconManager.currentTheme.previewImageName)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 84, height: 84)
                        .shadow(color: Color.black.opacity(0.16), radius: 10, x: 0, y: 5)
                    
                    VStack(spacing: 4) {
                        Text("ProgList")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text("Developer Task Management & Repos")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)

                // Info Card
                VStack(alignment: .leading, spacing: 8) {
                    Text("Στοιχεία Εφαρμογής")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 4)

                    VStack(spacing: 0) {
                        HStack {
                            Text("Έκδοση")
                                .font(.body)
                                .fontWeight(.medium)
                                .foregroundColor(.primary)

                            Spacer()

                            let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
                            let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
                            Text("v\(version) (Build \(build))")
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        .padding(16)

                        Divider()
                            .padding(.leading, 16)

                        HStack {
                            Text("Σχεδίαση")
                                .font(.body)
                                .fontWeight(.medium)
                                .foregroundColor(.primary)

                            Spacer()

                            Text("Native Apple OS (SwiftUI)")
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        .padding(16)
                    }
                    .background(Color.adaptiveCardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.adaptiveCardBorder, lineWidth: 1)
                    )
                }

                // Additional App Capabilities card
                VStack(alignment: .leading, spacing: 8) {
                    Text("Δυνατότητες")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 4)

                    VStack(alignment: .leading, spacing: 14) {
                        Label("Διαχείριση Εργασιών Προγραμματιστή", systemImage: "checkmark.seal.fill")
                        Label("Συγχρονισμός Local & GitHub Repositories", systemImage: "folder.fill.badge.gearshape")
                        Label("Εξαγωγή Prompts & Context για LLM / AI", systemImage: "cpu.fill")
                        Label("Cloud Συγχρονισμός (Firebase, iCloud, Gist)", systemImage: "arrow.triangle.2.circlepath.icloud.fill")
                    }
                    .font(.subheadline)
                    .foregroundColor(.primary)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.adaptiveCardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.adaptiveCardBorder, lineWidth: 1)
                    )
                }
            }
            .padding(16)
        }
        .navigationTitle("Πληροφορίες")
    }
}

#Preview {
    NavigationStack {
        InfoAboutView()
    }
}
