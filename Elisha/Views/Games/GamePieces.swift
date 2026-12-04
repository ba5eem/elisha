import SwiftUI

/// A large speaker button that pulses to invite a tap.
struct ListenButton: View {
    let size: CGFloat
    let action: () -> Void
    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(.white.opacity(0.35))
                    .scaleEffect(pulse ? 1.18 : 1)
                Circle()
                    .fill(Palette.skyDeep)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 6))
                    .padding(size * 0.08)
                Image(systemName: "speaker.wave.3.fill")
                    .font(.system(size: size * 0.32, weight: .black))
                    .foregroundStyle(.white)
            }
            .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Listen")
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}

/// A big picture of the word. Tapping it says the word.
struct PictureCard: View {
    let word: Word
    let size: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(word.emoji)
                .font(.system(size: size * 0.62))
                .frame(width: size, height: size)
        }
        .buttonStyle(TileButtonStyle(color: Palette.sun, corner: 36))
        .accessibilityLabel("Picture of \(word.text). Tap to hear it.")
    }
}

/// Picture plus the word with one letter hidden: "c _ t".
struct PictureWithFrame: View {
    let word: Word
    let hidden: Int
    let revealed: Bool
    let size: CGFloat
    let big: Bool
    let action: () -> Void

    var body: some View {
        VStack(spacing: big ? 20 : 14) {
            PictureCard(word: word, size: size, action: action)
            HStack(spacing: 10) {
                ForEach(0..<3, id: \.self) { i in
                    let isBlank = i == hidden && !revealed
                    Text(isBlank ? " " : word.letters[i])
                        .font(.kid(big ? 56 : 40))
                        .foregroundStyle(i == hidden ? Palette.coral : Palette.ink)
                        .frame(width: big ? 76 : 56, height: big ? 86 : 64)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(.white.opacity(isBlank ? 0.4 : 0.95))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(.white, style: StrokeStyle(lineWidth: 3, dash: isBlank ? [8, 6] : []))
                        )
                        .scaleEffect(i == hidden && revealed ? 1.15 : 1)
                        .animation(.spring(response: 0.35, dampingFraction: 0.5), value: revealed)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(revealed ? word.text : "Word with a missing letter")
        }
    }
}

/// Three letter buttons the child taps to hear each sound, with an optional Blend button.
struct SoundButtons: View {
    let word: Word
    @ObservedObject var session: GameSession
    let showBlend: Bool
    let size: CGFloat

    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 12) {
                ForEach(0..<3, id: \.self) { i in
                    let color = Palette.tiles[i % Palette.tiles.count]
                    let heard = session.heardSounds.contains(i)
                    Button { session.tapSound(i) } label: {
                        Text(word.letters[i])
                            .font(.kid(size * 0.62))
                            .foregroundStyle(heard ? .white : color)
                            .frame(width: size, height: size)
                    }
                    .buttonStyle(TileButtonStyle(color: color, fill: heard ? color : .white))
                    .accessibilityLabel("Letter \(word.letters[i]). Tap to hear its sound.")
                }
            }
            if showBlend {
                Button { session.blendCurrent() } label: {
                    Label("Blend!", systemImage: "wand.and.stars")
                        .font(.kid(size * 0.32))
                }
                .buttonStyle(ChunkyButtonStyle(color: Palette.berry))
                .accessibilityHint("Says the sounds, then the whole word")
            }
        }
    }
}

struct ChoiceGrid: View {
    let round: Round
    @ObservedObject var session: GameSession
    let big: Bool

