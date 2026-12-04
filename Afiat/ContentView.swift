//
//  ContentView.swift
//  Afiat
//

import SwiftUI

struct ContentView: View {

    @StateObject private var store = AppStore()
    @StateObject private var timer = RestTimer()
    @StateObject private var toast = ToastCenter()

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        RootView()
            .environmentObject(store)
            .environmentObject(timer)
            .environmentObject(toast)
            .environment(\.palette, store.palette(scheme))
            .environment(\.layoutDirection, .rightToLeft)
            .tint(store.palette(scheme).accent)
            .preferredColorScheme(preferredScheme)
    }

    private var preferredScheme: ColorScheme? {
        switch store.state.mode {
        case .light: return .light
        case .dark: return .dark
        case .auto: return nil
        }
    }
}

#Preview {
    ContentView()
}
