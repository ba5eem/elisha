import SwiftUI

// MARK: - Shared tile look

/// The card look used by every tile: white face, colored border and lip.
struct TileFace<Content: View>: View {
    let color: Color
    var fill: Color = .white
    var corner: CGFloat = 24
    let content: Content

    init(color: Color, fill: Color = .white, corner: CGFloat = 24, @ViewBuilder content: () -> Content) {
        self.color = color
        self.fill = fill
        self.corner = corner
        self.content = content()
    }

    var body: some View {
        content
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .fill(color).brightness(-0.12)
                        .offset(y: 7)
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .fill(fill)
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .strokeBorder(color, lineWidth: 4)
                }
            )
    }
}

/// A glowing outline plus a bouncing pointing hand on the thing to tap.
struct HintModifier: ViewModifier {
    let active: Bool
    var corner: CGFloat = 26
    @State private var bounce = false

    func body(content: Content) -> some View {
        content
            .overlay(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .stroke(Palette.sun, lineWidth: active ? 6 : 0)
                    .shadow(color: Palette.sun, radius: active ? 10 : 0)
                    .padding(-7)
                    .allowsHitTesting(false)
            )
            .overlay(alignment: .bottomTrailing) {
                if active {
                    Text("👆")
                        .font(.system(size: 46))
                        .offset(x: 14, y: bounce ? 34 : 20)
                        .allowsHitTesting(false)
                        .onAppear {
                            withAnimation(.easeInOut(duration: 0.45).repeatForever(autoreverses: true)) { bounce = true }
                        }
                        .onDisappear { bounce = false }
                        .accessibilityHidden(true)
                }
            }
            .zIndex(active ? 5 : 0)
    }
}

extension View {
    func hint(_ active: Bool, corner: CGFloat = 26) -> some View {
        modifier(HintModifier(active: active, corner: corner))
    }
}

// MARK: - Prompts

struct LetterCard: View {
    let letter: String
    let size: CGFloat

    var body: some View {
        TileFace(color: Palette.berry, corner: 36) {
            Text(letter)
                .font(.kid(size * 0.66))
                .foregroundStyle(Palette.berry)
                .frame(width: size, height: size)
        }
        .accessibilityLabel("Letter \(letter)")
    }
}

struct WordCard: View {
    let word: Word
    let big: Bool

    var body: some View {
        TileFace(color: Palette.skyDeep, corner: 32) {
            HStack(spacing: big ? 10 : 6) {
                ForEach(0..<3, id: \.self) { i in
                    Text(word.letters[i])
                        .font(.kid(big ? 130 : 70))
                        .foregroundStyle(Palette.ink)
                }
            }
            .padding(.horizontal, big ? 48 : 34)
            .padding(.vertical, big ? 14 : 8)
        }
        .accessibilityLabel("Word \(word.text)")
    }
}

struct PictureCard: View {
    let word: Word
    let size: CGFloat

    var body: some View {
        TileFace(color: Palette.sun, corner: 36) {
            Text(word.emoji)
                .font(.system(size: size * 0.62))
                .frame(width: size, height: size)
        }
        .accessibilityLabel("Picture of \(word.text)")
    }
}

/// Picture plus the word with one letter missing: "c _ t".
struct MissingLetterPrompt: View {
    let round: Round
    @ObservedObject var session: GameSession
    let big: Bool

    var body: some View {
        let word = round.word
        let revealed = session.celebrating
        // Early places show a faint "ghost" of the missing letter to match by shape.
        let ghost = session.region.id < 3 || session.showHint
        VStack(spacing: big ? 18 : 12) {
            PictureCard(word: word, size: big ? 250 : 130)
            HStack(spacing: 10) {
                ForEach(0..<3, id: \.self) { i in
                    let isBlank = i == round.hidden && !revealed
                    Text(word.letters[i])
                        .font(.kid(big ? 80 : 44))
                        .foregroundStyle(isBlank ? Palette.ink.opacity(ghost ? 0.18 : 0) : (i == round.hidden ? Palette.grass : Palette.ink))
                        .frame(width: big ? 106 : 60, height: big ? 120 : 70)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(.white.opacity(isBlank ? 0.45 : 0.95))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(.white, style: StrokeStyle(lineWidth: 3, dash: isBlank ? [8, 6] : []))
                        )
                        .scaleEffect(i == round.hidden && revealed ? 1.15 : 1)
                        .animation(.spring(response: 0.35, dampingFraction: 0.5), value: revealed)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(revealed ? word.text : "Word with a missing letter")
        }
    }
}

// MARK: - Choices

struct ChoiceGrid: View {
    let round: Round
    @ObservedObject var session: GameSession
    let big: Bool

