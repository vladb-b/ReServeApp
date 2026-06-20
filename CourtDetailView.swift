import SwiftUI

struct CourtDetailView: View {
    let court: Court
    @ObservedObject var bookingManager: BookingManager
    let checkoutService: any BookingCheckoutServicing
    @EnvironmentObject private var eventStore: BookingEventStore
    @Environment(\.presentationMode) private var presentationMode

    @State private var selectedDate: Date
    @State private var selectedTime: String?
    @State private var confirmedBooking: Booking?
    @State private var isStartingCheckout = false
    @State private var checkoutErrorMessage: String?

    init(
        court: Court,
        bookingManager: BookingManager,
        checkoutService: any BookingCheckoutServicing
    ) {
        let initialDate = court.suggestedBookingDate()
        self.court = court
        self.bookingManager = bookingManager
        self.checkoutService = checkoutService
        _selectedDate = State(initialValue: initialDate)
        _selectedTime = State(initialValue: court.availableTimes(on: initialDate).first)
    }

    var body: some View {
        ZStack {
            ReserveDesign.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    heroImage

                    VStack(alignment: .leading, spacing: 16) {
                        summarySection
                        aiReasoningSection
                        daySection
                        timeSection
                        bookButton
                            .padding(.top, 4)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 32)
                }
            }
        }
        .navigationBarHidden(true)
        .fullScreenCover(item: $confirmedBooking) { booking in
            BookingConfirmationView(booking: booking) {
                confirmedBooking = nil
                DispatchQueue.main.async {
                    presentationMode.wrappedValue.dismiss()
                }
            }
        }
        .alert("Rally Unavailable", isPresented: checkoutErrorIsPresented) {
            Button("OK", role: .cancel) {
                checkoutErrorMessage = nil
            }
        } message: {
            Text(checkoutErrorMessage ?? "Something went wrong while preparing this rally.")
        }
    }

    private var bookButton: some View {
        Button(action: bookSelectedSlot) {
            ZStack {
                Text(isStartingCheckout ? "Reserving..." : "Reserve Rally")
                    .opacity(isStartingCheckout ? 0 : 1)

                if isStartingCheckout {
                    ProgressView()
                        .tint(.white)
                }
            }
            .font(.system(size: 18, weight: .medium))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(buttonBackgroundColor)
            .cornerRadius(24)
        }
        .disabled(selectedTime == nil || isStartingCheckout)
    }

    private var heroImage: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                ReserveRemoteImage(
                    assetName: ReserveDesign.courtHeroAssetName,
                    url: ReserveDesign.courtHeroURL
                ) {
                    Rectangle()
                        .fill(LinearGradient(colors: [.orange, .brown], startPoint: .topLeading, endPoint: .bottomTrailing))
                }
                .frame(width: proxy.size.width, height: 160)
                .clipped()

                Button(action: { presentationMode.wrappedValue.dismiss() }) {
                    Circle()
                        .fill(Color.black.opacity(0.55))
                        .frame(width: 40, height: 40)
                        .overlay(
                            Image(systemName: "chevron.left")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white)
                        )
                }
                .padding(.leading, 16)
                .padding(.top, 24)
            }
        }
        .frame(height: 160)
    }

    private var titleRow: some View {
        HStack(alignment: .top) {
            Text(court.name)
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(Color(red: 0.957, green: 0.965, blue: 0.969))

            Spacer()

            HStack(spacing: 4) {
                Image(systemName: "star.fill")
                    .foregroundColor(ReserveDesign.star)
                Text(String(format: "%.1f", court.rating))
                    .foregroundColor(Color(red: 0.957, green: 0.965, blue: 0.969))
            }
            .font(.system(size: 16, weight: .semibold))
            .padding(.top, 8)
        }
    }

    private var summarySection: some View {
        VStack(alignment: .leading, spacing: 0) {
            titleRow

            Text(court.location)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(ReserveDesign.mutedText)
                .padding(.top, 8)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    DetailChip(text: "\(court.rallyCompatibility)% match", fill: ReserveDesign.chipGreen, foreground: ReserveDesign.lightSurface)
                    DetailChip(text: "\(court.activePlayers) players", fill: ReserveDesign.chipMuted, foreground: ReserveDesign.mutedText)
                }

                HStack(spacing: 8) {
                    DetailChip(text: court.sport, fill: ReserveDesign.chipMuted, foreground: ReserveDesign.mutedText)
                    DetailChip(text: court.type, fill: ReserveDesign.chipMuted, foreground: ReserveDesign.mutedText)
                }
            }
            .padding(.top, 12)

            Text("€\(Int(court.pricePerHour))\(Text("/hour").fontWeight(.medium).foregroundColor(ReserveDesign.mutedText))")
                .font(.system(size: 16))
                .fontWeight(.bold)
                .foregroundColor(ReserveDesign.primaryText)
                .padding(.top, 12)
        }
    }

    private var daySection: some View {
        HStack(alignment: .center) {
            Text("CHOOSE DAY")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(ReserveDesign.mutedText)

            Spacer()

            HStack(spacing: 8) {
                Text(formattedDate(selectedDate))
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(Color(red: 0.957, green: 0.965, blue: 0.969))

                Text(dayBadgeText)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(Color(red: 0.18, green: 0.325, blue: 0.224))
                    .cornerRadius(4)

                Menu {
                    Button("Today") {
                        selectDate(Calendar.current.startOfDay(for: Date()))
                    }

                    Button("Tomorrow") {
                        selectDate(Calendar.current.startOfDay(
                            for: Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
                        ))
                    }
                } label: {
                    Image(systemName: "chevron.down")
                        .foregroundColor(ReserveDesign.mutedText)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(ReserveDesign.surface)
            .cornerRadius(14)
        }
    }

    private var aiReasoningSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("WHY RALLYAI LIKES THIS")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(ReserveDesign.mutedText)

            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(court.aiReasoning.enumerated()), id: \.offset) { _, reason in
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(ReserveDesign.action)
                            .frame(width: 8, height: 8)
                            .padding(.top, 6)

                        Text(reason)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(ReserveDesign.primaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(16)
            .background(ReserveDesign.surface)
            .cornerRadius(18)
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(ReserveDesign.darkDivider, lineWidth: 1)
            )
        }
    }

    private var timeSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("CHOOSE TIME")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(ReserveDesign.mutedText)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                ForEach(displayedTimes, id: \.time) { item in
                    TimeSlotButton(
                        time: item.time,
                        isSelected: selectedTime == item.time,
                        isAvailable: item.isAvailable
                    ) {
                        selectedTime = item.time
                    }
                }
            }
        }
    }

    private var displayedTimes: [(time: String, isAvailable: Bool)] {
        let valid = Set(availableTimes)
        return court.availableTimes.prefix(6).map { ($0, valid.contains($0)) }
    }

    private var availableTimes: [String] {
        court.availableTimes(on: selectedDate)
    }

    private var dayBadgeText: String {
        Calendar.current.isDateInToday(selectedDate) ? "TODAY" : "TOMORROW"
    }

    private var checkoutErrorIsPresented: Binding<Bool> {
        Binding(
            get: { checkoutErrorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    checkoutErrorMessage = nil
                }
            }
        )
    }

    private var buttonBackgroundColor: Color {
        if selectedTime == nil || isStartingCheckout {
            return Color.gray.opacity(0.4)
        }

        return ReserveDesign.action
    }

    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE, MMM d"
        return formatter.string(from: date)
    }

    private func selectDate(_ date: Date) {
        selectedDate = date
        selectedTime = court.availableTimes(on: date).first
    }

    private func bookSelectedSlot() {
        guard let selectedTime else {
            return
        }

        isStartingCheckout = true
        checkoutErrorMessage = nil
        eventStore.record(
            kind: .checkoutTapped,
            message: "Tapped checkout for \(court.name) on \(formattedDate(selectedDate)) at \(selectedTime)"
        )

        let request = BookingCheckoutRequest(
            court: court,
            date: selectedDate,
            time: selectedTime,
            preferredProvider: .localPreview
        )

        Task { @MainActor in
            do {
                eventStore.record(
                    kind: .checkoutStarted,
                    message: "Started \(request.preferredProvider.displayName) hold for \(court.name)"
                )
                let result = try await checkoutService.checkout(request: request)
                let storedBooking = bookingManager.saveConfirmedBooking(result.booking)
                eventStore.record(
                    kind: .checkoutSucceeded,
                    message: "\(result.provider.displayName) confirmed via \(result.environmentLabel)"
                )
                confirmedBooking = storedBooking
                isStartingCheckout = false
            } catch {
                eventStore.record(
                    kind: .checkoutFailed,
                    message: error.localizedDescription
                )
                checkoutErrorMessage = error.localizedDescription
                isStartingCheckout = false
            }
        }
    }
}

