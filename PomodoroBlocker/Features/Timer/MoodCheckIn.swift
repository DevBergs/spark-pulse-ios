import SwiftUI

// MARK: — State Engine: BrainState (UI layer)
// Replaces emotion-based "mood" with functional execution states.
// Maps internally to MoodState for backend/recommendation logic.

struct MicroState: Identifiable {
    let id:        String
    let icon:      String   // emoji
    let label:     String
    let moodState: MoodState
}

enum BrainState: String, CaseIterable, Identifiable {
    case lockedIn   = "locked_in"
    case scattered  = "scattered"
    case flat       = "flat"
    case overloaded = "overloaded"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .lockedIn:   return "bolt.fill"
        case .scattered:  return "tornado"
        case .flat:       return "cloud.fill"
        case .overloaded: return "flame.fill"
        }
    }

    var emoji: String {
        switch self {
        case .lockedIn:   return "⚡"
        case .scattered:  return "🌀"
        case .flat:       return "🌫"
        case .overloaded: return "🔥"
        }
    }

    var label: String {
        switch self {
        case .lockedIn:   return "Locked In"
        case .scattered:  return "Scattered"
        case .flat:       return "Flat"
        case .overloaded: return "Overloaded"
        }
    }

    var description: String {
        switch self {
        case .lockedIn:   return "Your brain is ready for difficult work."
        case .scattered:  return "You're jumping between thoughts and tasks."
        case .flat:       return "Low stimulation. Hard to start."
        case .overloaded: return "Stress is blocking execution."
        }
    }

    var accentColor: Color {
        switch self {
        case .lockedIn:   return Color.dsSuccess
        case .scattered:  return Color.dsPrimary
        case .flat:       return Color(hex: "6B9BD2")
        case .overloaded: return Color(hex: "E8A838")
        }
    }

    var needsRecovery: Bool {
        self != .lockedIn
    }

    var microStates: [MicroState] {
        switch self {
        case .scattered:
            return [
                MicroState(id: "s1", icon: "🌀", label: "Too many thoughts", moodState: .overthinking),
                MicroState(id: "s2", icon: "📱", label: "Doomscrolling",      moodState: .bored),
                MicroState(id: "s3", icon: "🔀", label: "Switching tasks",    moodState: .overthinking),
                MicroState(id: "s4", icon: "❓", label: "Can't decide",       moodState: .overthinking),
            ]
        case .flat:
            return [
                MicroState(id: "f1", icon: "😴", label: "Tired",              moodState: .sad),
                MicroState(id: "f2", icon: "😑", label: "Bored",              moodState: .bored),
                MicroState(id: "f3", icon: "🪫", label: "Emotionally drained", moodState: .sad),
            ]
        default:
            return []
        }
    }

    func toMoodState(micro: MicroState? = nil) -> MoodState {
        if let m = micro { return m.moodState }
        switch self {
        case .lockedIn:   return .great
        case .scattered:  return .overthinking
        case .flat:       return .sad
        case .overloaded: return .stressed
        }
    }
}

// MARK: — Mood model (internal backend — do not use in UI)

