import SwiftUI
import WidgetKit

// MARK: — WaterWave Shape

struct WaterWave: Shape {
    var progress: CGFloat
    var waveOffset: CGFloat

    var animatableData: CGFloat {
        get { waveOffset }
        set { waveOffset = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let waterHeight = rect.height * (1 - min(max(progress, 0), 1))
        path.move(to: CGPoint(x: 0, y: rect.height))
        path.addLine(to: CGPoint(x: 0, y: waterHeight))
        for x in stride(from: 0, through: rect.width, by: 1) {
            let sine = sin((x / rect.width) * .pi * 2.5 + waveOffset)
            path.addLine(to: CGPoint(x: x, y: waterHeight + sine * 5))
        }
        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.closeSubpath()
        return path
    }
}

// MARK: — HumanBodyShape (widget copy — identical to main app)

struct HumanSilhouetteShape: Shape {
    func path(in rect: CGRect) -> Path {
        let W = rect.width
        let H = rect.height
        var p = Path()

        // Head
        let headW = W * 0.260
        let headH = H * 0.140
        p.addEllipse(in: CGRect(x: (W - headW) / 2, y: H * 0.005, width: headW, height: headH))

        // Body + arms (quadratic curves only)
        var b = Path()
        b.move(to: xy(W, H, 0.413, 0.148))
        b.addLine(to: xy(W, H, 0.587, 0.148))
        b.addQuadCurve(to: xy(W,H,0.915,0.228), control: xy(W,H,0.700,0.186))
        b.addQuadCurve(to: xy(W,H,0.958,0.430), control: xy(W,H,0.965,0.300))
        b.addQuadCurve(to: xy(W,H,0.932,0.598), control: xy(W,H,0.968,0.526))
        b.addQuadCurve(to: xy(W,H,0.872,0.610), control: xy(W,H,0.904,0.628))
        b.addQuadCurve(to: xy(W,H,0.820,0.270), control: xy(W,H,0.843,0.485))
        b.addQuadCurve(to: xy(W,H,0.770,0.280), control: xy(W,H,0.795,0.255))
        b.addQuadCurve(to: xy(W,H,0.722,0.560), control: xy(W,H,0.730,0.415))
        b.addQuadCurve(to: xy(W,H,0.760,0.650), control: xy(W,H,0.715,0.618))
        b.addQuadCurve(to: xy(W,H,0.768,1.000), control: xy(W,H,0.786,0.828))
        b.addLine(to: xy(W,H,0.600,1.000))
        b.addQuadCurve(to: xy(W,H,0.548,0.668), control: xy(W,H,0.594,0.878))
        b.addQuadCurve(to: xy(W,H,0.452,0.668), control: xy(W,H,0.500,0.644))
        b.addQuadCurve(to: xy(W,H,0.400,1.000), control: xy(W,H,0.406,0.878))
        b.addLine(to: xy(W,H,0.232,1.000))
        b.addQuadCurve(to: xy(W,H,0.240,0.650), control: xy(W,H,0.214,0.828))
        b.addQuadCurve(to: xy(W,H,0.278,0.560), control: xy(W,H,0.285,0.618))
        b.addQuadCurve(to: xy(W,H,0.230,0.280), control: xy(W,H,0.270,0.415))
        b.addQuadCurve(to: xy(W,H,0.180,0.270), control: xy(W,H,0.205,0.255))
        b.addQuadCurve(to: xy(W,H,0.128,0.610), control: xy(W,H,0.157,0.485))
        b.addQuadCurve(to: xy(W,H,0.068,0.598), control: xy(W,H,0.096,0.628))
        b.addQuadCurve(to: xy(W,H,0.042,0.430), control: xy(W,H,0.032,0.526))
        b.addQuadCurve(to: xy(W,H,0.085,0.228), control: xy(W,H,0.035,0.300))
        b.addQuadCurve(to: xy(W,H,0.413,0.148), control: xy(W,H,0.300,0.186))
        b.closeSubpath()
        p.addPath(b)
        return p
    }

    private func xy(_ W: CGFloat, _ H: CGFloat, _ x: CGFloat, _ y: CGFloat) -> CGPoint {
        CGPoint(x: W * x, y: H * y)
    }
}

// MARK: — Widget water panel (right side of medium widget)
// Widgets can't animate — static wave at fixed offset.

struct WidgetWaterPanel: View {
    let glasses:    Int
    let goal:       Int
    let entryDate:  Date

