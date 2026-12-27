import SpriteKit
import XCTest
@testable import SweetRealms

/// The two bottom bars: their pictures, their light, and that they never run away.
@MainActor
final class MenuLifeTests: XCTestCase {
    func testBubblesStayInTheFlaskAndPopAtItsSurface() {
        var sparks = MenuSparks()
        sparks.homes = [CGPoint(x: 100, y: 100)]
        sparks.flask = .init(middle: CGPoint(x: 100, y: 80), radius: 60, surface: 100)
        for index in 0..<30 { sparks.add(.init(kind: .bubble, home: 0, place: CGPoint(x: 70 + CGFloat(index) * 2, y: 40), speed: CGVector(dx: 0, dy: 0), size: 12, hue: 4, lasts: 6)) }
        for _ in 0..<360 {
            sparks.advance(1 / 60)
            for bit in sparks.bits { XCTAssertLessThanOrEqual(hypot(bit.place.x - 100, bit.place.y - 80), 64); XCTAssertLessThanOrEqual(bit.place.y, 104) }
        }
        XCTAssertTrue(sparks.bits.isEmpty, "They pop when they reach the surface.")
    }

    func testStonesFallAndBounceOnTheRail() {
        var sparks = MenuSparks()
        sparks.homes = [CGPoint(x: 100, y: 100)]
        sparks.floor = 40
        sparks.add(.init(kind: .gem, home: 0, place: CGPoint(x: 100, y: 120), speed: CGVector(dx: 80, dy: 300), size: 30, hue: 1, lasts: 2))
        var top: CGFloat = 0, low: CGFloat = 999
        for _ in 0..<110 { sparks.advance(1 / 60); if let bit = sparks.bits.first { top = max(top, bit.place.y); low = min(low, bit.place.y) } }
        XCTAssertGreaterThan(top, 150)
        XCTAssertGreaterThan(low, 20)
        XCTAssertLessThan(low, 60)
    }

    func testChosenLightCirclesItsThingAndIsLetGo() {
        var sparks = MenuSparks()
        sparks.homes = [CGPoint(x: 200, y: 100)]
        sparks.add(.init(kind: .dust, home: 0, place: CGPoint(x: 330, y: 100), speed: CGVector(dx: 0, dy: 0), size: 20, hue: 0, lasts: 9, ring: 90))
        for frame in 0..<240 {
            sparks.advance(1 / 60)
            guard frame > 90, let bit = sparks.bits.first else { continue }
            let far = hypot(bit.place.x - 200, (bit.place.y - 100) / 0.62)
            XCTAssertTrue((50...170).contains(far), "\(far)")
        }
        sparks.release(0, push: 400)
        XCTAssertNil(sparks.bits.first?.ring)
        for _ in 0..<60 { sparks.advance(1 / 60) }
        XCTAssertTrue(sparks.bits.isEmpty)
    }

    func testEveryThingAnswersAFingerAndTheBarStaysLight() {
        for art in [MenuBarArt.play, .home] {
            let stage = MenuBarStage(size: CGSize(width: 440, height: 140))
            stage.art = art
            for frame in 0..<1_200 {
                let place = art.places[frame / 24 % 5]
                if frame % 24 == 0 { stage.press(place.thing, true); stage.chosen = [place.thing] }
                if frame % 24 == 9 { stage.press(place.thing, false) }
                stage.tick(1.0 / 60)
                XCTAssertLessThanOrEqual(stage.sparks.bits.count, MenuSparks.most)
            }
            for place in art.places { XCTAssertTrue(CGRect(origin: .zero, size: art.size).contains(place.middle)) }
        }
        XCTAssertEqual(Set(MenuBarArt.play.places.map(\.thing) + MenuBarArt.home.places.map(\.thing)), Set(MenuBarArt.Thing.allCases))
    }
}
