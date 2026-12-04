import SwiftUI

/// One stop on the adventure map. Each region has its own words, colors,
/// difficulty, and a treasure the child earns by finishing it.
struct Region: Identifiable {
    let id: Int
    let name: String
    let emoji: String
    let tagline: String
    let treasure: String
    let treasureName: String
    let top: Color
    let bottom: Color
    let words: [Word]

    /// Answer choices shown in picture, word and letter games.
    var choiceCount: Int { id < 3 ? 3 : 4 }
    /// Extra "decoy" letter tiles in the word builder.
    var extraBuildTiles: Int { id < 3 ? 0 : (id < 7 ? 1 : 2) }
    /// Which builder slots show a faint ghost letter to match by shape.
    var ghostSlots: Set<Int> { id < 5 ? [0, 1, 2] : (id < 8 ? [0, 2] : [0]) }
    /// Early places keep look-alike letters (b/d, n/u) apart.
    var allowLookAlikes: Bool { id >= 6 }
    /// Seconds without a tap before the pointing hand shows the answer.
    var idleHintSeconds: Double { id == 0 ? 4 : (id < 4 ? 6 : 9) }
    /// Questions per game, by game kind.
    func rounds(for style: RoundStyle?) -> Int {
        switch style {
        case .memory: return 2
        case .families, .bubblePop: return 3
        default: return id < 2 ? 4 : 5
        }
    }
    var maxStars: Int { GameKind.allCases.count * 3 }
}

enum Journey {
    static let regions: [Region] = [
        Region(id: 0, name: "Sunny Meadow", emoji: "🌼",
               tagline: "Words with a, like cat and fan",
               treasure: "🌻", treasureName: "Sunflower",
               top: Color(hex: 0xFFE66D), bottom: Color(hex: 0x7ED957),
               words: Array(WordBank.shortA.prefix(9))),
        Region(id: 1, name: "Apple Orchard", emoji: "🍎",
               tagline: "More words with a",
               treasure: "🐞", treasureName: "Ladybug",
               top: Color(hex: 0xFFC8B4), bottom: Color(hex: 0xF0626A),
               words: WordBank.shortA),
        Region(id: 2, name: "Echo Forest", emoji: "🌲",
               tagline: "Words with e, like bed and hen",
               treasure: "🦉", treasureName: "Wise Owl",
               top: Color(hex: 0xB7E4C7), bottom: Color(hex: 0x40916C),
               words: WordBank.shortE),
        Region(id: 3, name: "Whistle Hills", emoji: "⛰️",
               tagline: "Words with i, like pig and pin",
               treasure: "🪁", treasureName: "Kite",
               top: Color(hex: 0xE2CCF0), bottom: Color(hex: 0x8E7DBE),
               words: WordBank.shortI),
        Region(id: 4, name: "Otter Bay", emoji: "🌊",
               tagline: "Words with o, like dog and fox",
               treasure: "🐚", treasureName: "Seashell",
               top: Color(hex: 0xA2D2FF), bottom: Color(hex: 0x3A86FF),
               words: WordBank.shortO),
        Region(id: 5, name: "Bubble Jungle", emoji: "🌴",
               tagline: "Words with u, like bus and sun",
               treasure: "🦜", treasureName: "Parrot",
               top: Color(hex: 0xCAFFBF), bottom: Color(hex: 0x2A9D8F),
               words: WordBank.shortU),
        Region(id: 6, name: "Rainbow River", emoji: "🌈",
               tagline: "Words with a and e",
               treasure: "🐸", treasureName: "Frog",
               top: Color(hex: 0xFFC6FF), bottom: Color(hex: 0x6EC6E8),
               words: WordBank.shortA + WordBank.shortE),
        Region(id: 7, name: "Moonlit Desert", emoji: "🌙",
               tagline: "Words with i and o",
               treasure: "🐫", treasureName: "Camel",
               top: Color(hex: 0xFFD6A5), bottom: Color(hex: 0x9D4EDD),
               words: WordBank.shortI + WordBank.shortO),
        Region(id: 8, name: "Crystal Caves", emoji: "💎",
               tagline: "Words with e, i and u",
               treasure: "🐲", treasureName: "Baby Dragon",
               top: Color(hex: 0xBDE0FE), bottom: Color(hex: 0x5E60CE),
               words: WordBank.shortE + WordBank.shortI + WordBank.shortU),
        Region(id: 9, name: "Star Castle", emoji: "🏰",
               tagline: "Every vowel. You can do it!",
               treasure: "👑", treasureName: "Golden Crown",
               top: Color(hex: 0xFFF3B0), bottom: Color(hex: 0xF4A261),
               words: WordBank.all),
    ]

    static var gamesPerRegion: Int { GameKind.allCases.count }
    static var totalGames: Int { regions.count * gamesPerRegion }
}

/// The ten games inside every region, in the order a child plays them.
/// Every game works with pictures, letters and touch alone, no sound needed.
/// They build from matching letter shapes, to matching whole words, to
/// reading and finally building words.
enum GameKind: Int, CaseIterable, Identifiable {
    case letterTwins, bubblePop, wordTwins, memory, missingLetter
    case readFind, pictureWord, families, build, treasure

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .letterTwins: return "Letter Twins"
        case .bubblePop: return "Bubble Pop"
        case .wordTwins: return "Word Twins"
        case .memory: return "Memory Match"
        case .missingLetter: return "Missing Letter"
        case .readFind: return "Read & Find"
        case .pictureWord: return "Picture Words"
        case .families: return "Word Houses"
        case .build: return "Word Builder"
        case .treasure: return "Treasure Hunt"
        }
    }

    var icon: String {
        switch self {
        case .letterTwins: return "👯"
        case .bubblePop: return "🫧"
        case .wordTwins: return "🔍"
        case .memory: return "🃏"
        case .missingLetter: return "🧩"
        case .readFind: return "📖"
        case .pictureWord: return "🖼️"
        case .families: return "🏠"
        case .build: return "🧱"
        case .treasure: return "🎁"
        }
    }

    /// The single round style this game uses, or nil for the mixed review.
    var style: RoundStyle? {
        switch self {
        case .letterTwins: return .letterTwins
        case .bubblePop: return .bubblePop
        case .wordTwins: return .wordTwins
        case .memory: return .memory
        case .missingLetter: return .missingLetter
        case .readFind: return .readFind
        case .pictureWord: return .pictureWord
        case .families: return .families
        case .build: return .build
        case .treasure: return nil
        }
    }
}
