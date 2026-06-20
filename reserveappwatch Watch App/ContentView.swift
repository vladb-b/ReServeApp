import SwiftUI
import WatchKit

struct ContentView: View {
    @State private var path: [WatchRoute] = []

    var body: some View {
        WatchDashboardView(path: $path)
    }
}

private struct WatchDashboardView: View {
    @EnvironmentObject private var bookingManager: BookingManager
    @EnvironmentObject private var eventStore: BookingEventStore
    @Binding var path: [WatchRoute]
    @State private var isShowingEventLog = false

    var body: some View {
        NavigationStack(path: $path) {
            GeometryReader { proxy in
                let compact = proxy.size.width < 180
                let syncUnavailableMessage = watchSyncUnavailableMessage
                let displayBooking = nextVisibleBooking

                ScrollView {
                    VStack(alignment: .leading, spacing: compact ? 10 : ReserveDesign.Watch.sectionSpacing) {
                        header(compact: compact)

                        if let syncUnavailableMessage {
                            WatchUnavailableCard(message: syncUnavailableMessage, compact: compact)
                        } else if let booking = displayBooking {
                            WatchHeroCard(
                                booking: booking,
                                compact: compact,
                                onShowEventLog: {
                                    isShowingEventLog = true
                                }
                            )
                        } else {
                            WatchEmptyCard(compact: compact)
                        }

                        WatchSectionTitle(title: "Nearby Communities")

                        ForEach(bookingManager.courts) { court in
                            if bookingManager.canBookFromCurrentDevice {
                                NavigationLink(value: WatchRoute.court(court)) {
                                    WatchCourtCard(court: court, compact: compact)
                                }
                                .buttonStyle(.plain)
                            } else {
                                Button {
                                    openMaps(for: court)
                                } label: {
                                    WatchCourtCard(court: court, compact: compact, showsNavigationCue: true)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Navigate to \(court.name)")
                                .accessibilityHint("Opens walking directions in Maps")
                            }
                        }
                    }
                    .padding(.horizontal, compact ? 8 : ReserveDesign.Watch.screenPadding)
                    .padding(.vertical, compact ? 6 : ReserveDesign.Watch.itemSpacing)
                }
                .focusable(true)
            }
            .watchNavigationBackground()
            .sheet(isPresented: $isShowingEventLog) {
                WatchEventLogView(events: eventStore.events)
            }
            .navigationDestination(for: WatchRoute.self) { route in
                switch route {
                case .court(let court):
                    if bookingManager.canBookFromCurrentDevice {
                        WatchCourtDetailView(court: court, path: $path)
                    } else {
                        WatchCourtInfoView(court: court)
                    }
                }
            }
        }
    }

    private var watchSyncUnavailableMessage: String? {
        if case .unavailable(let message) = bookingManager.syncStatus {
            return message
        }

        return nil
    }

    private var nextVisibleBooking: Booking? {
        if let nextBooking = bookingManager.getNextBooking() {
            return nextBooking
        }

        let startOfToday = Calendar.current.startOfDay(for: Date())

        return bookingManager.bookings
            .filter { Calendar.current.startOfDay(for: $0.date) >= startOfToday }
            .sorted { $0.scheduledDate < $1.scheduledDate }
            .first
    }

    private func header(compact: Bool) -> some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: ReserveDesign.Watch.compactSpacing) {
                Text("RallyAI")
                    .font(.system(size: compact ? 12 : 13, weight: .medium))
                    .foregroundStyle(ReserveDesign.mutedText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Text(User.sample.name)
                    .font(.system(size: compact ? 22 : 24, weight: .bold, design: .rounded))
                    .foregroundStyle(ReserveDesign.lightSurface)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .layoutPriority(1)

            Spacer()

            ReserveProfileAvatar(size: compact ? 34 : 38)
                .padding(.top, 2)
        }
    }

    private func openMaps(for court: Court) {
        guard let url = court.mapsDirectionsURL else {
            return
        }

        WKExtension.shared().openSystemURL(url)
    }
}

private struct WatchEventLogView: View {
    let events: [BookingEvent]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.width < 180

