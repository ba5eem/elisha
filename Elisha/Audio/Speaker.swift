import AVFoundation
import UIKit

/// All audio in Elisha is generated on the device with the built-in speech
/// synthesizer. There are no recordings and no network requests.
final class Speaker {
    static let shared = Speaker()

    private let synth = AVSpeechSynthesizer()
    private lazy var voice: AVSpeechSynthesisVoice? = Speaker.bestVoice()
    var slow = false

    private init() {
        let session = AVAudioSession.sharedInstance()
        // .playback so lessons are audible even with the ringer switch off.
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
    }

    static func bestVoice() -> AVSpeechSynthesisVoice? {
        let english = AVSpeechSynthesisVoice.speechVoices().filter {
            $0.language == "en-US" && !$0.voiceTraits.contains(.isNoveltyVoice)
        }
        if let best = english.max(by: { $0.quality.rawValue < $1.quality.rawValue }),
           best.quality != .default {
            return best
        }
        return english.first { $0.name.contains("Samantha") }
            ?? AVSpeechSynthesisVoice(language: "en-US")
    }

    private var baseRate: Float { AVSpeechUtteranceDefaultSpeechRate * (slow ? 0.72 : 0.88) }

    private func configure(_ u: AVSpeechUtterance, rateScale: Float = 1) {
        u.voice = voice
        u.rate = baseRate * rateScale
        u.pitchMultiplier = 1.12
        u.postUtteranceDelay = 0.08
    }

    private func wordUtterance(_ text: String) -> AVSpeechUtterance {
        let u = AVSpeechUtterance(string: text)
        configure(u)
        return u
    }

    /// Speaks the phonics sound of a letter ("mmm", "ă") using IPA.
    private func soundUtterance(_ letter: String) -> AVSpeechUtterance {
        let ipa = Phonics.ipa[letter] ?? letter
        let text = NSMutableAttributedString(string: letter)
        text.addAttribute(NSAttributedString.Key(rawValue: AVSpeechSynthesisIPANotationAttribute),
                          value: ipa,
                          range: NSRange(location: 0, length: text.length))
        let u = AVSpeechUtterance(attributedString: text)
        configure(u, rateScale: 0.85)
        u.postUtteranceDelay = 0.3
        return u
    }

    func say(_ text: String, interrupt: Bool = true) {
        if interrupt { stop() }
        synth.speak(wordUtterance(text))
    }

    func sayLetterSound(_ letter: String, interrupt: Bool = true) {
        if interrupt { stop() }
        synth.speak(soundUtterance(letter))
    }

    /// "c... a... t... cat!"
    func blend(_ word: Word, interrupt: Bool = true) {
        if interrupt { stop() }
        for letter in word.letters { synth.speak(soundUtterance(letter)) }
        let whole = wordUtterance(word.text)
        whole.preUtteranceDelay = 0.15
        synth.speak(whole)
    }

    /// Sounds only, without the whole word (used as a hint).
    func sounds(_ word: Word, interrupt: Bool = true) {
        if interrupt { stop() }
        for letter in word.letters { synth.speak(soundUtterance(letter)) }
    }

    func stop() {
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
    }
}

enum Haptics {
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func oops() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func tap() { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
}
