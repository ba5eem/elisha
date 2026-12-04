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

    /// Answer choices shown in picture and letter games.
    var choiceCount: Int { id < 3 ? 3 : 4 }
    /// Extra "decoy" letter tiles in spelling games.
    var extraSpellTiles: Int { id < 3 ? 0 : (id < 6 ? 1 : 2) }
    /// Questions per game.
    var roundsPerGame: Int { id < 2 ? 4 : 5 }
    var maxStars: Int { GameKind.allCases.count * 3 }
}

enum Journey {
    static let regions: [Region] = [
        Region(id: 0, name: "Sunny Meadow", emoji: "🌼",
               tagline: "Let's learn the sound a, like in cat!",
               treasure: "🌻", treasureName: "Sunflower",
               top: Color(hex: 0xFFE66D), bottom: Color(hex: 0x7ED957),
               words: Array(WordBank.shortA.prefix(9))),
        Region(id: 1, name: "Apple Orchard", emoji: "🍎",
               tagline: "More words with a!",
               treasure: "🐞", treasureName: "Ladybug",
               top: Color(hex: 0xFFC8B4), bottom: Color(hex: 0xF0626A),
               words: WordBank.shortA),
        Region(id: 2, name: "Echo Forest", emoji: "🌲",
               tagline: "Listen for e, like in bed!",
               treasure: "🦉", treasureName: "Wise Owl",
               top: Color(hex: 0xB7E4C7), bottom: Color(hex: 0x40916C),
               words: WordBank.shortE),
        Region(id: 3, name: "Whistle Hills", emoji: "⛰️",
               tagline: "Listen for i, like in pig!",
               treasure: "🪁", treasureName: "Kite",
               top: Color(hex: 0xE2CCF0), bottom: Color(hex: 0x8E7DBE),
               words: WordBank.shortI),
        Region(id: 4, name: "Otter Bay", emoji: "🌊",
               tagline: "Listen for o, like in dog!",
               treasure: "🐚", treasureName: "Seashell",
               top: Color(hex: 0xA2D2FF), bottom: Color(hex: 0x3A86FF),
               words: WordBank.shortO),
        Region(id: 5, name: "Bubble Jungle", emoji: "🌴",
               tagline: "Listen for u, like in bus!",
               treasure: "🦜", treasureName: "Parrot",
               top: Color(hex: 0xCAFFBF), bottom: Color(hex: 0x2A9D8F),
               words: WordBank.shortU),
        Region(id: 6, name: "Rainbow River", emoji: "🌈",
               tagline: "Can you hear a and e?",
               treasure: "🐸", treasureName: "Frog",
               top: Color(hex: 0xFFC6FF), bottom: Color(hex: 0x6EC6E8),
               words: WordBank.shortA + WordBank.shortE),
        Region(id: 7, name: "Moonlit Desert", emoji: "🌙",
               tagline: "Can you hear i and o?",
               treasure: "🐫", treasureName: "Camel",
               top: Color(hex: 0xFFD6A5), bottom: Color(hex: 0x9D4EDD),
               words: WordBank.shortI + WordBank.shortO),
        Region(id: 8, name: "Crystal Caves", emoji: "💎",
               tagline: "Can you hear e, i, and u?",
               treasure: "🐲", treasureName: "Baby Dragon",
               top: Color(hex: 0xBDE0FE), bottom: Color(hex: 0x5E60CE),
               words: WordBank.shortE + WordBank.shortI + WordBank.shortU),
        Region(id: 9, name: "Star Castle", emoji: "🏰",
               tagline: "All the sounds! You can do it!",
               treasure: "👑", treasureName: "Golden Crown",
               top: Color(hex: 0xFFF3B0), bottom: Color(hex: 0xF4A261),
               words: WordBank.all),
    ]

    static var gamesPerRegion: Int { GameKind.allCases.count }
    static var totalGames: Int { regions.count * gamesPerRegion }
}

/// The ten games inside every region, in the order a child plays them.
/// Early games practice single sounds; later games blend, read and spell.
enum GameKind: Int, CaseIterable, Identifiable {
    case soundHunt, firstSound, lastSound, middleSound, listenFind
    case blendIt, readMatch, pictureWord, spellIt, treasure

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .soundHunt: return "Sound Hunt"
        case .firstSound: return "First Sound"
        case .lastSound: return "Last Sound"
        case .middleSound: return "Middle Sound"
        case .listenFind: return "Listen & Find"
        case .blendIt: return "Blend It"
        case .readMatch: return "Read & Match"
        case .pictureWord: return "Picture Words"
        case .spellIt: return "Build It"
        case .treasure: return "Treasure Hunt"
        }
    }

    var icon: String {
        switch self {
        case .soundHunt: return "👂"
        case .firstSound: return "🚀"
        case .lastSound: return "🎯"
        case .middleSound: return "🎈"
        case .listenFind: return "🔍"
        case .blendIt: return "🧩"
        case .readMatch: return "📖"
        case .pictureWord: return "🖼️"
        case .spellIt: return "🧱"
        case .treasure: return "🎁"
        }
    }

    /// The single round style this game uses, or nil for the mixed review.
    var style: RoundStyle? {
        switch self {
        case .soundHunt: return .soundHunt
        case .firstSound: return .firstSound
        case .lastSound: return .lastSound
        case .middleSound: return .middleSound
        case .listenFind: return .listenFind
        case .blendIt: return .blendIt
        case .readMatch: return .readMatch
        case .pictureWord: return .pictureWord
        case .spellIt: return .spellIt
        case .treasure: return nil
        }
    }
}
