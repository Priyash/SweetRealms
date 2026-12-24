import Foundation

/// Which jewels fall into a level and how often. Fewer colours mean more lucky cascades;
/// a lighter weight makes one colour scarce without removing it.
public struct SpawnRules: Codable, Equatable {
    public let kinds: [GemKind]
    /// Parallel to `kinds`. Only the proportions matter.
    public let weights: [Double]

    public static let standard = SpawnRules(kinds: GemKind.allCases)

    public init(kinds: [GemKind], weights: [Double]? = nil) {
        let unique = kinds.reduce(into: [GemKind]()) { if !$0.contains($1) { $0.append($1) } }
        self.kinds = unique.isEmpty ? GemKind.allCases : unique
        let given = weights ?? []
        self.weights = given.count == self.kinds.count && given.allSatisfy { $0 > 0 && $0.isFinite } ? given : Array(repeating: 1, count: self.kinds.count)
    }

    private var isEven: Bool { weights.allSatisfy { $0 == weights[0] } }

    /// 0 when one colour is certain, 1 when all six are equally likely.
    public var entropy: Double {
        let total = weights.reduce(0, +)
        return weights.reduce(0) { $0 - $1 / total * log2($1 / total) } / log2(Double(GemKind.allCases.count))
    }

    public func share(of kind: GemKind) -> Double {
        kinds.firstIndex(of: kind).map { weights[$0] / weights.reduce(0, +) } ?? 0
    }

    func draw<G: RandomNumberGenerator>(from options: [GemKind], pity: PityBoost? = nil, using generator: inout G) -> GemKind {
        let options = options.isEmpty ? kinds : options
        // Even odds use the original draw, so boards made before weights existed replay exactly.
        if isEven, pity == nil { return options.randomElement(using: &generator) ?? .ruby }
        let odds = options.map { kind in (kinds.firstIndex(of: kind).map { weights[$0] } ?? 1) * (pity?.kind == kind ? pity?.factor ?? 1 : 1) }
        var mark = Double.random(in: 0..<odds.reduce(0, +), using: &generator)
        for (kind, weight) in zip(options, odds) {
            mark -= weight
            if mark < 0 { return kind }
        }
        return options[options.count - 1]
    }
}

public struct PityBoost: Codable, Equatable {
    public let kind: GemKind
    public let factor: Double
}

/// Two soft guardrails against bad luck. They only change the odds of what falls next; they
/// never plant a match, and a level can still be lost.
public struct PityRule: Codable, Equatable {
    /// Active when this many moves are left and the goal colour is still needed.
    public var movesLeft = 3
    public var lastMovesFactor = 1.8
    /// A drought: no more than this many jewels of the goal colour on the board.
    public var drought = 4
    public var droughtFactor = 1.6

    public init() {}

    public func boost(for kind: GemKind?, remaining: Int, movesLeft left: Int, board: [[Gem?]]) -> PityBoost? {
        guard let kind, remaining > 0 else { return nil }
        let present = board.joined().reduce(0) { $0 + ($1?.kind == kind ? 1 : 0) }
        let factor = max(left <= movesLeft ? lastMovesFactor : 1, present <= drought ? droughtFactor : 1)
        return factor > 1 ? PityBoost(kind: kind, factor: factor) : nil
    }
}

/// What a swap visibly does.
struct SwapPreview {
    var cleared: [GemKind: Int] = [:]
    var obstacles = Set<GridPoint>()
    var locks = Set<GridPoint>()
    var created = GemPower.none
    var firesPower = false
}
