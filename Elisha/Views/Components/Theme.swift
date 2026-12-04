import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

enum Palette {
    static let sky = Color(hex: 0x8FD3FF)
    static let skyDeep = Color(hex: 0x5AB8F5)
    static let grass = Color(hex: 0x6CCB4A)
    static let sun = Color(hex: 0xFFD23F)
    static let coral = Color(hex: 0xFF6B6B)
    static let teal = Color(hex: 0x2EC4B6)
    static let berry = Color(hex: 0xA45EE5)
    static let orange = Color(hex: 0xFF9F1C)
    static let ink = Color(hex: 0x2B2D42)
    static let cream = Color(hex: 0xFFF8E7)
    static let tiles: [Color] = [coral, teal, orange, berry, skyDeep, grass]
}

extension Font {
    static func kid(_ size: CGFloat, weight: Font.Weight = .heavy) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

/// A big, squishy 3D button for primary actions.
struct ChunkyButtonStyle: ButtonStyle {
    var color: Color
    var corner: CGFloat = 26

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .lineLimit(1)
            .foregroundStyle(.white)
            .padding(.horizontal, 30)
            .padding(.vertical, 16)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .fill(color).brightness(-0.18)
                        .offset(y: pressed ? 2 : 7)
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .fill(color)
                }
            )
            .offset(y: pressed ? 5 : 0)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: pressed)
    }
}

/// A white card with a colored lip, used for answer tiles.
struct TileButtonStyle: ButtonStyle {
    var color: Color
    var fill: Color = .white
    var corner: CGFloat = 24

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .fill(color).brightness(-0.12)
                        .offset(y: pressed ? 2 : 7)
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .fill(fill)
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .strokeBorder(color, lineWidth: 4)
                }
            )
            .offset(y: pressed ? 5 : 0)
            .scaleEffect(pressed ? 0.97 : 1)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: pressed)
    }
}

/// Horizontal wiggle for a wrong answer.
struct Shake: GeometryEffect {
    var amount: CGFloat = 10
    var shakesPerUnit: CGFloat = 3
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: amount * sin(animatableData * .pi * shakesPerUnit), y: 0))
    }
}

struct CircleIconButton: View {
    let systemName: String
    let label: String
    var color: Color = Palette.ink
    var size: CGFloat = 54
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size * 0.42, weight: .black))
                .foregroundStyle(color)
                .frame(width: size, height: size)
                .background(Circle().fill(.white))
                .shadow(color: .black.opacity(0.15), radius: 4, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct StarsRow: View {
    let filled: Int
    var total: Int = 3
    var size: CGFloat = 18

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<total, id: \.self) { i in
                Image(systemName: i < filled ? "star.fill" : "star")
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(i < filled ? Palette.sun : .white.opacity(0.8))
                    .shadow(color: .black.opacity(0.2), radius: 1, y: 1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(filled) of \(total) stars")
    }
}

/// A shared top bar with a big back button.
struct TopBar<Trailing: View>: View {
    let title: String
    let onBack: () -> Void
    let trailing: Trailing

    init(title: String, onBack: @escaping () -> Void, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.onBack = onBack
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 12) {
            CircleIconButton(systemName: "chevron.left", label: "Back", action: onBack)
            Text(title)
                .font(.kid(26))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Spacer()
            trailing
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial.opacity(0.9), ignoresSafeAreaEdges: .top)
        .background(Color.black.opacity(0.08), ignoresSafeAreaEdges: .top)
    }
}

struct StarBadge: View {
    let text: String
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "star.fill").foregroundStyle(Palette.sun)
            Text(text).foregroundStyle(Palette.ink)
        }
        .font(.kid(20))
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Capsule().fill(.white))
        .shadow(color: .black.opacity(0.15), radius: 4, y: 3)
    }
}
