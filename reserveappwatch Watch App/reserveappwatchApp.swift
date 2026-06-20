//
//  reserveappwatchApp.swift
//  reserveappwatch Watch App
//
//  Created by VI on 22/03/2026.
//

import SwiftUI

@main
struct reserveappwatch_Watch_AppApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var bookingManager = BookingManager()
    @StateObject private var eventStore = BookingEventStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(bookingManager)
                .environmentObject(eventStore)
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                bookingManager.refreshSync()
            }
        }
    }
}
