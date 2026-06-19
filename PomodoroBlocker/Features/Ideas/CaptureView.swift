import SwiftUI
import SwiftData
import AVFoundation

// MARK: — CaptureView
// Ideas inbox — captured voice memos and text ideas.

struct CaptureView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \IdeaItem.createdAt, order: .reverse) private var ideas: [IdeaItem]

    @EnvironmentObject private var env: AppEnvironment
    @State private var showRecording    = false
    @State private var showTextInput    = false
    @State private var newTitle         = ""
    @State private var newPriority:     IdeaPriority = .medium
    @State private var player:          AVAudioPlayer? = nil
    @State private var playingID:       PersistentIdentifier? = nil
    @State private var promoteIdea:        IdeaItem? = nil   // → NewTaskSheet
    @State private var promoteAsReminder:  IdeaItem? = nil   // → NewReminderSheet
    @State private var actionIdea:         IdeaItem? = nil
    @State private var addToActivation:    IdeaItem? = nil   // → ActivationPickerSheet
    @State private var poppingID:          PersistentIdentifier? = nil
    @FocusState private var fieldFocused: Bool

    @State private var ideaStarters:    [String] = []

    // Sorted: high → medium → low, then by date within each group
    private var sortedIdeas: [IdeaItem] {
        ideas.sorted {
            if $0.priority != $1.priority { return $0.priority < $1.priority }
            return $0.createdAt > $1.createdAt
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 0) {
                // Header
                VStack(alignment: .leading, spacing: 6) {
                    Text("CAPTURE")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(2)
                        .foregroundStyle(Color.dsPrimary)
                    Text("Ideas")
                        .font(.system(size: 36, weight: .bold, design: .serif))
                        .foregroundStyle(Color.dsOnBackground)
                }
                .padding(.horizontal, 20)
                .padding(.top, 68) // 52 header + 16 design buffer
                .padding(.bottom, 12)

                // AI idea starters
                if !ideaStarters.isEmpty {
                    ideaStartersRow
                        .padding(.bottom, 16)
                }

                if sortedIdeas.isEmpty {
                    emptyState
                } else {
                    ideasList
                }
            }

            // Bottom action area
            bottomBar
        }
        .background(Color.dsBackground.ignoresSafeArea())
        .navigationBarHidden(true)
        .task {
            guard Config.aiEnabled, ideaStarters.isEmpty else { return }
            ideaStarters = await AIInsightService.shared.ideaStarters(count: 4)
        }
        .fullScreenCover(isPresented: $showRecording) {
            RecordingOverlay()
        }
        .sheet(item: $promoteIdea) { idea in
            NewTaskSheet(
                prefillTitle: idea.title,
                onSaved: { popDelete(idea) }
            )
            .presentationBackground(Color.dsBackground)
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $promoteAsReminder) { idea in
            NewReminderSheet(prefillTitle: idea.title, onSaved: { popDelete(idea) })
                .presentationBackground(Color.dsBackground)
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $actionIdea) { idea in
            IdeaActionSheet(idea: idea) {
                promoteIdea = idea
                actionIdea = nil
            } onAddAsReminder: {
                promoteAsReminder = idea
                actionIdea = nil
            } onAddToActivation: {
                addToActivation = idea
                actionIdea = nil
            } onDelete: {
                context.delete(idea)
                actionIdea = nil
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationBackground(Color.dsBackground)
        }
        .sheet(item: $addToActivation) { idea in
            ActivationPickerSheet(ideaText: idea.title) {
                popDelete(idea)
            }
            .presentationBackground(Color.dsBackground)
            .presentationDragIndicator(.visible)
        }
        .onChange(of: showTextInput) { _, show in
            if show { fieldFocused = true }
        }
    }

    // MARK: — AI idea starters row

    private var ideaStartersRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: "sparkle")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(Color.dsPrimary.opacity(0.5))
                Text("SPARK AN IDEA")
                    .font(.system(size: 8, weight: .bold))
                    .tracking(1.4)
                    .foregroundStyle(Color.dsPrimary.opacity(0.5))
            }
            .padding(.horizontal, 20)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ideaStarters, id: \.self) { starter in
                        Button {
                            withAnimation(.spring(response: 0.3)) {
                                newTitle = starter
                                showTextInput = true
                                fieldFocused = true
                            }
                        } label: {
                            Text(starter)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Color.dsOnBackground.opacity(0.75))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 20))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20)
                                        .strokeBorder(Color.dsPrimary.opacity(0.15), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: — Bottom bar

    private var bottomBar: some View {
        VStack(spacing: 0) {
            // Text input row — slides in when showTextInput = true
            if showTextInput {
                VStack(spacing: 8) {
                    // Priority selector
                    HStack(spacing: 6) {
                        ForEach([IdeaPriority.high, .medium, .low], id: \.rawValue) { p in
                            let selected = newPriority == p
                            Button {
                                withAnimation(.spring(response: 0.2)) { newPriority = p }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: p.icon)
                                        .font(.system(size: 11, weight: .semibold))
                                    Text(p.label)
                                        .font(.system(size: 12, weight: .semibold))
                                }
                                .foregroundStyle(selected ? Color.white : Color(hex: p.color).opacity(0.8))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    selected ? Color(hex: p.color) : Color(hex: p.color).opacity(0.1),
                                    in: Capsule()
                                )
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16)

                    // Text input row
                    HStack(spacing: 8) {
                        HStack(spacing: 0) {
                            // Priority dot
                            Circle()
                                .fill(Color(hex: newPriority.color))
                                .frame(width: 8, height: 8)
                                .padding(.leading, 14)

                            TextField("Write your idea…", text: $newTitle)
                                .font(.system(size: 15))
                                .foregroundStyle(Color.dsOnBackground)
                                .focused($fieldFocused)
                                .submitLabel(.done)
                                .onSubmit { saveTextIdea() }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 13)
                        }
                        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .strokeBorder(Color(hex: newPriority.color).opacity(0.4), lineWidth: 1.5)
                        )
                        .animation(.spring(response: 0.2), value: newTitle.isEmpty)
                        .animation(.easeInOut(duration: 0.2), value: newPriority.rawValue)

                        Button {
                            withAnimation(.spring(response: 0.3)) {
                                showTextInput = false
                                newTitle = ""
                                newPriority = .medium
                                fieldFocused = false
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                                .frame(width: 36, height: 36)
                                .background(Color.dsSurfaceLow, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.top, 12)
                .padding(.bottom, 8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // Two action buttons
            HStack(spacing: 10) {
                // Write / Save
                let isSaveMode = showTextInput && !newTitle.trimmingCharacters(in: .whitespaces).isEmpty
                Button {
                    if isSaveMode {
                        saveTextIdea()
                    } else {
                        withAnimation(.spring(response: 0.3)) {
                            showTextInput.toggle()
                            if !showTextInput { newTitle = "" }
                        }
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: isSaveMode ? "checkmark" : "pencil")
                            .font(.system(size: 15, weight: .semibold))
                        Text(isSaveMode ? "Save" : "Write")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(showTextInput ? Color.dsOnPrimary : Color.dsPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(
                        showTextInput ? Color.dsPrimary : Color.dsPrimary.opacity(0.1),
                        in: RoundedRectangle(cornerRadius: 14)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(
                                showTextInput ? Color.clear : Color.dsPrimary.opacity(0.2),
                                lineWidth: 1
                            )
                    )
                }
                .buttonStyle(.plain)
                .animation(.spring(response: 0.2), value: isSaveMode)

                // Voice
                Button { showRecording = true } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "mic.fill")
                            .font(.system(size: 15, weight: .semibold))
                        Text("Record")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(Color.dsPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Color.dsPrimary.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(Color.dsPrimary.opacity(0.2), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, showTextInput ? 0 : 12)
            .padding(.bottom, 100)
        }
        .background(
            Color.dsBackground.opacity(0.92)
                .background(.ultraThinMaterial)
                .ignoresSafeArea(edges: .bottom)
        )
        .overlay(
            Rectangle()
                .fill(Color.dsOutlineVariant.opacity(0.12))
                .frame(height: 1),
            alignment: .top
        )
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: showTextInput)
    }

    // MARK: — List

    private var ideasList: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 8) {
                ForEach(sortedIdeas) { idea in
                    if poppingID != idea.id {
                        ideaRow(idea)
                            .transition(.asymmetric(
                                insertion: .opacity.combined(with: .scale(scale: 0.95)),
                                removal: .scale(scale: 1.4).combined(with: .opacity)
                            ))
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 220)
            .padding(.top, 4)
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.65), value: poppingID)
    }

    private func popDelete(_ idea: IdeaItem) {
        // 1. Mark as popping → triggers scale-up + fade animation
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
            poppingID = idea.id
        }
        // 2. Delete from SwiftData after animation completes
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            context.delete(idea)
            poppingID = nil
        }
    }

    private func ideaRow(_ idea: IdeaItem) -> some View {
        let p = idea.ideaPriority
        return Button { actionIdea = idea } label: {
            HStack(spacing: 12) {
                // Priority bar
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color(hex: p.color))
                    .frame(width: 3, height: 36)

                // Play / type icon
                if idea.audioURL != nil {
                    Button {
                        togglePlayback(idea)
                    } label: {
                        Image(systemName: playingID == idea.id ? "stop.fill" : "play.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color(hex: p.color))
                            .frame(width: 32, height: 32)
                            .background(Color(hex: p.color).opacity(0.1), in: Circle())
                    }
                    .buttonStyle(.plain)
                } else {
                    Image(systemName: p.icon)
                        .font(.system(size: 14))
                        .foregroundStyle(Color(hex: p.color).opacity(0.6))
                        .frame(width: 32, height: 32)
                }

                VStack(alignment: .leading, spacing: 3) {
                    if !idea.title.isEmpty {
                        Text(idea.title)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Color.dsOnBackground)
                            .lineLimit(2)
                    } else {
                        Text("Voice memo")
                            .font(.system(size: 15))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                    }
                    Text(idea.createdAt.formatted(.relative(presentation: .named)))
                        .font(.system(size: 11))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                }

                Spacer()

                Image(systemName: "ellipsis")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(hex: p.color).opacity(0.04), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Color(hex: p.color).opacity(0.15), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: — Empty state

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "lightbulb")
                .font(.system(size: 36))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.15))
            Text("No ideas yet")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
            Text("Tap Write or Record below")
                .font(.system(size: 12))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.18))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, 140)
    }

    // MARK: — Helpers

    private func saveTextIdea() {
        let t = newTitle.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        context.insert(IdeaItem(title: t, priority: newPriority))
        newTitle = ""
        newPriority = .medium
        withAnimation(.spring(response: 0.3)) { showTextInput = false }
        fieldFocused = false
    }

    private func togglePlayback(_ idea: IdeaItem) {
        if playingID == idea.id {
            player?.stop()
            player = nil
            playingID = nil
            return
        }
        guard let url = idea.audioURL else { return }
        player?.stop()
        if let p = try? AVAudioPlayer(contentsOf: url) {
            player    = p
            playingID = idea.id
            p.play()
        }
    }
}

