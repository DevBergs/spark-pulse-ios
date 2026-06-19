import SwiftUI

// MARK: — Coach Mark Step

private struct CoachStep {
    let title: String
    let body: String
    let arrowDirection: ArrowDirection
    let switchToTab: Int

    enum ArrowDirection { case down, up, none }
}

// MARK: — Overlay

struct CoachMarkOverlay: View {
    @Binding var selectedTab: Int
    @Binding var isVisible: Bool
    @AppStorage("hasSeenGuide") private var hasSeenGuide = false

    @State private var step = 0

    private let steps: [CoachStep] = [
        CoachStep(
            title: "Start a session",
            body: "Tap the Start button below to begin a 25-minute Spark session.",
            arrowDirection: .down,
            switchToTab: 0
        ),
        CoachStep(
            title: "Block distracting apps",
            body: "Switch to the Block tab and tap + to choose which apps to lock while you focus.",
            arrowDirection: .down,
            switchToTab: 1
        ),
        CoachStep(
            title: "Choose apps to lock",
            body: "Tap the + button in the top right corner to create your first block profile.",
            arrowDirection: .up,
            switchToTab: 1
        ),
        CoachStep(
            title: "You're all set!",
            body: "Head back to Timer and tap Start. Your selected apps will be noted during the session.",
            arrowDirection: .none,
            switchToTab: 0
        ),
    ]

    var body: some View {
        let current = steps[step]

        ZStack {
            // Dim background
            Color.black.opacity(0.52)
                .ignoresSafeArea()

            // Layout: tooltip + arrow, positioned based on direction
            switch current.arrowDirection {
            case .down:
                // Tooltip near center-top, arrow pointing down toward bottom UI
                VStack(spacing: 0) {
                    Spacer().frame(height: 100)
                    tooltipCard(step: current)
                    arrowView(direction: .down)
                    Spacer()
                }
                .padding(.horizontal, 32)

            case .up:
                // Tooltip near center-bottom, arrow pointing up toward nav bar
                VStack(spacing: 0) {
                    Spacer()
                    arrowView(direction: .up)
                    tooltipCard(step: current)
                    Spacer().frame(height: 110)
                }
                .padding(.horizontal, 32)

            case .none:
                // Centered
                VStack {
                    Spacer()
                    tooltipCard(step: current)
                    Spacer()
                }
                .padding(.horizontal, 32)
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.97)))
        .onChange(of: step) { _, newStep in
            withAnimation(.easeInOut(duration: 0.25)) {
                selectedTab = steps[newStep].switchToTab
            }
        }
    }

    // MARK: — Tooltip card

    private func tooltipCard(step: CoachStep) -> some View {
        VStack(spacing: 14) {
            Text(step.title)
                .font(.headline)
                .foregroundStyle(Color(uiColor: .label))
                .multilineTextAlignment(.center)

            Text(step.body)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                // Step indicator
                HStack(spacing: 6) {
                    ForEach(0..<steps.count, id: \.self) { i in
                        Circle()
                            .fill(i == self.step ? Color.accent : Color(uiColor: .systemGray4))
                            .frame(width: 6, height: 6)
                            .animation(.easeInOut, value: self.step)
                    }
                }

                Spacer()

                Button(action: advance) {
                    Text(self.step < steps.count - 1 ? "Next" : "Let's go!")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 9)
                        .background(Color.accent)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(22)
        .background(Color(uiColor: .systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.18), radius: 24, y: 8)
    }

    // MARK: — Arrow

    private func arrowView(direction: CoachStep.ArrowDirection) -> some View {
        Image(systemName: direction == .down ? "arrow.down" : "arrow.up")
            .font(.system(size: 24, weight: .bold))
            .foregroundStyle(.white)
            .padding(10)
    }

    // MARK: — Advance

    private func advance() {
        if step < steps.count - 1 {
            withAnimation(.easeInOut(duration: 0.25)) {
                step += 1
            }
        } else {
            hasSeenGuide = true
            withAnimation(.easeOut(duration: 0.2)) {
                isVisible = false
            }
        }
    }
}
