import XCTest
@testable import GameCore

/// Every power-up must finish what the player's swap started.
final class PowerFinishTests: XCTestCase {
    private func quietBoard() -> [[Gem?]] {
        (0..<GameEngine.size).map { row in
            (0..<GameEngine.size).map { column in Gem(kind: GemKind(rawValue: (row + column * 2) % 6)!) }
        }
    }

    private func point(_ row: Int, _ column: Int) -> GridPoint { GridPoint(row: row, column: column) }

    func testLineCompletedBesideAPowerUpClearsInTheSameWave() throws {
        var board = quietBoard()
        // Moving the ruby up from (4,3) completes rubies along row 3, while the
        // column rocket moves down to (4,3) and fires away from two of them.
        board[3][1] = Gem(kind: .ruby); board[3][2] = Gem(kind: .ruby)
        board[4][3] = Gem(kind: .ruby); board[3][3] = Gem(kind: .pearl, power: .column)
        board[3][0] = Gem(kind: .emerald); board[3][4] = Gem(kind: .emerald)
        var engine = GameEngine(seedBoard: board, seed: 3)
        let result = engine.swap(point(3, 3), point(4, 3))
        let wave = try XCTUnwrap(result.events.first { $0.phase == .matchCleared })
        XCTAssertTrue(wave.affected.isSuperset(of: [point(3, 1), point(3, 2), point(3, 3)]))
        XCTAssertTrue((0..<GameEngine.size).allSatisfy { wave.affected.contains(point($0, 3)) })
    }

    func testNoPowerSwapLeavesAFinishedLineBehind() {
        for seed in 0..<40 {
            var engine = GameEngine(seed: UInt64(seed))
            engine.grantHeartlight()
            for _ in 0..<6 {
                guard let move = engine.legalMoves().randomElement() else { break }
                let result = engine.swap(move.0, move.1)
                XCTAssertTrue(result.resolutionLimitReached || engine.matches(in: engine.board).isEmpty)
            }
        }
    }

    func testPrismSpreadsItsPartnersPower() throws {
        var board = quietBoard()
        board[3][3] = Gem(kind: .pearl, power: .prism)
        board[3][4] = Gem(kind: .ruby, power: .row)
        let rubies = board.flatMap { $0 }.compactMap { $0 }.filter { $0.kind == .ruby && $0.power == .none }.count
        var engine = GameEngine(seedBoard: board, seed: 8)
        let result = engine.swap(point(3, 3), point(3, 4))
        let planted = try XCTUnwrap(result.events.first { $0.phase == .powersPlanted })
        XCTAssertEqual(planted.specialActivations.count, rubies)
        XCTAssertTrue(planted.specialActivations.allSatisfy { $0.power == .row || $0.power == .column })
        let fired = try XCTUnwrap(result.events.first { $0.phase == .specialActivated && $0.specialActivations.count > 1 })
        XCTAssertTrue(Set(planted.specialActivations.map(\.point)).isSubset(of: Set(fired.specialActivations.map(\.point))))
        XCTAssertEqual(result.powerChain, result.events.filter { $0.phase == .specialActivated }.flatMap(\.specialActivations).count)
    }

    func testFinaleFiresEveryPowerUpAndSettles() {
        for seed in 0..<30 {
            var engine = GameEngine(seed: UInt64(seed))
            let result = engine.finale(moves: 1 + seed % 14)
            XCTAssertGreaterThan(result.score, 0)
            let firstWave = result.events.first { $0.phase == .matchCleared }?.affected.count ?? 0
            XCTAssertLessThan(firstWave, 64, "Only power-ups and what they reach may clear")
            XCTAssertEqual(result.events.filter { $0.phase == .turnCompleted }.count, 1)
            XCTAssertEqual(result.events.last?.phase, .turnCompleted)
            XCTAssertLessThanOrEqual(result.events.first { $0.phase == .powersPlanted }?.specialActivations.count ?? 0, FinaleRules.maximumPlanted)
            XCTAssertTrue(engine.board.flatMap { $0 }.allSatisfy { ($0?.power ?? GemPower.none) == GemPower.none })
            XCTAssertTrue(engine.matches(in: engine.board).isEmpty)
        }
    }

    func testFinaleWithNothingLeftDoesNothing() {
        var engine = GameEngine(seed: 4)
        let before = engine.board
        XCTAssertTrue(engine.finale(moves: 0).events.isEmpty)
        XCTAssertEqual(engine.board, before)
    }
}
