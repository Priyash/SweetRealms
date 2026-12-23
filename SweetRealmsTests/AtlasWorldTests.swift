import XCTest
@testable import SweetRealms

final class AtlasWorldTests: XCTestCase {
    func testEveryLevelSitsInsideTheWorld() {
        for level in 1...30 {
            let point = AtlasWorld.position(of: level)
            let radius = AtlasWorld.nodeSize(of: level) / 2
            XCTAssertGreaterThanOrEqual(point.x - radius, 0, "Level \(level)")
            XCTAssertLessThanOrEqual(point.x + radius, AtlasWorld.width, "Level \(level)")
            XCTAssertTrue((0...AtlasWorld.height).contains(point.y), "Level \(level)")
        }
    }

    func testLevelMedallionsNeverOverlapEnoughToStealTaps() {
        for first in 1..<30 {
            for second in (first + 1)...30 {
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
}
