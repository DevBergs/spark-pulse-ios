import SwiftUI

// MARK: — WaterWave

private struct WaterWave: Shape {
    var progress: CGFloat
    var waveOffset: CGFloat

    var animatableData: CGFloat {
        get { waveOffset }
        set { waveOffset = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let waterY = rect.height * (1 - min(max(progress, 0), 1))
        path.move(to: CGPoint(x: 0, y: rect.height))
        path.addLine(to: CGPoint(x: 0, y: waterY))
        for x in stride(from: 0, through: rect.width, by: 1) {
            let sine = sin((x / rect.width) * .pi * 2.5 + waveOffset)
            path.addLine(to: CGPoint(x: x, y: waterY + sine * 5))
        }
        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.closeSubpath()
        return path
    }
}

// MARK: — HydrationView
// Two-phase system: Phase 1 = 900ml before 1PM · Phase 2 = next 900ml

struct HydrationView: View {

    var waterGlasses: Int
    var waterGoal:    Int
    var onAddGlass:   () -> Void

    @State private var waveOffset:      CGFloat = 0
    @State private var splashing:       Bool    = false
    @State private var showCelebration: Bool    = false

    private let glassesPerPhase = 6   // 6 × 150ml = 900ml

    private var phase: Int {
        waterGlasses < glassesPerPhase ? 1 : 2
    }
    private var glassesInPhase: Int {
        phase == 1 ? waterGlasses : min(waterGlasses - glassesPerPhase, glassesPerPhase)
    }
    private var phaseProgress: CGFloat {
        CGFloat(glassesInPhase) / CGFloat(glassesPerPhase)
    }
    private var mlInPhase: Int    { glassesInPhase * 150 }
    private var phaseGoalML: Int  { glassesPerPhase * 150 }
    private var allDone: Bool     { waterGlasses >= waterGoal }

    // Pace — Phase 1 only (8 AM – 1 PM window)
    private var targetProgress: CGFloat {
        guard phase == 1 else { return 1 }
        let cal  = Calendar.current
        let h    = cal.component(.hour,   from: Date())
        let m    = cal.component(.minute, from: Date())
        let mins = (h * 60 + m) - (8 * 60)
        guard mins > 0 else { return 0 }
        return min(1, CGFloat(mins) / CGFloat(5 * 60))
    }

    private var paceState: (label: String, color: Color) {
        if allDone      { return ("Done! 🎉",    Color(hex: "34D399")) }
        if phase == 2   { return ("Phase 2 💧",  Color(hex: "38BDF8")) }
        let diff = phaseProgress - targetProgress
        if diff >  0.1  { return ("Ahead ↑",    Color(hex: "34D399")) }
        if diff > -0.1  { return ("On track",   Color(hex: "F59E0B")) }
        return ("Behind",                        Color(hex: "F87171"))
    }