struct DetailChip: View {
    let text: String
    let fill: Color
    let foreground: Color

    var body: some View {
        Text(text)
            .font(.system(size: 16, weight: .medium))
            .foregroundColor(foreground)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(fill)
            .cornerRadius(999)
    }
}

struct TimeSlotButton: View {
    let time: String
    let isSelected: Bool
    let isAvailable: Bool
    let action: () -> Void

    var body: some View {
        Button(action: {
            if isAvailable {
                action()
            }
        }) {
            Text(time)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(textColor)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(backgroundColor)
                .cornerRadius(14)
        }
        .disabled(!isAvailable)
    }

    private var backgroundColor: Color {
        if isSelected {
            return Color(red: 0.18, green: 0.325, blue: 0.224)
        }

        return ReserveDesign.surface.opacity(isAvailable ? 1 : 0.5)
    }

    private var textColor: Color {
        isAvailable ? Color(red: 0.957, green: 0.965, blue: 0.969) : Color(red: 0.49, green: 0.53, blue: 0.56)
    }
}

struct CourtDetailView_Previews: PreviewProvider {
    static var previews: some View {
        CourtDetailView(
            court: Court.sampleCourts[0],
            bookingManager: BookingManager(),
            checkoutService: LocalReservationCheckoutService()
        )
        .environmentObject(BookingEventStore())
    }
}
