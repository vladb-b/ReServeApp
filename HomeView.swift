import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var bookingManager: BookingManager
    @EnvironmentObject private var eventStore: BookingEventStore
    let checkoutService: any BookingCheckoutServicing
    @State private var searchText = ""
    @State private var isShowingEventLog = false
    @State private var isVoiceListening = false
    @State private var voicePromptIndex = 0
    private let searchEngine = RallyAISearchEngine()
    let user = User.sample

    private var filteredCourts: [Court] {
        searchEngine.rankedCourts(bookingManager.courts, query: normalizedSearchText)
    }

    var body: some View {
        NavigationView {
            ZStack {
                ReserveDesign.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        header
                        bookingSection
                        searchField
                        coachSection
                        nearbySection
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                    .padding(.bottom, 32)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $isShowingEventLog) {
                HomeEventLogSheet(events: eventStore.events) {
                    isShowingEventLog = false
                }
            }
        }
    }

    private var coachSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("RALLYAI COACH")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(ReserveDesign.tertiaryText)

            if let insight = featuredInsight {
                VStack(alignment: .leading, spacing: 12) {
                    Text(insight.title)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(ReserveDesign.primaryText)

                    Text(insight.summary)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(ReserveDesign.mutedText)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 8) {
                        ForEach(insight.badges, id: \.self) { badge in
                            RallyBadge(text: badge)
                        }
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ReserveDesign.surface)
                .cornerRadius(18)
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(ReserveDesign.darkDivider, lineWidth: 1)
                )
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("RallyAI")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(ReserveDesign.primaryText)

                    Text("Find compatible players, build a habit, play more often.")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(ReserveDesign.mutedText)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                ReserveProfileAvatar(size: 95)
            }
            .frame(minHeight: 95)

            VStack(alignment: .leading, spacing: 4) {
                Text("Welcome back,")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(ReserveDesign.mutedText)

                Text(user.name)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(ReserveDesign.primaryText)
            }
        }
    }

    private var searchField: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "sparkle.magnifyingglass")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(ReserveDesign.star)

                TextField("Ask RallyAI for a match", text: $searchText)
                    .foregroundColor(ReserveDesign.primaryText)
                    .submitLabel(.search)

                Button(action: simulateVoiceSearch) {
                    Image(systemName: isVoiceListening ? "waveform.circle.fill" : "mic.circle.fill")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(isVoiceListening ? ReserveDesign.action : ReserveDesign.mutedText)
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Try voice search")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(ReserveDesign.surface)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isVoiceListening ? ReserveDesign.action.opacity(0.8) : ReserveDesign.darkDivider, lineWidth: 1)
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(searchEngine.suggestedPrompts, id: \.self) { prompt in
                        AISearchPromptButton(
                            text: prompt,
                            isSelected: normalizedSearchText == prompt.lowercased()
                        ) {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                searchText = prompt
                                isVoiceListening = false
                            }
                        }
                    }
                }
                .padding(.vertical, 1)
            }

            if let response = aiSearchResponse {
                AISearchResponseCard(
                    title: response.title,
                    summary: response.summary,
                    isListening: isVoiceListening
                )
            }
        }
    }

    private var bookingSection: some View {
        Group {
            if let nextBooking = bookingManager.getNextBooking() {
                VStack(alignment: .leading, spacing: 10) {
                    Text("NEXT RALLY")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(ReserveDesign.tertiaryText)

                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(nextBooking.court.name) - \(nextBooking.dateBadge)")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(ReserveDesign.primaryText)

                            Text("\(formattedTime(nextBooking.time)) - \(formattedTime(endTime(from: nextBooking.time))) · \(nextBooking.court.rallyHabitCue)")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(ReserveDesign.mutedText)
                                .lineLimit(2)
                        }

                        Spacer(minLength: 8)

                        Button {
                            isShowingEventLog = true
                        } label: {
                            Image(systemName: "info.circle")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(ReserveDesign.mutedText)
                                .frame(width: 32, height: 32)
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Show event log")
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(ReserveDesign.bookingGreen)
                    .cornerRadius(18)
                }
            }
        }
    }

    private var nearbySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("NEARBY COMMUNITIES")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(ReserveDesign.tertiaryText)

            if filteredCourts.isEmpty {
                Text("RallyAI did not find a perfect match yet. Try social, morning, nearby, or competitive.")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(ReserveDesign.mutedText)
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(ReserveDesign.surface)
                    .cornerRadius(18)
            }

            ForEach(filteredCourts) { court in
                NavigationLink(
                    destination: CourtDetailView(
                        court: court,
                        bookingManager: bookingManager,
                        checkoutService: checkoutService
                    )
                ) {
                    CourtCard(court: court)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func endTime(from startTime: String) -> String {
        let components = startTime.split(separator: ":")
        if let hour = Int(components[0]) {
            return String(format: "%02d:00", hour + 1)
        }

        return startTime
    }

    private func formattedTime(_ time: String) -> String {
        time
    }

    private var normalizedSearchText: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private var aiSearchResponse: (title: String, summary: String)? {
        searchEngine.response(query: normalizedSearchText, results: filteredCourts, isListening: isVoiceListening)
    }

    private func simulateVoiceSearch() {
        withAnimation(.easeInOut(duration: 0.2)) {
            isVoiceListening = true
        }

        let prompts = searchEngine.voicePreviewPrompts
        let prompt = prompts[voicePromptIndex % prompts.count]
        voicePromptIndex += 1

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            withAnimation(.easeInOut(duration: 0.2)) {
                searchText = prompt
                isVoiceListening = false
            }
        }
    }

    private var featuredInsight: RallyInsight? {
        let sourceCourts = filteredCourts.isEmpty ? bookingManager.courts : filteredCourts
        let upcomingCount = bookingManager.bookings.filter { $0.scheduledDate >= .now }.count
        return searchEngine.featuredInsight(courts: sourceCourts, query: normalizedSearchText, upcomingCount: upcomingCount)
    }

}

