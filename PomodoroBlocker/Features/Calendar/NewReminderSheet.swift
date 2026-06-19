import SwiftUI
import SwiftData

// MARK: — NewReminderSheet (create + edit)

struct NewReminderSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss

    var editing: Event? = nil
    var prefillTitle: String = ""
    var onSaved: (() -> Void)? = nil

    @State private var title      = ""
    @State private var dateTime   = Date().addingTimeInterval(3600)
    @State private var notifyMins = 10
    @State private var colorIndex = 0
    @FocusState private var titleFocused: Bool

    private var isEditing: Bool { editing != nil }
    private let accent = Color(hex: "FF8C00")

    private let notifyOptions = [(0, "None"), (1, "At time"), (5, "5 min before"),
                                  (10, "10 min before"), (15, "15 min before"),
                                  (30, "30 min before"), (60, "1 hour before")]

    init(editing: Event? = nil, prefillTitle: String = "", onSaved: (() -> Void)? = nil) {
        self.editing      = editing
        self.prefillTitle = prefillTitle
        self.onSaved      = onSaved
        if let e = editing {
            _title      = State(initialValue: e.title)
            _dateTime   = State(initialValue: e.startTime)
            _notifyMins = State(initialValue: e.notifyMins)
            _colorIndex = State(initialValue: e.colorIndex)
        } else if !prefillTitle.isEmpty {
            _title = State(initialValue: prefillTitle)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            sheetHeader(icon: "bell.fill", color: accent,
                        title: isEditing ? "Edit Reminder" : "New Reminder",
                        subtitle: "Time-based alert")

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {

                    fieldCard {
                        HStack(spacing: 12) {
                            Image(systemName: "bell.fill").font(.system(size: 14))
                                .foregroundStyle(accent).frame(width: 20)
                            TextField("What do you want to remember?", text: $title)
                                .font(.system(size: 16)).foregroundStyle(Color.dsOnBackground)
                                .focused($titleFocused)
                        }.padding(16)
                    }

                    fieldCard {
                        fieldRow(icon: "calendar", label: "Date & time") {
                            DatePicker("", selection: $dateTime, displayedComponents: [.date, .hourAndMinute])
                                .labelsHidden().tint(accent)
                        }
                    }

                    fieldCard {
                        fieldRow(icon: "bell.badge", label: "Alert") {
                            Picker("", selection: $notifyMins) {
                                ForEach(notifyOptions, id: \.0) { Text($1).tag($0) }
                            }.pickerStyle(.menu).tint(accent)
                        }
                    }

                    colorPickerCard(selected: $colorIndex, accent: accent)
                }
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 40)
            }

            saveButton(label: isEditing ? "Save Changes" : "Add Reminder",
                       color: accent, disabled: title.trimmingCharacters(in: .whitespaces).isEmpty) {
                save()
            }
        }
        .background(Color.dsBackground.ignoresSafeArea())
        .onAppear { if !isEditing { titleFocused = true } }
    }

    private func save() {
        let t = title.trimmingCharacters(in: .whitespaces)
        if let e = editing {
            e.title      = t
            e.startTime  = dateTime
            e.notifyMins = notifyMins
            e.colorIndex = colorIndex
        } else {
            context.insert(Event(title: t, startTime: dateTime,
                                 type: .reminder, notifyMins: notifyMins, colorIndex: colorIndex))
        }
        onSaved?()
        dismiss()
    }
}

// MARK: — NewTaskSheet (create + edit)

