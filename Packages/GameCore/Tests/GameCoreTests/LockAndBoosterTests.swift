import XCTest
@testable import GameCore

final class LockAndBoosterTests: XCTestCase {
    private func quietBoard() -> [[Gem?]] {
        (0..<GameEngine.size).map { row in (0..<GameEngine.size).map { column in Gem(kind: GemKind(rawValue: (row + column * 2) % 6)!) } }
    }
    private func point(_ row: Int, _ column: Int) -> GridPoint { GridPoint(row: row, column: column) }

    /// Rubies along row 3, columns 1...3, completed by moving (4,3) up.
    private func almostRubies() -> [[Gem?]] {
        var board = quietBoard()
        board[3][1] = Gem(kind: .ruby); board[3][2] = Gem(kind: .ruby); board[4][3] = Gem(kind: .ruby)
        board[3][3] = Gem(kind: .pearl); board[3][0] = Gem(kind: .emerald); board[3][4] = Gem(kind: .emerald)
        return board
    }

    func testHeldJewelCannotBeSwappedOrShuffled() {
        let held = point(3, 3)
        var engine = GameEngine(seedBoard: quietBoard(), locks: [held: JewelLock(kind: .chain)], seed: 4)
        let jewel = engine.board[3][3]?.id
        XCTAssertFalse(engine.swap(held, point(3, 4)).isValid)
        XCTAssertFalse(engine.legalMoves().contains { $0.0 == held || $0.1 == held })
        XCTAssertTrue(engine.shuffle())
        XCTAssertEqual(engine.board[3][3]?.id, jewel)
    }

    func testChainOpensOnlyWhenTheJewelItselfIsMatched() throws {
        var engine = GameEngine(seedBoard: almostRubies(), locks: [point(3, 2): JewelLock(kind: .chain), point(2, 1): JewelLock(kind: .chain)], seed: 2)
        let jewel = engine.board[3][2]?.id
        let result = engine.swap(point(3, 3), point(4, 3))
        let change = try XCTUnwrap(result.events.flatMap(\.lockChanges).first)
        XCTAssertEqual(change, LockChange(point: point(3, 2), kind: .chain, remainingLayers: 0))
        XCTAssertFalse(try XCTUnwrap(result.events.first { $0.phase == .matchCleared }).affected.contains(point(3, 2)), "The freed jewel stays on the board")
        XCTAssertTrue(engine.board.joined().contains { $0?.id == jewel })
        XCTAssertNotNil(result.events.first { $0.phase == .matchCleared }?.locks[point(2, 1)], "A neighbour match must not open a chain")
    }

    func testIceHoneyAndVineEachNeedTheirOwnMatch() {
        func firstWaveOpens(_ kind: LockKind, at cell: GridPoint, colour: GemKind) -> Bool {
            var board = almostRubies()
            board[cell.row][cell.column] = Gem(kind: colour)
            var engine = GameEngine(seedBoard: board, locks: [cell: JewelLock(kind: kind)], seed: 2)
            let result = engine.swap(point(3, 3), point(4, 3))
            return result.events.first { $0.phase == .blockersDamaged && $0.cascadeIndex == 1 }?.lockChanges.contains { $0.point == cell } ?? false
        }
        XCTAssertTrue(firstWaveOpens(.ice, at: point(2, 2), colour: .citrine))
        XCTAssertFalse(firstWaveOpens(.honey, at: point(2, 2), colour: .citrine), "Honey ignores other colours")
        XCTAssertTrue(firstWaveOpens(.honey, at: point(2, 2), colour: .ruby))
        XCTAssertFalse(firstWaveOpens(.vine, at: point(2, 2), colour: .citrine), "Three jewels are not enough for vines")
        XCTAssertFalse(firstWaveOpens(.chain, at: point(2, 2), colour: .citrine))
    }

    func testPowerUpsOpenEveryKindAndLayersComeOffOneAtATime() {
        for kind in LockKind.allCases {
            var engine = GameEngine(seedBoard: quietBoard(), locks: [point(3, 6): JewelLock(kind: kind, layers: 2)], seed: 9)
            let first = engine.strike(.star, at: point(3, 1))
            XCTAssertEqual(first.events.first { !$0.lockChanges.isEmpty }?.lockChanges.first?.remainingLayers, 1)
        }
    }

    func testHeldJewelHoldsUpItsColumn() {
        var engine = GameEngine(seedBoard: quietBoard(), locks: [point(4, 0): JewelLock(kind: .chain)], seed: 12)
        let held = engine.board[4][0]?.id
        for _ in 0..<12 {
            guard let move = engine.legalMoves().last, engine.locks[point(4, 0)] != nil else { break }
            _ = engine.swap(move.0, move.1)
            if engine.locks[point(4, 0)] != nil { XCTAssertEqual(engine.board[4][0]?.id, held) }
        }
    }

    func testCampaignBoardsWithLocksArePlayableAndMeetEveryKind() {
        XCTAssertEqual(Set(LevelDesign.campaign.flatMap { $0.locks.values.map(\.kind) }), Set(LockKind.allCases))
        XCTAssertTrue(LevelDesign.campaign.prefix(7).allSatisfy { $0.locks.isEmpty }, "The first chapter teaches matching first")
        for level in 1...45 {
            let definition = LevelDesign.definition(for: level)
            for seed in 0..<12 {
                let engine = GameEngine(blockers: definition.blockers, kinds: definition.blockerKinds, locks: definition.locks, seed: UInt64(seed))
                XCTAssertTrue(engine.isPlayable, "level \(level) seed \(seed)")
                XCTAssertEqual(engine.locks.count, definition.locks.count)
            }
        }
    }

