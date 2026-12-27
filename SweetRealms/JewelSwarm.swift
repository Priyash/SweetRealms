import GameCore
import SpriteKit

/// The physics of the light and the cut stones round a power-up. Nothing here is a film or a picture of an effect: every
/// stone has a place, a speed and a size in three dimensions, and forces move it, 120 times a second.
///
/// A stone lives through up to three states:
/// 1. **Orbit** – it circles the power gem on a tilted ring that tightens. Its spin is conserved, so it runs faster the
///    closer it comes, like a skater who pulls in her arms.
/// 2. **Flight** – it is let go. The air is thick for a moment, so the whole crowd draws a shape (a ring, a star, a heart,
///    a beam) and hangs there. A stone with a goal is steered to it and arrives on the beat.
/// 3. **Fall** – gravity takes over. Stones bounce on the frame and on each other, roll to a stop and fade. Embers rise.
///
/// Lengths are cells, from the lower left corner of the board. `z` points at the player.
struct SwarmPhysics {
    enum Matter { case stone, light, ember }
    struct Body {
        var matter: Matter
        var hue: Int
        var size: Double
        var born: Double
        /// When it is let go, and when gravity takes it.
        var bang: Double, falls: Double, dies: Double
        var place: SIMD3<Double>
        var speed = SIMD3<Double>(0, 0, 0)
        /// The ring it runs on: middle, axis, width at the start and at the end.
        var hub: SIMD3<Double>, axis: SIMD3<Double> = [0, 0, 1], wide = 0.0, tight = 0.0
        /// Where the thick air lets it come to rest, seen from the middle.
        var reach: SIMD3<Double> = [0, 0, 0]
        /// A goal and the moment to be there.
        var goal: SIMD2<Double>?, arrives = 0.0
        var spin: Double, turn: Double, flip: Double, flipSpeed: Double
        var isLoose = false, hasArrived = false
    }
    struct Shock { let at: SIMD2<Double>, time: Double, push: Double, reach: Double }

    static let gravity = -24.0, thick = 8.0, step = 1.0 / 120, bounce = 0.52
    private(set) var bodies: [Body] = []
    private(set) var clock = 0.0
    private var remainder = 0.0, shocks: [Shock] = []
    var width = 8.0, height = 8.0
    /// Goals reached since the last look.
    var arrivals: [(at: SIMD2<Double>, hue: Int)] = []

    mutating func add(_ body: Body) { bodies.append(body) }
    /// A pressure wave: everything loose in its reach is thrown outwards, whoever it belongs to.
    mutating func shock(at place: SIMD2<Double>, after delay: Double, push: Double, reach: Double) {
        shocks.append(Shock(at: place, time: clock + delay, push: push, reach: reach))
    }
    mutating func clear() { bodies.removeAll(keepingCapacity: true); shocks.removeAll(); arrivals.removeAll(); remainder = 0 }

    mutating func advance(_ elapsed: Double) {
        guard !bodies.isEmpty || !shocks.isEmpty else { clock += min(0.05, max(0, elapsed)); return }
        remainder += min(0.05, max(0, elapsed))
        while remainder >= Self.step { remainder -= Self.step; tick(Self.step) }
    }

    private mutating func tick(_ dt: Double) {
        clock += dt
        for shock in shocks where shock.time <= clock {
            for index in bodies.indices where clock >= bodies[index].bang && bodies[index].goal == nil {
                let dx = bodies[index].place.x - shock.at.x, dy = bodies[index].place.y - shock.at.y, far = (dx * dx + dy * dy).squareRoot()
                guard far < shock.reach else { continue }
                let push = shock.push * (1 - far / shock.reach) / max(0.25, far)
                bodies[index].speed += [dx * push, dy * push + shock.push * 0.18 * (1 - far / shock.reach), 0]
            }
        }
        shocks.removeAll { $0.time <= clock }
        for index in bodies.indices where clock >= bodies[index].born {
            var body = bodies[index]
            move(&body, dt)
            bodies[index] = body
        }
        collide()
        bodies.removeAll { clock >= $0.dies || $0.hasArrived }
    }

