import SwiftUI
import SwiftData

// MARK: — MoveEventSheet
// Lightweight "reschedule" sheet — only date + time, no other fields.
// Access via long-press → "Move to…" on any calendar event.

struct MoveEventSheet: View {
    @Environment(\.dismiss) private var dismiss

    let event: Event

    @State private var targetDate: Date
    @State private var targetTime: Date
    @State private var moved = false

    private let cal = Calendar.current

    init(event: Event) {
        self.event = event
        _targetDate = State(initialValue: cal.startOfDay(for: event.startTime))
        _targetTime = State(initialValue: event.startTime)
    }

    var body: some View {
        VStack(spacing: 0) {

            // Handle + title
            VStack(spacing: 16) {
                Capsule()
                    .fill(Color.dsOutlineVariant.opacity(0.3))
                    .frame(width: 36, height: 4)

                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color(hex: event.color))
                        .frame(width: 4, height: 22)
                    Text(event.title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.dsOnBackground)
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(Color.dsPrimary.opacity(0.6))
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 20)

            Divider().opacity(0.08).padding(.horizontal, 24)

            // Pickers
            VStack(spacing: 0) {

                // Date
                HStack {
                    Label("Date", systemImage: "calendar")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                    Spacer()
                    DatePicker("", selection: $targetDate, displayedComponents: .date)
                        .labelsHidden()
                        .tint(Color.dsPrimary)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 14)

                Divider().opacity(0.06).padding(.horizontal, 24)

                // Time (only if event has a time component)
                HStack {
                    Label("Time", systemImage: "clock")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                    Spacer()
                    DatePicker("", selection: $targetTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .tint(Color.dsPrimary)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
            }
            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, 20)
            .padding(.top, 16)

            Spacer()

            // Move button
            Button {
                applyMove()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.system(size: 16))
                    Text("Move to \(formattedTarget)")
                        .font(.system(size: 16, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(Color.dsPrimary, in: RoundedRectangle(cornerRadius: 16))
                .shadow(color: Color.dsPrimary.opacity(0.25), radius: 10, y: 4)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 24)
            .padding(.bottom, 36)
        }
    }

    // MARK: — Helpers

    private var formattedTarget: String {
        let df = DateFormatter()
        let tf = DateFormatter()
        tf.dateFormat = "HH:mm"

        if cal.isDateInToday(targetDate)     { df.dateFormat = "'today'" }
        else if cal.isDateInTomorrow(targetDate) { df.dateFormat = "'tomorrow'" }
        else { df.dateFormat = "EEE d MMM" }

        return "\(df.string(from: targetDate)), \(tf.string(from: targetTime))"
    }

    private func applyMove() {
        // Build new startTime: combine targetDate's day with targetTime's h:m
        let h = cal.component(.hour,   from: targetTime)
        let m = cal.component(.minute, from: targetTime)
        guard let newStart = cal.date(bySettingHour: h, minute: m, second: 0, of: targetDate) else { return }

        // Preserve duration if endTime exists
        if let oldEnd = event.endTime {
            let duration = oldEnd.timeIntervalSince(event.startTime)
            event.endTime = newStart.addingTimeInterval(duration)
        }

        event.startTime = newStart

        // If it was a one-time event on a different day, it needs to move its date
        // (repeatDays = [] means one-time — startTime date IS the day)

        dismiss()
    }
}
