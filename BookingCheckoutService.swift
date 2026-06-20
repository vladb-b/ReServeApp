import Foundation

enum ReservationProvider: String, Codable, Hashable {
    case localPreview

    var displayName: String {
        switch self {
        case .localPreview:
            return "Local reservation"
        }
    }
}

struct BookingCheckoutRequest {
    let court: Court
    let date: Date
    let time: String
    let preferredProvider: ReservationProvider
}

struct BookingCheckoutResult {
    let booking: Booking
    let provider: ReservationProvider
    let environmentLabel: String
    let isTestMode: Bool
}

protocol BookingCheckoutServicing {
    func checkout(request: BookingCheckoutRequest) async throws -> BookingCheckoutResult
}

enum BookingCheckoutError: LocalizedError {
    case providerUnavailable(String)

    var errorDescription: String? {
        switch self {
        case .providerUnavailable(let message):
            return message
        }
    }
}

struct LocalReservationCheckoutService: BookingCheckoutServicing {
    func checkout(request: BookingCheckoutRequest) async throws -> BookingCheckoutResult {
        guard request.preferredProvider == .localPreview else {
            throw BookingCheckoutError.providerUnavailable("Live payments are not enabled in this build.")
        }

        try await Task.sleep(nanoseconds: 900_000_000)

        let booking = Booking(
            id: UUID().uuidString,
            court: request.court,
            date: request.date,
            time: request.time,
            total: request.court.pricePerHour
        )

        return BookingCheckoutResult(
            booking: booking,
            provider: .localPreview,
            environmentLabel: "local test hold",
            isTestMode: true
        )
    }
}