// MARK: — Idea Action Sheet

struct IdeaActionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let idea: IdeaItem
    var onAddToCalendar:    () -> Void
    var onAddAsReminder:    () -> Void
    var onAddToActivation:  () -> Void
    var onDelete:           () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // Priority badge
            let p = idea.ideaPriority
            HStack(spacing: 6) {
                Image(systemName: p.icon)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(hex: p.color))
                Text(p.label.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Color(hex: p.color))
                Spacer()
                Text(idea.createdAt.formatted(.relative(presentation: .named)))
                    .font(.system(size: 11))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 12)

            // Full idea text
            if !idea.title.isEmpty {
                ScrollView(showsIndicators: false) {
                    Text(idea.title)
                        .font(.system(size: 17, weight: .regular))
                        .foregroundStyle(Color.dsOnBackground)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 8)
                }
                .frame(maxHeight: 200)
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "waveform")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                    Text("Voice memo")
                        .font(.system(size: 15))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }

            Divider()
                .background(Color.dsOutlineVariant.opacity(0.12))
                .padding(.top, 8)

            // Action buttons
            VStack(spacing: 8) {
                // Task
                Button {
                    dismiss()
                    onAddToCalendar()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.circle.fill").font(.system(size: 15))
                        Text("Add as Task").font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(Color.dsOnPrimary)
                    .frame(maxWidth: .infinity).frame(height: 48)
                    .background(Color.dsPrimary, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)

                // Reminder
                Button {
                    dismiss()
                    onAddAsReminder()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "bell.fill").font(.system(size: 15))
                        Text("Set as Reminder").font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(Color.dsPrimary)
                    .frame(maxWidth: .infinity).frame(height: 48)
                    .background(Color.dsPrimary.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.dsPrimary.opacity(0.25), lineWidth: 1))
                }
                .buttonStyle(.plain)

                // Add to Activation (checklist item)
                Button {
                    dismiss()
                    onAddToActivation()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "arrow.triangle.branch").font(.system(size: 15))
                        Text("Add to Activation").font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(Color(hex: "82C91E"))
                    .frame(maxWidth: .infinity).frame(height: 48)
                    .background(Color(hex: "82C91E").opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color(hex: "82C91E").opacity(0.25), lineWidth: 1))
                }
                .buttonStyle(.plain)

                Button(role: .destructive) {
                    dismiss()
                    onDelete()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "trash").font(.system(size: 14))
                        Text("Delete").font(.system(size: 14, weight: .medium))
                    }
                    .foregroundStyle(Color.red.opacity(0.8))
                    .frame(maxWidth: .infinity).frame(height: 46)
                    .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.red.opacity(0.15), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 28)
        }
    }
}