    private mutating func move(_ body: inout Body, _ dt: Double) {
        body.turn += body.spin * dt
        body.flip += body.flipSpeed * dt
        if clock < body.bang, body.wide > 0 {
            // Orbit. The pull towards the ring, plus just enough to hold the curve.
            let share = min(1, max(0, (clock - body.born) / max(0.01, body.bang - body.born))), ring = body.wide + (body.tight - body.wide) * share * share
            let closes = (body.tight - body.wide) * 2 * share / max(0.01, body.bang - body.born)
            let off = body.place - body.hub, lift = dot(off, body.axis), flat = off - body.axis * lift, far = max(0.05, length(flat)), out = flat / far
            let along = cross(body.axis, out), outward = dot(body.speed, out), around = dot(body.speed, along)
            let wanted = min(26, Self.whirl * body.tight / far)
            var pull = out * (-around * around / far + 420 * (ring - far) - 38 * (outward - closes))
            pull += along * ((wanted - around) * 16)
            pull += body.axis * (-320 * lift - 34 * dot(body.speed, body.axis))
            body.speed += pull * dt
            body.place += body.speed * dt
            return
        }
        if !body.isLoose {
            body.isLoose = true
            if body.goal == nil { body.speed = body.reach * (Self.thick / (1 - Self.thick * dt)) + body.speed * 0.22 }
        }
        if let goal = body.goal {
            // Steered: the push that brings it to its goal exactly on the beat, and no more.
            let left: Double = max(0.02, body.arrives - clock), way: SIMD3<Double> = SIMD3<Double>(goal.x, goal.y, 0) - body.place
            let toward: Double = 6 / (left * left), hold: Double = 4 / left, step: Double = min(dt, left / 6)
            let push: SIMD3<Double> = way * toward, drag: SIMD3<Double> = body.speed * hold
            body.speed += (push - drag) * step
            body.place += body.speed * dt
            if clock >= body.arrives { body.hasArrived = true; arrivals.append((goal, body.hue)) }
            return
        }
        // Thick air first, then thin; gravity comes in softly, so the crowd hangs for a breath before it falls.
        let loose = min(1, max(0, (clock - body.falls) / 0.22)), air: Double
        switch body.matter {
        case .stone:
            air = Self.thick * (1 - loose) + 0.45 * loose
            body.speed.y += Self.gravity * loose * dt
        case .light:
            air = Self.thick * (1 - loose) + 2.4 * loose
            body.speed.y += -5 * loose * dt
        case .ember:
            air = Self.thick * (1 - loose) + 1.8 * loose
            body.speed.y += 9 * loose * dt
            body.speed.x += sin(clock * 7 + body.turn * 3 + body.place.y * 1.7) * 12 * loose * dt
        }
        body.speed *= max(0, 1 - air * dt)
        body.place += body.speed * dt
        guard body.matter == .stone else { return }
        // The frame. A hit costs speed and turns sliding into rolling.
        let edge = body.size * 0.42
        if body.place.x < edge { body.place.x = edge; body.speed.x = abs(body.speed.x) * Self.bounce; body.spin = -body.speed.y / max(0.1, edge) * 0.4 }
        if body.place.x > width - edge { body.place.x = width - edge; body.speed.x = -abs(body.speed.x) * Self.bounce; body.spin = body.speed.y / max(0.1, edge) * 0.4 }
        if body.place.y < edge, body.speed.y < 0 {
            body.place.y = edge
            body.speed.y = body.speed.y < -1.2 ? -body.speed.y * Self.bounce : 0
            body.speed.x *= 0.82
            body.spin = -body.speed.x / max(0.1, edge)
            body.flipSpeed *= 0.6
        }
    }
    static let whirl = 17.0

