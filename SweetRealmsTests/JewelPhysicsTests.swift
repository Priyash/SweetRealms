import XCTest
import GameCore
@testable import SweetRealms

/// The simulation may only change how jewels travel, never where they end up.
final class JewelPhysicsTests: XCTestCase {
    private struct Wave { let before: [[Gem?]], after: [[Gem?]], blockers: Set<GridPoint>, cleared: Set<GridPoint>, broken: [GridPoint] }

    private func waves(seed: UInt64, blockers: [GridPoint: Int] = [:], turns: Int = 5) -> [Wave] {
        var engine = GameEngine(blockers: blockers, seed: seed), found: [Wave] = []
        for turn in 0..<turns {
            let moves = engine.legalMoves()
            guard !moves.isEmpty else { break }
            let move = moves[(turn * 7 + Int(seed)) % moves.count], events = engine.swap(move.0, move.1).events
            for (index, event) in events.enumerated() where event.phase == .matchCleared {
                guard let spawn = events[index...].first(where: { $0.phase == .gemsSpawned }) else { continue }
                let hits = events[..<index].last { $0.phase == .cascadeStarted || $0.phase == .blockersDamaged }?.blockerChanges ?? []
                found.append(Wave(before: event.board, after: spawn.board, blockers: Set(event.blockers.keys), cleared: event.affected,
                                  broken: hits.filter { $0.remainingHitPoints == 0 }.map(\.point)))
            }
        }
        return found
    }

    private func run(_ wave: Wave, in physics: inout JewelPhysics, frame: TimeInterval = 1 / 60) -> (time: TimeInterval, cleared: Int) {
        let clears = Dictionary(uniqueKeysWithValues: wave.cleared.enumerated().map { ($0.element, 0.1 + Double($0.offset % 5) * 0.06) })
        physics.begin(before: wave.before, after: wave.after, blockers: wave.blockers, clears: clears,
                      openings: Dictionary(uniqueKeysWithValues: wave.broken.map { ($0, 0.2) }))
        var time = 0.0, cleared = 0
        while !physics.hasSettled && time < 6 {
            for case .cleared in physics.advance(frame) { cleared += 1 }
            time += frame
        }
        return (time, cleared)
    }

    /// Held jewels are part of the picture on every frame; they never leave and drop back in.
    func testHeldJewelsStayInPlaceWhileTheirColumnFalls() {
        for seed in UInt64(1)...12 {
            for wave in waves(seed: seed) {
                var held = Set<GridPoint>()
                for column in 0..<GameEngine.size {
                    let point = GridPoint(row: 5, column: column), gem = wave.before[5][column]
                    if gem != nil, gem == wave.after[5][column], !wave.cleared.contains(point) { held.insert(point) }
                }
                var physics = JewelPhysics()
                physics.begin(before: wave.before, after: wave.after, blockers: wave.blockers.union(held),
                              clears: Dictionary(uniqueKeysWithValues: wave.cleared.map { ($0, 0.1) }))
                for _ in 0..<90 {
                    _ = physics.advance(1 / 60)
                    for point in held {
                        let body = physics.columns[point.column].first { $0.identity == wave.before[point.row][point.column]?.id }
                        XCTAssertEqual(body?.height, JewelPhysics.height(ofRow: point.row))
                    }
                }
            }
        }
    }

    /// A rocket can pass a cell long after it was emptied. Nothing may drop into its path first,
    /// or the rocket would appear to fly over a jewel without clearing it.
    func testNothingFallsIntoAColumnUntilTheLastPowerHasPassed() {
        for seed in UInt64(1)...12 {
            for wave in waves(seed: seed) {
                var physics = JewelPhysics()
                let lastPass = 0.9, column = wave.cleared.map(\.column).min() ?? 0
                physics.begin(before: wave.before, after: wave.after, blockers: wave.blockers,
                              clears: Dictionary(uniqueKeysWithValues: wave.cleared.map { ($0, 0.1) }), holds: [column: lastPass])
                let rest = physics.columns[column].filter { $0.clearsAt == nil }.map(\.height)
                var time = 0.0
                while time < lastPass - 0.05 {
                    _ = physics.advance(1 / 60)
                    time += 1 / 60
                    XCTAssertEqual(physics.columns[column].filter { $0.clearsAt == nil }.map(\.height), rest, "seed \(seed) moved at \(time)")
                }
                while !physics.hasSettled && time < 6 { _ = physics.advance(1 / 60); time += 1 / 60 }
                XCTAssertTrue(physics.hasSettled)
            }
        }
    }

