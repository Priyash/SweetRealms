import GameCore

/// Help the player can buy with coins during a level.
enum Booster: String, CaseIterable, Identifiable {
    case hammer, rockets, blast, prism, swarm, wand, gift, crate, shuffle

    var id: String { rawValue }

    /// True when the player picks a jewel; the others act on the whole board.
    var needsTarget: Bool {
        switch self {
        case .hammer, .blast, .rockets, .wand: return true
        case .swarm, .gift, .prism, .shuffle, .crate: return false
        }
    }

    var title: String {
        switch self {
        case .hammer: return "Hammer"
        case .blast: return "Blast Bomb"
        case .rockets: return "Twin Rockets"
        case .wand: return "Magic Wand"
        case .swarm: return "Butterfly Swarm"
        case .gift: return "Surprise Gift"
        case .prism: return "Prism"
        case .shuffle: return "Shuffle"
        case .crate: return "Moves Crate"
        }
    }

    var detail: String {
        switch self {
        case .hammer: return "Breaks any one jewel."
        case .blast: return "Explodes a 3 × 3 area."
        case .rockets: return "Clears a row and a column."
        case .wand: return "Turns a jewel into a Prism."
        case .swarm: return "Seven butterflies help where it matters."
        case .gift: return "Hides three power-ups on the board."
        case .prism: return "Clears the most common colour."
        case .shuffle: return "Mixes every free jewel."
        case .crate: return "Adds five more moves."
        }
    }

    var artName: String {
        switch self {
        case .hammer: return "BoosterMallet"
        case .blast: return "BoosterBlast"
        case .rockets: return "BoosterRockets"
        case .wand: return "BoosterStarWand"
        case .swarm: return "ButterflyJewel"
        case .gift: return "BoosterGift"
        case .prism: return "PrismaticSurge"
        case .shuffle: return "BoosterShuffle"
        case .crate: return "BoosterCrate"
        }
    }

    var cost: Int {
        switch self {
        case .shuffle: return 60
        case .hammer: return 90
        case .blast: return 130
        case .rockets: return 150
        case .prism: return 160
        case .crate: return 140
        case .swarm: return 180
        case .gift: return 200
        case .wand: return 240
        }
    }

    static let packSize = 3
    var packCost: Int { cost * 5 / 2 }

    static let bundle: [Booster] = [.hammer, .blast, .rockets]
    /// A quarter less than the three packs together.
    static var bundleCost: Int { bundle.reduce(0) { $0 + $1.packCost } * 3 / 4 / 5 * 5 }
}

/// What can be placed on the board from the level card, before the first move.
enum StartHelper: String, CaseIterable, Identifiable {
    case rocket, prism, star

    var id: String { rawValue }
    var title: String { self == .rocket ? "Rocket" : (self == .prism ? "Prism" : "Star") }
    var artName: String { self == .rocket ? "RocketVertical" : (self == .prism ? "PrismaticSurge" : "StarCrystal") }
    var power: GemPower { self == .rocket ? .column : (self == .prism ? .prism : .star) }
    var cost: Int { self == .rocket ? 60 : (self == .prism ? 160 : 100) }
}

extension RealmEvent.Kind {
    /// The booster that comes with the coins.
    var prize: Booster { self == .blossom ? .swarm : (self == .crystals ? .blast : .wand) }
}
