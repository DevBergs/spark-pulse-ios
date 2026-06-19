import SwiftUI
import SwiftData
import PhotosUI
import AVFoundation
import UniformTypeIdentifiers
import QuickLook

// MARK: — EventEditor
// Viens redaktors visiem notikumu tipiem (reminder, task, routine, focus).

struct EventEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss
    @Query private var allEvents: [Event]

    var editingEvent:  Event?  = nil
    var prefillTitle:  String  = ""

    // MARK: — State
    @State private var title:          String    = ""
    @State private var notes:          String    = ""
    @State private var type:           EventType = .task
    @State private var startTime:      Date      = Date().rounded(to: 60)
    @State private var hasEndTime:     Bool      = true
    @State private var endTime:        Date      = Date().rounded(to: 60).addingTimeInterval(3600)
    @State private var repeatDays:     Set<Int>  = []
    @State private var notifyMins:     Int       = 10
    @State private var colorIndex:     Int       = 0
    @State private var newCheckItem:   String    = ""
    @State private var checklist:      [String]  = []
    @State private var showBulkInput   = false
    @State private var photoFilenames: [String]  = []
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var audioFilenames:    [String]  = []
    @State private var documentFilenames: [String]  = []
    @State private var links:             [String]  = []
    @State private var newLink:           String    = ""
    @State private var linkError:         Bool      = false
    @State private var linkedAppNames:    [String]  = []
    @State private var linkedAppSchemes:  [String]  = []
    @State private var appSearch:         String    = ""
    @State private var customAppName:     String    = ""
    @State private var customAppScheme:   String    = ""
    @State private var showCustomApp:     Bool      = false

    private var filteredApps: [(name: String, scheme: String, icon: String)] {
        appSearch.isEmpty
            ? Self.appCatalog
            : Self.appCatalog.filter { $0.name.localizedCaseInsensitiveContains(appSearch) }
    }

    private var unselectedApps: [(name: String, scheme: String, icon: String)] {
        filteredApps.filter { !linkedAppNames.contains($0.name) }
    }
    @State private var showDocPicker      = false
    @State private var showDocCreator     = false
    @State private var previewDocURL:     URL?      = nil
    @State private var recorder               = IdeaRecorder()
    @State private var isRecording            = false
    @State private var player:                AVAudioPlayer? = nil
    @State private var playingAudio:          String? = nil
    // Activation metadata (routines only)
    @State private var selCategory:  String = ""
    @State private var selState:     String = ""
    @State private var energyLevel:  Int    = 0
    @FocusState private var checkFocused: Bool

    // App catalog — name, URL scheme, SF symbol
    static let appCatalog: [(name: String, scheme: String, icon: String)] = [
        // Fitness
        ("Nike Run Club",  "nikerunclub://",       "figure.run"),
        ("Strava",         "strava://",             "figure.outdoor.cycle"),
        ("Fitness",        "x-apple-fitness://",   "dumbbell.fill"),
        ("Gymshark",       "gymshark://",           "figure.strengthtraining.traditional"),
        ("Freeletics",     "freeletics://",         "bolt.fill"),
        // Mindfulness
        ("Headspace",      "headspace://",          "leaf.fill"),
        ("Calm",           "calm://",               "moon.fill"),
        ("Insight Timer",  "insighttimer://",       "timer"),
        ("Wim Hof",        "wimhof://",             "wind"),
        // Music
        ("Spotify",        "spotify://",            "music.note"),
        ("Apple Music",    "music://",              "music.quarternote.3"),
        ("Podcasts",       "podcasts://",           "mic.fill"),
        // Learn
        ("Duolingo",       "duolingo://",           "text.book.closed.fill"),
        ("Audible",        "audible://",            "headphones"),
        ("Kindle",         "kindle://",             "book.fill"),
        ("YouTube",        "youtube://",            "play.rectangle.fill"),
        // Connect
        ("WhatsApp",       "whatsapp://",           "message.fill"),
        ("FaceTime",       "facetime://",           "video.fill"),
        // Other
        ("Maps",           "maps://",               "map.fill"),
        ("Notes",          "mobilenotes://",        "note.text"),
        ("Safari",         "https://",              "safari.fill"),
    ]

    private let dayLabels = ["M", "T", "W", "T", "F", "S", "S"]
    private let notifyOptions: [(label: String, value: Int)] = [
        ("None", 0), ("5 min", 5), ("10 min", 10), ("30 min", 30), ("1 hour", 60)
    ]

    var body: some View {
        NavigationStack {
            Form {
                // Type selector
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(EventType.allCases, id: \.self) { t in
                                typeChip(t)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                } header: { Text("TYPE") }

                // Title
                Section {
                    TextField("Title", text: $title)
                } header: { Text("TITLE") }

                // Time
                Section {
                    DatePicker("Start", selection: $startTime, displayedComponents: .hourAndMinute)
                    Toggle("Has duration", isOn: $hasEndTime.animation())
                    if hasEndTime {
                        DatePicker("End", selection: $endTime, displayedComponents: .hourAndMinute)
                    }
                    // 24h timeline bar
                    dayTimelineBar
                        .padding(.vertical, 6)
                    // Conflict warning
                    if conflictsExist {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.red)
                            Text("Time overlaps with another event")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.red)
                        }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                } header: { Text("TIME") }

                // Date / Repeat
                if type == .routine {
                    Section {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("REPEAT ON")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.5)
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                            HStack(spacing: 8) {
                                ForEach(1...7, id: \.self) { iso in
                                    let active = repeatDays.contains(iso)
                                    Button {
                                        withAnimation(.spring(response: 0.2)) {
                                            if active { repeatDays.remove(iso) }
                                            else      { repeatDays.insert(iso) }
                                        }
                                    } label: {
                                        Text(dayLabels[iso - 1])
                                            .font(.system(size: 12, weight: .semibold))
                                            .frame(width: 34, height: 34)
                                            .background(
                                                active ? Color.dsPrimary : Color.dsSurfaceLow,
                                                in: Circle()
                                            )
                                            .foregroundStyle(
                                                active ? Color.dsOnPrimary : Color.dsOnSurfaceVariant.opacity(0.5)
                                            )
                                            .overlay(Circle().strokeBorder(
                                                active ? Color.dsPrimary.opacity(0.0) : Color.dsOutlineVariant.opacity(0.2),
                                                lineWidth: 1
                                            ))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                } else {
                    Section {
                        DatePicker("Date", selection: $startTime, displayedComponents: .date)
                            .onChange(of: startTime) { _, new in
                                if hasEndTime {
                                    let cal = Calendar.current
                                    let h = cal.component(.hour, from: endTime)
                                    let m = cal.component(.minute, from: endTime)
                                    endTime = cal.date(bySettingHour: h, minute: m, second: 0, of: new) ?? endTime
                                }
                            }
                    } header: { Text("DATE") }
                }

                // Activation metadata (routines only)
                if type == .routine {
                    Section {
                        // Category
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Category")
                                .font(.system(size: 12)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(ActivationCategory.allCases, id: \.rawValue) { cat in
                                        let sel = selCategory == cat.rawValue
                                        Button {
                                            withAnimation(.spring(response: 0.2)) {
                                                selCategory = sel ? "" : cat.rawValue
                                            }
                                        } label: {
                                            HStack(spacing: 5) {
                                                Image(systemName: cat.icon).font(.system(size: 10, weight: .bold))
                                                Text(cat.rawValue).font(.system(size: 12, weight: sel ? .bold : .regular))
                                            }
                                            .foregroundStyle(sel ? Color(hex: cat.color) : Color.dsOnSurfaceVariant.opacity(0.5))
                                            .padding(.horizontal, 10).padding(.vertical, 6)
                                            .background(sel ? Color(hex: cat.color).opacity(0.12) : Color.dsSurfaceLow, in: Capsule())
                                            .overlay(Capsule().strokeBorder(sel ? Color(hex: cat.color).opacity(0.3) : Color.dsOutlineVariant.opacity(0.15), lineWidth: 1))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.vertical, 2)
                            }
                        }
                        .padding(.vertical, 4)

                        // Brain state
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Best for brain state")
                                .font(.system(size: 12)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                            HStack(spacing: 8) {
                                ForEach([("","Any"),("lockedIn","⚡ Locked In"),("scattered","🌀 Scattered"),("flat","🌫 Flat"),("overloaded","🔥 Overloaded")], id: \.0) { raw, label in
                                    let sel = selState == raw
                                    Button {
                                        withAnimation(.spring(response: 0.2)) { selState = raw }
                                    } label: {
                                        Text(label)
                                            .font(.system(size: 11, weight: sel ? .bold : .regular))
                                            .foregroundStyle(sel ? Color.dsPrimary : Color.dsOnSurfaceVariant.opacity(0.5))
                                            .padding(.horizontal, 8).padding(.vertical, 5)
                                            .background(sel ? Color.dsPrimary.opacity(0.1) : Color.dsSurfaceLow, in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(.vertical, 4)

                        // Energy level
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Energy required")
                                .font(.system(size: 12)).foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                            HStack(spacing: 8) {
                                ForEach([(0,"Any"),(1,"🪫 Low"),(2,"⚡ Medium"),(3,"🚀 High")], id: \.0) { val, label in
                                    let sel = energyLevel == val
                                    Button {
                                        withAnimation(.spring(response: 0.2)) { energyLevel = val }
                                    } label: {
                                        Text(label)
                                            .font(.system(size: 11, weight: sel ? .bold : .regular))
                                            .foregroundStyle(sel ? Color.dsPrimary : Color.dsOnSurfaceVariant.opacity(0.5))
                                            .padding(.horizontal, 8).padding(.vertical, 5)
                                            .background(sel ? Color.dsPrimary.opacity(0.1) : Color.dsSurfaceLow, in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(.vertical, 4)

                    } header: { Text("ACTIVATION") }
                }

                // Checklist (task / focus / routine)
                if type != .reminder {
                    Section {
                        // Existing items
                        ForEach(checklist.indices, id: \.self) { i in
                            HStack {
                                Image(systemName: "circle")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                                Text(checklist[i])
                                    .font(.system(size: 15))
                                Spacer()
                                Button {
                                    checklist.remove(at: i)
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .onMove { from, to in checklist.move(fromOffsets: from, toOffset: to) }

                        // Single item input
                        HStack {
                            TextField("Add item…", text: $newCheckItem)
                                .focused($checkFocused)
                                .onSubmit { addCheckItem() }
                            if !newCheckItem.isEmpty {
                                Button("Add") { addCheckItem() }
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Color.dsPrimary)
                            }
                        }

                    } header: {
                        HStack {
                            Text("CHECKLIST")
                            Spacer()
                            Button {
                                showBulkInput = true
                            } label: {
                                Text("Paste list")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Color.dsPrimary)
                            }
                            .buttonStyle(.plain)
                            .textCase(nil)
                        }
                    }
                }

                // Notes
                Section {
                    TextField("Plan, notes, references…", text: $notes, axis: .vertical)
                        .lineLimit(4...)
                } header: { Text("NOTES") }

                // Links
                Section {
                    ForEach(links, id: \.self) { link in
                        LinkPreviewCard(urlString: link) {
                            links.removeAll { $0 == link }
                        }
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "link")
                            .font(.system(size: 13))
                            .foregroundStyle(linkError ? Color.red : Color.dsPrimary.opacity(0.5))
                        TextField("Paste URL…", text: $newLink)
                            .font(.system(size: 14))
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .keyboardType(.URL)
                            .onSubmit { addLink() }
                        if !newLink.isEmpty {
                            Button("Add") { addLink() }
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.dsPrimary)
                        }
                    }
                    if linkError {
                        Text("Enter a valid URL (starting with https://)")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.red.opacity(0.7))
                    }
                } header: { Text("LINKS") }

                // Quick-launch apps
                Section {
                    appSearchBar
                    if !linkedAppNames.isEmpty { selectedAppsRow }
                    appCatalogRow
                } header: { Text("QUICK APPS") }

                // Photos
                Section {
                    // Existing thumbnails
                    if !photoFilenames.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(photoFilenames, id: \.self) { filename in
                                    ZStack(alignment: .topTrailing) {
                                        if let img = UIImage(contentsOfFile: Event.photoDirectory().appendingPathComponent(filename).path) {
                                            Image(uiImage: img)
                                                .resizable()
                                                .scaledToFill()
                                                .frame(width: 80, height: 80)
                                                .clipped()
                                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                        }
                                        Button {
                                            deletePhoto(filename)
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .font(.system(size: 18))
                                                .foregroundStyle(Color.white)
                                                .shadow(radius: 2)
                                        }
                                        .buttonStyle(.plain)
                                        .offset(x: 6, y: -6)
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    // Photo picker
                    PhotosPicker(
                        selection: $selectedPhotos,
                        maxSelectionCount: 10,
                        matching: .images
                    ) {
                        Label("Add photo", systemImage: "photo.badge.plus")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.dsPrimary)
                    }
                    .onChange(of: selectedPhotos) { _, items in
                        Task { await savePickedPhotos(items) }
                    }
                } header: { Text("PHOTOS") }

                // Audio recordings
                Section {
                    ForEach(audioFilenames, id: \.self) { filename in
                        HStack(spacing: 12) {
                            Button {
                                toggleAudioPlayback(filename)
                            } label: {
                                Image(systemName: playingAudio == filename ? "stop.fill" : "play.fill")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(Color.dsPrimary)
                                    .frame(width: 32, height: 32)
                                    .background(Color.dsPrimary.opacity(0.12), in: Circle())
                            }
                            .buttonStyle(.plain)
                            Text(audioLabel(filename))
                                .font(.system(size: 14))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.7))
                            Spacer()
                            Button {
                                deleteAudio(filename)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Button {
                        toggleRecording()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: isRecording ? "stop.circle.fill" : "mic.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(isRecording ? Color.red : Color.dsPrimary)
                            Text(isRecording ? "Stop recording" : "Record voice note")
                                .font(.system(size: 14))
                                .foregroundStyle(isRecording ? Color.red : Color.dsPrimary)
                        }
                    }
                    .buttonStyle(.plain)
                } header: { Text("VOICE NOTES") }

                // Documents
                Section {
                    ForEach(documentFilenames, id: \.self) { filename in
                        HStack(spacing: 12) {
                            Image(systemName: docIcon(filename))
                                .font(.system(size: 16))
                                .foregroundStyle(Color.dsPrimary)
                                .frame(width: 32, height: 32)
                            Button {
                                previewDocURL = Event.documentDirectory().appendingPathComponent(filename)
                            } label: {
                                Text(filename)
                                    .font(.system(size: 14))
                                    .foregroundStyle(Color.dsOnBackground)
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                            Button {
                                deleteDocument(filename)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Button {
                        showDocPicker = true
                    } label: {
                        Label("Attach file", systemImage: "doc.badge.plus")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.dsPrimary)
                    }
                    .buttonStyle(.plain)
                    Button {
                        showDocCreator = true
                    } label: {
                        Label("Create new", systemImage: "square.and.pencil")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.dsPrimary)
                    }
                    .buttonStyle(.plain)
                } header: { Text("DOCUMENTS") }

                // Notification
                Section {
                    Picker("Notify before", selection: $notifyMins) {
                        ForEach(notifyOptions, id: \.value) { opt in
                            Text(opt.label).tag(opt.value)
                        }
                    }
                } header: { Text("NOTIFICATION") }

                // Color
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(Event.palette.indices, id: \.self) { i in
                                Button {
                                    colorIndex = i
                                } label: {
                                    Circle()
                                        .fill(Color(hex: Event.palette[i]))
                                        .frame(width: 28, height: 28)
                                        .overlay(
                                            Circle().strokeBorder(Color.white, lineWidth: colorIndex == i ? 3 : 0)
                                        )
                                        .scaleEffect(colorIndex == i ? 1.15 : 1.0)
                                        .animation(.spring(response: 0.2), value: colorIndex)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                } header: { Text("COLOR") }
            }
            .scrollContentBackground(.hidden)
            .background(Color.dsBackground)
            .navigationTitle(editingEvent == nil ? "New Event" : "Edit Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(canSave ? Color.dsPrimary : Color.dsOnSurfaceVariant.opacity(0.3))
                        .disabled(!canSave)
                }
            }
            .onAppear { load() }
            .sheet(isPresented: $showBulkInput) {
                BulkChecklistSheet(
                    existingCount: checklist.count,
                    onAppend:  { lines in checklist.append(contentsOf: lines) },
                    onReplace: { lines in checklist = lines }
                )
                .presentationDetents([.medium, .large])
            }
            .fileImporter(
                isPresented: $showDocPicker,
                allowedContentTypes: [.pdf, .text, .spreadsheet, .presentation,
                                      UTType(filenameExtension: "doc")  ?? .data,
                                      UTType(filenameExtension: "docx") ?? .data,
                                      UTType(filenameExtension: "xlsx") ?? .data,
                                      UTType(filenameExtension: "pptx") ?? .data],
                allowsMultipleSelection: true
            ) { result in
                if case .success(let urls) = result {
                    for url in urls { importDocument(url) }
                }
            }
            .sheet(isPresented: $showDocCreator) {
                DocumentCreatorSheet { filename in
                    documentFilenames.append(filename)
                }
            }
            .quickLookPreview($previewDocURL)
        }
    }

    // MARK: — Quick Apps sub-views

    private var appSearchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
            TextField("Search apps…", text: $appSearch)
                .font(.system(size: 14))
                .autocorrectionDisabled()
            if !appSearch.isEmpty {
                Button { appSearch = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var selectedAppsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(linkedAppNames.enumerated()), id: \.offset) { i, name in
                    let icon = Self.appCatalog.first(where: { $0.name == name })?.icon ?? "app"
                    selectedAppChip(index: i, name: name, icon: icon)
                }
            }
            .padding(.vertical, 2)
        }
        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 0))
    }

    private func selectedAppChip(index i: Int, name: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 11))
            Text(name).font(.system(size: 12, weight: .semibold))
            Button {
                withAnimation(.spring(response: 0.2)) {
                    linkedAppNames.remove(at: i)
                    if i < linkedAppSchemes.count { linkedAppSchemes.remove(at: i) }
                }
            } label: {
                Image(systemName: "xmark").font(.system(size: 9, weight: .bold))
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(Color.dsOnPrimary)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.dsPrimary, in: Capsule())
    }

    @ViewBuilder
    private var appCatalogRow: some View {
        if unselectedApps.isEmpty && !appSearch.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("\"\(appSearch)\" not in catalog")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                if showCustomApp {
                    TextField("App name", text: $customAppName)
                        .font(.system(size: 13))
                    TextField("URL scheme (e.g. strava://)", text: $customAppScheme)
                        .font(.system(size: 13))
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                    Button("Add") { addCustomApp() }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.dsPrimary)
                } else {
                    Button("Add manually") {
                        customAppName = appSearch
                        showCustomApp = true
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.dsPrimary)
                }
            }
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(unselectedApps, id: \.name) { app in
                        Button {
                            withAnimation(.spring(response: 0.2)) {
                                linkedAppNames.append(app.name)
                                linkedAppSchemes.append(app.scheme)
                                if !appSearch.isEmpty { appSearch = "" }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: app.icon).font(.system(size: 12))
                                Text(app.name).font(.system(size: 12, weight: .semibold))
                            }
                            .foregroundStyle(Color.dsPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Color.dsPrimary.opacity(0.08), in: Capsule())
                            .overlay(Capsule().strokeBorder(Color.dsPrimary.opacity(0.2), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }
            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 0))
        }
    }

    private func addCustomApp() {
        let n = customAppName.trimmingCharacters(in: .whitespaces)
        var s = customAppScheme.trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty else { return }
        if !s.isEmpty && !s.contains("://") { s += "://" }
        if !linkedAppNames.contains(n) {
            linkedAppNames.append(n)
            linkedAppSchemes.append(s)
        }
        customAppName = ""
        customAppScheme = ""
        showCustomApp = false
        appSearch = ""
    }

    // MARK: — Type chip

    private func typeChip(_ t: EventType) -> some View {
        let active = type == t
        return Button {
            withAnimation(.spring(response: 0.2)) {
                type = t
                if t == .reminder { hasEndTime = false }
                if t == .routine && repeatDays.isEmpty { repeatDays = [1,2,3,4,5] }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: t.icon)
                    .font(.system(size: 12))
                Text(t.displayName)
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(active ? Color.dsOnPrimary : Color.dsOnSurfaceVariant.opacity(0.6))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(active ? Color.dsPrimary : Color.dsSurfaceLow, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: — Helpers

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty
            && (type != .routine || !repeatDays.isEmpty)
            && !conflictsExist
    }

    // MARK: — Conflict detection

    /// Events that could conflict (excludes self, excludes reminders without duration)
    private var conflictCandidates: [Event] {
        allEvents.filter { ev in
            guard ev.persistentModelID != editingEvent?.persistentModelID else { return false }
            guard ev.endTime != nil else { return false }
            if type == .routine {
                // Routine vs routine sharing at least one repeat day
                return ev.type == .routine && !Set(ev.repeatDays).isDisjoint(with: repeatDays)
            } else {
                // Non-routine: same calendar day
                return ev.isActive(on: startTime)
            }
        }
    }

    private var conflictsExist: Bool {
        guard hasEndTime else { return false }
        let selStart = startTime
        let selEnd   = endTime
        guard selEnd > selStart else { return false }
        return conflictCandidates.contains { ev in
            let eStart = ev.startTimeOn(startTime)
            let eEnd   = ev.endTimeOn(startTime) ?? eStart
            return selStart < eEnd && selEnd > eStart
        }
    }

    private func hourFraction(_ date: Date) -> CGFloat {
        let cal = Calendar.current
        let h = cal.component(.hour,   from: date)
        let m = cal.component(.minute, from: date)
        return min(1.0, max(0.0, CGFloat(h * 60 + m) / (24.0 * 60.0)))
    }

    // MARK: — Day timeline bar

    private var dayTimelineBar: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .leading) {
                // Track
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.dsOutlineVariant.opacity(0.15))
                    .frame(height: 32)

                // Existing event blocks
                ForEach(conflictCandidates) { ev in
                    let s = hourFraction(ev.startTimeOn(startTime))
                    let e = hourFraction(ev.endTimeOn(startTime) ?? ev.startTimeOn(startTime))
                    if e > s {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color(hex: ev.color).opacity(0.55))
                            .frame(width: max(4, (e - s) * w), height: 22)
                            .offset(x: s * w, y: 5)
                    }
                }

                // Current selection
                if hasEndTime {
                    let s = hourFraction(startTime)
                    let e = hourFraction(endTime)
                    if e > s {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(conflictsExist ? Color.red.opacity(0.75) : Color.dsPrimary.opacity(0.8))
                            .frame(width: max(4, (e - s) * w), height: 22)
                            .offset(x: s * w, y: 5)
                            .animation(.easeInOut(duration: 0.2), value: conflictsExist)
                    }
                }

                // Hour markers (6h, 12h, 18h)
                ForEach([6, 12, 18], id: \.self) { h in
                    Rectangle()
                        .fill(Color.dsOutlineVariant.opacity(0.4))
                        .frame(width: 1, height: 32)
                        .offset(x: CGFloat(h) / 24.0 * w)
                }
            }
        }
        .frame(height: 32)
        .animation(.easeInOut(duration: 0.2), value: conflictsExist)
    }

    private func addCheckItem() {
        let t = newCheckItem.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        checklist.append(t)
        newCheckItem = ""
    }

    private func addLink() {
        var raw = newLink.trimmingCharacters(in: .whitespacesAndNewlines)
        if !raw.hasPrefix("http://") && !raw.hasPrefix("https://") {
            raw = "https://" + raw
        }
        guard URL(string: raw) != nil, raw.count > 8 else {
            withAnimation { linkError = true }
            return
        }
        linkError = false
        if !links.contains(raw) { links.append(raw) }
        newLink = ""
    }


    private func deletePhoto(_ filename: String) {
        photoFilenames.removeAll { $0 == filename }
        try? FileManager.default.removeItem(at: Event.photoDirectory().appendingPathComponent(filename))
    }

    private func toggleRecording() {
        if isRecording {
            if let filename = recorder.stopRecording() {
                // Move file from Documents/ to EventAudio/
                let src = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                    .appendingPathComponent(filename)
                let dst = Event.audioDirectory().appendingPathComponent(filename)
                try? FileManager.default.moveItem(at: src, to: dst)
                audioFilenames.append(filename)
            }
            isRecording = false
        } else {
            let perm = AVAudioApplication.shared.recordPermission
            if perm == .denied { return }
            if perm == .undetermined {
                AVAudioApplication.requestRecordPermission { granted in
                    DispatchQueue.main.async {
                        if granted { self.startRecorder() }
                    }
                }
            } else {
                startRecorder()
            }
        }
    }

    private func startRecorder() {
        recorder.startRecording()
        isRecording = true
    }

    private func toggleAudioPlayback(_ filename: String) {
        if playingAudio == filename {
            player?.stop()
            player = nil
            playingAudio = nil
            return
        }
        player?.stop()
        let url = Event.audioDirectory().appendingPathComponent(filename)
        if let p = try? AVAudioPlayer(contentsOf: url) {
            player = p
            playingAudio = filename
            p.play()
        }
    }

    private func deleteAudio(_ filename: String) {
        if playingAudio == filename { player?.stop(); player = nil; playingAudio = nil }
        audioFilenames.removeAll { $0 == filename }
        try? FileManager.default.removeItem(at: Event.audioDirectory().appendingPathComponent(filename))
    }

    private func importDocument(_ url: URL) {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }
        let dst = Event.documentDirectory().appendingPathComponent(url.lastPathComponent)
        // Avoid duplicates — suffix with UUID if name exists
        var finalURL = dst
        if FileManager.default.fileExists(atPath: dst.path) {
            let name = url.deletingPathExtension().lastPathComponent
            let ext  = url.pathExtension
            finalURL = Event.documentDirectory().appendingPathComponent("\(name)_\(UUID().uuidString.prefix(6)).\(ext)")
        }
        try? FileManager.default.copyItem(at: url, to: finalURL)
        documentFilenames.append(finalURL.lastPathComponent)
    }

    private func deleteDocument(_ filename: String) {
        documentFilenames.removeAll { $0 == filename }
        try? FileManager.default.removeItem(at: Event.documentDirectory().appendingPathComponent(filename))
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

    private func audioLabel(_ filename: String) -> String {
        // "event_1713345678.m4a" → "Voice note 1", "Voice note 2"…
        let idx = (audioFilenames.firstIndex(of: filename) ?? 0) + 1
        return "Voice note \(idx)"
    }

    @MainActor
    private func savePickedPhotos(_ items: [PhotosPickerItem]) async {
        for item in items {
            guard let data = try? await item.loadTransferable(type: Data.self),
                  let img  = UIImage(data: data),
                  let jpeg = img.jpegData(compressionQuality: 0.8) else { continue }
            let filename = "\(UUID().uuidString).jpg"
            let url = Event.photoDirectory().appendingPathComponent(filename)
            try? jpeg.write(to: url)
            photoFilenames.append(filename)
        }
        selectedPhotos = []
    }

    private func load() {
        if !prefillTitle.isEmpty { title = prefillTitle }
        guard let e = editingEvent else { return }
        title          = e.title
        notes          = e.notes
        type           = e.type
        startTime      = e.startTime
        hasEndTime     = e.endTime != nil
        endTime        = e.endTime ?? e.startTime.addingTimeInterval(3600)
        repeatDays     = Set(e.repeatDays)
        notifyMins     = e.notifyMins
        colorIndex     = e.colorIndex
        checklist      = e.checklist
        photoFilenames    = e.photoFilenames
        audioFilenames    = e.audioFilenames
        documentFilenames = e.documentFilenames
        links             = e.links
        linkedAppNames    = e.linkedAppNames
        linkedAppSchemes  = e.linkedAppSchemes
        selCategory       = e.activationCategory
        selState          = e.linkedState ?? ""
        energyLevel       = e.energyRequirement
    }

    private func save() {
        let resolvedEnd = hasEndTime ? endTime : nil

        if let existing = editingEvent {
            existing.title          = title.trimmingCharacters(in: .whitespaces)
            existing.notes          = notes
            existing.type           = type
            existing.startTime      = startTime
            existing.endTime        = resolvedEnd
            existing.repeatDays     = type == .routine ? Array(repeatDays).sorted() : []
            existing.notifyMins     = notifyMins
            existing.colorIndex     = colorIndex
            existing.checklist      = checklist
            existing.photoFilenames    = photoFilenames
            existing.audioFilenames    = audioFilenames
            existing.documentFilenames = documentFilenames
            existing.links             = links
            existing.linkedAppNames       = linkedAppNames
            existing.linkedAppSchemes     = linkedAppSchemes
            existing.activationCategory   = selCategory
            existing.linkedState          = selState.isEmpty ? nil : selState
            existing.energyRequirement    = energyLevel
        } else {
            let event = Event(
                title:      title.trimmingCharacters(in: .whitespaces),
                startTime:  startTime,
                endTime:    resolvedEnd,
                type:       type,
                repeatDays: type == .routine ? Array(repeatDays).sorted() : [],
                checklist:  checklist,
                notifyMins: notifyMins,
                colorIndex: colorIndex
            )
            event.notes             = notes
            event.photoFilenames    = photoFilenames
            event.audioFilenames    = audioFilenames
            event.documentFilenames = documentFilenames
            event.links             = links
            event.linkedAppNames       = linkedAppNames
            event.linkedAppSchemes     = linkedAppSchemes
            event.activationCategory   = selCategory
            event.linkedState          = selState.isEmpty ? nil : selState
            event.energyRequirement    = energyLevel
            context.insert(event)
        }
        dismiss()
    }
}

// MARK: — Date rounding helper

private extension Date {
    func rounded(to minutes: Int) -> Date {
        let cal = Calendar.current
        var comps = cal.dateComponents([.year,.month,.day,.hour,.minute], from: self)
        let m = (comps.minute ?? 0)
        comps.minute = (m / minutes + 1) * minutes
        comps.second = 0
        return cal.date(from: comps) ?? self
    }
}