    /// Stones do not run through each other once they fall.
    private mutating func collide() {
        let loose = bodies.indices.filter { bodies[$0].matter == .stone && bodies[$0].goal == nil && clock > bodies[$0].falls }
        guard loose.count > 1 else { return }
        for first in 0..<(loose.count - 1) {
            for second in (first + 1)..<loose.count {
                let a = loose[first], b = loose[second], dx = bodies[b].place.x - bodies[a].place.x, near = (bodies[a].size + bodies[b].size) * 0.38
                guard abs(dx) < near else { continue }
                let dy = bodies[b].place.y - bodies[a].place.y
                guard abs(dy) < near else { continue }
                let far = (dx * dx + dy * dy).squareRoot()
                guard far < near, far > 0.0001 else { continue }
                let nx = dx / far, ny = dy / far, push = (near - far) * 0.5
                let ma = bodies[a].size * bodies[a].size, mb = bodies[b].size * bodies[b].size, sum = ma + mb
                bodies[a].place -= [nx * push, ny * push, 0]
                bodies[b].place += [nx * push, ny * push, 0]
                let closing = (bodies[b].speed.x - bodies[a].speed.x) * nx + (bodies[b].speed.y - bodies[a].speed.y) * ny
                guard closing < 0 else { continue }
                let kick = -(1 + Self.bounce) * closing
                bodies[a].speed -= [nx * kick * mb / sum, ny * kick * mb / sum, 0]
                bodies[b].speed += [nx * kick * ma / sum, ny * kick * ma / sum, 0]
            }
        }
    }
    private func dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { (a * b).sum() }
    private func length(_ a: SIMD3<Double>) -> Double { dot(a, a).squareRoot() }
    private func cross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> { [a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x] }
}

/// Shapes that a crowd of stones can draw in the air. One unit is one cell; `share` runs from 0 to 1 through the crowd.
enum SwarmShape {
    case ring(Double), beam(left: Double, right: Double, isUpright: Bool), star(Double), heart(Double), spiral(Double), wings(Double), cross(Double), fountain(Double)

    func point(_ share: Double, _ dice: () -> Double) -> SIMD3<Double> {
        let turn = share * 2 * .pi, blur = 0.86 + 0.28 * dice()
        switch self {
        case .ring(let wide):
            return [cos(turn) * wide * blur, sin(turn) * wide * blur, (dice() - 0.5) * wide * 0.6]
        case .beam(let left, let right, let isUpright):
            let far = (dice() < left / max(0.01, left + right) ? -left : right) * (0.12 + 0.88 * dice()), side = (dice() - 0.5) * 0.7
            return isUpright ? [side, far, dice() - 0.5] : [far, side, dice() - 0.5]
        case .star(let wide):
            // Along the edges of a five-pointed star.
            let edge = share * 10, corner = Int(edge) % 10, part = edge - floor(edge)
            func tip(_ index: Int) -> SIMD2<Double> { let angle = Double.pi / 2 + Double(index) * .pi / 5, far = index % 2 == 0 ? wide : wide * 0.45; return [cos(angle) * far, sin(angle) * far] }
            let place = tip(corner) * (1 - part) + tip(corner + 1) * part, near = 0.94 + 0.10 * dice()
            return [place.x * near, place.y * near, (dice() - 0.5) * 0.8]
        case .heart(let wide):
            let s = sin(turn), near = 0.95 + 0.09 * dice()
            return [s * s * s * wide * near, (13 * cos(turn) - 5 * cos(2 * turn) - 2 * cos(3 * turn) - cos(4 * turn)) / 16 * wide * near, (dice() - 0.5) * 0.6]
        case .spiral(let wide):
            let arm = Double(Int(share * 1000) % 3) * 2 * .pi / 3, far = 0.16 + 0.84 * share, angle = arm + far * 3.4
            return [cos(angle) * far * wide, sin(angle) * far * wide, (dice() - 0.5) * 1.2]
        case .wings(let wide):
            let far = abs(sin(2 * turn)) * wide * blur
            return [cos(turn) * far, sin(turn) * far * 0.9, (dice() - 0.5) * 0.8]
        case .cross(let wide):
            let far = wide * (0.1 + 0.9 * dice()), arm = Int(share * 4) % 4, side = (dice() - 0.5) * 0.6
            return arm == 0 ? [far, side, 0] : arm == 1 ? [side, far, 0] : arm == 2 ? [-far, side, 0] : [side, -far, 0]
        case .fountain(let tall):
            return [(dice() - 0.5) * tall * 0.55, tall * (0.35 + 0.65 * dice()), (dice() - 0.5) * 1.2]
        }
    }
}

