import GameCore

/// Help the player can buy with coins during a level.
enum Booster: String, CaseIterable, Identifiable {
    case hammer, blast, rockets, wand, swarm, gift, prism, shuffle

    var id: String { rawValue }

    /// True when the player picks a jewel; the others act on the whole board.
    var needsTarget: Bool {
        switch self {
        case .hammer, .blast, .rockets, .wand: return true
        case .swarm, .gift, .prism, .shuffle: return false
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
        case .shuffle: return "SwirlOrb"
        }
    }

    var cost: Int {
        switch self {
        case .shuffle: return 60
        case .hammer: return 90
        case .blast: return 130
        case .rockets: return 150
        case .prism: return 160
        case .swarm: return 180
        case .gift: return 200
        case .wand: return 240
        }
    }

    static let packSize = 3
    var packCost: Int { cost * 5 / 2 }
}
