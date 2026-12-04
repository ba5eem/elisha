import SwiftUI

// MARK: - Bubble Pop

struct BubblePopGame: View {
    let round: Round
    @ObservedObject var session: GameSession
    let big: Bool

    @State private var float = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let size: CGFloat = big ? 170 : 94
        VStack(spacing: big ? 30 : 20) {
            HStack(spacing: 12) {
                Text("Pop")
                    .font(.kid(big ? 34 : 26))
                    .foregroundStyle(.white)
                LetterCard(letter: round.target, size: big ? 140 : 80)
                Text("\(session.popped.count)/\(round.bubbleTargetCount)")
                    .font(.kid(big ? 30 : 22))
                    .foregroundStyle(.white)
                    .frame(minWidth: 60)
            }

            LazyVGrid(columns: Array(repeating: GridItem(.fixed(size), spacing: 14), count: 3), spacing: 16) {
                ForEach(round.bubbles.indices, id: \.self) { i in
                    let isPopped = session.popped.contains(i)
                    let isTarget = round.bubbles[i] == round.target
                    Button { session.tapBubble(i) } label: {
                        ZStack {
                            Circle()
                                .fill(RadialGradient(colors: [.white.opacity(0.95), Palette.tiles[i % Palette.tiles.count].opacity(0.55)],
                                                     center: .topLeading, startRadius: 2, endRadius: size))
                            Circle().strokeBorder(.white.opacity(0.9), lineWidth: 4)
                            Ellipse()
                                .fill(.white.opacity(0.8))
                                .frame(width: size * 0.22, height: size * 0.12)
                                .rotationEffect(.degrees(-35))
                                .offset(x: -size * 0.22, y: -size * 0.26)
                            Text(round.bubbles[i])
                                .font(.kid(size * 0.5))
                                .foregroundStyle(Palette.ink)
                        }
                        .frame(width: size, height: size)
                    }
                    .buttonStyle(.plain)
                    .scaleEffect(isPopped ? 1.6 : 1)
                    .opacity(isPopped ? 0 : 1)
                    .animation(.easeOut(duration: 0.3), value: isPopped)
                    .offset(y: float && !reduceMotion ? (i % 2 == 0 ? -7 : 7) : 0)
                    .modifier(Shake(animatableData: CGFloat(session.bubbleShakes[i] ?? 0)))
                    .animation(.linear(duration: 0.4), value: session.bubbleShakes[i] ?? 0)
                    .hint(session.showHint && isTarget && !isPopped, corner: size / 2)
                    .disabled(isPopped)
                    .accessibilityLabel("Bubble \(round.bubbles[i])")
                }
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { float = true }
        }
    }
}

// MARK: - Memory Match

struct MemoryGame: View {
    let round: Round
    @ObservedObject var session: GameSession
    let big: Bool

    var body: some View {
        let count = round.cards.count
        let columns = count <= 6 ? 3 : 4
        let width: CGFloat = big ? 180 : (columns == 3 ? 100 : 78)
        let hintPair = session.showHint ? session.memoryHintPair : []
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(width), spacing: 12), count: columns), spacing: 18) {
            ForEach(round.cards.indices, id: \.self) { i in
                MemoryCardView(card: round.cards[i],
                               open: session.faceUp.contains(i) || session.matched.contains(i) || hintPair.contains(i),
                               matched: session.matched.contains(i),
                               // Early places label pictures so the match is purely visual.
                               labelPictures: session.region.id < 3,
                               width: width)
                    .onTapGesture { session.tapCard(i) }
                    .accessibilityAddTraits(.isButton)
            }
        }
    }
}

struct MemoryCardView: View {
    let card: MemoryCard
    let open: Bool
    let matched: Bool
    let labelPictures: Bool
    let width: CGFloat

