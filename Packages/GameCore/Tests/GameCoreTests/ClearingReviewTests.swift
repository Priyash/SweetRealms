import XCTest
@testable import GameCore

/// The whole clearing contract in one place: every power, every pair, every booster.
final class ClearingReviewTests: XCTestCase {
    private let size = GameEngine.size
    private let powers: [GemPower] = [.row, .column, .bomb, .star, .butterfly, .heartlight, .prism, .swirl]

    private func point(_ row: Int, _ column: Int) -> GridPoint { GridPoint(row: row, column: column) }

    /// Six colours laid so that no swap or fall lines up by itself nearby.
    private func board() -> [[Gem?]] {
        (0..<size).map { row in (0..<size).map { column in Gem(kind: GemKind.allCases[(row * 2 + column + row / 3) % 6]) } }
    }

    private func line(row: Int) -> Set<GridPoint> { Set((0..<size).map { point(row, $0) }) }
    private func line(column: Int) -> Set<GridPoint> { Set((0..<size).map { point($0, column) }) }
    private func square(_ centre: GridPoint, _ reach: Int, trimmed: Bool = false) -> Set<GridPoint> {
        var cells = Set<GridPoint>()
        for r in -reach...reach { for c in -reach...reach where !(trimmed && abs(r) == reach && abs(c) == reach) {
            let cell = point(centre.row + r, centre.column + c)
            if (0..<size).contains(cell.row), (0..<size).contains(cell.column) { cells.insert(cell) }
        } }
        return cells
    }

    private func expected(_ power: GemPower, at cell: GridPoint, on board: [[Gem?]]) -> Set<GridPoint>? {
        switch power {
        case .row: return line(row: cell.row)
        case .column: return line(column: cell.column)
        case .star: return line(row: cell.row).union(line(column: cell.column))
        case .bomb: return square(cell, 1)
        case .heartlight: return square(cell, 2, trimmed: true)
        case .prism:
            let kind = board[cell.row][cell.column]?.kind
            return Set((0..<size).flatMap { r in (0..<size).map { point(r, $0) } }.filter { board[$0.row][$0.column]?.kind == kind })
        case .none, .butterfly, .swirl: return nil
        }
    }

    /// What leaves is exactly what was marked, nothing else moves away, and the board is whole again.
    private func assertHonest(_ result: TurnResult, _ engine: GameEngine, _ note: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(result.isValid, note, file: file, line: line)
        let clears = result.events.filter { $0.phase == .matchCleared }
        for clear in clears {
            guard let fall = result.events.first(where: { $0.phase == .gemsSpawned && $0.cascadeIndex == clear.cascadeIndex }) else {
                return XCTFail("\(note): wave without a refill", file: file, line: line)
            }
            let after = Set(fall.board.joined().compactMap { $0?.id })
            for r in 0..<size { for c in 0..<size {
                guard let gem = clear.board[r][c] else { continue }
                XCTAssertEqual(after.contains(gem.id), !clear.affected.contains(point(r, c)), "\(note): cell \(r),\(c)", file: file, line: line)
            } }
        }
        for r in 0..<size { for c in 0..<size where !engine.voids.contains(point(r, c)) {
            XCTAssertTrue((engine.board[r][c] != nil) != (engine.blockers[point(r, c)] != nil), "\(note): hole at \(r),\(c)", file: file, line: line)
        } }
        XCTAssertFalse(result.resolutionLimitReached, note, file: file, line: line)
        XCTAssertTrue(engine.matches(in: engine.board).isEmpty, "\(note): a match was left standing", file: file, line: line)
    }

    func testEveryPowerClearsExactlyItsAreaFromEveryCell() {
        for power in powers { for row in 0..<size { for column in 0..<size {
            var grid = board(), cell = point(row, column)
            grid[row][column] = Gem(kind: grid[row][column]!.kind, power: power)
            var engine = GameEngine(seedBoard: grid, seed: UInt64(row * 8 + column + 1))
            let placed = engine.board
            let result = engine.activateHammer(at: cell)
            assertHonest(result, engine, "\(power) at \(cell)")
            let first = result.events.first { $0.phase == .matchCleared }?.affected ?? []
            if let area = expected(power, at: cell, on: placed) { XCTAssertEqual(first, area, "\(power) at \(cell)") }
            else if power == .swirl { XCTAssertEqual(Set(first.compactMap { placed[$0.row][$0.column]?.kind }).count, 2, "a swirl takes two colours"); XCTAssertGreaterThan(first.count, 18) }
            else { XCTAssertEqual(first.count, 1 + RareMatchRules.butterflyTargets, "butterfly at \(cell)") }
            cell = point(0, 0)
        } } }
    }

