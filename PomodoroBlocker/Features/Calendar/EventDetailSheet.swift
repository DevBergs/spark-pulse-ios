import SwiftUI
import SwiftData
import AVFoundation
import QuickLook

// MARK: — EventDetailSheet
// Tap uz notikuma → Done / Move to next / Start Pomodoro

struct EventDetailSheet: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss

    let event: Event
    var onDate: Date = Date()
    var onActivate: ((Event) -> Void)? = nil

    @State private var showPomodoroSetup  = false
    @State private var selectedMinutes:   Int   = 25
    @State private var showAdjustLength:  Bool  = false
    @State private var showMoveConfirm    = false
    @State private var showEditSheet      = false
    @State private var showCompletionFlow = false
    @State private var showReschedule     = false
    @State private var rescheduleDate:    Date  = Date()
    @State private var showPostDone       = false
    @State private var checklistExpanded  = true
    @State private var fullscreenPhoto:   String? = nil
    @State private var player:            AVAudioPlayer? = nil
    @State private var playingAudio:      String? = nil
    @State private var previewDocURL:     URL?    = nil

    private let durationOptions = [15, 25, 45, 60, 90]

    var body: some View {
        VStack(spacing: 0) {
            // Handle + Edit button
            ZStack {
                Capsule()
                    .fill(Color.dsOutlineVariant.opacity(0.3))
                    .frame(width: 36, height: 4)

                HStack {
                    Spacer()
                    Button {
                        showEditSheet = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "pencil")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Edit")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundStyle(Color.dsPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.dsPrimary.opacity(0.1), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, 20)
                }
            }
            .padding(.top, 12)
            .padding(.bottom, 16)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {

                    // Header
                    HStack(alignment: .top, spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color(hex: event.color).opacity(0.15))
                                .frame(width: 48, height: 48)
                            Image(systemName: event.type.icon)
                                .font(.system(size: 20))
                                .foregroundStyle(Color(hex: event.color))
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(event.title)
                                .font(.system(size: 22, weight: .bold, design: .serif))
                                .foregroundStyle(Color.dsOnBackground)
                            HStack(spacing: 8) {
                                Text(event.timeDisplay)
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                                if !event.repeatDays.isEmpty {
                                    Text(repeatLabel)
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(Color.dsPrimary)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 2)
                                        .background(Color.dsPrimary.opacity(0.1), in: Capsule())
                                }
                            }
                        }
                        Spacer()
                    }

                    // Quick-launch apps
                    if !event.linkedAppNames.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(event.linkedAppNames.indices, id: \.self) { i in
                                    let name   = event.linkedAppNames[i]
                                    let scheme = i < event.linkedAppSchemes.count ? event.linkedAppSchemes[i] : ""
                                    let icon   = EventEditor.appCatalog.first(where: { $0.name == name })?.icon ?? "arrow.up.right.square"

                                    Button {
                                        if let url = URL(string: scheme) {
                                            UIApplication.shared.open(url)
                                        }
                                    } label: {
                                        HStack(spacing: 7) {
                                            Image(systemName: icon)
                                                .font(.system(size: 13, weight: .semibold))
                                            Text(name)
                                                .font(.system(size: 13, weight: .semibold))
                                        }
                                        .foregroundStyle(Color(hex: event.color))
                                        .padding(.horizontal, 14)
                                        .frame(height: 38)
                                        .background(Color(hex: event.color).opacity(0.1), in: Capsule())
                                        .overlay(Capsule().strokeBorder(Color(hex: event.color).opacity(0.25), lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // Notes
                    if !event.notes.isEmpty {
                        Text(event.notes)
                            .font(.system(size: 14))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    // Links
                    if !event.links.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("LINKS")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.5)
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                            VStack(spacing: 8) {
                                ForEach(event.links, id: \.self) { link in
                                    LinkPreviewCard(urlString: link)
                                }
                            }
                        }
                    }

                    // Photos
                    if !event.photoFilenames.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("PHOTOS")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.5)
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(event.photoFilenames, id: \.self) { filename in
                                        Button {
                                            fullscreenPhoto = filename
                                        } label: {
                                            if let img = UIImage(contentsOfFile: event.photoURL(filename).path) {
                                                Image(uiImage: img)
                                                    .resizable()
                                                    .scaledToFill()
                                                    .frame(width: 120, height: 120)
                                                    .clipped()
                                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                            }
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }

                    // Audio notes
                    if !event.audioFilenames.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("VOICE NOTES")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.5)
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                            VStack(spacing: 6) {
                                ForEach(event.audioFilenames.indices, id: \.self) { i in
                                    let filename = event.audioFilenames[i]
                                    let isPlaying = playingAudio == filename
                                    Button {
                                        toggleAudioPlayback(filename)
                                    } label: {
                                        HStack(spacing: 12) {
                                            ZStack {
                                                Circle()
                                                    .fill(Color.dsPrimary.opacity(isPlaying ? 0.2 : 0.1))
                                                    .frame(width: 40, height: 40)
                                                Image(systemName: isPlaying ? "stop.fill" : "play.fill")
                                                    .font(.system(size: 14, weight: .bold))
                                                    .foregroundStyle(Color.dsPrimary)
                                            }
                                            Text("Voice note \(i + 1)")
                                                .font(.system(size: 14, weight: .medium))
                                                .foregroundStyle(Color.dsOnBackground)
                                            Spacer()
                                            if isPlaying {
                                                Image(systemName: "waveform")
                                                    .font(.system(size: 13))
                                                    .foregroundStyle(Color.dsPrimary)
                                                    .symbolEffect(.variableColor.iterative)
                                            }
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 10)
                                        .background(
                                            isPlaying ? Color.dsPrimary.opacity(0.08) : Color.dsSurfaceLow,
                                            in: RoundedRectangle(cornerRadius: 12)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12)
                                                .strokeBorder(Color.dsPrimary.opacity(isPlaying ? 0.25 : 0.0), lineWidth: 1)
                                        )
                                        .animation(.easeInOut(duration: 0.2), value: isPlaying)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // Documents
                    if !event.documentFilenames.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("DOCUMENTS")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.5)
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                            VStack(spacing: 6) {
                                ForEach(event.documentFilenames, id: \.self) { filename in
                                    Button {
                                        previewDocURL = event.documentURL(filename)
                                    } label: {
                                        HStack(spacing: 12) {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 8)
                                                    .fill(Color.dsPrimary.opacity(0.1))
                                                    .frame(width: 40, height: 40)
                                                Image(systemName: docIcon(filename))
                                                    .font(.system(size: 16))
                                                    .foregroundStyle(Color.dsPrimary)
                                            }
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(filename)
                                                    .font(.system(size: 14, weight: .medium))
                                                    .foregroundStyle(Color.dsOnBackground)
                                                    .lineLimit(1)
                                                Text(fileSizeLabel(filename))
                                                    .font(.system(size: 11))
                                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                                            }
                                            Spacer()
                                            Image(systemName: "arrow.up.right.square")
                                                .font(.system(size: 14))
                                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 10)
                                        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
                                        .overlay(RoundedRectangle(cornerRadius: 12)
                                            .strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // Checklist — collapsible
                    if !event.checklist.isEmpty {
                        let doneCount = event.checklistDone.filter { $0 }.count
                        let total     = event.checklist.count
                        let allDone   = doneCount == total
                        let progress  = total > 0 ? CGFloat(doneCount) / CGFloat(total) : 0

                        VStack(alignment: .leading, spacing: 0) {

                            // ── Progress bar header ──────────────────────
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    HStack(spacing: 6) {
                                        Image(systemName: allDone ? "checkmark.circle.fill" : "arrow.triangle.branch")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(allDone ? Color.dsSuccess : Color.dsOnSurfaceVariant.opacity(0.5))
                                        Text(allDone ? "All steps done" : "Steps")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(allDone ? Color.dsSuccess : Color.dsOnSurfaceVariant.opacity(0.5))
                                    }
                                    Spacer()
                                    Text("\(doneCount) / \(total)")
                                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                                        .foregroundStyle(allDone ? Color.dsSuccess : Color.dsOnBackground)
                                    Button {
                                        withAnimation(.spring(response: 0.3)) { checklistExpanded.toggle() }
                                    } label: {
                                        Image(systemName: checklistExpanded ? "chevron.up" : "chevron.down")
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                                            .frame(width: 24, height: 24)
                                    }
                                    .buttonStyle(.plain)
                                }

                                // Full progress bar
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule()
                                            .fill(Color.dsOutlineVariant.opacity(0.15))
                                        Capsule()
                                            .fill(allDone ? Color.dsSuccess : Color.dsPrimary)
                                            .frame(width: max(4, geo.size.width * progress))
                                            .animation(.spring(response: 0.5), value: doneCount)
                                    }
                                }
                                .frame(height: 5)
                            }
                            .padding(.horizontal, 12)
                            .padding(.top, 12)
                            .padding(.bottom, 10)
                            .background(
                                allDone ? Color.dsSuccess.opacity(0.06) : Color.dsSurfaceLow,
                                in: RoundedRectangle(cornerRadius: 12)
                            )
                            .overlay(RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(
                                    allDone ? Color.dsSuccess.opacity(0.2) : Color.dsOutlineVariant.opacity(0.12),
                                    lineWidth: 1)
                            )

                            // Expanded list
                            if checklistExpanded {
                                VStack(spacing: 0) {
                                    ForEach(event.checklist.indices, id: \.self) { i in
                                        let done = i < event.checklistDone.count && event.checklistDone[i]
                                        Button {
                                            withAnimation(.spring(response: 0.2)) {
                                                while event.checklistDone.count <= i {
                                                    event.checklistDone.append(false)
                                                }
                                                event.checklistDone[i].toggle()
                                            }
                                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                        } label: {
                                            HStack(spacing: 10) {
                                                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                                                    .font(.system(size: 16))
                                                    .foregroundStyle(done
                                                        ? Color.dsSuccess
                                                        : Color.dsOutlineVariant.opacity(0.5))
                                                    .frame(width: 20)
                                                Text(event.checklist[i])
                                                    .font(.system(size: 14))
                                                    .foregroundStyle(done
                                                        ? Color.dsOnSurfaceVariant.opacity(0.3)
                                                        : Color.dsOnBackground)
                                                    .strikethrough(done, color: Color.dsOnSurfaceVariant.opacity(0.25))
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                            }
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 10)
                                        }
                                        .buttonStyle(.plain)
                                        .animation(.easeInOut(duration: 0.15), value: done)

                                        if i < event.checklist.count - 1 {
                                            Divider()
                                                .background(Color.dsOutlineVariant.opacity(0.1))
                                                .padding(.leading, 42)
                                        }
                                    }
                                }
                                .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12)
                                    .strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
                                .padding(.top, 6)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                            }
                        }
                    }

                    // Reschedule picker
                    if showReschedule {
                        rescheduleSection
                    }

                    // Pomodoro duration picker (shown when Start Pomodoro tapped)
                    if showPomodoroSetup {
                        pomodoroSetup
                    }

                    Spacer(minLength: 8)
                }
                .padding(.horizontal, 20)
            }

            // Action buttons
            actionButtons
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
                .padding(.top, 8)
        }
        .background(Color.dsBackground)
        .onAppear {
            if event.checklistDone.count != event.checklist.count {
                event.checklistDone = Array(repeating: false, count: event.checklist.count)
            }
            selectedMinutes = env.timerViewModel.workDuration / 60
            rescheduleDate  = Calendar.current.startOfDay(for: Date())
        }
        .quickLookPreview($previewDocURL)
        .sheet(isPresented: $showCompletionFlow) {
            CompletionFlowSheet(event: event) {
                dismiss()
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
            .presentationBackground(Color.dsBackground)
        }
        .sheet(isPresented: $showPostDone, onDismiss: { dismiss() }) {
            PostDoneSheet(eventTitle: event.title) { photo, note in
                savePostDone(photo: photo, note: note)
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
            .presentationBackground(Color.dsBackground)
        }
        .sheet(isPresented: $showEditSheet) {
            Group {
                if event.type == .reminder {
                    NewReminderSheet(editing: event)
                } else if event.type == .routine {
                    NewRoutineSheet(editing: event)
                } else {
                    NewTaskSheet(editing: event)
                }
            }
            .presentationBackground(Color.dsBackground)
            .presentationDragIndicator(.visible)
        }
        .fullScreenCover(item: Binding(
            get: { fullscreenPhoto.map { PhotoID(filename: $0) } },
            set: { fullscreenPhoto = $0?.filename }
        )) { photo in
            PhotoFullscreenView(filenames: event.photoFilenames, initial: photo.filename)
        }
    }

    // MARK: — Reschedule section

    private var rescheduleSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("MOVE TO")
                .font(.system(size: 10, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))

            DatePicker(
                "",
                selection: $rescheduleDate,
                in: Calendar.current.startOfDay(for: Date())...,
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .tint(Color.dsPrimary)

            HStack(spacing: 10) {
                Button {
                    moveToDate(rescheduleDate)
                } label: {
                    Text("Move")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.dsOnPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(Color.dsPrimary, in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation { showReschedule = false }
                } label: {
                    Text("Cancel")
                        .font(.system(size: 15))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.dsPrimary.opacity(0.15), lineWidth: 1))
        .transition(.opacity.combined(with: .move(edge: .bottom)))
    }

    // MARK: — Pomodoro setup

    private var pomodoroSetup: some View {
        let safeMins  = max(1, selectedMinutes)
        let totalMins = event.durationMinutes ?? safeMins
        let sessions  = max(1, totalMins / safeMins)
        let shortBreaks = max(0, sessions - 1)
        let longBreaks  = sessions / 4

        return VStack(alignment: .leading, spacing: 14) {

            // Header
            HStack(spacing: 10) {
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.dsPrimary)
                    .frame(width: 36, height: 36)
                    .background(Color.dsPrimary.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 2) {
                    Text("FOCUS PLAN")
                        .font(.system(size: 9, weight: .bold)).tracking(1.4)
                        .foregroundStyle(Color.dsPrimary.opacity(0.6))
                    Text(event.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.dsOnBackground)
                        .lineLimit(1)
                }
            }

            // Auto plan summary
            VStack(alignment: .leading, spacing: 6) {
                planRow(icon: "timer", text: "\(sessions) × \(safeMins) min focus block\(sessions > 1 ? "s" : "")")
                if shortBreaks > 0 {
                    planRow(icon: "cup.and.saucer", text: "\(shortBreaks) short break\(shortBreaks > 1 ? "s" : "") (5 min)")
                }
                if longBreaks > 0 {
                    planRow(icon: "figure.walk", text: "\(longBreaks) long break\(longBreaks > 1 ? "s" : "") (15 min)")
                }
                if event.durationMinutes == nil {
                    planRow(icon: "info.circle", text: "No duration set — using 1 session")
                }
            }
            .padding(12)
            .background(Color.dsPrimary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))

            // Adjust toggle
            Button {
                withAnimation(.spring(response: 0.3)) { showAdjustLength.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: showAdjustLength ? "chevron.up" : "slider.horizontal.3")
                        .font(.system(size: 11))
                    Text(showAdjustLength ? "Use suggested plan" : "Adjust session length")
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(Color.dsPrimary.opacity(0.6))
            }
            .buttonStyle(.plain)

            // Duration picker (only when adjusting)
            if showAdjustLength {
                HStack(spacing: 8) {
                    ForEach(durationOptions, id: \.self) { mins in
                        Button {
                            withAnimation(.spring(response: 0.2)) { selectedMinutes = mins }
                        } label: {
                            Text("\(mins)")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(selectedMinutes == mins ? Color.dsOnPrimary : Color.dsOnSurfaceVariant.opacity(0.6))
                                .frame(width: 44, height: 34)
                                .background(
                                    selectedMinutes == mins ? Color.dsPrimary : Color.dsSurfaceLow,
                                    in: RoundedRectangle(cornerRadius: 10)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    Text("min").font(.system(size: 11)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(14)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.dsPrimary.opacity(0.18), lineWidth: 1.5))
        .transition(.opacity.combined(with: .move(edge: .bottom)))
    }

    private func planRow(icon: String, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundStyle(Color.dsPrimary.opacity(0.5))
                .frame(width: 16)
            Text(text)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.dsOnBackground.opacity(0.7))
        }
    }

    // MARK: — Action buttons

    private var actionButtons: some View {
        VStack(spacing: 10) {
            if showPomodoroSetup {
                // START
                Button {
                    startPomodoro()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 14, weight: .bold))
                        Text("Start Focus · \(max(1, selectedMinutes)) min sessions")
                            .font(.system(size: 16, weight: .bold))
                    }
                    .foregroundStyle(Color.dsOnPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(Color.dsPrimary, in: RoundedRectangle(cornerRadius: 16))
                    .shadow(color: Color.dsPrimary.opacity(0.3), radius: 12, y: 4)
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation { showPomodoroSetup = false }
                } label: {
                    Text("Cancel")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                }
                .buttonStyle(.plain)

            } else {
                // Routines: Activate button (full width, primary)
                if event.type == .routine, let onActivate {
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        onActivate(event)
                        dismiss()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 14, weight: .bold))
                            Text("▶ Activate — start timer")
                                .font(.system(size: 15, weight: .bold))
                        }
                        .foregroundStyle(Color.dsOnPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color(hex: event.color), in: RoundedRectangle(cornerRadius: 16))
                        .shadow(color: Color(hex: event.color).opacity(0.3), radius: 12, y: 4)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 10) {
                    // Done / Undone — date-aware for routines
                    let isDoneOnThisDate = event.isDoneOn(onDate)
                    actionBtn(
                        icon:  "checkmark",
                        label: isDoneOnThisDate ? "Undone" : "Done",
                        color: Color.dsSuccess,
                        fill:  isDoneOnThisDate
                    ) {
                        if isDoneOnThisDate {
                            withAnimation { event.unmarkDone(on: onDate) }
                            dismiss()
                        } else {
                            if hasIncompleteChecklist {
                                showCompletionFlow = true
                            } else {
                                withAnimation { event.markDone(on: onDate) }
                                showPostDone = true
                            }
                        }
                    }

                    // Reschedule — tikai vienreizējiem uzdevumiem
                    if event.repeatDays.isEmpty && event.type != .reminder {
                        actionBtn(
                            icon:  "calendar.badge.clock",
                            label: "Reschedule",
                            color: Color.dsPrimary,
                            fill:  showReschedule
                        ) {
                            rescheduleDate = Calendar.current.startOfDay(for: Date())
                            withAnimation(.spring(response: 0.3)) {
                                showReschedule.toggle()
                                showPomodoroSetup = false
                            }
                        }
                    }

                    // Focus session
                    if event.type == .focus || event.type == .task || event.type == .routine {
                        actionBtn(
                            icon:  "brain.head.profile",
                            label: "Focus",
                            color: Color.dsPrimary,
                            fill:  showPomodoroSetup
                        ) {
                            if let dur = event.durationMinutes {
                                selectedMinutes = dur <= 20 ? 15 : dur <= 45 ? 25 : 25
                            } else {
                                selectedMinutes = max(1, env.timerViewModel.workDuration / 60)
                                if selectedMinutes == 0 { selectedMinutes = 25 }
                            }
                            showAdjustLength = false
                            withAnimation(.spring(response: 0.3)) {
                                showPomodoroSetup = true
                                showReschedule    = false
                            }
                        }
                    }
                }
            }
        }
    }

    private func actionBtn(icon: String, label: String, color: Color, fill: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                Text(label)
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(fill ? Color.white : color)
            .frame(maxWidth: .infinity)
            .frame(height: 64)
            .background(fill ? color : color.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(color.opacity(fill ? 0 : 0.2), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: — Helpers

    private var hasIncompleteChecklist: Bool {
        guard !event.checklist.isEmpty else { return false }
        return event.checklist.indices.contains { i in
            !(i < event.checklistDone.count && event.checklistDone[i])
        }
    }

    private var repeatLabel: String {
        let days = ["M","T","W","T","F","S","S"]
        let sorted = event.repeatDays.sorted()
        if sorted == [1,2,3,4,5] { return "Weekdays" }
        if sorted == [6,7]       { return "Weekend" }
        if sorted == [1,2,3,4,5,6,7] { return "Daily" }
        return sorted.map { days[$0-1] }.joined(separator: " ")
    }

    private func docIcon(_ filename: String) -> String {
        let ext = (filename as NSString).pathExtension.lowercased()
        switch ext {
        case "pdf":             return "doc.richtext"
        case "doc", "docx":    return "doc.text"
        case "xls", "xlsx":    return "tablecells"
        case "ppt", "pptx":    return "rectangle.on.rectangle"
        case "txt", "md":      return "doc.plaintext"
        default:               return "doc"
        }
    }

    private func fileSizeLabel(_ filename: String) -> String {
        let url  = event.documentURL(filename)
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size  = attrs[.size] as? Int else { return "—" }
        if size < 1024        { return "\(size) B" }
        if size < 1024 * 1024 { return String(format: "%.1f KB", Double(size) / 1024) }
        return String(format: "%.1f MB", Double(size) / 1_048_576)
    }

    private func toggleAudioPlayback(_ filename: String) {
        if playingAudio == filename {
            player?.stop()
            player = nil
            playingAudio = nil
            return
        }
        player?.stop()
        let url = event.audioURL(filename)
        if let p = try? AVAudioPlayer(contentsOf: url) {
            player = p
            playingAudio = filename
            p.play()
        }
    }

    private func savePostDone(photo: UIImage?, note: String) {
        if let img = photo,
           let jpeg = img.jpegData(compressionQuality: 0.8) {
            let filename = "\(UUID().uuidString).jpg"
            let url = Event.photoDirectory().appendingPathComponent(filename)
            try? jpeg.write(to: url)
            var updated = event.photoFilenames
            updated.append(filename)
            event.photoFilenames = updated
        }
        if !note.isEmpty {
            event.notes = event.notes.isEmpty ? note : "\(event.notes)\n\n\(note)"
        }
    }

    private func moveToDate(_ date: Date) {
        let cal = Calendar.current
        let h = cal.component(.hour,   from: event.startTime)
        let m = cal.component(.minute, from: event.startTime)
        event.startTime = cal.date(bySettingHour: h, minute: m, second: 0, of: date) ?? date
        if let et = event.endTime {
            let eh = cal.component(.hour,   from: et)
            let em = cal.component(.minute, from: et)
            event.endTime = cal.date(bySettingHour: eh, minute: em, second: 0, of: date)
        }
        dismiss()
    }

    private func startPomodoro() {
        let vm       = env.timerViewModel
        let safeMins = max(1, selectedMinutes)
        vm.activeEvent             = event
        vm.workDuration            = safeMins * 60
        vm.sessionsBeforeLongBreak = max(1, (event.durationMinutes ?? safeMins) / safeMins)
        vm.timeRemaining           = vm.workDuration
        vm.totalDuration           = vm.workDuration
        vm.sessionType             = .work
        vm.timerState              = .idle
        withAnimation(.spring(response: 0.3)) { env.selectedTab = 0 }
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            vm.start()
        }
    }
}

// MARK: — Photo helpers

private struct PhotoID: Identifiable {
    let filename: String
    var id: String { filename }
}

private struct PhotoFullscreenView: View {
    let filenames: [String]
    let initial:   String
    @Environment(\.dismiss) private var dismiss
    @State private var current: String

    init(filenames: [String], initial: String) {
        self.filenames = filenames
        self.initial   = initial
        _current       = State(initialValue: initial)
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()

            TabView(selection: $current) {
                ForEach(filenames, id: \.self) { filename in
                    if let img = UIImage(contentsOfFile: Event.photoDirectory().appendingPathComponent(filename).path) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .tag(filename)
                    }
                }
            }
            .tabViewStyle(.page(indexDisplayMode: filenames.count > 1 ? .always : .never))

            Button { dismiss() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(Color.white.opacity(0.8))
                    .shadow(radius: 4)
            }
            .buttonStyle(.plain)
            .padding(20)
            .padding(.top, 40)
        }
    }
}
