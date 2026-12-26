/// How well a level was won. There are two ways to shine: finish early, or finish beautifully.
/// The better of the two counts, so a careful player and a daring one can both earn three stars.
public struct StarRule: Equatable {
    /// Moves to have left.
    public var twoMoves: Int, threeMoves: Int
    /// Points at the moment the last goal is met. Nil for a level that was never measured.
    public var twoScore: Int?, threeScore: Int?

    public init(twoMoves: Int, threeMoves: Int, twoScore: Int? = nil, threeScore: Int? = nil) {
        self.twoMoves = twoMoves
        self.threeMoves = threeMoves
        self.twoScore = twoScore
        self.threeScore = threeScore
    }

    /// - Parameter movesUsed: moves played, not moves shown. Extra moves, whether bought or given
    ///   as help, finish a level but never buy a star.
    public func stars(movesUsed: Int, of budget: Int, score: Int) -> Int {
        let left = budget - movesUsed
        guard left >= 0 else { return 1 }
        if left >= threeMoves || threeScore.map({ score >= $0 }) ?? false { return 3 }
        if left >= twoMoves || twoScore.map({ score >= $0 }) ?? false { return 2 }
        return 1
    }

    /// What was missing for one star more; nil at three stars or when extra moves were needed.
    public func missing(movesUsed: Int, of budget: Int, score: Int) -> (stars: Int, moves: Int, points: Int?)? {
        let left = budget - movesUsed, earned = stars(movesUsed: movesUsed, of: budget, score: score)
        guard left >= 0, earned < 3 else { return nil }
        let needed = earned == 2 ? threeMoves : twoMoves, points = earned == 2 ? threeScore : twoScore
        return (earned + 1, needed - left, points.map { $0 - score })
    }
}

extension LevelConfig {
    /// Measured on this very level by simulated players, so three stars are possible on a wall
    /// and not free on an easy level.
    public var starRule: StarRule {
        let moves = starMoves
        return StarRule(twoMoves: moves.two, threeMoves: moves.three, twoScore: estimate?.goodScore, threeScore: estimate?.greatScore)
    }
}

/// Coins for a win. The first win pays most and every new star pays once, so going back for a
/// better result is worth it and repeating an easy level for coins is not.
public enum VictoryReward {
    public static let firstWin = 1_600, perNewStar = 300, replay = 200, realmFinale = 4_000

    public static func coins(earned stars: Int, before: Int, isFirstWin: Bool, isFinale: Bool) -> Int {
        let new = max(0, stars - before) * perNewStar
        return isFirstWin ? firstWin + new + (isFinale ? realmFinale : 0) : replay + new
    }
}
