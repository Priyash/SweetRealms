import XCTest
@testable import GameCore

/// Deterministic policy-based campaign experiments. These runs measure engine
/// behaviour under explicit move-selection policies; they are not human win rates.
final class CampaignPolicySimulationTests: XCTestCase {
    private enum Policy: String, CaseIterable {
        case firstLegal
        case objectiveGreedy
    }

    private struct Run: Equatable {
        let level: Int
        let seed: UInt64
        let policy: String
        var turns = 0
        var score = 0
        var collected = 0
        var blockersRemaining = 0
        var cascades = 0
        var maximumCascade = 0
        var objectiveProgressAtEnd = 0.0
        var objectiveComplete = false
        var movesRemainingOnCompletion = 0
        var resolutionCutoffs = 0
        var invalidMoves = 0
    }

    private struct Candidate {
        let move: (GridPoint, GridPoint)
        let utility: Int
        let order: Int
    }

    private func objectiveProgress(_ run: Run, definition: LevelDefinition) -> Double {
        let score = min(1, Double(run.score) / Double(max(1, definition.scoreTarget)))
        let collection = definition.collectionTarget == 0 ? 1 :
            min(1, Double(run.collected) / Double(definition.collectionTarget))
        let blockers = definition.blockers.isEmpty ? 1 :
            1 - min(1, Double(run.blockersRemaining) / Double(definition.blockers.count))
        return (score + collection + blockers) / 3
    }

    private func chooseMove(_ engine: GameEngine, definition: LevelDefinition, policy: Policy)
        -> (GridPoint, GridPoint)? {
        let moves = engine.legalMoves()
        guard !moves.isEmpty else { return nil }
        guard policy == .objectiveGreedy else { return moves[0] }

        let candidates = moves.enumerated().map { index, move -> Candidate in
            var preview = engine
            let result = preview.swap(move.0, move.1)
            let targetCollection = definition.collectionKind.map {
                result.collected[$0, default: 0]
            } ?? 0
            // A deliberately transparent heuristic: immediate objective value,
            // not a claim of optimal play or a learned player model.
            let utility = result.score
                + targetCollection * 420
                + result.blockersCleared * 700
                + result.cascades * 110
                + (result.createdPower == .none ? 0 : 180)
            return Candidate(move: move, utility: utility, order: index)
        }
        return candidates.sorted {
            if $0.utility != $1.utility { return $0.utility > $1.utility }
            return $0.order < $1.order
        }.first?.move
    }

    private func simulate(level: Int, seed: UInt64, policy: Policy) -> Run {
        let definition = LevelDesign.definition(for: level)
        var engine = GameEngine(blockers: definition.blockers, kinds: definition.blockerKinds, locks: definition.locks, seed: seed)
        var run = Run(level: level, seed: seed, policy: policy.rawValue,
                      blockersRemaining: engine.blockers.count)

        guard engine.isPlayable else {
            run.objectiveProgressAtEnd = objectiveProgress(run, definition: definition)
            return run
        }

        for turn in 0..<definition.moves {
            guard let move = chooseMove(engine, definition: definition, policy: policy) else { break }
            let result = engine.swap(move.0, move.1)
            guard result.isValid else {
                run.invalidMoves += 1
                break
            }
            run.turns += 1
            run.score += result.score
            if let kind = definition.collectionKind {
                run.collected += result.collected[kind, default: 0]
            }
            run.blockersRemaining = engine.blockers.count
            run.cascades += result.cascades
            run.maximumCascade = max(run.maximumCascade, result.cascades)
            if result.resolutionLimitReached { run.resolutionCutoffs += 1 }

            run.objectiveComplete =
                run.score >= definition.scoreTarget &&
                run.collected >= definition.collectionTarget &&
                run.blockersRemaining == 0
            if run.objectiveComplete {
                run.movesRemainingOnCompletion = definition.moves - turn - 1
                break
            }
            if !result.boardPlayable || !engine.isPlayable ||
                !engine.matches(in: engine.board).isEmpty {
                break
            }
        }
        run.objectiveProgressAtEnd = objectiveProgress(run, definition: definition)
        return run
    }

    func testCampaignPoliciesProduceDeterministicComparableReports() {
        // Full 30-level / eight-seed mechanical coverage lives in
        // CampaignSimulationTests. This comparative heuristic is much more
        // expensive because objectiveGreedy previews every legal swap by
        // resolving a copied engine. Sample the six realm-boundary levels so
        // this report stays useful without multiplying the full campaign cost.
        let sampledLevels = [1, 10, 11, 20, 21, 30]
        let seeds: [UInt64] = [20261218]
        var runs: [Run] = []
        for level in sampledLevels {
            for seed in seeds {
                for policy in Policy.allCases {
                    runs.append(simulate(level: level, seed: seed, policy: policy))
                }
            }
        }

        let repeated = simulate(level: 17, seed: 20261218, policy: .objectiveGreedy)
        XCTAssertEqual(repeated, simulate(level: 17, seed: 20261218, policy: .objectiveGreedy))
        XCTAssertTrue(runs.allSatisfy { $0.invalidMoves == 0 }, "A policy must never submit an illegal move")
        XCTAssertTrue(runs.allSatisfy { $0.resolutionCutoffs == 0 }, "Campaign runs must not hit the cascade safety cutoff")

        let report = Policy.allCases.map { policy -> String in
            let subset = runs.filter { $0.policy == policy.rawValue }
            let completed = subset.filter(\.objectiveComplete)
            let meanProgress = subset.reduce(0.0) { $0 + $1.objectiveProgressAtEnd } / Double(max(1, subset.count))
            let meanMovesLeft = completed.isEmpty ? 0 :
                Double(completed.reduce(0) { $0 + $1.movesRemainingOnCompletion }) / Double(completed.count)
            let maxCascade = subset.map(\.maximumCascade).max() ?? 0
            return "\(policy.rawValue): runs=\(subset.count), completed=\(completed.count), " +
                "meanObjectiveProgress=\(String(format: "%.3f", meanProgress)), " +
                "meanMovesRemainingOnCompletion=\(String(format: "%.2f", meanMovesLeft)), " +
                "maxCascade=\(maxCascade)"
        }.joined(separator: "\n")

        add(XCTAttachment(string: "Campaign policy experiment (mechanical, not human win-rate evidence)\n" + report))
    }

    func testLegalMoveEnumerationIsStableAndMatchesHint() {
        let engine = GameEngine(seed: 20261218)
        let first = engine.legalMoves()
        XCTAssertFalse(first.isEmpty)
        XCTAssertEqual(first.first?.0, engine.hint()?.0)
        XCTAssertEqual(first.first?.1, engine.hint()?.1)
        XCTAssertEqual(first.map { "\($0.0.row),\($0.0.column)-\($0.1.row),\($0.1.column)" },
                       engine.legalMoves().map { "\($0.0.row),\($0.0.column)-\($0.1.row),\($0.1.column)" })
    }
}
