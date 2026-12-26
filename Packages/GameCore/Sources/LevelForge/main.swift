import Foundation
import GameCore

/// swift run -c release LevelForge calibrate | tune OUT.json [runs] [bucket] [revision] | level FILE.json NUMBER [runs] | report [FILE.json] [runs] | endless FROM TO [runs]
setvbuf(stdout, nil, _IOLBF, 0)
let arguments = Array(CommandLine.arguments.dropFirst())
func number(_ index: Int, _ fallback: Int) -> Int { arguments.count > index ? Int(arguments[index]) ?? fallback : fallback }
func text(_ value: Double, _ digits: Int = 1) -> String { String(format: "%.\(digits)f", value) }

func row(_ level: LevelConfig) -> String {
    let e = level.estimate ?? LevelEstimate(), goals = level.objectives.map { "\($0.gem.map { "\($0)" } ?? $0.type.rawValue) \($0.target)" }.joined(separator: ", ")
    return "| \(level.levelId) | \(level.role.rawValue) | \(level.introduces?.rawValue ?? "") | \(level.shape.rawValue) | \(level.colorCount) | \(goals) | \(text(level.targetDifficulty, 2)) | \(text(level.difficultyScore, 2)) | \(text(level.parMoves)) | \(level.moves) | \(Int(e.winRate * 100)) % | \(Int(e.winRateWithBoosters * 100)) % | \(text(e.movesLeft)) | \(text(e.reshufflesPerRun, 2)) | \(Int(e.nearMissRate * 100)) % | \(Int(e.stallRate * 100)) % |"
}
let header = "| Level | Role | New | Shape | Colours | Goals | Target | Score | Par | Moves | Wins | With boosters | Left | Reshuffles | Near miss | Stalls |\n|" + String(repeating: "---|", count: 16)

/// The same goal, larger. Scores stay round numbers.
func grown(_ goal: LevelGoal, by share: Double) -> LevelGoal {
    guard goal.type == .score || goal.type == .collect else { return goal }
    let round: Double = goal.type == .score ? 500 : 1
    let target = Int((Double(goal.target) * share / round).rounded(.up) * round)
    return LevelGoal(type: goal.type, gem: goal.gem, target: target)
}

