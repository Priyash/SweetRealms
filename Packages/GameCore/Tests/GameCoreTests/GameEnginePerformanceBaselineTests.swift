import XCTest
@testable import GameCore

/// Deterministic engine microbenchmarks complement, but do not replace,
/// Instruments profiling on physical iPhones.
final class GameEnginePerformanceBaselineTests: XCTestCase {
    func testLegalMoveEnumerationPerformanceBaseline() {
        let engine = GameEngine(seed: 0x5A17_2026)
        XCTAssertFalse(engine.legalMoves().isEmpty)

        measure {
            _ = engine.legalMoves()
        }
    }

    func testTurnResolutionPerformanceBaseline() throws {
        let engine = GameEngine(seed: 0x5A17_2026)
        let move = try XCTUnwrap(engine.hint())

        measure {
            var candidate = engine
            let result = candidate.swap(move.0, move.1)
            XCTAssertTrue(result.isValid)
        }
    }

    func testPlayableBoardRecoveryPerformanceBaseline() {
        let engine = GameEngine(seed: 0x5A17_2026)
        measure {
            var candidate = engine
            XCTAssertTrue(candidate.shuffle())
            XCTAssertTrue(candidate.isPlayable)
        }
    }
}
