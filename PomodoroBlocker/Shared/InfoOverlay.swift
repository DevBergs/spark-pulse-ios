import SwiftUI

// MARK: — Data

struct InfoItem: Identifiable {
    let id = UUID()
    let icon: String
    let color: Color
    let title: String
    let detail: String
    var example: String? = nil
}

struct InfoConfig {
    let title: String
    let items: [InfoItem]
}

// MARK: — Centrālais palīdzības saturs

struct HelpContent {

    // Tab 0 — Dashboard
    static let dashboard = InfoConfig(title: "Dashboard", items: [
        InfoItem(icon: "brain.fill",            color: Color(hex: "7C3AED"),
                 title: "Brain State",
                 detail: "Tap the state that best matches how your brain feels right now — honest, not aspirational. It updates your suggestions immediately.",
                 example: "It's 10am. You sit at the desk but keep opening Instagram → that's 🌀 Scattered\nYou slept badly and can't even start → that's 🌫 Flat\nYou've been in flow for 30 min → that's ⚡ Locked In"),
        InfoItem(icon: "arrow.triangle.2.circlepath", color: Color(hex: "C2410C"),
                 title: "Micro-states",
                 detail: "After picking a state, choose the specific feeling (e.g. 'Too many thoughts'). You'll get a targeted step-by-step protocol.",
                 example: "🌀 Scattered → choose 'Too many thoughts' → app gives: Brain dump for 5 min, write everything out, then pick ONE thing\n🔥 Overloaded → choose 'Anxious' → app gives: 5-4-3-2-1 grounding exercise first"),
        InfoItem(icon: "wand.and.stars",        color: Color(hex: "059669"),
                 title: "Recovery Guide",
                 detail: "Tap any suggestion card to open a full recovery guide — prescriptive steps, helpful apps, and a quick focus sprint button.",
                 example: "Tap 'Scattered' → Recovery Guide opens with:\n1. Close all tabs\n2. Write 3 things on your mind\n3. Pick the smallest one\n→ Then: Start 10-min focus sprint"),
        InfoItem(icon: "sun.max.fill",          color: Color(hex: "D97706"),
                 title: "Daily Check-In",
                 detail: "3 short check-ins per day (morning, midday, evening). After 7 days, the app starts showing personal patterns — peak focus hours, what helps you.",
                 example: "Morning: slept 6h, energy 3/5, mood OK\nEvening: completed 4 tasks, drank 8 glasses\nAfter 7 days → 'Your best days follow 7h+ sleep and morning movement'"),
    ])

    // Tab 1 — Activations
    static let activations = InfoConfig(title: "Activations", items: [
        InfoItem(icon: "wand.and.stars",        color: Color(hex: "7C3AED"),
                 title: "Today Signals",
                 detail: "Routines matched to your current brain state and energy level. These are options — not obligations. The app suggests, you decide.",
                 example: "🌀 Scattered → app shows: Brain dump 5 min, Pattern interrupt walk, Spotify focus playlist\n⚡ Locked In → app shows: Deep focus 25 min, Write report, Clear inbox"),
        InfoItem(icon: "play.circle.fill",      color: Color(hex: "059669"),
                 title: "Activate",
                 detail: "Tap ▶ to start a live timer for any routine. The widget updates instantly and a notification fires if you work longer than the session.",
                 example: "Tap ▶ on 'Morning reset' → timer starts 10:00 → home screen widget shows live countdown → at 10 min a notification fires: 'Morning reset done ✓'"),
        InfoItem(icon: "pause.circle.fill",     color: Color(hex: "2563EB"),
                 title: "Pause & Resume",
                 detail: "Mid-session tap ⏸ to pause. The timer freezes and remembers your exact elapsed time. Resume with ▶ and it continues from where you left off.",
                 example: "7 min into 'Deep focus' → phone call → tap ⏸ → timer freezes at 7:00 → 15 min later → tap ▶ → continues from 7:00, not from zero"),
        InfoItem(icon: "checklist",             color: Color(hex: "C2410C"),
                 title: "Breakdown tasks",
                 detail: "Add sub-steps inside any activation. Break a big task into 3–5 tiny steps — starting feels smaller when you can see the first move.",
                 example: "'Write report' → sub-steps:\n1. Open doc and write title\n2. Write intro paragraph\n3. Add 3 key points\n4. Review and fix typos\nTick each as you go →"),
        InfoItem(icon: "calendar",              color: Color(hex: "0E7490"),
                 title: "Calendar view",
                 detail: "Switch the toggle at the top to see scheduled tasks and reminders in a time-based calendar layout.",
                 example: "Toggle ON → 09:00 Team meeting, 11:00 Deep focus block, 13:00 Lunch break, 15:00 Review PR — all in one timeline view"),
    ])