    func testEveryPairOfPowersIsStrongerThanEitherAlone() {
        for a in powers { for b in powers { for across in [true, false] {
            var grid = board()
            let first = point(4, 3), second = across ? point(4, 4) : point(5, 3)
            grid[first.row][first.column] = Gem(kind: .ruby, power: a)
            grid[second.row][second.column] = Gem(kind: .pearl, power: b)
            var engine = GameEngine(seedBoard: grid, seed: 77)
            let result = engine.swap(first, second)
            assertHonest(result, engine, "\(a) + \(b)")
            let cleared = result.events.first { $0.phase == .matchCleared }?.affected ?? []
            func alone(_ power: GemPower) -> Int { power == .butterfly ? 4 : (power == .prism || power == .swirl ? 12 : (expected(power, at: first, on: grid)?.count ?? 0)) }
            XCTAssertGreaterThanOrEqual(cleared.count, max(alone(a), alone(b)) + 1, "\(a) + \(b) clears \(cleared.count)")
            if [.prism, .swirl].contains(a) && [.prism, .swirl].contains(b) { XCTAssertEqual(cleared.count, size * size) }
            if a == .star && [.star, .row, .column, .bomb].contains(b) { XCTAssertGreaterThanOrEqual(cleared.count, 39, "three rows and three columns") }
        } } }
    }

    func testBothSidesOfASwapKeepThePowerTheyEarned() {
        // Swapping (3,3) and (4,3) finishes three rubies above and four sapphires below.
        var grid = board()
        for column in 0..<8 { for row in 2...5 { grid[row][column] = Gem(kind: (row + column).isMultiple(of: 2) ? .citrine : .amethyst) } }
        for column in [1, 2] { grid[3][column] = Gem(kind: .ruby) }
        grid[4][3] = Gem(kind: .ruby)
        for column in [2, 4, 5] { grid[4][column] = Gem(kind: .sapphire) }
        grid[3][3] = Gem(kind: .sapphire)
        for flipped in [false, true] {
            var engine = GameEngine(seedBoard: grid, seed: 9)
            let pair = flipped ? (point(4, 3), point(3, 3)) : (point(3, 3), point(4, 3))
            let result = engine.swap(pair.0, pair.1)
            XCTAssertEqual(result.createdPower, .row, "flipped \(flipped)")
            assertHonest(result, engine, "two-sided swap")
        }
    }

    func testTheBiggestMatchForgesASwirlOrb() {
        // Five rubies in a row with two more below the middle, finished by one swap.
        var grid = board()
        for row in 2...6 { for column in 0..<8 { grid[row][column] = Gem(kind: (row + column).isMultiple(of: 2) ? .citrine : .amethyst) } }
        for column in [1, 2, 4, 5] { grid[3][column] = Gem(kind: .ruby) }
        for row in [4, 5] { grid[row][3] = Gem(kind: .ruby) }
        grid[2][3] = Gem(kind: .ruby)
        var engine = GameEngine(seedBoard: grid, seed: 4)
        let result = engine.swap(point(2, 3), point(3, 3))
        XCTAssertEqual(result.createdPower, .swirl)
        assertHonest(result, engine, "swirl")
    }

