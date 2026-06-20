import SwiftUI

struct BookingConfirmationView: View {
    let booking: Booking
    let onDone: () -> Void

    var body: some View {
        ZStack {
            ReserveDesign.background.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer(minLength: 0)

                Circle()
                    .fill(ReserveDesign.success)
                    .frame(width: 80, height: 80)
                    .overlay(
                        Image(systemName: "checkmark")
                            .font(.system(size: 38, weight: .medium))
                            .foregroundColor(.white)
                    )

                VStack(spacing: 8) {
                    Text("Rally Confirmed!")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(ReserveDesign.primaryText)

                    Text("Your court and rally window are set")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(ReserveDesign.mutedText)
                }
                .padding(.top, 24)

                VStack(spacing: 16) {
                    BookingDetailRow(label: "Community", value: booking.court.name, emphasize: false)
                    BookingDetailRow(label: "Date", value: booking.formattedDate, emphasize: false)
                    BookingDetailRow(label: "Time", value: booking.time, emphasize: false)

                    Divider()
                        .overlay(ReserveDesign.darkDivider)

                    BookingDetailRow(
                        label: "Total",
                        value: "€\(String(format: "%.2f", booking.total))",
                        emphasize: true
                    )
                }
                .padding(24)
                .frame(maxWidth: .infinity)
                .background(ReserveDesign.surface)
                .cornerRadius(18)
                .padding(.top, 40)

                Button(action: onDone) {
                    Text("Done")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(ReserveDesign.primaryText)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(ReserveDesign.action)
                        .cornerRadius(24)
                }
                .padding(.top, 32)

                Spacer(minLength: 0)
            }
            .frame(maxWidth: 390)
            .padding(.horizontal, 20)
            .padding(.vertical, 48)
        }
    }
}

struct BookingDetailRow: View {
    let label: String
    let value: String
    let emphasize: Bool

    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 16, weight: emphasize ? .semibold : .medium))
                .foregroundColor(emphasize ? ReserveDesign.primaryText : ReserveDesign.mutedText)

            Spacer()

            Text(value)
                .font(.system(size: 16, weight: emphasize ? .bold : .semibold))
                .foregroundColor(emphasize ? ReserveDesign.action : ReserveDesign.primaryText)
        }
    }
}

struct BookingConfirmationView_Previews: PreviewProvider {
    static var previews: some View {
        BookingConfirmationView(
            booking: Booking(
                id: "1",
                court: Court.sampleCourts[0],
                date: Date(),
                time: "11:00",
                total: 15.00
            ),
            onDone: {}
        )
    }
}
