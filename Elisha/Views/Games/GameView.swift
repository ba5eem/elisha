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
    @State private var started = false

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

            VStack(spacing: big ? 18 : 10) {
                header
                Spacer(minLength: 0)
                if !session.finished {
                    RoundStage(round: session.current, session: session, big: big)
                        .id(session.index)
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                removal: .move(edge: .leading).combined(with: .opacity)))
                }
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
        .onAppear {
            guard !started else { return }
            started = true
            session.start()
            #if DEBUG
            if DebugLaunch.showHint {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { session.requestHint() }
            }
            #endif
        }
        .onChange(of: session.finished) { _, done in
            guard done, !recorded else { return }
            recorded = true
            progress.record(region: regionIndex, game: gameIndex, stars: session.starsEarned)
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            HStack {
                CircleIconButton(systemName: "xmark", label: "Back to \(region.name)", action: onExit)
                Spacer()
                RoundDots(total: session.rounds.count, done: session.index + (session.celebrating || session.finished ? 1 : 0))
                Spacer()
                CircleIconButton(systemName: "lightbulb.fill", label: "Show me a hint", color: Palette.orange) {
                    session.requestHint()
                }
            }
            VStack(spacing: 2) {
                HStack(spacing: 8) {
                    Text(session.kind == .treasure ? region.treasure : session.kind.icon)
                    Text(session.kind.title)
                }
                .font(.kid(big ? 30 : 22))
                .foregroundStyle(Palette.ink)
                Text(session.current.style.instruction)
                    .font(.kid(big ? 18 : 14, weight: .semibold))
                    .foregroundStyle(Palette.ink.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.white.opacity(0.85)))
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

/// The play area for one round.
struct RoundStage: View {
    let round: Round
    @ObservedObject var session: GameSession
    let big: Bool

    var body: some View {
        Group {
            switch round.style {
            case .letterTwins:
                VStack(spacing: big ? 40 : 26) {
                    LetterCard(letter: round.target, size: big ? 250 : 140)
                    ChoiceGrid(round: round, session: session, big: big)
                }
            case .wordTwins:
                VStack(spacing: big ? 40 : 26) {
                    WordCard(word: round.word, big: big)
                    ChoiceGrid(round: round, session: session, big: big)
                }
            case .readFind:
                VStack(spacing: big ? 40 : 26) {
                    WordCard(word: round.word, big: big)
                    ChoiceGrid(round: round, session: session, big: big)
                }
            case .pictureWord:
                VStack(spacing: big ? 40 : 26) {
                    PictureCard(word: round.word, size: big ? 270 : 150)
                    ChoiceGrid(round: round, session: session, big: big)
                }
            case .missingLetter:
                VStack(spacing: big ? 34 : 22) {
                    MissingLetterPrompt(round: round, session: session, big: big)
                    ChoiceGrid(round: round, session: session, big: big)
                }
            case .bubblePop:
                BubblePopGame(round: round, session: session, big: big)
            case .memory:
                MemoryGame(round: round, session: session, big: big)
            case .families:
                FamiliesGame(round: round, session: session, big: big)
            case .build:
                BuilderGame(round: round, session: session, big: big)
            }
        }
        .frame(maxWidth: .infinity)
    }
}
