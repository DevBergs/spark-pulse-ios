import SwiftUI
import SwiftData

// MARK: — CompletionFlowSheet
// Shown when user taps Done but checklist has incomplete items.
// Gives 3 choices:
//   1. Move incomplete → next occurrence (routine) or new task (one-time)
//   2. Mark all done anyway
//   3. Cancel

struct CompletionFlowSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss

    let event:    Event
    var onDone:   () -> Void   // called after any final action → closes parent sheet

    // MARK: — Computed

    private var incompleteItems: [(index: Int, text: String)] {
        event.checklist.indices.compactMap { i in
            let done = i < event.checklistDone.count && event.checklistDone[i]
            return done ? nil : (i, event.checklist[i])
        }
    }

    private var doneCount: Int {
        event.checklistDone.filter { $0 }.count
    }

    private var isRoutine: Bool { !event.repeatDays.isEmpty }

    private var nextDateLabel: String {
        guard let next = event.moveToNext() else { return "next occurrence" }
        let f = DateFormatter()
        f.dateFormat = "EEEE, MMM d"
        return f.string(from: next)
    }

    // MARK: — Body

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // ── Header ────────────────────────────────────────────────
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Image(systemName: "checklist")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color(hex: "E8A838"))
                    Text("\(incompleteItems.count) items not done")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.dsOnBackground)
                    Spacer()
                    if doneCount > 0 {
                        Text("\(doneCount) done")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.dsSuccess)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.dsSuccess.opacity(0.1), in: Capsule())
                    }
                }
                Text(isRoutine
                     ? "What should happen with the remaining items?"
                     : "What do you want to do with incomplete tasks?")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 16)

            // ── Incomplete items preview ───────────────────────────────
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    ForEach(incompleteItems.prefix(5), id: \.index) { item in
                        HStack(spacing: 10) {
                            Circle()
                                .stroke(Color.dsOutlineVariant.opacity(0.4), lineWidth: 1.5)
                                .frame(width: 16, height: 16)
                            Text(item.text)
                                .font(.system(size: 13))
                                .foregroundStyle(Color.dsOnBackground)
                                .lineLimit(1)
                            Spacer()
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 7)

                        if item.index < (incompleteItems.prefix(5).last?.index ?? 0) {
                            Divider()
                                .background(Color.dsOutlineVariant.opacity(0.08))
                                .padding(.leading, 46)
                        }
                    }
                    if incompleteItems.count > 5 {
                        Text("+ \(incompleteItems.count - 5) more")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                            .padding(.horizontal, 20)
                            .padding(.vertical, 6)
                    }
                }
                .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
                .padding(.horizontal, 16)
            }
            .frame(maxHeight: 200)

            // ── Actions ───────────────────────────────────────────────
            VStack(spacing: 10) {

                // PRIMARY — Move incomplete
                Button { moveIncomplete() } label: {
                    HStack(spacing: 10) {
                        Image(systemName: isRoutine ? "arrow.clockwise" : "plus.square.dashed")
                            .font(.system(size: 15, weight: .semibold))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(isRoutine
                                 ? "Move to \(nextDateLabel)"
                                 : "Create new task with remaining")
                                .font(.system(size: 15, weight: .bold))
                            Text(isRoutine
                                 ? "\(incompleteItems.count) items carry over"
                                 : "Same time, same details")
                                .font(.system(size: 11))
                                .opacity(0.7)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .opacity(0.4)
                    }
                    .foregroundStyle(Color.dsOnPrimary)
                    .padding(.horizontal, 16)
                    .frame(height: 60)
                    .background(Color.dsPrimary, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)

                // SECONDARY — Mark all done
                Button { markAllDone() } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14))
                        Text("Mark everything done")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(Color.dsSuccess)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(Color.dsSuccess.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.dsSuccess.opacity(0.2), lineWidth: 1))
                }
                .buttonStyle(.plain)

                // TERTIARY — Cancel
                Button { dismiss() } label: {
                    Text("Cancel")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 12)
        }
    }

    // MARK: — Actions

    private func moveIncomplete() {
        let texts = incompleteItems.map { $0.text }

        if isRoutine {
            // Routine: remove completed items, keep only incomplete, reset done states
            event.checklist     = texts
            event.checklistDone = Array(repeating: false, count: texts.count)
            event.markDone()
        } else {
            // One-time task: create new task with incomplete items only
            let newEvent = Event(
                title:      event.title,
                startTime:  event.startTime,
                endTime:    event.endTime,
                type:       event.type,
                repeatDays: [],
                checklist:  texts,
                notifyMins: event.notifyMins,
                colorIndex: event.colorIndex
            )
            newEvent.notes = event.notes
            context.insert(newEvent)
            event.markDone()
        }

        dismiss()
        onDone()
    }

    private func markAllDone() {
        event.checklistDone = Array(repeating: true, count: event.checklist.count)
        event.markDone()
        dismiss()
        onDone()
    }
}
