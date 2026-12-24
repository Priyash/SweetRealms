import XCTest
@testable import GameCore

final class BlockerBehaviourTests: XCTestCase {
    /// A quiet board with one legal three-match: swapping (7,2) and (7,3) lines up rubies.
    private func board() -> [[Gem?]] {
        let kinds: [GemKind] = [.sapphire, .emerald, .citrine, .amethyst]
        var grid: [[Gem?]] = (0..<8).map { row in (0..<8).map { column in Gem(kind: kinds[(column + row * 2 + row / 2) % 4]) } }
        grid[7] = [.ruby, .ruby, .pearl, .ruby, .pearl, .emerald, .pearl, .citrine].map { Gem(kind: $0) }
        return grid
    }
    private let move = (GridPoint(row: 7, column: 2), GridPoint(row: 7, column: 3))
    private func engine(_ point: GridPoint, _ hits: Int, _ kind: BlockerKind) -> GameEngine {
        GameEngine(seedBoard: board(), blockers: [point: hits], kinds: [point: kind], seed: 5)
    }

    func testFixtureHasNoAccidentalMatches() {
        let engine = GameEngine(seedBoard: board(), seed: 5)
        XCTAssertTrue(engine.matches(in: engine.board).isEmpty)
    }

    func testChainIgnoresASmallMatchButIceDoesNot() {
        let beside = GridPoint(row: 6, column: 1)
        var chained = engine(beside, 1, .chain), icy = engine(beside, 1, .ice)
        let first = chained.swap(move.0, move.1), second = icy.swap(move.0, move.1)
        let firstWave: (TurnResult) -> Bool = { $0.events.contains { $0.phase == .blockersDamaged && $0.cascadeIndex == 1 } }
        XCTAssertTrue(first.isValid); XCTAssertTrue(second.isValid)
        XCTAssertFalse(firstWave(first)); XCTAssertTrue(firstWave(second))
    }

    func testUntouchedMossGrowsBackAndStopsAtItsLimit() {
        let far = GridPoint(row: 0, column: 7); var engine = engine(far, 1, .moss)
        let result = engine.swap(move.0, move.1)
        if !result.events.flatMap(\.blockerChanges).contains(where: { $0.point == far && $0.remainingHitPoints < $0.previousHitPoints }) {
            XCTAssertEqual(engine.blockers[far], 2)
            XCTAssertTrue(result.events.contains { $0.phase == .blockersEvolved })
        }
        for _ in 0..<12 { if let next = engine.legalMoves().first { _ = engine.swap(next.0, next.1) } }
        XCTAssertLessThanOrEqual(engine.blockers[far] ?? 0, BlockerRules.mossMaximumLayers)
    }

    func testHoneySpreadsWithinItsLimitAndNeverLocksTheBoard() {
        for seed in UInt64(1)...12 {
            let start = GridPoint(row: 0, column: 0)
            var engine = GameEngine(blockers: [start: 1], kinds: [start: .honey], seed: seed); var largest = 1
            for turn in 0..<40 {
                let moves = engine.legalMoves(); XCTAssertFalse(moves.isEmpty); guard !moves.isEmpty else { break }
                let next = moves[(turn * 5) % moves.count]; let result = engine.swap(next.0, next.1)
                XCTAssertEqual(result.events.last?.phase, .turnCompleted)
                XCTAssertEqual(result.events.last?.blockers, engine.blockers)
                largest = max(largest, engine.blockers.count)
                for (point, _) in engine.blockers { XCTAssertNil(engine.board[point.row][point.column]) }
            }
            XCTAssertLessThanOrEqual(largest, 1 + BlockerRules.honeyExtraCells)
        }
    }

    func testThornBurstClearsNeighbouringJewels() {
        let knot = GridPoint(row: 6, column: 1); var engine = engine(knot, 1, .thorn)
        let result = engine.swap(move.0, move.1)
        let cleared = result.events.first { $0.phase == .matchCleared && $0.cascadeIndex == 1 }?.affected ?? []
        XCTAssertTrue(cleared.isSuperset(of: [GridPoint(row: 5, column: 1), GridPoint(row: 6, column: 0), GridPoint(row: 6, column: 2)]))
        XCTAssertNil(engine.blockers[knot])
    }

    func testKindsSurviveSavingAndOldSavesBecomeIce() throws {
        let point = GridPoint(row: 3, column: 3); let engine = engine(point, 2, .honey)
        let data = try JSONEncoder().encode(engine)
        XCTAssertEqual(try JSONDecoder().decode(GameEngine.self, from: data).blockerKinds, [point: .honey])
        var old = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        old["blockerKinds"] = nil; old["honeyLimit"] = nil
        XCTAssertTrue(try JSONDecoder().decode(GameEngine.self, from: JSONSerialization.data(withJSONObject: old)).blockerKinds.isEmpty)
    }

    /// Ice, honey and crates belong to the campaign; the others arrive one by one after it.
    func testEveryKindIsIntroducedSomewhere() {
        let campaign = Set(LevelDesign.campaign.flatMap { $0.config.obstacles.map(\.kind) })
        XCTAssertEqual(campaign, [.ice, .honey, .crate])
        let later = Set((31...70).flatMap { LevelDesign.definition(for: $0).config.obstacles.map(\.kind) })
        XCTAssertEqual(campaign.union(later), Set(BlockerKind.allCases))
    }

    func testDailyChallengesAreStableVariedAndCountPlay() {
        let today = DailyChallenge.challenges(forDay: "2026-12-24", highestLevel: 12)
        XCTAssertEqual(today, DailyChallenge.challenges(forDay: "2026-12-24", highestLevel: 12))
        XCTAssertEqual(Set(today.map(\.id)).count, 3)
        XCTAssertGreaterThan(Set((1...28).map { DailyChallenge.challenges(forDay: "2026-02-\($0)", highestLevel: 12).map(\.title).joined() }).count, 12)
        XCTAssertFalse((1...28).contains { DailyChallenge.challenges(forDay: "d\($0)", highestLevel: 3).contains { $0.goal == .blockers } })
        var jewels = today[0]; var result = TurnResult(); result.collected = [.ruby: 5, .pearl: 4]; jewels.record(result)
        XCTAssertEqual(jewels.progress, 9)
    }

    func testHelpArrivesOnlyAfterRepeatedDefeats() {
        XCTAssertEqual((0...5).map(FairPlay.bonusMoves), [0, 0, 2, 4, 6, 6])
        var engine = GameEngine(seed: 3); let point = engine.grantHeartlight()
        XCTAssertNotNil(point); XCTAssertEqual(point.flatMap { engine.board[$0.row][$0.column]?.power }, .heartlight)
    }
}