            ScrollView {
                VStack(alignment: .leading, spacing: compact ? 8 : ReserveDesign.Watch.sectionSpacing) {
                    HStack {
                        Text("Event Log")
                            .font(.system(size: compact ? 16 : 18, weight: .bold, design: .rounded))
                            .foregroundStyle(ReserveDesign.lightSurface)

                        Spacer()

                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: compact ? 18 : 20, weight: .semibold))
                                .foregroundStyle(ReserveDesign.mutedText)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Close event log")
                    }

                    if events.isEmpty {
                        WatchDarkCard(
                            cornerRadius: ReserveDesign.Watch.cardRadius,
                            padding: EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12)
                        ) {
                            Text("No events yet")
                                .font(.system(size: compact ? 12 : 13, weight: .medium))
                                .foregroundStyle(ReserveDesign.mutedText)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: compact ? 8 : 10) {
                            ForEach(events.prefix(12)) { event in
                                WatchEventLogRow(event: event, compact: compact)
                            }
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: ReserveDesign.Watch.cardRadius, style: .continuous)
                                .fill(ReserveDesign.surface)
                        )
                    }
                }
                .padding(.horizontal, compact ? 8 : ReserveDesign.Watch.screenPadding)
                .padding(.vertical, compact ? 8 : ReserveDesign.Watch.itemSpacing)
            }
            .focusable(true)
        }
        .watchNavigationBackground()
    }
}

private struct WatchEventLogRow: View {
    let event: BookingEvent
    var compact = false

    var body: some View {
        HStack(alignment: .top, spacing: 7) {
            Circle()
                .fill(ReserveDesign.action)
                .frame(width: 6, height: 6)
                .padding(.top, 5)

            VStack(alignment: .leading, spacing: 2) {
                Text(event.message)
                    .font(.system(size: compact ? 11 : 12, weight: .semibold))
                    .foregroundStyle(ReserveDesign.lightSurface)
                    .fixedSize(horizontal: false, vertical: true)

                Text(watchEventTime(event.createdAt))
                    .font(.system(size: compact ? 9 : 10, weight: .medium))
                    .foregroundStyle(ReserveDesign.mutedText)
                    .lineLimit(1)
            }
        }
    }
}

private struct WatchHeroCard: View {
    let booking: Booking
    var compact = false
    let onShowEventLog: () -> Void

