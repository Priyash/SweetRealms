import GameCore

/// Help the player can buy with coins during a level.
enum Booster: String, CaseIterable, Identifiable {
    case hammer, rockets, blast, prism, swarm, wand, gift, crate, shuffle, key, meteor, potion

    var id: String { rawValue }

    /// True when the player picks a jewel; the others act on the whole board.
    var needsTarget: Bool {
        switch self {
        case .hammer, .blast, .rockets, .wand, .meteor: return true
        case .swarm, .gift, .prism, .shuffle, .crate, .key, .potion: return false
        }
    }

    var title: String {
        switch self {
        case .hammer: return "Hammer"
        case .blast: return "Bomb"
        case .rockets: return "Line Blaster"
        case .wand: return "Rainbow Wand"
        case .swarm: return "Butterfly Swarm"
        case .gift: return "Surprise Gift"
        case .prism: return "Color Bomb"
        case .shuffle: return "Shuffle"
        case .crate: return "Extra Moves"
        case .key: return "Golden Key"
        case .meteor: return "Meteor Shower"
        case .potion: return "Heart Potion"
        }
    }

    var detail: String {
        switch self {
        case .hammer: return "Breaks any one jewel."
        case .blast: return "Explodes a 3 × 3 area."
        case .rockets: return "Clears a row and a column."
        case .wand: return "Turns a jewel into a Color Bomb."
        case .swarm: return "Seven butterflies help where it matters."
        case .gift: return "Hides a Star, a Bomb and a Butterfly."
        case .prism: return "Clears the most common colour."
        case .shuffle: return "Mixes every free jewel."
        case .crate: return "Adds five more moves."
        case .key: return "Opens every lock and cracks every obstacle."
        case .meteor: return "Five meteors fall. You aim the first."
        case .potion: return "Starts Heartlight Overdrive at once."
        }
    }

    var artName: String {
        switch self {
        case .hammer: return "BoosterMallet"
        case .blast: return "BoosterBlast"
        case .rockets: return "BoosterRockets"
        case .wand: return "BoosterStarWand"
        case .swarm: return "BoosterSwarm"
        case .gift: return "BoosterGift"
        case .prism: return "PrismaticSurge"
        case .shuffle: return "BoosterShuffle"
        case .crate: return "BoosterCrate"
        case .key: return "BoosterKey"
        case .meteor: return "BoosterMeteor"
        case .potion: return "BoosterPotion"
        }
    }

    var cost: Int {
        switch self {
        case .shuffle: return 1_200
        case .hammer: return 1_800
        case .blast: return 2_600
        case .rockets: return 3_000
        case .prism: return 3_200
        case .crate: return 2_800
        case .swarm: return 3_600
        case .gift: return 4_000
        case .wand: return 4_800
        case .key: return 3_400
        case .meteor: return 4_400
        case .potion: return 5_000
        }
    }

    static let packSize = 3
    var packCost: Int { cost * 5 / 2 }

    static let bundle: [Booster] = [.hammer, .blast, .rockets]
    /// A quarter less than the three packs together.
    static var bundleCost: Int { bundle.reduce(0) { $0 + $1.packCost } * 3 / 4 / 100 * 100 }
}

/// What can be placed on the board from the level card, before the first move.
enum StartHelper: String, CaseIterable, Identifiable {
    case rocket, prism, star

    var id: String { rawValue }
    var title: String { self == .rocket ? "Lightning" : (self == .prism ? "Color Bomb" : "Star") }
    var artName: String { self == .rocket ? "LightningColumn" : (self == .prism ? "PrismaticSurge" : "StarCrystal") }
    /// Its card on the Power Gems page.
    var entry: String { self == .rocket ? "power.column" : (self == .prism ? "power.prism" : "power.star") }
    var power: GemPower { self == .rocket ? .column : (self == .prism ? .prism : .star) }
    var cost: Int { self == .rocket ? 1_200 : (self == .prism ? 3_200 : 2_000) }
}

/// What the Value Bundle holds. The shop card and the delivery both read it, so they cannot differ.
enum ValueBundle { static let diamonds = 750, hammers = 3, endlessHours = 3 }

extension RealmEvent.Kind {
    /// The booster that comes with the coins.
    var prize: Booster { self == .blossom ? .swarm : (self == .crystals ? .blast : .wand) }
}
