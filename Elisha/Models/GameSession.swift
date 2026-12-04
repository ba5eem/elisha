import Foundation

/// Runs one game: a short run of rounds, with gentle, errorless feedback.
/// A wrong tap never ends the game; the child simply tries again.
final class GameSession: ObservableObject {
    let region: Region
    let kind: GameKind
    let rounds: [Round]

    @Published private(set) var index = 0
    @Published private(set) var mistakes = 0
    @Published private(set) var celebrating = false
    @Published private(set) var finished = false
    @Published private(set) var praise = ""
    @Published private(set) var wrong: Set<Choice> = []
    @Published private(set) var shakes: [Choice: Int] = [:]
    @Published private(set) var placed: [String] = []
    @Published private(set) var usedTiles: Set<Int> = []
    @Published private(set) var tileShakes: [Int: Int] = [:]
    @Published private(set) var heardSounds: Set<Int> = []

    private let speaker: Speaker
    private var started = false
    private let celebrateSeconds: Double

    static let praises = ["Great job!", "You got it!", "Awesome!", "Super!", "Way to go!", "Yes!", "Fantastic!", "Hooray!"]
    static let tryAgain = ["Try again!", "Oops! Try again.", "Almost! Try another one."]

    init(region: Region, kind: GameKind, rounds: [Round]? = nil, speaker: Speaker = .shared, celebrateSeconds: Double = 1.9) {
        self.region = region
        self.kind = kind
        self.rounds = rounds ?? RoundFactory.rounds(for: kind, in: region)
        self.speaker = speaker
        self.celebrateSeconds = celebrateSeconds
    }

    var current: Round { rounds[index] }

    var starsEarned: Int { Self.stars(forMistakes: mistakes) }

    static func stars(forMistakes m: Int) -> Int {
        m <= 1 ? 3 : (m <= 4 ? 2 : 1)
    }

    // MARK: - Flow

    func startIfNeeded() {
        guard !started else { return }
        started = true
        speaker.say(kind == .treasure ? "Treasure hunt! Show what you know!" : current.style.instruction)
        if kind == .treasure { speaker.say(current.style.instruction, interrupt: false) }
        prompt(interrupt: false)
    }

    /// Speaks the question for the current round.
    private func prompt(interrupt: Bool) {
        let r = current
        switch r.style {
        case .soundHunt:
            speaker.sayLetterSound(r.targetLetter, interrupt: interrupt)
        case .firstSound, .lastSound, .middleSound, .listenFind, .spellIt:
            speaker.say(r.word.text, interrupt: interrupt)
        case .blendIt, .readMatch, .pictureWord:
            if interrupt { speaker.stop() }
        }
    }

    /// The big "hear it again" button.
    func replay() {
        let r = current
        switch r.style {
        case .blendIt:
            speaker.sounds(r.word)
        case .readMatch, .pictureWord:
            speaker.say(r.style.instruction)
        default:
            prompt(interrupt: true)
        }
    }

    func choose(_ choice: Choice) {
        guard !celebrating, !finished, let answer = current.answer else { return }
        if choice == answer {
            succeed()
        } else {
            mistakes += 1
            wrong.insert(choice)
            shakes[choice, default: 0] += 1
            Haptics.oops()
            speaker.say(Self.tryAgain.randomElement() ?? "Try again!")
            prompt(interrupt: false)
        }
    }

    func tapSound(_ i: Int) {
        let letters = current.word.letters
        guard letters.indices.contains(i) else { return }
        heardSounds.insert(i)
        Haptics.tap()
        speaker.sayLetterSound(letters[i])
    }

    func blendCurrent() {
        heardSounds = Set(current.word.letters.indices)
        speaker.blend(current.word)
    }

    func sayCurrentWord() {
        speaker.say(current.word.text)
    }

    func tapTile(_ i: Int) {
        let r = current
        guard !celebrating, !finished, r.style == .spellIt,
              r.tiles.indices.contains(i), !usedTiles.contains(i) else { return }
        let letters = r.word.letters
        guard placed.count < letters.count else { return }
        let tile = r.tiles[i]
        if tile == letters[placed.count] {
            placed.append(tile)
            usedTiles.insert(i)
            Haptics.tap()
            if placed.count == letters.count {
                succeed()
            } else {
                speaker.sayLetterSound(tile)
            }
        } else {
            mistakes += 1
            tileShakes[i, default: 0] += 1
            Haptics.oops()
            speaker.say("Hmm, try another letter.")
        }
    }

    private func succeed() {
        celebrating = true
        praise = Self.praises.randomElement() ?? "Great job!"
        Haptics.success()
        let r = current
        var delay = celebrateSeconds
        switch r.style {
        case .soundHunt:
            speaker.say(praise)
            speaker.sayLetterSound(r.targetLetter, interrupt: false)
        case .spellIt, .blendIt, .readMatch:
            speaker.blend(r.word)
            speaker.say(praise, interrupt: false)
            delay += 1.2
        default:
            speaker.say(praise)
            speaker.say(r.word.text, interrupt: false)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            self?.advance()
        }
    }

    func advance() {
        guard celebrating else { return }
        celebrating = false
        wrong = []
        shakes = [:]
        placed = []
        usedTiles = []
        tileShakes = [:]
        heardSounds = []
        if index + 1 < rounds.count {
            index += 1
            if kind == .treasure { speaker.say(current.style.instruction, interrupt: false) }
            prompt(interrupt: false)
        } else {
            finished = true
        }
    }
}