    var body: some View {
        WatchBookingCard {
            VStack(alignment: .leading, spacing: compact ? 7 : 6) {
                HStack(alignment: .center, spacing: 6) {
                    WatchSectionTitle(title: "Next Rally")

                    Spacer(minLength: 4)

                    Button(action: onShowEventLog) {
                        Image(systemName: "info.circle")
                            .font(.system(size: compact ? 13 : 15, weight: .semibold))
                            .foregroundStyle(ReserveDesign.mutedText)
                            .frame(width: compact ? 24 : 26, height: compact ? 24 : 26)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Show event log")
                }

                Text(booking.court.name)
                    .font(.system(size: compact ? 15 : 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(ReserveDesign.lightSurface)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                HStack(spacing: 6) {
                    WatchDayBadge(
                        text: watchCompactDayBadge(for: booking.date),
                        active: true
                    )

                    Text("\(watchFormattedTime(booking.time)) - \(watchFormattedTime(watchEndTime(from: booking.time)))")
                        .font(.system(size: compact ? 11 : 12, weight: .medium))
                        .foregroundStyle(ReserveDesign.mutedText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
        }
    }
}

private struct WatchEmptyCard: View {
    var compact = false

    var body: some View {
        WatchBookingCard {
            VStack(alignment: .leading, spacing: 6) {
                Text("No rally yet")
                    .font(.system(size: compact ? 15 : 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(ReserveDesign.lightSurface)

                Text("Open RallyAI on iPhone to find your next player match.")
                    .font(.system(size: compact ? 12 : 13))
                    .foregroundStyle(ReserveDesign.mutedText)
                    .lineLimit(2)
            }
        }
    }
}

private struct WatchUnavailableCard: View {
    let message: String
    var compact = false

    var body: some View {
        WatchDarkCard(
            cornerRadius: ReserveDesign.Watch.heroRadius,
            padding: EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12)
        ) {
            VStack(alignment: .leading, spacing: 6) {
                WatchSectionTitle(title: "Watch Mirror")

                Text("Pair to Sync")
                    .font(.system(size: compact ? 15 : 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(ReserveDesign.lightSurface)

                Text(message)
                    .font(.system(size: compact ? 11 : 12, weight: .medium))
                    .foregroundStyle(ReserveDesign.mutedText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct WatchCourtCard: View {
    let court: Court
    var compact = false
    var showsNavigationCue = false

    var body: some View {
        WatchDarkCard(
            cornerRadius: ReserveDesign.Watch.cardRadius,
            padding: EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12)
        ) {
            VStack(alignment: .leading, spacing: compact ? 6 : 8) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(court.name)
                            .font(.system(size: compact ? 13 : 14, weight: .bold))
                            .foregroundStyle(ReserveDesign.lightSurface)
                            .lineLimit(1)

                        Text("\(court.location) • \(court.distance.formatted(.number.precision(.fractionLength(1)))) km")
                            .font(.system(size: compact ? 10 : 11, weight: .medium))
                            .foregroundStyle(ReserveDesign.mutedText)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .layoutPriority(1)

                    Spacer(minLength: 8)

                    WatchRatingView(
                        rating: court.rating,
                        compact: compact,
                        valueColor: ReserveDesign.lightSurface
                    )
                }

                HStack(alignment: .center, spacing: 6) {
                    WatchTag(
                        text: "\(court.rallyCompatibility)% match",
                        fill: ReserveDesign.chipMuted,
                        foreground: ReserveDesign.mutedText,
                        compact: compact
                    )

                    Spacer(minLength: 6)

                    if showsNavigationCue {
                        Image(systemName: "location.fill")
                            .font(.system(size: compact ? 11 : 12, weight: .semibold))
                            .foregroundStyle(ReserveDesign.mutedText)
                            .accessibilityHidden(true)
                    } else {
                        Text("\(court.activePlayers) players")
                            .font(.system(size: compact ? 10 : 11, weight: .semibold))
                            .foregroundStyle(ReserveDesign.mutedText)
                            .lineLimit(1)
                    }
                }
            }
        }
    }
}

private struct WatchCourtSummaryCard: View {
    let court: Court
    var compact = false

    var body: some View {
        WatchBookingCard {
            VStack(alignment: .leading, spacing: compact ? 7 : 8) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(court.name)
                            .font(.system(size: compact ? 18 : 20, weight: .bold, design: .rounded))
                            .foregroundStyle(ReserveDesign.lightSurface)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        Text(court.location)
                            .font(.system(size: compact ? 11 : 12, weight: .medium))
                            .foregroundStyle(ReserveDesign.mutedText)
                            .lineLimit(1)
                    }
                    .layoutPriority(1)

                    Spacer(minLength: 6)

                    WatchRatingView(
                        rating: court.rating,
                        compact: compact,
                        valueColor: ReserveDesign.lightSurface
                    )
                    .padding(.top, 2)
                }

                HStack(spacing: 6) {
                    WatchTag(
                        text: "\(court.rallyCompatibility)% match",
                        fill: ReserveDesign.chipGreen,
                        foreground: ReserveDesign.lightSurface,
                        compact: compact
                    )
                    WatchTag(
                        text: "\(court.activePlayers) players",
                        fill: ReserveDesign.chipMuted,
                        foreground: ReserveDesign.mutedText,
                        compact: compact
                    )

                    Spacer(minLength: 6)

                    HStack(spacing: 0) {
                        Text("€\(Int(court.pricePerHour))")
                            .font(.system(size: compact ? 12 : 13, weight: .bold))
                            .foregroundStyle(ReserveDesign.lightSurface)
                        Text("/h")
                            .font(.system(size: compact ? 12 : 13, weight: .medium))
                            .foregroundStyle(ReserveDesign.mutedText)
                    }
                }
            }
        }
    }
}

private struct WatchCourtDetailView: View {
    @EnvironmentObject private var bookingManager: BookingManager
    @Binding var path: [WatchRoute]

    let court: Court
    @State private var selectedDate: Date
    @State private var selectedTime: String?
    @State private var confirmedBooking: Booking?

    init(court: Court, path: Binding<[WatchRoute]>) {
        self.court = court
        _path = path
        let initialDate = court.suggestedBookingDate()
        _selectedDate = State(initialValue: initialDate)
        _selectedTime = State(initialValue: court.availableTimes(on: initialDate).first)
    }

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.width < 180
            let timeSlotColumns = Array(repeating: GridItem(.flexible(), spacing: 8), count: compact ? 2 : 3)
            let bookingEnabled = bookingManager.canBookFromCurrentDevice

            ScrollView {
                VStack(alignment: .leading, spacing: compact ? 10 : ReserveDesign.Watch.sectionSpacing) {
                    WatchCourtSummaryCard(court: court, compact: compact)

                    VStack(alignment: .leading, spacing: compact ? 6 : ReserveDesign.Watch.itemSpacing) {
                        WatchSectionTitle(title: "Select Day")

                        HStack(spacing: 8) {
                            dayChoiceButtons(compact: compact)
                        }
                    }

                    VStack(alignment: .leading, spacing: compact ? 6 : ReserveDesign.Watch.itemSpacing) {
                        WatchSectionTitle(title: "Select Time")

                        LazyVGrid(columns: timeSlotColumns, spacing: 8) {
                            ForEach(displayedTimes, id: \.time) { item in
                                WatchTimeSlotButton(
                                    time: item.time,
                                    isSelected: selectedTime == item.time,
                                    isAvailable: item.isAvailable,
                                    compact: compact
                                ) {
                                    selectedTime = item.time
                                }
                            }
                        }
                    }

                    WatchPrimaryButton(
                        title: bookingEnabled ? (selectedTime == nil ? "Choose Time" : "Reserve Rally") : "Open on iPhone",
                        isEnabled: bookingEnabled && selectedTime != nil,
                        compact: compact,
                        action: bookSelectedSlot
                    )
                }
                .padding(.horizontal, compact ? 8 : ReserveDesign.Watch.screenPadding)
                .padding(.vertical, compact ? 6 : ReserveDesign.Watch.itemSpacing)
            }
            .focusable(true)
        }
        .navigationTitle(court.name)
        .navigationBarTitleDisplayMode(.inline)
        .watchNavigationBackground()
        .fullScreenCover(item: $confirmedBooking) { booking in
            WatchBookingConfirmationView(booking: booking) {
                confirmedBooking = nil
                DispatchQueue.main.async {
                    path.removeAll()
                }
            }
        }
    }

    @ViewBuilder
    private func dayChoiceButtons(compact: Bool) -> some View {
        WatchDayChoiceButton(
            title: "Today",
            isSelected: Calendar.current.isDateInToday(selectedDate),
            compact: compact
        ) {
            selectDate(Calendar.current.startOfDay(for: Date()))
        }

        WatchDayChoiceButton(
            title: "Tomorrow",
            isSelected: Calendar.current.isDateInTomorrow(selectedDate),
            compact: compact
        ) {
            let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
            selectDate(Calendar.current.startOfDay(for: tomorrow))
        }
    }

    private var displayedTimes: [(time: String, isAvailable: Bool)] {
        let valid = Set(court.availableTimes(on: selectedDate))
        return court.availableTimes.prefix(6).map { ($0, valid.contains($0)) }
    }

    private func selectDate(_ date: Date) {
        selectedDate = date
        selectedTime = court.availableTimes(on: date).first
    }

    private func bookSelectedSlot() {
        guard bookingManager.canBookFromCurrentDevice, let selectedTime else {
            return
        }

        confirmedBooking = bookingManager.addBooking(court: court, date: selectedDate, time: selectedTime)
    }
}

private struct WatchCourtInfoView: View {
    let court: Court

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.width < 180

            ScrollView {
                VStack(alignment: .leading, spacing: compact ? 10 : ReserveDesign.Watch.sectionSpacing) {
                    WatchCourtSummaryCard(court: court, compact: compact)

                    WatchDarkCard(
                        cornerRadius: ReserveDesign.Watch.cardRadius,
                        padding: EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12)
                    ) {
                        VStack(alignment: .leading, spacing: 6) {
                            WatchSectionTitle(title: "Rally")

                            Text("Use iPhone")
                                .font(.system(size: compact ? 15 : 18, weight: .semibold, design: .rounded))
                                .foregroundStyle(ReserveDesign.lightSurface)

                            Text("Open RallyAI on your iPhone to choose a time and reserve this rally.")
                                .font(.system(size: compact ? 11 : 12, weight: .medium))
                                .foregroundStyle(ReserveDesign.mutedText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(.horizontal, compact ? 8 : ReserveDesign.Watch.screenPadding)
                .padding(.vertical, compact ? 6 : ReserveDesign.Watch.itemSpacing)
            }
            .focusable(true)
        }
        .navigationTitle(court.name)
        .navigationBarTitleDisplayMode(.inline)
        .watchNavigationBackground()
    }
}

private enum WatchRoute: Hashable {
    case court(Court)
}

private struct WatchBookingConfirmationView: View {
    let booking: Booking
    let done: () -> Void

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.width < 180

            ZStack {
                ReserveDesign.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: compact ? 10 : ReserveDesign.Watch.sectionSpacing) {
                        Circle()
                            .fill(ReserveDesign.success)
                            .frame(width: compact ? 48 : 56, height: compact ? 48 : 56)
                            .overlay(
                                Image(systemName: "checkmark")
                                    .font(.system(size: compact ? 21 : 24, weight: .bold))
                                    .foregroundStyle(.white)
                            )

                        VStack(spacing: 4) {
                            Text("Rally Confirmed!")
                                .font(.system(size: compact ? 16 : 18, weight: .bold, design: .rounded))
                                .foregroundStyle(ReserveDesign.lightSurface)
                                .multilineTextAlignment(.center)

                            Text("Your rally is set")
                                .font(.system(size: compact ? 11 : 12, weight: .medium))
                                .foregroundStyle(ReserveDesign.mutedText)
                        }

                        WatchConfirmationSummary(booking: booking)

                        WatchPrimaryButton(title: "Done", compact: compact, action: done)
                    }
                    .padding(compact ? 12 : 16)
                    .frame(maxWidth: .infinity)
                }
                .focusable(true)
            }
        }
    }
}

private struct WatchConfirmationSummary: View {
    let booking: Booking

    var body: some View {
        WatchDarkCard(
            cornerRadius: ReserveDesign.Watch.cardRadius,
            padding: EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16)
        ) {
            VStack(spacing: 12) {
                WatchConfirmationRow(label: "Community", value: booking.court.name)
                WatchConfirmationRow(label: "Date", value: booking.formattedDate)
                WatchConfirmationRow(label: "Time", value: watchFormattedTime(booking.time))

                Rectangle()
                    .fill(ReserveDesign.darkDivider)
                    .frame(height: 1)

                WatchConfirmationRow(
                    label: "Total",
                    value: "€\(String(format: "%.2f", booking.total))",
                    emphasize: true
                )
            }
        }
    }
}

private struct WatchConfirmationRow: View {
    let label: String
    let value: String
    var emphasize = false

    var body: some View {
        HStack {
            Text(label)
                .font(.caption.weight(emphasize ? .semibold : .medium))
                .foregroundStyle(emphasize ? ReserveDesign.lightSurface : ReserveDesign.mutedText)

            Spacer(minLength: 8)

            Text(value)
                .font(.caption.weight(.semibold))
                .foregroundStyle(emphasize ? ReserveDesign.action : ReserveDesign.lightSurface)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
    }
}

private struct WatchSectionTitle: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(ReserveDesign.tertiaryText)
            .textCase(.uppercase)
    }
}

private struct WatchTag: View {
    let text: String
    let fill: Color
    let foreground: Color
    var compact = false

