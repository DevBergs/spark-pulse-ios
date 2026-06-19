import SwiftUI
import SwiftData

// MARK: — StatsView — Week Action System

struct StatsView: View {
    @Query(sort: \Event.title) private var allEvents: [Event]

    private let cal = Calendar.current

    // Only routines and focus — the "planned work" types
    private var tracked: [Event] {
        allEvents.filter { $0.type == .routine || $0.type == .focus }
                 .filter { !$0.repeatDays.isEmpty } // must repeat (has weekly schedule)
    }

    // MARK: — Week range

    private var weekRange: ClosedRange<Date> {
        let monday = cal.dateInterval(of: .weekOfYear, for: Date())?.start
            ?? cal.startOfDay(for: Date())
        let sunday = cal.date(byAdding: .day, value: 7, to: monday)!
        return monday...sunday
    }

    // Days left in week including today (Mon=7, Tue=6 ... Sun=1)
    private var daysLeftThisWeek: Int {
        let weekday = cal.component(.weekday, from: Date()) // Sun=1
        let iso = weekday == 1 ? 7 : weekday - 1           // Mon=1…Sun=7
        return max(1, 8 - iso)
    }

    // MARK: — Totals

    private var totalPlanned: Int {
        tracked.reduce(0) { $0 + $1.repeatDays.count }
    }

    private var totalDone: Int {
        tracked.reduce(0) { $0 + $1.doneCount(in: weekRange) }
    }

    private var totalLeft: Int {
        max(0, totalPlanned - totalDone)
    }

    private var dailyTarget: Int {
        guard totalLeft > 0 else { return 0 }
        return Int(ceil(Double(totalLeft) / Double(daysLeftThisWeek)))
    }

    private enum WeekStatus { case done, bonus, behind, onTrack }

    private var weekStatus: WeekStatus {
        if totalLeft == 0                              { return .done }
        if totalDone > totalPlanned                    { return .bonus }
        if totalLeft > 0 && daysLeftThisWeek <= 2      { return .behind }
        return .onTrack
    }

    // MARK: — Body

    var body: some View {
        ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {

                    // Header
                    VStack(alignment: .leading, spacing: 6) {
                        Text("THIS WEEK")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(2)
                            .foregroundStyle(Color.dsPrimary)
                        Text("Week Actions")
                            .font(.system(size: 36, weight: .bold, design: .serif))
                            .foregroundStyle(Color.dsOnBackground)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 68)
                    .padding(.bottom, 28)

                    if tracked.isEmpty {
                        emptyState
                    } else {
                        VStack(spacing: 16) {
                            summaryBlock
                            if totalLeft > 0 { dailyTargetBlock }
                            categoryBlock
                        }
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.bottom, 120)
        }
        .background(Color.dsBackground.ignoresSafeArea())
        .navigationBarHidden(true)
    }

    // MARK: — Summary block

    private var summaryBlock: some View {
        VStack(alignment: .leading, spacing: 16) {

            // Status badge
            HStack(spacing: 6) {
                Text(statusEmoji)
                    .font(.system(size: 13))
                Text(statusLabel)
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(statusColor)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(statusColor.opacity(0.1), in: Capsule())

            // Numbers
            HStack(alignment: .bottom, spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .lastTextBaseline, spacing: 6) {
                        Text("\(totalDone)")
                            .font(.system(size: 52, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.dsOnBackground)
                        Text("/ \(totalPlanned)")
                            .font(.system(size: 22, weight: .medium, design: .monospaced))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                            .padding(.bottom, 6)
                    }
                    Text("done this week")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                }

                Spacer()

                if totalLeft > 0 {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("\(totalLeft)")
                            .font(.system(size: 36, weight: .bold, design: .monospaced))
                            .foregroundStyle(weekStatus == .behind ? Color.red : Color.dsOnSurfaceVariant.opacity(0.5))
                        Text("left")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                    }
                }
            }
        }
        .padding(20)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20)
            .strokeBorder(statusColor.opacity(0.2), lineWidth: 1.5))
    }

    // MARK: — Daily target block

    private var dailyTargetBlock: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Text("To stay on track today")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text("→")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Color.dsPrimary)
                    Text("\(dailyTarget)")
                        .font(.system(size: 32, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.dsOnBackground)
                    Text(dailyTarget == 1 ? "task" : "tasks")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                        .padding(.bottom, 2)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(daysLeftThisWeek)")
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                Text("days left")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Color.dsPrimary.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16)
            .strokeBorder(Color.dsPrimary.opacity(0.15), lineWidth: 1))
    }

    // MARK: — Category breakdown

    private var categoryBlock: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("BREAKDOWN")
                .font(.system(size: 9, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                .padding(.horizontal, 4)

            VStack(spacing: 1) {
                ForEach(tracked) { event in
                    categoryRow(event)
                    if event.id != tracked.last?.id {
                        Divider()
                            .background(Color.dsOutlineVariant.opacity(0.1))
                            .padding(.leading, 16)
                    }
                }
            }
            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
        }
    }

    private func categoryRow(_ event: Event) -> some View {
        let planned = event.repeatDays.count
        let done    = event.doneCount(in: weekRange)
        let left    = max(0, planned - done)
        let isBonus = done > planned
        let isDone  = left == 0

        return HStack(spacing: 12) {
            // Color bar
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(hex: event.color))
                .frame(width: 3, height: 36)

            // Name
            Text(event.title)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Color.dsOnBackground)
                .lineLimit(1)

            Spacer()

            // done / planned
            HStack(alignment: .lastTextBaseline, spacing: 3) {
                Text("\(done)")
                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.dsOnBackground)
                Text("/ \(planned)")
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
            }
            .frame(width: 60, alignment: .trailing)

            // Status chip
            if isDone && isBonus {
                statusChip("🔥", Color.orange)
            } else if isDone {
                statusChip("Done", Color.dsSuccess)
            } else {
                Text("Left \(left)")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                    .frame(width: 52, alignment: .trailing)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
    }

    private func statusChip(_ label: String, _ color: Color) -> some View {
        Text(label)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.1), in: Capsule())
            .frame(width: 52, alignment: .trailing)
    }

    // MARK: — Status helpers

    private var statusEmoji: String {
        switch weekStatus {
        case .done:    return "🟢"
        case .bonus:   return "🔥"
        case .behind:  return "⚠️"
        case .onTrack: return "📍"
        }
    }

    private var statusLabel: String {
        switch weekStatus {
        case .done:    return "DONE"
        case .bonus:   return "BONUS"
        case .behind:  return "BEHIND"
        case .onTrack: return "ON TRACK"
        }
    }

    private var statusColor: Color {
        switch weekStatus {
        case .done:    return Color.dsSuccess
        case .bonus:   return Color.orange
        case .behind:  return Color.red
        case .onTrack: return Color.dsPrimary
        }
    }

    // MARK: — Empty state

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "calendar.badge.checkmark")
                .font(.system(size: 36))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.15))
            Text("No weekly routines yet")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
            Text("Add a routine in Calendar with repeat days — it will appear here automatically")
                .font(.system(size: 12))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.18))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 40)
        .padding(.top, 40)
    }
}