    func testPresentsLeaveAPowerBehindOnce() {
        for (kind, layers) in [(BlockerKind.blossom, 1), (.crate, 2)] {
            var grid = board(); grid[4][4] = nil
            let cell = point(4, 4)
            var engine = GameEngine(seedBoard: grid, blockers: [cell: layers], kinds: [cell: kind], seed: 3)
            for hit in 1...layers {
                let result = engine.activateHammer(at: cell)
                let gifts = result.events.filter { $0.phase == .powersPlanted }.flatMap(\.specialActivations)
                XCTAssertEqual(gifts.count, hit == layers ? 1 : 0, "\(kind) hit \(hit)")
                if let gift = gifts.first {
                    XCTAssertEqual(engine.board[gift.point.row][gift.point.column]?.power, gift.power)
                    XCTAssertEqual(kind == .blossom, gift.power == .butterfly)
                }
                XCTAssertEqual(result.events.last?.phase, .turnCompleted)
            }
            XCTAssertNil(engine.blockers[cell])
        }
    }

    func testPresentsArriveOnSchedule() {
        for level in 1...61 where level != 17 {
            let kinds = Set(LevelDesign.definition(for: level).blockerKinds.values)
            XCTAssertFalse(kinds.contains(.blossom), "level \(level)")
            if level < 17 { XCTAssertFalse(kinds.contains(.crate), "level \(level)") }
        }
        XCTAssertTrue(LevelDesign.definition(for: 17).blockerKinds.values.contains(.crate))
        XCTAssertTrue(LevelDesign.definition(for: 62).blockerKinds.values.contains(.blossom))
    }

    func testBoostersWorkOnEveryObstacle() {
        for kind in BlockerKind.allCases { for layers in 1...2 {
            let cell = point(4, 4)
            func fresh() -> GameEngine {
                var grid = board(); grid[4][4] = nil
                return GameEngine(seedBoard: grid, blockers: [cell: layers], kinds: [cell: kind], seed: 21)
            }
            func left(_ engine: GameEngine) -> Int { engine.blockers[cell] ?? 0 }
            var hammer = fresh()
            assertHonest(hammer.activateHammer(at: cell), hammer, "hammer on \(kind)")
            XCTAssertLessThan(left(hammer), layers, "hammer on \(kind)")
            for power in [GemPower.bomb, .star] {
                var engine = fresh()
                let result = engine.strike(power, at: cell)
                assertHonest(result, engine, "\(power) on \(kind)")
                XCTAssertLessThan(left(engine), layers, "\(power) on \(kind)")
                XCTAssertEqual(result.events.flatMap(\.specialActivations).first?.point, cell)
            }
            var swarm = fresh()
            _ = swarm.releaseSwarm()
            XCTAssertLessThan(left(swarm), layers, "swarm on \(kind)")
        } }
    }

    func testButterfliesNeverFlyToACellThatIsAlreadyClearing() {
        for seed in UInt64(1)...40 {
            var grid = board()
            grid[3][3] = Gem(kind: .ruby, power: .row)
            grid[3][5] = Gem(kind: .pearl, power: .butterfly)
            grid[3][6] = Gem(kind: .citrine, power: .column)
            var engine = GameEngine(seedBoard: grid, seed: seed), twin = engine
            let result = engine.activateHammer(at: point(3, 3))
            let flight = result.events.flatMap(\.specialActivations).first { $0.power == .butterfly }?.targets ?? []
            XCTAssertEqual(flight.count, 3)
            XCTAssertTrue(line(row: 3).union(line(column: 6)).isDisjoint(with: flight), "seed \(seed): \(flight)")
            _ = twin.activateHammer(at: point(3, 3))
            XCTAssertEqual(twin.board, engine.board, "The same board must always play the same way.")
        }
    }

    func testLongPlayWithEveryPowerObstacleAndLockStaysHonest() {
        for level in [8, 12, 14, 17, 19, 21, 23, 26, 28, 30, 31, 33, 37] {
            let design = LevelDesign.definition(for: level)
            var engine = design.makeEngine(seed: UInt64(level) &* 7919)
            for turn in 0..<24 {
                let cells = design.shape.cells, spot = cells[(turn * 19 + level) % cells.count], note = "level \(level) turn \(turn)"
                switch turn % 6 {
                case 0: let r = engine.activateHammer(at: spot); assertHonest(r, engine, note)
                case 1: let r = engine.strike(.star, at: spot); assertHonest(r, engine, note)
                case 2: let r = engine.strike(.bomb, at: spot); assertHonest(r, engine, note)
                case 3: _ = engine.openGift(); let r = engine.releaseSwarm(); assertHonest(r, engine, note)
                default:
                    guard let move = engine.legalMoves().max(by: { rank($0, engine) < rank($1, engine) }) else { continue }
                    let r = engine.swap(move.0, move.1); assertHonest(r, engine, note)
                }
            }
        }
    }

