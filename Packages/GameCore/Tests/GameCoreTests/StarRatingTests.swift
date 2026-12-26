import XCTest
@testable import GameCore

final class StarRatingTests: XCTestCase {
    private let rule = StarRule(twoMoves: 3, threeMoves: 7, twoScore: 10_000, threeScore: 15_000)

    func testEitherSparingMovesOrAHighScoreShines() {
        XCTAssertEqual(rule.stars(movesUsed: 18, of: 25, score: 0), 3)
        XCTAssertEqual(rule.stars(movesUsed: 25, of: 25, score: 15_000), 3)
        XCTAssertEqual(rule.stars(movesUsed: 22, of: 25, score: 0), 2)
        XCTAssertEqual(rule.stars(movesUsed: 25, of: 25, score: 10_000), 2)
        XCTAssertEqual(rule.stars(movesUsed: 25, of: 25, score: 9_999), 1)
    }

    func testExtraMovesNeverBuyStars() {
        XCTAssertEqual(rule.stars(movesUsed: 26, of: 25, score: 99_000), 1)
        XCTAssertNil(rule.missing(movesUsed: 26, of: 25, score: 99_000))
    }

    func testMissingNamesTheNextStar() throws {
        let one = try XCTUnwrap(rule.missing(movesUsed: 24, of: 25, score: 8_000))
        XCTAssertEqual(one.stars, 2); XCTAssertEqual(one.moves, 2); XCTAssertEqual(one.points, 2_000)
        XCTAssertNil(rule.missing(movesUsed: 10, of: 25, score: 0))
    }

    func testRewardsPayForProgressAndNotForRepetition() {
        XCTAssertEqual(VictoryReward.coins(earned: 3, before: 0, isFirstWin: true, isFinale: false), 2_500)
        XCTAssertEqual(VictoryReward.coins(earned: 3, before: 1, isFirstWin: false, isFinale: true), 800)
        XCTAssertEqual(VictoryReward.coins(earned: 2, before: 3, isFirstWin: false, isFinale: false), 200)
    }

    func testEveryLevelIsMeasuredAndStarsAreFairlySpread() throws {
        for level in LevelCatalog.bundled.levels {
            let rule = level.starRule, two = try XCTUnwrap(rule.twoScore), three = try XCTUnwrap(rule.threeScore)
            XCTAssertLessThan(level.goal(.score)?.target ?? 0, two, "Level \(level.levelId): meeting the goal alone is one star.")
            XCTAssertLessThan(two, three)
            XCTAssertLessThan(rule.threeMoves, level.moves)
        }
        for id in [1, 15, 30, 55] {
            let shares = LevelValidator.starShares(LevelCatalog.bundled.levels[id - 1], runs: 120)
            XCTAssertGreaterThan(shares[2], 0.20, "Level \(id)"); XCTAssertLessThan(shares[2], 0.65, "Level \(id)")
        }
    }
}