enum MoodState: String, CaseIterable, Identifiable {
    // Positive → negative order
    case great        = "great"
    case motivated    = "motivated"
    case okay         = "okay"
    case bored        = "bored"
    case overthinking = "overthinking"
    case stressed     = "stressed"
    case angry        = "angry"
    case sad          = "sad"

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .great:        return "⚡️"
        case .motivated:    return "💪"
        case .okay:         return "😐"
        case .bored:        return "😑"
        case .overthinking: return "🌀"
        case .stressed:     return "😤"
        case .angry:        return "😡"
        case .sad:          return "😞"
        }
    }

    var label: String {
        switch self {
        case .great:        return "Energized"
        case .motivated:    return "Motivated"
        case .okay:         return "Okay"
        case .bored:        return "Bored"
        case .overthinking: return "Spinning"
        case .stressed:     return "Stressed"
        case .angry:        return "Angry"
        case .sad:          return "Sad"
        }
    }

    var accentColor: Color {
        switch self {
        case .great:        return Color.dsSuccess
        case .motivated:    return Color.dsPrimary
        case .okay:         return Color(hex: "8BA888")
        case .bored:        return Color(hex: "9B9EC7")
        case .overthinking: return Color.dsPrimary
        case .stressed:     return Color(hex: "E8A838")
        case .angry:        return Color(hex: "E05C5C")
        case .sad:          return Color(hex: "6B9BD2")
        }
    }

    var needsRecovery: Bool {
        switch self {
        case .great, .motivated, .okay: return false
        default:                        return true
        }
    }

    var recommendation: MoodRecommendation {
        switch self {
        case .great:
            return MoodRecommendation(
                readyMessage: "You're primed.\nThis is your best window — use it.",
                headline:     nil, body: nil,
                icon:         "bolt.fill",
                appName: nil, appScheme: nil,
                settingsKey:  "mood_great"
            )
        case .motivated:
            return MoodRecommendation(
                readyMessage: "You're in the zone.\nDon't overthink it — let's go.",
                headline:     nil, body: nil,
                icon:         "flame.fill",
                appName: nil, appScheme: nil,
                settingsKey:  "mood_motivated"
            )
        case .okay:
            return MoodRecommendation(
                readyMessage: "Good enough to start.\nSometimes you just need to begin.",
                headline:     nil, body: nil,
                icon:         "checkmark",
                appName: nil, appScheme: nil,
                settingsKey:  "mood_okay"
            )
        case .bored:
            return MoodRecommendation(
                readyMessage: nil,
                headline:     "Call someone you care about.",
                body:         "Boredom is a signal. Real connection — even 5 minutes — recharges everything.",
                icon:         "person.2.fill",
                appName:      "WhatsApp",
                appScheme:    "whatsapp://",
                settingsKey:  "mood_bored"
            )
        case .overthinking:
            return MoodRecommendation(
                readyMessage: nil,
                headline:     "Take a slow walk.",
                body:         "Walking externalizes the noise in your head. Your best clarity comes when you move.",
                icon:         "figure.walk",
                appName: nil, appScheme: nil,
                settingsKey:  "mood_overthinking"
            )
        case .stressed:
            return MoodRecommendation(
                readyMessage: nil,
                headline:     "Take 5 minutes to meditate.",
                body:         "Stress narrows your thinking. A short meditation opens it back up.",
                icon:         "leaf.fill",
                appName:      "Headspace",
                appScheme:    "headspace://",
                settingsKey:  "mood_stressed"
            )
        case .angry:
            return MoodRecommendation(
                readyMessage: nil,
                headline:     "Channel it into a workout.",
                body:         "Anger is energy. Lift something heavy and you'll come back completely focused.",
                icon:         "dumbbell.fill",
                appName:      "Fitness",
                appScheme:    "x-apple-fitness://",
                settingsKey:  "mood_angry"
            )
        case .sad:
            return MoodRecommendation(
                readyMessage: nil,
                headline:     "Go for a run.",
                body:         "Even 10 minutes outside resets your mind. Movement breaks the loop — come back ready.",
                icon:         "figure.run",
                appName:      "Nike Run Club",
                appScheme:    "nikerunclub://",
                settingsKey:  "mood_sad"
            )
        }
    }
}

struct MoodRecommendation {
    let readyMessage:  String?   // shown when mood is good — replaces recovery card
    let headline:      String?
    let body:          String?
    let icon:          String
    let appName:       String?
    let appScheme:     String?
    let settingsKey:   String
}

// MARK: — Recovery ecosystem models

struct RecommendedApp: Identifiable {
    let id:          String
    let name:        String
    let icon:        String        // SF Symbol
    let purpose:     String        // "Focus sounds", "Guided breathing"
    let deepLink:    String        // "" = no deep link
    let appStoreURL: String
    let states:      [BrainState]

