import Foundation

public struct LevelDefinition {
    public let name: String
    public let region: String
    public let moves: Int
    public let scoreTarget: Int
    public let collectionKind: GemKind?
    public let collectionTarget: Int
    public let blockers: [GridPoint: Int]
    public var blockerKinds: [GridPoint: BlockerKind] = [:]
    /// Jewels that start the level held in place.
    public var locks: [GridPoint: JewelLock] = [:]
    /// The data this level was read from.
    public var config: LevelConfig

    public var role: LevelRole { config.role }
    public var shape: BoardShape { config.shape }

    /// The board of a given try: outline, colours and obstacles as designed.
    public func makeEngine(attempt: Int = 0) -> GameEngine { makeEngine(seed: config.seed(forAttempt: attempt)) }
    public func makeEngine(seed: UInt64) -> GameEngine {
        GameEngine(blockers: blockers, kinds: blockerKinds, locks: locks, voids: config.voids, spawn: config.spawnRules, seed: seed)
    }

    public var featuredLock: LockKind? {
        LockKind.allCases.first { kind in locks.values.contains { $0.kind == kind } }
    }

    /// The obstacle a player meets here, for goals and first-time hints.
    public var featuredBlocker: BlockerKind? {
        guard !blockers.isEmpty else { return nil }
        return BlockerKind.allCases.first { blockerKinds.values.contains($0) } ?? .ice
    }

    public var objectiveDescription: String {
        var parts = ["Score \(scoreTarget.formatted())"]
        if let collectionKind, collectionTarget > 0 {
            parts.append("Collect \(collectionTarget) \(collectionKind)")
        }
        if !blockers.isEmpty { parts.append("Clear \(blockers.count) \(blockerKinds.isEmpty ? "crystal locks" : "obstacles")") }
        if !locks.isEmpty { parts.append("Free \(locks.count) jewels") }
        return parts.joined(separator: "  •  ")
    }
}

public enum LevelDesign {
    /// The levels in play. The app replaces this once, at launch, before the first level opens.
    public private(set) static var catalog = LevelCatalog.bundled
    public private(set) static var campaign: [LevelDefinition] = catalog.levels.prefix(DifficultyCurve.campaignLength).map { LevelDefinition($0) }

    /// Puts another checked catalogue in place, for A/B tests and corrections from a server.
    public static func use(_ catalog: LevelCatalog) {
        self.catalog = catalog
        campaign = catalog.levels.prefix(DifficultyCurve.campaignLength).map { LevelDefinition($0) }
    }

    /// Levels come from the catalogue. After its end they return in new colours, with new boards,
    /// so even level 500 has been measured.
    public static func definition(for levelNumber: Int) -> LevelDefinition {
        let level = max(1, levelNumber)
        return level <= campaign.count ? campaign[level - 1] : LevelDefinition(config(for: level))
    }

    /// The level's own data: its part in the chapter, what it introduces, how it was measured.
    public static func config(for levelNumber: Int) -> LevelConfig {
        let level = max(1, levelNumber)
        return level <= catalog.levels.count ? catalog.levels[level - 1] : LevelGenerator.encore(of: catalog, level: level)
    }
}
