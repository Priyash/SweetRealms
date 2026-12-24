import Dispatch
import Foundation

/// Checks levels as data, and plays them with simulated players.
public enum LevelValidator {
    // MARK: Data

    public static func problems(in catalog: LevelCatalog) -> [String] {
        var found: [String] = []
        if catalog.levels.isEmpty { found.append("No levels") }
        if catalog.tuningBucket.isEmpty { found.append("No tuning bucket") }
        if !(1...3).contains(catalog.pity.lastMovesFactor) || !(1...3).contains(catalog.pity.droughtFactor) { found.append("Pity factors must lie between 1 and 3") }
        for (index, level) in catalog.levels.enumerated() {
            if level.levelId != index + 1 { found.append("Level \(index + 1) has the number \(level.levelId)") }
            found += problems(in: level).map { "Level \(level.levelId): \($0)" }
        }
        return found
    }

    public static func problems(in level: LevelConfig) -> [String] {
        var found: [String] = []
        let size = GameEngine.size
        guard level.gridMask.count == size, level.gridMask.allSatisfy({ $0.count == size && $0.allSatisfy { "X.".contains($0) } }) else { return ["the grid mask must be 8 rows of 8, X or ."] }
        // The panel behind the jewels is a picture, so an outline without one cannot be shown.
        if level.gridMask != level.shape.rows { found.append("the grid mask is not the \(level.shape.rawValue) outline") }
        let cells = Set(BoardShape.cells(in: level.gridMask))
        if cells.count < 36 { found.append("only \(cells.count) cells") }
        if !BoardShape.isConnected(level.gridMask) { found.append("the board falls apart") }
        if !(4...6).contains(level.colorCount) { found.append("\(level.colorCount) colours") }
        let names = Set(GemKind.allCases.map { "\($0)" })
        if level.spawnWeights.count != level.colorCount || !Set(level.spawnWeights.keys).isSubset(of: names) { found.append("spawn weights do not match the colour count") }
        if !level.spawnWeights.values.allSatisfy({ (0.4...2.5).contains($0) }) { found.append("a spawn weight is outside 0.4 to 2.5") }
        if !(0...1).contains(level.targetDifficulty) { found.append("target difficulty \(level.targetDifficulty)") }
        if !DifficultyCurve.allowedMoves.contains(level.moves) { found.append("\(level.moves) moves") }
        if Set(level.objectives.map(\.type)).count != level.objectives.count { found.append("the same goal twice") }
        if level.goal(.score) == nil { found.append("no score goal") }
        if level.objectives.contains(where: { $0.target <= 0 }) { found.append("an empty goal") }
        if let collect = level.goal(.collect), collect.gem.map({ level.spawnWeights["\($0)"] == nil }) ?? true { found.append("the goal colour never falls") }
        let places = level.obstacles.map { GridPoint(row: $0.row, column: $0.column) } + level.heldJewels.map { GridPoint(row: $0.row, column: $0.column) }
        if Set(places).count != places.count { found.append("two things in one cell") }
        if !Set(places).isSubset(of: cells) { found.append("an obstacle outside the board") }
        if places.count > cells.count / 3 { found.append("more than a third of the board is blocked") }
        if (level.goal(.obstacles)?.target ?? 0) != level.obstacles.count || (level.goal(.heldJewels)?.target ?? 0) != level.heldJewels.count { found.append("goals do not count the obstacles") }
        if !level.obstacles.allSatisfy({ (1...3).contains($0.hits) }) || !level.heldJewels.allSatisfy({ (1...LockRules.maximumLayers).contains($0.layers) }) { found.append("too many layers") }
        if !Set(level.boosterHints).isSubset(of: LevelConfig.boosterNames) { found.append("an unknown booster hint") }
        if found.isEmpty, !(0..<4).allSatisfy({ level.makeEngine(seed: level.seed(forAttempt: $0)).isPlayable }) { found.append("the first board has no move") }
        return found
    }

    // MARK: Simulated players

    /// Sees what a swap does on the board as it stands, never what will fall. Wavers and
    /// sometimes plays without looking.
    public struct Player {
        public var wavering: Double
        public var carelessness: Double
        public static let average = Player(wavering: 4.5, carelessness: 0.12)
        public static let careful = Player(wavering: 1.5, carelessness: 0.02)
        public static let casual = Player(wavering: 9, carelessness: 0.30)
    }

    public struct Run {
        /// Moves used until every goal was met; nil if that never happened.
        public var solvedAt: Int?
        public var movesPlayed = 0
        public var progress = 0.0
        public var score = 0
        public var reshuffles = 0
        public var longestStall = 0
        public var brokeDown = false
    }

