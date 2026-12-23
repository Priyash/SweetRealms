import XCTest
@testable import GameCore

final class RareMatchTests: XCTestCase {
    private func point(_ row: Int, _ column: Int) -> GridPoint { GridPoint(row: row, column: column) }

    /// No lines and no squares: safe canvas for exact clear-set assertions.
    private func quietBoard() -> [[Gem?]] {
        (0..<GameEngine.size).map { row in
            (0..<GameEngine.size).map { column in
                Optional(Gem(kind: GemKind(rawValue: (row + column * 2) % 6) ?? .pearl))
            }
        }
    }

    /// Ruby at (3,3) (3,4) (4,3); moving the ruby from (4,5) to (4,4) completes the square.
    private func almostSquareBoard() -> [[Gem?]] {
        var board = quietBoard()
        for row in 2...5 {
            for column in 2...6 where board[row][column]?.kind == .ruby {
                board[row][column] = Gem(kind: .pearl)
            }
        }
        for cell in [(3, 3), (3, 4), (4, 3), (4, 5)] { board[cell.0][cell.1] = Gem(kind: .ruby) }
        board[4][4] = Gem(kind: .citrine)
        return board
    }

    private func engine(_ board: [[Gem?]], blockers: [GridPoint: Int] = [:], script: [GemKind] = []) -> GameEngine {
        GameEngine(seedBoard: board, blockers: blockers, seed: 77, resolutionWaveLimit: 30, refillScript: script)
    }

    // MARK: Heartlight Wrapped Jewel

    func testCompletingASquareIsLegalAndCreatesAHeartlightJewel() throws {
        var engine = engine(almostSquareBoard())
        XCTAssertTrue(engine.matches(in: engine.board).isEmpty)
        XCTAssertTrue(engine.legalMoves().contains { $0.0 == point(4, 4) && $0.1 == point(4, 5) },
                      "A swap that only completes a square must be offered as a legal move")

        let movedID = try XCTUnwrap(engine.board[4][5]).id
        let result = engine.swap(point(4, 5), point(4, 4))

        XCTAssertTrue(result.isValid)
        XCTAssertEqual(result.createdPower, .heartlight)
        let firstWave = try XCTUnwrap(result.events.first { $0.phase == .matchCleared })
        XCTAssertEqual(firstWave.affected, [point(3, 3), point(3, 4), point(4, 3)],
                       "The jewel itself must survive the match that created it")
        XCTAssertEqual(result.rareRewards.first?.kind, .heartlightJewel)
        XCTAssertEqual(Set(result.rareRewards.first?.points ?? []),
                       [point(3, 3), point(3, 4), point(4, 3), point(4, 4)])
        XCTAssertEqual(result.events.prefix(2).map(\.phase), [.swapCommitted, .rareReward])
        let survivor = engine.board.flatMap { $0 }.compactMap { $0 }.first { $0.id == movedID }
        XCTAssertTrue(survivor == nil || survivor?.power == .heartlight)
    }

    func testAnExistingSquareIsNeverClearedByGravityOrRefill() {
        var board = quietBoard()
        // Fence the square with a different colour so only the 2x2 is under test.
        for row in 5...7 { for column in 0...2 { board[row][column] = Gem(kind: (row + column).isMultiple(of: 2) ? .pearl : .citrine) } }
        for cell in [(6, 0), (6, 1), (7, 0), (7, 1)] { board[cell.0][cell.1] = Gem(kind: .amethyst) }
        let engine = engine(board)
        XCTAssertTrue(engine.matches(in: engine.board).isEmpty, "Squares are a player reward, not an automatic match")
    }

    func testFiveInALineStillOutranksASquare() {
        var board = quietBoard()
        for column in 1...5 where column != 3 { board[4][column] = Gem(kind: .ruby) }
        board[4][3] = Gem(kind: .citrine)
        board[3][3] = Gem(kind: .ruby)
        board[5][3] = Gem(kind: .pearl)
        board[5][2] = Gem(kind: .sapphire)
        board[2][3] = Gem(kind: .pearl)
        var engine = engine(board)
        XCTAssertEqual(engine.swap(point(3, 3), point(4, 3)).createdPower, .prism)
    }

