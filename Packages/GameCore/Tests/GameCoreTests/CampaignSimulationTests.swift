import XCTest
@testable import GameCore

/// Deterministic mechanical coverage for the authored launch campaign.
/// This is a repeatable stress harness, not a substitute for human difficulty playtests.
final class CampaignSimulationTests: XCTestCase {
    private struct RunMetrics: Equatable {
        let level: Int
        let seed: UInt64
        var turns = 0
        var score = 0
        var collected = 0
        var blockersRemaining = 0
        var cascades = 0
        var maximumCascade = 0
        var objectiveComplete = false
    }

    private func simulate(level levelNumber: Int, seed: UInt64) -> (RunMetrics, [String]) {
        let definition = LevelDesign.definition(for: levelNumber)
        var engine = GameEngine(blockers: definition.blockers, kinds: definition.blockerKinds, locks: definition.locks, seed: seed)
        var metrics = RunMetrics(level: levelNumber, seed: seed,
                                 blockersRemaining: engine.blockers.count)
        var failures: [String] = []

        guard engine.isPlayable else {
            return (metrics, ["Level \(levelNumber), seed \(seed): initial board is not playable"])
        }

        for turn in 0..<definition.moves {
            guard let move = engine.hint() else {
                failures.append("Level \(levelNumber), seed \(seed), turn \(turn + 1): no legal move")
                break
            }

            let result = engine.swap(move.0, move.1)
            guard result.isValid else {
                failures.append("Level \(levelNumber), seed \(seed), turn \(turn + 1): hinted move was rejected")
                break
            }

            metrics.turns += 1
            metrics.score += result.score
            if let kind = definition.collectionKind {
                metrics.collected += result.collected[kind, default: 0]
            }
            metrics.blockersRemaining = engine.blockers.count
            metrics.cascades += result.cascades
            metrics.maximumCascade = max(metrics.maximumCascade, result.cascades)

            if result.resolutionLimitReached {
                failures.append("Level \(levelNumber), seed \(seed), turn \(turn + 1): cascade safety limit reached")
            }
            if !result.boardPlayable || !engine.isPlayable {
                failures.append("Level \(levelNumber), seed \(seed), turn \(turn + 1): final board is unstable or unplayable")
            }
            if !engine.matches(in: engine.board).isEmpty {
                failures.append("Level \(levelNumber), seed \(seed), turn \(turn + 1): unresolved match remains")
            }
            if result.events.last?.phase != .turnCompleted {
                failures.append("Level \(levelNumber), seed \(seed), turn \(turn + 1): missing terminal turn event")
            }
            if result.events.contains(where: {
                $0.board.count != GameEngine.size || $0.board.contains(where: { $0.count != GameEngine.size })
            }) {
                failures.append("Level \(levelNumber), seed \(seed), turn \(turn + 1): malformed event snapshot")
            }
        }

        metrics.objectiveComplete =
            metrics.score >= definition.scoreTarget &&
            metrics.collected >= definition.collectionTarget &&
            metrics.blockersRemaining == 0
        return (metrics, failures)
    }

    func testEveryAuthoredLevelSurvivesDeterministicFullMoveBudgetSimulation() {
        let seeds: [UInt64] = [1, 7, 19, 42, 73, 101, 2026, 20261218]
        var allMetrics: [RunMetrics] = []
        var allFailures: [String] = []

        for level in 1...LevelDesign.campaign.count {
            let definition = LevelDesign.definition(for: level)
            for seed in seeds {
                let (metrics, failures) = simulate(level: level, seed: seed)
                allMetrics.append(metrics)
                allFailures.append(contentsOf: failures)
                XCTAssertEqual(metrics.turns, definition.moves,
                               "Level \(level), seed \(seed) should sustain its full move budget")
                let honeyRoom = definition.blockerKinds.values.contains(.honey) ? BlockerRules.honeyExtraCells : 0
                XCTAssertLessThanOrEqual(metrics.blockersRemaining, definition.blockers.count + honeyRoom,
                                         "Only honey may add obstacles, and only up to its limit")
            }
        }

        let report = (1...LevelDesign.campaign.count).map { level in
            let runs = allMetrics.filter { $0.level == level }
            let averageScore = runs.reduce(0) { $0 + $1.score } / max(1, runs.count)
            let averageCollected = runs.reduce(0) { $0 + $1.collected } / max(1, runs.count)
            let completed = runs.filter(\.objectiveComplete).count
            let maximumCascade = runs.map(\.maximumCascade).max() ?? 0
            return "Level \(level): avgScore=\(averageScore), avgCollected=\(averageCollected), " +
                "objectiveComplete=\(completed)/\(runs.count), maxCascade=\(maximumCascade)"
        }.joined(separator: "\n")

        add(XCTAttachment(string: "Deterministic campaign mechanics report\n" + report))
        XCTAssertTrue(allFailures.isEmpty, allFailures.prefix(20).joined(separator: "\n"))
    }

    func testRepresentativeCampaignRunIsExactlyReproducible() {
        let first = simulate(level: 17, seed: 20261218)
        let second = simulate(level: 17, seed: 20261218)
        XCTAssertEqual(first.0, second.0)
        XCTAssertEqual(first.1, second.1)
        XCTAssertTrue(first.1.isEmpty, first.1.joined(separator: "\n"))
    }
}