struct NewTaskSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss

    var editing: Event? = nil
    var defaultDate: Date = Date()
    var prefillTitle: String = ""
    var onSaved: (() -> Void)? = nil

    @State private var title      = ""
    @State private var startDate: Date
    @State private var startTime: Date
    @State private var hasEnd     = false
    @State private var endTime:   Date
    @State private var checklist: [String] = []
    @State private var newItem    = ""
    @State private var notifyMins = 10
    @State private var colorIndex = 1
    @FocusState private var titleFocused: Bool
    @FocusState private var itemFocused:  Bool

    private var isEditing: Bool { editing != nil }
    private let accent = Color(hex: "82C91E")

    init(editing: Event? = nil, defaultDate: Date = Date(), prefillTitle: String = "", onSaved: (() -> Void)? = nil) {
        self.editing      = editing
        self.defaultDate  = defaultDate
        self.prefillTitle = prefillTitle
        self.onSaved      = onSaved
        let cal   = Calendar.current
        let base  = editing?.startTime ?? defaultDate
        let start = cal.date(bySettingHour: 9, minute: 0, second: 0, of: base) ?? base
        _startDate  = State(initialValue: cal.startOfDay(for: base))
        _startTime  = State(initialValue: editing?.startTime ?? start)
        _endTime    = State(initialValue: editing?.endTime ?? start.addingTimeInterval(3600))
        _title      = State(initialValue: editing?.title ?? (prefillTitle.isEmpty ? "" : prefillTitle))
        _hasEnd     = State(initialValue: editing?.endTime != nil)
        _checklist  = State(initialValue: editing?.checklist ?? [])
        _notifyMins = State(initialValue: editing?.notifyMins ?? 10)
        _colorIndex = State(initialValue: editing?.colorIndex ?? 1)
    }

    var body: some View {
        VStack(spacing: 0) {
            sheetHeader(icon: "checkmark.circle.fill", color: accent,
                        title: isEditing ? "Edit Task" : "New Task",
                        subtitle: "One-time item to get done")

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {

                    fieldCard {
                        HStack(spacing: 12) {
                            Image(systemName: "checkmark.circle").font(.system(size: 14))
                                .foregroundStyle(accent).frame(width: 20)
                            TextField("What needs to be done?", text: $title)
                                .font(.system(size: 16)).foregroundStyle(Color.dsOnBackground)
                                .focused($titleFocused)
                        }.padding(16)
                    }

                    fieldCard {
                        VStack(spacing: 0) {
                            fieldRow(icon: "calendar", label: "Date") {
                                DatePicker("", selection: $startDate, displayedComponents: .date)
                                    .labelsHidden().tint(accent)
                            }
                            dividerLine
                            fieldRow(icon: "clock", label: "Start") {
                                DatePicker("", selection: $startTime, displayedComponents: .hourAndMinute)
                                    .labelsHidden().tint(accent)
                            }
                            dividerLine
                            HStack {
                                Image(systemName: "clock.badge.checkmark").font(.system(size: 14))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5)).frame(width: 20)
                                Text("End time").font(.system(size: 14)).foregroundStyle(Color.dsOnBackground)
                                Spacer()
                                if hasEnd {
                                    DatePicker("", selection: $endTime, displayedComponents: .hourAndMinute)
                                        .labelsHidden().tint(accent)
                                }
                                Toggle("", isOn: $hasEnd).tint(accent).labelsHidden()
                            }
                            .padding(.horizontal, 16).padding(.vertical, 12)
                        }
                    }

                    // Break it down
                    breakdownCard

                    fieldCard {
                        fieldRow(icon: "bell", label: "Alert") {
                            Picker("", selection: $notifyMins) {
                                Text("None").tag(0)
                                Text("At time").tag(1)
                                Text("10 min before").tag(10)
                                Text("30 min before").tag(30)
                            }.pickerStyle(.menu).tint(accent)
                        }
                    }

                    colorPickerCard(selected: $colorIndex, accent: accent)
                }
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 40)
            }

            saveButton(label: isEditing ? "Save Changes" : "Add Task",
                       color: accent, disabled: title.trimmingCharacters(in: .whitespaces).isEmpty) {
                save()
            }
        }
        .background(Color.dsBackground.ignoresSafeArea())
        .onAppear { if !isEditing { titleFocused = true } }
    }

    private var breakdownCard: some View {
        let hasEnough = checklist.count >= 3
        let borderColor: Color = hasEnough ? accent.opacity(0.2) : Color.dsOutlineVariant.opacity(0.12)
        let borderWidth: CGFloat = hasEnough ? 1.5 : 1.0
        return VStack(alignment: .leading, spacing: 0) {
            breakdownHeader(hasEnough: hasEnough)
            if !checklist.isEmpty { breakdownProgress(hasEnough: hasEnough) }
            Divider().opacity(0.08).padding(.horizontal, 16)
            breakdownItems
            breakdownAddField
            if checklist.isEmpty { breakdownHint }
        }
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16)
            .strokeBorder(borderColor, lineWidth: borderWidth))
    }

    private func breakdownHeader(hasEnough: Bool) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "arrow.triangle.branch")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 28, height: 28)
                .background(accent.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 2) {
                Text("Break it down")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.dsOnBackground)
                Text("ADHD brains start easier with smaller steps. Aim for 3–5.")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.55))
                    .lineSpacing(2)
            }
            Spacer()
            Text(checklist.isEmpty ? "0 steps" : "\(checklist.count) step\(checklist.count == 1 ? "" : "s")")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(hasEnough ? accent : Color.dsOnSurfaceVariant.opacity(0.4))
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(hasEnough ? accent.opacity(0.1) : Color.dsOutlineVariant.opacity(0.12), in: Capsule())
        }
        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 12)
    }

    private func breakdownProgress(hasEnough: Bool) -> some View {
        let fillColor: Color = hasEnough ? accent : Color(hex: "F59E0B")
        let count = checklist.count
        return GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.dsOutlineVariant.opacity(0.15))
                Capsule()
                    .fill(fillColor)
                    .frame(width: geo.size.width * min(1.0, CGFloat(count) / 5.0))
            }
        }
        .frame(height: 3)
        .padding(.horizontal, 16).padding(.bottom, 10)
        .animation(.spring(response: 0.4), value: count)
    }

    private var breakdownItems: some View {
        VStack(spacing: 0) {
            ForEach(checklist.indices, id: \.self) { i in
                breakdownRow(index: i)
            }
        }
    }

    private func breakdownRow(index i: Int) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text("\(i + 1)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(accent.opacity(0.6))
                    .frame(width: 20, height: 20)
                    .background(accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 5))
                Text(checklist[i])
                    .font(.system(size: 14))
                    .foregroundStyle(Color.dsOnBackground)
                Spacer()
                Button {
                    let idx: Int = i
                    var list = checklist
                    list.remove(at: idx)
                    withAnimation(.default) { checklist = list }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16).padding(.vertical, 9)
            Divider().padding(.leading, 46).opacity(0.06)
        }
    }

    private var breakdownAddField: some View {
        HStack(spacing: 10) {
            Image(systemName: "plus.circle.fill").font(.system(size: 16))
                .foregroundStyle(accent.opacity(checklist.count >= 5 ? 0.3 : 0.65))
            TextField(checklist.isEmpty ? "First step to start…" : "Next step…", text: $newItem)
                .font(.system(size: 14)).foregroundStyle(Color.dsOnBackground)
                .focused($itemFocused).submitLabel(.done).onSubmit { addItem() }
            if !newItem.isEmpty {
                Button { addItem() } label: {
                    Image(systemName: "return").font(.system(size: 12)).foregroundStyle(accent)
                }.buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
    }

    private var breakdownHint: some View {
        Text("e.g. \"Open the document\", \"Write intro\", \"Review and send\"")
            .font(.system(size: 11))
            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
            .padding(.horizontal, 16).padding(.bottom, 14)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func addItem() {
        let t = newItem.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        checklist.append(t); newItem = ""
    }

    private func save() {
        let cal = Calendar.current
        let h   = cal.component(.hour, from: startTime)
        let m   = cal.component(.minute, from: startTime)
        let st  = cal.date(bySettingHour: h, minute: m, second: 0, of: startDate) ?? startDate
        let et: Date? = hasEnd ? {
            let eh = cal.component(.hour, from: endTime)
            let em = cal.component(.minute, from: endTime)
            return cal.date(bySettingHour: eh, minute: em, second: 0, of: startDate)
        }() : nil
        let t = title.trimmingCharacters(in: .whitespaces)

        if let e = editing {
            e.title      = t
            e.startTime  = st
            e.endTime    = et
            e.checklist  = checklist
            e.checklistDone = Array(repeating: false, count: checklist.count)
            e.notifyMins = notifyMins
            e.colorIndex = colorIndex
        } else {
            context.insert(Event(title: t, startTime: st, endTime: et,
                                 type: .task, checklist: checklist,
                                 notifyMins: notifyMins, colorIndex: colorIndex))
        }
        onSaved?()
        dismiss()
    }
}

// MARK: — NewRoutineSheet (create + edit)

struct NewRoutineSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss
    @EnvironmentObject private var env: AppEnvironment

    var editing: Event? = nil

    @State private var title:        String
    @State private var startTime:    Date
    @State private var hasEnd:       Bool
    @State private var endTime:      Date
    @State private var selectedDays: Set<Int>
    @State private var notifyMins:   Int
    @State private var colorIndex:   Int
    // Activation metadata
    @State private var selCategory:  String
    @State private var selState:     String   // "" = any state
    @State private var energyLevel:  Int      // 0=unset 1=low 2=med 3=high
    @FocusState private var titleFocused: Bool

    private var isEditing: Bool { editing != nil }
    private let accent = Color(hex: "4A9EFF")
    private let days = [(1,"Mon"),(2,"Tue"),(3,"Wed"),(4,"Thu"),(5,"Fri"),(6,"Sat"),(7,"Sun")]

    init(editing: Event? = nil) {
        self.editing = editing
        let cal = Calendar.current
        let def = cal.date(bySettingHour: 8, minute: 0, second: 0, of: Date()) ?? Date()
        _title        = State(initialValue: editing?.title ?? "")
        _startTime    = State(initialValue: editing?.startTime ?? def)
        _hasEnd       = State(initialValue: editing?.endTime != nil)
        _endTime      = State(initialValue: editing?.endTime ?? def.addingTimeInterval(3600))
        _selectedDays = State(initialValue: Set(editing?.repeatDays ?? []))
        _notifyMins   = State(initialValue: editing?.notifyMins ?? 10)
        _colorIndex   = State(initialValue: editing?.colorIndex ?? 2)
        _selCategory  = State(initialValue: editing?.activationCategory ?? "")
        _selState     = State(initialValue: editing?.linkedState ?? "")
        _energyLevel  = State(initialValue: editing?.energyRequirement ?? 0)
    }

    // MARK: — Smart suggestions from doneDates history

    private var patternDays: Set<Int> {
        guard let e = editing, !e.doneDates.isEmpty else { return [] }
        let cal = Calendar.current
        var counts = [Int: Int]()
        for date in e.doneDates {
            let wd  = cal.component(.weekday, from: date)
            let iso = wd == 1 ? 7 : wd - 1
            counts[iso, default: 0] += 1
        }
        return Set(counts.filter { $0.value >= 2 }.keys)
    }

    private var patternTimeLabel: String? {
        guard let e = editing, e.doneDates.count >= 3 else { return nil }
        let cal   = Calendar.current
        let hours = e.doneDates.map { cal.component(.hour, from: $0) }
        let avg   = hours.reduce(0, +) / max(1, hours.count)
        let label = avg < 12 ? "morning" : avg < 17 ? "afternoon" : "evening"
        return "Usually around \(avg):00 (\(label))"
    }

    private var patternCountLabel: String? {
        guard let e = editing, e.activationCount > 0 else { return nil }
        return "Activated \(e.activationCount)× total"
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                sheetHeader(icon: "arrow.triangle.branch", color: accent,
                            title: isEditing ? "Edit Activation" : "New Activation",
                            subtitle: "A recurring action in your library")
                InfoButton { env.infoConfig = HelpContent.newActivation }
                    .padding(.top, 8).padding(.trailing, 16)
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {

                    // Title
                    fieldCard {
                        HStack(spacing: 12) {
                            Image(systemName: "arrow.triangle.branch").font(.system(size: 14))
                                .foregroundStyle(accent).frame(width: 20)
                            TextField("What's this activation called?", text: $title)
                                .font(.system(size: 16)).foregroundStyle(Color.dsOnBackground)
                                .focused($titleFocused)
                        }.padding(16)
                    }

                    // Day rhythm — framed as suggestion
                    VStack(alignment: .leading, spacing: 0) {
                        // Header with context
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                sectionLabel("When does this tend to happen?")
                                Spacer()
                                if !selectedDays.isEmpty {
                                    Button {
                                        withAnimation(.spring(response: 0.25)) { selectedDays.removeAll() }
                                    } label: {
                                        Text("Clear")
                                            .font(.system(size: 11))
                                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16).padding(.top, 14)

                            Text("No pressure — these are rhythm hints, not obligations. The app learns from your actual pattern over time.")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                                .lineSpacing(2)
                                .padding(.horizontal, 16)
                                .padding(.bottom, 10)
                        }

                        // History insight (editing mode only)
                        if !patternDays.isEmpty {
                            HStack(spacing: 6) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(accent)
                                Text("You've done this on \(patternDayLabel) — pre-selected based on your history.")
                                    .font(.system(size: 11))
                                    .foregroundStyle(accent.opacity(0.8))
                                    .lineSpacing(2)
                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 10)
                        }

                        // Day grid
                        HStack(spacing: 6) {
                            ForEach(days, id: \.0) { iso, label in
                                let sel     = selectedDays.contains(iso)
                                let pattern = patternDays.contains(iso)
                                Button {
                                    withAnimation(.spring(response: 0.25)) {
                                        if sel { selectedDays.remove(iso) }
                                        else   { selectedDays.insert(iso) }
                                    }
                                } label: {
                                    VStack(spacing: 2) {
                                        Text(label)
                                            .font(.system(size: 12, weight: sel ? .bold : .regular))
                                            .foregroundStyle(sel ? Color.dsOnPrimary : Color.dsOnSurfaceVariant.opacity(0.6))
                                        // Pattern dot — shows if historically done on this day
                                        Circle()
                                            .fill(pattern && !sel ? accent.opacity(0.5) : Color.clear)
                                            .frame(width: 4, height: 4)
                                    }
                                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                                    .background(
                                        sel ? accent : (pattern ? accent.opacity(0.08) : Color.dsSurfaceHigh),
                                        in: RoundedRectangle(cornerRadius: 8)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .strokeBorder(pattern && !sel ? accent.opacity(0.25) : Color.clear, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                                .sensoryFeedback(.selection, trigger: sel)
                            }
                        }
                        .padding(.horizontal, 16)

                        // Quick presets
                        HStack(spacing: 8) {
                            presetChip("Weekdays", days: [1,2,3,4,5])
                            presetChip("Daily",    days: [1,2,3,4,5,6,7])
                            presetChip("Weekend",  days: [6,7])
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                        .padding(.bottom, 14)

                        // Pattern time hint
                        if let timeLabel = patternTimeLabel {
                            HStack(spacing: 6) {
                                Image(systemName: "clock")
                                    .font(.system(size: 10))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                                Text(timeLabel)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                                if let count = patternCountLabel {
                                    Text("·")
                                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.2))
                                    Text(count)
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 12)
                        }
                    }
                    .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))

                    // Time
                    fieldCard {
                        VStack(spacing: 0) {
                            fieldRow(icon: "clock", label: "Around what time?") {
                                DatePicker("", selection: $startTime, displayedComponents: .hourAndMinute)
                                    .labelsHidden().tint(accent)
                            }
                            dividerLine
                            HStack {
                                Image(systemName: "clock.badge.checkmark").font(.system(size: 14))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5)).frame(width: 20)
                                Text("Duration (optional)").font(.system(size: 14)).foregroundStyle(Color.dsOnBackground)
                                Spacer()
                                if hasEnd {
                                    DatePicker("", selection: $endTime, displayedComponents: .hourAndMinute)
                                        .labelsHidden().tint(accent)
                                }
                                Toggle("", isOn: $hasEnd).tint(accent).labelsHidden()
                            }
                            .padding(.horizontal, 16).padding(.vertical, 12)
                        }
                    }

                    fieldCard {
                        fieldRow(icon: "bell", label: "Reminder") {
                            Picker("", selection: $notifyMins) {
                                Text("None").tag(0)
                                Text("At time").tag(1)
                                Text("10 min before").tag(10)
                                Text("30 min before").tag(30)
                            }.pickerStyle(.menu).tint(accent)
                        }
                    }

                    // Activation metadata
                    activationMetadataCard

                    colorPickerCard(selected: $colorIndex, accent: accent)
                }
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 40)
            }

            // Save — no day selection required
            saveButton(label: isEditing ? "Save Changes" : "Add to Library",
                       color: accent,
                       disabled: title.trimmingCharacters(in: .whitespaces).isEmpty) {
                save()
            }
        }
        .background(Color.dsBackground.ignoresSafeArea())
        .onAppear {
            if !isEditing { titleFocused = true }
            // Pre-select pattern days on first open
            if isEditing && selectedDays.isEmpty && !patternDays.isEmpty {
                selectedDays = patternDays
            }
        }
    }

    // MARK: — Helpers

    // MARK: — Activation metadata card

    private var activationMetadataCard: some View {
        fieldCard {
            VStack(spacing: 0) {
                // Category
                VStack(alignment: .leading, spacing: 8) {
                    sectionLabel("Category").padding(.horizontal, 16).padding(.top, 14)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            categoryChip("", icon: "square.grid.2x2", label: "Any")
                            ForEach(ActivationCategory.allCases, id: \.rawValue) { cat in
                                categoryChip(cat.rawValue, icon: cat.icon, label: cat.rawValue)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .padding(.bottom, 4)
                }

                Divider().opacity(0.08).padding(.horizontal, 16)

                // Linked state
                VStack(alignment: .leading, spacing: 8) {
                    sectionLabel("Helps most when…").padding(.horizontal, 16).padding(.top, 12)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            stateChip("", emoji: "✦", label: "Any state")
                            stateChip("locked_in",   emoji: "⚡", label: "Locked In")
                            stateChip("scattered",   emoji: "🌀", label: "Scattered")
                            stateChip("flat",        emoji: "🌫", label: "Flat")
                            stateChip("overloaded",  emoji: "🔥", label: "Overloaded")
                        }
                        .padding(.horizontal, 16)
                    }
                    .padding(.bottom, 4)
                }

                Divider().opacity(0.08).padding(.horizontal, 16)

                // Energy
                VStack(alignment: .leading, spacing: 8) {
                    sectionLabel("Energy needed").padding(.horizontal, 16).padding(.top, 12)
                    HStack(spacing: 8) {
                        energyChip(0, label: "Any",    icon: "")
                        energyChip(1, label: "Low",    icon: "🪫")
                        energyChip(2, label: "Medium", icon: "⚡")
                        energyChip(3, label: "High",   icon: "🚀")
                    }
                    .padding(.horizontal, 16).padding(.bottom, 14)
                }
            }
        }
    }

    private func categoryChip(_ value: String, icon: String, label: String) -> some View {
        let sel = selCategory == value
        let color = ActivationCategory(rawValue: value).map { Color(hex: $0.color) } ?? accent
        return Button { withAnimation(.spring(response: 0.2)) { selCategory = value } } label: {
            HStack(spacing: 5) {
                if !icon.isEmpty {
                    Image(systemName: icon).font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(sel ? color : Color.dsOnSurfaceVariant.opacity(0.45))
                }
                Text(label).font(.system(size: 12, weight: sel ? .bold : .regular))
                    .foregroundStyle(sel ? color : Color.dsOnSurfaceVariant.opacity(0.55))
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(sel ? color.opacity(0.1) : Color.dsSurfaceHigh, in: Capsule())
            .overlay(Capsule().strokeBorder(sel ? color.opacity(0.3) : Color.clear, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func stateChip(_ value: String, emoji: String, label: String) -> some View {
        let sel = selState == value
        return Button { withAnimation(.spring(response: 0.2)) { selState = value } } label: {
            HStack(spacing: 5) {
                Text(emoji).font(.system(size: 12))
                Text(label).font(.system(size: 12, weight: sel ? .bold : .regular))
                    .foregroundStyle(sel ? accent : Color.dsOnSurfaceVariant.opacity(0.55))
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(sel ? accent.opacity(0.1) : Color.dsSurfaceHigh, in: Capsule())
            .overlay(Capsule().strokeBorder(sel ? accent.opacity(0.3) : Color.clear, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func energyChip(_ value: Int, label: String, icon: String) -> some View {
        let sel = energyLevel == value
        return Button { withAnimation(.spring(response: 0.2)) { energyLevel = value } } label: {
            HStack(spacing: 4) {
                if !icon.isEmpty { Text(icon).font(.system(size: 11)) }
                Text(label).font(.system(size: 12, weight: sel ? .bold : .regular))
                    .foregroundStyle(sel ? accent : Color.dsOnSurfaceVariant.opacity(0.55))
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            .background(sel ? accent.opacity(0.1) : Color.dsSurfaceHigh, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(sel ? accent.opacity(0.3) : Color.clear, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var patternDayLabel: String {
        let names = days.filter { patternDays.contains($0.0) }.map { $0.1 }
        return names.joined(separator: ", ")
    }

    private func presetChip(_ label: String, days preset: [Int]) -> some View {
        let isActive = Set(preset) == selectedDays
        return Button {
            withAnimation(.spring(response: 0.25)) {
                selectedDays = isActive ? [] : Set(preset)
            }
        } label: {
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(isActive ? accent : Color.dsOnSurfaceVariant.opacity(0.5))
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(isActive ? accent.opacity(0.1) : Color.dsSurfaceHigh, in: Capsule())
                .overlay(Capsule().strokeBorder(isActive ? accent.opacity(0.3) : Color.clear, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func save() {
        let t = title.trimmingCharacters(in: .whitespaces)
        if let e = editing {
            e.title               = t
            e.startTime           = startTime
            e.endTime             = hasEnd ? endTime : nil
            e.repeatDays          = Array(selectedDays).sorted()
            e.notifyMins          = notifyMins
            e.colorIndex          = colorIndex
            e.activationCategory  = selCategory
            e.linkedState         = selState.isEmpty ? nil : selState
            e.energyRequirement   = energyLevel
        } else {
            let ev = Event(title: t, startTime: startTime,
                           endTime: hasEnd ? endTime : nil,
                           type: .routine,
                           repeatDays: Array(selectedDays).sorted(),
                           notifyMins: notifyMins, colorIndex: colorIndex)
            ev.activationCategory = selCategory
            ev.linkedState        = selState.isEmpty ? nil : selState
            ev.energyRequirement  = energyLevel
            context.insert(ev)
        }
        dismiss()
    }
}

// MARK: — Shared UI helpers

func sheetHeader(icon: String, color: Color, title: String, subtitle: String) -> some View {
    VStack(spacing: 0) {
        Capsule()
            .fill(Color.dsOutlineVariant.opacity(0.3))
            .frame(width: 36, height: 4)
            .padding(.top, 14).padding(.bottom, 18)

        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 20)).foregroundStyle(color)
                .frame(width: 48, height: 48)
                .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 20, weight: .bold)).foregroundStyle(Color.dsOnBackground)
                Text(subtitle).font(.system(size: 13)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
            }
            Spacer()
        }
        .padding(.horizontal, 20).padding(.bottom, 20)

        Divider().opacity(0.08).padding(.horizontal, 20)
    }
}

func fieldCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
    content()
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
}

func fieldRow<T: View>(icon: String, label: String, @ViewBuilder trailing: () -> T) -> some View {
    HStack(spacing: 12) {
        Image(systemName: icon).font(.system(size: 14))
            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45)).frame(width: 20)
        Text(label).font(.system(size: 14)).foregroundStyle(Color.dsOnBackground)
        Spacer()
        trailing()
    }
    .padding(.horizontal, 16).padding(.vertical, 12)
}

var dividerLine: some View {
    Divider().padding(.leading, 48).opacity(0.08)
}

func sectionLabel(_ text: String) -> some View {
    Text(text.uppercased())
        .font(.system(size: 9, weight: .bold)).tracking(1.3)
        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
}

func colorPickerCard(selected: Binding<Int>, accent: Color) -> some View {
    fieldCard {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("Color").padding(.horizontal, 16).padding(.top, 14)
            HStack(spacing: 10) {
                ForEach(Event.palette.indices, id: \.self) { i in
                    Button { selected.wrappedValue = i } label: {
                        Circle().fill(Color(hex: Event.palette[i])).frame(width: 28, height: 28)
                            .overlay(Circle().strokeBorder(.white.opacity(0.9),
                                                           lineWidth: selected.wrappedValue == i ? 2.5 : 0))
                            .shadow(color: .black.opacity(selected.wrappedValue == i ? 0.2 : 0), radius: 3)
                            .scaleEffect(selected.wrappedValue == i ? 1.15 : 1)
                            .animation(.spring(response: 0.25), value: selected.wrappedValue)
                    }.buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 14)
        }
    }
}

func saveButton(label: String, color: Color, disabled: Bool, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        Text(label).font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
            .frame(maxWidth: .infinity).frame(height: 54)
            .background(disabled ? Color.dsOnSurfaceVariant.opacity(0.2) : color,
                        in: RoundedRectangle(cornerRadius: 16))
            .shadow(color: disabled ? .clear : color.opacity(0.3), radius: 10, y: 4)
    }
    .buttonStyle(.plain).disabled(disabled)
    .padding(.horizontal, 20).padding(.vertical, 16)
}