    func testHeartlightBlastClearsRadiusTwoWithoutCorners() throws {
        var board = quietBoard()
        board[4][4] = Gem(kind: .ruby, power: .heartlight)
        board[4][3] = Gem(kind: .sapphire)
        var engine = engine(board)
        let result = engine.swap(point(4, 4), point(4, 3))
        let clear = try XCTUnwrap(result.events.first { $0.phase == .matchCleared })
        XCTAssertEqual(clear.affected.count, 21)
        XCTAssertFalse(clear.affected.contains(point(2, 1)))
        XCTAssertTrue(clear.affected.contains(point(2, 3)))
        XCTAssertTrue(clear.affected.contains(point(4, 5)))
    }

    func testHeartlightBlastHitsBlockersTwice() throws {
        var board = quietBoard()
        board[4][4] = Gem(kind: .ruby, power: .heartlight)
        board[4][3] = Gem(kind: .sapphire)
        // (3,2) is inside the blast; (4,0) is only next to it.
        var engine = engine(board, blockers: [point(3, 2): 3, point(4, 0): 3])
        let result = engine.swap(point(4, 4), point(4, 3))
        let hit = try XCTUnwrap(result.events.first { $0.phase == .blockersDamaged })
        let byPoint = Dictionary(uniqueKeysWithValues: hit.blockerChanges.map { ($0.point, $0) })
        XCTAssertEqual(byPoint[point(3, 2)]?.remainingHitPoints, 1)
        XCTAssertEqual(byPoint[point(4, 0)]?.remainingHitPoints, 2)
    }

    // MARK: Prismatic Surge

    func testSurgeChargeGrowsWithMatchQualityAndCascadeDepth() {
        XCTAssertEqual(RareMatchRules.surgeCharge(forCascades: 1), 0)
        XCTAssertEqual(RareMatchRules.surgeCharge(forCascades: 2), 6)
        XCTAssertEqual(RareMatchRules.surgeCharge(forCascades: 4), 36)
        XCTAssertLessThan(RareMatchRules.surgeCharge(forCreated: .row), RareMatchRules.surgeCharge(forCreated: .bomb))
        XCTAssertLessThan(RareMatchRules.surgeCharge(forCreated: .bomb), RareMatchRules.surgeCharge(forCreated: .heartlight))
        XCTAssertLessThan(RareMatchRules.surgeCharge(forCreated: .heartlight), RareMatchRules.surgeCharge(forCreated: .prism))
    }

    func testPlayedCampaignReleasesSurgesThatPreserveColourIdentityAndStability() {
        var surges = 0
        for seed in 1...6 {
            var engine = GameEngine(seed: UInt64(seed * 97))
            for _ in 0..<60 {
                guard let move = engine.legalMoves().last else { break }
                let result = engine.swap(move.0, move.1)
                XCTAssertTrue((0..<RareMatchRules.surgeCapacity).contains(engine.surgeCharge))
                XCTAssertEqual(result.events.last?.phase, .turnCompleted)
                XCTAssertEqual(result.events.last?.board, engine.board,
                               "The closing checkpoint must include the transformed jewels")
                XCTAssertTrue(engine.isPlayable)
                guard let index = result.events.firstIndex(where: { $0.rareReward?.kind == .prismaticSurge }),
                      let reward = result.events[index].rareReward else { continue }
                surges += 1
                XCTAssertEqual(reward.points.count, RareMatchRules.surgeTransformCount(tier: reward.tier))
                XCTAssertEqual(reward.points.count, reward.powers.count)
                let before = result.events[..<index].last { $0.phase == .boardRefilled || $0.phase == .boardRecovered }?.board
                for (point, power) in zip(reward.points, reward.powers) {
                    let after = engine.board[point.row][point.column]
                    XCTAssertEqual(after?.power, power)
                    XCTAssertEqual(after?.id, before?[point.row][point.column]?.id)
                    XCTAssertEqual(after?.kind, before?[point.row][point.column]?.kind)
                }
            }
        }
        XCTAssertGreaterThan(surges, 3)
    }

    func testPurchasedBoostersNeverFeedTheRewardMeters() {
        var engine = GameEngine(seed: 4)
        _ = engine.activatePrism(kind: .ruby)
        _ = engine.activateHammer(at: point(3, 3))
        XCTAssertEqual(engine.surgeCharge, 0)
        XCTAssertEqual(engine.overdriveTier, 0)
    }

    // MARK: Heartlight Overdrive

    private func chainBoard() -> [[Gem?]] {
        var board = quietBoard()
        board[4][1] = Gem(kind: .ruby, power: .row)
        board[4][2] = Gem(kind: .sapphire)
        board[4][5] = Gem(kind: .emerald, power: .column)
        board[1][5] = Gem(kind: .pearl, power: .bomb)
        return board
    }

