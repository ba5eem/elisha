import Foundation

/// Runs one game: a short run of rounds with gentle, errorless feedback.
/// A wrong tap never ends the game; the child simply tries again. If the
/// child is stuck (idle, or two misses), a pointing hand shows the way.
final class GameSession: ObservableObject {
    let region: Region
    let kind: GameKind
    let rounds: [Round]

    @Published private(set) var index = 0
    @Published private(set) var mistakes = 0
    @Published private(set) var celebrating = false
    @Published private(set) var finished = false
    @Published private(set) var praise = ""
    @Published private(set) var showHint = false

    // Choice rounds
    @Published private(set) var wrong: Set<Choice> = []
    @Published private(set) var shakes: [Choice: Int] = [:]
    // Bubble pop
    @Published private(set) var popped: Set<Int> = []
    @Published private(set) var bubbleShakes: [Int: Int] = [:]
    // Memory
    @Published private(set) var faceUp: [Int] = []
    @Published private(set) var matched: Set<Int> = []
    // Families
    @Published private(set) var selectedWord: Int?
    @Published private(set) var sorted: [Int: Int] = [:]
    @Published private(set) var wordShakes: [Int: Int] = [:]
    // Builder
    @Published private(set) var slots: [String?] = [nil, nil, nil]
    @Published private(set) var usedTiles: Set<Int> = []
    @Published private(set) var tileShakes: [Int: Int] = [:]

    private var roundMistakes = 0
    private var hintWork: DispatchWorkItem?
    private var memoryLocked = false
    private let celebrateSeconds: Double
    private let hintsEnabled: Bool

    static let praises = ["Great job!", "You got it!", "Awesome!", "Super!", "Way to go!", "Yes!", "Fantastic!", "Hooray!"]

    init(region: Region, kind: GameKind, rounds: [Round]? = nil, celebrateSeconds: Double = 1.4, hintsEnabled: Bool = true) {
        self.region = region
        self.kind = kind
        self.rounds = rounds ?? RoundFactory.rounds(for: kind, in: region)
        self.celebrateSeconds = celebrateSeconds
        self.hintsEnabled = hintsEnabled
    }

    deinit { hintWork?.cancel() }

    var current: Round { rounds[index] }
    var starsEarned: Int { Self.stars(forMistakes: mistakes) }

    static func stars(forMistakes m: Int) -> Int {
        m <= 1 ? 3 : (m <= 4 ? 2 : 1)
    }

    var isLocked: Bool { celebrating || finished }

    // MARK: - Hints

    func start() { scheduleHint() }