    var body: some View {
        let height = width * 1.25
        ZStack {
            if open {
                TileFace(color: matched ? Palette.grass : Palette.skyDeep, corner: 18) {
                    VStack(spacing: 2) {
                        if card.isPicture {
                            Text(card.word.emoji).font(.system(size: width * 0.5))
                            if labelPictures {
                                Text(card.word.text)
                                    .font(.kid(width * 0.2))
                                    .foregroundStyle(Palette.ink.opacity(0.7))
                            }
                        } else {
                            Text(card.word.text)
                                .font(.kid(width * 0.32))
                                .foregroundStyle(Palette.ink)
                                .minimumScaleFactor(0.6)
                                .lineLimit(1)
                        }
                    }
                    .frame(width: width, height: height)
                }
            } else {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(LinearGradient(colors: [Palette.berry, Palette.skyDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white, lineWidth: 4))
                    .overlay(Image(systemName: "star.fill").font(.system(size: width * 0.3)).foregroundStyle(.white.opacity(0.85)))
                    .frame(width: width, height: height)
                    .shadow(color: .black.opacity(0.15), radius: 4, y: 4)
            }
        }
        .rotation3DEffect(.degrees(open ? 0 : 180), axis: (x: 0, y: 1, z: 0))
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: open)
        .scaleEffect(matched ? 0.94 : 1)
        .accessibilityLabel(open ? (card.isPicture ? "Picture of \(card.word.text)" : "Word \(card.word.text)") : "Face-down card")
    }
}

// MARK: - Word Houses (word families)

struct FamiliesGame: View {
    let round: Round
    @ObservedObject var session: GameSession
    let big: Bool

    @State private var zones: [Int: CGRect] = [:]
    private let houseColors = [Palette.coral, Palette.teal]

    var body: some View {
        let tile: CGFloat = big ? 170 : 100
        let hint = session.showHint ? session.familyHint : nil
        VStack(spacing: big ? 34 : 24) {
            HStack(spacing: big ? 40 : 18) {
                ForEach(round.houses.indices, id: \.self) { h in
                    HouseView(ending: round.houses[h],
                              color: houseColors[h % houseColors.count],
                              words: round.sortWords.indices.filter { session.sorted[$0] == h }.map { round.sortWords[$0] },
                              big: big)
                        .dropZone(h)
                        .onTapGesture { session.tapHouse(h) }
                        .hint(hint?.house == h, corner: 20)
                        .accessibilityLabel("House for words ending in \(round.houses[h])")
                        .accessibilityAddTraits(.isButton)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.fixed(tile), spacing: 14), count: 3), spacing: 20) {
                ForEach(round.sortWords.indices, id: \.self) { i in
                    let word = round.sortWords[i]
                    let placed = session.sorted[i] != nil
                    let selected = session.selectedWord == i
                    DraggableTile(enabled: !placed,
                                  onTap: { session.selectWord(i) },
                                  onDrop: { point in
                                      if let h = zones.first(where: { $0.value.contains(point) })?.key {
                                          session.place(word: i, inHouse: h)
                                      }
                                  }) {
                        TileFace(color: selected ? Palette.sun : Palette.skyDeep, fill: selected ? Palette.cream : .white) {
                            VStack(spacing: 0) {
                                if session.region.id < 4 {
                                    Text(word.emoji).font(.system(size: tile * 0.3))
                                }
                                FamilyWordText(word: word,
                                               endingColor: colorFor(word, scaffold: session.region.id < 4),
                                               size: tile * 0.3)
                            }
                            .frame(width: tile, height: tile * 0.85)
                        }
                    }
                    .opacity(placed ? 0 : 1)
                    .scaleEffect(selected ? 1.08 : 1)
                    .modifier(Shake(animatableData: CGFloat(session.wordShakes[i] ?? 0)))
                    .animation(.linear(duration: 0.4), value: session.wordShakes[i] ?? 0)
                    .animation(.spring(response: 0.3), value: selected)
                    .hint(hint?.word == i && session.selectedWord == nil)
                    .accessibilityLabel("Word \(word.text)")
                }
            }
        }
        .coordinateSpace(name: "play")
        .onPreferenceChange(DropZoneKey.self) { zones = $0 }
    }

    /// In early places the ending letters wear their house's color.
    private func colorFor(_ word: Word, scaffold: Bool) -> Color {
        guard scaffold, let h = round.houses.firstIndex(of: word.family) else { return Palette.ink }
        return houseColors[h % houseColors.count]
    }
}

