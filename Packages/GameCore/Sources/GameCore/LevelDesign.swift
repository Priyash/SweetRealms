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
    public static func definition(for level: Int) -> LevelDefinition {
        switch level {
        case 1:
            return LevelDefinition(name: "Crystal Grove", region: "THE ENCHANTED KINGDOM", moves: 22,
                                   scoreTarget: 1900, collectionKind: nil, collectionTarget: 0, blockers: [:])
        case 2:
            return LevelDefinition(name: "Frostspire", region: "THE FROST REALM", moves: 24,
                                   scoreTarget: 2300, collectionKind: .sapphire, collectionTarget: 10,
                                   blockers: [GridPoint(row: 2, column: 2): 1, GridPoint(row: 2, column: 5): 1,
                                              GridPoint(row: 5, column: 2): 1, GridPoint(row: 5, column: 5): 1])
        case 3:
            return LevelDefinition(name: "Ember Peaks", region: "THE FIRE REALM", moves: 25,
                                   scoreTarget: 2700, collectionKind: nil, collectionTarget: 0,
                                   blockers: [GridPoint(row: 1, column: 1): 2, GridPoint(row: 1, column: 6): 2,
                                              GridPoint(row: 3, column: 3): 2, GridPoint(row: 3, column: 4): 2,
                                              GridPoint(row: 6, column: 1): 2, GridPoint(row: 6, column: 6): 2])
        case 4:
            return LevelDefinition(name: "Moonberry Gardens", region: "THE MOONLIT WILD", moves: 26,
                                   scoreTarget: 3000, collectionKind: .emerald, collectionTarget: 14,
                                   blockers: [GridPoint(row: 2, column: 1): 1, GridPoint(row: 2, column: 6): 1,
                                              GridPoint(row: 5, column: 1): 1, GridPoint(row: 5, column: 6): 1])
        default:
            let cycle = (level - 5) % 3
            let kind: GemKind? = cycle == 0 ? .ruby : (cycle == 1 ? .amethyst : .citrine)
            let blockers: [GridPoint: Int] = [
                GridPoint(row: 1, column: 2): 2, GridPoint(row: 1, column: 5): 2,
                GridPoint(row: 3, column: 1): 1, GridPoint(row: 3, column: 6): 1,
                GridPoint(row: 5, column: 2): 2, GridPoint(row: 5, column: 5): 2
            ]
            return LevelDefinition(name: "Royal Citadel", region: "THE CROWN LANDS",
                                   moves: max(20, 28 - level / 12), scoreTarget: 3200 + (level - 5) * 350,
                                   collectionKind: kind, collectionTarget: 12 + cycle * 2, blockers: blockers)
        }
    }
}
