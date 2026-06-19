import SwiftUI

// MARK: — MoodAppsView
// Settings screen: for each recovery mood, configure which app to open.

struct MoodAppsView: View {
    @Environment(\.dismiss) private var dismiss

    // Recovery moods only (positive moods don't open external apps)
    private let moodRows: [MoodAppRow] = [
        MoodAppRow(mood: "sad",          emoji: "😞", label: "Sad",       settingsKey: "mood_sad"),
        MoodAppRow(mood: "stressed",     emoji: "😤", label: "Stressed",  settingsKey: "mood_stressed"),
        MoodAppRow(mood: "angry",        emoji: "😡", label: "Angry",     settingsKey: "mood_angry"),
        MoodAppRow(mood: "bored",        emoji: "😑", label: "Bored",     settingsKey: "mood_bored"),
        MoodAppRow(mood: "overthinking", emoji: "🌀", label: "Spinning",  settingsKey: "mood_overthinking"),
    ]

    var body: some View {
        ZStack {
            Color.dsBackground.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {

                    // Description
                    Text("When you select a mood, Spark Pulse suggests an app to help. You can override the default with any app installed on your iPhone.")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                        .lineSpacing(4)
                        .padding(.horizontal, 20)
                        .padding(.top, 16)
                        .padding(.bottom, 28)

                    VStack(spacing: 1) {
                        ForEach(moodRows.indices, id: \.self) { i in
                            MoodAppRowView(row: moodRows[i])

                            if i < moodRows.count - 1 {
                                Divider()
                                    .background(Color.dsOutlineVariant.opacity(0.12))
                                    .padding(.leading, 72)
                            }
                        }
                    }
                    .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(Color.dsOutlineVariant.opacity(0.15), lineWidth: 1))
                    .padding(.horizontal, 16)
                }
            }
        }
        .navigationTitle("Mood Apps")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
                    .foregroundStyle(Color.dsPrimary)
            }
        }
    }
}

// MARK: — Row model

struct MoodAppRow {
    let mood:        String
    let emoji:       String
    let label:       String
    let settingsKey: String

    // Default app per mood (same as MoodCheckIn.swift)
    var defaultName: String? {
        switch mood {
        case "sad":          return "Nike Run Club"
        case "stressed":     return "Headspace"
        case "angry":        return "Fitness"
        case "bored":        return "WhatsApp"
        case "overthinking": return nil
        default:             return nil
        }
    }

    var defaultScheme: String? {
        switch mood {
        case "sad":          return "nikerunclub://"
        case "stressed":     return "headspace://"
        case "angry":        return "x-apple-fitness://"
        case "bored":        return "whatsapp://"
        default:             return nil
        }
    }
}

// MARK: — Single row view

struct MoodAppRowView: View {
    let row: MoodAppRow

    @State private var showEditor = false

    private var customName:   String? { UserDefaults.standard.string(forKey: "\(row.settingsKey)_name") }
    private var customScheme: String? { UserDefaults.standard.string(forKey: "\(row.settingsKey)_scheme") }

    private var displayName: String {
        customName ?? row.defaultName ?? "None"
    }

    private var hasCustom: Bool { customName != nil }

    var body: some View {
        Button { showEditor = true } label: {
            HStack(spacing: 14) {
                // Mood emoji
                Text(row.emoji)
                    .font(.system(size: 22))
                    .frame(width: 40, height: 40)
                    .background(Color.dsOutlineVariant.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 3) {
                    Text(row.label)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.dsOnBackground)
                    HStack(spacing: 5) {
                        if hasCustom {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(Color.dsSuccess)
                        }
                        Text(displayName)
                            .font(.system(size: 12))
                            .foregroundStyle(hasCustom
                                ? Color.dsSuccess
                                : Color.dsOnSurfaceVariant.opacity(0.4))
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showEditor) {
            MoodAppEditorView(row: row)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.dsBackground)
        }
    }
}

// MARK: — Editor sheet

struct MoodAppEditorView: View {
    @Environment(\.dismiss) private var dismiss
    let row: MoodAppRow

    @State private var appName:   String = ""
    @State private var appScheme: String = ""
    @State private var showHelp   = false

