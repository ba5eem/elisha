import SwiftUI

/// Hosts a game and moves on to the next one in the region.
struct GameHost: View {
    let regionIndex: Int
    @State private var gameIndex: Int
    @EnvironmentObject private var router: Router

    init(regionIndex: Int, gameIndex: Int) {
        self.regionIndex = regionIndex
        _gameIndex = State(initialValue: gameIndex)
    }

    var body: some View {
        GameView(regionIndex: regionIndex, gameIndex: gameIndex,
                 onExit: { router.pop() },
                 onNext: {
                     if gameIndex + 1 < Journey.gamesPerRegion {
                         gameIndex += 1
                     } else {
                         // Region finished: fly back to the map to see the next one unlock.
                         router.path = [.map]
                     }
                 })
            .id(gameIndex)
    }
}

struct GameView: View {
    let regionIndex: Int
    let gameIndex: Int
    let onExit: () -> Void
    let onNext: () -> Void

    @StateObject private var session: GameSession
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.horizontalSizeClass) private var hSize
    @State private var recorded = false

    init(regionIndex: Int, gameIndex: Int, onExit: @escaping () -> Void, onNext: @escaping () -> Void) {
        self.regionIndex = regionIndex
        self.gameIndex = gameIndex
        self.onExit = onExit
        self.onNext = onNext
        _session = StateObject(wrappedValue: GameSession(region: Journey.regions[regionIndex],
                                                         kind: GameKind.allCases[gameIndex]))
    }

    private var region: Region { session.region }
    private var big: Bool { hSize == .regular }

    var body: some View {
        ZStack {
            LinearGradient(colors: [region.top, region.bottom.opacity(0.85)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: big ? 22 : 12) {
                header
                Spacer(minLength: 0)
                RoundStage(round: session.current, session: session, big: big)
                    .id(session.index)
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                            removal: .move(edge: .leading).combined(with: .opacity)))
                Spacer(minLength: 0)
            }
            .padding()
            .animation(.spring(response: 0.55, dampingFraction: 0.85), value: session.index)

            if session.celebrating {
                CelebrationOverlay(text: session.praise)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            }

            if session.finished {
                CompletionView(region: region,
                               kind: session.kind,
                               stars: session.starsEarned,
                               onNext: onNext,
                               onMap: onExit)
                    .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: session.celebrating)
        .animation(.easeInOut, value: session.finished)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { session.startIfNeeded() }
        .onDisappear { Speaker.shared.stop() }
        .onChange(of: session.finished) { _, done in
            guard done, !recorded else { return }
            recorded = true
            progress.record(region: regionIndex, game: gameIndex, stars: session.starsEarned)
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            HStack {
                CircleIconButton(systemName: "xmark", label: "Back to \(region.name)", action: onExit)
                Spacer()
                RoundDots(total: session.rounds.count, done: session.index + (session.celebrating ? 1 : 0))
                Spacer()
                CircleIconButton(systemName: "speaker.wave.2.fill", label: "Hear it again", color: Palette.skyDeep) {
                    session.replay()
                }
            }
            HStack(spacing: 8) {
                Text(session.kind == .treasure ? region.treasure : session.kind.icon)
                Text(session.kind.title)
            }
            .font(.kid(big ? 30 : 22))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.25), radius: 2, y: 2)
        }
    }
}

struct RoundDots: View {
    let total: Int
    let done: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<total, id: \.self) { i in
                Circle()
                    .fill(i < done ? Palette.sun : .white.opacity(0.6))
                    .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                    .frame(width: 18, height: 18)
                    .scaleEffect(i == done ? 1.25 : 1)
            }
        }
        .animation(.spring, value: done)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Question \(min(done + 1, total)) of \(total)")
    }
}

/// The question area for one round.
struct RoundStage: View {
    let round: Round
    @ObservedObject var session: GameSession
    let big: Bool

    var body: some View {
        VStack(spacing: big ? 40 : 24) {
            prompt
            if round.style == .spellIt {
                SpellArea(round: round, session: session, big: big)
            } else {
                ChoiceGrid(round: round, session: session, big: big)
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var prompt: some View {
        let pictureSize: CGFloat = big ? 210 : 140
        switch round.style {
        case .soundHunt, .listenFind:
            ListenButton(size: big ? 190 : 140) { session.replay() }
        case .firstSound:
            PictureWithFrame(word: round.word, hidden: 0, revealed: session.celebrating, size: pictureSize, big: big) { session.sayCurrentWord() }
        case .lastSound:
            PictureWithFrame(word: round.word, hidden: 2, revealed: session.celebrating, size: pictureSize, big: big) { session.sayCurrentWord() }
        case .middleSound:
            PictureWithFrame(word: round.word, hidden: 1, revealed: session.celebrating, size: pictureSize, big: big) { session.sayCurrentWord() }
        case .blendIt:
            SoundButtons(word: round.word, session: session, showBlend: true, size: big ? 120 : 84)
        case .readMatch:
            SoundButtons(word: round.word, session: session, showBlend: false, size: big ? 120 : 84)
        case .pictureWord, .spellIt:
            PictureCard(word: round.word, size: pictureSize) { session.sayCurrentWord() }
        }
    }
}
