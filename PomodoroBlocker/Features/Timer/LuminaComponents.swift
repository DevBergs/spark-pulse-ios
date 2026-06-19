import SwiftUI

// MARK: — Lumina Kinetic Design System Components

// MARK: — Mesh Gradient Background

struct LuminaMeshBackground: View {

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { tl in
            let t = CGFloat(tl.date.timeIntervalSinceReferenceDate)
            meshGradient(t: t)
        }
    }

    private func meshGradient(t: CGFloat) -> some View {
        let s = 0.008
        let a = sin(t * s) * 0.08
        let b = cos(t * s * 1.3) * 0.06

        return MeshGradient(
            width: 3, height: 3,
            points: [
                [0.0 + Float(a),  0.0],
                [0.5,             0.0],
                [1.0 - Float(a),  0.0],
                [0.0,             0.5 + Float(b)],
                [0.5 + Float(b),  0.5],
                [1.0,             0.5 - Float(b)],
                [0.0,             1.0],
                [0.5,             1.0 + Float(a)],
                [1.0,             1.0],
            ],
            colors: [
                Color(hex: "FFF3E0"), Color(hex: "FBFBFA"), Color(hex: "FFF8F0"),
                Color(hex: "FBFBFA"), Color(hex: "FFF1D6"), Color(hex: "FBFBFA"),
                Color(hex: "FFF8F0"), Color(hex: "FBFBFA"), Color(hex: "FFF3E0"),
            ]
        )
    }
}

// MARK: — Node Network Background

struct NodeNetworkView: View {

    private struct Node: Identifiable {
        let id: Int
        var base: CGPoint
        var radius: Double
        var speed: Double
        var angleOffset: Double
    }

    private let nodes: [Node] = [
        Node(id: 0, base: CGPoint(x: 0.18, y: 0.22), radius: 18, speed: 1.0, angleOffset: 0.0),
        Node(id: 1, base: CGPoint(x: 0.52, y: 0.15), radius: 14, speed: 0.7, angleOffset: 1.2),
        Node(id: 2, base: CGPoint(x: 0.78, y: 0.30), radius: 22, speed: 0.9, angleOffset: 2.4),
        Node(id: 3, base: CGPoint(x: 0.88, y: 0.52), radius: 16, speed: 1.1, angleOffset: 0.8),
        Node(id: 4, base: CGPoint(x: 0.65, y: 0.42), radius: 12, speed: 0.8, angleOffset: 3.1),
        Node(id: 5, base: CGPoint(x: 0.30, y: 0.48), radius: 20, speed: 1.2, angleOffset: 1.8),
        Node(id: 6, base: CGPoint(x: 0.12, y: 0.62), radius: 14, speed: 0.6, angleOffset: 4.0),
        Node(id: 7, base: CGPoint(x: 0.44, y: 0.68), radius: 18, speed: 1.0, angleOffset: 2.0),
    ]

    private let edges: [(Int, Int)] = [
        (0,1),(1,2),(2,3),(3,4),(4,5),(5,0),(1,4),(2,4),(5,7),(6,7),(0,6),(3,7)
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in drawNetwork(ctx: ctx, size: size, t: t) }
        }
    }

    private func nodePosition(_ node: Node, in size: CGSize, t: Double) -> CGPoint {
        let angle = t * node.speed * 0.4 + node.angleOffset
        return CGPoint(
            x: node.base.x * size.width  + cos(angle) * node.radius,
            y: node.base.y * size.height + sin(angle) * node.radius
        )
    }

    private func drawNetwork(ctx: GraphicsContext, size: CGSize, t: Double) {
        let positions = nodes.map { nodePosition($0, in: size, t: t) }

        for (a, b) in edges {
            let pA = positions[a]; let pB = positions[b]
            let alpha = max(0, 1.0 - hypot(pA.x - pB.x, pA.y - pB.y) / 220.0) * 0.18
            var path = Path(); path.move(to: pA); path.addLine(to: pB)
            ctx.stroke(path, with: .color(Color.dsPrimary.opacity(alpha)), lineWidth: 1)
        }

        for pos in positions {
            let r: CGFloat = 3.5
            ctx.fill(Path(ellipseIn: CGRect(x: pos.x-r, y: pos.y-r, width: r*2, height: r*2)),
                     with: .color(Color.dsPrimary.opacity(0.25)))
            let gr: CGFloat = 6
            ctx.stroke(Path(ellipseIn: CGRect(x: pos.x-gr, y: pos.y-gr, width: gr*2, height: gr*2)),
                       with: .color(Color(hex: "06B6D4").opacity(0.12)), lineWidth: 1)
        }
    }
}