    private func rank(_ move: (GridPoint, GridPoint), _ engine: GameEngine) -> Int {
        [move.0, move.1].filter { engine.board[$0.row][$0.column]?.power != GemPower.none }.count
    }

    // MARK: What two power gems clear together

    private func pairCells(_ a: GemPower, _ b: GemPower, from first: GridPoint, to second: GridPoint) -> Set<GridPoint> {
        var board = (0..<8).map { row in (0..<8).map { column in Gem(kind: GemKind.allCases[(row * 2 + column) % 6]) as Gem? } }
        board[first.row][first.column] = Gem(kind: .ruby, power: a)
        board[second.row][second.column] = Gem(kind: .pearl, power: b)
        var engine = GameEngine(seedBoard: board, seed: 7)
        let result = engine.swap(first, second)
        return result.events.first { $0.phase == .matchCleared }?.affected ?? []
    }

    func testABlastOnALineMakesACrossThreeWide() {
        for line in [GemPower.row, .column] {
            for (first, second) in [(GridPoint(row: 4, column: 3), GridPoint(row: 4, column: 4)), (GridPoint(row: 3, column: 4), GridPoint(row: 4, column: 4))] {
                for (a, b) in [(line, GemPower.bomb), (GemPower.bomb, line)] {
                    let cells = pairCells(a, b, from: first, to: second)
                    for near in 3...5 {
                        for far in 0..<8 {
                            XCTAssertTrue(cells.contains(GridPoint(row: near, column: far)), "\(a) + \(b) must clear row \(near).")
                            XCTAssertTrue(cells.contains(GridPoint(row: far, column: near)), "\(a) + \(b) must clear column \(near).")
                        }
                    }
                }
            }
        }
    }

    func testRowAndColumnMakeOneCleanCrossWhicheverWayTheyAreSwapped() {
        for (a, b) in [(GemPower.row, GemPower.column), (.column, .row)] {
            for (first, second) in [(GridPoint(row: 4, column: 3), GridPoint(row: 4, column: 4)), (GridPoint(row: 4, column: 4), GridPoint(row: 4, column: 3)),
                                    (GridPoint(row: 3, column: 4), GridPoint(row: 4, column: 4)), (GridPoint(row: 4, column: 4), GridPoint(row: 3, column: 4))] {
                let cells = pairCells(a, b, from: first, to: second), row = a == .row ? second : first, column = a == .column ? second : first
                let cross = Set((0..<8).flatMap { [GridPoint(row: row.row, column: $0), GridPoint(row: $0, column: column.column)] }).union([first, second])
                XCTAssertEqual(cells, cross, "\(a) + \(b) from \(first) to \(second)")
            }
        }
    }

    func testTwoBlastsAreCentredWhereTheFingerWent() {
        let cells = pairCells(.bomb, .bomb, from: GridPoint(row: 4, column: 3), to: GridPoint(row: 4, column: 4))
        for row in 2...6 { for column in 2...6 { XCTAssertTrue(cells.contains(GridPoint(row: row, column: column))) } }
        XCTAssertFalse(cells.contains(GridPoint(row: 4, column: 7)))
    }

    func testTheHeartlightKeepsTheReachOfItsPartner() {
        let alone = pairCells(.heartlight, .bomb, from: GridPoint(row: 4, column: 3), to: GridPoint(row: 4, column: 4))
        let withRow = pairCells(.heartlight, .row, from: GridPoint(row: 4, column: 3), to: GridPoint(row: 4, column: 4))
        let twice = pairCells(.heartlight, .heartlight, from: GridPoint(row: 4, column: 3), to: GridPoint(row: 4, column: 4))
        XCTAssertTrue((0..<8).allSatisfy { withRow.contains(GridPoint(row: 4, column: $0)) })
        XCTAssertGreaterThan(withRow.count, alone.count)
        XCTAssertGreaterThan(twice.count, alone.count)
    }