    var body: some View {
        let count = round.choices.count
        let columns = big ? count : (count == 4 ? 2 : count)
        let size: CGFloat = big ? 150 : (columns == 2 ? 118 : 100)
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(size), spacing: big ? 22 : 16), count: max(columns, 1)),
                  spacing: big ? 24 : 20) {
            ForEach(Array(round.choices.enumerated()), id: \.offset) { idx, choice in
                ChoiceTile(choice: choice,
                           size: size,
                           color: Palette.tiles[idx % Palette.tiles.count],
                           isWrong: session.wrong.contains(choice),
                           isRight: session.celebrating && choice == round.answer,
                           shakes: session.shakes[choice] ?? 0) {
                    session.choose(choice)
                }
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
        .opacity(isWrong ? 0.45 : 1)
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
            Text(l).font(.kid(size * 0.58)).foregroundStyle(color)
        case .picture(let w):
            Text(w.emoji).font(.system(size: size * 0.56))
        case .text(let w):
            Text(w.text)
                .font(.kid(size * 0.34))
                .foregroundStyle(Palette.ink)
                .minimumScaleFactor(0.5)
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

/// Spelling: tap letter tiles in order to fill the three slots.
struct SpellArea: View {
    let round: Round
    @ObservedObject var session: GameSession
    let big: Bool

    var body: some View {
        let slot: CGFloat = big ? 96 : 72
        let tile: CGFloat = big ? 96 : (round.tiles.count > 4 ? 58 : 70)
        VStack(spacing: big ? 34 : 24) {
            HStack(spacing: 12) {
                ForEach(0..<3, id: \.self) { i in
                    let filled = i < session.placed.count
                    Text(filled ? session.placed[i] : " ")
                        .font(.kid(slot * 0.6))
                        .foregroundStyle(Palette.ink)
                        .frame(width: slot, height: slot * 1.1)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(.white.opacity(filled ? 0.95 : 0.35))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(.white, style: StrokeStyle(lineWidth: 3, dash: filled ? [] : [8, 6]))
                        )
                        .scaleEffect(filled ? 1 : 0.95)
                        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: filled)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Spelled so far: \(session.placed.joined())")

            HStack(spacing: 10) {
                ForEach(round.tiles.indices, id: \.self) { i in
                    let used = session.usedTiles.contains(i)
                    let color = Palette.tiles[i % Palette.tiles.count]
                    Button { session.tapTile(i) } label: {
                        Text(round.tiles[i])
                            .font(.kid(tile * 0.6))
                            .foregroundStyle(color)
                            .frame(width: tile, height: tile)
                    }
                    .buttonStyle(TileButtonStyle(color: color, corner: 18))
                    .opacity(used ? 0.15 : 1)
                    .disabled(used)
                    .modifier(Shake(animatableData: CGFloat(session.tileShakes[i] ?? 0)))
                    .animation(.linear(duration: 0.4), value: session.tileShakes[i] ?? 0)
                    .accessibilityLabel("Letter \(round.tiles[i])")
                }
            }
        }
    }
}

/// "Great job!" banner with falling stars.
struct CelebrationOverlay: View {
    let text: String

    var body: some View {
        ZStack {
            ConfettiView()
            VStack {
                HStack(spacing: 10) {
                    Text("⭐️")
                    Text(text)
                }
                .font(.kid(40))
                .foregroundStyle(.white)
                .padding(.horizontal, 28)
                .padding(.vertical, 14)
                .background(Capsule().fill(Palette.grass))
                .overlay(Capsule().strokeBorder(.white, lineWidth: 5))
                .shadow(color: .black.opacity(0.2), radius: 8, y: 6)
                .padding(.top, 120)
                Spacer()
            }
        }
        .allowsHitTesting(false)
        .accessibilityLabel(text)
    }
}

/// End-of-game card: stars earned and, for the last game, the region's treasure.
struct CompletionView: View {
    let region: Region
    let kind: GameKind
    let stars: Int
    let onNext: () -> Void
    let onMap: () -> Void

    @State private var shown = 0
    @State private var popTreasure = false

    private var isTreasure: Bool { kind == .treasure }

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            ConfettiView()

            VStack(spacing: 18) {
                Text(isTreasure ? "Treasure found!" : "Hooray!")
                    .font(.kid(44))
                    .foregroundStyle(Palette.ink)
                if isTreasure {
                    Text(region.treasure)
                        .font(.system(size: 110))
                        .scaleEffect(popTreasure ? 1 : 0.2)
                        .rotationEffect(.degrees(popTreasure ? 0 : -30))
                    Text("You found the \(region.treasureName)!")
                        .font(.kid(24, weight: .bold))
                        .foregroundStyle(Palette.ink.opacity(0.8))
                        .multilineTextAlignment(.center)
                }
                HStack(spacing: 12) {
                    ForEach(0..<3, id: \.self) { i in
                        Image(systemName: i < shown ? "star.fill" : "star")
                            .font(.system(size: 56, weight: .bold))
                            .foregroundStyle(i < shown ? Palette.sun : .gray.opacity(0.4))
                            .scaleEffect(i < shown ? 1 : 0.8)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(stars) of 3 stars")

                HStack(spacing: 14) {
                    Button(action: onMap) {
                        Image(systemName: "map.fill").font(.kid(28))
                    }
                    .buttonStyle(ChunkyButtonStyle(color: Palette.skyDeep))
                    .accessibilityLabel("Back to \(region.name)")

                    Button(action: onNext) {
                        Label(isTreasure ? "Map" : "Next", systemImage: isTreasure ? "balloon.fill" : "arrow.right")
                            .font(.kid(30))
                    }
                    .buttonStyle(ChunkyButtonStyle(color: Palette.grass))
                }
                .padding(.top, 6)
            }
            .padding(32)
            .background(RoundedRectangle(cornerRadius: 40, style: .continuous).fill(Palette.cream))
            .overlay(RoundedRectangle(cornerRadius: 40, style: .continuous).strokeBorder(.white, lineWidth: 6))
            .shadow(color: .black.opacity(0.25), radius: 20, y: 10)
            .padding(24)
        }
        .onAppear {
            Speaker.shared.say(isTreasure
                ? "Hooray! You found the \(region.treasureName)!"
                : "Hooray! You earned \(stars) \(stars == 1 ? "star" : "stars")!")
            withAnimation(.spring(response: 0.6, dampingFraction: 0.5).delay(0.2)) { popTreasure = true }
            for i in 1...max(stars, 1) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3 + Double(i) * 0.35) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.45)) { shown = i }
                }
            }
        }
    }
}