    var body: some View {
        Text(text)
            .font(.system(size: compact ? 10 : 11, weight: .medium))
            .foregroundStyle(foreground)
            .padding(.horizontal, compact ? 8 : 10)
            .padding(.vertical, compact ? 5 : 6)
            .background(fill)
            .clipShape(Capsule())
    }
}

private struct WatchDayBadge: View {
    let text: String
    var active = false

    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(active ? Color.white : ReserveDesign.mutedText)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(active ? ReserveDesign.chipGreen : ReserveDesign.chipMuted)
            .clipShape(Capsule())
            .lineLimit(1)
    }
}

private struct WatchRatingView: View {
    let rating: Double
    var compact = false
    var valueColor: Color = ReserveDesign.background

    var body: some View {
        HStack(alignment: .center, spacing: 3) {
            Image(systemName: "star.fill")
                .font(.system(size: compact ? 10 : 11, weight: .bold))
                .foregroundStyle(ReserveDesign.star)

            Text(String(format: "%.1f", rating))
                .font(.system(size: compact ? 11 : 12, weight: .bold))
                .foregroundStyle(valueColor)
        }
        .fixedSize(horizontal: true, vertical: false)
    }
}

private struct WatchPrimaryButton: View {
    let title: String
    var isEnabled = true
    var compact = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: compact ? 13 : 14, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, compact ? 9 : 10)
                .background(isEnabled ? ReserveDesign.action : Color.gray.opacity(0.35))
                .clipShape(
                    RoundedRectangle(cornerRadius: ReserveDesign.Watch.buttonRadius, style: .continuous)
                )
                .contentShape(
                    RoundedRectangle(cornerRadius: ReserveDesign.Watch.buttonRadius, style: .continuous)
                )
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}