    var isInstalled: Bool {
        guard !deepLink.isEmpty, let url = URL(string: deepLink) else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    static let all: [RecommendedApp] = [
        // Focus / Locked In
        RecommendedApp(id: "endel",         name: "Endel",          icon: "waveform",           purpose: "AI focus sounds",       deepLink: "endel://",           appStoreURL: "https://apps.apple.com/app/endel/id1346247457",            states: [.scattered, .lockedIn]),
        RecommendedApp(id: "forest",        name: "Forest",         icon: "leaf",               purpose: "Stay focused",          deepLink: "forest://",          appStoreURL: "https://apps.apple.com/app/forest/id866450515",            states: [.lockedIn]),
        RecommendedApp(id: "spotify",       name: "Spotify",        icon: "music.note",         purpose: "Music / white noise",   deepLink: "spotify://",         appStoreURL: "https://apps.apple.com/app/spotify/id324684580",           states: [.scattered, .flat, .lockedIn]),
        RecommendedApp(id: "things3",       name: "Things 3",       icon: "checklist",          purpose: "Task planning",         deepLink: "things3://",         appStoreURL: "https://apps.apple.com/app/things-3/id904237743",          states: [.scattered, .lockedIn]),
        RecommendedApp(id: "todoist",       name: "Todoist",        icon: "checkmark.circle",   purpose: "Task list",             deepLink: "todoist://",         appStoreURL: "https://apps.apple.com/app/todoist/id572688855",           states: [.scattered, .lockedIn]),
        RecommendedApp(id: "omnifocus",     name: "OmniFocus",      icon: "square.and.pencil",  purpose: "Deep work planning",    deepLink: "omnifocus://",       appStoreURL: "https://apps.apple.com/app/omnifocus-4/id1346301843",      states: [.lockedIn]),
        // Brain dump / Scattered
        RecommendedApp(id: "bear",          name: "Bear",           icon: "note.text",          purpose: "Brain dump notes",      deepLink: "bear://",            appStoreURL: "https://apps.apple.com/app/bear/id1016366447",             states: [.scattered]),
        RecommendedApp(id: "notes",         name: "Notes",          icon: "note.text",          purpose: "Quick capture",         deepLink: "mobilenotes://",     appStoreURL: "https://apps.apple.com/app/notes/id1110145109",            states: [.scattered, .lockedIn]),
        RecommendedApp(id: "notion",        name: "Notion",         icon: "doc.richtext",       purpose: "Brain dump / planning", deepLink: "notion://",          appStoreURL: "https://apps.apple.com/app/notion/id1232780281",           states: [.scattered]),
        RecommendedApp(id: "obsidian",      name: "Obsidian",       icon: "link",               purpose: "Linked thinking",       deepLink: "obsidian://",        appStoreURL: "https://apps.apple.com/app/obsidian/id1557175442",         states: [.scattered]),
        RecommendedApp(id: "drafts",        name: "Drafts",         icon: "pencil.and.outline", purpose: "Instant text capture",  deepLink: "drafts5://",         appStoreURL: "https://apps.apple.com/app/drafts/id1236254471",           states: [.scattered]),
        // Movement / Flat
        RecommendedApp(id: "nikerun",       name: "Nike Run Club",  icon: "figure.run",         purpose: "Running",               deepLink: "nikerunclub://",     appStoreURL: "https://apps.apple.com/app/nike-run-club/id387771637",     states: [.flat]),
        RecommendedApp(id: "fitness",       name: "Fitness",        icon: "figure.walk",        purpose: "Workouts",              deepLink: "x-apple-fitness://", appStoreURL: "https://apps.apple.com/app/fitness/id1208224953",          states: [.flat, .overloaded]),
        // Calm / Overloaded
        RecommendedApp(id: "calm",          name: "Calm",           icon: "leaf.fill",          purpose: "Guided meditation",     deepLink: "calm://",            appStoreURL: "https://apps.apple.com/app/calm/id571800810",              states: [.overloaded]),
        RecommendedApp(id: "headspace",     name: "Headspace",      icon: "brain.head.profile", purpose: "Meditation",            deepLink: "headspace://",       appStoreURL: "https://apps.apple.com/app/headspace/id493145008",         states: [.overloaded]),
        RecommendedApp(id: "wakingup",      name: "Waking Up",      icon: "sun.horizon.fill",   purpose: "Mindfulness",           deepLink: "waking-up://",       appStoreURL: "https://apps.apple.com/app/waking-up/id1307534065",        states: [.overloaded]),
        RecommendedApp(id: "insighttimer",  name: "Insight Timer",  icon: "timer",              purpose: "Free meditation",       deepLink: "insight-timer://",   appStoreURL: "https://apps.apple.com/app/insight-timer/id337472899",     states: [.overloaded]),
        // Connection / Flat
        RecommendedApp(id: "whatsapp",      name: "WhatsApp",       icon: "message.fill",       purpose: "Connect with someone",  deepLink: "whatsapp://",        appStoreURL: "https://apps.apple.com/app/whatsapp-messenger/id310633997", states: [.flat]),
        // Habit / tracking
        RecommendedApp(id: "streaks",       name: "Streaks",        icon: "flame.fill",         purpose: "Habit tracking",        deepLink: "streaks://",         appStoreURL: "https://apps.apple.com/app/streaks/id963034692",           states: [.lockedIn, .flat]),
        RecommendedApp(id: "daylio",        name: "Daylio",         icon: "chart.bar.fill",     purpose: "Mood & journal",        deepLink: "daylio://",          appStoreURL: "https://apps.apple.com/app/daylio-journal/id1194023242",   states: [.flat, .overloaded]),
    ]
}

struct RecoveryContent {
    let headline: String
    let steps:    [String]
    let duration: String
    let why:      String

