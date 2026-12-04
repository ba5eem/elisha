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

    func testEveryLetterHasAPhonicsSound() {
        for letter in WordBank.letters {
            XCTAssertNotNil(Phonics.ipa[letter], letter)
        }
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
}

final class RoundFactoryTests: XCTestCase {
    func testEveryGameInEveryRegionProducesValidRounds() {
        var g = SeededGenerator(state: 42)
        for region in Journey.regions {
            for kind in GameKind.allCases {
                for _ in 0..<20 {
                    let rounds = RoundFactory.rounds(for: kind, in: region, using: &g)
                    XCTAssertEqual(rounds.count, region.roundsPerGame)
                    for round in rounds {
                        assertValid(round, region: region, kind: kind)
                    }
                }
            }
        }
    }

    private func assertValid(_ round: Round, region: Region, kind: GameKind, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(region.words.contains(round.word), "word from region", file: file, line: line)
        if round.style == .spellIt {
            XCTAssertEqual(round.tiles.count, 3 + region.extraSpellTiles, file: file, line: line)
            var remaining = round.tiles
            for letter in round.word.letters {
                guard let i = remaining.firstIndex(of: letter) else {
                    return XCTFail("missing tile \(letter) for \(round.word.text)", file: file, line: line)
                }
                remaining.remove(at: i)
            }
            return
        }
        guard let answer = round.answer else { return XCTFail("no answer", file: file, line: line) }
        XCTAssertTrue(round.choices.contains(answer), "answer offered", file: file, line: line)
        XCTAssertEqual(Set(round.choices).count, round.choices.count, "choices unique", file: file, line: line)
        XCTAssertEqual(round.choices.count, region.choiceCount, file: file, line: line)

        // No two choices may sound the same (c and k).
        let letters = round.choices.compactMap { c -> String? in
            if case .letter(let l) = c { return l } else { return nil }
        }
        for l in letters {
            let alikes = Phonics.soundAlikes[l, default: []]
            XCTAssertTrue(alikes.isDisjoint(with: letters), "sound-alike letters in \(letters)", file: file, line: line)
        }
        // No two pictures may be the same emoji.
        let pictures = round.choices.compactMap { c -> String? in
            switch c {
            case .picture(let w), .text(let w): return w.emoji
            case .letter: return nil
            }
        }
        XCTAssertEqual(Set(pictures).count, pictures.count, file: file, line: line)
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
    func testStarsFromMistakes() {
        XCTAssertEqual(GameSession.stars(forMistakes: 0), 3)
        XCTAssertEqual(GameSession.stars(forMistakes: 1), 3)
        XCTAssertEqual(GameSession.stars(forMistakes: 3), 2)
        XCTAssertEqual(GameSession.stars(forMistakes: 9), 1)
    }

    func testWrongThenRightAnswer() {
        let region = Journey.regions[0]
        var g = SeededGenerator(state: 1)
        let rounds = RoundFactory.rounds(for: .listenFind, in: region, using: &g)
        let session = GameSession(region: region, kind: .listenFind, rounds: rounds)
        let answer = session.current.answer!
        let wrong = session.current.choices.first { $0 != answer }!

        session.choose(wrong)
        XCTAssertEqual(session.mistakes, 1)
        XCTAssertTrue(session.wrong.contains(wrong))
        XCTAssertFalse(session.celebrating)

        session.choose(answer)
        XCTAssertTrue(session.celebrating)
        session.advance()
        XCTAssertEqual(session.index, 1)
        XCTAssertTrue(session.wrong.isEmpty)
    }

    func testSpellingInOrderFinishesTheGame() {
        let region = Journey.regions[4]
        var g = SeededGenerator(state: 3)
        let rounds = RoundFactory.rounds(for: .spellIt, in: region, using: &g)
        let session = GameSession(region: region, kind: .spellIt, rounds: rounds)
        for _ in rounds {
            let r = session.current
            var used = Set<Int>()
            for letter in r.word.letters {
                let i = r.tiles.indices.first { r.tiles[$0] == letter && !used.contains($0) }!
                used.insert(i)
                session.tapTile(i)
            }
            XCTAssertTrue(session.celebrating)
            session.advance()
        }
        XCTAssertTrue(session.finished)
        XCTAssertEqual(session.starsEarned, 3)
    }
}