private struct WatchDayChoiceButton: View {
    let title: String
    let isSelected: Bool
    var compact = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: compact ? 11 : 12, weight: .semibold))
                .foregroundStyle(isSelected ? ReserveDesign.lightSurface : ReserveDesign.mutedText)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity)
                .padding(.vertical, compact ? 8 : 9)
                .background(isSelected ? ReserveDesign.chipGreen : ReserveDesign.surface)
                .clipShape(
                    RoundedRectangle(cornerRadius: ReserveDesign.Watch.fieldRadius, style: .continuous)
                )
        }
        .buttonStyle(.plain)
    }
}

private struct WatchTimeSlotButton: View {
    let time: String
    let isSelected: Bool
    let isAvailable: Bool
    var compact = false
    let action: () -> Void

    var body: some View {
        Button {
            guard isAvailable else {
                return
            }

            action()
        } label: {
            Text(time)
                .font(.system(size: compact ? 11 : 12, weight: .semibold))
                .foregroundStyle(textColor)
                .frame(maxWidth: .infinity)
                .padding(.vertical, compact ? 9 : 10)
                .background(backgroundColor)
                .clipShape(
                    RoundedRectangle(cornerRadius: ReserveDesign.Watch.fieldRadius, style: .continuous)
                )
        }
        .buttonStyle(.plain)
        .disabled(!isAvailable)
    }

