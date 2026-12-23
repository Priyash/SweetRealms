import XCTest
@testable import GameCore

/// Measures how often each reward appears for two explicit policies across all
/// thirty levels. These are engine statistics, not human win rates.
final class RareMatchBalanceTests: XCTestCase {
    private struct Tally {
        var levels = 0, completed = 0, turns = 0, jewels = 0, surges = 0, overdrives = 0
        var score = 0, overdriveBonus = 0
        func rate(_ value: Int) -> Double { Double(value) / Double(max(1, levels)) }
    }

    /// `careful` is a cheap stand-in for a player who looks for good matches:
    /// it previews a bounded sample of moves and prefers powers and long matches.
    private func play(careful: Bool, seeds: ClosedRange<Int>) -> Tally {
        var tally = Tally()
        for level in 1...30 {
            let definition = LevelDesign.definition(for: level)
            for seed in seeds {
                var engine = GameEngine(blockers: definition.blockers, kinds: definition.blockerKinds, locks: definition.locks, seed: UInt64(level * 1_000 + seed))
                var score = 0, collected = 0
                tally.levels += 1
                for turn in 0..<definition.moves {
                    let moves = engine.legalMoves()
                    guard !moves.isEmpty else { break }
                    let move: (GridPoint, GridPoint)
                    if careful {
                        let step = max(1, moves.count / 6)
                        move = stride(from: 0, to: moves.count, by: step).map { moves[$0] }.max { left, right in
                            var a = engine, b = engine
                            return utility(a.swap(left.0, left.1)) < utility(b.swap(right.0, right.1))
                        } ?? moves[0]
                    } else {
                        move = moves[(turn * 7 + seed) % moves.count]
                    }
                    let result = engine.swap(move.0, move.1)
                    tally.turns += 1
                    score += result.score
                    tally.score += result.score
                    tally.overdriveBonus += result.overdriveBonus
                    if let kind = definition.collectionKind { collected += result.collected[kind, default: 0] }
                    for reward in result.rareRewards {
                        switch reward.kind {
                        case .heartlightJewel: tally.jewels += 1
                        case .prismaticSurge: tally.surges += 1
                        case .heartlightOverdrive: tally.overdrives += 1
                        }
                    }
                    if score >= definition.scoreTarget, collected >= definition.collectionTarget, (engine.blockers.isEmpty && engine.locks.isEmpty) {
                        tally.completed += 1
                        break
                    }
                }
            }
        }
        return tally
    }

    /// First wave only: a player can see the match, not the lucky cascade after it.
    private func utility(_ result: TurnResult) -> Int {
        let firstWave = result.events.first { $0.phase == .matchCleared }?.affected.count ?? 0
        return firstWave * 10 + RareMatchRules.surgeCharge(forCreated: result.createdPower) * 3
    }

    func testRewardsStayRareButReachable() {
        let casual = play(careful: false, seeds: 1...4)
        let careful = play(careful: true, seeds: 1...3)
        let report = [("casual", casual), ("careful", careful)].map { name, tally in
            "\(name): levels=\(tally.levels) completed=\(tally.completed) turns/level=\(String(format: "%.1f", tally.rate(tally.turns)))"
                + " jewels/level=\(String(format: "%.2f", tally.rate(tally.jewels)))"
                + " surges/level=\(String(format: "%.2f", tally.rate(tally.surges)))"
                + " overdrives/level=\(String(format: "%.2f", tally.rate(tally.overdrives)))"
                + " overdriveShare=\(String(format: "%.3f", Double(tally.overdriveBonus) / Double(max(1, tally.score))))"
        }.joined(separator: "\n")
        print("RARE-MATCH BALANCE\n" + report)

        for tally in [casual, careful] {
            XCTAssertGreaterThan(tally.rate(tally.jewels), 0.3, report)
            XCTAssertLessThan(tally.rate(tally.jewels), 6, report)
            XCTAssertGreaterThan(tally.rate(tally.surges), 0.4, "Players should usually see a surge\n" + report)
            XCTAssertLessThan(tally.rate(tally.surges), 3.5, "Surges must stay an event\n" + report)
            XCTAssertLessThan(tally.rate(tally.overdrives), 3, "Overdrive must stay the rarest state\n" + report)
            XCTAssertLessThan(Double(tally.overdriveBonus) / Double(max(1, tally.score)), 0.40,
                              "Overdrive must not dominate scoring\n" + report)
        }
    }
}