    static func content(for state: BrainState, micro: MicroState?) -> RecoveryContent {
        switch state {
        case .lockedIn:
            return RecoveryContent(
                headline: "Protect your momentum",
                steps: [
                    "Set a 25-min focus timer — no interruptions",
                    "Silence all non-essential notifications",
                    "Open only what you need for this task",
                    "Commit to finishing before checking anything else"
                ],
                duration: "1 min setup",
                why: "Flow states are rare and fragile. Research shows it takes 23 minutes to regain deep focus after an interruption. Guard this window."
            )
        case .overloaded:
            return RecoveryContent(
                headline: "5-4-3-2-1 grounding",
                steps: [
                    "Name 5 things you can see right now",
                    "Name 4 things you can physically touch",
                    "Name 3 things you can hear",
                    "Name 2 things you can smell",
                    "Name 1 thing you can taste"
                ],
                duration: "3 min",
                why: "Sensory grounding interrupts the stress response by shifting attention from abstract worry to concrete experience — activating your parasympathetic nervous system."
            )
        case .scattered:
            switch micro?.id {
            case "s1": // Too many thoughts
                return RecoveryContent(
                    headline: "Clear the mental clutter",
                    steps: [
                        "Open Notes or the Ideas Box in this app",
                        "Write every thought down — unfiltered, fast",
                        "Pick just one to act on now",
                        "Close or hide everything else"
                    ],
                    duration: "5 min",
                    why: "Your working memory has limited capacity. A brain dump offloads the buffer, reducing cognitive load so you can focus on one thing at a time."
                )
            case "s2": // Doomscrolling
                return RecoveryContent(
                    headline: "Pattern interrupt",
                    steps: [
                        "Put the phone face-down right now",
                        "Stand up and move for 2 minutes",
                        "Write one task you will start immediately",
                        "Set a 10-min timer and begin"
                    ],
                    duration: "3 min",
                    why: "Doomscrolling activates the same dopamine loop as slot machines. Physical movement breaks the pattern and resets your attention system."
                )
            case "s3": // Switching tasks
                return RecoveryContent(
                    headline: "Pick one. Only one.",
                    steps: [
                        "List everything you're currently juggling",
                        "Mark the one that matters most today",
                        "Close or hide everything else",
                        "Start that one task with a 15-min sprint"
                    ],
                    duration: "5 min",
                    why: "Task-switching costs up to 40% of productive time. Committing to one task — even briefly — restores executive function."
                )
            default: // Can't decide / skip
                return RecoveryContent(
                    headline: "Make a fast, reversible choice",
                    steps: [
                        "List your top 3 options — 60 seconds max",
                        "Ask: 'Which would I regret not trying?'",
                        "Pick that one. You can always adjust later."
                    ],
                    duration: "2 min",
                    why: "Decision fatigue depletes mental energy. Spending less time deciding preserves that energy for doing. Done is better than perfect."
                )
            }
        case .flat:
            switch micro?.id {
            case "f1": // Tired
                return RecoveryContent(
                    headline: "Low-energy protocol",
                    steps: [
                        "Drink a full glass of cold water now",
                        "Do 10 slow neck rolls and shoulder shrugs",
                        "Set a 10-min timer — commit to just starting",
                        "After 10 min, reassess. You'll likely keep going."
                    ],
                    duration: "5 min",
                    why: "Even mild dehydration reduces cognitive function by 10–15%. Movement increases blood flow without requiring high energy. Starting is the hardest part — the rest follows."
                )
            case "f2": // Bored
                return RecoveryContent(
                    headline: "Create a micro-challenge",
                    steps: [
                        "Find the most boring task on your list",
                        "Set a 15-min timer and try to finish it completely",
                        "Track how fast you can do it — make it a speed game"
                    ],
                    duration: "2 min",
                    why: "Boredom responds to novelty and challenge. Gamification activates the same reward circuits as video games, even on mundane tasks."
                )
            default: // Emotionally drained / skip
                return RecoveryContent(
                    headline: "Restore before you produce",
                    steps: [
                        "Give yourself permission to rest for 20 min",
                        "Do one small, restorative thing — walk, tea, music",
                        "Return with one tiny task to ease back in gently"
                    ],
                    duration: "20 min",
                    why: "Emotional exhaustion depletes prefrontal cortex resources. Pushing through increases cortisol and makes recovery take longer. Rest is not waste — it's investment."
                )
            }
        }
    }
}

// MARK: — Task difficulty scoring

private func difficultyScore(_ event: Event) -> Int {
    var score = 0
    score += (event.durationMinutes ?? 0) / 15          // 15min = 1 pt
    score += event.checklist.count * 2                  // each checklist item = 2 pts
    if event.type == .focus   { score += 6 }
    if event.type == .routine { score += 2 }
    return score
}

// MARK: — Mood Check-In Card

struct MoodCheckInCard: View {
    var todayEvents: [Event] = []
    var onOpenCalendar: (() -> Void)? = nil
    var onScheduleReturn: ((_ mood: String, _ appName: String) -> Void)? = nil

