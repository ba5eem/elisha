import XCTest
@testable import Elisha

/// Deterministic random numbers so tests are repeatable.
struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

final class WordBankTests: XCTestCase {
    func testEveryWordIsConsonantVowelConsonant() {
        let vowels = Set(WordBank.vowels)
        for word in WordBank.all {
            XCTAssertEqual(word.letters.count, 3, word.text)
            XCTAssertFalse(vowels.contains(word.first), word.text)
            XCTAssertTrue(vowels.contains(word.middle), word.text)
            XCTAssertFalse(vowels.contains(word.last), word.text)
        }
    }

    func testWordsAndPicturesAreUnique() {
        XCTAssertEqual(Set(WordBank.all.map(\.text)).count, WordBank.all.count)
        XCTAssertEqual(Set(WordBank.all.map(\.emoji)).count, WordBank.all.count)
    }

    func testLookAlikesAreSymmetricEnoughToFilter() {
        XCTAssertTrue(Letters.areLookAlikes("b", "d"))
        XCTAssertTrue(Letters.areLookAlikes("d", "b"))
        XCTAssertFalse(Letters.areLookAlikes("c", "t"))
    }
}

final class JourneyTests: XCTestCase {
    func testAtLeastTenRegionsWithTenGamesEach() {
        XCTAssertGreaterThanOrEqual(Journey.regions.count, 10)
        XCTAssertGreaterThanOrEqual(Journey.gamesPerRegion, 10)
        XCTAssertEqual(Journey.regions.map(\.id), Array(0..<Journey.regions.count))
    }

    func testEveryRegionHasEnoughWords() {
        for region in Journey.regions {
            XCTAssertGreaterThanOrEqual(region.words.count, region.choiceCount + 2, region.name)
        }
    }

    func testEveryRegionHasTwoWordFamilies() {
        for region in Journey.regions {
            XCTAssertGreaterThanOrEqual(Families.groups(in: region.words).count, 2, region.name)
        }
    }

    func testNoGameNeedsSound() {
        // The revamp removed speech entirely; every game is visual.
        XCTAssertEqual(GameKind.allCases.count, 10)
        XCTAssertNil(GameKind.treasure.style)
    }
}

final class RoundFactoryTests: XCTestCase {
    func testEveryGameInEveryRegionProducesValidRounds() {
        var g = SeededGenerator(state: 42)
        for region in Journey.regions {
            for kind in GameKind.allCases {
                for _ in 0..<20 {
                    let rounds = RoundFactory.rounds(for: kind, in: region, using: &g)
                    XCTAssertEqual(rounds.count, region.rounds(for: kind.style))
                    for round in rounds {
                        assertValid(round, region: region)
                    }
                }
            }
        }
    }

