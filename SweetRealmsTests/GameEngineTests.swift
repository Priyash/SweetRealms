import XCTest
@testable import SweetRealms

final class GameEngineTests: XCTestCase {
    func testNewBoardIsEightByEightAndStartsWithoutMatches() {
        let engine = GameEngine()
        XCTAssertEqual(engine.board.count, 8)
        XCTAssertTrue(engine.board.allSatisfy { $0.count == 8 })
        XCTAssertTrue(engine.matches(in: engine.board).isEmpty)
    }

    func testFindsExactlyThreeHorizontalGems() {
        var board: [[Gem?]] = (0..<8).map { row in
            (0..<8).map { col in Optional(Gem(kind: GemKind(rawValue: (row + col) % 6) ?? .pearl)) }
        }
        board[2][0] = Gem(kind: .ruby)
        board[2][1] = Gem(kind: .ruby)
        board[2][2] = Gem(kind: .ruby)
        let engine = GameEngine(seedBoard: board)
        let matches = engine.matches(in: board)
        XCTAssertEqual(matches, Set([GridPoint(row: 2, column: 0), GridPoint(row: 2, column: 1), GridPoint(row: 2, column: 2)]))
    }

    func testNonAdjacentSwapIsRejected() {
        let engine = GameEngine()
        let result = engine.swap(GridPoint(row: 0, column: 0), GridPoint(row: 7, column: 7))
        XCTAssertFalse(result.isValid)
    }

    func testFourInARowCreatesLineBlastGem() {
        var board: [[Gem?]] = (0..<8).map { row in
            (0..<8).map { col in Optional(Gem(kind: GemKind(rawValue: (row + col) % 6) ?? .pearl)) }
        }
        board[2][0] = Gem(kind: .ruby)
        board[2][1] = Gem(kind: .ruby)
        board[2][2] = Gem(kind: .sapphire)
        board[2][3] = Gem(kind: .ruby)
        board[2][4] = Gem(kind: .sapphire)
        board[1][2] = Gem(kind: .ruby)
        var engine = GameEngine(seedBoard: board)
        let result = engine.swap(GridPoint(row: 2, column: 2), GridPoint(row: 1, column: 2))
        XCTAssertTrue(result.isValid)
        XCTAssertEqual(result.createdPower, .row)
    }

    func testMatchedLineBlastClearsItsEntireRow() {
        var board: [[Gem?]] = (0..<8).map { row in
            (0..<8).map { col in Optional(Gem(kind: GemKind(rawValue: (row + col) % 6) ?? .pearl)) }
        }
        board[2][0] = Gem(kind: .ruby, power: .row)
        board[2][1] = Gem(kind: .ruby)
        board[2][2] = Gem(kind: .sapphire)
        board[1][2] = Gem(kind: .ruby)
        var engine = GameEngine(seedBoard: board)
        let result = engine.swap(GridPoint(row: 2, column: 2), GridPoint(row: 1, column: 2))
        XCTAssertTrue(result.isValid)
        XCTAssertTrue((0..<8).allSatisfy { result.cleared.contains(GridPoint(row: 2, column: $0)) })
    }

    func testRejectedSwapRestoresOriginalBoard() {
        var board: [[Gem?]] = (0..<8).map { row in
            (0..<8).map { col in Optional(Gem(kind: GemKind(rawValue: (row * 2 + col) % 6) ?? .pearl)) }
        }
        board[0][0] = Gem(kind: .ruby)
        board[0][1] = Gem(kind: .sapphire)
        let engine = GameEngine(seedBoard: board)
        var mutable = engine
        let before = mutable.board
        _ = mutable.swap(GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1))
        XCTAssertEqual(mutable.board, before)
    }
}