/// Puts the simulated stones on the screen: cut jewels that turn in the light, a streak behind the fast ones, and motes
/// of coloured light. Those behind the power gem are drawn behind it.
@MainActor
final class JewelSwarm {
    private(set) var physics = SwarmPhysics()
    let front = SKNode(), back = SKNode()
    private var gems: [SKSpriteNode] = [], glows: [SKSpriteNode] = [], used = 0
    private var frame = CGRect.zero, cell: CGFloat = 1
    static let most = 260
    static let hues: [UIColor] = [(1, 0.20, 0.36), (1, 0.52, 0.14), (1, 0.82, 0.25), (0.28, 0.92, 0.42), (0.26, 0.58, 1), (0.74, 0.34, 1), (0.22, 0.92, 0.94)].map { UIColor(red: $0.0, green: $0.1, blue: $0.2, alpha: 1) }

    func setBounds(_ rect: CGRect, cell: CGFloat) {
        frame = rect
        self.cell = max(1, cell)
        physics.width = Double(rect.width / self.cell)
        physics.height = Double(rect.height / self.cell)
    }
    func clear() { physics.clear(); show() }

    func spot(_ place: CGPoint) -> SIMD2<Double> { [Double((place.x - frame.minX) / cell), Double((place.y - frame.minY) / cell)] }

    /// A crowd that gathers round `place`, is let go at `bang` and draws `shape`. `goals` are flown to instead, on time.
    func gather(at place: CGPoint, start: Double, bang: Double, shape: SwarmShape, hues: [Int], stones: Int, lights: Int, embers: Int = 0,
                wide: Double = 2.1, tight: Double = 1.0, isFlat: Bool = false, hang: Double = 0.20, goals: [(at: CGPoint, time: Double)] = []) {
        let room = max(0, Self.most - physics.bodies.count), asked = stones + lights + embers
        guard asked > 0, room > 8 else { return }
        let thin = min(1, Double(room) / Double(asked)) * (PowerSaving.enabled ? 0.5 : 1), middle = spot(place), now = physics.clock
        for (matter, count) in [(SwarmPhysics.Matter.stone, stones), (.light, lights), (.ember, embers)] {
            let total = Int((Double(count) * thin).rounded())
            for index in 0..<max(0, total) {
                let share = (Double(index) + 0.5) / Double(total), hue = hues[Int(share * Double(hues.count)) % hues.count]
                // Three rings, tilted against each other like the hoops of a gyroscope.
                let lean = isFlat ? 0 : [1.12, 1.12, 1.25][index % 3], roll = [0.5, 2.6, 4.7][index % 3], axis = SIMD3(sin(lean) * cos(roll), sin(lean) * sin(roll), cos(lean))
                let side = SIMD3(-sin(roll), cos(roll), 0.0), other = SIMD3(axis.y * side.z - axis.z * side.y, axis.z * side.x - axis.x * side.z, axis.x * side.y - axis.y * side.x)
                let angle = Double(index) * 2.399963, ring = isFlat ? wide * (0.35 + 0.65 * share) : wide, close = isFlat ? tight * (0.35 + 0.65 * share) : tight
                let reach = shape.point(share, { Double.random(in: 0...1) }), out = side * cos(angle) + other * sin(angle), along = other * cos(angle) - side * sin(angle)
                let size = matter == .stone ? Double.random(in: 0.28...0.50) : matter == .light ? Double.random(in: 0.20...0.44) : Double.random(in: 0.20...0.40)
                let born = now + start + Double.random(in: 0...0.06), release = now + max(bang, start)
                var body = SwarmPhysics.Body(matter: matter, hue: hue, size: size, born: born, bang: release, falls: release + hang + 0.10 * Double.random(in: 0...1),
                                             dies: release + hang + (matter == .stone ? Double.random(in: 0.95...1.65) : Double.random(in: 0.35...0.85)),
                                             place: SIMD3(middle.x, middle.y, 0) + out * ring, hub: SIMD3(middle.x, middle.y, 0), axis: axis, wide: ring, tight: close, reach: reach,
                                             spin: Double.random(in: -9...9), turn: Double.random(in: 0...6.28), flip: Double.random(in: 0...6.28), flipSpeed: Double.random(in: 5...12))
                body.speed = along * (SwarmPhysics.whirl * close / max(0.4, ring))
                if matter != .ember, !goals.isEmpty, index % 3 != 2 {
                    let goal = goals[index % goals.count]
                    body.goal = spot(goal.at)
                    body.arrives = now + max(goal.time, bang + 0.10)
                    body.dies = body.arrives + 0.2
                }
                physics.add(body)
            }
        }
        physics.shock(at: middle, after: bang, push: 15, reach: 3.4)
    }