    private func assertValid(_ round: Round, region: Region, file: StaticString = #filePath, line: UInt = #line) {
        switch round.style {
        case .build:
            XCTAssertTrue(region.words.contains(round.word), file: file, line: line)
            XCTAssertEqual(round.tiles.count, 3 + region.extraBuildTiles, file: file, line: line)
            var remaining = round.tiles
            for letter in round.word.letters {
                guard let i = remaining.firstIndex(of: letter) else {
                    return XCTFail("missing tile \(letter) for \(round.word.text)", file: file, line: line)
                }
                remaining.remove(at: i)
            }
        case .bubblePop:
            XCTAssertGreaterThanOrEqual(round.bubbleTargetCount, 3, file: file, line: line)
            XCTAssertGreaterThan(round.bubbles.count, round.bubbleTargetCount, file: file, line: line)
            if !region.allowLookAlikes {
                for b in round.bubbles where b != round.target {
                    XCTAssertFalse(Letters.areLookAlikes(b, round.target), file: file, line: line)
                }
            }
        case .memory:
            let words = round.cards.map(\.word)
            XCTAssertEqual(round.cards.count, (region.id < 3 ? 3 : 4) * 2, file: file, line: line)
            for w in Set(words) {
                XCTAssertEqual(round.cards.filter { $0.word == w && $0.isPicture }.count, 1, file: file, line: line)
                XCTAssertEqual(round.cards.filter { $0.word == w && !$0.isPicture }.count, 1, file: file, line: line)
            }
        case .families:
            XCTAssertEqual(round.houses.count, 2, file: file, line: line)
            XCTAssertNotEqual(round.houses[0], round.houses[1], file: file, line: line)
            XCTAssertGreaterThanOrEqual(round.sortWords.count, 4, file: file, line: line)
            for w in round.sortWords {
                XCTAssertTrue(round.houses.contains(w.family), "\(w.text) has a house", file: file, line: line)
            }
            for h in round.houses {
                XCTAssertTrue(round.sortWords.contains { $0.family == h }, "house \(h) gets a word", file: file, line: line)
            }
        case .letterTwins, .wordTwins, .missingLetter, .readFind, .pictureWord:
            XCTAssertTrue(region.words.contains(round.word), file: file, line: line)
            guard let answer = round.answer else { return XCTFail("no answer", file: file, line: line) }
            XCTAssertTrue(round.choices.contains(answer), "answer offered", file: file, line: line)
            XCTAssertEqual(Set(round.choices).count, round.choices.count, "choices unique", file: file, line: line)
            XCTAssertEqual(round.choices.count, region.choiceCount, file: file, line: line)
            if round.style == .missingLetter {
                XCTAssertEqual(round.word.letters[round.hidden], round.target, file: file, line: line)
            }
            let letters = round.choices.compactMap { c -> String? in
                if case .letter(let l) = c { return l } else { return nil }
            }
            if !region.allowLookAlikes {
                for a in letters { for b in letters where a != b {
                    XCTAssertFalse(Letters.areLookAlikes(a, b), "look-alikes \(letters)", file: file, line: line)
                } }
            }
            let pictures = round.choices.compactMap { c -> String? in
                switch c {
                case .picture(let w), .text(let w): return w.emoji
                case .letter: return nil
                }
            }
            XCTAssertEqual(Set(pictures).count, pictures.count, file: file, line: line)
        }
    }

    func testTreasureHuntMixesStyles() {
        var g = SeededGenerator(state: 7)
        let rounds = RoundFactory.rounds(for: .treasure, in: Journey.regions[5], using: &g)
        XCTAssertGreaterThan(Set(rounds.map(\.style)).count, 1)
    }
}

final class ProgressStoreTests: XCTestCase {
    private func makeStore() -> ProgressStore {
        let defaults = UserDefaults(suiteName: "ElishaTests-\(UUID().uuidString)")!
        return ProgressStore(defaults: defaults)
    }

    func testOnlyFirstGameIsUnlockedAtStart() {
        let store = makeStore()
        XCTAssertTrue(store.isUnlocked(region: 0, game: 0))
        XCTAssertFalse(store.isUnlocked(region: 0, game: 1))
        XCTAssertFalse(store.isUnlocked(region: 1))
        XCTAssertEqual(store.currentRegion, 0)
    }

    func testFinishingARegionUnlocksTheNext() {
        let store = makeStore()
        for g in 0..<Journey.gamesPerRegion {
            XCTAssertTrue(store.isUnlocked(region: 0, game: g))
            store.record(region: 0, game: g, stars: 2)
        }
        XCTAssertTrue(store.isRegionComplete(0))
        XCTAssertTrue(store.isUnlocked(region: 1))
        XCTAssertEqual(store.currentRegion, 1)
        XCTAssertEqual(store.totalStars(region: 0), Journey.gamesPerRegion * 2)
    }

    func testBestStarsAreKept() {
        let store = makeStore()
        store.record(region: 0, game: 0, stars: 3)
        store.record(region: 0, game: 0, stars: 1)
        XCTAssertEqual(store.stars(region: 0, game: 0), 3)
    }

    func testProgressPersists() {
        let defaults = UserDefaults(suiteName: "ElishaTests-\(UUID().uuidString)")!
        ProgressStore(defaults: defaults).record(region: 0, game: 0, stars: 2)
        XCTAssertEqual(ProgressStore(defaults: defaults).stars(region: 0, game: 0), 2)
    }

    func testResetClearsStars() {
        let store = makeStore()
        store.record(region: 0, game: 0, stars: 3)
        store.reset()
        XCTAssertEqual(store.totalStars, 0)
    }
}

