import Foundation

public struct LevelDefinition {
    public let name: String
    public let region: String
    public let moves: Int
    public let scoreTarget: Int
    public let collectionKind: GemKind?
    public let collectionTarget: Int
    public let blockers: [GridPoint: Int]

    public var objectiveDescription: String {
        var parts = ["Score \(scoreTarget.formatted())"]
        if let collectionKind, collectionTarget > 0 {
            parts.append("Collect \(collectionTarget) \(collectionKind)")
        }
        if !blockers.isEmpty { parts.append("Break \(blockers.count) crystal locks") }
        return parts.joined(separator: "  •  ")
    }
}

public enum LevelDesign {
    /// The first thirty stages form a deliberately paced onboarding chapter.
    /// Each stage teaches or combines a small number of ideas; the endless track
    /// remains separate so its scaling cannot distort the launch experience.
    public static let campaign: [LevelDefinition] = [
        // 1–3: learn the board and matching loop. No secondary objective pressure.
        level("Crystal Grove", "THE ENCHANTED KINGDOM", 20, 1500, nil, 0, 0),
        level("Frostspire", "THE FROST REALM", 21, 1750, nil, 0, 0),
        level("Ember Peaks", "THE FIRE REALM", 22, 2000, nil, 0, 0),
        // 4–5: introduce colour collection in isolation, then let it settle.
        level("Moonberry Gardens", "THE MOONLIT WILD", 23, 2200, .emerald, 10, 0),
        level("Whispering Falls", "THE ENCHANTED KINGDOM", 24, 2450, .ruby, 12, 0),
        // 6: teach blockers alone; 7–9 combine one learned idea at a time.
        level("Glacier Gate", "THE FROST REALM", 24, 2600, nil, 0, 1),
        level("Cinder Crossing", "THE FIRE REALM", 25, 2850, .citrine, 12, 3),
        level("Starlit Orchard", "THE MOONLIT WILD", 24, 2900, .emerald, 14, 0),
        level("Crystal Catacombs", "THE ENCHANTED KINGDOM", 25, 3150, .amethyst, 14, 1),
        // 10: first chapter finale. More moves offset the combined goals.
        level("Aurora Bridge", "THE FROST REALM", 27, 3500, .sapphire, 16, 3),
        // 11–14: controlled increase in collection and blocker planning.
        level("Dragon's Anvil", "THE FIRE REALM", 25, 3600, .ruby, 16, 1),
        level("Silvermoon Lake", "THE MOONLIT WILD", 25, 3750, .pearl, 18, 0),
        level("Thornwood Maze", "THE ENCHANTED KINGDOM", 26, 3950, .emerald, 18, 3),
        level("Frost King's Hall", "THE FROST REALM", 26, 4100, .sapphire, 20, 1),
        // 15: deliberate breathing room after a denser run.
        level("Magmaheart Forge", "THE FIRE REALM", 25, 3800, .citrine, 18, 0),
        // 16–19: introduce tougher blocker topology and larger collection goals.
        level("Moonfall Observatory", "THE MOONLIT WILD", 26, 4300, .amethyst, 20, 4),
        level("Sunken Reliquary", "THE ENCHANTED KINGDOM", 25, 4450, .ruby, 21, 3),
        level("Winterglass Keep", "THE FROST REALM", 26, 4600, .sapphire, 22, 4),
        level("Ashen Dragonpass", "THE FIRE REALM", 25, 4750, .citrine, 22, 1),
        // 20: second chapter finale, challenging but with a generous move budget.
        level("Dreamweaver Glade", "THE MOONLIT WILD", 28, 5100, .emerald, 24, 4),
        // 21–24: mastery through varied layouts, not just tighter move limits.
        level("Prism Caverns", "THE ENCHANTED KINGDOM", 26, 5200, .amethyst, 24, 3),
        level("Northstar Summit", "THE FROST REALM", 27, 5400, .sapphire, 25, 4),
        level("Phoenix Caldera", "THE FIRE REALM", 26, 5500, .ruby, 26, 4),
        level("Eclipse Sanctuary", "THE MOONLIT WILD", 27, 5650, .pearl, 26, 1),
        // 25: recovery stage before the final stretch.
        level("Royal Vault", "THE ENCHANTED KINGDOM", 27, 5200, .citrine, 22, 0),
        // 26–29: final combinations, with difficulty coming from planning.
        level("Glacial Crown", "THE FROST REALM", 27, 5850, .sapphire, 27, 4),
        level("Inferno Throne", "THE FIRE REALM", 26, 6000, .ruby, 28, 3),
        level("Celestial Conservatory", "THE MOONLIT WILD", 27, 6200, .emerald, 29, 4),
        level("Heart of the Kingdom", "THE ENCHANTED KINGDOM", 28, 6400, .amethyst, 29, 4),
        // 30: launch-campaign capstone. A satisfying exam, not a grind wall.
        level("The Enchanted Crown", "THE ENCHANTED KINGDOM", 30, 6800, .pearl, 32, 4)
    ]

    public static func definition(for levelNumber: Int) -> LevelDefinition {
        let safeLevel = max(1, levelNumber)
        if safeLevel <= campaign.count { return campaign[safeLevel - 1] }
        let cycle = (safeLevel - campaign.count - 1) % 4
        let kind: GemKind = [.ruby, .sapphire, .emerald, .amethyst][cycle]
        return level("Endless Crown \(safeLevel)", "THE CROWN LANDS",
                     max(18, 24 - safeLevel / 40),
                     6800 + (safeLevel - campaign.count) * 220,
                     kind, 32 + cycle * 2, safeLevel % 6)
    }

    private static func level(_ name: String, _ region: String, _ moves: Int,
                              _ score: Int, _ kind: GemKind?, _ collection: Int,
                              _ layout: Int) -> LevelDefinition {
        let points: [(Int, Int, Int)]
        switch layout % 6 {
        case 0: points = []
        case 1: points = [(2, 2, 1), (2, 5, 1), (5, 2, 1), (5, 5, 1)]
        case 2: points = [(1, 1, 2), (1, 6, 2), (3, 3, 2), (3, 4, 2), (6, 1, 2), (6, 6, 2)]
        case 3: points = [(2, 1, 1), (2, 6, 1), (5, 1, 1), (5, 6, 1)]
        case 4: points = [(1, 2, 2), (1, 5, 2), (3, 1, 1), (3, 6, 1), (5, 2, 2), (5, 5, 2)]
        default: points = [(0, 3, 1), (2, 0, 1), (2, 7, 1), (5, 0, 1), (5, 7, 1), (7, 4, 1)]
        }
        let blockers = Dictionary(uniqueKeysWithValues: points.map {
            (GridPoint(row: $0.0, column: $0.1), $0.2)
        })
        return LevelDefinition(name: name, region: region, moves: moves,
                               scoreTarget: score, collectionKind: kind,
                               collectionTarget: collection, blockers: blockers)
    }
}
