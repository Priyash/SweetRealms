import XCTest
@testable import GameCore

final class GameEngineTests: XCTestCase {
    private func cleanBoard() -> [[Gem?]] {
        (0..<8).map { row in
            (0..<8).map { column in
                Optional(Gem(kind: GemKind(rawValue: (row + column * 2) % 6) ?? .pearl))
            }
        }
    }

    private func makeThreeMatchFixture() -> [[Gem?]] {
        var board = cleanBoard()
        board[3][0] = Gem(kind: .ruby)
        board[3][1] = Gem(kind: .sapphire)
        board[3][2] = Gem(kind: .ruby)
        board[4][1] = Gem(kind: .ruby)
        return board
    }

    func testNewBoardIsEightByEightWithoutFreeMatchesAndHasMove() {
        let engine = GameEngine()
        XCTAssertEqual(engine.board.count, 8)
        XCTAssertTrue(engine.board.allSatisfy { $0.count == 8 })
        XCTAssertTrue(engine.matches(in: engine.board).isEmpty)
        XCTAssertTrue(engine.hasPossibleMoves())
    }

    func testFindsExactlyThreeAfterValidSwapAndCollectsThem() {
        var engine = GameEngine(seedBoard: makeThreeMatchFixture())
        let result = engine.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))
        XCTAssertTrue(result.isValid)
        XCTAssertGreaterThanOrEqual(result.collected[.ruby, default: 0], 3)
        XCTAssertGreaterThanOrEqual(result.score, 180)
    }

    func testNonAdjacentSwapIsRejected() {
        var engine = GameEngine(seedBoard: cleanBoard())
        let before = engine.board
        let result = engine.swap(GridPoint(row: 0, column: 0), GridPoint(row: 7, column: 7))
        XCTAssertFalse(result.isValid)
        XCTAssertEqual(engine.board, before)
    }

    func testAdjacentSwapWithoutMatchRestoresBoard() {
        var engine = GameEngine(seedBoard: cleanBoard())
        let before = engine.board
        let result = engine.swap(GridPoint(row: 7, column: 0), GridPoint(row: 7, column: 1))
        XCTAssertFalse(result.isValid)
        XCTAssertEqual(engine.board, before)
    }

    func testFourInARowCreatesLineBlastGem() {
        var board = cleanBoard()
        board[3][0] = Gem(kind: .ruby)
        board[3][1] = Gem(kind: .ruby)
        board[3][2] = Gem(kind: .sapphire)
        board[3][3] = Gem(kind: .ruby)
        board[3][4] = Gem(kind: .sapphire)
        board[2][2] = Gem(kind: .ruby)
        var engine = GameEngine(seedBoard: board)
        let result = engine.swap(GridPoint(row: 3, column: 2), GridPoint(row: 2, column: 2))
        XCTAssertTrue(result.isValid)
        XCTAssertEqual(result.createdPower, .row)
    }

    func testFiveInARowCreatesPrismGem() {
        var board = cleanBoard()
        board[3][0] = Gem(kind: .ruby)
        board[3][1] = Gem(kind: .ruby)
        board[3][2] = Gem(kind: .sapphire)
        board[3][3] = Gem(kind: .ruby)
        board[3][4] = Gem(kind: .ruby)
        board[3][5] = Gem(kind: .sapphire)
        board[2][2] = Gem(kind: .ruby)
        var engine = GameEngine(seedBoard: board)
        let result = engine.swap(GridPoint(row: 3, column: 2), GridPoint(row: 2, column: 2))
        XCTAssertTrue(result.isValid)
        XCTAssertEqual(result.createdPower, .prism)
        XCTAssertEqual(engine.board[3][2]?.power, .prism)
    }

    func testMatchedLineBlastClearsEntireRow() {
        var board = cleanBoard()
        board[2][0] = Gem(kind: .ruby, power: .row)
        board[2][1] = Gem(kind: .ruby)
        board[2][2] = Gem(kind: .sapphire)
        board[1][2] = Gem(kind: .ruby)
        var engine = GameEngine(seedBoard: board)
        let result = engine.swap(GridPoint(row: 2, column: 2), GridPoint(row: 1, column: 2))
        XCTAssertTrue(result.isValid)
        XCTAssertTrue((0..<8).allSatisfy { result.cleared.contains(GridPoint(row: 2, column: $0)) })
    }

    func testRowColumnSpecialComboClearsCross() {
        var board = cleanBoard()
        board[3][3] = Gem(kind: .ruby, power: .row)
        board[3][4] = Gem(kind: .sapphire, power: .column)
        var engine = GameEngine(seedBoard: board)
        let result = engine.swap(GridPoint(row: 3, column: 3), GridPoint(row: 3, column: 4))
        XCTAssertTrue(result.isValid)
        XCTAssertTrue(result.events.contains { event in
            event.phase == .specialActivated && event.specialActivations.contains {
                $0.power == .row && $0.point == GridPoint(row: 3, column: 4)
            }
        })
        XCTAssertTrue(result.events.contains { event in
            event.phase == .specialActivated && event.specialActivations.contains {
                $0.power == .column && $0.point == GridPoint(row: 3, column: 3)
            }
        })
        XCTAssertTrue((0..<8).allSatisfy { result.cleared.contains(GridPoint(row: 3, column: $0)) })
        XCTAssertTrue((0..<8).allSatisfy { result.cleared.contains(GridPoint(row: $0, column: 3)) })
    }

    func testBlockerLosesHitPointWhenAdjacentMatchClears() {
        let board = makeThreeMatchFixture()
        let blocker = GridPoint(row: 3, column: 3)
        var engine = GameEngine(seedBoard: board, blockers: [blocker: 2])
        let result = engine.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))
        XCTAssertTrue(result.isValid)
        XCTAssertEqual(engine.blockers[blocker], 1)
        XCTAssertEqual(result.blockersCleared, 0)
    }

    func testBombGemClearsThreeByThreeArea() {
        var board = cleanBoard()
        board[3][3] = Gem(kind: .ruby, power: .bomb)
        board[3][4] = Gem(kind: .sapphire)
        var engine = GameEngine(seedBoard: board)
        let result = engine.swap(GridPoint(row: 3, column: 3), GridPoint(row: 3, column: 4))
        XCTAssertTrue(result.isValid)
        XCTAssertTrue(result.events.contains { event in
            event.phase == .specialActivated && event.specialActivations.contains {
                $0.power == .bomb && $0.point == GridPoint(row: 3, column: 4)
            }
        })
        for row in 2...4 {
            for col in 3...5 {
                XCTAssertTrue(result.cleared.contains(GridPoint(row: row, column: col)))
            }
        }
    }

    func testPrismAndColourGemClearEveryGemOfThatColour() {
        var board = cleanBoard()
        board[3][3] = Gem(kind: .pearl, power: .prism)
        board[3][4] = Gem(kind: .ruby)
        let rubyPositions = Set((0..<8).flatMap { row in
            (0..<8).compactMap { col in board[row][col]?.kind == .ruby ? GridPoint(row: row, column: col) : nil }
        })
        var engine = GameEngine(seedBoard: board)
        let result = engine.swap(GridPoint(row: 3, column: 3), GridPoint(row: 3, column: 4))
        XCTAssertTrue(result.isValid)
        XCTAssertTrue(rubyPositions.isSubset(of: result.cleared))
    }

    func testDoublePrismClearsEntireBoard() {
        var board = cleanBoard()
        board[3][3] = Gem(kind: .ruby, power: .prism)
        board[3][4] = Gem(kind: .sapphire, power: .prism)
        var engine = GameEngine(seedBoard: board)
        let result = engine.swap(GridPoint(row: 3, column: 3), GridPoint(row: 3, column: 4))
        XCTAssertTrue(result.isValid)
        let activatedPrisms = result.events
            .filter { $0.phase == .specialActivated }
            .flatMap(\.specialActivations)
            .filter { $0.power == .prism }
        XCTAssertEqual(Set(activatedPrisms.map(\.point)),
                       Set([GridPoint(row: 3, column: 3), GridPoint(row: 3, column: 4)]))
        XCTAssertEqual(result.cleared.count, 64)
    }

    func testOneHitBreaksCrystalLock() {
        var engine = GameEngine(seedBoard: makeThreeMatchFixture(), blockers: [GridPoint(row: 3, column: 3): 1])
        let result = engine.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))
        XCTAssertTrue(result.isValid)
        XCTAssertEqual(result.blockersCleared, 1)
        XCTAssertNil(engine.blockers[GridPoint(row: 3, column: 3)])
    }

    func testShuffleLeavesBoardPlayableAndWithoutImmediateMatches() {
        var engine = GameEngine(seedBoard: cleanBoard())
        engine.shuffle()
        XCTAssertTrue(engine.matches(in: engine.board).isEmpty)
        XCTAssertTrue(engine.hasPossibleMoves())
    }


    func testSingleRowSpecialActivatesWhenSwappedWithNormalGem() {
        var board = cleanBoard()
        board[3][3] = Gem(kind: .ruby, power: .row)
        board[3][4] = Gem(kind: .sapphire)
        var engine = GameEngine(seedBoard: board)
        let result = engine.swap(GridPoint(row: 3, column: 3), GridPoint(row: 3, column: 4))
        XCTAssertTrue(result.isValid)
        XCTAssertTrue(result.events.contains { event in
            event.phase == .specialActivated && event.specialActivations.contains {
                $0.power == .row && $0.point == GridPoint(row: 3, column: 4)
            }
        })
        XCTAssertTrue((0..<8).allSatisfy { result.cleared.contains(GridPoint(row: 3, column: $0)) })
    }

    func testSingleColumnSpecialActivatesWhenSwappedFromSecondPosition() {
        var board = cleanBoard()
        board[3][3] = Gem(kind: .ruby)
        board[3][4] = Gem(kind: .sapphire, power: .column)
        var engine = GameEngine(seedBoard: board)
        let result = engine.swap(GridPoint(row: 3, column: 3), GridPoint(row: 3, column: 4))
        XCTAssertTrue(result.isValid)
        XCTAssertTrue(result.events.contains { event in
            event.phase == .specialActivated && event.specialActivations.contains {
                $0.power == .column && $0.point == GridPoint(row: 3, column: 3)
            }
        })
        XCTAssertTrue((0..<8).allSatisfy { result.cleared.contains(GridPoint(row: $0, column: 3)) })
    }

    func testBlastDirectlyDamagesBlockerOnItsPath() {
        var board = cleanBoard()
        board[3][3] = Gem(kind: .ruby, power: .row)
        board[3][4] = Gem(kind: .sapphire)
        let blocker = GridPoint(row: 3, column: 6)
        var engine = GameEngine(seedBoard: board, blockers: [blocker: 2])
        let result = engine.swap(GridPoint(row: 3, column: 3), GridPoint(row: 3, column: 4))
        XCTAssertTrue(result.isValid)
        XCTAssertEqual(engine.blockers[blocker], 1)
        XCTAssertEqual(result.blockersCleared, 0)
    }

    func testOverlappingBombBlastDamagesEachBlockerOnlyOncePerWave() {
        var board = cleanBoard()
        board[3][3] = Gem(kind: .ruby, power: .bomb)
        board[3][4] = Gem(kind: .sapphire)
        let blocker = GridPoint(row: 4, column: 4)
        var engine = GameEngine(seedBoard: board, blockers: [blocker: 2], seed: 17)

        let result = engine.swap(GridPoint(row: 3, column: 3), GridPoint(row: 3, column: 4))

        XCTAssertTrue(result.isValid)
        XCTAssertEqual(engine.blockers[blocker], 1,
                       "A blocker intersected by several cells in one blast must lose one hit point, not several.")
        XCTAssertEqual(result.blockersCleared, 0)
        XCTAssertTrue(engine.matches(in: engine.board).isEmpty)
    }

    func testHintReturnsAdjacentMove() {
        let engine = GameEngine()
        let hint = engine.hint()
        XCTAssertNotNil(hint)
        if let hint {
            XCTAssertEqual(abs(hint.0.row - hint.1.row) + abs(hint.0.column - hint.1.column), 1)
        }
    }


    func testImpossibleBlockerTopologyIsReportedAsUnplayable() {
        let blockers = Dictionary(
            (0..<GameEngine.size).flatMap { row in
                (0..<GameEngine.size).map { column in
                    (GridPoint(row: row, column: column), 1)
                }
            },
            uniquingKeysWith: { first, _ in first }
        )
        var engine = GameEngine(blockers: blockers, seed: 99)
        XCTAssertFalse(engine.isPlayable)
        XCTAssertFalse(engine.shuffle())
        XCTAssertFalse(engine.isPlayable)
    }

    func testShuffleReportsSuccessfulStablePlayableRecovery() {
        var engine = GameEngine(seedBoard: cleanBoard(), seed: 123)
        XCTAssertTrue(engine.shuffle())
        XCTAssertTrue(engine.isPlayable)
        XCTAssertTrue(engine.matches(in: engine.board).isEmpty)
        XCTAssertTrue(engine.hasPossibleMoves())
    }

    func testSeededBoardGenerationIsReproducible() {
        let first = GameEngine(blockers: [:], seed: 42)
        let second = GameEngine(blockers: [:], seed: 42)
        XCTAssertEqual(first.board, second.board)
        XCTAssertTrue(first.matches(in: first.board).isEmpty)
        XCTAssertTrue(first.hasPossibleMoves())
    }

    func testInvalidOutOfBoundsAndBlockedSwapsAreNoOps() {
        let fixture = cleanBoard()
        let blocked = GridPoint(row: 3, column: 3)
        var engine = GameEngine(seedBoard: fixture, blockers: [blocked: 2], seed: 91)
        let originalBoard = engine.board
        let originalBlockers = engine.blockers

        let outOfBounds = engine.swap(GridPoint(row: -1, column: 0), GridPoint(row: 0, column: 0))
        let blockedSwap = engine.swap(GridPoint(row: 3, column: 2), blocked)

        XCTAssertFalse(outOfBounds.isValid)
        XCTAssertFalse(blockedSwap.isValid)
        XCTAssertEqual(engine.board, originalBoard)
        XCTAssertEqual(engine.blockers, originalBlockers)
        XCTAssertTrue(outOfBounds.events.isEmpty)
        XCTAssertTrue(blockedSwap.events.isEmpty)
    }

    func testEveryTurnCheckpointContainsAValidBoardAndBlockerSnapshot() {
        let fixture = makeThreeMatchFixture()
        let blocker = GridPoint(row: 3, column: 3)
        var engine = GameEngine(seedBoard: fixture, blockers: [blocker: 2], seed: 314)
        let result = engine.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))

        XCTAssertTrue(result.isValid)
        XCTAssertFalse(result.events.isEmpty)
        for event in result.events {
            XCTAssertEqual(event.board.count, GameEngine.size)
            XCTAssertTrue(event.board.allSatisfy { $0.count == GameEngine.size })
            let snapshotIDs = event.board.flatMap { $0 }.compactMap { $0?.id }
            XCTAssertEqual(Set(snapshotIDs).count, snapshotIDs.count,
                           "Every immutable event checkpoint must retain unique gem identities")
            XCTAssertFalse(snapshotIDs.contains(.legacy))
            XCTAssertTrue(event.blockers.allSatisfy { point, hitPoints in
                (0..<GameEngine.size).contains(point.row) &&
                (0..<GameEngine.size).contains(point.column) &&
                hitPoints > 0
            })
            let expectedHitPoints = event.phase == .swapCommitted
                || (event.phase == .cascadeStarted && event.cascadeIndex == 1) ? 2 : 1
            XCTAssertEqual(event.blockers[blocker], expectedHitPoints,
                           "Each checkpoint must expose blocker state at its exact turn phase.")
        }
        XCTAssertEqual(result.events.last?.phase, .turnCompleted)
        XCTAssertEqual(result.events.last?.board, engine.board)
        XCTAssertEqual(result.events.last?.blockers, engine.blockers)
    }

    func testTurnEventsExposeOrderedPhasesForEveryCascade() {
        var engine = GameEngine(seedBoard: makeThreeMatchFixture(), seed: 20261218)
        let result = engine.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))

        XCTAssertEqual(result.events.first?.phase, .swapCommitted)
        for cascade in 1...result.cascades {
            let phases = result.events.filter { $0.cascadeIndex == cascade }.map(\.phase)
            guard let started = phases.firstIndex(of: .cascadeStarted),
                  let cleared = phases.firstIndex(of: .matchCleared),
                  let fell = phases.firstIndex(of: .gemsFell),
                  let spawned = phases.firstIndex(of: .gemsSpawned),
                  let refilled = phases.firstIndex(of: .boardRefilled) else {
                return XCTFail("Cascade \(cascade) is missing an animation checkpoint: \(phases)")
            }
            XCTAssertLessThan(started, cleared)
            XCTAssertLessThan(cleared, fell)
            XCTAssertLessThan(fell, spawned)
            XCTAssertLessThan(spawned, refilled)
        }
        XCTAssertEqual(result.events.last?.phase, .turnCompleted)
        XCTAssertFalse(result.resolutionLimitReached)
        XCTAssertTrue(result.boardPlayable)
    }

    func testTurnEventDiffsRetainGemIdentityAndBlockerHitPoints() {
        let crackedBlocker = GridPoint(row: 3, column: 3)
        let brokenBlocker = GridPoint(row: 2, column: 2)
        var engine = GameEngine(seedBoard: makeThreeMatchFixture(),
                                blockers: [crackedBlocker: 2, brokenBlocker: 1], seed: 314)
        let result = engine.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))

        let blockerEvent = result.events.first { $0.phase == .blockersDamaged }
        let crackedChange = blockerEvent?.blockerChanges.first { $0.point == crackedBlocker }
        let brokenChange = blockerEvent?.blockerChanges.first { $0.point == brokenBlocker }
        XCTAssertEqual(crackedChange?.previousHitPoints, 2)
        XCTAssertEqual(crackedChange?.remainingHitPoints, 1)
        XCTAssertEqual(brokenChange?.previousHitPoints, 1)
        XCTAssertEqual(brokenChange?.remainingHitPoints, 0)
        XCTAssertNil(blockerEvent?.blockers[brokenBlocker])

        let fallEvent = result.events.first { $0.phase == .gemsFell }
        let clearEvent = result.events.first { $0.phase == .matchCleared }
        XCTAssertFalse(fallEvent?.gemMovements.isEmpty ?? true)
        for movement in fallEvent?.gemMovements ?? [] {
            XCTAssertEqual(clearEvent?.board[movement.from.row][movement.from.column]?.id, movement.identity)
            XCTAssertEqual(fallEvent?.board[movement.to.row][movement.to.column]?.id, movement.identity)
        }

        let spawnEvent = result.events.first { $0.phase == .gemsSpawned }
        XCTAssertFalse(spawnEvent?.spawnedGems.isEmpty ?? true)
        for spawn in spawnEvent?.spawnedGems ?? [] {
            XCTAssertEqual(spawnEvent?.board[spawn.point.row][spawn.point.column]?.id, spawn.identity)
            XCTAssertEqual(spawnEvent?.board[spawn.point.row][spawn.point.column]?.kind, spawn.kind)
        }
    }

    func testResolutionEmitsOrderedCheckpointsAndPlayableFinalBoard() {
        let board = makeThreeMatchFixture()
        var engine = GameEngine(seedBoard: board, seed: 7)
        let result = engine.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))
        XCTAssertTrue(result.isValid)
        XCTAssertFalse(result.events.isEmpty)
        XCTAssertEqual(result.events.first?.phase, .swapCommitted)
        XCTAssertEqual(result.events.last?.phase, .turnCompleted)
        XCTAssertTrue(result.events.contains { $0.phase == .cascadeStarted })
        XCTAssertTrue(result.events.contains { $0.phase == .matchCleared })
        XCTAssertTrue(result.events.contains { $0.phase == .gemsFell })
        XCTAssertTrue(result.events.contains { $0.phase == .gemsSpawned })
        XCTAssertTrue(result.events.contains { $0.phase == .boardRefilled })
        XCTAssertTrue(result.boardPlayable)
        XCTAssertTrue(engine.matches(in: engine.board).isEmpty)
        XCTAssertTrue(engine.hasPossibleMoves())
    }

    func testSeededRefillsProduceSameFinalBoardForSameInput() {
        let fixture = makeThreeMatchFixture()
        var first = GameEngine(seedBoard: fixture, seed: 1234)
        var second = GameEngine(seedBoard: fixture, seed: 1234)
        let a = first.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))
        let b = second.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))
        XCTAssertEqual(first.board, second.board)
        XCTAssertEqual(a.score, b.score)
        XCTAssertEqual(a.collected, b.collected)
        XCTAssertEqual(a.cascades, b.cascades)
        XCTAssertEqual(a.events.map(\.phase), b.events.map(\.phase))
        XCTAssertEqual(a.events.map(\.gemMovements), b.events.map(\.gemMovements))
        XCTAssertEqual(a.events.map(\.spawnedGems), b.events.map(\.spawnedGems))
    }

    func testGeneratedBoardsRemainPlayableAcrossManySeedsAndBlockerLayouts() {
        let blockerLayouts: [[GridPoint: Int]] = [
            [:],
            [GridPoint(row: 3, column: 3): 1],
            [GridPoint(row: 1, column: 2): 2, GridPoint(row: 5, column: 5): 1],
            [GridPoint(row: 2, column: 2): 1, GridPoint(row: 2, column: 5): 1,
             GridPoint(row: 5, column: 2): 1, GridPoint(row: 5, column: 5): 1]
        ]

        for seed in 0..<64 {
            for blockers in blockerLayouts {
                let engine = GameEngine(blockers: blockers, seed: UInt64(seed))
                XCTAssertTrue(engine.matches(in: engine.board).isEmpty,
                              "Seed \\(seed) produced a starting match with blockers \\(blockers)")
                XCTAssertTrue(engine.hasPossibleMoves(),
                              "Seed \\(seed) produced an unplayable board with blockers \\(blockers)")
            }
        }
    }

    func testResolutionRemainsDeterministicAcrossSeededRefillStressCases() {
        let fixture = makeThreeMatchFixture()
        for seed in 0..<64 {
            var first = GameEngine(seedBoard: fixture, seed: UInt64(seed))
            var second = GameEngine(seedBoard: fixture, seed: UInt64(seed))
            let moveA = first.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))
            let moveB = second.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))

            XCTAssertEqual(first.board, second.board, "Final board diverged for seed \\(seed)")
            XCTAssertEqual(moveA.score, moveB.score, "Score diverged for seed \\(seed)")
            XCTAssertEqual(moveA.events.map(\.phase), moveB.events.map(\.phase),
                           "Resolution phases diverged for seed \\(seed)")
            XCTAssertTrue(first.matches(in: first.board).isEmpty,
                          "Resolution left a match for seed \\(seed)")
            XCTAssertTrue(moveA.boardPlayable,
                          "Resolution did not recover a playable board for seed \\(seed)")
            XCTAssertTrue(first.hasPossibleMoves(),
                          "Resolution left no legal move for seed \\(seed)")
        }
    }

    func testEngineCodableRoundTripPreservesBoardBlockersAndRandomGenerator() throws {
        var original = GameEngine(blockers: [GridPoint(row: 2, column: 2): 2], seed: 20261217)
        let encoded = try JSONEncoder().encode(original)
        var restored = try JSONDecoder().decode(GameEngine.self, from: encoded)
        XCTAssertEqual(original.board, restored.board)
        XCTAssertEqual(original.blockers, restored.blockers)
        XCTAssertEqual(original.shuffle(), restored.shuffle())
        XCTAssertEqual(original.board, restored.board,
                       "Restored random-generator state must produce the same subsequent shuffle.")
    }


    func testEveryGemReceivesUniqueStableIdentityIncludingLegacyFixtureCells() {
        let engine = GameEngine(seedBoard: cleanBoard(), seed: 31415)
        let gems = engine.board.flatMap { $0 }.compactMap { $0 }
        let identities = gems.map(\.id)
        XCTAssertEqual(identities.count, 64)
        XCTAssertFalse(identities.contains(.legacy))
        XCTAssertEqual(Set(identities).count, identities.count)

        let generated = GameEngine(seed: 2718)
        let generatedIDs = generated.board.flatMap { $0 }.compactMap { $0?.id }
        XCTAssertEqual(Set(generatedIDs).count, generatedIDs.count)
        XCTAssertFalse(generatedIDs.contains(.legacy))
    }


    func testGemIdentityNamespacesDoNotAliasAcrossFreshLevelEngines() {
        let first = GameEngine(seed: 1001)
        let nextLevel = GameEngine(seed: 1002)
        let firstIDs = Set(first.board.flatMap { $0 }.compactMap { $0?.id })
        let nextIDs = Set(nextLevel.board.flatMap { $0 }.compactMap { $0?.id })
        XCTAssertTrue(firstIDs.isDisjoint(with: nextIDs),
                      "A new seeded level must not reuse SpriteKit identities from the previous level")
    }

    func testGemIdentitySurvivesGravityAndRefillForEveryUnclearedGem() {
        let fixture = makeThreeMatchFixture()
        var engine = GameEngine(seedBoard: fixture, seed: 20261218)
        let originalIDs = Set(engine.board.flatMap { $0 }.compactMap { $0?.id })
        let result = engine.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))
        XCTAssertTrue(result.isValid)

        let clearEvents = result.events.filter { $0.phase == .matchCleared }
        guard !clearEvents.isEmpty else {
            return XCTFail("Expected a match-cleared checkpoint")
        }
        let clearedIDs = Set(clearEvents.flatMap { event in
            event.affected.compactMap { point in event.board[point.row][point.column]?.id }
        })
        let expectedSurvivors = originalIDs.subtracting(clearedIDs)
        let finalIDs = Set(engine.board.flatMap { $0 }.compactMap { $0?.id })
        XCTAssertTrue(expectedSurvivors.isSubset(of: finalIDs),
                      "Gravity must move surviving gems without changing their identities")
        let spawnedIDs = finalIDs.subtracting(originalIDs)
        let originalNamespace = originalIDs.first?.namespace ?? 0
        let highestOriginalSequence = originalIDs.map(\.sequence).max() ?? 0
        XCTAssertTrue(spawnedIDs.allSatisfy { $0.namespace == originalNamespace && $0.sequence > highestOriginalSequence },
                      "Refill must allocate fresh monotonically increasing identities within the engine namespace")
        XCTAssertEqual(finalIDs.count, 64)
        XCTAssertEqual(finalIDs.count, engine.board.flatMap { $0 }.compactMap { $0?.id }.count)
    }


    func testCodableRoundTripPreservesIdentityAllocatorAcrossFutureRefills() throws {
        var original = GameEngine(seedBoard: makeThreeMatchFixture(), seed: 9191)
        let data = try JSONEncoder().encode(original)
        var restored = try JSONDecoder().decode(GameEngine.self, from: data)

        let originalTurn = original.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))
        let restoredTurn = restored.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))

        XCTAssertEqual(originalTurn.score, restoredTurn.score)
        XCTAssertEqual(originalTurn.cascades, restoredTurn.cascades)
        XCTAssertEqual(original.board, restored.board)
        let identities = original.board.flatMap { $0 }.compactMap { $0?.id }
        XCTAssertEqual(Set(identities).count, identities.count)
    }

    func testLegacyEngineSaveWithoutGemIDsMigratesToUniqueIdentities() throws {
        let engine = GameEngine(seed: 8080)
        let encoded = try JSONEncoder().encode(engine)
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        var rows = try XCTUnwrap(object["board"] as? [[Any]])
        for row in rows.indices {
            for column in rows[row].indices {
                guard var gem = rows[row][column] as? [String: Any] else { continue }
                gem.removeValue(forKey: "id")
                rows[row][column] = gem
            }
        }
        object["board"] = rows
        object.removeValue(forKey: "resolutionWaveLimit")
        object.removeValue(forKey: "identityNamespace")
        object.removeValue(forKey: "nextGemIdentity")
        object.removeValue(forKey: "refillScript")
        object.removeValue(forKey: "refillScriptCursor")
        let legacyData = try JSONSerialization.data(withJSONObject: object)
        let restored = try JSONDecoder().decode(GameEngine.self, from: legacyData)
        let identities = restored.board.flatMap { $0 }.compactMap { $0?.id }
        XCTAssertEqual(identities.count, 64)
        XCTAssertFalse(identities.contains(.legacy))
        XCTAssertEqual(Set(identities).count, identities.count)
    }



    func testPrismColourTransformationRetainsPrismIdentityInEventSnapshot() {
        var board = cleanBoard()
        board[3][3] = Gem(kind: .pearl, power: .prism)
        board[3][4] = Gem(kind: .ruby)
        var engine = GameEngine(seedBoard: board, seed: 616)
        let prismIdentity = engine.board[3][3]?.id
        let result = engine.swap(GridPoint(row: 3, column: 3), GridPoint(row: 3, column: 4))

        XCTAssertTrue(result.isValid)
        guard let clearEvent = result.events.first(where: { $0.phase == .matchCleared }) else {
            return XCTFail("Expected prism activation clear checkpoint")
        }
        XCTAssertEqual(clearEvent.board[3][4]?.id, prismIdentity)
        XCTAssertEqual(clearEvent.board[3][4]?.power, GemPower.none)
    }


    func testSpecialActivationIsExplicitAndCarriesItsPower() {
        var board = cleanBoard()
        board[3][3] = Gem(kind: .pearl, power: .prism)
        board[3][4] = Gem(kind: .ruby)
        var engine = GameEngine(seedBoard: board, seed: 616)
        let result = engine.swap(GridPoint(row: 3, column: 3), GridPoint(row: 3, column: 4))

        let activationIndex = result.events.firstIndex { $0.phase == .specialActivated }
        let cascadeStartIndex = result.events.firstIndex { $0.phase == .cascadeStarted }
        XCTAssertNotNil(activationIndex)
        XCTAssertNotNil(cascadeStartIndex)
        XCTAssertLessThan(cascadeStartIndex ?? .max, activationIndex ?? .min)
        let activation = result.events.first { $0.phase == .specialActivated }
        XCTAssertEqual(activation?.specialActivations.first?.power, .prism)
        XCTAssertEqual(activation?.specialActivations.first?.point, GridPoint(row: 3, column: 4))
    }

    func testScriptedRefillForcesAReproducibleSecondCascade() throws {
        let script: [GemKind] = [.ruby, .ruby, .ruby]
        var original = GameEngine(seedBoard: makeThreeMatchFixture(), seed: 717,
                                  resolutionWaveLimit: 30, refillScript: script)
        let encoded = try JSONEncoder().encode(original)
        var restored = try JSONDecoder().decode(GameEngine.self, from: encoded)

        let originalResult = original.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))
        let restoredResult = restored.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))

        XCTAssertTrue(originalResult.isValid)
        XCTAssertGreaterThanOrEqual(originalResult.cascades, 2)
        XCTAssertFalse(originalResult.resolutionLimitReached)
        XCTAssertEqual(original.board, restored.board)
        XCTAssertEqual(originalResult.events.map(\.phase), restoredResult.events.map(\.phase))
        XCTAssertEqual(originalResult.events.map(\.affected), restoredResult.events.map(\.affected))
        XCTAssertEqual(originalResult.events.map(\.board), restoredResult.events.map(\.board))

        guard let firstRefill = originalResult.events.first(where: {
            $0.phase == .boardRefilled && $0.cascadeIndex == 1
        }) else {
            return XCTFail("Expected first refill checkpoint")
        }
        XCTAssertEqual(firstRefill.board[0][0]?.kind, .ruby)
        XCTAssertEqual(firstRefill.board[0][1]?.kind, .ruby)
        XCTAssertEqual(firstRefill.board[0][2]?.kind, .ruby)

        guard let secondClear = originalResult.events.first(where: {
            $0.phase == .matchCleared && $0.cascadeIndex == 2
        }) else {
            return XCTFail("Scripted refill should produce a second cascade")
        }
        XCTAssertTrue((0..<3).allSatisfy {
            secondClear.affected.contains(GridPoint(row: 0, column: $0))
        })
    }

    func testResolutionCutoffRecoversToStablePlayableBoard() {
        var engine = GameEngine(seedBoard: makeThreeMatchFixture(), seed: 414,
                                resolutionWaveLimit: 0)
        let result = engine.swap(GridPoint(row: 3, column: 1), GridPoint(row: 4, column: 1))

        XCTAssertTrue(result.isValid)
        XCTAssertTrue(result.resolutionLimitReached)
        XCTAssertEqual(result.cascades, 0)
        XCTAssertEqual(result.events.last?.phase, .turnCompleted)
        let recovery = result.events.first { $0.phase == .boardRecovered }
        XCTAssertNotNil(recovery, "A board reshuffle must be explicit in the event stream.")
        XCTAssertFalse(recovery?.gemMovements.isEmpty ?? true)
        XCTAssertEqual(recovery?.board, engine.board)
        XCTAssertTrue(engine.matches(in: engine.board).isEmpty,
                      "Cutoff recovery must not leave a board with automatic matches")
        XCTAssertTrue(engine.isPlayable,
                      "Cutoff recovery must return a stable playable board when topology permits")
        XCTAssertTrue(result.boardPlayable)
    }

    func testSpecialGemCreationRetainsTheAnchorGemsIdentity() {
        var board = cleanBoard()
        board[3][0] = Gem(kind: .ruby)
        board[3][1] = Gem(kind: .ruby)
        board[3][2] = Gem(kind: .sapphire)
        board[3][3] = Gem(kind: .ruby)
        board[3][4] = Gem(kind: .sapphire)
        board[2][2] = Gem(kind: .ruby)
        var engine = GameEngine(seedBoard: board, seed: 515)
        let identityMovingIntoAnchor = engine.board[2][2]?.id
        let result = engine.swap(GridPoint(row: 3, column: 2), GridPoint(row: 2, column: 2))

        XCTAssertTrue(result.isValid)
        XCTAssertEqual(result.createdPower, .row)
        guard let clearEvent = result.events.first(where: { $0.phase == .matchCleared }) else {
            return XCTFail("Expected the special-gem creation checkpoint")
        }
        XCTAssertEqual(clearEvent.board[3][2]?.id, identityMovingIntoAnchor)
        XCTAssertEqual(clearEvent.board[3][2]?.power, GemPower.row)
    }

    func testLaunchCampaignContainsThirtyDistinctAuthoredStages() {
        XCTAssertEqual(LevelDesign.campaign.count, 30)
        XCTAssertEqual(Set(LevelDesign.campaign.map(\.name)).count, 30)
        XCTAssertEqual(LevelDesign.definition(for: 1).name, "Crystal Grove")
        XCTAssertEqual(LevelDesign.definition(for: 30).name, "The Enchanted Crown")
    }

    func testEveryCampaignLevelHasValidObjectivesAndBlockerCoordinates() {
        for level in LevelDesign.campaign {
            XCTAssertFalse(level.name.isEmpty)
            XCTAssertFalse(level.region.isEmpty)
            XCTAssertGreaterThan(level.moves, 0)
            XCTAssertGreaterThan(level.scoreTarget, 0)
            XCTAssertGreaterThanOrEqual(level.collectionTarget, 0)
            XCTAssertTrue(level.blockers.allSatisfy { point, hitPoints in
                (0..<GameEngine.size).contains(point.row) &&
                (0..<GameEngine.size).contains(point.column) &&
                hitPoints > 0
            }, "Level \\(index + 1) has invalid blocker coordinates")
            if level.collectionKind == nil {
                XCTAssertEqual(level.collectionTarget, 0)
            } else {
                XCTAssertGreaterThan(level.collectionTarget, 0)
            }
        }
    }

    func testCampaignProgressionRemainsDefinedBeyondAuthoredStages() {
        let level31 = LevelDesign.definition(for: 31)
        let level60 = LevelDesign.definition(for: 60)
        let names = (1...150).map { LevelDesign.definition(for: $0).name }
        XCTAssertEqual(Set(names).count, 150, "Every designed level has a name of its own.")
        XCTAssertEqual([1, 11, 21, 31, 41].map { LevelDesign.definition(for: $0).region }, ["EMERALD KINGDOM", "AURORA KINGDOM", "CELESTIAL KINGDOM", "SAPPHIRE REEF KINGDOM", "EMBERPEAK KINGDOM"])
        for level in [51, 101, 151] { XCTAssertEqual(LevelDesign.definition(for: level).region, LevelDesign.definition(for: 1).region, "Every journey starts in the first kingdom.") }
        XCTAssertGreaterThan(level60.config.targetDifficulty, level31.config.targetDifficulty)
        XCTAssertEqual(LevelDesign.definition(for: 60).config, level60.config, "Endless levels are the same every time")
    }
    func testCampaignLayoutsRemainPlayableAcrossDeterministicSeedsAndTurns() {
        for levelNumber in 1...30 {
            let definition = LevelDesign.definition(for: levelNumber)
            for seed in 1...8 {
                var engine = definition.makeEngine(seed: UInt64(seed))
                XCTAssertTrue(engine.isPlayable, "Level \(levelNumber), seed \(seed) must start playable")
                for turn in 0..<12 {
                    guard let move = engine.hint() else {
                        XCTFail("Level \(levelNumber), seed \(seed), turn \(turn) has no legal move")
                        break
                    }
                    let result = engine.swap(move.0, move.1)
                    XCTAssertTrue(result.isValid)
                    XCTAssertFalse(result.resolutionLimitReached, "Level \(levelNumber), seed \(seed), turn \(turn) hit cascade cutoff")
                    XCTAssertTrue(engine.isPlayable, "Level \(levelNumber), seed \(seed), turn \(turn) ended unstable")
                }
            }
        }
    }

    func testFailedShuffleRollsBackBoardIdentitiesAndRandomState() {
        let openCells = Set([
            GridPoint(row: 0, column: 0),
            GridPoint(row: 7, column: 7)
        ])
        var blockers: [GridPoint: Int] = [:]
        for row in 0..<GameEngine.size {
            for column in 0..<GameEngine.size {
                let point = GridPoint(row: row, column: column)
                if !openCells.contains(point) { blockers[point] = 1 }
            }
        }
        var engine = GameEngine(blockers: blockers, seed: 9_301)
        let originalBoard = engine.board
        let originalIdentities = engine.board.flatMap { $0 }.compactMap { $0?.id }

        XCTAssertFalse(engine.shuffle())
        XCTAssertEqual(engine.board, originalBoard,
                       "An impossible shuffle must restore the exact pre-call board")
        XCTAssertEqual(
            engine.board.flatMap { $0 }.compactMap { $0?.id },
            originalIdentities,
            "A failed shuffle must not allocate replacement gem identities"
        )
        XCTAssertFalse(engine.isPlayable)
    }

}