    private var nameKey:   String { "\(row.settingsKey)_name" }
    private var schemeKey: String { "\(row.settingsKey)_scheme" }

    // Mood-specific app suggestions
    private var suggestions: [(name: String, scheme: String, icon: String)] {
        switch row.mood {
        case "sad":
            // Sadness → movement + mood lift + music
            return [
                ("Nike Run Club", "nikerunclub://",    "figure.run"),
                ("Strava",        "strava://",          "figure.outdoor.cycle"),
                ("Spotify",       "spotify://",         "music.note"),
                ("YouTube",       "youtube://",         "play.rectangle.fill"),
                ("Calm",          "calm://",            "moon.fill"),
                ("Headspace",     "headspace://",       "leaf.fill"),
                ("Daylio",        "daylio://",          "heart.text.square.fill"),
                ("Wim Hof",       "wimhof://",          "wind"),
            ]
        case "stressed":
            // Stress → breathe, meditate, calm down
            return [
                ("Headspace",     "headspace://",       "leaf.fill"),
                ("Calm",          "calm://",            "moon.fill"),
                ("Insight Timer", "insighttimer://",    "timer"),
                ("Wim Hof",       "wimhof://",          "wind"),
                ("Spotify",       "spotify://",         "music.note"),
                ("Nike Run Club", "nikerunclub://",     "figure.run"),
                ("YouTube",       "youtube://",         "play.rectangle.fill"),
                ("Notes",         "mobilenotes://",     "note.text"),
            ]
        case "angry":
            // Anger → burn it off physically
            return [
                ("Fitness",       "x-apple-fitness://", "dumbbell.fill"),
                ("Nike Run Club", "nikerunclub://",     "figure.run"),
                ("Strava",        "strava://",          "figure.outdoor.cycle"),
                ("Spotify",       "spotify://",         "music.note"),
                ("Wim Hof",       "wimhof://",          "wind"),
                ("Headspace",     "headspace://",       "leaf.fill"),
                ("YouTube",       "youtube://",         "play.rectangle.fill"),
                ("Calm",          "calm://",            "moon.fill"),
            ]
        case "bored":
            // Boredom → connect, learn, create
            return [
                ("WhatsApp",      "whatsapp://",        "message.fill"),
                ("Duolingo",      "duolingo://",        "text.book.closed.fill"),
                ("YouTube",       "youtube://",         "play.rectangle.fill"),
                ("Spotify",       "spotify://",         "music.note"),
                ("Audible",       "audible://",         "headphones"),
                ("Kindle",        "kindle://",          "book.fill"),
                ("Nike Run Club", "nikerunclub://",     "figure.run"),
                ("Maps",          "maps://",            "map.fill"),
            ]
        case "overthinking":
            // Overthinking → walk, ground, journal
            return [
                ("Maps",          "maps://",            "map.fill"),
                ("Calm",          "calm://",            "moon.fill"),
                ("Headspace",     "headspace://",       "leaf.fill"),
                ("Nike Run Club", "nikerunclub://",     "figure.run"),
                ("Notes",         "mobilenotes://",     "note.text"),
                ("Insight Timer", "insighttimer://",    "timer"),
                ("Spotify",       "spotify://",         "music.note"),
                ("Wim Hof",       "wimhof://",          "wind"),
            ]
        default:
            return [
                ("Headspace",     "headspace://",       "leaf.fill"),
                ("Calm",          "calm://",            "moon.fill"),
                ("Spotify",       "spotify://",         "music.note"),
                ("Nike Run Club", "nikerunclub://",     "figure.run"),
            ]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // Header
            HStack(spacing: 10) {
                Text(row.emoji).font(.system(size: 28))
                VStack(alignment: .leading, spacing: 2) {
                    Text("When feeling \(row.label.lowercased())")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Color.dsOnBackground)
                    Text("Open this app instead")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.45))
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                        .frame(width: 28, height: 28)
                        .background(Color.dsSurfaceLow, in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 20)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {

                    // Suggestions
                    VStack(alignment: .leading, spacing: 8) {
                        Text("QUICK SELECT")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1.5)
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                            .padding(.horizontal, 4)

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                            ForEach(suggestions, id: \.name) { s in
                                let isSelected = appName == s.name
                                Button {
                                    withAnimation(.spring(response: 0.2)) {
                                        appName   = s.name
                                        appScheme = s.scheme
                                    }
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: s.icon)
                                            .font(.system(size: 13))
                                            .foregroundStyle(isSelected ? Color.dsOnPrimary : Color.dsPrimary)
                                            .frame(width: 20)
                                        Text(s.name)
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundStyle(isSelected ? Color.dsOnPrimary : Color.dsOnBackground)
                                            .lineLimit(1)
                                        Spacer()
                                        if isSelected {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(Color.dsOnPrimary)
                                        }
                                    }
                                    .padding(.horizontal, 12)
                                    .frame(height: 44)
                                    .background(
                                        isSelected ? Color.dsPrimary : Color.dsSurfaceLow,
                                        in: RoundedRectangle(cornerRadius: 12)
                                    )
                                    .overlay(RoundedRectangle(cornerRadius: 12)
                                        .strokeBorder(
                                            isSelected ? Color.clear : Color.dsOutlineVariant.opacity(0.15),
                                            lineWidth: 1
                                        ))
                                }
                                .buttonStyle(.plain)
                                .animation(.spring(response: 0.2), value: isSelected)
                            }
                        }
                    }

                    // Custom entry
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("CUSTOM APP")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(1.5)
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                            Spacer()
                            Button { showHelp.toggle() } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "questionmark.circle")
                                        .font(.system(size: 11))
                                    Text("How to find URL scheme")
                                        .font(.system(size: 10))
                                }
                                .foregroundStyle(Color.dsPrimary.opacity(0.6))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 4)

                        if showHelp {
                            Text("Every app has a URL scheme (e.g. spotify://). Search \"[app name] URL scheme\" online or check the app's documentation.")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                                .padding(12)
                                .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 10))
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }

                        VStack(spacing: 8) {
                            HStack(spacing: 10) {
                                Text("Name")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                                    .frame(width: 52, alignment: .leading)
                                TextField("e.g. Calm", text: $appName)
                                    .font(.system(size: 14))
                                    .foregroundStyle(Color.dsOnBackground)
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 44)
                            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(Color.dsOutlineVariant.opacity(0.15), lineWidth: 1))

                            HStack(spacing: 10) {
                                Text("URL")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                                    .frame(width: 52, alignment: .leading)
                                TextField("e.g. calm://", text: $appScheme)
                                    .font(.system(size: 14))
                                    .foregroundStyle(Color.dsOnBackground)
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                                    .keyboardType(.URL)
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 44)
                            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(Color.dsOutlineVariant.opacity(0.15), lineWidth: 1))
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
                .animation(.spring(response: 0.3), value: showHelp)
            }

            // Action buttons
            VStack(spacing: 8) {
                Button { save() } label: {
                    Text(appName.isEmpty ? "Remove custom app" : "Save")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(appName.isEmpty ? Color.dsOnSurfaceVariant.opacity(0.5) : Color.dsOnPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            appName.isEmpty ? Color.dsSurfaceLow : Color.dsPrimary,
                            in: RoundedRectangle(cornerRadius: 14)
                        )
                }
                .buttonStyle(.plain)

                if UserDefaults.standard.string(forKey: nameKey) != nil {
                    Button {
                        UserDefaults.standard.removeObject(forKey: nameKey)
                        UserDefaults.standard.removeObject(forKey: schemeKey)
                        dismiss()
                    } label: {
                        Text("Reset to default (\(row.defaultName ?? "None"))")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 28)
        }
        .onAppear { loadSaved() }
    }

    private func loadSaved() {
        appName   = UserDefaults.standard.string(forKey: nameKey)   ?? ""
        appScheme = UserDefaults.standard.string(forKey: schemeKey) ?? ""
    }

    private func save() {
        let d = UserDefaults.standard
        if appName.isEmpty {
            d.removeObject(forKey: nameKey)
            d.removeObject(forKey: schemeKey)
        } else {
            d.set(appName,   forKey: nameKey)
            d.set(appScheme, forKey: schemeKey)
        }
        dismiss()
    }
}
