import SwiftUI
import SwiftData

// MARK: — EveningCheckInView (3-phase daily check-in)
//
// Morning  (5–11):  sleep + mood/energy + today's intentions
// Midday   (12–16): energy update + water + food + movement so far
// Evening  (17–23): final mood/stress + activities + reflection
// Summary: shown when all 3 phases are complete

struct EveningCheckInView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss

    var recentLogs: [DayLog]
    @Query(sort: \Event.startTime) private var allEvents: [Event]

    private var todayPlannedEvents: [Event] {
        allEvents.filter { $0.isActive(on: Date()) && !$0.isDoneToday }
                 .sorted { $0.startTimeOn(Date()) < $1.startTimeOn(Date()) }
    }

    // MARK: — Current phase (time-based, overridable)

    @State private var selectedPhase: CheckInPhase

    private var cal: Calendar { Calendar.current }

    private var logDate: Date { cal.startOfDay(for: Date()) }

    private var todayLog: DayLog? {
        recentLogs.first { cal.isDate($0.date, inSameDayAs: Date()) }
    }

    // MARK: — Shared fields

    @State private var sleepHours:   Double          = 7.5
    @State private var sleepQuality: Int             = 2
    @State private var morningMood:  Int             = 3
    @State private var morningEnergy: Int            = 3
    @State private var intentions:   [String]        = ["", "", ""]

    @State private var middayEnergy:      Int             = 3
    @State private var water:            Int             = 4
    @State private var foodTypes:        Set<FoodType>   = []

    @State private var morningFoodTypes: Set<FoodType>   = []
    @State private var eveningFoodTypes: Set<FoodType>   = []

    @State private var eveningMood:   Int            = 3
    @State private var eveningEnergy: Int            = 3
    @State private var stress:        Int            = 2
    @State private var activities:    Set<DayActivity> = []
    @State private var wentOutdoors:  Bool           = false
    @State private var notes:         String         = ""

    @State private var addToCalendar:  Bool     = true
    @State private var forceEditPhase: Bool     = false
    @State private var pickedEventIDs: Set<UUID> = []  // intentions picked from existing events (no duplicate)

    @FocusState private var intentionFocus: Int?
    @FocusState private var notesFocused:   Bool

    // MARK: — Step within phase
    @State private var step = 0

    // MARK: — Init

    init(recentLogs: [DayLog] = []) {
        self.recentLogs = recentLogs
        let hour = Calendar.current.component(.hour, from: Date())
        let phase: CheckInPhase = hour < 12 ? .morning : hour < 17 ? .midday : .evening
        _selectedPhase = State(initialValue: phase)
    }

    // MARK: — Body

    var body: some View {
        ZStack {
            Color.dsBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar

                // Phase selector
                phaseSelector
                    .padding(.horizontal, 24)
                    .padding(.bottom, 16)

                // If all 3 done → summary (unless editing)
                if !forceEditPhase, let log = todayLog,
                   log.morningChecked && log.middayChecked && log.eveningChecked {
                    summaryView(log: log)
                } else if !forceEditPhase && phaseAlreadyDone {
                    phaseAlreadyDoneView
                } else {
                    ScrollView(showsIndicators: false) {
                        Group {
                            switch selectedPhase {
                            case .morning: morningPhaseContent
                            case .midday:  middayPhaseContent
                            case .evening: eveningPhaseContent
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 32)
                        .animation(.spring(response: 0.38, dampingFraction: 0.82), value: step)
                    }

                    ctaButton
                }
            }
        }
        .onAppear { prefill() }
        .onChange(of: selectedPhase) { _, _ in step = 0; forceEditPhase = false; prefill() }
    }

    // MARK: — Top bar

    private var topBar: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                    .frame(width: 32, height: 32)
                    .background(Color.dsOnBackground.opacity(0.05), in: Circle())
            }
            .buttonStyle(.plain)

            Spacer()

            Text("Daily Check-in")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.dsOnBackground)

            Spacer()
            Color.clear.frame(width: 32, height: 32)
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 16)
    }

    // MARK: — Phase selector

    private var phaseSelector: some View {
        HStack(spacing: 0) {
            ForEach(CheckInPhase.allCases) { phase in
                phasePill(phase)
            }
        }
        .background(Color.dsOnBackground.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
    }

    private func phasePill(_ phase: CheckInPhase) -> some View {
        let done     = phaseIsDone(phase)
        let selected = selectedPhase == phase

        return Button {
            withAnimation(.spring(response: 0.3)) {
                selectedPhase = phase
            }
        } label: {
            VStack(spacing: 2) {
                HStack(spacing: 4) {
                    if done {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(Color(hex: "82C91E"))
                    }
                    Text(phase.label)
                        .font(.system(size: 12, weight: selected ? .bold : .regular))
                        .foregroundStyle(selected ? Color.dsOnBackground : Color.dsOnSurfaceVariant.opacity(0.5))
                }
                Text(phase.timeRange)
                    .font(.system(size: 9))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                selected ? Color.dsSurfaceLow : Color.clear,
                in: RoundedRectangle(cornerRadius: 10)
            )
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.25), value: selected)
    }

    // MARK: — Phase already done

    private var phaseAlreadyDone: Bool {
        guard let log = todayLog else { return false }
        switch selectedPhase {
        case .morning: return log.morningChecked
        case .midday:  return log.middayChecked
        case .evening: return log.eveningChecked
        }
    }

    private func phaseIsDone(_ phase: CheckInPhase) -> Bool {
        guard let log = todayLog else { return false }
        switch phase {
        case .morning: return log.morningChecked
        case .midday:  return log.middayChecked
        case .evening: return log.eveningChecked
        }
    }

    private var phaseAlreadyDoneView: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 52))
                .foregroundStyle(Color(hex: "82C91E"))
            Text("\(selectedPhase.label) logged ✓")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Color.dsOnBackground)
            Text("You can tap another phase above,\nor close this window.")
                .font(.system(size: 14))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                .multilineTextAlignment(.center)
            Button {
                withAnimation(.spring(response: 0.3)) {
                    step = 0
                    forceEditPhase = true
                }
            } label: {
                Text("Edit this phase")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.dsPrimary)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.dsPrimary.opacity(0.08), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.dsPrimary.opacity(0.2), lineWidth: 1))
            }
            .buttonStyle(.plain)
            Spacer()
        }
        .padding(.horizontal, 32)
    }

    // MARK: — CTA

    private var ctaButton: some View {
        let isLast = isLastStep
        return Button {
            intentionFocus = nil
            notesFocused   = false
            if isLast { savePhase(); dismiss() }
            else { withAnimation { step += 1 } }
        } label: {
            Text(isLast ? "Save \(selectedPhase.label)" : "Continue")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity).frame(height: 54)
                .background(Color.dsPrimary, in: RoundedRectangle(cornerRadius: 16))
                .shadow(color: Color.dsPrimary.opacity(0.25), radius: 12, y: 6)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 24)
        .padding(.bottom, 40)
    }

    private var isLastStep: Bool {
        switch selectedPhase {
        case .morning: return step >= 1   // 2 steps (0,1)
        case .midday:  return step >= 1   // 2 steps (0,1)
        case .evening: return step >= 1   // 2 steps (0,1)
        }
    }

    // MARK: — MORNING PHASE (2 steps)

    @ViewBuilder
    private var morningPhaseContent: some View {
        switch step {
        case 0: morningSleepStep
        default: morningIntentionsStep
        }
    }

    private var morningSleepStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            stepHeader(emoji: "🌙", title: "How did you sleep?", subtitle: "Last night's sleep shapes everything today.")

            // Sleep hours
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("HOURS SLEPT").labelStyle()
                    Spacer()
                    Text(String(format: "%.1f hours", sleepHours))
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundStyle(sleepColor)
                }
                Slider(value: $sleepHours, in: 3...12, step: 0.5).tint(sleepColor)
                HStack {
                    Text("3h"); Spacer()
                    Text("Optimal: 7–9h").font(.system(size: 10)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                    Spacer(); Text("12h")
                }
                .font(.system(size: 10)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
            }

            // Sleep quality
            VStack(alignment: .leading, spacing: 10) {
                Text("QUALITY").labelStyle()
                HStack(spacing: 10) {
                    qualityBtn(value: 1, emoji: "😵", label: "Restless")
                    qualityBtn(value: 2, emoji: "😐", label: "Okay")
                    qualityBtn(value: 3, emoji: "😌", label: "Refreshed")
                }
            }

            // Morning mood + energy
            faceRating(label: "MORNING MOOD", icons: ["😞","😕","😐","🙂","😄"],
                       hints: ["Rough start, low motivation","Below average, a bit flat",
                                "Neutral, okay","Positive, feeling good","Excellent, great mood"],
                       value: $morningMood)
            faceRating(label: "MORNING ENERGY", icons: ["🪫","😴","⚡️","🔋","🚀"],
                       hints: ["Completely drained, exhausted","Low, hard to get going",
                                "Steady, manageable","High, feeling active","Peak — ready to go"],
                       value: $morningEnergy)

            mealSection(phase: .morning, binding: $morningFoodTypes, label: "BREAKFAST")
        }
    }

    private var morningIntentionsStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepHeader(emoji: "🎯", title: "3 intentions\nfor today.", subtitle: "Type a new task — or pick one from your plan.")

            VStack(spacing: 12) {
                ForEach(0..<3, id: \.self) { i in
                    intentionSlot(index: i)
                }
            }

            scienceNote("Writing goals increases achievement probability by 42%. New intentions get added to your Calendar automatically.")
        }
    }

    private func intentionSlot(index: Int) -> some View {
        let isPicked = !intentions[index].isEmpty &&
                       todayPlannedEvents.contains { $0.title == intentions[index] && pickedEventIDs.contains($0.id) }

        return VStack(alignment: .leading, spacing: 6) {
            // Number + text field row
            HStack(spacing: 10) {
                // Number badge
                ZStack {
                    Circle()
                        .fill(intentions[index].isEmpty ? Color.dsOutlineVariant.opacity(0.12) : Color.dsPrimary)
                        .frame(width: 24, height: 24)
                    Text("\(index + 1)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(intentions[index].isEmpty ? Color.dsOnSurfaceVariant.opacity(0.4) : .white)
                }

                // Text field
                TextField(index == 0 ? "Most important task…" : index == 1 ? "Second priority…" : "Third priority…",
                          text: $intentions[index])
                    .font(.system(size: 14, weight: isPicked ? .semibold : .regular))
                    .foregroundStyle(isPicked ? Color.dsPrimary : Color.dsOnBackground)
                    .focused($intentionFocus, equals: index)
                    .submitLabel(index < 2 ? .next : .done)
                    .onSubmit { intentionFocus = index < 2 ? index + 1 : nil }

                // Clear button
                if !intentions[index].isEmpty {
                    Button {
                        withAnimation { intentions[index] = ""; pickedEventIDs = pickedEventIDs.filter { id in
                            !todayPlannedEvents.contains { $0.id == id && $0.title == intentions[index] }
                        }}
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                isPicked ? Color.dsPrimary.opacity(0.06) : Color.dsSurfaceLow,
                in: RoundedRectangle(cornerRadius: 12)
            )
            .overlay(RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    isPicked ? Color.dsPrimary.opacity(0.3) :
                    intentionFocus == index ? Color.dsPrimary.opacity(0.35) :
                    Color.dsOutlineVariant.opacity(0.12),
                    lineWidth: isPicked || intentionFocus == index ? 1.5 : 1
                ))

            // Today's plan chips — always visible below each empty slot
            if !todayPlannedEvents.isEmpty && intentions[index].isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(availableEvents(for: index)) { event in
                            Button {
                                withAnimation(.spring(response: 0.25)) {
                                    intentions[index] = event.title
                                    pickedEventIDs.insert(event.id)
                                    intentionFocus = nil
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    RoundedRectangle(cornerRadius: 1.5)
                                        .fill(Color(hex: event.color))
                                        .frame(width: 3, height: 12)
                                    Text(event.title)
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(Color.dsOnBackground.opacity(0.75))
                                        .lineLimit(1)
                                    Text(event.timeDisplay)
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.dsSurfaceLow, in: Capsule())
                                .overlay(Capsule().strokeBorder(Color.dsOutlineVariant.opacity(0.15), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.leading, 34)
                }
            }
        }
    }

    // Events not yet picked for other intention slots
    private func availableEvents(for slotIndex: Int) -> [Event] {
        let usedTitles = intentions.enumerated()
            .filter { $0.offset != slotIndex && !$0.element.isEmpty }
            .map(\.element)
        return todayPlannedEvents.filter { !usedTitles.contains($0.title) }
    }

    // MARK: — MIDDAY PHASE (2 steps)

    @ViewBuilder
    private var middayPhaseContent: some View {
        switch step {
        case 0: middayEnergyWaterStep
        default: middayFoodMovementStep
        }
    }

    private var middayEnergyWaterStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            stepHeader(emoji: "⚡️", title: "Midday check.", subtitle: "How are you holding up? Quick, honest snapshot.")

            faceRating(label: "ENERGY RIGHT NOW", icons: ["🪫","😴","⚡️","🔋","🚀"],
                       hints: ["Running on empty","Low, struggling to focus",
                                "Holding steady","Good energy, productive","Firing on all cylinders"],
                       value: $middayEnergy)

            // Water
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("WATER SO FAR").labelStyle()
                    Spacer()
                    Text("\(water) glasses")
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundStyle(waterColor)
                }
                LazyVGrid(columns: Array(repeating: .init(.flexible()), count: 8), spacing: 6) {
                    ForEach(1...8, id: \.self) { i in
                        Button { water = water == i ? i - 1 : i } label: {
                            Image(systemName: i <= water ? "drop.fill" : "drop")
                                .font(.system(size: 22))
                                .foregroundStyle(i <= water ? Color(hex: "4A9EFF") : Color.dsOutlineVariant.opacity(0.3))
                        }
                        .buttonStyle(.plain)
                    }
                }
                if water < 4 {
                    Text("⚠️ Drink more — dehydration mimics fatigue and poor focus.")
                        .font(.system(size: 11))
                        .foregroundStyle(Color(hex: "E8A838").opacity(0.8))
                }
            }
        }
    }

    private var middayFoodMovementStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            stepHeader(emoji: "🥗", title: "Food & movement\nso far.", subtitle: "What have you eaten and how have you moved?")

            mealSection(phase: .midday, binding: $foodTypes, label: "LUNCH SO FAR")

            VStack(alignment: .leading, spacing: 10) {
                Text("MOVEMENT SO FAR").labelStyle()
                LazyVGrid(columns: Array(repeating: .init(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach(DayActivity.allCases, id: \.self) { act in activityPill(act) }
                }
            }
        }
    }

    // MARK: — EVENING PHASE (2 steps)

    @ViewBuilder
    private var eveningPhaseContent: some View {
        switch step {
        case 0: eveningStateStep
        default: eveningReflectStep
        }
    }

    private var eveningStateStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            stepHeader(emoji: "🌆", title: "End of day.", subtitle: "Final check — how did today go?")

            faceRating(label: "MOOD", icons: ["😞","😕","😐","🙂","😄"],
                       hints: ["Rough day, feeling down","Below average, a bit low",
                                "Okay, neutral","Good — mostly positive","Excellent day, great mood"],
                       value: $eveningMood)
            faceRating(label: "ENERGY", icons: ["🪫","😴","⚡️","🔋","🚀"],
                       hints: ["Completely depleted","Low energy, tired",
                                "Steady, got through the day","Energised, productive day","High energy all day"],
                       value: $eveningEnergy)
            faceRating(label: "STRESS", icons: ["😌","🙂","😐","😤","🤯"],
                       hints: ["Fully relaxed, calm","Mostly calm, minor tensions",
                                "Moderate — noticeable but manageable","High stress, hard to focus","Overwhelmed, too much"],
                       value: $stress,
                       note: "1 = relaxed · 5 = overwhelmed")

            mealSection(phase: .evening, binding: $eveningFoodTypes, label: "DINNER")

            // Outdoors toggle
            Button { withAnimation { wentOutdoors.toggle() } } label: {
                HStack(spacing: 12) {
                    Image(systemName: wentOutdoors ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 22))
                        .foregroundStyle(wentOutdoors ? Color(hex: "82C91E") : Color.dsOutlineVariant.opacity(0.4))
                    Text("I spent time outdoors today")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.dsOnBackground)
                    Spacer()
                }
                .padding(14)
                .background(wentOutdoors ? Color(hex: "82C91E").opacity(0.07) : Color.dsSurfaceLow,
                             in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(wentOutdoors ? Color(hex: "82C91E").opacity(0.35) : Color.dsOutlineVariant.opacity(0.12),
                                   lineWidth: wentOutdoors ? 1.5 : 1))
            }
            .buttonStyle(.plain)
        }
    }

    private var eveningReflectStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            stepHeader(emoji: "📝", title: "One moment\nof reflection.", subtitle: "What made today good? What would you do differently?")

            // Activities
            VStack(alignment: .leading, spacing: 10) {
                Text("TODAY'S ACTIVITIES").labelStyle()
                LazyVGrid(columns: Array(repeating: .init(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach(DayActivity.allCases, id: \.self) { act in activityPill(act) }
                }
            }

            // Notes
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.dsOnBackground.opacity(0.04))
                    .overlay(RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(notesFocused ? Color.dsPrimary.opacity(0.4) : Color.dsOutlineVariant.opacity(0.2), lineWidth: 1.5))
                    .frame(minHeight: 110)
                if notes.isEmpty {
                    Text("A few words about your day…")
                        .font(.system(size: 15))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.28))
                        .padding(18)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $notes)
                    .focused($notesFocused)
                    .font(.system(size: 15))
                    .foregroundStyle(Color.dsOnBackground)
                    .scrollContentBackground(.hidden)
                    .padding(14)
                    .frame(minHeight: 110)
            }
        }
    }

    // MARK: — Summary view

    private func summaryView(log: DayLog) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                stepHeader(emoji: "🌟", title: "Today complete.", subtitle: "Here's your full day summary.")

                // Stats grid
                LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 8) {
                    summaryPill(icon: "moon.fill",        label: "Sleep",  value: String(format: "%.1fh", log.sleepHours),            color: Color(hex: "9B9EC7"))
                    summaryPill(icon: "face.smiling",     label: "Mood",   value: log.moodLabel,                                      color: Color(hex: "82C91E"))
                    summaryPill(icon: "bolt.fill",        label: "Energy", value: log.energyLabel,                                    color: Color.dsPrimary)
                    summaryPill(icon: "drop.fill",        label: "Water",  value: "\(log.waterGlasses) glasses",                     color: Color(hex: "4A9EFF"))
                    summaryPill(icon: "brain.head.profile", label: "Stress", value: log.stressLabel,                                  color: Color(hex: "E8A838"))
                    summaryPill(icon: "figure.walk",      label: "Active", value: log.activities.isEmpty ? "—" : "\(log.activities.count) act.", color: Color(hex: "82C91E"))
                }

                // Intentions
                if !log.intentions.filter({ !$0.isEmpty }).isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("TODAY'S INTENTIONS").labelStyle()
                        ForEach(log.intentions.filter { !$0.isEmpty }, id: \.self) { i in
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color(hex: "82C91E").opacity(0.7))
                                Text(i)
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.dsOnBackground.opacity(0.8))
                            }
                        }
                    }
                }

                // Notes
                if !log.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("REFLECTION").labelStyle()
                        Text(log.notes)
                            .font(.system(size: 13))
                            .foregroundStyle(Color.dsOnBackground.opacity(0.7))
                            .lineSpacing(3)
                    }
                    .padding(14)
                    .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
                }

                Button { dismiss() } label: {
                    Text("Close")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity).frame(height: 54)
                        .background(Color.dsPrimary, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 40)
        }
    }

    private func summaryPill(icon: String, label: String, value: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundStyle(color)
                .frame(width: 28, height: 28)
                .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 1) {
                Text(label).font(.system(size: 9)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                Text(value).font(.system(size: 12, weight: .bold)).foregroundStyle(Color.dsOnBackground)
            }
            Spacer()
        }
        .padding(8)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: — Reusable components

    private func stepHeader(emoji: String, title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(emoji).font(.system(size: 36))
            Text(title)
                .font(.system(size: 24, weight: .bold, design: .serif))
                .foregroundStyle(Color.dsOnBackground)
            Text(subtitle)
                .font(.system(size: 14))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
        }
    }

    private func faceRating(label: String, icons: [String], hints: [String] = [],
                             value: Binding<Int>, note: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label).labelStyle()
                if let n = note { Spacer(); Text(n).font(.system(size: 9)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25)) }
            }
            HStack(spacing: 0) {
                ForEach(1...5, id: \.self) { i in
                    Button { value.wrappedValue = i } label: {
                        VStack(spacing: 4) {
                            Text(icons[i-1]).font(.system(size: 26))
                                .scaleEffect(value.wrappedValue == i ? 1.2 : 0.85)
                                .animation(.spring(response: 0.25), value: value.wrappedValue)
                            Circle().fill(value.wrappedValue == i ? Color.dsPrimary : Color.clear)
                                .frame(width: 4, height: 4)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.selection, trigger: value.wrappedValue)
                }
            }
            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))

            // Hint for selected value
            if !hints.isEmpty, value.wrappedValue >= 1 {
                let idx = min(value.wrappedValue - 1, hints.count - 1)
                Text(hints[idx])
                    .font(.system(size: 11))
                    .foregroundStyle(Color.dsPrimary.opacity(0.6))
                    .padding(.horizontal, 4)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                    .animation(.easeInOut(duration: 0.2), value: value.wrappedValue)
            }
        }
    }

    private func qualityBtn(value: Int, emoji: String, label: String) -> some View {
        let sel = sleepQuality == value
        return Button { sleepQuality = value } label: {
            VStack(spacing: 6) {
                Text(emoji).font(.system(size: 26))
                Text(label).font(.system(size: 11, weight: sel ? .bold : .regular))
                    .foregroundStyle(sel ? Color.dsPrimary : Color.dsOnSurfaceVariant.opacity(0.5))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 12)
            .background(sel ? Color.dsPrimary.opacity(0.09) : Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .strokeBorder(sel ? Color.dsPrimary.opacity(0.4) : Color.dsOutlineVariant.opacity(0.12), lineWidth: sel ? 1.5 : 1))
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: sleepQuality)
    }

    private func foodPill(_ ft: FoodType) -> some View {
        let sel = foodTypes.contains(ft)
        let c   = Color(hex: ft.color)
        return Button {
            if sel { foodTypes.remove(ft) } else { foodTypes.insert(ft) }
        } label: {
            VStack(alignment: .leading, spacing: sel ? 4 : 0) {
                HStack(spacing: 8) {
                    Image(systemName: ft.icon).font(.system(size: 14))
                        .foregroundStyle(sel ? c : Color.dsOnSurfaceVariant.opacity(0.4)).frame(width: 20)
                    Text(ft.rawValue).font(.system(size: 13, weight: sel ? .semibold : .regular))
                        .foregroundStyle(sel ? Color.dsOnBackground : Color.dsOnSurfaceVariant.opacity(0.55))
                    Spacer()
                    if !ft.isHealthy {
                        Image(systemName: "exclamationmark.circle")
                            .font(.system(size: 10))
                            .foregroundStyle(c.opacity(sel ? 0.7 : 0.2))
                    }
                }
                // Examples shown when selected
                if sel {
                    Text(ft.examples)
                        .font(.system(size: 10))
                        .foregroundStyle(c.opacity(0.65))
                        .lineLimit(2)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding(.horizontal, 12).padding(.vertical, sel ? 10 : 10)
            .background(sel ? c.opacity(0.09) : Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .strokeBorder(sel ? c.opacity(0.4) : Color.dsOutlineVariant.opacity(0.12), lineWidth: sel ? 1.5 : 1))
            .animation(.spring(response: 0.3), value: sel)
        }
        .buttonStyle(.plain).sensoryFeedback(.selection, trigger: foodTypes.count)
    }

    private func activityPill(_ act: DayActivity) -> some View {
        let sel = activities.contains(act)
        let c: Color = act.isPhysical ? Color.dsPrimary : Color(hex: "9B9EC7")
        return Button {
            if sel { activities.remove(act) } else { activities.insert(act) }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: act.icon).font(.system(size: 18))
                    .foregroundStyle(sel ? c : Color.dsOnSurfaceVariant.opacity(0.4))
                Text(act.rawValue).font(.system(size: 11, weight: sel ? .semibold : .regular))
                    .foregroundStyle(sel ? c : Color.dsOnSurfaceVariant.opacity(0.45))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 12)
            .background(sel ? c.opacity(0.09) : Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .strokeBorder(sel ? c.opacity(0.4) : Color.dsOutlineVariant.opacity(0.12), lineWidth: sel ? 1.5 : 1))
        }
        .buttonStyle(.plain).sensoryFeedback(.selection, trigger: activities.count)
    }

    private func scienceNote(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle").font(.system(size: 11))
                .foregroundStyle(Color.dsPrimary.opacity(0.4)).padding(.top, 1)
            Text(text).font(.system(size: 11)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                .lineSpacing(2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .background(Color.dsPrimary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: — Meal food pill (generic — accepts any Set binding)

    private func mealFoodPill(_ ft: FoodType, binding: Binding<Set<FoodType>>) -> some View {
        let sel = binding.wrappedValue.contains(ft)
        let c   = Color(hex: ft.color)
        return Button {
            if sel { binding.wrappedValue.remove(ft) } else { binding.wrappedValue.insert(ft) }
        } label: {
            VStack(alignment: .leading, spacing: sel ? 8 : 0) {

                // Header row — always visible
                HStack(spacing: 8) {
                    Image(systemName: ft.icon)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(sel ? c : Color.dsOnSurfaceVariant.opacity(0.4))
                        .frame(width: 18)
                    Text(ft.rawValue)
                        .font(.system(size: 13, weight: sel ? .bold : .regular))
                        .foregroundStyle(sel ? Color.dsOnBackground : Color.dsOnSurfaceVariant.opacity(0.6))
                    Spacer()
                    if !ft.isHealthy {
                        Image(systemName: sel ? "exclamationmark.triangle.fill" : "exclamationmark.circle")
                            .font(.system(size: 10))
                            .foregroundStyle(c.opacity(sel ? 0.8 : 0.2))
                    } else if sel {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(c.opacity(0.7))
                    }
                }

                // Examples — shown when selected
                if sel {
                    Text(ft.examples)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(c.opacity(0.75))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .transition(.opacity.combined(with: .move(edge: .top)))

                    // Brain effect — the educational insight
                    HStack(alignment: .top, spacing: 5) {
                        Image(systemName: "brain.head.profile")
                            .font(.system(size: 9))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                            .padding(.top, 1)
                        Text(ft.brainEffect)
                            .font(.system(size: 10))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.55))
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, sel ? 12 : 10)
            .background(sel ? c.opacity(0.06) : Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .strokeBorder(sel ? c.opacity(0.4) : Color.dsOutlineVariant.opacity(0.12),
                              lineWidth: sel ? 1.5 : 1))
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: sel)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: sel)
    }

    // MARK: — Meal fact (science tip based on what was eaten)

    private func mealFact(phase: CheckInPhase, selected: Set<FoodType>) -> (emoji: String, text: String)? {
        let hasProcessed = selected.contains(.processed) || selected.contains(.sugar)
        let hasAlcohol   = selected.contains(.alcohol)
        let hasProtein   = selected.contains(.protein)
        let hasVeggies   = selected.contains(.vegetables)
        let hasGrains    = selected.contains(.wholeGrains)
        let hasFruit     = selected.contains(.fruit)
        let isEmpty      = selected.isEmpty

        switch phase {
        case .morning:
            if isEmpty { return ("💡", "Breakfast with protein + complex carbs keeps dopamine stable — the ADHD brain needs it most in the morning.") }
            if hasProcessed { return ("⚠️", "High-sugar breakfasts spike cortisol and cause an energy crash by 10 AM. Try adding eggs or oats next time.") }
            if hasProtein && hasGrains { return ("✅", "Protein + complex carbs = optimal morning combo. Slower glucose release means sustained focus for 3–4 hours.") }
            if hasProtein { return ("✅", "Protein at breakfast reduces hunger hormones for 4+ hours and stabilizes dopamine production — great ADHD strategy.") }
            if hasVeggies { return ("✅", "Starting with vegetables raises brain-derived neurotrophic factor (BDNF) — linked to better focus and memory.") }
            if hasFruit { return ("🍎", "Fruit sugars with fiber digest slowly — better than juice. Pair with protein to avoid mid-morning energy dip.") }
            return ("💡", "A balanced breakfast with protein and fiber is the single most impactful habit for stable ADHD energy.")

        case .midday:
            if isEmpty { return ("💡", "Eating lunch — even a small one — prevents the afternoon cortisol spike that causes post-lunch mental fog.") }
            if hasAlcohol { return ("⚠️", "Even 1 drink at lunch reduces cognitive performance for 4–6 hours. It's the invisible productivity killer.") }
            if hasProcessed { return ("⚠️", "Heavy processed lunch causes the 2–3 PM energy crash. A 10-min walk after eating reduces it by up to 30%.") }
            if hasVeggies && hasProtein { return ("✅", "Protein + veggies = peak afternoon focus combo. You've set yourself up for a strong second half of the day.") }
            if hasProtein { return ("✅", "Protein lunch keeps blood sugar stable through the afternoon — no 3 PM crash. Smart choice.") }
            if hasGrains { return ("✅", "Whole grains sustain glucose for the brain — which uses 20% of your total energy. Steady fuel = steady focus.") }
            return ("💡", "Tip: A short walk after lunch (even 5 min) improves blood sugar response by 30% and clears post-meal brain fog.")

        case .evening:
            if isEmpty { return ("💡", "A light dinner 2–3 hours before bed improves sleep quality. Heavy eating late shifts your body clock and disrupts deep sleep.") }
            if hasAlcohol { return ("⚠️", "Even 1–2 drinks reduce REM sleep by up to 20%. You may fall asleep faster but wake up less restored.") }
            if hasProcessed && hasAlcohol { return ("⚠️", "Processed food + alcohol before bed is a sleep quality double hit. Your tomorrow will feel it.") }
            if hasProcessed { return ("⚠️", "Heavy or processed dinners spike blood sugar during sleep — disrupting growth hormone release and overnight recovery.") }
            if hasVeggies { return ("✅", "Magnesium-rich vegetables (spinach, broccoli, pumpkin seeds) support deeper sleep and reduce nighttime cortisol.") }
            if hasProtein { return ("✅", "Protein at dinner supports overnight muscle repair and stabilizes morning energy — especially important for ADHD brains.") }
            if hasFruit { return ("🍎", "Fruit in the evening provides natural melatonin precursors (tryptophan pathway) — cherries and kiwi are especially effective.") }
            return ("💡", "Eating light and early is the easiest sleep upgrade. Aim for your last meal 2–3 hours before bed.")
        }
    }

    // MARK: — Meal section (reusable block for each phase)

    private func mealSection(phase: CheckInPhase, binding: Binding<Set<FoodType>>, label: String) -> some View {
        let selected = binding.wrappedValue
        let fact = mealFact(phase: phase, selected: selected)
        return VStack(alignment: .leading, spacing: 10) {
            Text(label).labelStyle()
            LazyVGrid(columns: Array(repeating: .init(.flexible(), spacing: 8), count: 2), spacing: 8) {
                ForEach(FoodType.allCases, id: \.self) { ft in
                    mealFoodPill(ft, binding: binding)
                }
            }
            // Fact card appears when at least one item selected
            if !selected.isEmpty, let fact {
                HStack(alignment: .top, spacing: 8) {
                    Text(fact.emoji).font(.system(size: 14))
                    Text(fact.text)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .background(Color.dsPrimary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
                .transition(.opacity.combined(with: .move(edge: .top)))
                .animation(.spring(response: 0.4), value: selected.count)
            }
        }
    }

    // MARK: — Colors

    private var sleepColor: Color {
        sleepHours >= 7 ? Color(hex: "82C91E") : sleepHours >= 6 ? Color(hex: "E8A838") : Color(hex: "E05C5C")
    }
    private var waterColor: Color {
        water >= 6 ? Color(hex: "4A9EFF") : water >= 4 ? Color(hex: "E8A838") : Color(hex: "E05C5C")
    }

    // MARK: — Prefill from existing log

    private func prefill() {
        // Read widget App Group water so we never lose quick-add glasses
        let appGroupWater = widgetWaterToday()

        guard let log = todayLog else {
            // No log yet — still show widget water if tracked
            if appGroupWater > 0 { water = appGroupWater }
            return
        }
        sleepHours    = log.sleepHours > 0 ? log.sleepHours : 7.5
        sleepQuality  = log.sleepQuality
        morningMood   = log.overallMood
        morningEnergy = log.energyLevel
        middayEnergy  = log.energyLevel
        eveningMood   = log.overallMood
        eveningEnergy = log.energyLevel
        stress        = log.stressLevel
        // Take highest value — never overwrite widget quick-adds with a lower number
        water         = max(log.waterGlasses > 0 ? log.waterGlasses : 0, appGroupWater)
        if water == 0 { water = 4 } // first open default
        foodTypes         = Set(log.foodTypes.compactMap { FoodType(rawValue: $0) })
        morningFoodTypes  = Set(log.morningFoodTypes.compactMap { FoodType(rawValue: $0) })
        eveningFoodTypes  = Set(log.eveningFoodTypes.compactMap { FoodType(rawValue: $0) })
        activities        = Set(log.activities.compactMap { DayActivity(rawValue: $0) })
        wentOutdoors  = log.wentOutdoors
        notes         = log.notes
        intentions    = log.intentions.count >= 3 ? log.intentions : ["","",""]
    }

    private func widgetWaterToday() -> Int {
        let d     = UserDefaults(suiteName: "group.lv.devberg.sparkpulse") ?? .standard
        let today = ISO8601DateFormatter().string(from: Calendar.current.startOfDay(for: Date()))
        return d.string(forKey: "widget_water_date") == today ? d.integer(forKey: "widget_water_glasses") : 0
    }

    // MARK: — Create Calendar tasks from morning intentions

    private func createCalendarTasks(from intents: [String]) {
        // Only create new events for intentions NOT picked from existing events
        let pickedTitles = Set(todayPlannedEvents.filter { pickedEventIDs.contains($0.id) }.map(\.title))
        let newIntents   = intents.filter { !$0.isEmpty && !pickedTitles.contains($0) }
        guard !newIntents.isEmpty else { return }

        let defaultHours = [9, 11, 14]
        let today        = cal.startOfDay(for: Date())

        for (i, title) in newIntents.enumerated() {
            let hour      = defaultHours[min(i, defaultHours.count - 1)]
            let startTime = cal.date(bySettingHour: hour, minute: 0, second: 0, of: today) ?? today
            context.insert(Event(title: title, startTime: startTime, type: .task, notifyMins: 0))
        }
    }

    // MARK: — Save

    private func savePhase(force: Bool = false) {
        let ft  = foodTypes.map(\.rawValue)
        let act = activities.map(\.rawValue)
        let intents = intentions.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }

        if let log = todayLog {
            // Merge phase data into existing log
            switch selectedPhase {
            case .morning:
                log.sleepHours       = sleepHours
                log.sleepQuality     = sleepQuality
                log.overallMood      = morningMood
                log.energyLevel      = morningEnergy
                log.intentions       = intents
                log.morningFoodTypes = morningFoodTypes.map(\.rawValue)
                let isFirstSave      = !log.morningChecked
                log.morningChecked   = true
                EventWidgetSync.syncMorningChecked()
                if addToCalendar && isFirstSave {
                    createCalendarTasks(from: intents)
                }
            case .midday:
                let middayWater   = max(water, widgetWaterToday())
                log.waterGlasses  = middayWater
                log.foodTypes     = ft
                log.activities    = act
                log.middayChecked = true
                EventWidgetSync.syncWater(glasses: middayWater)
            case .evening:
                log.overallMood      = eveningMood
                log.energyLevel      = eveningEnergy
                log.stressLevel      = stress
                log.activities       = Array(Set(log.activities + act))
                log.wentOutdoors     = wentOutdoors
                log.notes            = notes
                log.eveningFoodTypes = eveningFoodTypes.map(\.rawValue)
                log.eveningChecked   = true
                // Use max() so widget quick-adds are never overridden by a stale log value
                let safeWater = max(log.waterGlasses, widgetWaterToday())
                log.waterGlasses = safeWater
                EventWidgetSync.syncWater(glasses: safeWater)
            }
        } else {
            // Create new log with this phase's data
            let newLog = DayLog(
                date:          logDate,
                sleepHours:    selectedPhase == .morning ? sleepHours : 0,
                sleepQuality:  selectedPhase == .morning ? sleepQuality : 2,
                overallMood:   selectedPhase == .morning ? morningMood : (selectedPhase == .evening ? eveningMood : 3),
                energyLevel:   selectedPhase == .morning ? morningEnergy : (selectedPhase == .midday ? middayEnergy : eveningEnergy),
                stressLevel:   selectedPhase == .evening ? stress : 2,
                waterGlasses:  selectedPhase == .midday ? max(water, widgetWaterToday()) : 0,
                foodTypes:     selectedPhase != .morning ? ft : [],
                activities:    selectedPhase != .morning ? act : [],
                wentOutdoors:  selectedPhase == .evening ? wentOutdoors : false,
                notes:         selectedPhase == .evening ? notes : "",
                morningChecked: selectedPhase == .morning,
                middayChecked:  selectedPhase == .midday,
                eveningChecked: selectedPhase == .evening,
                intentions:    selectedPhase == .morning ? intents : []
            )
            context.insert(newLog)
            if selectedPhase == .midday { EventWidgetSync.syncWater(glasses: water) }
            if selectedPhase == .morning && addToCalendar { createCalendarTasks(from: intents) }
        }
    }
}

// MARK: — CheckInPhase

enum CheckInPhase: String, CaseIterable, Identifiable {
    case morning, midday, evening
    var id: String { rawValue }

    var label: String {
        switch self {
        case .morning: return "Morning"
        case .midday:  return "Midday"
        case .evening: return "Evening"
        }
    }

    var timeRange: String {
        switch self {
        case .morning: return "5:00 – 11:59"
        case .midday:  return "12:00 – 16:59"
        case .evening: return "17:00 – 23:59"
        }
    }

    var emoji: String {
        switch self {
        case .morning: return "🌅"
        case .midday:  return "☀️"
        case .evening: return "🌆"
        }
    }
}

// MARK: — Label style helper

private extension Text {
    func labelStyle() -> some View {
        self.font(.system(size: 9, weight: .bold))
            .tracking(1.4)
            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
    }
}
