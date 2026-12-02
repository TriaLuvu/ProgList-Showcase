//
//  SettingsView.swift
//  ProgList
//

import SwiftUI

public struct SettingsView: View {
    public init() {}

    public var body: some View {
        AccountSettingsView()
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