    /// Fast, seeded and separate from the board's own generator.
    private struct Whim: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 { state ^= state << 13; state ^= state >> 7; state ^= state << 17; return state }
    }

    public static func play(_ level: LevelConfig, attempt: Int, moves: Int? = nil, player: Player = .average, boosters: Bool = false, pity: PityRule? = PityRule(),
                            observing: ((TurnResult) -> Void)? = nil) -> Run {
        let definition = LevelDefinition(level), budget = moves ?? level.moves
        var engine = definition.makeEngine(attempt: attempt), whim = Whim(state: level.seed ^ (UInt64(attempt) &+ 1) &* 0xD129_0D3B_36D3_8F4B | 1)
        var run = Run(), score = 0, collected = 0, stall = 0, supplies = boosters ? Array(level.boosterHints.prefix(2)) : []
        let toCollect = definition.collectionTarget, obstacles = engine.blockers.count, locks = engine.locks.count
        func progress() -> Double {
            var parts = [min(1, Double(score) / Double(max(1, definition.scoreTarget)))]
            if toCollect > 0 { parts.append(min(1, Double(collected) / Double(toCollect))) }
            if obstacles + locks > 0 { parts.append(max(0, 1 - Double(engine.blockers.count + engine.locks.count) / Double(obstacles + locks))) }
            return parts.reduce(0, +) / Double(parts.count)
        }
        func isSolved() -> Bool { score >= definition.scoreTarget && collected >= toCollect && engine.blockers.isEmpty && engine.locks.isEmpty }
        func take(_ result: TurnResult) {
            observing?(result)
            score += result.score
            if let kind = definition.collectionKind { collected += result.collected[kind, default: 0] }
            if result.events.contains(where: { $0.phase == .boardRecovered }) { run.reshuffles += 1 }
            if result.resolutionLimitReached || !result.boardPlayable { run.brokeDown = true }
        }
        while run.movesPlayed < budget, !run.brokeDown {
            let left = budget - run.movesPlayed
            // Boosters come out when it gets tight, one at a time.
            if left <= 5, let booster = supplies.first {
                supplies.removeFirst()
                let result = use(booster, on: &engine, goal: collected < toCollect ? definition.collectionKind : nil)
                take(result)
                if isSolved() { run.solvedAt = run.movesPlayed; break }
            }
            engine.lean(towards: pity?.boost(for: definition.collectionKind, remaining: toCollect - collected, movesLeft: left, board: engine.board))
            let options = engine.legalMoves()
            guard !options.isEmpty else { run.brokeDown = true; break }
            let move: (GridPoint, GridPoint)
            if Double.random(in: 0..<1, using: &whim) < player.carelessness {
                move = options[Int.random(in: 0..<options.count, using: &whim)]
            } else {
                var best = -Double.infinity, choice = options[0]
                for option in options {
                    let worth = value(of: engine.preview(option.0, option.1), goal: collected < toCollect ? definition.collectionKind : nil) + Double.random(in: 0..<player.wavering, using: &whim)
                    if worth > best { best = worth; choice = option }
                }
                move = choice
            }
            let before = progress()
            take(engine.swap(move.0, move.1))
            run.movesPlayed += 1
            // Points come with every move, so only the other goals can stall.
            stall = progress() - before > 0.02 || (toCollect == 0 && obstacles + locks == 0) ? 0 : stall + 1
            run.longestStall = max(run.longestStall, stall)
            if isSolved() { run.solvedAt = run.movesPlayed; break }
        }
        run.progress = progress()
        run.score = score
        return run
    }

    private static func value(of preview: SwapPreview, goal: GemKind?) -> Double {
        var worth = Double(preview.cleared.values.reduce(0, +)) * 0.8
        if let goal { worth += Double(preview.cleared[goal] ?? 0) * 2.2 }
        worth += Double(preview.obstacles.count + preview.locks.count) * 4.5
        switch preview.created {
        case .none, .butterfly: break
        case .row, .column: worth += 3.5
        case .bomb: worth += 4.5
        case .star, .heartlight: worth += 5.5
        case .prism, .swirl: worth += 8
        }
        return worth
    }

    private static func use(_ booster: String, on engine: inout GameEngine, goal: GemKind?) -> TurnResult {
        let targets = (Array(engine.blockers.keys) + Array(engine.locks.keys)).sorted { ($0.row, $0.column) < ($1.row, $1.column) }
        let jewels = (0..<GameEngine.size * GameEngine.size).map { GridPoint(row: $0 / 8, column: $0 % 8) }.filter { engine.board[$0.row][$0.column] != nil }
        let spot = targets.first ?? jewels.first { engine.board[$0.row][$0.column]?.kind == goal } ?? jewels[jewels.count / 2]
        switch booster {
        case "hammer": return engine.activateHammer(at: spot)
        case "rockets": return engine.strike(.star, at: spot)
        case "blast": return engine.strike(.bomb, at: spot)
        case "swarm": return engine.releaseSwarm()
        case "prism": return engine.activatePrism(kind: goal ?? .ruby)
        default: return TurnResult()
        }
    }

    /// Plays `runs` tries on all cores. Same level, same answer.
    public static func sample(_ level: LevelConfig, runs: Int, moves: Int? = nil, player: Player = .average, boosters: Bool = false, pity: PityRule? = PityRule()) -> [Run] {
        let lock = NSLock()
        var results = [Run?](repeating: nil, count: runs)
        DispatchQueue.concurrentPerform(iterations: runs) { index in
            let run = play(level, attempt: index, moves: moves, player: player, boosters: boosters, pity: pity)
            lock.lock()
            results[index] = run
            lock.unlock()
        }
        return results.compactMap { $0 }
    }

    public static func estimate(_ level: LevelConfig, runs: Int, pity: PityRule = PityRule()) -> LevelEstimate {
        let plain = sample(level, runs: runs, pity: pity), helped = sample(level, runs: runs, boosters: true, pity: pity), count = Double(max(1, runs))
        func share(_ list: [Run], _ test: (Run) -> Bool) -> Double { (Double(list.filter(test).count) / count * 1_000).rounded() / 1_000 }
        let wins = plain.compactMap(\.solvedAt)
        var estimate = LevelEstimate()
        estimate.runs = runs
        estimate.winRate = share(plain) { $0.solvedAt != nil }
        estimate.winRateWithBoosters = share(helped) { $0.solvedAt != nil }
        estimate.movesLeft = wins.isEmpty ? 0 : (Double(wins.reduce(0) { $0 + level.moves - $1 }) / Double(wins.count) * 10).rounded() / 10
        estimate.reshufflesPerRun = (Double(plain.reduce(0) { $0 + $1.reshuffles }) / count * 1_000).rounded() / 1_000
        estimate.nearMissRate = share(plain) { $0.solvedAt == nil && $0.progress >= 0.9 }
        estimate.stallRate = share(plain) { $0.longestStall >= 6 }
        measureScores(plain, into: &estimate)
        return estimate
    }

    /// Star scores, rounded to a hundred so that they read well.
    static func measureScores(_ runs: [Run], into estimate: inout LevelEstimate) {
        let scores = runs.filter { $0.solvedAt != nil }.map(\.score).sorted()
        guard scores.count >= 20 else { return }
        func reached(by share: Double) -> Int { (scores[min(scores.count - 1, Int(Double(scores.count) * (1 - share)))] + 99) / 100 * 100 }
        let good = reached(by: 0.30)
        estimate.goodScore = good
        estimate.greatScore = max(good + 500, reached(by: 0.10))
    }

    /// How simulated wins are rated, as shares of one, two and three stars.
    public static func starShares(_ level: LevelConfig, runs: Int, player: Player = .average) -> [Double] {
        let wins = sample(level, runs: runs, player: player).filter { $0.solvedAt != nil }, rule = level.starRule
        guard !wins.isEmpty else { return [0, 0, 0] }
        let stars = wins.map { rule.stars(movesUsed: $0.solvedAt ?? 0, of: level.moves, score: $0.score) }
        return (1...3).map { count in Double(stars.filter { $0 == count }.count) / Double(wins.count) }
    }

    // MARK: Frustration

    /// What would make a real player put the phone down, read from the estimates of a whole campaign.
    public static func frustrations(in levels: [LevelConfig]) -> [String] {
        var found: [String] = []
        for (index, level) in levels.enumerated() {
            guard let estimate = level.estimate else { continue }
            let band = DifficultyCurve.winBand(for: level.role)
            if estimate.winRate < band.lowerBound - 0.03 { found.append("Level \(level.levelId) is harder than its role allows (\(percent(estimate.winRate)))") }
            if estimate.reshufflesPerRun > LevelBalancer.tiresomeReshuffles + 0.05 { found.append("Level \(level.levelId) runs out of moves too often") }
            if estimate.stallRate > LevelBalancer.tiresomeStalls + 0.05 { found.append("Level \(level.levelId) stalls in \(percent(estimate.stallRate)) of runs") }
            if index > 0, let before = levels[index - 1].estimate {
                if level.role.isWall, levels[index - 1].role.isWall { found.append("Levels \(level.levelId - 1) and \(level.levelId) are both walls") }
                if !level.role.isWall, before.winRate - estimate.winRate > 0.30 { found.append("Level \(level.levelId) drops \(percent(before.winRate - estimate.winRate)) without being a wall") }
            }
        }
        return found
    }

    static func percent(_ value: Double) -> String { "\(Int((value * 100).rounded())) %" }
}

