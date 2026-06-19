import ActivityKit
import SwiftUI
import WidgetKit

// MARK: — Obsidian Flow design tokens (widget kopija)
private extension Color {
    static let wBackground  = Color(red: 0.043, green: 0.075, blue: 0.149)  // #0B1326
    static let wPrimary     = Color(red: 1.000, green: 0.725, blue: 0.373)  // #FFB95F
    static let wSecondary   = Color(red: 0.306, green: 0.871, blue: 0.639)  // #4EDEA3
    static let wSurface     = Color(red: 0.106, green: 0.137, blue: 0.224)  // #1B2339
    static let wOnBg        = Color(red: 0.855, green: 0.886, blue: 0.992)  // #DAE2FD
    static let wSubtle      = Color(red: 0.855, green: 0.886, blue: 0.992).opacity(0.45)
}

// MARK: — Live Activity Widget

struct FocusLockWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusLockAttributes.self) { context in
            // Lock Screen / StandBy ekrāns
            LockScreenView(state: context.state)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded
                DynamicIslandExpandedRegion(.leading) {
                    expandedLeading(state: context.state)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    expandedTrailing(state: context.state)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    expandedBottom(state: context.state)
                }
            } compactLeading: {
                Image(systemName: context.state.sessionType == "work" ? "brain.head.profile" : "cup.and.saucer.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.wPrimary)
            } compactTrailing: {
                Text(context.state.timeString)
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.wPrimary)
                    .monospacedDigit()
            } minimal: {
                Text(context.state.timeString)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.wPrimary)
                    .monospacedDigit()
            }
        }
    }
}

// MARK: — Lock Screen view

struct LockScreenView: View {
    let state: FocusLockAttributes.ContentState

    var body: some View {
        HStack(spacing: 16) {
            // Progress ring
            ZStack {
                Circle()
                    .stroke(Color.wSurface, lineWidth: 5)
                Circle()
                    .trim(from: 0, to: state.progress)
                    .stroke(
                        LinearGradient(
                            colors: [Color.wPrimary, Color(red: 0.706, green: 0.447, blue: 0)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 52, height: 52)

            // Info
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(state.isRunning ? Color.wSecondary : Color.wSubtle)
                        .frame(width: 6, height: 6)
                        .shadow(color: state.isRunning ? Color.wSecondary.opacity(0.8) : .clear, radius: 3)
                    Text(state.isRunning ? "AKTĪVS · \(state.sessionLabel)" : "PAUZĒTS · \(state.sessionLabel)")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(Color.wSubtle)
                }

                Text(state.timeString)
                    .font(.system(size: 32, weight: .bold, design: .serif))
                    .foregroundStyle(Color.wOnBg)
                    .monospacedDigit()
                    .contentTransition(.numericText())

                if let profile = state.profileName {
                    HStack(spacing: 4) {
                        Image(systemName: "shield.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(Color.wSecondary)
                        Text(profile)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color.wSubtle)
                    }
                }
            }

            Spacer()

            // Session dots + controls
            VStack(alignment: .trailing, spacing: 10) {
                // Sesiju punkti
                HStack(spacing: 5) {
                    ForEach(0..<4, id: \.self) { i in
                        Circle()
                            .fill(i < state.sessionCount ? Color.wPrimary : Color.wSurface)
                            .frame(width: 6, height: 6)
                    }
                }

                // Pause / End pogas
                HStack(spacing: 8) {
                    Button(intent: PauseResumeIntent()) {
                        Image(systemName: state.isRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color.wPrimary)
                            .frame(width: 32, height: 32)
                            .background(Color.wSurface)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)

                    Button(intent: EndSessionIntent()) {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.wSubtle)
                            .frame(width: 32, height: 32)
                            .background(Color.wSurface)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Color.wBackground)
    }
}

// MARK: — Dynamic Island expanded regions

private func expandedLeading(state: FocusLockAttributes.ContentState) -> some View {
    VStack(alignment: .leading, spacing: 2) {
        Text(state.sessionLabel)
            .font(.system(size: 9, weight: .bold))
            .tracking(1.5)
            .foregroundStyle(Color.wPrimary)
        Text(state.timeString)
            .font(.system(size: 28, weight: .bold, design: .serif))
            .foregroundStyle(Color.wOnBg)
            .monospacedDigit()
            .contentTransition(.numericText())
    }
    .padding(.leading, 4)
    .padding(.top, 8)
}

private func expandedTrailing(state: FocusLockAttributes.ContentState) -> some View {
    ZStack {
        Circle()
            .stroke(Color.wSurface, lineWidth: 4)
        Circle()
            .trim(from: 0, to: state.progress)
            .stroke(Color.wPrimary, style: StrokeStyle(lineWidth: 4, lineCap: .round))
            .rotationEffect(.degrees(-90))
    }
    .frame(width: 44, height: 44)
    .padding(.trailing, 4)
    .padding(.top, 8)
}

private func expandedBottom(state: FocusLockAttributes.ContentState) -> some View {
    HStack(spacing: 12) {
        if let profile = state.profileName {
            HStack(spacing: 4) {
                Image(systemName: "shield.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(Color.wSecondary)
                Text(profile)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.wSubtle)
            }
        }

        Spacer()

        // Sesiju punkti
        HStack(spacing: 5) {
            ForEach(0..<4, id: \.self) { i in
                Circle()
                    .fill(i < state.sessionCount ? Color.wPrimary : Color.wSurface)
                    .frame(width: 5, height: 5)
            }
        }

        // Pogas
        Button(intent: PauseResumeIntent()) {
            Label(state.isRunning ? "Pause" : "Resume",
                  systemImage: state.isRunning ? "pause.fill" : "play.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.wPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.wSurface)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)

        Button(intent: EndSessionIntent()) {
            Text("Beigt")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.wSubtle)
        }
        .buttonStyle(.plain)
    }
    .padding(.horizontal, 8)
    .padding(.bottom, 8)
}
