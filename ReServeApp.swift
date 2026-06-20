import SwiftUI

@main
struct ReServeApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var bookingManager = BookingManager()
    @StateObject private var bookingEventStore = BookingEventStore.shared
    private let checkoutService: any BookingCheckoutServicing = LocalReservationCheckoutService()

    var body: some Scene {
        WindowGroup {
            ContentView(checkoutService: checkoutService)
                .environmentObject(bookingManager)
                .environmentObject(bookingEventStore)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                bookingManager.refreshSync()
            }
        }
    }
}