    func testChainingThreePowersStartsOverdriveForTheNextMoves() throws {
        var engine = engine(chainBoard())
        let result = engine.swap(point(4, 1), point(4, 2))
        XCTAssertGreaterThanOrEqual(result.powerChain, 3)
        XCTAssertEqual(result.overdriveBonus, 0, "The move that starts Overdrive is scored normally")
        let reward = try XCTUnwrap(result.rareRewards.first { $0.kind == .heartlightOverdrive })
        XCTAssertEqual(engine.overdriveTier, reward.tier)
        XCTAssertEqual(engine.overdriveMovesRemaining, RareMatchRules.overdriveDuration)

        let multiplier = engine.overdriveMultiplier
        XCTAssertGreaterThanOrEqual(multiplier, 2)
        let move = try XCTUnwrap(engine.legalMoves().first)
        let boosted = engine.swap(move.0, move.1)
        XCTAssertEqual(boosted.score, (boosted.score - boosted.overdriveBonus) * multiplier)
        XCTAssertGreaterThan(boosted.overdriveBonus, 0)
    }

    func testOverdriveExpiresAndRejectedSwapsDoNotSpendIt() throws {
        var engine = engine(chainBoard())
        _ = engine.swap(point(4, 1), point(4, 2))
        let moves = engine.overdriveMovesRemaining
        let legal = Set(engine.legalMoves().map { "\($0.0)\($0.1)" })
        rejected: for row in 0..<8 {
            for column in 0..<7 where !legal.contains("\(point(row, column))\(point(row, column + 1))") {
                XCTAssertFalse(engine.swap(point(row, column), point(row, column + 1)).isValid)
                break rejected
            }
        }
        XCTAssertEqual(engine.overdriveMovesRemaining, moves)

        for _ in 0..<40 where engine.overdriveMovesRemaining > 0 {
            guard let move = engine.legalMoves().first(where: {
                engine.board[$0.0.row][$0.0.column]?.power == GemPower.none &&
                    engine.board[$0.1.row][$0.1.column]?.power == GemPower.none
            }) else { break }
            _ = engine.swap(move.0, move.1)
        }
        XCTAssertEqual(engine.overdriveMovesRemaining, 0)
        XCTAssertEqual(engine.overdriveTier, 0)
        XCTAssertEqual(engine.overdriveMultiplier, 1)
    }

    func testTiersEscalateWithChainLength() {
        XCTAssertEqual((0...8).map(RareMatchRules.overdriveTier(forChain:)), [0, 0, 0, 1, 2, 2, 3, 3, 3])
        XCTAssertEqual((0...3).map(RareMatchRules.overdriveMultiplier(tier:)), [1, 2, 3, 4])
    }

    // MARK: Persistence and determinism

    func testRewardStateSurvivesSaveAndLegacySavesLoadWithEmptyMeters() throws {
        var engine = engine(chainBoard())
        _ = engine.swap(point(4, 1), point(4, 2))
        let data = try JSONEncoder().encode(engine)
        let restored = try JSONDecoder().decode(GameEngine.self, from: data)
        XCTAssertEqual(restored.surgeCharge, engine.surgeCharge)
        XCTAssertEqual(restored.overdriveTier, engine.overdriveTier)
        XCTAssertEqual(restored.overdriveMovesRemaining, engine.overdriveMovesRemaining)

        var legacy = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        for key in ["surgeCharge", "surgesReleased", "overdriveTier", "overdriveMovesRemaining"] { legacy[key] = nil }
        let old = try JSONDecoder().decode(GameEngine.self, from: JSONSerialization.data(withJSONObject: legacy))
        XCTAssertEqual(old.surgeCharge, 0)
        XCTAssertEqual(old.overdriveMultiplier, 1)
        XCTAssertEqual(old.board, engine.board)
    }

    func testSameSeedAndMovesProduceTheSameRewards() {
        func play() -> [String] {
            var engine = GameEngine(seed: 1234)
            return (0..<40).flatMap { _ -> [String] in
                guard let move = engine.legalMoves().last else { return [] }
                return engine.swap(move.0, move.1).rareRewards.map { "\($0.kind)-\($0.tier)-\($0.points)" }
            }
        }
        XCTAssertEqual(play(), play())
    }
}
