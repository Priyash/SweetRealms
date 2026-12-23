import XCTest
@testable import GameCore

/// Edge and topology invariants that complement the campaign-level simulations.
final class GameplayInvariantMatrixTests: XCTestCase {
    private func cleanBoard() -> [[Gem?]] {
        (0..<GameEngine.size).map { row in
            (0..<GameEngine.size).map { column in
                Optional(Gem(kind: GemKind(rawValue: (row + column * 2) % 6) ?? .pearl))
            }
        }
    }

    func testEverySpecialPowerResolvesSafelyFromAllFourCorners() {
        let powers: [GemPower] = [.row, .column, .bomb, .prism]
        let corners = [
            (GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1)),
            (GridPoint(row: 0, column: 7), GridPoint(row: 0, column: 6)),
            (GridPoint(row: 7, column: 0), GridPoint(row: 7, column: 1)),
            (GridPoint(row: 7, column: 7), GridPoint(row: 7, column: 6))
        ]

        for (powerIndex, power) in powers.enumerated() {
            for (cornerIndex, (specialPoint, swapPoint)) in corners.enumerated() {
                var board = cleanBoard()
                board[specialPoint.row][specialPoint.column] = Gem(kind: .ruby, power: power)
                board[swapPoint.row][swapPoint.column] = Gem(kind: .sapphire)
                var engine = GameEngine(seedBoard: board, seed: UInt64(9_100 + powerIndex * 10 + cornerIndex))

                let result = engine.swap(specialPoint, swapPoint)

                XCTAssertTrue(result.isValid, "\(power) at corner \(specialPoint) must resolve")
                XCTAssertEqual(result.events.last?.phase, .turnCompleted)
                XCTAssertFalse(result.resolutionLimitReached)
                XCTAssertTrue(engine.matches(in: engine.board).isEmpty)
                XCTAssertTrue(engine.isPlayable)
                let identities = engine.board.flatMap { $0 }.compactMap { $0?.id }
                XCTAssertEqual(Set(identities).count, identities.count,
                               "Corner resolution must not duplicate gem identities")
                XCTAssertFalse(identities.contains(.legacy))
            }
        }
    }

    func testGravityNeverMovesGemsAcrossBlockerSeparatedColumnSegments() throws {
        var board = cleanBoard()
        board[3][3] = Gem(kind: .ruby, power: .row)
        board[3][4] = Gem(kind: .sapphire)
        let separator = GridPoint(row: 5, column: 3)
        var engine = GameEngine(seedBoard: board, blockers: [separator: 3], seed: 9_191)

        let lowerSegmentBefore = Set((6..<GameEngine.size).compactMap {
            engine.board[$0][separator.column]?.id
        })
        let upperSegmentBefore = Set((0..<separator.row).compactMap {
            engine.board[$0][separator.column]?.id
        })
        let result = engine.swap(GridPoint(row: 3, column: 3), GridPoint(row: 3, column: 4))
        let firstRefill = try XCTUnwrap(result.events.first { $0.phase == .boardRefilled })

        let lowerSegmentAfter = Set((6..<GameEngine.size).compactMap {
            firstRefill.board[$0][separator.column]?.id
        })
        XCTAssertEqual(lowerSegmentAfter, lowerSegmentBefore,
                       "A clear above the blocker must not pull or replace gems below it")

        for identity in upperSegmentBefore {
            let resultingRow = firstRefill.board.firstIndex { row in
                row.contains { $0?.id == identity }
            }
            if let resultingRow {
                XCTAssertLessThan(resultingRow, separator.row,
                                  "A gem from above a blocker must never cross into the lower gravity segment")
            }
        }
        XCTAssertEqual(firstRefill.blockers[separator], 3)
        XCTAssertEqual(result.events.last?.phase, .turnCompleted)
    }

    func testTurnEventsAreOrderedInCompleteClearRefillPairs() throws {
        var engine = GameEngine(seed: 9_192)
        let move = try XCTUnwrap(engine.hint())
        let result = engine.swap(move.0, move.1)
        XCTAssertTrue(result.isValid)

        let events = result.events
        XCTAssertEqual(events.first?.phase, .swapCommitted)
        XCTAssertEqual(events.last?.phase, .turnCompleted)

        let clearEvents = events.filter { $0.phase == .matchCleared }
        let refillEvents = events.filter { $0.phase == .boardRefilled }
        XCTAssertFalse(clearEvents.isEmpty, "A valid hinted swap must resolve at least one match")
        XCTAssertEqual(clearEvents.count, refillEvents.count,
                       "Every clear checkpoint must have one matching refill checkpoint")

        for (clear, refill) in zip(clearEvents, refillEvents) {
            XCTAssertEqual(clear.cascadeIndex, refill.cascadeIndex)
            let cascadeEvents = events.filter { $0.cascadeIndex == clear.cascadeIndex }
            let phases = cascadeEvents.map(\.phase)
            let clearIndex = try XCTUnwrap(phases.firstIndex(of: .matchCleared))
            let fallIndex = try XCTUnwrap(phases.firstIndex(of: .gemsFell))
            let spawnIndex = try XCTUnwrap(phases.firstIndex(of: .gemsSpawned))
            let refillIndex = try XCTUnwrap(phases.firstIndex(of: .boardRefilled))
            XCTAssertLessThan(clearIndex, fallIndex)
            XCTAssertLessThan(fallIndex, spawnIndex)
            XCTAssertLessThan(spawnIndex, refillIndex)
        }

        XCTAssertEqual(events.last?.board, engine.board)
        XCTAssertEqual(events.last?.blockers, engine.blockers)
    }

    func testSeededCampaignBoardsKeepUniqueNonLegacyIdentitiesAcrossAllStages() {
        let seeds: [UInt64] = [3, 11, 29, 97, 4_096, 20_261_218]
        for level in 1...LevelDesign.campaign.count {
            let definition = LevelDesign.definition(for: level)
            for seed in seeds {
                let engine = GameEngine(blockers: definition.blockers, kinds: definition.blockerKinds, locks: definition.locks, seed: seed)
                let identities = engine.board.flatMap { $0 }.compactMap { $0?.id }
                XCTAssertEqual(identities.count, 64 - definition.blockers.count,
                               "Level \(level), seed \(seed) must fill every non-blocker cell")
                XCTAssertEqual(Set(identities).count, identities.count,
                               "Level \(level), seed \(seed) must have unique identities")
                XCTAssertFalse(identities.contains(.legacy),
                               "Level \(level), seed \(seed) must normalize all legacy identities")
                XCTAssertTrue(engine.matches(in: engine.board).isEmpty)
                XCTAssertTrue(engine.isPlayable,
                              "Level \(level), seed \(seed) must start in a playable state")
            }
        }
    }
}
