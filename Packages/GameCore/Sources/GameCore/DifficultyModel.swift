import Foundation

/// Difficulty and par as arithmetic on the finished layout. The constants were measured with
/// `LevelForge calibrate`, which plays plain boards and boards with one kind of obstacle.
public enum DifficultyModel {
    // MARK: Yields, measured per move of the simulated average player

    /// Jewels cleared per move on a full board, by number of colours.
    static let clearedPerMove: [Int: Double] = [4: 36.3, 5: 18.7, 6: 12.2]
    /// Points per move, by number of colours. Long cascades multiply, so this climbs faster.
    static let scorePerMove: [Int: Double] = [4: 13_700, 5: 3_100, 6: 1_340]
    /// How much more often a goal colour is taken than chance would have it.
    static let goalFocus = 1.06
    /// Work in one obstacle of each kind, counted in single layers of ice.
    static func effort(_ kind: BlockerKind) -> Double {
        switch kind {
        case .ice: return 1.0
        case .honey: return 1.0
        case .thorn: return 0.7
        case .blossom: return 0.25
        case .crate: return 0.45
        case .moss: return 2.4
        case .chain: return 1.3
        }
    }
    static func effort(_ kind: LockKind) -> Double {
        switch kind {
        case .ice: return 0.8
        case .honey: return 1.6
        case .vine: return 1.1
        case .chain: return 2.1
        }
    }

    // MARK: Parts

    public struct Parts: Equatable {
        /// Each from 0 (easy) to 1 (hard).
        public let area, entropy, obstacles, goals, cascades: Double
        public var score: Double {
            let sum = 0.14 * area + 0.16 * entropy + 0.38 * obstacles + 0.20 * goals + 0.12 * cascades
            return (min(1, sum) * 1_000).rounded() / 1_000
        }
    }

    public static func parts(of config: LevelConfig) -> Parts {
        let cells = BoardShape.cells(in: config.gridMask), count = Double(max(1, cells.count)), rules = config.spawnRules
        let easiest = log2(4.0) / log2(6.0)
        let blocked = Set(config.obstacles.map { GridPoint(row: $0.row, column: $0.column) } + config.heldJewels.map { GridPoint(row: $0.row, column: $0.column) })

        // Obstacles weigh more in the middle, and more when they sit on one side only.
        var load = 0.0, left = 0.0, right = 0.0
        func add(_ row: Int, _ column: Int, _ weight: Double) {
            let away = (abs(Double(row) - 3.5) + abs(Double(column) - 3.5)) / 7
            load += weight * (1.35 - 0.7 * away)
            if column < 4 { left += weight } else { right += weight }
        }
        for item in config.obstacles { add(item.row, item.column, effort(item.kind) * pow(Double(item.hits), 0.8)) }
        for item in config.heldJewels { add(item.row, item.column, effort(item.kind) * pow(Double(item.layers), 0.8)) }
        let lopsided = left + right > 0 ? abs(left - right) / (left + right) : 0

        var goal = 0.0
        if let collect = config.goal(.collect), let gem = collect.gem {
            // One means: every jewel of that colour the board holds at a time, twice over.
            goal = Double(collect.target) / (count * max(0.05, rules.share(of: gem))) / 5
        } else if let score = config.goal(.score) {
            goal = Double(score.target) / (scorePerMove(config.colorCount, area: count) * 30)
        }

        // Two jewels that meet by chance match with probability Σw²; short lanes give them fewer chances to meet.
        let total = rules.weights.reduce(0, +), meeting = rules.weights.reduce(0) { $0 + pow($1 / total, 2) }
        let chance = meeting * laneLength(cells: Set(cells).subtracting(blocked)) / 8
        return Parts(area: clamp((64 - count) / 24), entropy: clamp((rules.entropy - easiest) / (1 - easiest)),
                     obstacles: clamp(load * (1 + 0.3 * lopsided) / count / 0.34), goals: clamp(goal), cascades: clamp((0.25 - chance) / 0.17))
    }

    /// Average length of an unbroken row or column of open cells, weighted by cell.
    static func laneLength(cells: Set<GridPoint>) -> Double {
        guard !cells.isEmpty else { return 0 }
        var sum = 0.0
        for point in cells {
            for (dr, dc) in [(0, 1), (1, 0)] {
                var run = 1
                for way in [-1, 1] {
                    var next = GridPoint(row: point.row + dr * way, column: point.column + dc * way)
                    while cells.contains(next) { run += 1; next = GridPoint(row: next.row + dr * way, column: next.column + dc * way) }
                }
                sum += Double(run)
            }
        }
        return sum / Double(cells.count * 2)
    }

    // MARK: Par

    static func scorePerMove(_ colors: Int, area: Double) -> Double { (scorePerMove[colors] ?? 1_340) * pow(area / 64, areaExponent * 1.7) }
    static let areaExponent = 0.80

