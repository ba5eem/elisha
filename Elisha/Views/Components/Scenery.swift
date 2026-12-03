import SwiftUI

/// Puff, the friendly hot-air balloon who carries the child across the map.
struct BalloonView: View {
    var color: Color = Palette.coral
    var stripe: Color = Palette.sun
    var size: CGFloat = 120

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Ellipse().fill(color)
                Ellipse().fill(stripe).frame(width: size * 0.5)
                Ellipse().fill(color).frame(width: size * 0.16)
                // Shine
                Ellipse()
                    .fill(.white.opacity(0.35))
                    .frame(width: size * 0.18, height: size * 0.32)
                    .offset(x: -size * 0.28, y: -size * 0.22)
                    .rotationEffect(.degrees(20))
                face
            }
            .frame(width: size, height: size * 1.08)

            Ropes()
                .stroke(Color(hex: 0x8B5E3C), lineWidth: max(1.5, size * 0.025))
                .frame(width: size * 0.5, height: size * 0.2)

            RoundedRectangle(cornerRadius: size * 0.05, style: .continuous)
                .fill(Color(hex: 0xC68B59))
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.05, style: .continuous)
                        .strokeBorder(Color(hex: 0x8B5E3C), lineWidth: max(1.5, size * 0.025))
                )
                .frame(width: size * 0.32, height: size * 0.2)
        }
        .accessibilityHidden(true)
    }

    private var face: some View {
        VStack(spacing: size * 0.04) {
            HStack(spacing: size * 0.16) {
                eye
                eye
            }
            Smile()
                .stroke(Palette.ink, style: StrokeStyle(lineWidth: max(2, size * 0.035), lineCap: .round))
                .frame(width: size * 0.2, height: size * 0.08)
        }
        .overlay(
            HStack(spacing: size * 0.36) {
                Circle().fill(Color.pink.opacity(0.45)).frame(width: size * 0.1)
                Circle().fill(Color.pink.opacity(0.45)).frame(width: size * 0.1)
            }
            .offset(y: size * 0.05)
        )
        .offset(y: size * 0.04)
    }

    private var eye: some View {
        Circle()
            .fill(Palette.ink)
            .frame(width: size * 0.09)
            .overlay(Circle().fill(.white).frame(width: size * 0.03).offset(x: size * 0.015, y: -size * 0.015))
    }
}

private struct Ropes: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.width * 0.2, y: rect.maxY))
        p.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.width * 0.8, y: rect.maxY))
        return p
    }
}

struct Smile: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY),
                       control: CGPoint(x: rect.midX, y: rect.maxY * 2))
        return p
    }
}

/// Sky, sun, clouds and rolling hills.
struct SkyBackground: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                LinearGradient(colors: [Palette.skyDeep, Palette.sky, Color(hex: 0xD6F2FF)],
                               startPoint: .top, endPoint: .bottom)
                Circle()
                    .fill(Palette.sun)
                    .frame(width: 120, height: 120)
                    .shadow(color: Palette.sun.opacity(0.7), radius: 30)
                    .position(x: w * 0.85, y: h * 0.12)
                cloud(width: 130).position(x: w * 0.18, y: h * 0.16)
                cloud(width: 90).position(x: w * 0.62, y: h * 0.27)
                Ellipse()
                    .fill(Color(hex: 0x8EDB6A))
                    .frame(width: w * 1.3, height: h * 0.45)
                    .position(x: w * 0.2, y: h * 1.0)
                Ellipse()
                    .fill(Palette.grass)
                    .frame(width: w * 1.4, height: h * 0.4)
                    .position(x: w * 0.85, y: h * 1.05)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func cloud(width: CGFloat) -> some View {
        Image(systemName: "cloud.fill")
            .resizable()
            .scaledToFit()
            .frame(width: width)
            .foregroundStyle(.white.opacity(0.95))
    }
}

/// Stars and sparkles that fall from the top of the screen.
struct ConfettiView: View {
    struct Piece: Identifiable {
        let id = UUID()
        let x = CGFloat.random(in: 0...1)
        let delay = Double.random(in: 0...0.35)
        let symbol = ["⭐️", "🎉", "✨", "🎈", "💛", "🌟", "💜"].randomElement() ?? "⭐️"
        let spin = Double.random(in: -360...360)
        let size = CGFloat.random(in: 20...36)
    }

    @State private var pieces: [Piece] = (0..<34).map { _ in Piece() }
    @State private var fall = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            if !reduceMotion {
                ForEach(pieces) { p in
                    Text(p.symbol)
                        .font(.system(size: p.size))
                        .rotationEffect(.degrees(fall ? p.spin : 0))
                        .position(x: p.x * geo.size.width, y: fall ? geo.size.height + 50 : -50)
                        .animation(.easeIn(duration: 1.6).delay(p.delay), value: fall)
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { fall = true }
    }
}

/// Lays nodes along a winding trail, top to bottom.
struct WindingTrail<Node: View>: View {
    let count: Int
    let spacing: CGFloat
    let width: CGFloat
    var trailColor: Color = .white
    let node: (Int) -> Node

    init(count: Int, spacing: CGFloat, width: CGFloat, trailColor: Color = .white, @ViewBuilder node: @escaping (Int) -> Node) {
        self.count = count
        self.spacing = spacing
        self.width = width
        self.trailColor = trailColor
        self.node = node
    }

    func point(_ i: Int) -> CGPoint {
        let swing = min(width * 0.27, 260)
        return CGPoint(x: width / 2 + swing * CGFloat(sin(Double(i) * 1.25)),
                       y: spacing * CGFloat(i) + spacing * 0.5)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Path { p in
                guard count > 0 else { return }
                p.move(to: point(0))
                for i in 1..<max(count, 1) {
                    let a = point(i - 1)
                    let b = point(i)
                    let midY = (a.y + b.y) / 2
                    p.addCurve(to: b, control1: CGPoint(x: a.x, y: midY), control2: CGPoint(x: b.x, y: midY))
                }
            }
            .stroke(trailColor.opacity(0.85), style: StrokeStyle(lineWidth: 12, lineCap: .round, dash: [1, 24]))

            ForEach(0..<count, id: \.self) { i in
                node(i)
                    .position(point(i))
                    .id(i)
            }
        }
        .frame(width: width, height: spacing * CGFloat(count))
    }
}
