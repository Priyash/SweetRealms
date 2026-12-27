import XCTest
@testable import SweetRealms

/// The stones round a power-up are simulated. These tests hold the simulation to what makes it look right.
final class JewelSwarmTests: XCTestCase {
    private func stone(at place: SIMD3<Double>, bang: Double = 0, falls: Double = 0, dies: Double = 9, reach: SIMD3<Double> = [0, 0, 0]) -> SwarmPhysics.Body {
        SwarmPhysics.Body(matter: .stone, hue: 0, size: 0.4, born: 0, bang: bang, falls: falls, dies: dies, place: place, hub: [4, 4, 0], reach: reach, spin: 0, turn: 0, flip: 0, flipSpeed: 6)
    }
    private func run(_ physics: inout SwarmPhysics, _ seconds: Double, _ each: (SwarmPhysics) -> Void = { _ in }) {
        for _ in 0..<Int(seconds * 60) { physics.advance(1.0 / 60); each(physics) }
    }

    func testAStoneRunsFasterAsItsRingTightens() {
        var physics = SwarmPhysics(), body = stone(at: [6.2, 4, 0], bang: 0.5)
        body.wide = 2.2
        body.tight = 1
        body.speed = [0, SwarmPhysics.whirl / 2.2, 0]
        physics.add(body)
        var far: [Double] = [], pace: [Double] = []
        run(&physics, 0.48) { let b = $0.bodies[0], d = b.place - b.hub; far.append((d * d).sum().squareRoot()); pace.append((b.speed * b.speed).sum().squareRoot()) }
        XCTAssertEqual(far.last!, 1.1, accuracy: 0.25)
        XCTAssertGreaterThan(pace.last!, pace[2] * 1.5)
        XCTAssertLessThan(far.max()!, 2.6)
    }

    func testTheCrowdDrawsItsShapeBeforeItFalls() {
        var physics = SwarmPhysics()
        physics.add(stone(at: [4, 4, 0], falls: 0.5, reach: [2, 1, 0]))
        run(&physics, 0.48)
        XCTAssertEqual(physics.bodies[0].place.x, 6, accuracy: 0.15)
        XCTAssertEqual(physics.bodies[0].place.y, 5, accuracy: 0.15)
    }

    func testAGoalIsReachedOnTheBeat() {
        var physics = SwarmPhysics(), body = stone(at: [1, 1, 0])
        body.speed = [-9, 4, 0]
        body.goal = [7, 6]
        body.arrives = 0.5
        physics.add(body)
        run(&physics, 0.45) { XCTAssertTrue($0.arrivals.isEmpty) }
        let near = physics.bodies[0].place
        XCTAssertLessThan(hypot(near.x - 7, near.y - 6), 0.5)
        run(&physics, 0.1)
        XCTAssertEqual(physics.arrivals.count, 1)
        XCTAssertTrue(physics.bodies.isEmpty)
    }

    func testStonesStayInsideTheFrameBounceAndComeToRest() {
        var physics = SwarmPhysics()
        for index in 0..<60 { let angle = Double(index) * 0.7; physics.add(stone(at: [4, 4, 0], falls: 0.1, reach: [cos(angle) * 5, sin(angle) * 5, 0])) }
        physics.shock(at: [4, 1], after: 0.8, push: 15, reach: 3)
        run(&physics, 4) { for body in $0.bodies {
            XCTAssertTrue(body.place.x.isFinite && body.place.y.isFinite)
            XCTAssertTrue((-0.4...8.4).contains(body.place.x) && body.place.y > -0.4)
        } }
        let pace = physics.bodies.map { hypot($0.speed.x, $0.speed.y) }.reduce(0, +) / 60
        XCTAssertLessThan(pace, 1.2)
        XCTAssertGreaterThan(Set(physics.bodies.map { Int($0.place.x * 2) }).count, 5, "They pile up side by side, not in one spot.")
    }

    func testShapesHaveTheirSize() {
        for shape in [SwarmShape.ring(2), .star(2), .heart(2), .spiral(2), .wings(2), .cross(2)] {
            for step in 0..<100 {
                let point = shape.point((Double(step) + 0.5) / 100) { 0.5 }
                XCTAssertLessThan(hypot(point.x, point.y), 2.6)
            }
        }
        for step in 0..<50 { let point = SwarmShape.beam(left: 3, right: 5, isUpright: false).point(0.5) { Double(step) / 50 }; XCTAssertTrue((-3.1...5.1).contains(point.x)) }
    }

    @MainActor func testTheSwarmNeverOutgrowsItsRoom() {
        let swarm = JewelSwarm()
        swarm.setBounds(CGRect(x: 0, y: 0, width: 400, height: 400), cell: 50)
        for _ in 0..<20 { swarm.gather(at: CGPoint(x: 200, y: 200), start: 0, bang: 0.4, shape: .ring(2), hues: [0, 1], stones: 40, lights: 50) }
        XCTAssertLessThanOrEqual(swarm.physics.bodies.count, JewelSwarm.most + 2)
        for _ in 0..<300 { swarm.advance(1.0 / 60) }
        XCTAssertTrue(swarm.physics.bodies.isEmpty)
    }
}
