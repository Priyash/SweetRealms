import Foundation

/// The three rare-match rewards. Every rule lives here and in `GameEngine`;
/// renderers only present the `TurnEventPhase.rareReward` events they receive.
///
/// The rewards deliberately feed each other:
/// a square makes a Heartlight Wrapped Jewel, big matches and cascades fill the
/// Prismatic Surge meter, a full meter plants power-ups on the board, and
/// chaining those power-ups starts Heartlight Overdrive.
public enum RareRewardKind: String, Codable, Equatable {
    /// A player-made 2×2 square became a Heartlight Wrapped Jewel.
    case heartlightJewel
    /// The surge meter filled and transformed jewels into power-ups.
    case prismaticSurge
    /// Three or more power-ups fired in one turn: a heart-shaped wave clears jewels, plants
    /// power gems where it passed (once per tier), and multiplies the score for a few moves.
    case heartlightOverdrive
}

public struct RareReward: Equatable {
    public let kind: RareRewardKind
    /// 1...3. Presentation intensity must follow this value.
    public let tier: Int
    /// Square cells, transformed jewels, or the activations that built the chain.
    public let points: [GridPoint]
    /// Parallel to `points` for Prismatic Surge; empty for the other rewards.
    public let powers: [GemPower]

    public init(kind: RareRewardKind, tier: Int, points: [GridPoint], powers: [GemPower] = []) {
        self.kind = kind
        self.tier = tier
        self.points = points
        self.powers = powers
    }
}

/// Tuning values. Changing one changes campaign balance: re-run
/// `RareMatchBalanceTests` and read the attached report.
public enum RareMatchRules {
    public static let surgeCapacity = 100
    /// Prevents a single lucky cascade from filling the meter on its own.
    public static let maximumSurgeChargePerTurn = 60
    public static let overdriveChainThreshold = 3
    /// A turn with this many cascades leaves a butterfly jewel behind.
    public static let butterflyCascades = 4
    public static let butterflyTargets = 3
    public static let swarmTargets = 7
    public static let meteors = 5
    public static let overdriveDuration = 3

    public static func surgeCharge(forCreated power: GemPower) -> Int {
        switch power {
        case .none: return 0
        case .row, .column: return 12
        case .bomb: return 20
        case .star: return 22
        case .butterfly: return 0
        case .heartlight: return 24
        case .prism: return 32
        case .swirl: return 36
        }
    }

    /// The second wave adds 6, the third 12, the fourth 18, and so on.
    public static func surgeCharge(forCascades cascades: Int) -> Int {
        guard cascades > 1 else { return 0 }
        return (1..<cascades).reduce(0) { $0 + $1 * 6 }
    }

    /// Later surges in the same level transform more jewels (3, 4, then 5).
    public static func surgeTransformCount(tier: Int) -> Int { 2 + min(3, max(1, tier)) }

    public static func overdriveTier(forChain chain: Int) -> Int {
        switch chain {
        case ..<overdriveChainThreshold: return 0
        case 3: return 1
        case 4...5: return 2
        default: return 3
        }
    }

    /// Tier 1 doubles score, tier 2 triples it, tier 3 quadruples it.
    public static func overdriveMultiplier(tier: Int) -> Int { 1 + min(3, max(0, tier)) }

    /// The cells Overdrive's heart of light clears. A higher tier makes a larger heart.
    public static func overdriveHeart(tier: Int) -> Set<GridPoint> {
        let rows: [String]
        switch min(3, max(1, tier)) {
        case 1: rows = ["........", "........", "..X..X..", "..XXXX..", "..XXXX..", "...XX...", "........", "........"]
        case 2: rows = ["........", ".XX..XX.", ".XXXXXX.", ".XXXXXX.", "..XXXX..", "...XX...", "........", "........"]
        default: rows = [".XX..XX.", "XXXXXXXX", "XXXXXXXX", "XXXXXXXX", ".XXXXXX.", "..XXXX..", "...XX...", "........"]
        }
        var cells = Set<GridPoint>()
        for (row, line) in rows.enumerated() {
            for (column, mark) in line.enumerated() where mark == "X" { cells.insert(GridPoint(row: row, column: column)) }
        }
        return cells
    }

    /// The power gems Overdrive leaves where its heart has passed: a Blast Gem, then a Star, then a Heartlight as well.
    public static func overdriveGifts(tier: Int) -> [GemPower] {
        Array([GemPower.bomb, .star, .heartlight].prefix(min(3, max(1, tier))))
    }
}