    func testEveryJewelLandsWhereTheRulesPutIt() {
        let walls: [GridPoint: Int] = [GridPoint(row: 3, column: 2): 1, GridPoint(row: 4, column: 5): 2, GridPoint(row: 0, column: 6): 1]
        for seed in 0..<40 {
            for blockers in [[:], walls] {
                var physics = JewelPhysics()
                for wave in waves(seed: UInt64(seed), blockers: blockers) {
                    let outcome = run(wave, in: &physics)
                    XCTAssertLessThan(outcome.time, 2.2, "seed \(seed) never settled")
                    XCTAssertEqual(outcome.cleared, wave.cleared.filter { wave.before[$0.row][$0.column] != nil }.count)
                    for _ in 0..<90 { _ = physics.advance(1 / 60) }
                    XCTAssertFalse(physics.isActive, "springs must come to rest")
                    for column in 0..<GameEngine.size {
                        for body in physics.columns[column] {
                            let row = GameEngine.size - 1 - Int(body.height.rounded())
                            XCTAssertEqual(body.height, body.rest, accuracy: 0.01)
                            XCTAssertEqual(wave.after[row][column]?.id, body.identity)
                        }
                        XCTAssertEqual(physics.columns[column].count, (0..<GameEngine.size).filter { wave.after[$0][column] != nil }.count)
                    }
                }
            }
        }
    }

    func testJewelsNeverPassThroughEachOther() {
        for wave in waves(seed: 11, turns: 8) {
            var physics = JewelPhysics()
            physics.begin(before: wave.before, after: wave.after, blockers: wave.blockers,
                          clears: Dictionary(uniqueKeysWithValues: wave.cleared.map { ($0, 0.1) }))
            for _ in 0..<120 {
                _ = physics.advance(1 / 60)
                for stack in physics.columns {
                    for (lower, upper) in zip(stack, stack.dropFirst()) where lower.segment == upper.segment {
                        XCTAssertGreaterThan(upper.height - lower.height, 0.98)
                    }
                }
            }
        }
    }

    func testMotionIsTheSameAtEveryFrameRate() {
        guard let wave = waves(seed: 5).first else { return XCTFail("no wave") }
        var smooth = JewelPhysics(), slow = JewelPhysics()
        let a = run(wave, in: &smooth, frame: 1 / 120).time, b = run(wave, in: &slow, frame: 1 / 30).time
        XCTAssertEqual(a, b, accuracy: 0.10)
    }

    func testBlastPushesNeighboursAndTheyReturn() {
        guard let wave = waves(seed: 5).first else { return XCTFail("no wave") }
        var physics = JewelPhysics()
        _ = run(wave, in: &physics)
        for _ in 0..<90 { _ = physics.advance(1 / 60) }
        physics.shove(from: CGPoint(x: 3, y: 3), radius: 3, strength: 12)
        for _ in 0..<3 { _ = physics.advance(1 / 60) }
        XCTAssertGreaterThan(physics.columns[4][3].push.x, 0.1)
        XCTAssertLessThan(physics.columns[2][3].push.x, -0.1)
        for _ in 0..<120 { _ = physics.advance(1 / 60) }
        XCTAssertFalse(physics.isActive)
        XCTAssertEqual(physics.columns[4][3].push.x, 0, accuracy: 0.01)
    }
}