switch arguments.first {
case "calibrate":
    for sheet in DifficultyModel.calibration(runs: number(1, 300)) { print(sheet) }
case "tune":
    var levels: [LevelConfig] = []
    print(header)
    for id in 1...DifficultyCurve.tunedLength {
        let outcome = LevelBalancer.balance(level: id, runs: number(2, 300))
        levels.append(outcome.level)
        print(row(outcome.level) + (outcome.isInBand ? "" : "  OUT OF BAND"))
        if ProcessInfo.processInfo.environment["STEPS"] != nil { outcome.steps.forEach { print("    " + $0) } }
    }
    let catalog = LevelCatalog(tuningBucket: arguments.count > 3 ? arguments[3] : "launch", revision: number(4, 1), levels: levels)
    let problems = LevelValidator.problems(in: catalog), spikes = LevelValidator.frustrations(in: levels)
    print("problems:", problems, "\nfrustration:", spikes)
    if problems.isEmpty { try catalog.encoded().write(to: URL(fileURLWithPath: arguments[1])) }
case "extend":
    // Adds the missing levels at the end: LevelForge extend FILE.json TO [runs]
    var catalog = try JSONDecoder().decode(LevelCatalog.self, from: Data(contentsOf: URL(fileURLWithPath: arguments[1])))
    print(header)
    for id in (catalog.levels.count + 1)...number(2, DifficultyCurve.tunedLength) {
        let outcome = LevelBalancer.balance(level: id, runs: number(3, 300), pity: catalog.pity)
        catalog.levels.append(outcome.level)
        print(row(outcome.level) + (outcome.isInBand ? "" : "  OUT OF BAND"))
    }
    print("problems:", LevelValidator.problems(in: catalog), "\nfrustration:", LevelValidator.frustrations(in: catalog.levels))
    try catalog.encoded().write(to: URL(fileURLWithPath: arguments[1]))
case "level":
    // One level again, inside an existing file: LevelForge level FILE.json NUMBER [runs]
    // Read without the usual check: the level being replaced may be the broken one.
    var catalog = try JSONDecoder().decode(LevelCatalog.self, from: Data(contentsOf: URL(fileURLWithPath: arguments[1])))
    let outcome = LevelBalancer.balance(level: number(2, 1), runs: number(3, 300), pity: catalog.pity)
    outcome.steps.forEach { print($0) }
    print(header + "\n" + row(outcome.level))
    catalog.levels[outcome.level.levelId - 1] = outcome.level
    print("problems:", LevelValidator.problems(in: catalog), "\nfrustration:", LevelValidator.frustrations(in: catalog.levels))
    try catalog.encoded().write(to: URL(fileURLWithPath: arguments[1]))
case "report":
    let catalog = arguments.count > 1 ? try LevelCatalog.decode(Data(contentsOf: URL(fileURLWithPath: arguments[1]))) : .bundled
    print("bucket \(catalog.tuningBucket), revision \(catalog.revision)\n" + header)
    var levels: [LevelConfig] = []
    for var level in catalog.levels { level.estimate = LevelValidator.estimate(level, runs: number(2, 500), pity: catalog.pity); levels.append(level); print(row(level)) }
    print("frustration:", LevelValidator.frustrations(in: levels))
case "levers":
    // What each knob does to one level: LevelForge levers NUMBER [runs]
    let base = LevelCatalog.bundled.levels[number(1, 15) - 1], runs = number(2, 400)
    func wins(_ level: LevelConfig, pity: PityRule? = PityRule()) -> String {
        let played = LevelValidator.sample(level, runs: runs, pity: pity)
        return "\(Int((Double(played.filter { $0.solvedAt != nil }.count) / Double(runs) * 100).rounded())) %"
    }
    print("as tuned:", wins(base))
    for change in [-3, 3] { var level = base; level.moves += change; print("moves \(change):", wins(level)) }
    var fewer = base
    if let spare = base.spawnWeights.keys.sorted().first(where: { $0 != base.goal(.collect)?.gem.map { "\($0)" } }) { fewer.spawnWeights[spare] = nil; fewer.colorCount -= 1 }
    print("one colour fewer:", wins(fewer))
    if let gem = base.goal(.collect)?.gem { for weight in [0.7, 1.3] { var level = base; level.spawnWeights["\(gem)"] = weight; print("goal colour weight \(weight):", wins(level)) } }
    func moved(_ cells: [(Int, Int)]) -> LevelConfig { var level = base; level.shape = .square; level.gridMask = BoardShape.square.rows; level.heldJewels = []
        level.obstacles = zip(base.obstacles, cells).map { PlacedObstacle(row: $1.0, column: $1.1, kind: $0.kind, hits: $0.hits) }; return level }
    print("square board, obstacles in the middle:", wins(moved([(2, 2), (2, 5), (3, 3), (3, 4), (4, 2), (4, 5), (5, 3), (5, 4), (1, 3), (1, 4)])))
    print("square board, obstacles at the edge:", wins(moved([(0, 1), (0, 6), (2, 0), (2, 7), (5, 0), (5, 7), (7, 1), (7, 6), (7, 3), (0, 4)])))
    print("no pity rule:", wins(base, pity: nil))
case "moves":
    // After a rule changed how strong the player is: gives every level back its measured win rate by
    // changing its moves, and its goals where moves are not enough. Boards and obstacles stay. LevelForge moves FILE.json [runs] [only these levels]
    var catalog = try LevelCatalog.decode(Data(contentsOf: URL(fileURLWithPath: arguments[1])))
    for index in catalog.levels.indices {
        let was = catalog.levels[index], runs = number(2, 400), band = DifficultyCurve.winBand(for: was.role)
        let goal = min(band.upperBound, max(band.lowerBound, was.estimate?.winRate ?? 0.8))
        if arguments.count > 3, !arguments[3...].contains("\(was.levelId)") { continue }
        var best = was, measured = LevelValidator.estimate(was, runs: runs, pity: catalog.pity), trial = was
        best.estimate = measured
        for step in 0..<8 where measured.winRate > min(goal + 0.03, band.upperBound - 0.005) {
            // Three moves at most; after that the goals grow by a tenth at a time.
            if step < 3 && trial.moves > 12 { trial.moves -= 1 } else {
                let more = 1 + Double(max(1, step - 2)) * 0.1
                trial.objectives = was.objectives.map { grown($0, by: more) }
            }
            measured = LevelValidator.estimate(trial, runs: runs, pity: catalog.pity)
            trial.estimate = measured
            // Inside the role's band first, then as close to the old rate as possible.
            func miss(_ rate: Double) -> Double { abs(rate - goal) + (band.contains(rate) ? 0 : 1) }
            if miss(measured.winRate) < miss(best.estimate?.winRate ?? 1) { best = trial }
        }
        catalog.levels[index] = best
        print(was.levelId, "moves \(was.moves) -> \(best.moves)", was.objectives.map(\.target) == best.objectives.map(\.target) ? "" : "goals \(was.objectives.map(\.target)) -> \(best.objectives.map(\.target))", "wins \(Int(goal * 100)) -> \(Int((best.estimate?.winRate ?? 0) * 100))")
    }
    print("problems:", LevelValidator.problems(in: catalog), "\nfrustration:", LevelValidator.frustrations(in: catalog.levels))
    try catalog.encoded().write(to: URL(fileURLWithPath: arguments[1]))
case "stars":
    // Measures the star scores of every level and changes nothing else: LevelForge stars FILE.json [runs]
    var catalog = try LevelCatalog.decode(Data(contentsOf: URL(fileURLWithPath: arguments[1])))
    for index in catalog.levels.indices {
        let measured = LevelValidator.estimate(catalog.levels[index], runs: number(2, 400), pity: catalog.pity)
        catalog.levels[index].estimate?.goodScore = measured.goodScore
        catalog.levels[index].estimate?.greatScore = measured.greatScore
        let level = catalog.levels[index], rule = level.starRule
        func shares(_ player: LevelValidator.Player) -> String { LevelValidator.starShares(level, runs: number(2, 400), player: player).map { "\(Int(($0 * 100).rounded()))" }.joined(separator: "/") }
        print(level.levelId, level.role.rawValue, "goal \(level.goal(.score)?.target ?? 0)", "moves left \(rule.twoMoves)/\(rule.threeMoves)", "score \(rule.twoScore ?? 0)/\(rule.threeScore ?? 0)", "stars average \(shares(.average))", "careful \(shares(.careful))")
    }
    catalog.revision += 1
    try catalog.encoded().write(to: URL(fileURLWithPath: arguments[1]))
case "endless":
    print(header)
    for id in number(1, 31)...number(2, 60) { var level = LevelGenerator.make(level: id); level.estimate = LevelValidator.estimate(level, runs: number(3, 200)); print(row(level)) }
default:
    print("calibrate | tune OUT.json [runs] [bucket] [revision] | level FILE.json NUMBER [runs] | report [FILE.json] [runs] | levers NUMBER [runs] | endless FROM TO [runs]")
}