    var body: some View {
        let count = round.choices.count
        let columns = big ? count : (count == 4 ? 2 : count)
        let size: CGFloat = big ? 190 : (columns == 2 ? 124 : 104)
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(size), spacing: big ? 24 : 18), count: max(columns, 1)),
                  spacing: big ? 26 : 22) {
            ForEach(Array(round.choices.enumerated()), id: \.offset) { idx, choice in
                ChoiceTile(choice: choice,
                           size: size,
                           color: Palette.tiles[idx % Palette.tiles.count],
                           isWrong: session.wrong.contains(choice),
                           isRight: session.celebrating && choice == round.answer,
                           shakes: session.shakes[choice] ?? 0) {
                    session.choose(choice)
                }
                .hint(session.showHint && choice == round.answer)
            }
        }
    }
}

struct ChoiceTile: View {
    let choice: Choice
    let size: CGFloat
    let color: Color
    let isWrong: Bool
    let isRight: Bool
    let shakes: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            content
                .frame(width: size, height: size)
                .overlay(alignment: .topTrailing) {
                    if isRight {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: size * 0.26, weight: .bold))
                            .foregroundStyle(.white, Palette.grass)
                            .offset(x: 8, y: -8)
                    }
                }
        }
        .buttonStyle(TileButtonStyle(color: isRight ? Palette.grass : (isWrong ? .gray : color)))
        .opacity(isWrong ? 0.4 : 1)
        .scaleEffect(isRight ? 1.08 : 1)
        .modifier(Shake(animatableData: CGFloat(shakes)))
        .animation(.linear(duration: 0.4), value: shakes)
        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: isRight)
        .accessibilityLabel(label)
    }

    @ViewBuilder
    private var content: some View {
        switch choice {
        case .letter(let l):
            Text(l).font(.kid(size * 0.6)).foregroundStyle(color)
        case .picture(let w):
            Text(w.emoji).font(.system(size: size * 0.56))
        case .text(let w):
            Text(w.text)
                .font(.kid(size * 0.36))
                .foregroundStyle(Palette.ink)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
        }
    }

    private var label: String {
        switch choice {
        case .letter(let l): return "Letter \(l)"
        case .picture(let w): return "Picture of \(w.text)"
        case .text(let w): return "Word \(w.text)"
        }
    }
}

// MARK: - Drag and drop

/// Frames of drop targets, in the "play" coordinate space.
struct DropZoneKey: PreferenceKey {
    static let defaultValue: [Int: CGRect] = [:]
    static func reduce(value: inout [Int: CGRect], nextValue: () -> [Int: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
    }
}

extension View {
    func dropZone(_ id: Int) -> some View {
        background(
            GeometryReader { g in
                Color.clear.preference(key: DropZoneKey.self, value: [id: g.frame(in: .named("play"))])
            }
        )
    }
}

/// A tile a child can either tap or drag. Drops that miss spring back.
struct DraggableTile<Content: View>: View {
    let enabled: Bool
    let onTap: () -> Void
    let onDrop: (CGPoint) -> Void
    let content: Content

    @State private var offset: CGSize = .zero
    @State private var dragging = false

    init(enabled: Bool, onTap: @escaping () -> Void, onDrop: @escaping (CGPoint) -> Void, @ViewBuilder content: () -> Content) {
        self.enabled = enabled
        self.onTap = onTap
        self.onDrop = onDrop
        self.content = content()
    }

    var body: some View {
        content
            .scaleEffect(dragging ? 1.15 : 1)
            .shadow(color: .black.opacity(dragging ? 0.25 : 0), radius: 10, y: 8)
            .offset(offset)
            .zIndex(dragging ? 20 : 0)
            .contentShape(Rectangle())
            .onTapGesture { if enabled { onTap() } }
            .gesture(
                DragGesture(minimumDistance: 6, coordinateSpace: .named("play"))
                    .onChanged { value in
                        guard enabled else { return }
                        dragging = true
                        offset = value.translation
                    }
                    .onEnded { value in
                        guard enabled else { return }
                        onDrop(value.location)
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            offset = .zero
                            dragging = false
                        }
                    }
            )
    }
}