// MARK: — ActivationPickerSheet

struct ActivationPickerSheet: View {
    let ideaText:  String
    var onAdded:   () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss
    @Query(sort: \Event.title)   private var allEvents: [Event]

    private var routines: [Event] { allEvents.filter { $0.type == .routine } }

    var body: some View {
        NavigationStack {
            Group {
                if routines.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "arrow.triangle.branch")
                            .font(.system(size: 40)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.2))
                        Text("No activations yet")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                        Text("Create a routine first in the Activations tab.")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(routines) { routine in
                        Button {
                            routine.checklist.append(ideaText)
                            if routine.checklistDone.count < routine.checklist.count {
                                routine.checklistDone.append(false)
                            }
                            dismiss()
                            onAdded()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: routine.categoryEnum?.icon ?? "repeat")
                                    .font(.system(size: 14))
                                    .foregroundStyle(Color(hex: routine.color))
                                    .frame(width: 34, height: 34)
                                    .background(Color(hex: routine.color).opacity(0.1),
                                                in: RoundedRectangle(cornerRadius: 9))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(routine.title)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Color.dsOnBackground)
                                    Text("\(routine.checklist.count) steps already")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                                }
                                Spacer()
                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(Color(hex: "82C91E"))
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Add to Activation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                }
            }
        }
    }
}
