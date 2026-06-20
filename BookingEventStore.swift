import Foundation
import Combine

enum BookingEventKind: String, Codable {
    case checkoutTapped
    case checkoutStarted
    case checkoutSucceeded
    case checkoutFailed
    case bookingConfirmed
}

struct BookingEvent: Identifiable, Codable, Hashable {
    let id: String
    let kind: BookingEventKind
    let message: String
    let createdAt: Date
}

@MainActor
final class BookingEventStore: ObservableObject {
    static let shared = BookingEventStore()

    @Published private(set) var events: [BookingEvent]

    private let defaults: UserDefaults
    private let storageKey = "reserve.booking-events.v1"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601

        if let data = defaults.data(forKey: storageKey),
           let decoded = try? decoder.decode([BookingEvent].self, from: data) {
            events = decoded.sorted { $0.createdAt > $1.createdAt }
        } else {
            events = []
        }
    }

    func record(kind: BookingEventKind, message: String, at date: Date = .now) {
        let event = BookingEvent(
            id: UUID().uuidString,
            kind: kind,
            message: message,
            createdAt: date
        )

        events.insert(event, at: 0)
        events = Array(events.prefix(30))
        persist()
    }

    private func persist() {
        guard let data = try? encoder.encode(events) else {
            return
        }

        defaults.set(data, forKey: storageKey)
    }
}