    func testLocksSurviveSavingAndOldSavesStillLoad() throws {
        let engine = GameEngine(locks: [point(2, 2): JewelLock(kind: .vine, layers: 2)], seed: 3)
        let data = try JSONEncoder().encode(engine)
        XCTAssertEqual(try JSONDecoder().decode(GameEngine.self, from: data).locks, engine.locks)
        var old = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        old["locks"] = nil
        XCTAssertTrue(try JSONDecoder().decode(GameEngine.self, from: JSONSerialization.data(withJSONObject: old)).locks.isEmpty)
    }

    func testTeeMakesAStarAndCornerMakesABomb() {
        var tee = quietBoard()
        for cell in [point(3, 2), point(3, 4), point(4, 3), point(5, 3), point(2, 3)] { tee[cell.row][cell.column] = Gem(kind: .ruby) }
        tee[3][3] = Gem(kind: .pearl); tee[3][1] = Gem(kind: .emerald); tee[3][5] = Gem(kind: .emerald); tee[6][3] = Gem(kind: .pearl); tee[1][3] = Gem(kind: .pearl); tee[4][4] = Gem(kind: .pearl)
        var engine = GameEngine(seedBoard: tee, seed: 1)
        XCTAssertEqual(engine.swap(point(2, 3), point(3, 3)).createdPower, .star)

        var corner = quietBoard()
        for cell in [point(3, 4), point(3, 5), point(4, 3), point(5, 3), point(2, 3)] { corner[cell.row][cell.column] = Gem(kind: .ruby) }
        corner[3][3] = Gem(kind: .pearl); corner[3][2] = Gem(kind: .emerald); corner[3][6] = Gem(kind: .emerald); corner[6][3] = Gem(kind: .pearl); corner[1][3] = Gem(kind: .pearl); corner[4][4] = Gem(kind: .pearl)
        engine = GameEngine(seedBoard: corner, seed: 1)
        XCTAssertEqual(engine.swap(point(2, 3), point(3, 3)).createdPower, .bomb)
    }

    func testStarClearsItsWholeCross() throws {
        var engine = GameEngine(seedBoard: quietBoard(), seed: 5)
        let wave = try XCTUnwrap(engine.strike(.star, at: point(2, 5)).events.first { $0.phase == .matchCleared }).affected
        XCTAssertTrue((0..<GameEngine.size).allSatisfy { wave.contains(point(2, $0)) && wave.contains(point($0, 5)) })
    }

    func testButterfliesGoWhereHelpIsNeeded() throws {
        var board = quietBoard()
        board[4][4] = Gem(kind: .ruby, power: .butterfly)
        var engine = GameEngine(seedBoard: board, blockers: [point(0, 0): 1], locks: [point(7, 7): JewelLock(kind: .chain)], seed: 5)
        let result = engine.swap(point(4, 4), point(4, 5))
        let flight = try XCTUnwrap(result.events.flatMap(\.specialActivations).first { $0.power == .butterfly })
        XCTAssertEqual(flight.targets.count, RareMatchRules.butterflyTargets)
        XCTAssertTrue(flight.targets.contains(point(0, 0)) && flight.targets.contains(point(7, 7)))
        XCTAssertNil(engine.blockers[point(0, 0)])
        XCTAssertNil(engine.locks[point(7, 7)])
    }

    func testEveryBoosterLeavesAStableBoard() {
        for seed in 0..<25 {
            var engine = GameEngine(blockers: [point(2, 2): 1], locks: [point(5, 5): JewelLock(kind: .ice)], seed: UInt64(seed))
            XCTAssertTrue(engine.strike(.star, at: point(3, 3)).isValid)
            XCTAssertTrue(engine.strike(.bomb, at: point(4, 1)).isValid)
            XCTAssertTrue(engine.releaseSwarm().isValid)
            let gift = engine.openGift()
            XCTAssertEqual(gift.events.first?.specialActivations.count, 3)
            XCTAssertTrue(engine.enchant(at: point(0, 0)).isValid)
            XCTAssertEqual(engine.board[0][0]?.power, .prism)
            XCTAssertTrue(engine.matches(in: engine.board).isEmpty)
            XCTAssertTrue(engine.board.enumerated().allSatisfy { row, gems in gems.enumerated().allSatisfy { $0.element != nil || engine.blockers[point(row, $0.offset)] != nil } })
        }
    }

    func testRocketsAndBombsBreakALockWhileTheWandNeedsAFreeJewel() throws {
        let held = point(4, 4)
        for power in [GemPower.star, .bomb] {
            var engine = GameEngine(seedBoard: quietBoard(), locks: [held: JewelLock(kind: .chain, layers: 2)], seed: 5)
            let result = engine.strike(power, at: held)
            XCTAssertTrue(result.isValid)
            XCTAssertNil(engine.locks[held])
            XCTAssertEqual(result.locksOpened, 1)
            XCTAssertTrue(result.cleared.contains(held))
            XCTAssertEqual(result.events.flatMap(\.lockChanges).map(\.point), [held])
        }
        var engine = GameEngine(seedBoard: quietBoard(), locks: [held: JewelLock(kind: .chain)], seed: 5)
        let before = engine.board
        XCTAssertFalse(engine.enchant(at: held).isValid)
        XCTAssertEqual(engine.board, before)
    }
}
