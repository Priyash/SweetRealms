import XCTest
@testable import GameCore

final class LevelSystemTests: XCTestCase {
    // MARK: Curve

    func testEachLevelIntroducesAtMostOneMechanicAndNothingComesEarly() {
        XCTAssertEqual(Set(DifficultyCurve.unlocks.map(\.level)).count, DifficultyCurve.unlocks.count)
        XCTAssertEqual(Set(DifficultyCurve.unlocks.map(\.mechanic)), Set(Mechanic.allCases))
        for level in 1...80 {
            let known = Set(DifficultyCurve.unlocks.filter { $0.level <= level }.map(\.mechanic))
            XCTAssertTrue(Set(DifficultyCurve.plan(for: level).mechanics).isSubset(of: known), "level \(level)")
        }
    }

    func testANewObstacleStaysAloneForTwoMoreLevels() {
        for unlock in DifficultyCurve.unlocks where unlock.mechanic.isObstacle {
            for level in unlock.level...(unlock.level + DifficultyCurve.reinforcement) {
                XCTAssertEqual(DifficultyCurve.plan(for: level).mechanics.filter(\.isObstacle), [unlock.mechanic], "level \(level)")
            }
        }
    }

    func testSawtoothClimbsToAWallAndDropsBeforeTheNextIdea() {
        for level in 1...60 {
            let plan = DifficultyCurve.plan(for: level), next = DifficultyCurve.plan(for: level + 1)
            if plan.role.isWall {
                XCTAssertGreaterThan(plan.targetDifficulty, next.targetDifficulty + 0.3, "level \(level)")
                XCTAssertNil(next.introduces, "Nothing new right after the wall at \(level)")
            }
            if next.role.isWall { XCTAssertGreaterThan(next.targetDifficulty, plan.targetDifficulty) }
        }
        let bosses = [10, 20, 30].map(DifficultyCurve.targetDifficulty)
        XCTAssertEqual(bosses, bosses.sorted())
    }

    // MARK: Shapes

    func testEveryKingdomHasItsOwnShapes() {
        var seen = Set<BoardShape>()
        for (chapter, levels) in [1...10, 11...20, 21...30].enumerated() {
            let shapes = levels.map { DifficultyCurve.plan(for: $0).shape }.filter { $0 != .square }
            XCTAssertGreaterThanOrEqual(shapes.count, 3)
            XCTAssertEqual(Set(shapes).count, shapes.count, "No shape twice in a kingdom")
            XCTAssertTrue(shapes.allSatisfy { $0.chapter == chapter + 1 })
            XCTAssertTrue(seen.isDisjoint(with: shapes))
            seen.formUnion(shapes)
        }
        XCTAssertEqual(seen.count, BoardShape.allCases.count - 1, "Every shape is played in the campaign")
    }

    func testShapesAreSound() {
        for shape in BoardShape.allCases {
            XCTAssertTrue(shape.rows.count == 8 && shape.rows.allSatisfy { $0.count == 8 }, shape.rawValue)
            XCTAssertTrue(BoardShape.isConnected(shape.rows), shape.rawValue)
            XCTAssertGreaterThanOrEqual(shape.cells.count, 40, shape.rawValue)
            XCTAssertEqual(BoardShape(voids: shape.voids), shape)
        }
        XCTAssertFalse(BoardShape.isConnected(["X.......", "........", "........", "........", "........", "........", "........", ".......X"]))
    }

    /// Hundreds of turns with powers and boosters: no jewel ever stands outside the outline and no cell stays empty.
    func testNothingEverStandsOutsideTheOutline() {
        for shape in BoardShape.allCases {
            var engine = GameEngine(blockers: [GridPoint(row: 3, column: 2): 1], kinds: [GridPoint(row: 3, column: 2): .honey], voids: shape.voids,
                                    spawn: SpawnRules(kinds: Array(GemKind.allCases.prefix(5))), seed: 77)
            for turn in 0..<40 {
                let cells = shape.cells, spot = cells[(turn * 13) % cells.count]
                switch turn % 8 {
                case 5: _ = engine.strike(.star, at: spot)
                case 6: _ = engine.releaseSwarm()
                case 7: _ = engine.shuffle()
                default: if let move = engine.legalMoves().last { XCTAssertTrue(engine.swap(move.0, move.1).isValid) }
                }
                for row in 0..<8 { for column in 0..<8 {
                    let point = GridPoint(row: row, column: column)
                    if shape.voids.contains(point) {
                        XCTAssertNil(engine.board[row][column], "\(shape) turn \(turn)")
                        XCTAssertNil(engine.blockers[point], "Honey stays on the board")
                    } else { XCTAssertTrue(engine.board[row][column] != nil || engine.blockers[point] != nil, "\(shape) turn \(turn) left a hole at \(point)") }
                } }
                XCTAssertTrue(engine.isPlayable, "\(shape) turn \(turn)")
                XCTAssertTrue(engine.board.joined().compactMap { $0?.kind }.allSatisfy { $0 != .pearl }, "Only the level's colours fall")
            }
        }
    }