final class GameSessionTests: XCTestCase {
    private func session(_ kind: GameKind, region: Int, seed: UInt64) -> GameSession {
        var g = SeededGenerator(state: seed)
        let r = Journey.regions[region]
        return GameSession(region: r, kind: kind, rounds: RoundFactory.rounds(for: kind, in: r, using: &g), hintsEnabled: false)
    }

    func testStarsFromMistakes() {
        XCTAssertEqual(GameSession.stars(forMistakes: 0), 3)
        XCTAssertEqual(GameSession.stars(forMistakes: 1), 3)
        XCTAssertEqual(GameSession.stars(forMistakes: 3), 2)
        XCTAssertEqual(GameSession.stars(forMistakes: 9), 1)
    }

    func testWrongThenRightAnswerAndHintAfterTwoMisses() {
        let s = session(.readFind, region: 4, seed: 1)
        let answer = s.current.answer!
        let wrongs = s.current.choices.filter { $0 != answer }

        s.choose(wrongs[0])
        XCTAssertEqual(s.mistakes, 1)
        XCTAssertFalse(s.showHint)
        s.choose(wrongs[0])            // same wrong tile again is not double-counted
        XCTAssertEqual(s.mistakes, 1)
        s.choose(wrongs[1])
        XCTAssertTrue(s.showHint, "two misses show the pointing hand")

        s.choose(answer)
        XCTAssertTrue(s.celebrating)
        s.advance()
        XCTAssertEqual(s.index, 1)
        XCTAssertTrue(s.wrong.isEmpty)
    }

    func testBuilderAcceptsLettersInAnyOrderAndRejectsDecoys() {
        let s = session(.build, region: 8, seed: 3)
        for _ in s.rounds {
            let r = s.current
            // A decoy never fits.
            if let decoy = r.tiles.indices.first(where: { !r.word.letters.contains(r.tiles[$0]) }) {
                XCTAssertFalse(s.placeTile(decoy))
            }
            // Place the last letter first, by dropping it on its slot.
            let lastTile = r.tiles.indices.first { r.tiles[$0] == r.word.last }!
            XCTAssertTrue(s.placeTile(lastTile, inSlot: 2))
            var used: Set<Int> = [lastTile]
            for letter in r.word.letters.dropLast() {
                let i = r.tiles.indices.first { r.tiles[$0] == letter && !used.contains($0) }!
                used.insert(i)
                XCTAssertTrue(s.placeTile(i))
            }
            XCTAssertTrue(s.celebrating)
            s.advance()
        }
        XCTAssertTrue(s.finished)
    }

    func testBubblePopNeedsEveryTarget() {
        let s = session(.bubblePop, region: 0, seed: 5)
        for _ in s.rounds {
            let r = s.current
            for i in r.bubbles.indices where r.bubbles[i] == r.target {
                XCTAssertFalse(s.celebrating)
                s.tapBubble(i)
            }
            XCTAssertTrue(s.celebrating)
            s.advance()
        }
        XCTAssertTrue(s.finished)
        XCTAssertEqual(s.starsEarned, 3)
    }

    func testFamiliesSorting() {
        let s = session(.families, region: 2, seed: 9)
        for _ in s.rounds {
            let r = s.current
            // A wrong house shakes the word and counts a miss.
            let w0 = r.sortWords[0]
            let wrongHouse = r.houses.firstIndex { $0 != w0.family }!
            XCTAssertFalse(s.place(word: 0, inHouse: wrongHouse))
            for i in r.sortWords.indices {
                s.selectWord(i)
                s.tapHouse(r.houses.firstIndex(of: r.sortWords[i].family)!)
            }
            XCTAssertTrue(s.celebrating)
            s.advance()
        }
        XCTAssertTrue(s.finished)
    }

    func testMemoryMatchFindsAllPairs() {
        let s = session(.memory, region: 5, seed: 11)
        for _ in s.rounds {
            while let pair = Optional(s.memoryHintPair), !pair.isEmpty {
                let p = pair.sorted()
                s.tapCard(p[0])
                s.tapCard(p[1])
            }
            XCTAssertTrue(s.celebrating)
            s.advance()
        }
        XCTAssertTrue(s.finished)
        XCTAssertEqual(s.mistakes, 0)
    }
}