    // Tab 1 — Today Signals section
    static let todaySignals = InfoConfig(title: "Today Signals", items: [
        InfoItem(icon: "brain.fill",            color: Color(hex: "7C3AED"),
                 title: "State matching",
                 detail: "Routines tagged for your current brain state appear here first. Set your state on Dashboard to see the best matches."),
        InfoItem(icon: "bolt.fill",             color: Color(hex: "D97706"),
                 title: "Energy filter",
                 detail: "When your morning energy is low (≤ 2), high-energy routines are hidden automatically — only gentle options are shown."),
        InfoItem(icon: "play.circle.fill",      color: Color(hex: "059669"),
                 title: "Quick activate",
                 detail: "Tap ▶ on a signal card to start it immediately with a live timer. The card shows your pause/resume controls while it's running."),
        InfoItem(icon: "checkmark.circle.fill", color: Color(hex: "0E7490"),
                 title: "Done state",
                 detail: "Completed routines stay in the list with a ✓ mark. You can still activate them again — no limit on how many times you can run a routine."),
    ])

    // Tab 1 — Activation Library section
    static let activationLibrary = InfoConfig(title: "Activation Library", items: [
        InfoItem(icon: "square.stack.fill",     color: Color(hex: "7C3AED"),
                 title: "Your routines",
                 detail: "All routines you've created live here. Filter by category using the chips above to find what you need fast."),
        InfoItem(icon: "brain.head.profile",    color: Color(hex: "C2410C"),
                 title: "Brain state tag",
                 detail: "Each routine can be tagged with a brain state. Tagged routines appear in Today Signals when you match that state on Dashboard."),
        InfoItem(icon: "bolt.fill",             color: Color(hex: "D97706"),
                 title: "Energy level",
                 detail: "Low / Medium / High energy tags let the app filter suggestions. Low-energy mornings won't show High-energy routines."),
        InfoItem(icon: "plus.circle.fill",      color: Color(hex: "059669"),
                 title: "Add routine",
                 detail: "Tap + in the top right to create a new routine. Days are optional — leave them empty for an on-demand activation you run whenever you want."),
    ])

    // Tab 2 — Spark
    static let spark = InfoConfig(title: "Spark", items: [
        InfoItem(icon: "timer",                 color: Color(hex: "7C3AED"),
                 title: "Focus Session",
                 detail: "A timed deep work block (default 25 min). Tap the bolt to start. After each session a break begins automatically.",
                 example: "Tap ⚡ → 25:00 starts → you write, code, or plan → timer ends → notification → 5 min break begins → repeat\nWidget shows live countdown on your home screen"),
        InfoItem(icon: "drop.fill",             color: Color(hex: "2563EB"),
                 title: "Hydration Tracker",
                 detail: "Two phases: 6 glasses (900ml) before 1PM, then 6 more. Each glass = 150ml / ~5 oz. Tap the wave area to log a glass.",
                 example: "8am: 0 glasses — wave empty\n11am: 4 glasses — wave at 67%, status: On track\n1pm: 6 glasses — Phase 1 done ✓ Phase 2 starts\n6pm: 12 glasses — Done! 🎉"),
        InfoItem(icon: "checkmark.circle.fill", color: Color(hex: "059669"),
                 title: "Daily Check-In",
                 detail: "Log mood, energy, sleep, food, and activities in 3 short check-ins — morning, midday, evening. Takes under a minute each.",
                 example: "Morning (30 sec): slept 7h, energy 4/5, ate breakfast ✓\nMidday (30 sec): mood dropped, skipped lunch\nEvening (30 sec): completed 3 tasks, walked 20 min"),
        InfoItem(icon: "chart.bar.fill",        color: Color(hex: "D97706"),
                 title: "Your patterns",
                 detail: "After 7+ days of check-ins, Profile shows personal insights — peak focus hours, what foods correlate with good days, and more.",
                 example: "After 2 weeks → Profile shows:\n'Your best focus days: Mon, Wed — after 7h+ sleep'\n'High energy correlates with morning movement'\n'Worst days: low water + processed food'"),
    ])

    // Tab 2 — Hydration section
    static let hydration = InfoConfig(title: "Hydration Tracker", items: [
        InfoItem(icon: "drop.fill",             color: Color(hex: "2563EB"),
                 title: "Two phases",
                 detail: "Phase 1: 6 glasses (900ml) before 1PM. Phase 2: 6 more glasses through the afternoon and evening. Total goal: 1.8L per day."),
        InfoItem(icon: "gauge.medium",          color: Color(hex: "0E7490"),
                 title: "Pace indicator",
                 detail: "Shows if you're ahead, on track, or behind for Phase 1 based on current time. The pace resets at 1PM when Phase 2 begins."),
        InfoItem(icon: "plus.circle.fill",      color: Color(hex: "059669"),
                 title: "Log a glass",
                 detail: "Tap + to add one glass (150ml / ~5 oz). The wave animation fills as you approach your daily goal."),
        InfoItem(icon: "leaf.fill",             color: Color(hex: "059669"),
                 title: "Electrolytes tip",
                 detail: "After 4+ glasses, the tracker reminds you to add a pinch of salt. Water + electrolytes hydrates cells better than water alone."),
    ])

