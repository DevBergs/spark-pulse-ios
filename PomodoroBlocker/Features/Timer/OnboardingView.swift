import SwiftUI
import SwiftData

struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var page = 0

    var body: some View {
        ZStack {
            Color.dsBackground.ignoresSafeArea()

            TabView(selection: $page) {
                OBPage0(onNext: { page = 1 })
                    .tag(0)
                OBPage1(onNext: { page = 2 })
                    .tag(1)
                OBPage2(onNext: { page = 3 })
                    .tag(2)
                OBPage3(onComplete: {
                    hasCompletedOnboarding = true
                })
                .tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut, value: page)

            // Page dots
            VStack {
                Spacer()
                pageDots
                    .padding(.bottom, 140)
            }
        }
        .preferredColorScheme(.dark)
    }

    private var pageDots: some View {
        HStack(spacing: 8) {
            ForEach(0..<4, id: \.self) { i in
                Capsule()
                    .fill(i == page ? Color.dsPrimary : Color.dsSurfaceHighest)
                    .frame(width: i == page ? 20 : 6, height: 6)
                    .animation(.spring(response: 0.3), value: page)
            }
        }
    }
}

// MARK: — Page 0: Welcome

private struct OBPage0: View {
    let onNext: () -> Void
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.dsPrimary.opacity(0.08))
                    .frame(width: 240, height: 240)
                    .blur(radius: 50)

                Image(systemName: "timer")
                    .font(.system(size: 72, weight: .thin))
                    .foregroundStyle(
                        LinearGradient(colors: [Color.dsPrimary, Color.dsSecondary],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
            }
            .scaleEffect(appeared ? 1 : 0.8)
            .opacity(appeared ? 1 : 0)
            .padding(.bottom, 48)

            VStack(spacing: 12) {
                Text("Spark Pulse")
                    .font(.system(size: 42, weight: .bold, design: .serif))
                    .foregroundStyle(Color.dsOnBackground)
                    .multilineTextAlignment(.center)

                Text("Your daily spark.\nFocus, move, stay on track.")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
            .padding(.horizontal, 32)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 20)

            Spacer()

            OBPrimaryButton(title: "Get Started  →") { onNext() }
                .padding(.horizontal, 24)
                .padding(.bottom, 48)
                .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) { appeared = true }
        }
    }
}

// MARK: — Page 1: Enter the Zone

private struct OBPage1: View {
    let onNext: () -> Void
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Visual
            ZStack {
                Circle()
                    .fill(Color.dsPrimary.opacity(0.08))
                    .frame(width: 220, height: 220)
                    .blur(radius: 40)

                Circle()
                    .stroke(Color.dsPrimary.opacity(0.2), lineWidth: 1.5)
                    .frame(width: 160, height: 160)

                Circle()
                    .trim(from: 0, to: 0.72)
                    .stroke(
                        LinearGradient(colors: [Color.dsPrimary, Color.dsSecondary], startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round)
                    )
                    .frame(width: 160, height: 160)
                    .rotationEffect(.degrees(-90))

                Image(systemName: "bolt.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(Color.dsPrimary)
            }
            .scaleEffect(appeared ? 1 : 0.8)
            .opacity(appeared ? 1 : 0)
            .padding(.bottom, 48)

            // Copy
            VStack(spacing: 16) {
                VStack(spacing: 8) {
                    Text("Enter the Zone")
                        .font(.system(size: 38, weight: .bold, design: .serif))
                        .foregroundStyle(Color.dsOnBackground)
                        .multilineTextAlignment(.center)

                    Text("A focus timer built for ADHD minds.\nBlock distractions. Build deep focus.")
                        .font(.body)
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                }
            }
            .padding(.horizontal, 32)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 20)

            Spacer()

            OBPrimaryButton(title: "Get Started") { onNext() }
                .padding(.horizontal, 24)
                .padding(.bottom, 48)
                .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) { appeared = true }
        }
    }
}

// MARK: — Page 2: Block Out the Noise