    private let glassesPerPhase: Int = 6
    private var phase: Int           { glasses < glassesPerPhase ? 1 : 2 }
    private var phase1Glasses: Int   { min(glasses, glassesPerPhase) }
    private var phase1Progress: CGFloat { CGFloat(phase1Glasses) / CGFloat(glassesPerPhase) }
    private var totalProgress: CGFloat  { CGFloat(glasses) / CGFloat(goal) }
    private var mlCurrent: Int       { glasses * 150 }

    private var targetProgress: CGFloat {
        guard phase == 1 else { return 1 }
        let cal  = Calendar.current
        let h    = cal.component(.hour, from: entryDate)
        let m    = cal.component(.minute, from: entryDate)
        let mins = (h * 60 + m) - (8 * 60)
        guard mins > 0 else { return 0 }
        return min(1, CGFloat(mins) / CGFloat(5 * 60))
    }

    private var paceLabel: String {
        if glasses >= goal  { return "Done! 🎉" }
        if phase == 2       { return "Phase 2 💧" }
        let diff = phase1Progress - targetProgress
        if diff >  0.1 { return "Ahead ↑" }
        if diff > -0.1 { return "On track" }
        return "Behind ↓"
    }

    private var paceColor: Color {
        if glasses >= goal  { return Color(red: 0.20, green: 0.90, blue: 0.50) }
        if phase == 2       { return Color(red: 0.23, green: 0.74, blue: 0.98) }
        let diff = phase1Progress - targetProgress
        if diff >  0.1 { return Color(red: 0.20, green: 0.90, blue: 0.50) }
        if diff > -0.1 { return Color(red: 1.00, green: 0.85, blue: 0.30) }
        return Color(red: 1.00, green: 0.40, blue: 0.40)
    }

    private var waterColors: [Color] {
        if glasses >= goal {
            return [Color(red: 0.02, green: 0.66, blue: 0.42), Color(red: 0.20, green: 0.90, blue: 0.60)]
        }
        if phase == 2 {
            return [Color(red: 0.01, green: 0.55, blue: 0.82), Color(red: 0.22, green: 0.73, blue: 0.98)]
        }
        return [Color(red: 0.04, green: 0.65, blue: 0.90), Color(red: 0.48, green: 0.83, blue: 0.98)]
    }

    // Static wave — fixed offset (widgets can't animate)
    private let waveOffset: CGFloat = .pi * 0.75

    var body: some View {
        VStack(spacing: 5) {

            // Glass
            ZStack {
                // Glow
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.blue.opacity(0.07))
                    .blur(radius: 8)
                    .frame(width: 58, height: 88)

                // Water fill (phase-based progress)
                WaterWave(progress: phase == 1 ? phase1Progress : totalProgress - 0.5,
                          waveOffset: waveOffset)
                    .fill(LinearGradient(
                        colors: phase == 2
                            ? [Color(red: 0.04, green: 0.55, blue: 0.82), Color(red: 0.22, green: 0.73, blue: 0.98)]
                            : [Color(red: 0.23, green: 0.74, blue: 0.98), Color.cyan.opacity(0.9)],
                        startPoint: .bottom, endPoint: .top
                    ))
                    .frame(width: 52, height: 80)
                    .clipShape(RoundedRectangle(cornerRadius: 9))

                // Glass border
                RoundedRectangle(cornerRadius: 11)
                    .stroke(Color.white.opacity(0.18), lineWidth: 1.2)
                    .frame(width: 54, height: 82)

                // Phase 2 badge
                if phase == 2 {
                    VStack {
                        Text("2")
                            .font(.system(size: 8, weight: .black))
                            .foregroundStyle(.white)
                            .frame(width: 14, height: 14)
                            .background(Color(red: 0.04, green: 0.55, blue: 0.82), in: Circle())
                            .padding(.top, 5)
                        Spacer()
                    }
                    .frame(width: 54, height: 82)
                }
            }

            // ml counter
            Text("\(mlCurrent) ml")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(.white)

            // Pace pill
            Text(paceLabel)
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(paceColor)
                .padding(.horizontal, 7).padding(.vertical, 3)
                .background(paceColor.opacity(0.15), in: Capsule())
        }
        .frame(width: 80)
    }
}