    // Tab 3 — Idea Box
    static let ideaBox = InfoConfig(title: "Idea Box", items: [
        InfoItem(icon: "mic.fill",              color: Color(hex: "7C3AED"),
                 title: "Voice capture",
                 detail: "Tap the mic to record a voice memo. It's saved immediately — no need to clean it up now. Revisit later when your brain is ready.",
                 example: "Mid-meeting a thought pops up: 'rewrite the onboarding'\nDon't lose it — tap mic, say it in 5 sec, done\nIdea is saved. Your focus stays in the meeting"),
        InfoItem(icon: "plus.circle.fill",      color: Color(hex: "059669"),
                 title: "Text ideas",
                 detail: "Tap + to type any idea, no matter how half-formed. The goal is to get it out of your head and into the box — judge it later.",
                 example: "'Fix the login bug maybe?' → saved\n'Call mom re: weekend' → saved\n'learn rust??' → saved\nNo formatting needed. Just dump it in"),
        InfoItem(icon: "link",                  color: Color(hex: "C2410C"),
                 title: "Link to Activation",
                 detail: "Long-press any idea → 'Add to Activation' → pick a routine. The idea text becomes a checklist item inside that routine.",
                 example: "Idea: 'Research competitor pricing'\nLong-press → Add to 'Deep work session'\nNext time you activate it → 'Research competitor pricing' appears as step 1"),
        InfoItem(icon: "lightbulb.fill",        color: Color(hex: "D97706"),
                 title: "No judgment",
                 detail: "All ideas stay completely private. Nothing is ranked or judged. Capture everything — even bad ideas make room for good ones.",
                 example: "The Idea Box is not a task list.\nNothing has a due date. Nothing can be 'late'.\nIt's a brain extension — thoughts you can't carry but don't want to lose"),
    ])

    // New Activation sheet
    static let newActivation = InfoConfig(title: "Creating an Activation", items: [
        InfoItem(icon: "text.alignleft",        color: Color(hex: "7C3AED"),
                 title: "Name it as an action",
                 detail: "Use action form: 'Do 10 pushups', 'Write for 20 min', 'Take a walk'. A clear action name makes it easier to start."),
        InfoItem(icon: "calendar.badge.clock",  color: Color(hex: "2563EB"),
                 title: "Days are optional",
                 detail: "Leave all days unselected for an on-demand activation you run whenever it fits. Select days to add a gentle rhythm — not an obligation."),
        InfoItem(icon: "brain.head.profile",    color: Color(hex: "C2410C"),
                 title: "Brain state tag",
                 detail: "Tag the brain state where this activation helps most. Dashboard will surface it automatically when you report that state."),
        InfoItem(icon: "bolt.fill",             color: Color(hex: "D97706"),
                 title: "Energy level",
                 detail: "Mark Low, Medium, or High. Low-energy mornings hide High-energy activations from Today Signals automatically."),
        InfoItem(icon: "checklist",             color: Color(hex: "059669"),
                 title: "Breakdown",
                 detail: "Add 2–5 sub-steps for complex tasks. Smaller first steps reduce activation resistance — the hardest part is just starting."),
    ])

    // Recovery Guide sheet
    static let recovery = InfoConfig(title: "Recovery Guide", items: [
        InfoItem(icon: "list.number",           color: Color(hex: "059669"),
                 title: "What to do",
                 detail: "Prescriptive steps tailored to your exact brain state. Not generic advice — specific actions that interrupt the current pattern."),
        InfoItem(icon: "iphone",                color: Color(hex: "2563EB"),
                 title: "Apps that help",
                 detail: "Curated apps that work for this state. Tap Open to launch directly. If not installed, it opens the App Store page."),
        InfoItem(icon: "star.fill",             color: Color(hex: "D97706"),
                 title: "Your Apps",
                 detail: "Personalise with your own go-to apps. Tap Edit → toggle which apps appear in your list for each brain state."),
        InfoItem(icon: "bolt.circle.fill",      color: Color(hex: "7C3AED"),
                 title: "Start a sprint",
                 detail: "Tap the sprint button at the bottom to start a 10-minute focus session directly from this guide — no extra navigation needed."),
    ])