    /// Loose pieces of one colour, thrown from a jewel that is dissolving, away from what struck it.
    func shed(hue: Int, at place: CGPoint, from source: CGPoint?, stones: Int, lights: Int, embers: Int) {
        let room = Self.most - physics.bodies.count, middle = spot(place), now = physics.clock
        guard room > 20 else { return }
        var away = SIMD2<Double>(0, 0)
        if let source { let other = spot(source), way = middle - other, far = max(0.4, (way * way).sum().squareRoot()); away = way / far * min(1.5, 2.4 / far) }
        for (matter, count) in [(SwarmPhysics.Matter.stone, stones), (.light, lights), (.ember, embers)] {
            for index in 0..<(room < 90 ? (count + 1) / 2 : count) {
                let angle = (Double(index) + Double.random(in: 0...0.8)) / Double(max(1, count)) * 2 * .pi, far = matter == .stone ? Double.random(in: 0.45...0.95) : Double.random(in: 0.30...0.80)
                let life = matter == .stone ? Double.random(in: 0.75...1.25) : Double.random(in: 0.40...0.80)
                // Light leaves in a spiral, which is what makes it look like magic and not like dust.
                var body = SwarmPhysics.Body(matter: matter, hue: hue, size: matter == .stone ? Double.random(in: 0.15...0.30) : Double.random(in: 0.18...0.34), born: now, bang: now, falls: now + 0.12, dies: now + life,
                                             place: [middle.x + cos(angle) * 0.22, middle.y + sin(angle) * 0.22, Double.random(in: -0.3...0.6)], hub: [middle.x, middle.y, 0],
                                             reach: [cos(angle) * far + away.x * 0.7, sin(angle) * far + away.y * 0.7 + 0.18, Double.random(in: 0...0.6)],
                                             spin: Double.random(in: -10...10), turn: Double.random(in: 0...6.28), flip: Double.random(in: 0...6.28), flipSpeed: Double.random(in: 6...14))
                body.speed = [-sin(angle) * 26, cos(angle) * 26, 0]
                physics.add(body)
            }
        }
    }
    /// Motes that fly to a place and are there on time. They swing out first, so their ways are curves.
    func send(hue: Int, from place: CGPoint, to goal: CGPoint, start: Double, arrives: Double, count: Int) {
        guard Self.most - physics.bodies.count > 30 else { return }
        let middle = spot(place), now = physics.clock
        for index in 0..<(PowerSaving.enabled ? 1 : count) {
            let side = index.isMultiple(of: 2) ? 1.0 : -1.0, born = now + start + Double(index) * 0.02
            var body = SwarmPhysics.Body(matter: .light, hue: hue, size: Double.random(in: 0.24...0.38), born: born, bang: born, falls: now + arrives, dies: now + arrives + 0.3, place: [middle.x, middle.y, 0.2], hub: [middle.x, middle.y, 0],
                                         spin: 0, turn: Double.random(in: 0...6.28), flip: 0, flipSpeed: 0)
            body.speed = [side * Double.random(in: 5...10), Double.random(in: -5...1), 0]
            body.goal = spot(goal)
            body.arrives = max(now + arrives, born + 0.12)
            physics.add(body)
        }
    }

