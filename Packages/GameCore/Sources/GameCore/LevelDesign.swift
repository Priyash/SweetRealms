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
    /// The first thirty stages form a deliberately paced onboarding chapter.
    /// Each stage teaches or combines a small number of ideas; the endless track
    /// remains separate so its scaling cannot distort the launch experience.
    public static let campaign: [LevelDefinition] = [
        // 1–3: learn the board and matching loop. No secondary objective pressure.
        level("Crystal Grove", "EMERALD ENCHANTMENT", 20, 1500, nil, 0, 0),
        level("Frostspire", "EMERALD ENCHANTMENT", 21, 1750, nil, 0, 0),
        level("Ember Peaks", "EMERALD ENCHANTMENT", 22, 2000, nil, 0, 0),
        // 4–5: introduce colour collection in isolation, then let it settle.
        level("Moonberry Gardens", "EMERALD ENCHANTMENT", 23, 2200, .emerald, 10, 0),
        level("Whispering Falls", "EMERALD ENCHANTMENT", 24, 2450, .ruby, 12, 0),
        // 6: teach blockers alone; 7–9 combine one learned idea at a time.
        level("Glacier Gate", "EMERALD ENCHANTMENT", 24, 2600, nil, 0, 1),
        level("Cinder Crossing", "EMERALD ENCHANTMENT", 25, 2850, .citrine, 12, 3),
        level("Starlit Orchard", "EMERALD ENCHANTMENT", 24, 2900, .emerald, 14, 0, locks: LockPattern(shape: .diamond, kinds: [.ice])),
        level("Crystal Catacombs", "EMERALD ENCHANTMENT", 25, 3150, .amethyst, 14, 1, [.moss, .ice]),
        // 10: first chapter finale. More moves offset the combined goals.
        level("Aurora Bridge", "EMERALD ENCHANTMENT", 27, 3500, .sapphire, 16, 3, [.moss]),
        // 11–14: controlled increase in collection and blocker planning.
        level("Dragon's Anvil", "CRYSTAL AURORA", 25, 3600, .ruby, 16, 1, [.chain]),
        level("Silvermoon Lake", "CRYSTAL AURORA", 25, 3750, .pearl, 18, 0, locks: LockPattern(shape: .corners, kinds: [.chain])),
        level("Thornwood Maze", "CRYSTAL AURORA", 26, 3950, .emerald, 18, 3, [.thorn]),
        level("Frost King's Hall", "CRYSTAL AURORA", 26, 4100, .sapphire, 20, 1, [.ice], locks: LockPattern(shape: .diamond, kinds: [.ice], layers: 2)),
        // 15: deliberate breathing room after a denser run.
        level("Magmaheart Forge", "CRYSTAL AURORA", 25, 3800, .citrine, 18, 0),
        // 16–19: introduce tougher blocker topology and larger collection goals.
        level("Moonfall Observatory", "CRYSTAL AURORA", 26, 4300, .amethyst, 20, 4, [.ice, .chain]),
        level("Sunken Reliquary", "CRYSTAL AURORA", 25, 4450, .ruby, 21, 3, [.moss, .thorn], locks: LockPattern(shape: .row, kinds: [.chain, .ice])),
        level("Winterglass Keep", "CRYSTAL AURORA", 26, 4600, .sapphire, 22, 4, [.ice, .thorn]),
        level("Ashen Dragonpass", "CRYSTAL AURORA", 25, 4750, .citrine, 22, 1, [.chain, .ice], locks: LockPattern(shape: .diamond, kinds: [.vine])),
        // 20: second chapter finale, challenging but with a generous move budget.
        level("Dreamweaver Glade", "CRYSTAL AURORA", 28, 5100, .emerald, 24, 4, [.thorn, .moss]),
        // 21–24: mastery through varied layouts, not just tighter move limits.
        level("Prism Caverns", "CELESTIAL KINGDOM", 26, 5200, .amethyst, 24, 3, [.honey], locks: LockPattern(shape: .diamond, kinds: [.honey])),
        level("Northstar Summit", "CELESTIAL KINGDOM", 27, 5400, .sapphire, 25, 4, [.chain, .thorn]),
        level("Phoenix Caldera", "CELESTIAL KINGDOM", 26, 5500, .ruby, 26, 4, [.thorn, .ice], locks: LockPattern(shape: .row, kinds: [.vine, .chain])),
        level("Eclipse Sanctuary", "CELESTIAL KINGDOM", 27, 5650, .pearl, 26, 1, [.honey, .ice]),
        // 25: recovery stage before the final stretch.
        level("Royal Vault", "CELESTIAL KINGDOM", 27, 5200, .citrine, 22, 0),
        // 26–29: final combinations, with difficulty coming from planning.
        level("Glacial Crown", "CELESTIAL KINGDOM", 27, 5850, .sapphire, 27, 4, [.ice, .moss], locks: LockPattern(shape: .corners, kinds: [.ice, .honey])),
        level("Inferno Throne", "CELESTIAL KINGDOM", 26, 6000, .ruby, 28, 3, [.honey, .thorn]),
        level("Celestial Conservatory", "CELESTIAL KINGDOM", 27, 6200, .emerald, 29, 4, [.moss, .chain, .thorn], locks: LockPattern(shape: .corners, kinds: [.vine, .honey])),
        level("Heart of the Kingdom", "CELESTIAL KINGDOM", 28, 6400, .amethyst, 29, 4, [.chain, .ice, .thorn]),
        // 30: launch-campaign capstone. A satisfying exam, not a grind wall.
        level("The Enchanted Crown", "CELESTIAL KINGDOM", 30, 6800, .pearl, 32, 4, [.honey, .chain, .thorn], locks: LockPattern(shape: .corners, kinds: [.chain, .ice, .honey, .vine]))
    ]

    public static func definition(for levelNumber: Int) -> LevelDefinition {
        let safeLevel = max(1, levelNumber)
        if safeLevel <= campaign.count { return campaign[safeLevel - 1] }
        let cycle = (safeLevel - campaign.count - 1) % 4
        let kind: GemKind = [.ruby, .sapphire, .emerald, .amethyst][cycle]
        return level("Endless Crown \(safeLevel)", "THE CROWN LANDS",
                     max(18, 24 - safeLevel / 40),
                     6800 + (safeLevel - campaign.count) * 220,
                     kind, 32 + cycle * 2, safeLevel % 6,
                     // Odd stages after the campaign bring the obstacles that give something back.
                     !safeLevel.isMultiple(of: 2) ? [.blossom, .crate] : [[.ice], [.chain, .ice], [.thorn], [.honey, .ice], [.moss, .thorn]][safeLevel % 5],
                     locks: safeLevel % 3 == 0 ? nil : LockPattern(shape: safeLevel.isMultiple(of: 2) ? .corners : .diamond,
                                                                   kinds: [[.chain], [.ice, .vine], [.honey]][safeLevel / 3 % 3]))
    }

    private static func level(_ name: String, _ region: String, _ moves: Int,
                              _ score: Int, _ kind: GemKind?, _ collection: Int,
                              _ layout: Int, _ kinds: [BlockerKind] = [.ice],
                              locks pattern: LockPattern? = nil) -> LevelDefinition {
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
        var blockerKinds: [GridPoint: BlockerKind] = [:]
        for (index, point) in points.enumerated() where kinds[index % kinds.count] != .ice {
            blockerKinds[GridPoint(row: point.0, column: point.1)] = kinds[index % kinds.count]
        }
        return LevelDefinition(name: name, region: region, moves: moves,
                               scoreTarget: score, collectionKind: kind,
                               collectionTarget: collection, blockers: blockers,
                               blockerKinds: blockerKinds,
                               locks: (pattern?.locks ?? [:]).filter { blockers[$0.key] == nil })
    }

    /// Where held jewels sit. Every shape leaves open lanes, so the board always plays.
    private struct LockPattern {
        enum Shape { case corners, diamond, row, columns, ring }
        let shape: Shape
        let kinds: [LockKind]
        var layers = 1

        var locks: [GridPoint: JewelLock] {
            let cells: [(Int, Int)]
            switch shape {
            case .corners: cells = [(1, 1), (1, 6), (6, 1), (6, 6)]
            case .diamond: cells = [(2, 3), (3, 5), (4, 2), (5, 4)]
            case .row: cells = [(4, 0), (4, 2), (4, 5), (4, 7)]
            case .columns: cells = [(1, 3), (3, 2), (3, 5), (4, 4), (6, 3), (6, 5)]
            case .ring: cells = [(1, 3), (1, 4), (3, 1), (4, 6), (6, 3), (6, 4)]
            }
            return Dictionary(uniqueKeysWithValues: cells.enumerated().map { index, cell in
                (GridPoint(row: cell.0, column: cell.1), JewelLock(kind: kinds[index % kinds.count], layers: layers))
            })
        }
    }
}