private struct RallyAISearchEngine {
    let suggestedPrompts = [
        "Find me a social rally nearby",
        "Best morning match",
        "Most active community",
        "Competitive players today"
    ]

    let voicePreviewPrompts = [
        "Find me a social rally nearby",
        "Best morning match",
        "Competitive players today"
    ]

    func rankedCourts(_ courts: [Court], query: String) -> [Court] {
        guard !query.isEmpty else {
            return courts.sorted { score($0, query: query) > score($1, query: query) }
        }

        let matches = courts.filter { court in
            matchesFreeText(court, query: query) || matchesIntent(court, query: query)
        }

        return matches.sorted { score($0, query: query) > score($1, query: query) }
    }

    func response(query: String, results: [Court], isListening: Bool) -> (title: String, summary: String)? {
        if isListening {
            return (
                "Listening for rally intent",
                "Try social, morning, nearby, or competitive. RallyAI turns intent into a smarter court match."
            )
        }

        guard !query.isEmpty else {
            return nil
        }

        let count = results.count
        let noun = count == 1 ? "community" : "communities"

        if let best = results.first {
            return (
                "\(count) \(noun) matched",
                "Best result: \(best.name), \(best.rallyCompatibility)% fit, \(best.activePlayers) active players, \(String(format: "%.1f", best.distance)) km away."
            )
        }

        return (
            "No exact rally match",
            "RallyAI can still broaden the search if you remove one constraint."
        )
    }

    func featuredInsight(courts: [Court], query: String, upcomingCount: Int) -> RallyInsight? {
        guard let bestCourt = courts.max(by: { score($0, query: query) < score($1, query: query) }) else {
            return nil
        }

        let habitLine = upcomingCount == 0
            ? "Book one more rally this week and RallyAI can start building a consistency pattern for you."
            : "You already have \(upcomingCount) upcoming rally\(upcomingCount == 1 ? "" : "ies"). This one keeps your habit loop alive."

        return RallyInsight(
            title: "\(bestCourt.name) is your strongest next move",
            summary: "RallyAI ranks it highest right now because it blends a \(bestCourt.rallyCompatibility)% fit, \(bestCourt.activePlayers) active players nearby, and a short \(String(format: "%.1f", bestCourt.distance)) km trip. \(habitLine)",
            badges: [
                "\(bestCourt.rallyCompatibility)% fit",
                "\(bestCourt.activePlayers) players",
                bestCourt.rallyHabitCue
            ]
        )
    }

    private func score(_ court: Court, query: String) -> Double {
        var score = Double(court.rallyCompatibility) + Double(court.activePlayers) - (court.distance * 8)

        if query.contains("near") || query.contains("close") {
            score -= court.distance * 24
        }

        if query.contains("social") || query.contains("active") || query.contains("players") {
            score += Double(court.activePlayers)
        }

        if query.contains("competitive") || query.contains("match") || query.contains("best") {
            score += Double(court.rallyCompatibility) * 0.4
        }

        if query.contains("morning") && court.availableTimes.contains(where: { $0 < "12:00" }) {
            score += 18
        }

        return score
    }

