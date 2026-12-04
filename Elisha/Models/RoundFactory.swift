import Foundation

/// The kinds of question a child can be asked. None of them need sound.
enum RoundStyle: CaseIterable {
    case letterTwins, bubblePop, wordTwins, memory, missingLetter
    case readFind, pictureWord, families, build

    /// Styles mixed together in each region's final Treasure Hunt.
    static let treasureMix: [RoundStyle] = [.wordTwins, .missingLetter, .readFind, .pictureWord, .build]

    /// Short how-to line, shown under the game title for grown-ups.
    var instruction: String {
        switch self {
        case .letterTwins: return "Find the same letter"
        case .bubblePop: return "Pop every bubble with this letter"
        case .wordTwins: return "Find the same word"
        case .memory: return "Flip cards to find each picture and its word"
        case .missingLetter: return "Which letter is missing?"
        case .readFind: return "Read the word, then find its picture"
        case .pictureWord: return "Find the word for the picture"
        case .families: return "Put each word in the house it rhymes with"
        case .build: return "Drag or tap the letters to build the word"
        }
    }
}

enum Choice: Hashable {
    case letter(String)
    case picture(Word)
    case text(Word)
}

struct MemoryCard: Identifiable, Hashable {
    let id: Int
    let word: Word
    let isPicture: Bool
}

struct Round: Identifiable {
    let id = UUID()
    let style: RoundStyle
    /// The main word of the round (the first word for memory and families).
    let word: Word
    /// Target letter for letter twins and bubble pop; the missing letter for missing-letter rounds.
    var target: String = ""
    var choices: [Choice] = []
    /// Missing-letter: index of the blank.
    var hidden: Int = 0
    /// Bubble pop: the letter in each bubble.
    var bubbles: [String] = []
    /// Memory: the face-down cards.
    var cards: [MemoryCard] = []
    /// Families: the two house endings, e.g. ["at", "an"].
    var houses: [String] = []
    /// Families: the words to sort.
    var sortWords: [Word] = []
    /// Builder: letter tiles (the word's letters plus decoys).
    var tiles: [String] = []

    var answer: Choice? {
        switch style {
        case .letterTwins, .missingLetter: return .letter(target)
        case .wordTwins, .pictureWord: return .text(word)
        case .readFind: return .picture(word)
        case .bubblePop, .memory, .families, .build: return nil
        }
    }

    var bubbleTargetCount: Int { bubbles.filter { $0 == target }.count }
}

/// Builds the questions for a game. Pure logic, so it is unit tested.
enum RoundFactory {
    static func rounds(for kind: GameKind, in region: Region) -> [Round] {
        var g = SystemRandomNumberGenerator()
        return rounds(for: kind, in: region, using: &g)
    }

    static func rounds<G: RandomNumberGenerator>(for kind: GameKind, in region: Region, using g: inout G) -> [Round] {
        let n = region.rounds(for: kind.style)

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
        case .letterTwins:
            let target = word.letters.randomElement(using: &g) ?? word.first
            return Round(style: style, word: word, target: target,
                         choices: letterChoices(answer: target, pool: WordBank.letters, count: count,
                                                allowLookAlikes: region.allowLookAlikes, using: &g))

        case .bubblePop:
            let target = word.letters.randomElement(using: &g) ?? word.first
            let targets = region.id < 3 ? 3 : 4
            let total = region.id < 3 ? 6 : 9
            let others = WordBank.letters.filter {
                $0 != target && (region.allowLookAlikes || !Letters.areLookAlikes($0, target))
            }
            var bubbles = Array(repeating: target, count: targets)
            while bubbles.count < total {
                bubbles.append(others.randomElement(using: &g) ?? "z")
            }
            return Round(style: style, word: word, target: target, bubbles: bubbles.shuffled(using: &g))

        case .wordTwins, .pictureWord:
            return Round(style: style, word: word,
                         choices: wordChoices(answer: word, pool: region.words, count: count, asText: true,
                                              preferSimilar: style == .wordTwins ? region.id >= 2 : region.id >= 4,
                                              using: &g))

        case .readFind:
            return Round(style: style, word: word,
                         choices: wordChoices(answer: word, pool: region.words, count: count, asText: false,
                                              preferSimilar: false, using: &g))

        case .missingLetter:
            // Early places blank the first or last letter; later ones the vowel too.
            let hidden = region.id < 4 ? [0, 2].randomElement(using: &g)! : Int.random(in: 0...2, using: &g)
            let target = word.letters[hidden]
            let pool = hidden == 1 ? WordBank.vowels : WordBank.consonants
            return Round(style: style, word: word, target: target,
                         choices: letterChoices(answer: target, pool: pool, count: count,
                                                allowLookAlikes: region.allowLookAlikes, using: &g),
                         hidden: hidden)

        case .memory:
            let pairs = region.id < 3 ? 3 : 4
            var picked = [word]
            for w in region.words.shuffled(using: &g) where picked.count < pairs {
                if !picked.contains(w) { picked.append(w) }
            }
            var cards: [MemoryCard] = []
            for w in picked {
                cards.append(MemoryCard(id: cards.count, word: w, isPicture: true))
                cards.append(MemoryCard(id: cards.count, word: w, isPicture: false))
            }
            return Round(style: style, word: word, cards: cards.shuffled(using: &g))

        case .families:
            let groups = Families.groups(in: region.words)
            var endings = groups.keys.sorted().shuffled(using: &g)
            // Prefer the family of this round's word so every word gets a turn.
            if let i = endings.firstIndex(of: word.family) { endings.swapAt(0, i) }
            let houses = Array(endings.prefix(2))
            let perHouse = region.id < 5 ? 2 : 3
            var sortWords: [Word] = []
            for h in houses {
                sortWords += (groups[h] ?? []).shuffled(using: &g).prefix(perHouse)
            }
            return Round(style: style, word: sortWords.first ?? word, houses: houses,
                         sortWords: sortWords.shuffled(using: &g))

        case .build:
            let decoys = decoyLetters(for: word, count: region.extraBuildTiles, using: &g)
            return Round(style: style, word: word, tiles: (word.letters + decoys).shuffled(using: &g))
        }
    }

    static func letterChoices<G: RandomNumberGenerator>(answer: String, pool: [String], count: Int, allowLookAlikes: Bool, using g: inout G) -> [Choice] {
        var picked = [answer]
        for letter in pool.shuffled(using: &g) {
            if picked.count >= count { break }
            if picked.contains(letter) { continue }
            if !allowLookAlikes && picked.contains(where: { Letters.areLookAlikes($0, letter) }) { continue }
            picked.append(letter)
        }
        return picked.shuffled(using: &g).map { Choice.letter($0) }
    }

    static func wordChoices<G: RandomNumberGenerator>(answer: Word, pool: [Word], count: Int, asText: Bool, preferSimilar: Bool, using g: inout G) -> [Choice] {
        var candidates = pool.shuffled(using: &g) + WordBank.all.shuffled(using: &g)
        if preferSimilar {
            // Words that share letters with the answer (cat / cap / hat) make reading count.
            let similar = pool.shuffled(using: &g).sorted { similarity($0, answer) > similarity($1, answer) }
            candidates = similar + candidates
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
        let banned = Set(word.letters)
        let pool = WordBank.letters.filter { l in
            !banned.contains(l) && !word.letters.contains(where: { Letters.areLookAlikes($0, l) })
        }
        return Array(pool.shuffled(using: &g).prefix(count))
    }
}