/// Brings a generated level into the band of its role: first with moves, and when those would
/// leave the allowed range or the intended length, with obstacles and goals.
public enum LevelBalancer {
    public struct Outcome {
        public var level: LevelConfig
        public var steps: [String]
        public var isInBand: Bool
    }

    static let tiresomeReshuffles = 0.25, tiresomeStalls = 0.30

    public static func balance(level number: Int, runs: Int = 200, pity: PityRule = PityRule()) -> Outcome {
        var dials = LevelGenerator.Dials(), steps: [String] = []
        let role = DifficultyCurve.role(of: number), band = DifficultyCurve.winBand(for: role), middle = (band.lowerBound + band.upperBound) / 2
        let length = DifficultyCurve.length(for: role)
        var best: (level: LevelConfig, distance: Double)?

        for _ in 0..<7 {
            var level = LevelGenerator.make(level: number, dials: dials)
            let formula = level.moves
            // One long sample gives the win rate for every number of moves at once.
            let solved = LevelValidator.sample(level, runs: runs, moves: DifficultyCurve.allowedMoves.upperBound + 8, pity: nil).compactMap(\.solvedAt).sorted()
            let wanted = Int((middle * Double(runs)).rounded(.up))
            let ideal = solved.count >= wanted ? solved[max(0, wanted - 1)] : DifficultyCurve.allowedMoves.upperBound + 9
            let tooLong = Double(ideal) > length * 1.30, tooShort = Double(ideal) < length * 0.80
            level.moves = min(DifficultyCurve.allowedMoves.upperBound, max(DifficultyCurve.allowedMoves.lowerBound, ideal))
            // The pity rule helps a little, so the last word belongs to the rules as played.
            for _ in 0..<4 {
                let rate = Double(LevelValidator.sample(level, runs: runs, pity: pity).filter { $0.solvedAt != nil }.count) / Double(runs)
                if band.contains(rate) { break }
                level.moves += rate < band.lowerBound ? 1 : -1
                if !DifficultyCurve.allowedMoves.contains(level.moves) { level.moves = min(DifficultyCurve.allowedMoves.upperBound, max(DifficultyCurve.allowedMoves.lowerBound, level.moves)); break }
            }
            level.estimate = LevelValidator.estimate(level, runs: runs, pity: pity)
            let rate = level.estimate?.winRate ?? 0, off = band.contains(rate) ? 0 : min(abs(rate - band.lowerBound), abs(rate - band.upperBound))
            // A level that keeps reshuffling or stalling is wrong however many people win it.
            let isTiresome = (level.estimate?.reshufflesPerRun ?? 0) > tiresomeReshuffles || (level.estimate?.stallRate ?? 0) > tiresomeStalls
            let distance = off * 10 + (tooLong || tooShort ? abs(Double(ideal) / length - 1) : 0) + (isTiresome ? 0.5 : 0)
            steps.append("formula \(formula), tuned \(level.moves), win \(LevelValidator.percent(rate)), density \(rounded(dials.density)), goals \(rounded(dials.goals)), reshuffles \(level.estimate?.reshufflesPerRun ?? 0), stalls \(level.estimate?.stallRate ?? 0)")
            if best.map({ distance < $0.distance }) ?? true { best = (level, distance) }
            if distance == 0 { break }
            // Move whichever part of the level is holding it up.
            if isTiresome {
                dials.density = max(0.70, dials.density * 0.88)
                dials.arrangement += 1
                continue
            }
            let correction = min(1.35, max(0.72, length / Double(max(1, ideal))))
            if level.obstacles.isEmpty && level.heldJewels.isEmpty { dials.goals *= correction } else {
                dials.density = min(1.8, max(0.55, dials.density * correction))
                dials.goals *= pow(correction, 0.6)
            }
        }
        let level = best!.level
        return Outcome(level: level, steps: steps, isInBand: band.contains(level.estimate?.winRate ?? 0))
    }

    private static func rounded(_ value: Double) -> Double { (value * 100).rounded() / 100 }
}