    private var hourPhrase: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 6...8:  return "Start hydrating early — it sets the tone."
        case 9...11: return "Keep the momentum going."
        case 12:     return phase == 1 ? "Almost 1L — push before 1 PM." : "1L done! Second liter in progress."
        case 13...:  return phase == 1 ? "Past 1 PM — make up for it now." : "Great discipline. Second liter going."
        default:     return "Refill and keep going."
        }
    }

    // MARK: — Body

    var body: some View {
        VStack(spacing: 0) {

            HStack(alignment: .center, spacing: 16) {

                // ── Compact glass ─────────────────────────────────────────
                ZStack {
                    WaterWave(progress: phaseProgress, waveOffset: waveOffset)
                        .fill(LinearGradient(
                            colors: phase == 1
                                ? [Color(hex: "7DD3FC").opacity(0.75), Color(hex: "38BDF8").opacity(0.9)]
                                : [Color(hex: "38BDF8").opacity(0.8), Color(hex: "0EA5E9")],
                            startPoint: .top, endPoint: .bottom
                        ))
                        .frame(width: 52, height: 80)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .animation(.spring(response: 0.7, dampingFraction: 0.75), value: phaseProgress)
                        .scaleEffect(splashing ? CGSize(width: 1.0, height: 1.04) : .init(width: 1, height: 1))
                        .animation(.easeOut(duration: 0.3), value: splashing)

                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(Color(hex: "BAE6FD").opacity(0.8), lineWidth: 1.5)
                        .frame(width: 52, height: 80)

                    RoundedRectangle(cornerRadius: 11)
                        .fill(LinearGradient(colors: [Color.white.opacity(0.3), Color.clear],
                                             startPoint: .topLeading, endPoint: .center))
                        .frame(width: 50, height: 78)

                    if showCelebration {
                        Text(phase == 1 ? "🎉" : "🏆")
                            .font(.system(size: 20))
                            .transition(.scale.combined(with: .opacity))
                    }
                }

                // ── Right: stats + dots ───────────────────────────────────
                VStack(alignment: .leading, spacing: 8) {

                    // Count + phase + pace
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text("\(mlInPhase)")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.dsOnBackground)
                            .contentTransition(.numericText())
                        Text(" / \(phaseGoalML) ml")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                        Spacer()
                        Text(paceState.label)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(paceState.color)
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(paceState.color.opacity(0.1), in: Capsule())
                    }

                    Text(phase == 1 ? "Phase 1 · before 1 PM" : "Phase 2 · next liter")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(phase == 2
                            ? Color(hex: "38BDF8").opacity(0.8)
                            : Color.dsOnSurfaceVariant.opacity(0.4))

                    // Dots — P1 + P2
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 4) {
                            ForEach(0..<glassesPerPhase, id: \.self) { i in
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(i < min(waterGlasses, glassesPerPhase)
                                          ? Color(hex: "38BDF8") : Color(hex: "E0F2FE"))
                                    .frame(width: 12, height: 6)
                                    .scaleEffect(i == waterGlasses - 1 && splashing && phase == 1
                                        ? CGSize(width: 1.3, height: 1.3) : .init(width: 1, height: 1))
                                    .animation(.spring(response: 0.25), value: splashing)
                            }
                            Text("900ml").font(.system(size: 7, weight: .semibold))
                                .foregroundStyle(waterGlasses >= glassesPerPhase ? Color(hex: "34D399") : Color.dsOnSurfaceVariant.opacity(0.25))
                        }
                        HStack(spacing: 4) {
                            ForEach(0..<glassesPerPhase, id: \.self) { i in
                                let filled = waterGlasses >= glassesPerPhase + i + 1
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(filled ? Color(hex: "0EA5E9") : Color(hex: "E0F2FE").opacity(waterGlasses >= glassesPerPhase ? 1 : 0.5))
                                    .frame(width: 12, height: 6)
                                    .scaleEffect(i == waterGlasses - glassesPerPhase - 1 && splashing && phase == 2
                                        ? CGSize(width: 1.3, height: 1.3) : .init(width: 1, height: 1))
                                    .animation(.spring(response: 0.25), value: splashing)
                            }
                            Text("1.8L").font(.system(size: 7, weight: .semibold))
                                .foregroundStyle(allDone ? Color(hex: "34D399") : Color.dsOnSurfaceVariant.opacity(0.25))
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(14)

            Rectangle().fill(Color(hex: "E0F2FE")).frame(height: 1).padding(.horizontal, 14)

            Rectangle()
                .fill(Color(hex: "E0F2FE"))
                .frame(height: 1)
                .padding(.horizontal, 16)

            // ── + Glass button ───────────────────────────────────────────
            Button { addSip() } label: {
                HStack(spacing: 7) {
                    Image(systemName: allDone ? "arrow.clockwise" : "drop.fill")
                        .font(.system(size: 13, weight: .semibold))
                    Text(allDone
                         ? "Refill — new cycle"
                         : phase == 1
                             ? "+ Glass  (Phase 1 — before 1 PM)"
                             : "+ Glass  (Phase 2 — next liter)")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundStyle(Color(hex: "0369A1"))
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(Color(hex: "E0F2FE"), in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.impact, trigger: waterGlasses)
            .padding(16)
        }
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(Color(hex: "BAE6FD").opacity(0.6), lineWidth: 1)
        )
        .shadow(color: Color(hex: "38BDF8").opacity(0.08), radius: 12, y: 4)
        .onAppear { startWave() }
    }

    // MARK: — Scale views

    private var phase1Scale: some View {
        let points: [(time: String, ml: Int)] = [
            ("8AM", 0), ("9AM", 180), ("10AM", 360),
            ("11AM", 540), ("12PM", 720), ("1PM", 900)
        ]
        return GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                ForEach(Array(points.enumerated()), id: \.offset) { idx, point in
                    let x       = geo.size.width * CGFloat(idx) / CGFloat(points.count - 1)
                    let oz      = Int((Double(point.ml) / 29.5735).rounded())
                    let isFirst = idx == 0
                    let isLast  = idx == points.count - 1
                    let align: HorizontalAlignment = isFirst ? .leading : isLast ? .trailing : .center

                    VStack(alignment: align, spacing: 1) {
                        Rectangle()
                            .fill(Color(hex: "BAE6FD").opacity(0.6))
                            .frame(width: 1, height: 4)
                        Text(point.time)
                            .font(.system(size: 7, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                        if idx % 2 == 0 || isLast {
                            Text(point.ml == 0 ? "0 ml" : "\(point.ml) ml")
                                .font(.system(size: 6.5, design: .monospaced))
                                .foregroundStyle(Color(hex: "38BDF8").opacity(0.7))
                            if oz > 0 {
                                Text("\(oz) oz")
                                    .font(.system(size: 6, design: .monospaced))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.3))
                            }
                        }
                    }
                    .frame(width: isFirst ? 30 : isLast ? 30 : 32,
                           alignment: isFirst ? .leading : isLast ? .trailing : .center)
                    .offset(x: isFirst ? 0 : isLast ? x - 30 : x - 16)
                }
            }
        }
        .frame(height: 42)
    }

    private var phase2ScaleLabel: some View {
        HStack {
            HStack(spacing: 4) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(Color(hex: "34D399").opacity(0.7))
                Text("900 ml / 30 oz done")
                    .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color(hex: "34D399").opacity(0.7))
            }
            Spacer()
            Text("1800 ml / 61 oz goal")
                .font(.system(size: 7.5, design: .monospaced))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
        }
    }

    // MARK: — Actions

    private func addSip() {
        withAnimation(.easeInOut(duration: 0.4)) { splashing = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            splashing = false
            let next = waterGlasses + 1
            if next == glassesPerPhase || next >= waterGoal {
                withAnimation(Animation.spring(response: 0.35)) { showCelebration = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                    withAnimation { showCelebration = false }
                }
            }
        }
        onAddGlass()
    }

    private func startWave() {
        withAnimation(.linear(duration: 2.8).repeatForever(autoreverses: false)) {
            waveOffset = .pi * 2
        }
    }
}
