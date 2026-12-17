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
    /// The first thirty stages are deliberately authored rather than repeating a single
    /// procedural template. Beyond the launch campaign, the endless track scales safely.
    public static let campaign: [LevelDefinition] = [
        level("Crystal Grove", "THE ENCHANTED KINGDOM", 22, 1900, nil, 0, 0),
        level("Frostspire", "THE FROST REALM", 24, 2300, .sapphire, 10, 1),
        level("Ember Peaks", "THE FIRE REALM", 25, 2700, nil, 0, 2),
        level("Moonberry Gardens", "THE MOONLIT WILD", 26, 3000, .emerald, 14, 3),
        level("Whispering Falls", "THE ENCHANTED KINGDOM", 25, 3150, .ruby, 12, 4),
        level("Glacier Gate", "THE FROST REALM", 24, 3400, .sapphire, 16, 5),
        level("Cinder Crossing", "THE FIRE REALM", 25, 3650, .citrine, 16, 6),
        level("Starlit Orchard", "THE MOONLIT WILD", 26, 3900, .emerald, 18, 7),
        level("Crystal Catacombs", "THE ENCHANTED KINGDOM", 25, 4200, .amethyst, 18, 8),
        level("Aurora Bridge", "THE FROST REALM", 26, 4450, .sapphire, 20, 9),
        level("Dragon's Anvil", "THE FIRE REALM", 24, 4700, .ruby, 20, 10),
        level("Silvermoon Lake", "THE MOONLIT WILD", 25, 4950, .pearl, 22, 11),
        level("Thornwood Maze", "THE ENCHANTED KINGDOM", 24, 5250, .emerald, 22, 12),
        level("Frost King's Hall", "THE FROST REALM", 25, 5500, .sapphire, 24, 13),
        level("Magmaheart Forge", "THE FIRE REALM", 24, 5800, .citrine, 24, 14),
        level("Moonfall Observatory", "THE MOONLIT WILD", 25, 6100, .amethyst, 26, 15),
        level("Sunken Reliquary", "THE ENCHANTED KINGDOM", 23, 6400, .ruby, 26, 16),
        level("Winterglass Keep", "THE FROST REALM", 24, 6700, .sapphire, 28, 17),
        level("Ashen Dragonpass", "THE FIRE REALM", 23, 7000, .citrine, 28, 18),
        level("Dreamweaver Glade", "THE MOONLIT WILD", 24, 7350, .emerald, 30, 19),
        level("Prism Caverns", "THE ENCHANTED KINGDOM", 23, 7700, .amethyst, 30, 20),
        level("Northstar Summit", "THE FROST REALM", 24, 8050, .sapphire, 32, 21),
        level("Phoenix Caldera", "THE FIRE REALM", 23, 8400, .ruby, 32, 22),
        level("Eclipse Sanctuary", "THE MOONLIT WILD", 24, 8800, .pearl, 34, 23),
        level("Royal Vault", "THE ENCHANTED KINGDOM", 22, 9200, .citrine, 36, 24),
        level("Glacial Crown", "THE FROST REALM", 23, 9600, .sapphire, 36, 25),
        level("Inferno Throne", "THE FIRE REALM", 22, 10000, .ruby, 38, 26),
        level("Celestial Conservatory", "THE MOONLIT WILD", 23, 10500, .emerald, 40, 27),
        level("Heart of the Kingdom", "THE ENCHANTED KINGDOM", 22, 11000, .amethyst, 42, 28),
        level("The Enchanted Crown", "THE ENCHANTED KINGDOM", 24, 11500, .pearl, 45, 29)
    ]

    public static func definition(for levelNumber: Int) -> LevelDefinition {
        let safeLevel = max(1, levelNumber)
        if safeLevel <= campaign.count { return campaign[safeLevel - 1] }
        let cycle = (safeLevel - campaign.count - 1) % 4
        let kind: GemKind = [.ruby, .sapphire, .emerald, .amethyst][cycle]
        return level("Endless Crown \(safeLevel)", "THE CROWN LANDS",
                     max(18, 24 - safeLevel / 40),
                     11500 + (safeLevel - campaign.count) * 350,
                     kind, 45 + cycle * 3, safeLevel % 6)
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
