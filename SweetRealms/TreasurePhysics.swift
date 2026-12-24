import CoreGraphics
import Foundation

/// Rigid jewels and coins for the Level Complete screen. They fall, bounce on the
/// real outline of the sign and the button, knock into each other, roll and come
/// to rest. Pure arithmetic with a fixed step, so it can be tested without a screen.
struct TreasurePhysics {
    struct Body {
        var position: CGPoint
        var velocity: CGVector
        var radius: CGFloat
        var angle: CGFloat = 0
        var spin: CGFloat = 0
        /// Seconds spent almost still. A body that has slept stays put until something hits it.
        var stillness: CGFloat = 0
        var isAsleep: Bool { stillness > 0.5 }
        /// Drawn away by something: it no longer touches ledges, walls or its neighbours.
        var isFree = false
    }

    /// A ledge things can land on, as a line with a round edge.
    struct Ledge { var from: CGPoint; var to: CGPoint; var thickness: CGFloat }

    static let step: CGFloat = 1.0 / 120
    var bodies: [Body] = []
    var ledges: [Ledge] = []
    var walls: ClosedRange<CGFloat> = 0...390
    var floor: CGFloat = 0
    var gravity: CGFloat = 1_500
    private var debt: CGFloat = 0
    /// Hard knocks since the last frame, for sparks and sound.
    private(set) var impacts: [(point: CGPoint, force: CGFloat)] = []

    var isAtRest: Bool { bodies.allSatisfy(\.isAsleep) }

    /// Pushes everything near `point` away from it.
    mutating func shove(from point: CGPoint, reach: CGFloat, force: CGFloat) {
        for index in bodies.indices {
            let dx = bodies[index].position.x - point.x, dy = bodies[index].position.y - point.y, distance = max(1, hypot(dx, dy))
            guard distance < reach else { continue }
            let push = force * (1 - distance / reach)
            bodies[index].velocity.dx += dx / distance * push
            bodies[index].velocity.dy += abs(dy / distance) * push + push * 0.5
            bodies[index].spin += (dx > 0 ? -1 : 1) * push / max(1, bodies[index].radius) * 0.4
            bodies[index].stillness = 0
        }
    }

    mutating func advance(_ elapsed: CGFloat) {
        impacts.removeAll(keepingCapacity: true)
        debt += min(elapsed, 0.05)
        while debt >= Self.step { debt -= Self.step; tick(Self.step) }
    }

    private mutating func tick(_ dt: CGFloat) {
        for index in bodies.indices where !bodies[index].isAsleep {
            bodies[index].velocity.dy -= gravity * dt
            bodies[index].velocity.dx *= 0.9985
            bodies[index].position.x += bodies[index].velocity.dx * dt
            bodies[index].position.y += bodies[index].velocity.dy * dt
            bodies[index].angle += bodies[index].spin * dt
        }
        // Several light passes settle a pile without jitter.
        for pass in 0..<4 {
            for first in bodies.indices where !bodies[first].isFree { for second in bodies.indices where second > first && !bodies[second].isFree { separate(first, second, bounces: pass == 0) } }
            for index in bodies.indices where !bodies[index].isAsleep && !bodies[index].isFree { contain(index, bounces: pass == 0) }
        }
        for index in bodies.indices {
            let speed = hypot(bodies[index].velocity.dx, bodies[index].velocity.dy)
            // Gravity adds a little speed every step, so "still" allows for it.
            if speed < 24 { bodies[index].stillness += dt } else if !bodies[index].isAsleep { bodies[index].stillness = 0 }
            if bodies[index].isAsleep { bodies[index].velocity = CGVector(dx: 0, dy: 0); bodies[index].spin = 0 }
        }
    }

