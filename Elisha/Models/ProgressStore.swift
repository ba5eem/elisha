import Foundation

/// Everything the app remembers. Stored only in UserDefaults on this device.
struct SavedProgress: Codable, Equatable {
    /// "region-game" -> best stars (1...3). Missing means not played yet.
    var stars: [String: Int] = [:]
    var unlockAll = false
    var slowSpeech = false
}

final class ProgressStore: ObservableObject {
    @Published var saved: SavedProgress {
        didSet {
            persist()
            Speaker.shared.slow = saved.slowSpeech
        }
    }

    private let defaults: UserDefaults
    private static let storageKey = "elisha.progress.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode(SavedProgress.self, from: data) {
            saved = decoded
        } else {
            saved = SavedProgress()
        }
        Speaker.shared.slow = saved.slowSpeech
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(saved) {
            defaults.set(data, forKey: Self.storageKey)
        }
    }

    static func key(_ region: Int, _ game: Int) -> String { "\(region)-\(game)" }

    func stars(region: Int, game: Int) -> Int {
        saved.stars[Self.key(region, game)] ?? 0
    }

    func record(region: Int, game: Int, stars: Int) {
        let k = Self.key(region, game)
        let best = max(saved.stars[k] ?? 0, min(max(stars, 1), 3))
        if saved.stars[k] != best { saved.stars[k] = best }
    }

    func isComplete(region: Int, game: Int) -> Bool { stars(region: region, game: game) > 0 }

    func isRegionComplete(_ region: Int) -> Bool {
        (0..<Journey.gamesPerRegion).allSatisfy { isComplete(region: region, game: $0) }
    }

    func isUnlocked(region: Int) -> Bool {
        saved.unlockAll || region == 0 || isRegionComplete(region - 1)
    }

    func isUnlocked(region: Int, game: Int) -> Bool {
        guard isUnlocked(region: region) else { return false }
        return saved.unlockAll || game == 0 || isComplete(region: region, game: game - 1)
    }

    func totalStars(region: Int) -> Int {
        (0..<Journey.gamesPerRegion).reduce(0) { $0 + stars(region: region, game: $1) }
    }

    var totalStars: Int { Journey.regions.reduce(0) { $0 + totalStars(region: $1.id) } }

    var regionsComplete: Int { Journey.regions.filter { isRegionComplete($0.id) }.count }

    var isJourneyComplete: Bool { regionsComplete == Journey.regions.count }

    /// Where the balloon sits on the map: the first unlocked, unfinished region.
    var currentRegion: Int {
        Journey.regions.first { isUnlocked(region: $0.id) && !isRegionComplete($0.id) }?.id
            ?? Journey.regions.count - 1
    }

    /// The first unfinished game in a region.
    func nextGame(region: Int) -> Int {
        (0..<Journey.gamesPerRegion).first { !isComplete(region: region, game: $0) } ?? 0
    }

    func reset() {
        saved = SavedProgress(slowSpeech: saved.slowSpeech)
    }
}