    // MARK: Deadlocks

    func testABoardWithoutMovesIsFoundAndReshuffled() {
        // A colour pattern without a single legal swap.
        var grid: [[Gem?]] = (0..<8).map { row in (0..<8).map { Gem(kind: GemKind(rawValue: (row * 2 + $0) % 5 == 4 ? 5 : (row * 2 + $0) % 5)!) } }
        var engine = GameEngine(seedBoard: grid, seed: 5)
        if engine.hasPossibleMoves() {
            grid = (0..<8).map { row in (0..<8).map { Gem(kind: [[GemKind.ruby, .sapphire], [.emerald, .citrine]][row % 2][$0 % 2]) } }
            engine = GameEngine(seedBoard: grid, seed: 5)
        }
        XCTAssertFalse(engine.hasPossibleMoves())
        let jewels = engine.board.joined().compactMap { $0?.kind }.map(\.rawValue).sorted()
        XCTAssertTrue(engine.shuffle())
        XCTAssertTrue(engine.isPlayable)
        XCTAssertEqual(engine.board.joined().compactMap { $0?.kind }.map(\.rawValue).sorted(), jewels, "The same jewels, in new places")
    }

    // MARK: Spawning

    func testEvenSixColoursReplayOldBoardsExactly() {
        XCTAssertEqual(GameEngine(seed: 4_242).board, GameEngine(spawn: SpawnRules(kinds: GemKind.allCases, weights: [2, 2, 2, 2, 2, 2]), seed: 4_242).board)
    }

    func testWeightsAndPityShiftTheOddsOnly() {
        func share(_ rules: SpawnRules, _ pity: PityBoost?) -> Double {
            var generator = SystemRandomNumberGenerator(), hits = 0
            for _ in 0..<20_000 where rules.draw(from: rules.kinds, pity: pity, using: &generator) == .ruby { hits += 1 }
            return Double(hits) / 20_000
        }
        XCTAssertEqual(share(SpawnRules(kinds: [.ruby, .pearl, .emerald, .citrine]), nil), 0.25, accuracy: 0.02)
        XCTAssertEqual(share(SpawnRules(kinds: [.ruby, .pearl, .emerald, .citrine], weights: [2, 1, 1, 1]), nil), 0.40, accuracy: 0.02)
        XCTAssertEqual(share(SpawnRules(kinds: [.ruby, .pearl, .emerald, .citrine]), PityBoost(kind: .ruby, factor: 1.8)), 0.375, accuracy: 0.02)
    }

    func testPityWaitsForTheLastMovesOrADrought() {
        let rule = PityRule(), plenty: [[Gem?]] = Array(repeating: Array(repeating: Gem(kind: .ruby), count: 8), count: 8), none: [[Gem?]] = Array(repeating: Array(repeating: Gem(kind: .pearl), count: 8), count: 8)
        XCTAssertNil(rule.boost(for: .ruby, remaining: 5, movesLeft: 4, board: plenty))
        XCTAssertEqual(rule.boost(for: .ruby, remaining: 5, movesLeft: 3, board: plenty)?.factor, rule.lastMovesFactor)
        XCTAssertEqual(rule.boost(for: .ruby, remaining: 5, movesLeft: 20, board: none)?.factor, rule.droughtFactor)
        XCTAssertNil(rule.boost(for: .ruby, remaining: 0, movesLeft: 1, board: none), "Never once the goal is met")
        XCTAssertNil(rule.boost(for: nil, remaining: 5, movesLeft: 1, board: none))
    }

    // MARK: Generator and model

    func testTheGeneratorRepeatsItselfAndEveryLevelIsSound() {
        for level in 1...80 {
            let made = LevelGenerator.make(level: level)
            XCTAssertEqual(made, LevelGenerator.make(level: level))
            XCTAssertEqual(LevelValidator.problems(in: made), [], "level \(level)")
        }
        XCTAssertNotEqual(LevelGenerator.make(level: 15, seed: 1).obstacles, LevelGenerator.make(level: 15, seed: 2).obstacles)
    }

