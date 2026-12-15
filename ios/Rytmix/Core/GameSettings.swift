import Foundation

public final class GameSettings {
    public static let shared = GameSettings()

    public struct Best {
        public let acc: Double
        public let rank: String
    }

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let offset = "rytmix_offset"
        static let approach = "rytmix_approach"
        static let seenTutorial = "rytmix_seen_tutorial"
    }

    public var offsetMs: Double {
        get { defaults.double(forKey: Keys.offset) }
        set { defaults.set(newValue, forKey: Keys.offset) }
    }

    public var approachMs: Double {
        get {
            let v = defaults.double(forKey: Keys.approach)
            return v > 0 ? v : 750
        }
        set { defaults.set(newValue, forKey: Keys.approach) }
    }

    public var seenTutorial: Bool {
        get { defaults.bool(forKey: Keys.seenTutorial) }
        set { defaults.set(newValue, forKey: Keys.seenTutorial) }
    }

    public func best(for mapId: String) -> Best? {
        let accKey = "rytmix_best_\(mapId)_acc"
        let rankKey = "rytmix_best_\(mapId)_rank"
        guard defaults.object(forKey: accKey) != nil else { return nil }
        let acc = defaults.double(forKey: accKey)
        let rank = defaults.string(forKey: rankKey) ?? "D"
        return Best(acc: acc, rank: rank)
    }

    public func saveBest(mapId: String, acc: Double, rank: String) {
        if let old = best(for: mapId), old.acc >= acc { return }
        defaults.set(acc, forKey: "rytmix_best_\(mapId)_acc")
        defaults.set(rank, forKey: "rytmix_best_\(mapId)_rank")
    }
}