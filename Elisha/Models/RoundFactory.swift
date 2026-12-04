import Foundation

/// The kinds of question a child can be asked.
enum RoundStyle: CaseIterable {
    case soundHunt, firstSound, lastSound, middleSound, listenFind
    case blendIt, readMatch, pictureWord, spellIt

    /// Styles mixed together in each region's final Treasure Hunt.
    static let treasureMix: [RoundStyle] = [.listenFind, .middleSound, .readMatch, .pictureWord, .spellIt]

    /// Spoken instruction for this style.
    var instruction: String {
        switch self {
        case .soundHunt: return "Listen! Tap the letter that makes this sound."
        case .firstSound: return "What sound does it start with?"
        case .lastSound: return "What sound does it end with?"
        case .middleSound: return "What sound is in the middle?"
        case .listenFind: return "Listen! Find the picture."
        case .blendIt: return "Tap each sound. Then blend them together!"
        case .readMatch: return "Read the word. Find the picture."
        case .pictureWord: return "Which word matches the picture?"
        case .spellIt: return "Build the word!"
        }
    }
}

enum Choice: Hashable {
    case letter(String)
    case picture(Word)
    case text(Word)
}

struct Round: Identifiable {
    let id = UUID()
    let style: RoundStyle
    let word: Word
    /// The letter being asked about in letter-sound rounds.
    let targetLetter: String
    let choices: [Choice]
    /// Letter tiles for spelling rounds (word letters plus decoys).
    let tiles: [String]

    var answer: Choice? {
        switch style {
        case .soundHunt, .firstSound, .lastSound, .middleSound: return .letter(targetLetter)
        case .listenFind, .blendIt, .readMatch: return .picture(word)
        case .pictureWord: return .text(word)
        case .spellIt: return nil
        }
    }
}

/// Builds the questions for a game. Pure logic, so it is unit tested.
enum RoundFactory {
    static func rounds(for kind: GameKind, in region: Region) -> [Round] {
        var g = SystemRandomNumberGenerator()
        return rounds(for: kind, in: region, using: &g)
    }

    static func rounds<G: RandomNumberGenerator>(for kind: GameKind, in region: Region, using g: inout G) -> [Round] {
        let n = region.roundsPerGame

        var words: [Word] = []
        while words.count < n { words += region.words.shuffled(using: &g) }
        words = Array(words.prefix(n))

        var styles: [RoundStyle] = []
        if let style = kind.style {
            styles = Array(repeating: style, count: n)
        } else {
            while styles.count < n { styles += RoundStyle.treasureMix.shuffled(using: &g) }
            styles = Array(styles.prefix(n))
        }

        var result: [Round] = []
        for i in 0..<n {
            result.append(makeRound(style: styles[i], word: words[i], region: region, using: &g))
        }
        return result
    }

    static func makeRound<G: RandomNumberGenerator>(style: RoundStyle, word: Word, region: Region, using g: inout G) -> Round {
        let count = region.choiceCount
        switch style {
        case .soundHunt:
            let target = word.letters.randomElement(using: &g) ?? word.first
            return Round(style: style, word: word, targetLetter: target,
                         choices: letterChoices(answer: target, pool: WordBank.letters, count: count, using: &g),
                         tiles: [])
        case .firstSound, .lastSound:
            let target = style == .firstSound ? word.first : word.last
            return Round(style: style, word: word, targetLetter: target,
                         choices: letterChoices(answer: target, pool: WordBank.consonants, count: count, using: &g),
                         tiles: [])
        case .middleSound:
            return Round(style: style, word: word, targetLetter: word.middle,
                         choices: letterChoices(answer: word.middle, pool: WordBank.vowels, count: count, using: &g),
                         tiles: [])
        case .listenFind, .blendIt, .readMatch:
            return Round(style: style, word: word, targetLetter: "",
                         choices: wordChoices(answer: word, pool: region.words, count: count, asText: false, preferSimilar: false, using: &g),
                         tiles: [])
        case .pictureWord:
            return Round(style: style, word: word, targetLetter: "",
                         choices: wordChoices(answer: word, pool: region.words, count: count, asText: true, preferSimilar: region.id >= 4, using: &g),
                         tiles: [])
        case .spellIt:
            let decoys = decoyLetters(for: word, count: region.extraSpellTiles, using: &g)
            return Round(style: style, word: word, targetLetter: "", choices: [],
                         tiles: (word.letters + decoys).shuffled(using: &g))
        }
    }

    static func letterChoices<G: RandomNumberGenerator>(answer: String, pool: [String], count: Int, using g: inout G) -> [Choice] {
        var picked = [answer]
        for letter in pool.shuffled(using: &g) {
            if picked.count >= count { break }
            if picked.contains(letter) { continue }
            if picked.contains(where: { Phonics.soundAlikes[$0, default: []].contains(letter) }) { continue }
            picked.append(letter)
        }
        return picked.shuffled(using: &g).map { Choice.letter($0) }
    }

    static func wordChoices<G: RandomNumberGenerator>(answer: Word, pool: [Word], count: Int, asText: Bool, preferSimilar: Bool, using g: inout G) -> [Choice] {
        var candidates = pool.shuffled(using: &g) + WordBank.all.shuffled(using: &g)
        if preferSimilar {
            // Words that share letters with the answer (cat / cap / hat) make reading count.
            let regionPart = pool.shuffled(using: &g).sorted { similarity($0, answer) > similarity($1, answer) }
            candidates = regionPart + candidates
        }
        var picked = [answer]
        for w in candidates {
            if picked.count >= count { break }
            if picked.contains(where: { $0.text == w.text || $0.emoji == w.emoji }) { continue }
            picked.append(w)
        }
        return picked.shuffled(using: &g).map { asText ? Choice.text($0) : Choice.picture($0) }
    }

    static func similarity(_ a: Word, _ b: Word) -> Int {
        zip(a.letters, b.letters).filter { $0 == $1 }.count
    }

    static func decoyLetters<G: RandomNumberGenerator>(for word: Word, count: Int, using g: inout G) -> [String] {
        guard count > 0 else { return [] }
        let banned = Set(word.letters).union(word.letters.flatMap { Phonics.soundAlikes[$0, default: []] })
        return Array(WordBank.letters.filter { !banned.contains($0) }.shuffled(using: &g).prefix(count))
    }
}
