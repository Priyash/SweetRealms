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

    func testHammerRejectsBlockedAndOutOfBoundsTargetsWithoutMutation() {
        let blocked = GridPoint(row: 3, column: 3)
        var engine = GameEngine(seedBoard: cleanBoard(), blockers: [blocked: 2], seed: 702)
        let originalBoard = engine.board
        let originalBlockers = engine.blockers

        let outside = engine.activateHammer(at: GridPoint(row: -1, column: 0))
        let onBlocker = engine.activateHammer(at: blocked)

        XCTAssertFalse(outside.isValid)
        XCTAssertFalse(onBlocker.isValid)
        XCTAssertEqual(engine.board, originalBoard)
        XCTAssertEqual(engine.blockers, originalBlockers)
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

    func testCompletedTurnAlwaysEndsWithAuthoritativeBoardSnapshot() throws {
        var engine = GameEngine(seedBoard: cleanBoard(), seed: 705)
        let move = try XCTUnwrap(engine.hint())
        let result = engine.swap(move.0, move.1)

        XCTAssertTrue(result.isValid)
        XCTAssertEqual(result.events.last?.phase, .turnCompleted)
        XCTAssertEqual(result.events.last?.board, engine.board)
        XCTAssertEqual(result.events.last?.blockers, engine.blockers)
    }
}
