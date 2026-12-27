import XCTest
import GameCore
@testable import SweetRealms

/// The jewels ride the Prismatic Surge: all of them take part, none is lost, and each comes back to its own column.
final class SurgeRideTests: XCTestCase {
    private func ride(chosen: Int = 3) -> SurgeRide {
        var riders: [SurgeRide.Rider] = []
        for row in 0..<8 { for column in 0..<8 {
            let order = row * 8 + column
            riders.append(.init(id: GemIdentity(namespace: 7, sequence: UInt64(order)), home: [Double(column) + 0.5, Double(row) + 0.5], exit: [Double(column) + 0.5, 8.3], beat: order % 13 == 5 && order / 13 < chosen ? order / 13 : nil))
        } }
        return SurgeRide(riders: riders, foot: [4, 1.7], tall: 4.3)
    }

    func testEveryJewelIsLiftedCirclesAndIsThrownOut() {
        var show = ride()
        XCTAssertEqual(show.riders.count, 64)
        var near = Set<GemIdentity>(), far = Set<GemIdentity>(), moved: [GemIdentity: Double] = [:]
        while !show.isOver {
            _ = show.advance(1.0 / 60)
            for rider in show.riders {
                XCTAssertTrue(rider.place.x.isFinite && rider.place.y.isFinite)
                XCTAssertTrue((-1.5...9.5).contains(rider.place.x) && (-1.5...10).contains(rider.place.y), "\(rider.place) at \(show.clock)")
                let way = rider.place - rider.home
                moved[rider.id] = max(moved[rider.id] ?? 0, hypot(way.x, way.y))
                guard show.clock > 0.6, show.clock < show.score.breaks else { continue }
                if rider.isNear { near.insert(rider.id) } else { far.insert(rider.id) }
            }
        }
        XCTAssertTrue(moved.values.allSatisfy { $0 > 1 }, "No jewel looks on.")
        XCTAssertGreaterThan(near.intersection(far).count, 40, "They go round the crystal, behind it and in front of it.")
        for rider in show.riders {
            XCTAssertLessThan(rider.light, 0.05, "It is out of sight before the columns pour.")
            XCTAssertEqual(rider.place.x, rider.exit.x, accuracy: 0.9)
        }
    }

    func testTheChosenBecomePowerGemsInTheHeartOfTheCrystalOnTheBeat() {
        for chosen in 3...5 {
            var show = ride(chosen: chosen), born: [GemIdentity] = []
            while !show.isOver {
                for identity in show.advance(1.0 / 60) {
                    born.append(identity)
                    guard let rider = show.riders.first(where: { $0.id == identity }) else { return XCTFail("Unknown jewel") }
                    XCTAssertLessThan(hypot(rider.place.x - show.heart.x, rider.place.y - show.heart.y), 1.0)
                    XCTAssertTrue(rider.isNear)
                }
            }
            XCTAssertEqual(born.count, chosen)
            XCTAssertEqual(Set(born).count, chosen)
            XCTAssertLessThan(show.score.pours, 2.1, "The player does not wait long.")
        }
    }

    func testASurgeWithoutJewelsEnds() {
        var show = SurgeRide(riders: [], foot: [4, 1.7], tall: 4.3)
        for _ in 0..<180 { XCTAssertTrue(show.advance(1.0 / 60).isEmpty) }
        XCTAssertTrue(show.isOver)
    }
}