    @State private var selected: MoodState? = nil
    @State private var showResponse = false

    // Tasks filtered by mood-relevant difficulty
    private func suggestedTasks(for mood: MoodState) -> [Event] {
        let now = Date()
        let undone = todayEvents.filter {
            $0.isActive(on: now) && !$0.isDone && $0.type != .reminder
        }
        switch mood {
        case .great, .motivated:
            // Hardest first — highest score
            return Array(undone.sorted { difficultyScore($0) > difficultyScore($1) }.prefix(3))
        case .bored:
            // Easiest first — lowest score but not zero
            return Array(undone.sorted { difficultyScore($0) < difficultyScore($1) }.prefix(3))
        case .stressed:
            // Low effort — short duration, no or small checklist
            return Array(undone
                .filter { (($0.durationMinutes ?? 0) < 30) && $0.checklist.count <= 2 }
                .sorted { ($0.durationMinutes ?? 0) < ($1.durationMinutes ?? 0) }
                .prefix(3))
        default:
            return []
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            if !showResponse {
                moodPicker
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            if let mood = selected, showResponse {
                if mood.needsRecovery {
                    recoveryCard(mood: mood)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                } else {
                    readyCard(mood: mood)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.82), value: showResponse)
        .animation(.spring(response: 0.3, dampingFraction: 0.75), value: selected)
    }

    // MARK: — Mood picker

    private var moodPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How are you feeling?")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.dsOnBackground.opacity(0.4))
                .padding(.horizontal, 20)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(MoodState.allCases) { mood in
                        moodBubble(mood)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 4)
            }
        }
    }

