import XCTest
@testable import GameCore

final class BoosterAndBlockerRegressionTests: XCTestCase {
    private func cleanBoard() -> [[Gem?]] {
        (0..<GameEngine.size).map { row in
            (0..<GameEngine.size).map { column in
                Optional(Gem(kind: GemKind(rawValue: (row + column * 2) % 6) ?? .pearl))
            }
        }
    }

    func testPrismRejectsAbsentColourWithoutChangingBoardOrRandomState() {
        var board = (0..<GameEngine.size).map { row in
            (0..<GameEngine.size).map { column in
                Optional(Gem(kind: GemKind(rawValue: (row + column * 2) % 5) ?? .ruby))
            }
        }
        board[3][0] = Gem(kind: .ruby)
        board[3][1] = Gem(kind: .sapphire)
        board[3][2] = Gem(kind: .ruby)
        board[4][1] = Gem(kind: .ruby)

        var engine = GameEngine(seedBoard: board, seed: 710)
        var untouchedControl = engine
        let originalBoard = engine.board
        let originalBlockers = engine.blockers

        let result = engine.activatePrism(kind: .pearl)

        XCTAssertFalse(result.isValid)
        XCTAssertTrue(result.events.isEmpty)
        XCTAssertEqual(engine.board, originalBoard)
        XCTAssertEqual(engine.blockers, originalBlockers)

        let move = (GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))
        let afterNoOp = engine.swap(move.0, move.1)
        let control = untouchedControl.swap(move.0, move.1)
        XCTAssertTrue(afterNoOp.isValid)
        XCTAssertTrue(control.isValid)
        XCTAssertEqual(engine.board, untouchedControl.board,
                       "A rejected no-op booster must not consume seeded random state")
        XCTAssertEqual(afterNoOp.events.map(\.phase), control.events.map(\.phase))
    }


    func testHammerClearsSelectedGemAndRestoresStableBoard() {
        let selected = GridPoint(row: 3, column: 3)
        var engine = GameEngine(seedBoard: cleanBoard(), seed: 701)
        let result = engine.activateHammer(at: selected)
        XCTAssertTrue(result.isValid)
        XCTAssertTrue(result.cleared.contains(selected))
        XCTAssertGreaterThanOrEqual(result.score, 60)
        XCTAssertEqual(result.events.last?.phase, .turnCompleted)
        XCTAssertTrue(engine.isPlayable)
        XCTAssertTrue(engine.matches(in: engine.board).isEmpty)
    }

    func testHammerRejectsOutOfBoundsAndChipsAnObstacle() {
        let blocked = GridPoint(row: 3, column: 3)
        var engine = GameEngine(seedBoard: cleanBoard(), blockers: [blocked: 2], seed: 702)
        let originalBoard = engine.board
        let originalBlockers = engine.blockers
        let outside = engine.activateHammer(at: GridPoint(row: -1, column: 0))
        XCTAssertFalse(outside.isValid)
        XCTAssertEqual(engine.board, originalBoard)
        XCTAssertEqual(engine.blockers, originalBlockers)
        let onBlocker = engine.activateHammer(at: blocked)
        XCTAssertTrue(onBlocker.isValid)
        XCTAssertTrue(onBlocker.collected.isEmpty, "Only the obstacle takes the blow.")
        XCTAssertEqual(engine.blockers, [blocked: 1])
    }

    func testPrismActivationCollectsItsTargetKindAndLeavesPlayableBoard() {
        var engine = GameEngine(seedBoard: cleanBoard(), seed: 703)
        let initialTargetCount = engine.board.flatMap { $0 }.compactMap { $0 }
            .filter { $0.kind == .ruby }.count
        let result = engine.activatePrism(kind: .ruby)
        XCTAssertTrue(result.isValid)
        XCTAssertGreaterThanOrEqual(result.collected[.ruby, default: 0], initialTargetCount)
        XCTAssertEqual(result.events.last?.phase, .turnCompleted)
        XCTAssertFalse(result.resolutionLimitReached)
        XCTAssertTrue(result.boardPlayable)
        XCTAssertTrue(engine.isPlayable)
    }

    func testBlastDamagesBlockerOnItsPathWithoutScoringBlockerAsGem() {
        var board = cleanBoard()
        board[3][3] = Gem(kind: .ruby, power: .row)
        board[3][4] = Gem(kind: .sapphire)
        let blocker = GridPoint(row: 3, column: 6)
        var engine = GameEngine(seedBoard: board, blockers: [blocker: 2], seed: 704)
        let result = engine.swap(GridPoint(row: 3, column: 3), GridPoint(row: 3, column: 4))
        XCTAssertTrue(result.isValid)
        XCTAssertEqual(engine.blockers[blocker], 1)
        XCTAssertTrue(result.cleared.contains(blocker))
        XCTAssertGreaterThanOrEqual(result.score, 7 * 60,
                                     "The blocker cell must not be counted as an eighth scored gem.")
        XCTAssertTrue(engine.isPlayable)
    }


    func testHammerDamagesAdjacentBlockerExactlyOnceAndKeepsGemScoringSeparate() {
        let target = GridPoint(row: 3, column: 3)
        let blocker = GridPoint(row: 3, column: 4)
        var engine = GameEngine(seedBoard: cleanBoard(), blockers: [blocker: 2], seed: 707)

        let result = engine.activateHammer(at: target)

        XCTAssertTrue(result.isValid)
        XCTAssertTrue(result.cleared.contains(target))
        XCTAssertEqual(engine.blockers[blocker], 1)
        XCTAssertEqual(result.blockersCleared, 0)
        let expectedScore = result.events.filter { $0.phase == .matchCleared }.reduce(0) { total, event in
            let gemCount = event.affected.filter { point in
                event.board[point.row][point.column] != nil
            }.count
            return total + gemCount * 60 * event.cascadeIndex
        }
        XCTAssertEqual(result.score, expectedScore,
                       "Only gem cells, never blocker cells, contribute to score")
        XCTAssertEqual(result.events.last?.blockers[blocker], 1)
        XCTAssertTrue(engine.isPlayable)
    }

    func testPrismBoosterDamagesEachBlockerAtMostOncePerWave() {
        let blockers: [GridPoint: Int] = [
            GridPoint(row: 2, column: 2): 3,
            GridPoint(row: 3, column: 3): 3,
            GridPoint(row: 4, column: 4): 3
        ]
        var engine = GameEngine(seedBoard: cleanBoard(), blockers: blockers, seed: 708)
        let result = engine.activatePrism(kind: .ruby)

        XCTAssertTrue(result.isValid)
        var previous = blockers
        for event in result.events where event.phase == .matchCleared {
            for (point, hp) in previous {
                XCTAssertGreaterThanOrEqual(event.blockers[point] ?? 0, hp - 1,
                    "Prism must not apply multiple blocker hits in one resolution wave")
            }
            previous = event.blockers
        }
        XCTAssertEqual(result.events.last?.phase, .turnCompleted)
        XCTAssertTrue(engine.isPlayable)
    }

    func testShufflePreservesTheIdentitySetOfAllGems() {
        var engine = GameEngine(seedBoard: cleanBoard(), seed: 709)
        let before = Set(engine.board.flatMap { $0 }.compactMap { $0?.id })

        XCTAssertTrue(engine.shuffle())

        let after = Set(engine.board.flatMap { $0 }.compactMap { $0?.id })
        XCTAssertEqual(after, before)
        XCTAssertEqual(after.count, 64)
        XCTAssertTrue(engine.isPlayable)
    }

    func testCompletedTurnAlwaysEndsWithAuthoritativeBoardSnapshot() throws {
        var engine = GameEngine(seed: 705)
        let move = try XCTUnwrap(engine.hint())
        let result = engine.swap(move.0, move.1)
        XCTAssertTrue(result.isValid)
        XCTAssertEqual(result.events.last?.phase, .turnCompleted)
        XCTAssertEqual(result.events.last?.board, engine.board)
        XCTAssertEqual(result.events.last?.blockers, engine.blockers)
    }

    func testEverySpecialPairDamagesEachBlockerAtMostOncePerResolutionWave() {
        let powers: [GemPower] = [.none, .row, .column, .bomb, .prism]
        let seeds: [UInt64] = [706, 1_706, 2_706]
        let blockerLayouts: [[GridPoint: Int]] = [
            [
                GridPoint(row: 3, column: 2): 10,
                GridPoint(row: 3, column: 5): 10,
                GridPoint(row: 2, column: 3): 10,
                GridPoint(row: 4, column: 4): 10
            ],
            [
                GridPoint(row: 0, column: 3): 10,
                GridPoint(row: 7, column: 3): 10,
                GridPoint(row: 3, column: 0): 10,
                GridPoint(row: 3, column: 7): 10
            ],
            [
                GridPoint(row: 2, column: 1): 10,
                GridPoint(row: 2, column: 6): 10,
                GridPoint(row: 5, column: 1): 10,
                GridPoint(row: 5, column: 6): 10
            ]
        ]

        for seed in seeds {
            for (layoutIndex, initialBlockers) in blockerLayouts.enumerated() {
                for firstPower in powers {
                    for secondPower in powers {
                        if firstPower == .none && secondPower == .none { continue }
                        var board = cleanBoard()
                        board[3][3] = Gem(kind: .ruby, power: firstPower)
                        board[3][4] = Gem(kind: .sapphire, power: secondPower)
                        var engine = GameEngine(
                            seedBoard: board,
                            blockers: initialBlockers,
                            seed: seed + UInt64(layoutIndex)
                        )

                        let result = engine.swap(
                            GridPoint(row: 3, column: 3),
                            GridPoint(row: 3, column: 4)
                        )

                        XCTAssertTrue(result.isValid,
                                      "Special pair \(firstPower) + \(secondPower) must resolve for seed \(seed), layout \(layoutIndex)")
                        var previousBlockers = initialBlockers
                        for event in result.events where event.phase == .matchCleared {
                            for (point, previousHP) in previousBlockers {
                                let currentHP = event.blockers[point] ?? 0
                                XCTAssertLessThanOrEqual(currentHP, previousHP,
                                                         "Blocker health must never increase during resolution")
                                XCTAssertLessThanOrEqual(previousHP - currentHP, 1,
                                    "Blocker at \(point) lost more than one hit point in one wave for \(firstPower) + \(secondPower)")
                            }
                            previousBlockers = event.blockers
                        }
                        XCTAssertFalse(result.resolutionLimitReached,
                                       "Special pair \(firstPower) + \(secondPower) hit the safety cutoff")
                        XCTAssertEqual(result.events.last?.phase, .turnCompleted)
                        XCTAssertEqual(result.events.last?.board, engine.board)
                        XCTAssertEqual(result.events.last?.blockers, engine.blockers)
                        XCTAssertTrue(engine.matches(in: engine.board).isEmpty)
                        XCTAssertTrue(engine.isPlayable)
                    }
                }
            }
        }
    }
}