    func testDifficultyRisesWithEveryLever() {
        let base = LevelGenerator.make(level: 15), score = DifficultyModel.parts(of: base).score
        var fewer = base; fewer.obstacles.removeLast(4)
        XCTAssertLessThan(DifficultyModel.parts(of: fewer).score, score)
        var easier = base; easier.colorCount = 4
        easier.spawnWeights = Dictionary(uniqueKeysWithValues: (["pearl"] + base.spawnWeights.keys.filter { $0 != "pearl" }.sorted().prefix(3)).map { ($0, 1.0) })
        XCTAssertLessThan(DifficultyModel.parts(of: easier).score, score)
        var tougher = base; tougher.obstacles = base.obstacles.map { PlacedObstacle(row: $0.row, column: $0.column, kind: $0.kind, hits: 2) }
        XCTAssertGreaterThan(DifficultyModel.parts(of: tougher).score, score)
        XCTAssertGreaterThan(DifficultyModel.parMoves(for: tougher), DifficultyModel.parMoves(for: base))
        XCTAssertGreaterThan(DifficultyModel.buffer(for: 0.1), DifficultyModel.buffer(for: 0.7))
    }

    // MARK: Catalogue

    func testTheBundledCatalogueIsTheTunedOne() {
        XCTAssertEqual(LevelCatalog.bundled.tuningBucket, "launch", "levels.json did not load")
        XCTAssertEqual(LevelCatalog.bundled.levels.count, DifficultyCurve.tunedLength)
        XCTAssertEqual(LevelValidator.problems(in: .bundled), [])
        XCTAssertEqual(LevelValidator.frustrations(in: LevelCatalog.bundled.levels), [])
        for level in LevelCatalog.bundled.levels {
            XCTAssertTrue(DifficultyCurve.winBand(for: level.role).contains(level.estimate?.winRate ?? 0), "level \(level.levelId)")
        }
    }

    func testLevelsNeverRunOutAndKeepTheirRhythm() {
        for level in 71...260 {
            let config = LevelDesign.definition(for: level).config
            XCTAssertEqual(LevelValidator.problems(in: config), [], "level \(level)")
            XCTAssertEqual(config.levelId, level)
            XCTAssertEqual(config.role, DifficultyCurve.role(of: level), "level \(level)")
        }
        XCTAssertNotEqual(LevelDesign.definition(for: 71).config.spawnWeights, LevelDesign.definition(for: 101).config.spawnWeights)
    }

    func testRemoteCataloguesAreCheckedBeforeTheyCount() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), store = LevelCatalogStore(folder: folder)
        defer { try? FileManager.default.removeItem(at: folder) }
        XCTAssertEqual(store.current().tuningBucket, "launch")
        var gentle = LevelCatalog.bundled
        gentle.tuningBucket = "gentle"
        gentle.levels[5].moves += 3
        try store.install(gentle.encoded())
        XCTAssertEqual(store.current(), gentle)

        var broken = gentle
        broken.levels[8].obstacles = [PlacedObstacle(row: 0, column: 0, kind: .ice, hits: 1)]
        XCTAssertThrowsError(try store.install(broken.encoded()))
        var future = try XCTUnwrap(JSONSerialization.jsonObject(with: gentle.encoded()) as? [String: Any])
        future["schemaVersion"] = 2
        XCTAssertThrowsError(try store.install(JSONSerialization.data(withJSONObject: future))) { XCTAssertEqual($0 as? LevelCatalogError, .unsupportedSchema(2)) }
        XCTAssertEqual(store.current(), gentle, "A bad file changes nothing")
        store.remove()
        XCTAssertEqual(store.current().tuningBucket, "launch")
    }

    // MARK: Simulation

    func testSimulationsRepeatAndSeeOnlyTheBoard() {
        let level = LevelCatalog.bundled.levels[14]
        let a = LevelValidator.sample(level, runs: 6), b = LevelValidator.sample(level, runs: 6)
        XCTAssertEqual(a.map(\.movesPlayed), b.map(\.movesPlayed))
        XCTAssertEqual(a.map(\.progress), b.map(\.progress))
        let engine = level.makeEngine(seed: 9), before = engine.board
        for move in engine.legalMoves() { _ = engine.preview(move.0, move.1) }
        XCTAssertEqual(engine.board, before)
    }

    /// A small sample with a wide margin: catches a rule change that upsets the balance. The full
    /// measurement is `LevelForge report`.
    func testWallsAreWallsAndReliefIsRelief() {
        for (level, range) in [(7, 0.75...1.0), (15, 0.15...0.75), (16, 0.75...1.0), (20, 0.2...0.85)] as [(Int, ClosedRange<Double>)] {
            let runs = LevelValidator.sample(LevelCatalog.bundled.levels[level - 1], runs: 24), rate = Double(runs.filter { $0.solvedAt != nil }.count) / 24
            XCTAssertTrue(range.contains(rate), "level \(level): \(rate)")
            XCTAssertFalse(runs.contains(where: \.brokeDown))
        }
    }
}
