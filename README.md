<p align="center">
  <img src="Elisha/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="160" alt="Elisha app icon: a smiling hot-air balloon" />
</p>

<h1 align="center">Elisha: Word Adventure</h1>

<p align="center">
  A free, offline phonics game that teaches 4 and 5 year olds to read their first words.<br/>
  No ads. No in-app purchases. No accounts. No data collected. Ever.
</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/platform-iPhone%20%7C%20iPad-blue" />
  <img alt="Swift" src="https://img.shields.io/badge/Swift-SwiftUI-orange" />
  <img alt="iOS" src="https://img.shields.io/badge/iOS-17%2B-lightgrey" />
  <img alt="Dependencies" src="https://img.shields.io/badge/dependencies-0-brightgreen" />
  <img alt="License" src="https://img.shields.io/badge/license-MIT-green" />
</p>

---

## What it is

Children ride **Puff the hot-air balloon** across an adventure map of **10 places**, from Sunny Meadow to Star Castle. Each place holds **10 short games** (100 in all) that build, step by step, from hearing single sounds to reading and spelling three-letter **CVC words** like *cat*, *pig* and *sun*. Finishing a place earns a treasure for the Treasure Book and unlocks the next place on the map.

I built it for my own kids, and I'm releasing it free on the App Store because every child deserves a reading app that respects them.

## The journey

| # | Place | Focus |
|---|-------|-------|
| 1 | 🌼 Sunny Meadow | short **a** (-at, -an words) |
| 2 | 🍎 Apple Orchard | all short **a** words |
| 3 | 🌲 Echo Forest | short **e** |
| 4 | ⛰️ Whistle Hills | short **i** |
| 5 | 🌊 Otter Bay | short **o** |
| 6 | 🌴 Bubble Jungle | short **u** |
| 7 | 🌈 Rainbow River | **a** vs **e** |
| 8 | 🌙 Moonlit Desert | **i** vs **o** |
| 9 | 💎 Crystal Caves | **e**, **i**, **u** |
| 10 | 🏰 Star Castle | every vowel |

Difficulty also rises across the map: more answer choices, more questions per game, decoy letters in spelling, and look-alike words (*cat / cap / hat*) in reading games.

## The ten games in every place

| Game | Skill | What the child does |
|------|-------|---------------------|
| 👂 Sound Hunt | letter-sound correspondence | Hears a sound ("mmm"), taps the letter |
| 🚀 First Sound | initial phoneme | Sees 🐷 and `_ i g`, taps **p** |
| 🎯 Last Sound | final phoneme | Sees 🐱 and `c a _`, taps **t** |
| 🎈 Middle Sound | medial vowel | Sees 🚌 and `b _ s`, taps **u** |
| 🔍 Listen & Find | word recognition | Hears "fox", taps 🦊 |
| 🧩 Blend It | blending | Taps **c**, **u**, **p** to hear each sound, then *Blend!*, then picks ☕ |
| 📖 Read & Match | decoding | Reads **hen**, taps 🐔 |
| 🖼️ Picture Words | reading | Sees 🛏️, picks **bed** from look-alike words |
| 🧱 Build It | encoding / spelling | Spells **sun** with letter tiles |
| 🎁 Treasure Hunt | review | A mix of all of the above |

### Teaching principles

- **Sounds, not letter names.** Letters are spoken as phonics sounds using IPA notation fed to Apple's speech engine (so **m** is "mmm", not "em"; **a** is "æ" as in *apple*).
- **Errorless learning.** A wrong tap never ends a game. The tile wiggles and dims, the question is repeated, and the child tries again. Stars (1 to 3) reward care, but every child finishes.
- **Audio everywhere.** Every picture, letter and word can be tapped to hear it, so pre-readers are never stuck.
- **No sound-alike traps.** Answer choices never include two letters that make the same sound (like **c** and **k**).

## Privacy by design

Elisha qualifies for Apple's **"Data Not Collected"** privacy label:

- No network code at all. The app works in airplane mode.
- No analytics, ads, tracking, accounts, or third-party SDKs (zero dependencies).
- All audio is generated on device with `AVSpeechSynthesizer`. All art is emoji, SF Symbols, and SwiftUI shapes, so there are no licensing issues.
- Progress (stars per game) is a small JSON blob in `UserDefaults`, on the device only.
- Settings sit behind a **parental gate** (a multiplication question), as the Kids category requires.
- Ships with a `PrivacyInfo.xcprivacy` manifest declaring no tracking and no collected data.

See [PRIVACY.md](PRIVACY.md) for the full policy.

## Architecture

```
Elisha/
├── App/ElishaApp.swift          App entry, NavigationStack router
├── Models/
│   ├── Word.swift               Curated CVC word bank + phonics IPA table
│   ├── Journey.swift            10 regions, 10 game kinds, difficulty curve
│   ├── RoundFactory.swift       Pure, seedable question generator
│   ├── GameSession.swift        Game state machine (ObservableObject)
│   └── ProgressStore.swift      On-device progress + unlock rules
├── Audio/Speaker.swift          AVSpeechSynthesizer wrapper (words, sounds, blending)
├── Views/
│   ├── HomeView, JourneyMapView, RegionView, TreasureBookView, GrownUpArea
│   ├── Games/                   GameView + reusable tiles, spelling, celebration
│   └── Components/              Theme, Puff the balloon, winding trail, confetti
└── PrivacyInfo.xcprivacy
ElishaTests/                     XCTest: word bank, generator, progress, game flow
```

- **SwiftUI only**, iOS 17+, universal (iPhone portrait, iPad any orientation).
- **Pure logic is separated from UI.** `RoundFactory` takes an injectable `RandomNumberGenerator`, so the tests generate thousands of rounds across all 100 games with a seeded generator and check that every one is valid (answer is offered, choices are unique, no sound-alike letters, spelling tiles can actually spell the word).
- **Adaptive layout** via size classes: a 2×2 grid on iPhone, a single row of big tiles on iPad.
- **Accessibility:** VoiceOver labels on every control, Reduce Motion respected (no confetti or bobbing), huge tap targets.
- **CI:** GitHub Actions builds the app and runs the unit tests on an iOS Simulator on every push.

## Build and run

Requirements: a Mac with **Xcode 16 or later** (the project uses Xcode's synchronized folders, so new files you add to `Elisha/` are picked up automatically).

1. `git clone https://github.com/ba5eem/elisha.git && open elisha/Elisha.xcodeproj`
2. Pick an iPhone or iPad simulator and press **⌘R**.
3. To run on your own device: select the **Elisha** target → **Signing & Capabilities** → choose your **Team**. If the bundle ID `com.ba5eem.elisha` is taken, change it to something unique.
4. Run the tests with **⌘U**.

Tip: the default system voice is fine, but an **Enhanced** or **Premium** English (US) voice sounds much more natural. Download one on the device under *Settings › Accessibility › Spoken Content › Voices*; Elisha picks the best voice installed.

To regenerate the app icon: `pip install pillow && python3 scripts/make_icon.py`.

## Releasing

Step-by-step App Store and TestFlight notes (Kids category, age band, privacy label, screenshots, review notes) are in [docs/APP_STORE.md](docs/APP_STORE.md).

## License

MIT. See [LICENSE](LICENSE).