struct FamilyWordText: View {
    let word: Word
    let endingColor: Color
    let size: CGFloat

    var body: some View {
        HStack(spacing: 1) {
            Text(word.first).foregroundStyle(Palette.ink)
            Text(word.family).foregroundStyle(endingColor)
        }
        .font(.kid(size))
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }
}

struct HouseView: View {
    let ending: String
    let color: Color
    let words: [Word]
    let big: Bool

    var body: some View {
        let w: CGFloat = big ? 300 : 150
        VStack(spacing: 0) {
            Roof()
                .fill(color.opacity(0.95))
                .frame(width: w + 20, height: w * 0.32)
                .overlay(Roof().stroke(.white, lineWidth: 4))
            VStack(spacing: 6) {
                HStack(spacing: 2) {
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(Palette.ink.opacity(0.35), style: StrokeStyle(lineWidth: 3, dash: [6, 4]))
                        .frame(width: big ? 40 : 28, height: big ? 50 : 36)
                    Text(ending)
                        .font(.kid(big ? 54 : 38))
                        .foregroundStyle(color)
                }
                // Words already moved in.
                FlowRow(words: words, big: big)
                    .frame(minHeight: big ? 70 : 52, alignment: .top)
            }
            .padding(.vertical, 10)
            .frame(width: w)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(color, lineWidth: 5))
        }
        .shadow(color: .black.opacity(0.15), radius: 6, y: 5)
    }
}

private struct FlowRow: View {
    let words: [Word]
    let big: Bool

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: big ? 60 : 44), spacing: 4)], spacing: 4) {
            ForEach(words) { w in
                VStack(spacing: 0) {
                    Text(w.emoji).font(.system(size: big ? 26 : 18))
                    Text(w.text).font(.kid(big ? 15 : 11)).foregroundStyle(Palette.ink)
                }
                .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, 6)
        .animation(.spring(response: 0.4, dampingFraction: 0.6), value: words.count)
    }
}

struct Roof: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Word Builder

/// Drag (or tap) letter tiles onto the word. Faint ghost letters in the
/// slots let children match shapes; later places show fewer ghosts.
struct BuilderGame: View {
    let round: Round
    @ObservedObject var session: GameSession
    let big: Bool

    @State private var zones: [Int: CGRect] = [:]

    var body: some View {
        let slot: CGFloat = big ? 140 : 84
        let tile: CGFloat = big ? 130 : (round.tiles.count > 4 ? 64 : 76)
        let ghosts = session.showHint ? Set([0, 1, 2]) : session.region.ghostSlots
        let hintTile = session.showHint ? session.buildHintTile : nil
        VStack(spacing: big ? 34 : 24) {
            PictureCard(word: round.word, size: big ? 250 : 130)

            HStack(spacing: 12) {
                ForEach(0..<3, id: \.self) { i in
                    let placed = session.slots[i]
                    Text(placed ?? round.word.letters[i])
                        .font(.kid(slot * 0.62))
                        .foregroundStyle(placed != nil ? Palette.ink : Palette.ink.opacity(ghosts.contains(i) ? 0.18 : 0))
                        .frame(width: slot, height: slot * 1.1)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(.white.opacity(placed != nil ? 0.95 : 0.45))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(.white, style: StrokeStyle(lineWidth: 3, dash: placed != nil ? [] : [8, 6]))
                        )
                        .scaleEffect(placed != nil ? 1.05 : 1)
                        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: placed)
                        .dropZone(i)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Word so far: \(session.slots.map { $0 ?? "blank" }.joined(separator: ", "))")

            HStack(spacing: 12) {
                ForEach(round.tiles.indices, id: \.self) { i in
                    let used = session.usedTiles.contains(i)
                    let color = Palette.tiles[i % Palette.tiles.count]
                    DraggableTile(enabled: !used,
                                  onTap: { session.placeTile(i) },
                                  onDrop: { point in
                                      if let s = zones.first(where: { $0.value.contains(point) })?.key {
                                          session.placeTile(i, inSlot: s)
                                      }
                                  }) {
                        TileFace(color: color, corner: 18) {
                            Text(round.tiles[i])
                                .font(.kid(tile * 0.62))
                                .foregroundStyle(color)
                                .frame(width: tile, height: tile)
                        }
                    }
                    .opacity(used ? 0.12 : 1)
                    .modifier(Shake(animatableData: CGFloat(session.tileShakes[i] ?? 0)))
                    .animation(.linear(duration: 0.4), value: session.tileShakes[i] ?? 0)
                    .hint(hintTile == i, corner: 18)
                    .accessibilityLabel("Letter \(round.tiles[i])")
                    .accessibilityAddTraits(.isButton)
                }
            }
        }
        .coordinateSpace(name: "play")
        .onPreferenceChange(DropZoneKey.self) { zones = $0 }
    }
}