    private var backgroundColor: Color {
        if isSelected {
            return Color(red: 0.18, green: 0.325, blue: 0.224)
        }

        return ReserveDesign.surface.opacity(isAvailable ? 1 : 0.5)
    }

    private var textColor: Color {
        if isAvailable {
            return ReserveDesign.lightSurface
        }

        return ReserveDesign.secondaryText
    }
}

private struct WatchBookingCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: ReserveDesign.Watch.heroRadius, style: .continuous)
                    .fill(ReserveDesign.bookingGreen)
            )
    }
}

private struct WatchDarkCard<Content: View>: View {
    let cornerRadius: CGFloat
    let padding: EdgeInsets
    let content: Content

    init(
        cornerRadius: CGFloat,
        padding: EdgeInsets = EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12),
        @ViewBuilder content: () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(ReserveDesign.surface)
            )
    }
}

private extension View {
    func watchNavigationBackground() -> some View {
        background(ReserveDesign.Watch.backgroundGradient.ignoresSafeArea())
    }
}

private func watchFormattedTime(_ time: String) -> String {
    time
}

private func watchEndTime(from startTime: String) -> String {
    let parts = startTime.split(separator: ":")

    guard let hour = Int(parts.first ?? "") else {
        return startTime
    }

    return String(format: "%02d:00", hour + 1)
}

private func watchEventTime(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.dateFormat = "MMM d, HH:mm:ss"
    return formatter.string(from: date)
}

private func watchCompactDayBadge(for date: Date) -> String {
    if Calendar.current.isDateInToday(date) {
        return "TODAY"
    }

    if Calendar.current.isDateInTomorrow(date) {
        return "TOMORROW"
    }

    let formatter = DateFormatter()
    formatter.dateFormat = "EEE d"
    return formatter.string(from: date).uppercased()
}

private extension Court {
    var mapsDirectionsURL: URL? {
        var components = URLComponents(string: "http://maps.apple.com/")

        if let latitude, let longitude {
            components?.queryItems = [
                URLQueryItem(name: "daddr", value: "\(latitude),\(longitude)"),
                URLQueryItem(name: "dirflg", value: "w")
            ]
        } else {
            components?.queryItems = [
                URLQueryItem(name: "daddr", value: "\(name), \(location), Amsterdam"),
                URLQueryItem(name: "dirflg", value: "w")
            ]
        }

        return components?.url
    }
}

struct WatchContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(BookingManager())
            .environmentObject(BookingEventStore())
    }
}
