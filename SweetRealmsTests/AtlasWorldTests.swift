import XCTest
@testable import SweetRealms

final class AtlasWorldTests: XCTestCase {
    func testEveryLevelSitsInsideTheWorld() {
        for level in 1...Journey.length {
            let point = AtlasWorld.position(of: level)
            let radius = AtlasWorld.nodeSize(of: level) / 2
            XCTAssertGreaterThanOrEqual(point.x - radius, 0, "Level \(level)")
            XCTAssertLessThanOrEqual(point.x + radius, AtlasWorld.width, "Level \(level)")
            XCTAssertTrue((0...AtlasWorld.height).contains(point.y), "Level \(level)")
        }
    }

    func testLevelMedallionsNeverOverlapEnoughToStealTaps() {
        for first in 1..<Journey.length {
            for second in (first + 1)...Journey.length {
                let a = AtlasWorld.position(of: first), b = AtlasWorld.position(of: second)
                XCTAssertGreaterThan(hypot(a.x - b.x, a.y - b.y), 40, "Levels \(first) and \(second)")
            }
        }
    }

    func testRealmsStackIntoOneUpwardJourney() {
        XCTAssertLessThan(AtlasWorld.position(of: 1).y, AtlasWorld.position(of: 11).y)
        XCTAssertLessThan(AtlasWorld.position(of: 11).y, AtlasWorld.position(of: 21).y)
        for (a, b) in zip(AtlasWorld.journey, AtlasWorld.journey.dropFirst()) {
            XCTAssertLessThan(hypot(a.x - b.x, a.y - b.y), 60, "The painted route must be continuous across realm gates.")
        }
    }

    func testRealmsCrossFadeOnlyInsideTheirTransitionZone() {
        for realm in AtlasRealm.allCases.dropFirst() {
            let border = AtlasWorld.border(below: realm), half = AtlasWorld.transitionZone / 2
            XCTAssertEqual(AtlasWorld.presence(of: realm, at: border - half), 0, accuracy: 0.001)
            XCTAssertEqual(AtlasWorld.presence(of: realm, at: border), 0.5, accuracy: 0.001)
            XCTAssertEqual(AtlasWorld.presence(of: realm, at: border + half), 1, accuracy: 0.001)
        }
        XCTAssertEqual(AtlasWorld.presence(of: .emerald, at: 0), 1)
    }

    func testDepthLayersMoveAtTheirSpecifiedShareOfTheScroll() {
        XCTAssertEqual([AtlasWorld.Layer.sky, AtlasWorld.Layer.horizon, AtlasWorld.Layer.midground, AtlasWorld.Layer.path], [0.1, 0.3, 0.6, 1.0])
    }

    func testTheRoadIsOneUnbrokenCurve() {
        for (a, b) in zip(AtlasWorld.journey, AtlasWorld.journey.dropFirst()) {
            XCTAssertLessThan(hypot(b.x - a.x, b.y - a.y), 60, "The spline must not jump, even between realms")
        }
    }
}