    private func matchesFreeText(_ court: Court, query: String) -> Bool {
        court.name.localizedCaseInsensitiveContains(query) ||
        court.location.localizedCaseInsensitiveContains(query) ||
        court.sport.localizedCaseInsensitiveContains(query) ||
        court.type.localizedCaseInsensitiveContains(query)
    }

    private func matchesIntent(_ court: Court, query: String) -> Bool {
        var matched = false

        if query.contains("near") || query.contains("close") {
            matched = matched || court.distance <= 0.6
        }

        if query.contains("social") || query.contains("active") || query.contains("players") {
            matched = matched || court.activePlayers >= 18
        }

        if query.contains("competitive") || query.contains("match") || query.contains("best") {
            matched = matched || court.rallyCompatibility >= 90
        }

        if query.contains("morning") {
            matched = matched || court.availableTimes.contains { $0 < "12:00" }
        }

        if query.contains("weekend") {
            matched = matched || court.rallyHabitCue.localizedCaseInsensitiveContains("weekend")
        }

        return matched
    }
}

private struct HomeEventLogSheet: View {
    let events: [BookingEvent]
    let onDone: () -> Void

    var body: some View {
        ZStack {
            ReserveDesign.background.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Text("Event Log")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(ReserveDesign.primaryText)

                    Spacer()

                    Button(action: onDone) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundColor(ReserveDesign.mutedText)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close event log")
                }

                if events.isEmpty {
                    Text("No events yet")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(ReserveDesign.mutedText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(18)
                        .background(ReserveDesign.surface)
                        .cornerRadius(18)
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(events) { event in
                                HomeEventLogRow(event: event)
                            }
                        }
                        .padding(18)
                        .background(ReserveDesign.surface)
                        .cornerRadius(18)
                        .overlay(
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(ReserveDesign.darkDivider, lineWidth: 1)
                        )
                    }
                }
            }
            .padding(24)
        }
    }
}

private struct HomeEventLogRow: View {
    let event: BookingEvent

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(ReserveDesign.action)
                .frame(width: 8, height: 8)
                .padding(.top, 6)

            VStack(alignment: .leading, spacing: 4) {
                Text(event.message)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(ReserveDesign.primaryText)

                Text(formattedEventTime(event.createdAt))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(ReserveDesign.mutedText)
            }
        }
    }

    private func formattedEventTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, HH:mm:ss"
        return formatter.string(from: date)
    }
}

struct CourtCard: View {
    let court: Court

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text(court.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(ReserveDesign.primaryText)

                HStack(spacing: 8) {
                    Image(systemName: "location.circle")
                        .font(.system(size: 12))
                        .foregroundColor(ReserveDesign.mutedText)

                    Text(court.location)
                    Text("•")
                        .foregroundColor(ReserveDesign.tertiaryText)
                    Text("\(String(format: "%.1f", court.distance)) km")
                }
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(ReserveDesign.mutedText)

                HStack(spacing: 8) {
                    RallyBadge(text: "\(court.rallyCompatibility)% match")
                    RallyBadge(text: "\(court.activePlayers) players")
                }
            }

            Spacer()

            HStack(spacing: 4) {
                Image(systemName: "star.fill")
                    .foregroundColor(ReserveDesign.star)
                Text(String(format: "%.1f", court.rating))
                    .foregroundColor(ReserveDesign.primaryText)
            }
            .font(.system(size: 16, weight: .semibold))
        }
        .padding(18)
        .background(ReserveDesign.surface)
        .cornerRadius(18)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(ReserveDesign.darkDivider, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.4), radius: 6, x: 0, y: 4)
    }
}

private struct RallyBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(ReserveDesign.mutedText)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(ReserveDesign.chipMuted)
            .clipShape(Capsule())
    }
}

private struct AISearchPromptButton: View {
    let text: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(isSelected ? ReserveDesign.primaryText : ReserveDesign.mutedText)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isSelected ? ReserveDesign.bookingGreen : ReserveDesign.chipMuted)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct AISearchResponseCard: View {
    let title: String
    let summary: String
    let isListening: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: isListening ? "waveform" : "brain.head.profile")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(isListening ? ReserveDesign.action : ReserveDesign.star)
                .frame(width: 24, height: 24)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(ReserveDesign.primaryText)

                Text(summary)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(ReserveDesign.mutedText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ReserveDesign.bookingGreen.opacity(0.72))
        .cornerRadius(16)
    }
}

struct HomeView_Previews: PreviewProvider {
    static var previews: some View {
        HomeView(checkoutService: LocalReservationCheckoutService())
            .environmentObject(BookingManager())
            .environmentObject(BookingEventStore())
    }
}
