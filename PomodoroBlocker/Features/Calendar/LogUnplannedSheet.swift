import SwiftUI
import SwiftData

// MARK: — LogUnplannedSheet
// Quickly capture unplanned work you actually did.
// Saves as a completed Event so it appears in history and stats.

struct LogUnplannedSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss

    @State private var title:        String = ""
    @State private var durationMins: Double = 30
    @State private var endedAt:      Date   = Date()
    @State private var selectedColor: Int   = 3  // purple index
    @FocusState private var titleFocused: Bool

    private let cal = Calendar.current

    private var startTime: Date {
        cal.date(byAdding: .minute, value: -Int(durationMins), to: endedAt) ?? endedAt
    }

    private let durations: [(label: String, mins: Double)] = [
        ("15 min", 15), ("30 min", 30), ("45 min", 45),
        ("1 h", 60), ("1.5 h", 90), ("2 h", 120), ("3 h", 180)
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Handle
            Capsule()
                .fill(Color.dsOutlineVariant.opacity(0.3))
                .frame(width: 36, height: 4)
                .padding(.top, 16)
                .padding(.bottom, 20)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    Image(systemName: "clock.badge.plus")
                        .font(.system(size: 18))
                        .foregroundStyle(Color(hex: "9B9EC7"))
                        .frame(width: 40, height: 40)
                        .background(Color(hex: "9B9EC7").opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("LOG UNPLANNED WORK")
                            .font(.system(size: 9, weight: .bold)).tracking(1.3)
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                        Text("What did you actually do?")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Color.dsOnBackground)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 20)

            VStack(spacing: 12) {
                // Title
                TextField("e.g. Worked on client project…", text: $title)
                    .font(.system(size: 15))
                    .focused($titleFocused)
                    .padding(14)
                    .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(titleFocused ? Color.dsPrimary.opacity(0.4) : Color.dsOutlineVariant.opacity(0.12), lineWidth: 1.5))

                // Duration chips
                VStack(alignment: .leading, spacing: 8) {
                    Text("HOW LONG?")
                        .font(.system(size: 9, weight: .bold)).tracking(1.3)
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(durations, id: \.mins) { d in
                                Button {
                                    withAnimation(.spring(response: 0.25)) { durationMins = d.mins }
                                } label: {
                                    Text(d.label)
                                        .font(.system(size: 13, weight: durationMins == d.mins ? .bold : .regular))
                                        .foregroundStyle(durationMins == d.mins ? Color.dsOnPrimary : Color.dsOnBackground.opacity(0.7))
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(
                                            durationMins == d.mins ? Color.dsPrimary : Color.dsSurfaceLow,
                                            in: Capsule()
                                        )
                                }
                                .buttonStyle(.plain)
                                .sensoryFeedback(.selection, trigger: durationMins)
                            }
                        }
                    }
                }

                // Time summary
                HStack(spacing: 8) {
                    Image(systemName: "clock")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                    Text(timeSummary)
                        .font(.system(size: 13))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.55))
                    Spacer()
                    // Adjust end time
                    DatePicker("", selection: $endedAt, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .tint(Color.dsPrimary)
                        .font(.system(size: 12))
                }
                .padding(12)
                .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
            }
            .padding(.horizontal, 24)

            Spacer()

            // Save
            Button {
                save()
            } label: {
                Text(title.isEmpty ? "Add a title first" : "Log it")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity).frame(height: 54)
                    .background(title.isEmpty ? Color.dsOnSurfaceVariant.opacity(0.2) : Color.dsPrimary,
                                in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .disabled(title.isEmpty)
            .padding(.horizontal, 24)
            .padding(.bottom, 36)
        }
        .onAppear { titleFocused = true }
    }

    private var timeSummary: String {
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        return "\(f.string(from: startTime)) – \(f.string(from: endedAt))  (\(Int(durationMins)) min)"
    }

    private func save() {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let event = Event(
            title:      title.trimmingCharacters(in: .whitespaces),
            startTime:  startTime,
            endTime:    endedAt,
            type:       .task,
            notifyMins: 0
        )
        event.isDone    = true
        event.doneDate  = endedAt
        context.insert(event)
        dismiss()
    }
}
