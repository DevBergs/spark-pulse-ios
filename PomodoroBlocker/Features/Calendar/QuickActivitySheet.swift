import SwiftUI
import SwiftData

// MARK: — QuickActivitySheet
// Manage and activate reusable quick-start work buttons.
// Tap to start → live timer. Tap to stop → saves as completed Event.

struct QuickActivitySheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss
    @Query(sort: \QuickActivity.createdAt) private var activities: [QuickActivity]

    @State private var showCreate  = false
    @State private var ticker      = Date()  // forces UI refresh every second
    @State private var clock:      Timer? = nil

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 14) {
                Image(systemName: "bolt.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.dsPrimary)
                    .frame(width: 48, height: 48)
                    .background(Color.dsPrimary.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Quick Activities")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Color.dsOnBackground)
                    Text("Tap to start tracking time")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                }
                Spacer()
                Button { showCreate = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.dsOnPrimary)
                        .frame(width: 32, height: 32)
                        .background(Color.dsPrimary, in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 16)

            Divider().opacity(0.08).padding(.horizontal, 20)

            if activities.isEmpty {
                VStack(spacing: 12) {
                    Spacer()
                    Image(systemName: "bolt.slash")
                        .font(.system(size: 36))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.15))
                    Text("No quick activities yet")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                    Button { showCreate = true } label: {
                        Text("Create your first one")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.dsPrimary)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        ForEach(activities) { act in
                            activityCard(act)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 40)
                }
            }
        }
        .background(Color.dsBackground.ignoresSafeArea())
        .onAppear {
            clock = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in ticker = Date() }
        }
        .onDisappear { clock?.invalidate(); clock = nil }
        .sheet(isPresented: $showCreate) {
            CreateQuickActivitySheet()
                .presentationBackground(Color.dsBackground)
                .presentationDragIndicator(.visible)
                .presentationDetents([.height(380)])
        }
    }

    // MARK: — Activity card

    private func activityCard(_ act: QuickActivity) -> some View {
        let active = act.isActive
        let color  = Color(hex: act.color)

        return HStack(spacing: 14) {
            // Icon
            Image(systemName: act.icon)
                .font(.system(size: 18))
                .foregroundStyle(active ? Color.dsOnPrimary : color)
                .frame(width: 48, height: 48)
                .background(active ? color : color.opacity(0.1),
                             in: RoundedRectangle(cornerRadius: 14))

            VStack(alignment: .leading, spacing: 3) {
                Text(act.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.dsOnBackground)
                if active {
                    // Live timer
                    Text(act.formattedElapsed())
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(color)
                        .id(ticker) // forces redraw each second
                } else {
                    Text("Tap to start")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                }
            }

            Spacer()

            // Main action button
            Button {
                withAnimation(.spring(response: 0.3)) {
                    if active { stopActivity(act) }
                    else       { startActivity(act) }
                }
            } label: {
                Image(systemName: active ? "stop.fill" : "play.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(active ? Color.dsOnPrimary : Color.dsOnPrimary)
                    .frame(width: 44, height: 44)
                    .background(active ? Color.red : color, in: RoundedRectangle(cornerRadius: 12))
                    .shadow(color: (active ? Color.red : color).opacity(0.3), radius: 6, y: 2)
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.impact, trigger: active)
        }
        .padding(14)
        .background(
            active ? color.opacity(0.07) : Color.dsSurfaceLow,
            in: RoundedRectangle(cornerRadius: 18)
        )
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(active ? color.opacity(0.35) : Color.dsOutlineVariant.opacity(0.1),
                          lineWidth: active ? 1.5 : 1))
        .contextMenu {
            Button(role: .destructive) { context.delete(act) } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    // MARK: — Logic

    private func startActivity(_ act: QuickActivity) {
        activities.filter(\.isActive).forEach { $0.isActive = false; $0.activeStartDate = nil }
        act.isActive        = true
        act.activeStartDate = Date()
        QuickActivitySync.save(title: act.title, icon: act.icon,
                               color: act.color, start: act.activeStartDate!)
    }

    private func stopActivity(_ act: QuickActivity) {
        guard let start = act.activeStartDate else { return }
        act.isActive        = false
        act.activeStartDate = nil
        QuickActivitySync.clear()
        let e = Event(title: act.title, startTime: start, endTime: Date(),
                      type: .task, notifyMins: 0, colorIndex: act.colorIndex)
        e.isDone   = true
        e.doneDate = Date()
        context.insert(e)
    }
}

// MARK: — Create Quick Activity Sheet

struct CreateQuickActivitySheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss

    @State private var title      = ""
    @State private var selectedIcon  = "bolt.fill"
    @State private var colorIndex = 0
    @FocusState private var focused: Bool

    private let icons = [
        "bolt.fill", "laptopcomputer", "paintbrush.fill", "book.fill",
        "phone.fill", "message.fill", "pencil", "hammer.fill",
        "figure.run", "music.note", "camera.fill", "doc.fill",
        "chart.bar.fill", "gear", "star.fill", "heart.fill"
    ]

    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(Color.dsOutlineVariant.opacity(0.3))
                .frame(width: 36, height: 4)
                .padding(.top, 14).padding(.bottom, 20)

            Text("New Quick Activity")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Color.dsOnBackground)
                .padding(.bottom, 20)

            VStack(spacing: 14) {
                // Title
                HStack(spacing: 10) {
                    Image(systemName: selectedIcon)
                        .font(.system(size: 16))
                        .foregroundStyle(Color(hex: Event.palette[colorIndex]))
                        .frame(width: 36, height: 36)
                        .background(Color(hex: Event.palette[colorIndex]).opacity(0.1),
                                    in: RoundedRectangle(cornerRadius: 10))
                    TextField("e.g. Programming, Design, Reading…", text: $title)
                        .font(.system(size: 15))
                        .foregroundStyle(Color.dsOnBackground)
                        .tint(Color.dsPrimary)
                        .focused($focused)
                }
                .padding(14)
                .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(focused ? Color.dsPrimary.opacity(0.4) : Color.dsOutlineVariant.opacity(0.12),
                                  lineWidth: 1.5))

                // Icon picker
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(icons, id: \.self) { icon in
                            Button { selectedIcon = icon } label: {
                                Image(systemName: icon)
                                    .font(.system(size: 16))
                                    .foregroundStyle(selectedIcon == icon ? Color.dsOnPrimary : Color.dsOnSurfaceVariant.opacity(0.5))
                                    .frame(width: 38, height: 38)
                                    .background(selectedIcon == icon ? Color.dsPrimary : Color.dsSurfaceLow,
                                                in: RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Color
                HStack(spacing: 8) {
                    ForEach(Event.palette.indices, id: \.self) { i in
                        Button { colorIndex = i } label: {
                            Circle().fill(Color(hex: Event.palette[i])).frame(width: 28, height: 28)
                                .overlay(Circle().strokeBorder(.white.opacity(0.9),
                                    lineWidth: colorIndex == i ? 2.5 : 0))
                                .scaleEffect(colorIndex == i ? 1.15 : 1)
                                .animation(.spring(response: 0.25), value: colorIndex)
                        }.buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 20)

            Spacer()

            Button {
                let t = title.trimmingCharacters(in: .whitespaces)
                guard !t.isEmpty else { return }
                context.insert(QuickActivity(title: t, icon: selectedIcon, colorIndex: colorIndex))
                dismiss()
            } label: {
                Text(title.trimmingCharacters(in: .whitespaces).isEmpty ? "Enter a name" : "Create Activity")
                    .font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).frame(height: 54)
                    .background(title.trimmingCharacters(in: .whitespaces).isEmpty
                        ? Color.dsOnSurfaceVariant.opacity(0.2) : Color.dsPrimary,
                        in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            .padding(.horizontal, 20).padding(.bottom, 36)
        }
        .onAppear { focused = true }
    }
}