    // MARK: Overdrive

    private func chain(_ links: Int) -> (result: TurnResult, engine: GameEngine) {
        var board = (0..<8).map { row in (0..<8).map { column in Gem(kind: GemKind.allCases[(row * 2 + column) % 6]) as Gem? } }
        // A row sets off a column, which sets off more rows further up.
        board[7][7] = Gem(kind: .ruby, power: .row)
        board[7][0] = Gem(kind: .pearl, power: .column)
        for link in 0..<max(0, links - 2) { board[link * 2][0] = Gem(kind: .citrine, power: .row) }
        var engine = GameEngine(seedBoard: board, seed: 5)
        let result = engine.swap(GridPoint(row: 7, column: 7), GridPoint(row: 7, column: 6))
        return (result, engine)
    }

    func testOverdriveClearsAHeartAndLeavesPowerGemsInIt() throws {
        for (links, tier) in [(3, 1), (4, 2)] {
            let (result, engine) = chain(links)
            let index = try XCTUnwrap(result.events.firstIndex { $0.rareReward?.kind == .heartlightOverdrive }), reward = try XCTUnwrap(result.events[index].rareReward)
            XCTAssertEqual(reward.tier, tier)
            let after = result.events[(index + 1)...], heart = RareMatchRules.overdriveHeart(tier: tier)
            let cleared = try XCTUnwrap(after.first { $0.phase == .matchCleared })
            XCTAssertTrue(heart.isSubset(of: cleared.affected), "The whole heart clears.")
            XCTAssertTrue(after.contains { $0.phase == .gemsSpawned }, "New jewels fall into it.")
            let gifts = try XCTUnwrap(after.last { $0.phase == .powersPlanted && $0.specialActivations.map(\.power) == RareMatchRules.overdriveGifts(tier: tier) })
            XCTAssertTrue(gifts.specialActivations.allSatisfy { heart.contains($0.point) })
            for gift in gifts.specialActivations { XCTAssertEqual(engine.board[gift.point.row][gift.point.column]?.power, gift.power, "It is still there for the next move.") }
            XCTAssertTrue(engine.board.joined().allSatisfy { $0 != nil })
            XCTAssertEqual(result.events.last?.phase, .turnCompleted)
            XCTAssertEqual(result.events.last?.board, engine.board)
        }
    }

    func testTwoPowerGemsAreNotYetAnOverdrive() {
        XCTAssertFalse(chain(2).result.events.contains { $0.rareReward?.kind == .heartlightOverdrive })
    }

    func testHigherTiersMakeLargerHearts() {
        let sizes = (1...3).map { RareMatchRules.overdriveHeart(tier: $0).count }
        XCTAssertEqual(sizes, sizes.sorted()); XCTAssertEqual(Set(sizes).count, 3)
        for tier in 1...3 { for cell in RareMatchRules.overdriveHeart(tier: tier) { XCTAssertTrue(RareMatchRules.overdriveHeart(tier: tier).contains(GridPoint(row: cell.row, column: 7 - cell.column))) } }
    }

    // MARK: Named pairs

    func testNamedPairsAreRecognisedAndClearWhatTheirCardsSay() {
        let everywhere: Set<GemPower> = [.prism, .swirl], lines: Set<GemPower> = [.row, .column]
        for a in powers + [.none] { for b in powers + [.none] {
            var board = (0..<8).map { row in (0..<8).map { column in Gem(kind: GemKind.allCases[(row * 2 + column) % 6]) as Gem? } }
            board[4][3] = Gem(kind: .ruby, power: a); board[4][4] = Gem(kind: .pearl, power: b)
            var engine = GameEngine(seedBoard: board, seed: 7)
            let result = engine.swap(GridPoint(row: 4, column: 3), GridPoint(row: 4, column: 4)), cleared = result.events.first { $0.phase == .matchCleared }?.affected ?? []
            if everywhere.contains(a), everywhere.contains(b) {
                XCTAssertEqual(result.combo, .colorStorm); XCTAssertEqual(cleared.count, 64)
            } else if (a == .bomb && lines.contains(b)) || (b == .bomb && lines.contains(a)) {
                XCTAssertEqual(result.combo, .crossBlast); XCTAssertGreaterThanOrEqual(cleared.count, 39)
            } else { XCTAssertNil(result.combo, "\(a) + \(b)") }
        } }
    }