    /// Restart the idle timer after any interaction.
    private func scheduleHint() {
        hintWork?.cancel()
        guard hintsEnabled, !isLocked else { return }
        let work = DispatchWorkItem { [weak self] in self?.showHint = true }
        hintWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + region.idleHintSeconds, execute: work)
    }

    /// The light bulb button.
    func requestHint() {
        guard !isLocked else { return }
        showHint = true
    }

    private func miss() {
        mistakes += 1
        roundMistakes += 1
        Haptics.oops()
        if roundMistakes >= 2 { showHint = true }
        scheduleHint()
    }

    private func interacted() {
        scheduleHint()
    }

    // MARK: - Choice rounds (letter twins, word twins, missing letter, read & find, picture words)

    func choose(_ choice: Choice) {
        guard !isLocked, let answer = current.answer else { return }
        if choice == answer {
            succeed()
        } else if !wrong.contains(choice) {
            wrong.insert(choice)
            shakes[choice, default: 0] += 1
            miss()
        } else {
            shakes[choice, default: 0] += 1
        }
    }

    // MARK: - Bubble pop

    func tapBubble(_ i: Int) {
        let r = current
        guard !isLocked, r.bubbles.indices.contains(i), !popped.contains(i) else { return }
        if r.bubbles[i] == r.target {
            popped.insert(i)
            Haptics.tap()
            interacted()
            if popped.count == r.bubbleTargetCount { succeed() }
        } else {
            bubbleShakes[i, default: 0] += 1
            miss()
        }
    }

    // MARK: - Memory

    func tapCard(_ i: Int) {
        let cards = current.cards
        guard !isLocked, !memoryLocked, cards.indices.contains(i),
              !matched.contains(i), !faceUp.contains(i) else { return }
        Haptics.tap()
        interacted()
        faceUp.append(i)
        guard faceUp.count == 2 else { return }
        let a = faceUp[0], b = faceUp[1]
        if cards[a].word == cards[b].word {
            matched.formUnion([a, b])
            faceUp = []
            showHint = false
            if matched.count == cards.count { succeed() }
        } else {
            // Mismatches are part of memory games, so they don't cost stars.
            memoryLocked = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
                self?.faceUp = []
                self?.memoryLocked = false
            }
        }
    }

    /// For the hint: one unmatched pair.
    var memoryHintPair: Set<Int> {
        let cards = current.cards
        guard let first = cards.indices.first(where: { !matched.contains($0) }) else { return [] }
        guard let second = cards.indices.first(where: { $0 != first && cards[$0].word == cards[first].word }) else { return [] }
        return [first, second]
    }

    // MARK: - Families

    func selectWord(_ i: Int) {
        guard !isLocked, current.sortWords.indices.contains(i), sorted[i] == nil else { return }
        Haptics.tap()
        interacted()
        selectedWord = (selectedWord == i) ? nil : i
    }

    func tapHouse(_ h: Int) {
        guard let w = selectedWord else { return }
        _ = place(word: w, inHouse: h)
    }

    /// Returns true if the word belongs in that house.
    @discardableResult
    func place(word i: Int, inHouse h: Int) -> Bool {
        let r = current
        guard !isLocked, r.sortWords.indices.contains(i), r.houses.indices.contains(h), sorted[i] == nil else { return false }
        if r.sortWords[i].family == r.houses[h] {
            sorted[i] = h
            selectedWord = nil
            showHint = false
            Haptics.tap()
            interacted()
            if sorted.count == r.sortWords.count { succeed() }
            return true
        } else {
            wordShakes[i, default: 0] += 1
            selectedWord = nil
            miss()
            return false
        }
    }

    /// For the hint: the next unsorted word and its house.
    var familyHint: (word: Int, house: Int)? {
        let r = current
        let w = selectedWord ?? r.sortWords.indices.first(where: { sorted[$0] == nil })
        guard let w, let h = r.houses.firstIndex(of: r.sortWords[w].family) else { return nil }
        return (w, h)
    }

    // MARK: - Builder

    /// Places a tile. With no slot given (a tap, or a drop on the word),
    /// the letter goes to the first empty slot that needs it.
    @discardableResult
    func placeTile(_ i: Int, inSlot slot: Int? = nil) -> Bool {
        let r = current
        guard !isLocked, r.tiles.indices.contains(i), !usedTiles.contains(i) else { return false }
        let letters = r.word.letters
        let tile = r.tiles[i]
        let target: Int?
        if let slot, slots.indices.contains(slot), slots[slot] == nil, letters[slot] == tile {
            target = slot
        } else {
            target = letters.indices.first { slots[$0] == nil && letters[$0] == tile }
        }
        guard let t = target else {
            tileShakes[i, default: 0] += 1
            miss()
            return false
        }
        slots[t] = tile
        usedTiles.insert(i)
        showHint = false
        Haptics.tap()
        interacted()
        if slots.allSatisfy({ $0 != nil }) { succeed() }
        return true
    }

    /// For the hint: the tile that fills the first empty slot.
    var buildHintTile: Int? {
        let r = current
        guard let slot = slots.indices.first(where: { slots[$0] == nil }) else { return nil }
        return r.tiles.indices.first { !usedTiles.contains($0) && r.tiles[$0] == r.word.letters[slot] }
    }

    // MARK: - Flow

    private func succeed() {
        hintWork?.cancel()
        showHint = false
        celebrating = true
        praise = Self.praises.randomElement() ?? "Great job!"
        Haptics.success()
        DispatchQueue.main.asyncAfter(deadline: .now() + celebrateSeconds) { [weak self] in
            self?.advance()
        }
    }

    func advance() {
        guard celebrating else { return }
        celebrating = false
        roundMistakes = 0
        wrong = []
        shakes = [:]
        popped = []
        bubbleShakes = [:]
        faceUp = []
        matched = []
        memoryLocked = false
        selectedWord = nil
        sorted = [:]
        wordShakes = [:]
        slots = [nil, nil, nil]
        usedTiles = []
        tileShakes = [:]
        if index + 1 < rounds.count {
            index += 1
            scheduleHint()
        } else {
            finished = true
        }
    }
}
