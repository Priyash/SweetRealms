import XCTest
@testable import SweetRealms

final class TreasurePhysicsTests: XCTestCase {
    private func shower(_ count: Int = 30) -> TreasurePhysics {
        var world = TreasurePhysics()
        world.walls = 0...390
        world.ledges = [.init(from: CGPoint(x: 80, y: 300), to: CGPoint(x: 310, y: 300), thickness: 12)]
        for index in 0..<count {
            let share = CGFloat(index) / CGFloat(count)
            world.bodies.append(.init(position: CGPoint(x: 40 + 310 * share, y: 600 + CGFloat(index % 5) * 34),
                                      velocity: CGVector(dx: (share - 0.5) * 300, dy: 200), radius: 10 + CGFloat(index % 3) * 3, spin: 4))
        }
        return world
    }

    func testTreasureStaysOnScreenNeverOverlapsAndComesToRest() {
        var world = shower(), rested: CGFloat?
        var time: CGFloat = 0
        while time < 14 {
            world.advance(1.0 / 60)
            time += 1.0 / 60
            for body in world.bodies {
                XCTAssertGreaterThan(body.position.y, body.radius - 4)
                XCTAssertTrue((body.radius - 4...394 - body.radius).contains(body.position.x))
                XCTAssertTrue(body.position.x.isFinite && body.angle.isFinite)
            }
            if world.isAtRest { rested = time; break }
        }
        XCTAssertNotNil(rested, "The pile must settle.")
        for a in world.bodies.indices { for b in world.bodies.indices where b > a {
            let p = world.bodies[a], q = world.bodies[b]
            XCTAssertGreaterThan(hypot(p.position.x - q.position.x, p.position.y - q.position.y), (p.radius + q.radius) * 0.86)
        } }
    }

    func testSomeTreasureLandsOnTheSign() {
        var world = shower()
        for _ in 0..<900 { world.advance(1.0 / 60) }
        XCTAssertTrue(world.bodies.contains { $0.position.y > 300 }, "The sign is solid.")
        XCTAssertTrue(world.bodies.contains { $0.position.y < 60 }, "The rest reaches the ground.")
    }

    func testATapWakesThePile() {
        var world = shower()
        for _ in 0..<900 { world.advance(1.0 / 60) }
        world.shove(from: CGPoint(x: 195, y: 0), reach: 160, force: 700)
        XCTAssertFalse(world.isAtRest)
    }

    func testFrameRateDoesNotChangeTheFall() {
        var smooth = shower(6), rough = shower(6)
        for _ in 0..<60 { smooth.advance(1.0 / 60) }
        for _ in 0..<30 { rough.advance(1.0 / 30) }
        for (a, b) in zip(smooth.bodies, rough.bodies) { XCTAssertEqual(a.position.y, b.position.y, accuracy: 14) }
    }

    func testSpringSettlesOnItsTarget() {
        var spring = Spring(value: 0, target: 1)
        var peak: CGFloat = 0
        for _ in 0..<240 { spring.advance(1.0 / 60); peak = max(peak, spring.value) }
        XCTAssertEqual(spring.value, 1, accuracy: 0.002)
        XCTAssertGreaterThan(peak, 1.03, "It should overshoot, like something with weight.")
    }
}