    private func moodBubble(_ mood: MoodState) -> some View {
        let isSelected = selected == mood
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                if selected == mood {
                    selected = nil
                    showResponse = false
                } else {
                    selected = mood
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                        withAnimation(.spring(response: 0.4)) { showResponse = true }
                    }
                }
            }
        } label: {
            VStack(spacing: 5) {
                Text(mood.emoji)
                    .font(.system(size: 26))
                    .scaleEffect(isSelected ? 1.15 : 1.0)
                Text(mood.label)
                    .font(.system(size: 9, weight: isSelected ? .bold : .medium))
                    .foregroundStyle(isSelected ? mood.accentColor : Color.dsOnBackground.opacity(0.35))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(width: 68, height: 68)
            .background(
                isSelected ? mood.accentColor.opacity(0.12) : Color.white.opacity(0.55),
                in: RoundedRectangle(cornerRadius: 16)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(
                        isSelected ? mood.accentColor.opacity(0.4) : Color.white.opacity(0.5),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(isSelected ? 0.07 : 0.02), radius: 8, y: 3)
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isSelected)
    }

    // MARK: — Recovery card

    private func recoveryCard(mood: MoodState) -> some View {
        let rec    = mood.recommendation
        let scheme = UserDefaults.standard.string(forKey: "\(rec.settingsKey)_scheme") ?? rec.appScheme
        let name   = UserDefaults.standard.string(forKey: "\(rec.settingsKey)_name")   ?? rec.appName

        return VStack(alignment: .leading, spacing: 0) {

            // Mood label + dismiss
            HStack {
                HStack(spacing: 6) {
                    Text(mood.emoji).font(.system(size: 14))
                    Text(mood.label.uppercased())
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(mood.accentColor)
                }
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        showResponse = false; selected = nil
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.dsOnBackground.opacity(0.3))
                        .frame(width: 26, height: 26)
                        .background(Color.black.opacity(0.05), in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)

            // PRIMARY — practical recommendation
            if let headline = rec.headline {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: rec.icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(mood.accentColor)
                        .frame(width: 38, height: 38)
                        .background(mood.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))

                    VStack(alignment: .leading, spacing: 5) {
                        Text(headline)
                            .font(.system(size: 18, weight: .bold, design: .serif))
                            .foregroundStyle(Color.dsOnBackground)
                        if let body = rec.body {
                            Text(body)
                                .font(.system(size: 13))
                                .foregroundStyle(Color.dsOnBackground.opacity(0.5))
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }

            Divider()
                .background(Color.dsOnBackground.opacity(0.06))
                .padding(.horizontal, 16)

            // SECONDARY — optional companion app
            VStack(spacing: 6) {
                if let scheme, let name, let url = URL(string: scheme) {
                    Button {
                        UIApplication.shared.open(url)
                        onScheduleReturn?(mood.rawValue, name)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.up.right.square")
                                .font(.system(size: 12))
                                .foregroundStyle(mood.accentColor)
                            Text("Open \(name)")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(mood.accentColor)
                            Spacer()
                            Text("recommended app")
                                .font(.system(size: 10))
                                .foregroundStyle(Color.dsOnBackground.opacity(0.25))
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 42)
                        .background(mood.accentColor.opacity(0.07), in: RoundedRectangle(cornerRadius: 11))
                        .overlay(RoundedRectangle(cornerRadius: 11)
                            .strokeBorder(mood.accentColor.opacity(0.18), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                // I'll get to it anyway
                if let openCal = onOpenCalendar {
                    Button {
                        withAnimation { showResponse = false; selected = nil }
                        openCal()
                    } label: {
                        HStack(spacing: 6) {
                            Text("I'll get to it anyway")
                                .font(.system(size: 13))
                            Image(systemName: "arrow.right")
                                .font(.system(size: 11))
                        }
                        .foregroundStyle(Color.dsOnBackground.opacity(0.3))
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 14)
        }
        .background(.ultraThinMaterial)
        .background(Color.white.opacity(0.75))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20)
            .strokeBorder(mood.accentColor.opacity(0.2), lineWidth: 1))
        .shadow(color: mood.accentColor.opacity(0.08), radius: 16, y: 6)
        .padding(.horizontal, 16)
    }

    // MARK: — Ready card (okay / motivated / great / bored / stressed)

    private func readyCard(mood: MoodState) -> some View {
        let rec = mood.recommendation
        let lines = rec.readyMessage?.components(separatedBy: "\n") ?? []
        let headline = lines.first ?? ""
        let sub      = lines.count > 1 ? lines[1] : ""
        let tasks    = suggestedTasks(for: mood)

        return VStack(spacing: 0) {
            // Header row
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: rec.icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(mood.accentColor)
                    .frame(width: 36, height: 36)
                    .background(mood.accentColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 3) {
                    Text(headline)
                        .font(.system(size: 17, weight: .bold, design: .serif))
                        .foregroundStyle(Color.dsOnBackground)
                    if !sub.isEmpty {
                        Text(sub)
                            .font(.system(size: 13))
                            .foregroundStyle(Color.dsOnBackground.opacity(0.45))
                    }
                }

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.3)) {
                        showResponse = false; selected = nil
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.dsOnBackground.opacity(0.25))
                        .frame(width: 26, height: 26)
                        .background(Color.black.opacity(0.05), in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, tasks.isEmpty ? 0 : 12)

            // Suggested tasks (mood-filtered)
            if !tasks.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    Text(taskSectionLabel(for: mood))
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(mood.accentColor.opacity(0.7))
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)

                    VStack(spacing: 6) {
                        ForEach(tasks) { task in
                            HStack(spacing: 10) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color(hex: task.color))
                                    .frame(width: 3, height: 32)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(task.title)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(Color.dsOnBackground)
                                        .lineLimit(1)
                                    HStack(spacing: 6) {
                                        Text(task.timeDisplay)
                                            .font(.system(size: 10))
                                            .foregroundStyle(Color.dsOnBackground.opacity(0.35))
                                        if !task.checklist.isEmpty {
                                            Text("· \(task.checklist.count) items")
                                                .font(.system(size: 10))
                                                .foregroundStyle(Color.dsOnBackground.opacity(0.25))
                                        }
                                        if let dur = task.durationMinutes {
                                            Text("· \(dur)m")
                                                .font(.system(size: 10))
                                                .foregroundStyle(Color.dsOnBackground.opacity(0.25))
                                        }
                                    }
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color(hex: task.color).opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }
            }

            // Open Calendar button
            if let openCal = onOpenCalendar {
                Button {
                    withAnimation { showResponse = false; selected = nil }
                    openCal()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "calendar")
                            .font(.system(size: 14, weight: .semibold))
                        Text(tasks.isEmpty ? "View today's plan" : "Start with these →")
                            .font(.system(size: 15, weight: .bold))
                        Spacer()
                        Image(systemName: "arrow.right")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 16)
                    .frame(height: 50)
                    .background(
                        LinearGradient(
                            colors: [Color.dsPrimary, Color(hex: "E07000")],
                            startPoint: .leading, endPoint: .trailing
                        ),
                        in: RoundedRectangle(cornerRadius: 14)
                    )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
        }
        .background(.ultraThinMaterial)
        .background(Color.white.opacity(0.75))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20)
            .strokeBorder(mood.accentColor.opacity(0.25), lineWidth: 1))
        .shadow(color: mood.accentColor.opacity(0.1), radius: 16, y: 6)
        .padding(.horizontal, 16)
    }

    private func taskSectionLabel(for mood: MoodState) -> String {
        switch mood {
        case .great, .motivated: return "YOUR HARDEST TASKS TODAY"
        case .bored:             return "START WITH SOMETHING EASY"
        case .stressed:          return "LOW EFFORT, QUICK WINS"
        default:                 return "TODAY'S TASKS"
        }
    }
}
