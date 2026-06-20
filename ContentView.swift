import SwiftUI

struct ContentView: View {
    let checkoutService: any BookingCheckoutServicing

    var body: some View {
        HomeView(checkoutService: checkoutService)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView(checkoutService: LocalReservationCheckoutService())
            .environmentObject(BookingManager())
            .environmentObject(BookingEventStore())
    }
}
