import Foundation

/// A three-letter consonant-vowel-consonant word with a picture.
struct Word: Hashable, Identifiable {
    let text: String
    let emoji: String

    var id: String { text }
    var letters: [String] { text.map { String($0) } }
    var first: String { letters[0] }
    var middle: String { letters[1] }
    var last: String { letters[2] }
}

/// The curated CVC word list. Every word is decodable (no silent letters,
/// no soft c/g, no blends) and has an unambiguous emoji picture.
enum WordBank {
    static let shortA: [Word] = [
        Word(text: "cat", emoji: "🐱"),
        Word(text: "hat", emoji: "🎩"),
        Word(text: "bat", emoji: "🦇"),
        Word(text: "rat", emoji: "🐀"),
        Word(text: "man", emoji: "👨"),
        Word(text: "can", emoji: "🥫"),
        Word(text: "fan", emoji: "🪭"),
        Word(text: "pan", emoji: "🍳"),
        Word(text: "van", emoji: "🚐"),
        Word(text: "map", emoji: "🗺️"),
        Word(text: "cap", emoji: "🧢"),
        Word(text: "bag", emoji: "👜"),
        Word(text: "ram", emoji: "🐏"),
        Word(text: "ham", emoji: "🍖"),
        Word(text: "nap", emoji: "😴"),
        Word(text: "tag", emoji: "🏷️"),
        Word(text: "sad", emoji: "😢"),
    ]

    static let shortE: [Word] = [
        Word(text: "bed", emoji: "🛏️"),
        Word(text: "hen", emoji: "🐔"),
        Word(text: "pen", emoji: "🖊️"),
        Word(text: "ten", emoji: "🔟"),
        Word(text: "net", emoji: "🥅"),
        Word(text: "jet", emoji: "✈️"),
        Word(text: "red", emoji: "🔴"),
        Word(text: "web", emoji: "🕸️"),
        Word(text: "leg", emoji: "🦵"),
        Word(text: "wet", emoji: "💦"),
        Word(text: "vet", emoji: "🩺"),
    ]

    static let shortI: [Word] = [
        Word(text: "pig", emoji: "🐷"),
        Word(text: "pin", emoji: "📌"),
        Word(text: "bin", emoji: "🗑️"),
        Word(text: "fin", emoji: "🦈"),
        Word(text: "kid", emoji: "🧒"),
        Word(text: "lip", emoji: "👄"),
        Word(text: "zip", emoji: "🤐"),
        Word(text: "six", emoji: "6️⃣"),
        Word(text: "dig", emoji: "⛏️"),
        Word(text: "sit", emoji: "🪑"),
        Word(text: "kit", emoji: "🧰"),
        Word(text: "mix", emoji: "🥣"),
        Word(text: "win", emoji: "🏆"),
        Word(text: "fix", emoji: "🔧"),
    ]

    static let shortO: [Word] = [
        Word(text: "dog", emoji: "🐕"),
        Word(text: "log", emoji: "🪵"),
        Word(text: "box", emoji: "📦"),
        Word(text: "fox", emoji: "🦊"),
        Word(text: "pot", emoji: "🍲"),
        Word(text: "hot", emoji: "🔥"),
        Word(text: "mop", emoji: "🧹"),
        Word(text: "dot", emoji: "⚫"),
        Word(text: "hop", emoji: "🐇"),
        Word(text: "rod", emoji: "🎣"),
        Word(text: "cob", emoji: "🌽"),
    ]

    static let shortU: [Word] = [
        Word(text: "bus", emoji: "🚌"),
        Word(text: "sun", emoji: "☀️"),
        Word(text: "bug", emoji: "🐛"),
        Word(text: "cup", emoji: "☕"),
        Word(text: "hug", emoji: "🤗"),
        Word(text: "nut", emoji: "🥜"),
        Word(text: "tub", emoji: "🛁"),
        Word(text: "cub", emoji: "🐻"),
        Word(text: "hut", emoji: "🛖"),
        Word(text: "run", emoji: "🏃"),
        Word(text: "cut", emoji: "✂️"),
        Word(text: "bud", emoji: "🌱"),
    ]

    static let all: [Word] = shortA + shortE + shortI + shortO + shortU

    static let vowels = ["a", "e", "i", "o", "u"]
    static let consonants = ["b", "c", "d", "f", "g", "h", "j", "k", "l", "m",
                             "n", "p", "r", "s", "t", "v", "w", "x", "z"]
    static let letters = vowels + consonants
}

/// How each letter is spoken as a phonics sound (not its name), in IPA.
/// Continuous sounds are stretched ("mmm") and stop sounds get only a
/// light schwa, the way early-reading teachers model them.
enum Phonics {
    static let ipa: [String: String] = [
        "a": "æ", "b": "bə", "c": "kə", "d": "də", "e": "ɛ",
        "f": "fː", "g": "ɡə", "h": "hə", "i": "ɪ", "j": "dʒə",
        "k": "kə", "l": "lː", "m": "mː", "n": "nː", "o": "ɑ",
        "p": "pə", "q": "kwə", "r": "ɹː", "s": "sː", "t": "tə",
        "u": "ʌ", "v": "vː", "w": "wə", "x": "ks", "y": "jə", "z": "zː",
    ]

    /// Letters that make the same sound, so they must never appear as
    /// competing answers in a sound game.
    static let soundAlikes: [String: Set<String>] = [
        "c": ["k"], "k": ["c"],
    ]
}