    /// Moves the average simulated player needs for each goal on its own, and for all of them together.
    /// Goals are worked on side by side, so the longest one counts most: a cubic mean, not a sum.
    public static func parMoves(for config: LevelConfig) -> Double {
        let count = Double(BoardShape.cells(in: config.gridMask).count), rules = config.spawnRules
        let blocked = Double(config.obstacles.count) * 0.6 + Double(config.heldJewels.count) * 0.4
        let open = max(20, count - blocked), reach = pow(open / 64, areaExponent)
        var needs: [Double] = []
        if let score = config.goal(.score) { needs.append(Double(score.target) / scorePerMove(config.colorCount, area: open)) }
        if let collect = config.goal(.collect), let gem = collect.gem {
            needs.append(Double(collect.target) / ((clearedPerMove[config.colorCount] ?? 12.2) * reach * rules.share(of: gem) * goalFocus))
        }
        let work = config.obstacles.reduce(0) { $0 + effort($1.kind) * pow(Double($1.hits), 0.8) } + config.heldJewels.reduce(0) { $0 + effort($1.kind) * pow(Double($1.layers), 0.8) }
        if work > 0 { needs.append(obstacleBase + obstacleRate * work / reach) }
        let par = pow(needs.reduce(0) { $0 + pow($1, 3) }, 1.0 / 3)
        return (par * 10).rounded() / 10
    }
    /// The last obstacle is always the slowest: a fixed part, then a rate.
    static let obstacleBase = 1.5, obstacleRate = 0.62

    /// Generous on easy levels, nothing to spare at a wall.
    public static func buffer(for difficulty: Double) -> Double { 0.46 - 0.60 * difficulty }

    public static func moves(par: Double, difficulty: Double) -> Int {
        min(DifficultyCurve.allowedMoves.upperBound, max(DifficultyCurve.allowedMoves.lowerBound, Int((par * (1 + buffer(for: difficulty))).rounded(.up))))
    }

    private static func clamp(_ value: Double) -> Double { min(1, max(0, value)) }
}

// MARK: - Calibration

public extension DifficultyModel {
    /// Plays plain boards for the yields, and boards with one kind of obstacle for the efforts.
    static func calibration(runs: Int) -> [String] {
        func level(_ colors: Int, _ shape: BoardShape, _ mechanic: Mechanic?, _ count: Int) -> LevelConfig {
            var level = LevelGenerator.make(level: 1)
            level.shape = shape
            level.gridMask = shape.rows
            level.colorCount = colors
            level.spawnWeights = Dictionary(uniqueKeysWithValues: GemKind.allCases.prefix(colors).map { ("\($0)", 1.0) })
            level.objectives = [LevelGoal(type: .score, target: 1)]
            let spots = [(2, 2), (2, 5), (5, 2), (5, 5), (3, 0), (3, 7), (0, 3), (7, 4), (4, 1), (4, 6), (1, 0), (6, 7)].prefix(count)
            if let kind = mechanic?.blocker { level.obstacles = spots.map { PlacedObstacle(row: $0.0, column: $0.1, kind: kind, hits: mechanic?.hitPoints ?? 1) } }
            if let kind = mechanic?.lock { level.heldJewels = spots.map { PlacedLock(row: $0.0, column: $0.1, kind: kind, layers: 1) } }
            return level
        }
        var lines: [String] = []
        for colors in 4...6 {
            for shape in [BoardShape.square, .gemstone, .crystal] {
                var plain = level(colors, shape, nil, 0)
                plain.objectives = [LevelGoal(type: .score, target: 9_999_999), LevelGoal(type: .collect, gem: .ruby, target: 9_999)]
                var score = 0, taken = 0, goal = 0
                let moves = 20
                for attempt in 0..<runs {
                    let tally = LevelValidator.tally(plain, attempt: attempt, moves: moves)
                    score += tally.score; taken += tally.cleared; goal += tally.goal
                }
                let n = Double(runs * moves)
                lines.append("colours \(colors) \(shape.rawValue) cells \(shape.cells.count): cleared \(Double(taken) / n) score \(Double(score) / n) goal \(Double(goal) / n) focus \(Double(goal) / Double(max(1, taken)) * Double(colors))")
            }
        }
        for mechanic in Mechanic.allCases where mechanic.isObstacle {
            let medians = [4, 8, 12].map { count -> Int in
                let solved = LevelValidator.sample(level(6, .square, mechanic, count), runs: runs, moves: 60, pity: nil).map { $0.solvedAt ?? 61 }.sorted()
                return solved[solved.count / 2]
            }
            lines.append("\(mechanic.rawValue): median moves for 4, 8, 12 = \(medians)")
        }
        return lines
    }
}

extension LevelValidator {
    static func tally(_ level: LevelConfig, attempt: Int, moves: Int) -> (score: Int, cleared: Int, goal: Int) {
        var totals = (score: 0, cleared: 0, goal: 0)
        _ = play(level, attempt: attempt, moves: moves, pity: nil) { result in
            totals.score += result.score
            totals.cleared += result.collected.values.reduce(0, +)
            totals.goal += result.collected[.ruby] ?? 0
        }
        return totals
    }
}