    // Settings sheet
    static let settings = InfoConfig(title: "Settings", items: [
        InfoItem(icon: "brain.head.profile",    color: Color.dsPrimary,
                 title: "Work duration",
                 detail: "How long a Spark focus session lasts. Default: 25 min. Adjust to match your natural attention span."),
        InfoItem(icon: "cup.and.saucer.fill",   color: Color.dsSecondary,
                 title: "Short break",
                 detail: "Rest time between sessions. Default: 5 min. Use it to move, hydrate, and reset."),
        InfoItem(icon: "moon.fill",             color: Color(hex: "C0C1FF"),
                 title: "Long break",
                 detail: "After 4 sessions a longer rest begins automatically. Default: 15 min."),
        InfoItem(icon: "play.fill",             color: Color.dsPrimary,
                 title: "Auto-start breaks",
                 detail: "Break starts automatically without manual confirmation — one less decision to make."),
        InfoItem(icon: "speaker.wave.2.fill",   color: Color.dsSecondary,
                 title: "Sound alerts",
                 detail: "Sound notification when a session or break ends. Useful when you're in flow and not watching the screen."),
    ])

    // Returns tab-specific help
    static func forTab(_ tab: Int) -> InfoConfig {
        switch tab {
        case 0:  return dashboard
        case 1:  return activations
        case 2:  return spark
        case 3:  return ideaBox
        default: return dashboard
        }
    }
}

// MARK: — ℹ Button

struct InfoButton: View {
    let action: () -> Void
    var onLiquid: Bool = false

    var body: some View {
        Button { withAnimation(.spring(response: 0.35)) { action() } } label: {
            Image(systemName: "info.circle")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(onLiquid ? Color.white.opacity(0.6) : Color.dsOnSurfaceVariant.opacity(0.45))
                .frame(width: 36, height: 36)
                .background(onLiquid ? Color.white.opacity(0.15) : Color.dsSurfaceLow)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(
                    onLiquid ? Color.white.opacity(0.2) : Color.dsOutlineVariant.opacity(0.2),
                    lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: — Expandable row

private struct InfoItemRow: View {
    let item: InfoItem
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                guard item.example != nil else { return }
                withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) { expanded.toggle() }
            } label: {
                HStack(alignment: .top, spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(item.color.opacity(expanded ? 0.18 : 0.12))
                            .frame(width: 40, height: 40)
                        Image(systemName: item.icon)
                            .font(.system(size: 15))
                            .foregroundStyle(item.color)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(item.title)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Color.dsOnBackground)
                            if item.example != nil {
                                Text("PIEMĒRS")
                                    .font(.system(size: 8, weight: .bold))
                                    .tracking(0.8)
                                    .foregroundStyle(item.color.opacity(0.7))
                                    .padding(.horizontal, 5).padding(.vertical, 2)
                                    .background(item.color.opacity(0.1), in: Capsule())
                            }
                            Spacer()
                            if item.example != nil {
                                Image(systemName: expanded ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                            }
                        }
                        Text(item.detail)
                            .font(.caption)
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                            .fixedSize(horizontal: false, vertical: true)
                            .multilineTextAlignment(.leading)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if expanded, let ex = item.example {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Piemērs", systemImage: "lightbulb.fill")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.5)
                        .foregroundStyle(item.color.opacity(0.7))
                    Text(ex)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.dsOnBackground.opacity(0.75))
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(item.color.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 20)
                .padding(.bottom, 14)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

// MARK: — Overlay

struct InfoOverlayView: View {
    let config: InfoConfig
    let onDismiss: () -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture { withAnimation(.spring(response: 0.35)) { onDismiss() } }

            VStack(alignment: .leading, spacing: 0) {
                // Drag handle
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.dsOutlineVariant.opacity(0.5))
                    .frame(width: 36, height: 3)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 14)
                    .padding(.bottom, 22)

                Text(config.title)
                    .font(.system(size: 22, weight: .bold, design: .serif))
                    .foregroundStyle(Color.dsOnBackground)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 18)

                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(config.items.enumerated()), id: \.element.id) { idx, item in
                            if idx > 0 {
                                Divider()
                                    .background(Color.dsOutlineVariant.opacity(0.15))
                                    .padding(.leading, 72)
                            }
                            InfoItemRow(item: item)
                        }
                    }
                    .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Color.dsOutlineVariant.opacity(0.12), lineWidth: 1))
                    .padding(.horizontal, 16)
                }

                // Got it button
                Button {
                    withAnimation(.spring(response: 0.35)) { onDismiss() }
                } label: {
                    Text("Got it")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.dsPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.dsPrimary.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 40)
            }
            .background(Color.dsBackground)
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .shadow(color: .black.opacity(0.3), radius: 40, y: -10)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
        .ignoresSafeArea()
    }
}