    /// Something heavy lands or bursts: loose stones near it jump.
    func shove(at place: CGPoint, push: Double, reach: Double, after delay: Double = 0) { physics.shock(at: spot(place), after: delay, push: push, reach: reach) }

    func advance(_ elapsed: TimeInterval) {
        guard !physics.bodies.isEmpty || used > 0 else { physics.advance(elapsed); return }
        physics.advance(elapsed)
        for arrival in physics.arrivals.prefix(10) {
            shed(hue: arrival.hue, at: CGPoint(x: frame.minX + CGFloat(arrival.at.x) * cell, y: frame.minY + CGFloat(arrival.at.y) * cell), from: nil, stones: 0, lights: 3, embers: 0)
        }
        physics.arrivals.removeAll()
        show()
    }

    /// One sprite per body, reused in order. Sprites are only moved, never made anew while there are spare ones.
    private func show() {
        let now = physics.clock
        var stones = 0, lights = 0
        func node(_ list: inout [SKSpriteNode], _ index: Int, _ make: () -> SKSpriteNode) -> SKSpriteNode {
            if index == list.count { list.append(make()) }
            return list[index]
        }
        for body in physics.bodies where now >= body.born {
            let age = now - body.born, left = body.dies - now, depth = 1 + CGFloat(body.place.z) * 0.13, layer = body.place.z < -0.05 && now < body.bang ? back : front
            let at = CGPoint(x: frame.minX + CGFloat(body.place.x) * cell, y: frame.minY + CGFloat(body.place.y) * cell)
            let pace = CGFloat((body.speed.x * body.speed.x + body.speed.y * body.speed.y).squareRoot()), heading = CGFloat(atan2(body.speed.y, body.speed.x))
            if body.matter == .stone {
                let gem = node(&gems, stones) { SKSpriteNode() }
                stones += 1
                if gem.parent !== layer { gem.removeFromParent(); layer.addChild(gem) }
                gem.isHidden = false
                gem.texture = RealmArt.texture("FXJewel\(body.hue + 1)")
                let side = CGFloat(body.size) * cell * depth * CGFloat(min(1, left / 0.22)), face = CGFloat(cos(body.flip))
                gem.size = CGSize(width: side * (0.42 + 0.58 * abs(face)), height: side)
                gem.position = at
                gem.zRotation = CGFloat(body.turn)
                gem.alpha = CGFloat(min(1, age / 0.06))
                // A facet that faces the player flashes.
                gem.color = .white
                gem.colorBlendFactor = max(0, face - 0.86) * 5
                gem.zPosition = CGFloat(body.place.z) * 0.1 + 1
            }
            let isStreak = body.matter == .stone
            guard !isStreak || pace > 5 else { continue }
            let light = node(&glows, lights) { let made = SKSpriteNode(texture: RealmArt.texture("BloomMote")); made.blendMode = .add; made.colorBlendFactor = 1; return made }
            lights += 1
            if light.parent !== layer { light.removeFromParent(); layer.addChild(light) }
            light.isHidden = false
            light.color = Self.hues[body.hue % 7]
            let wide = CGFloat(body.size) * cell * depth * (isStreak ? 1.0 : 1.35), long = min(cell * 2.6, pace * cell * 0.085)
            light.size = CGSize(width: wide + long, height: wide)
            light.zRotation = heading
            light.position = CGPoint(x: at.x - cos(heading) * long * 0.4, y: at.y - sin(heading) * long * 0.4)
            let twinkle = isStreak ? min(1, (pace - 5) / 7) * 0.9 : 0.75 + 0.25 * CGFloat(sin(now * 23 + body.turn * 5))
            light.alpha = twinkle * CGFloat(min(1, age / 0.06, left / 0.25))
            light.zPosition = CGFloat(body.place.z) * 0.1
        }
        for index in stones..<max(stones, gems.count) { gems[index].isHidden = true }
        for index in lights..<max(lights, glows.count) { glows[index].isHidden = true }
        used = stones + lights
    }
}