    // MARK: Golden Key, Meteor Shower, Heart Potion

    private func plainBoard() -> [[Gem?]] { (0..<8).map { row in (0..<8).map { column in Gem(kind: GemKind.allCases[(row * 2 + column) % 6]) as Gem? } } }

    func testTheKeyOpensEveryLockAndHitsEveryObstacleOnce() throws {
        let held: [GridPoint: JewelLock] = [GridPoint(row: 1, column: 1): JewelLock(kind: .chain, layers: 2), GridPoint(row: 6, column: 5): JewelLock(kind: .ice, layers: 1)]
        var board = plainBoard()
        let stones = [GridPoint(row: 3, column: 3): 2, GridPoint(row: 4, column: 6): 1]
        for point in stones.keys { board[point.row][point.column] = nil }
        var engine = GameEngine(seedBoard: board, blockers: stones, locks: held, seed: 3)
        let result = engine.turnKey()
        XCTAssertTrue(result.isValid)
        XCTAssertTrue(engine.locks.isEmpty)
        XCTAssertEqual(result.locksOpened, 2)
        XCTAssertEqual(engine.blockers, [GridPoint(row: 3, column: 3): 1])
        XCTAssertEqual(Set(result.events.flatMap(\.lockChanges).map(\.point)), Set(held.keys))
        XCTAssertEqual(result.events.last?.phase, .turnCompleted)
        XCTAssertEqual(result.events.last?.board, engine.board)
    }

    func testTheKeyOpensLocksWithoutTouchingTheJewels() {
        let held = [GridPoint(row: 1, column: 1): JewelLock(kind: .chain, layers: 1)]
        var engine = GameEngine(seedBoard: plainBoard(), locks: held, seed: 3)
        let before = engine.board, result = engine.turnKey()
        XCTAssertTrue(result.isValid); XCTAssertTrue(engine.locks.isEmpty); XCTAssertEqual(engine.board, before)
        XCTAssertFalse(engine.turnKey().isValid, "With nothing shut the key is not used up.")
    }

    func testMeteorsFallApartAndTheFirstWhereThePlayerPoints() {
        for seed in 1...12 {
            var engine = GameEngine(seedBoard: plainBoard(), seed: UInt64(seed))
            let aim = GridPoint(row: seed % 8, column: (seed * 3) % 8), result = engine.meteorShower(at: aim)
            XCTAssertTrue(result.isValid)
            XCTAssertEqual(result.impacts.first, aim)
            XCTAssertEqual(result.impacts.count, RareMatchRules.meteors)
            let cleared = result.events.first { $0.phase == .matchCleared }?.affected ?? []
            for (index, impact) in result.impacts.enumerated() {
                XCTAssertTrue(cleared.contains(impact))
                for other in result.impacts[(index + 1)...] { XCTAssertGreaterThan(abs(other.row - impact.row) + abs(other.column - impact.column), 2) }
            }
            XCTAssertTrue(engine.board.joined().allSatisfy { $0 != nil })
        }
        var engine = GameEngine(seedBoard: plainBoard(), seed: 1)
        XCTAssertFalse(engine.meteorShower(at: GridPoint(row: 9, column: 0)).isValid)
    }

    func testThePotionStartsOverdriveAndClimbsATierEachTime() {
        var engine = GameEngine(seedBoard: plainBoard(), seed: 9)
        for tier in [1, 2, 3, 3] {
            let result = engine.pourOverdrive()
            XCTAssertTrue(result.isValid)
            XCTAssertEqual(engine.overdriveTier, tier)
            XCTAssertEqual(engine.overdriveMovesRemaining, RareMatchRules.overdriveDuration)
            XCTAssertEqual(result.events.first?.rareReward?.tier, tier)
            XCTAssertTrue(RareMatchRules.overdriveHeart(tier: tier).isSubset(of: result.cleared))
            XCTAssertEqual(result.events.last?.board, engine.board)
        }
    }
}