// MARK: - Celebrations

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
                .font(.kid(36))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(.white)
                .padding(.horizontal, 26)
                .padding(.vertical, 12)
                .background(Capsule().fill(Palette.grass))
                .overlay(Capsule().strokeBorder(.white, lineWidth: 5))
                .shadow(color: .black.opacity(0.2), radius: 8, y: 6)
                .padding(.top, 8)
                .padding(.horizontal)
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
            Color.black.opacity(0.45).ignoresSafeArea()
            ConfettiView()

            VStack(spacing: 18) {
                Text(isTreasure ? "Treasure found!" : "Hooray!")
                    .font(.kid(42))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if isTreasure {
                    Text(region.treasure)
                        .font(.system(size: 110))
                        .scaleEffect(popTreasure ? 1 : 0.2)
                        .rotationEffect(.degrees(popTreasure ? 0 : -30))
                    Text("You found the \(region.treasureName)!")
                        .font(.kid(22, weight: .bold))
                        .foregroundStyle(Palette.ink.opacity(0.8))
                        .multilineTextAlignment(.center)
                }
                HStack(spacing: 12) {
                    ForEach(0..<3, id: \.self) { i in
                        Image(systemName: i < shown ? "star.fill" : "star")
                            .font(.system(size: 52, weight: .bold))
                            .foregroundStyle(i < shown ? Palette.sun : .gray.opacity(0.4))
                            .scaleEffect(i < shown ? 1 : 0.8)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(stars) of 3 stars")

                HStack(spacing: 14) {
                    Button(action: onMap) {
                        Image(systemName: "map.fill")
                            .font(.kid(26))
                            .frame(width: 44)
                    }
                    .buttonStyle(ChunkyButtonStyle(color: Palette.skyDeep))
                    .accessibilityLabel("Back to \(region.name)")

                    Button(action: onNext) {
                        HStack(spacing: 8) {
                            Text(isTreasure ? "Map" : "Next")
                            Image(systemName: isTreasure ? "balloon.fill" : "arrow.right")
                        }
                        .font(.kid(28))
                        .lineLimit(1)
                        .fixedSize()
                    }
                    .buttonStyle(ChunkyButtonStyle(color: Palette.grass))
                }
                .padding(.top, 6)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 30)
            .frame(maxWidth: 420)
            .background(RoundedRectangle(cornerRadius: 40, style: .continuous).fill(Palette.cream))
            .overlay(RoundedRectangle(cornerRadius: 40, style: .continuous).strokeBorder(.white, lineWidth: 6))
            .shadow(color: .black.opacity(0.25), radius: 20, y: 10)
            .padding(24)
        }
        .onAppear {
            Haptics.success()
            withAnimation(.spring(response: 0.6, dampingFraction: 0.5).delay(0.2)) { popTreasure = true }
            for i in 1...max(stars, 1) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3 + Double(i) * 0.35) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.45)) { shown = i }
                }
            }
        }
    }
}
