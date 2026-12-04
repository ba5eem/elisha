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

<p align="center">
  <img src="docs/screenshots/home.png" width="180" alt="Home screen" />
  <img src="docs/screenshots/map.png" width="180" alt="Adventure map" />
  <img src="docs/screenshots/game-0-8_hint.png" width="180" alt="Word Builder with a pointing-hand hint" />
  <img src="docs/screenshots/game-0-7.png" width="180" alt="Word Houses sorting game" />
</p>

---

## What it is

Children ride **Puff the hot-air balloon** across an adventure map of **10 places**, from Sunny Meadow to Star Castle. Each place holds **10 short games** (100 in all) that build, step by step, from hearing single sounds to reading and spelling three-letter **CVC words** like *cat*, *pig* and *sun*. Finishing a place earns a treasure for the Treasure Book and unlocks the next place on the map.

It has no sound at all, so children learn by looking, matching, dragging and building. I built it for my own kids, and I'm releasing it free on the App Store because every child deserves a reading app that respects them.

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

Every game works with **pictures, letters and touch alone**. There is no sound at all, so it's quiet in the car, at a restaurant, or at bedtime.

| Game | Skill | What the child does |
|------|-------|---------------------|
| 👯 Letter Twins | letter recognition | Sees a big **m**, taps the matching **m** |
| 🫧 Bubble Pop | letter recognition | Pops every bubble with the target letter |
| 🔍 Word Twins | whole-word visual discrimination | Finds **cat** among **cat / cap / hat** |
| 🃏 Memory Match | word–picture association | Flips cards to pair 🐷 with **pig** |
| 🧩 Missing Letter | letter position | Sees 🦊 and `f o _`, taps **x** |
| 📖 Read & Find | decoding | Reads **hen**, taps 🐔 |
| 🖼️ Picture Words | reading | Sees 🛏️, picks **bed** from look-alike words |
| 🏠 Word Houses | word families / rhyme | Drags **cat** into the **_at** house and **fan** into **_an** |
| 🧱 Word Builder | encoding / spelling | Drags or taps letter tiles onto the word for ☀️ |
| 🎁 Treasure Hunt | review | A mix of the reading and building games |

### Teaching principles

- **Scaffolded, then faded.** Early places show faint "ghost" letters to match by shape (in Missing Letter and Word Builder), color-code word endings in Word Houses, and label memory pictures. Later places remove those supports one by one.
- **Errorless learning.** A wrong tap never ends a game. The tile wiggles and dims and the child tries again. Stars (1 to 3) reward care, but every child finishes.
- **Never stuck.** After a few seconds without a tap, or two misses, a bouncing 👆 and a glow show the answer. A light-bulb button shows a hint anytime.
- **Spelling made gentle.** The Word Builder has only 3 to 5 tiles, letters can go in any order, and a dragged tile snaps into its slot. Tapping a tile works too.
- **No look-alike traps early on.** Letters children confuse (b/d/p, n/u, m/w) are never offered together until the later places, where telling them apart becomes the challenge.

## Privacy by design

Elisha qualifies for Apple's **"Data Not Collected"** privacy label:

- No network code at all. The app works in airplane mode.
- No analytics, ads, tracking, accounts, or third-party SDKs (zero dependencies).
- No sound or recordings. All art is emoji, SF Symbols, and SwiftUI shapes, so there are no licensing issues.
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
│   ├── GameSession.swift        Game state machine: answers, hints, drag & drop
│   ├── Haptics.swift            Gentle haptic feedback (the app has no sound)
│   └── ProgressStore.swift      On-device progress + unlock rules
├── Views/
│   ├── HomeView, JourneyMapView, RegionView, TreasureBookView, GrownUpArea
│   ├── Games/                   GameView, tiles, drag & drop, bubble pop, memory, word houses, builder
│   └── Components/              Theme, Puff the balloon, winding trail, confetti
└── PrivacyInfo.xcprivacy
ElishaTests/                     XCTest: word bank, generator, progress, game flow
```

- **SwiftUI only**, iOS 17+, universal (iPhone portrait, iPad any orientation).
- **Pure logic is separated from UI.** `RoundFactory` takes an injectable `RandomNumberGenerator`, so the tests generate thousands of rounds across all 100 games with a seeded generator and check that every one is valid (answer is offered, choices are unique, no look-alike letters in early places, every word has a house, spelling tiles can actually spell the word), and the tests play every game type through to the end.
- **Adaptive layout** via size classes: a 2×2 grid on iPhone, a single row of big tiles on iPad.
- **Accessibility:** VoiceOver labels on every control, Reduce Motion respected (no confetti or bobbing), huge tap targets.
- **CI:** GitHub Actions builds the app, runs the unit tests on an iOS Simulator, and screenshots every game on iPhone and iPad (published to the `ci-screenshots` branch) on every push. `scripts/screenshots.sh` does the same locally, using DEBUG-only `-route` launch arguments to open any screen directly.

## Build and run

Requirements: a Mac with **Xcode 16 or later** (the project uses Xcode's synchronized folders, so new files you add to `Elisha/` are picked up automatically).

1. `git clone https://github.com/ba5eem/elisha.git && open elisha/Elisha.xcodeproj`
2. Pick an iPhone or iPad simulator and press **⌘R**.
3. To run on your own device: select the **Elisha** target → **Signing & Capabilities** → choose your **Team**. If the bundle ID `com.ba5eem.elisha` is taken, change it to something unique.
4. Run the tests with **⌘U**.

Tip: there is no sound, so the best way to play is together. Say the letter sounds and words out loud with your child as they tap.

To regenerate the app icon: `pip install pillow && python3 scripts/make_icon.py`.

## Releasing

Step-by-step App Store and TestFlight notes (Kids category, age band, privacy label, screenshots, review notes) are in [docs/APP_STORE.md](docs/APP_STORE.md).

## License

MIT. See [LICENSE](LICENSE).