private struct OBPage2: View {
    let onNext: () -> Void
    @State private var appeared = false

    private let steps: [(icon: String, color: Color, title: String, detail: String)] = [
        ("timer",              Color.dsPrimary,              "Set your timer",        "25 min focus, 5 min break — or tune it to your rhythm"),
        ("hand.raised.fill",   Color.dsSecondary,            "Choose apps to block",  "Instagram, TikTok, YouTube — anything that pulls you away"),
        ("lock.fill",          Color(hex: "C0C1FF"),         "Work, undistracted",    "Apps stay locked until your session ends"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(alignment: .leading, spacing: 8) {
                Text("How it works")
                    .font(.system(size: 36, weight: .bold, design: .serif))
                    .foregroundStyle(Color.dsOnBackground)
                Text("Three steps.")
                    .font(.system(size: 22, weight: .medium, design: .serif))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
            .opacity(appeared ? 1 : 0)

            VStack(spacing: 16) {
                ForEach(Array(steps.enumerated()), id: \.offset) { idx, step in
                    HStack(alignment: .top, spacing: 16) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(step.color.opacity(0.12))
                                .frame(width: 44, height: 44)
                            Image(systemName: step.icon)
                                .font(.system(size: 16))
                                .foregroundStyle(step.color)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(step.title)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Color.dsOnBackground)
                            Text(step.detail)
                                .font(.subheadline)
                                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(14)
                    .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(Color.dsOutlineVariant.opacity(0.15), lineWidth: 1)
                    )
                    .opacity(appeared ? 1 : 0)
                    .offset(x: appeared ? 0 : 30)
                    .animation(.easeOut(duration: 0.4).delay(Double(idx) * 0.1), value: appeared)
                }
            }
            .padding(.horizontal, 24)

            Spacer()

            OBPrimaryButton(title: "Continue") { onNext() }
                .padding(.horizontal, 24)
                .padding(.bottom, 48)
                .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) { appeared = true }
        }
    }
}

// MARK: — Page 3: Create Your First Profile

private struct OBPage3: View {
    let onComplete: () -> Void
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.dsSecondary.opacity(0.08))
                    .frame(width: 200, height: 200)
                    .blur(radius: 40)

                Image(systemName: "shield.fill")
                    .font(.system(size: 60, weight: .light))
                    .foregroundStyle(
                        LinearGradient(colors: [Color.dsSecondary, Color.dsPrimary], startPoint: .top, endPoint: .bottom)
                    )
            }
            .scaleEffect(appeared ? 1 : 0.8)
            .opacity(appeared ? 1 : 0)
            .padding(.bottom, 40)

            VStack(spacing: 16) {
                Text("You're ready.")
                    .font(.system(size: 38, weight: .bold, design: .serif))
                    .foregroundStyle(Color.dsOnBackground)
                    .multilineTextAlignment(.center)

                Text("Create your first block profile after launch.\nYour phone won't interrupt you anymore.")
                    .font(.body)
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
            .padding(.horizontal, 32)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 20)

            Spacer()

            VStack(spacing: 14) {
                OBPrimaryButton(title: "Start Spark Pulse") {
                    onComplete()
                }

                Button("Set up later") { onComplete() }
                    .font(.subheadline)
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 48)
            .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) { appeared = true }
        }
    }
}

// MARK: — Shared button

private struct OBPrimaryButton: View {
    let title: String
    var disabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 17, weight: .bold))
                .tracking(0.3)
                .foregroundStyle(Color.dsOnPrimary.opacity(disabled ? 0.4 : 1))
                .frame(maxWidth: .infinity)
                .frame(height: 60)
                .background(
                    LinearGradient(
                        colors: disabled
                            ? [Color.dsPrimary.opacity(0.3), Color.dsSecondary.opacity(0.3)]
                            : [Color.dsPrimary, Color.dsSecondary],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .shadow(color: Color.dsPrimary.opacity(disabled ? 0 : 0.25), radius: 16, y: 6)
        }
        .disabled(disabled)
    }
}

#Preview {
    OnboardingView()
}