    private mutating func separate(_ a: Int, _ b: Int, bounces: Bool) {
        if bodies[a].isAsleep && bodies[b].isAsleep { return }
        let dx = bodies[b].position.x - bodies[a].position.x, dy = bodies[b].position.y - bodies[a].position.y
        let reach = bodies[a].radius + bodies[b].radius, squared = dx * dx + dy * dy
        guard squared < reach * reach else { return }
        let distance = max(0.01, squared.squareRoot()), nx = dx / distance, ny = dy / distance
        let massA = bodies[a].isAsleep ? 1_000_000 : bodies[a].radius * bodies[a].radius, massB = bodies[b].isAsleep ? 1_000_000 : bodies[b].radius * bodies[b].radius
        let overlap = (reach - distance) * 0.6, shareA = massB / (massA + massB), shareB = 1 - shareA
        bodies[a].position.x -= nx * overlap * shareA; bodies[a].position.y -= ny * overlap * shareA
        bodies[b].position.x += nx * overlap * shareB; bodies[b].position.y += ny * overlap * shareB
        let closing = (bodies[b].velocity.dx - bodies[a].velocity.dx) * nx + (bodies[b].velocity.dy - bodies[a].velocity.dy) * ny
        guard closing < 0 else { return }
        if -closing > 160 { bodies[a].stillness = 0; bodies[b].stillness = 0 }
        let impulse = -(1 + (bounces && closing < -60 ? 0.42 : 0)) * closing
        bodies[a].velocity.dx -= nx * impulse * shareA; bodies[a].velocity.dy -= ny * impulse * shareA
        bodies[b].velocity.dx += nx * impulse * shareB; bodies[b].velocity.dy += ny * impulse * shareB
        // Glancing blows turn into spin.
        let slide = (bodies[b].velocity.dx - bodies[a].velocity.dx) * -ny + (bodies[b].velocity.dy - bodies[a].velocity.dy) * nx
        bodies[a].spin += slide * 0.02 / bodies[a].radius * 8; bodies[b].spin += slide * 0.02 / bodies[b].radius * 8
        if bounces && closing < -260 { impacts.append((CGPoint(x: bodies[a].position.x + nx * bodies[a].radius, y: bodies[a].position.y + ny * bodies[a].radius), -closing)) }
    }

    private mutating func contain(_ index: Int, bounces: Bool) {
        let radius = bodies[index].radius
        if bodies[index].position.y < floor + radius { meet(index, normal: CGVector(dx: 0, dy: 1), depth: floor + radius - bodies[index].position.y, bounces: bounces) }
        if bodies[index].position.x < walls.lowerBound + radius { meet(index, normal: CGVector(dx: 1, dy: 0), depth: walls.lowerBound + radius - bodies[index].position.x, bounces: bounces) }
        if bodies[index].position.x > walls.upperBound - radius { meet(index, normal: CGVector(dx: -1, dy: 0), depth: bodies[index].position.x - walls.upperBound + radius, bounces: bounces) }
        for ledge in ledges {
            let along = CGVector(dx: ledge.to.x - ledge.from.x, dy: ledge.to.y - ledge.from.y), length = max(1, along.dx * along.dx + along.dy * along.dy)
            let u = min(1, max(0, ((bodies[index].position.x - ledge.from.x) * along.dx + (bodies[index].position.y - ledge.from.y) * along.dy) / length))
            let dx = bodies[index].position.x - ledge.from.x - along.dx * u, dy = bodies[index].position.y - ledge.from.y - along.dy * u
            let distance = max(0.01, hypot(dx, dy)), reach = radius + ledge.thickness
            guard distance < reach else { continue }
            meet(index, normal: CGVector(dx: dx / distance, dy: dy / distance), depth: reach - distance, bounces: bounces)
        }
    }

    private mutating func meet(_ index: Int, normal: CGVector, depth: CGFloat, bounces: Bool) {
        bodies[index].position.x += normal.dx * depth
        bodies[index].position.y += normal.dy * depth
        let into = bodies[index].velocity.dx * normal.dx + bodies[index].velocity.dy * normal.dy
        guard into < 0 else { return }
        if bounces && into < -300 { impacts.append((CGPoint(x: bodies[index].position.x - normal.dx * bodies[index].radius, y: bodies[index].position.y - normal.dy * bodies[index].radius), -into)) }
        let bounce: CGFloat = bounces && into < -70 ? 1.44 : 1
        bodies[index].velocity.dx -= normal.dx * into * bounce
        bodies[index].velocity.dy -= normal.dy * into * bounce
        // Friction turns sliding into rolling.
        let tangent = CGVector(dx: normal.dy, dy: -normal.dx)
        let slide = bodies[index].velocity.dx * tangent.dx + bodies[index].velocity.dy * tangent.dy
        let grip = min(1, 7 * Self.step) * slide
        bodies[index].velocity.dx -= tangent.dx * grip
        bodies[index].velocity.dy -= tangent.dy * grip
        bodies[index].spin += (-slide / bodies[index].radius - bodies[index].spin) * 0.25
    }
}

/// A damped spring: what makes a sign rock when a star lands on it.
struct Spring {
    var value: CGFloat
    var target: CGFloat
    var speed: CGFloat = 0
    var stiffness: CGFloat = 170
    var damping: CGFloat = 13

    mutating func advance(_ elapsed: CGFloat) {
        var left = min(elapsed, 0.05)
        while left > 0 {
            let dt = min(left, 1.0 / 240)
            speed += ((target - value) * stiffness - speed * damping) * dt
            value += speed * dt
            left -= dt
        }
    }
}
