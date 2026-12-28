import SpriteKit
import UIKit

/// A spring with weight. Everything on the map that bends, sways or lands ends in one of these, so it never stops dead.
struct MeshSpring: Equatable {
    var place: CGFloat = 0, speed: CGFloat = 0
    /// How fast it swings in a second (in radians), and how soon it comes to rest: 1 is without any overshoot.
    let pace: CGFloat, calm: CGFloat

    init(pace: CGFloat, calm: CGFloat) { self.pace = pace; self.calm = calm }

    mutating func move(_ step: CGFloat, towards goal: CGFloat) {
        // Short steps keep it exact at every frame rate.
        let count = max(1, Int((step * 240).rounded(.up))), h = step / CGFloat(count)
        for _ in 0..<count {
            speed += ((goal - place) * pace * pace - 2 * calm * pace * speed) * h
            place += speed * h
        }
    }
}

/// The air over the map: slow gusts that travel up the valley, the pull of a quick scroll, and pushes from touches and openings.
/// Plants, animals and everything that flies feel the same air, so a gust is seen going through all of them.
struct AtlasWind {
    struct Puff { let place: CGPoint, reach: CGFloat, force: CGFloat; var age: CGFloat = 0 }
    private(set) var clock: CGFloat = 0
    /// How fast the camera travels, in points a second.
    var travel: CGFloat = 0
    private(set) var puffs: [Puff] = []

    mutating func move(_ step: CGFloat) {
        clock += step
        for index in puffs.indices { puffs[index].age += step }
        puffs.removeAll { $0.age > 1.6 }
    }
    mutating func puff(at place: CGPoint, reach: CGFloat, force: CGFloat) {
        if puffs.count > 5 { puffs.removeFirst() }
        puffs.append(Puff(place: place, reach: reach, force: force))
    }

    func at(_ p: CGPoint) -> CGVector {
        let gust = 0.5 + 0.5 * sin(p.y * 0.008 - clock * 0.9 + 1.7 * sin(clock * 0.17))
        var air = CGVector(dx: 22 * gust * sin(clock * 0.31 + p.y * 0.003) + 7 * sin(p.y * 0.031 + clock * 1.1), dy: 5 * cos(p.x * 0.027 - clock * 0.8))
        air.dy += min(130, max(-130, travel * 0.22))
        for puff in puffs {
            // The front runs outwards and grows weaker.
            let x = p.x - puff.place.x, y = p.y - puff.place.y, far = max(4, hypot(x, y)), front = puff.reach * min(1, puff.age * 2.6)
            let push = puff.force * exp(-pow((far - front) / (puff.reach * 0.42), 2)) * exp(-puff.age * 2.8)
            air.dx += x / far * push
            air.dy += y / far * push
        }
        return air
    }
}

/// How a painting is built, and so how its net may bend.
enum MeshBody: Equatable {
    /// Stands on its feet: the chest breathes, the head looks round, an ear flicks.
    case beast
    /// Rooted below, free above.
    case bush
    case lily
    /// A bell that closes and lets itself glide, with threads that follow.
    case jelly
    /// Wings that beat like a wave, and a tail behind.
    case ray, bird, whale
    /// Held at one side of the screen.
    case branch(fromRight: Bool)
    /// A veil of light.
    case curtain
    /// Cloth that hangs from its upper edge.
    case flag
    /// Billows that roll slowly over each other.
    case cloud

    var cells: (columns: Int, rows: Int) {
        switch self {
        case .beast: return (6, 7)
        case .bush, .lily: return (5, 5)
        case .jelly: return (6, 9)
        case .ray, .whale: return (9, 5)
        case .bird: return (8, 7)
        case .branch: return (7, 5)
        case .curtain: return (12, 5)
        case .flag: return (4, 7)
        case .cloud: return (6, 4)
        }
    }
    var spring: MeshSpring {
        switch self {
        case .beast: return MeshSpring(pace: 9, calm: 0.34)
        case .bush: return MeshSpring(pace: 7.5, calm: 0.16)
        case .branch: return MeshSpring(pace: 5.2, calm: 0.18)
        case .lily: return MeshSpring(pace: 6, calm: 0.22)
        case .flag: return MeshSpring(pace: 5.5, calm: 0.14)
        case .jelly, .ray, .bird, .whale, .curtain, .cloud: return MeshSpring(pace: 4.2, calm: 0.42)
        }
    }
}

/// One moment of a net, as pure numbers.
struct MeshPose: Equatable {
    var clock: CGFloat = 0, seed: CGFloat = 0
    /// To the side, as a share of the height; flattened below zero and stretched above.
    var bend: CGFloat = 0, squash: CGFloat = 0
    /// 1 while something has its attention.
    var alarm: CGFloat = 0

    private static func rise(_ from: CGFloat, _ to: CGFloat, _ x: CGFloat) -> CGFloat { let t = min(1, max(0, (x - from) / (to - from))); return t * t * (3 - 2 * t) }

    /// How far a jellyfish has closed its bell: shut quickly, opened slowly.
    static func pulse(_ clock: CGFloat, _ seed: CGFloat) -> CGFloat {
        let turn = (clock * 0.42 + seed).truncatingRemainder(dividingBy: 1), t = turn < 0 ? turn + 1 : turn
        return t < 0.28 ? rise(0, 0.28, t) : 1 - rise(0.28, 1, t)
    }

    /// Where a point of the painting goes. Both run from 0 to 1, from the lower left corner.
    func place(_ p: CGPoint, of body: MeshBody) -> CGPoint {
        var x = p.x, y = p.y
        let u = p.x, v = p.y, phase = seed * 6.283
        switch body {
        case .beast:
            let breath = sin(clock * 1.75 + phase), chest = exp(-pow((v - 0.42) / 0.24, 2)), head = Self.rise(0.52, 1, v)
            // It looks one way for a while, then the other.
            let slow = sin(clock * 0.37 + phase) + 0.45 * sin(clock * 0.83 + phase * 2.1), glance = slow / (0.35 + abs(slow))
            let listens = pow(max(0, sin(clock * 0.71 + phase * 1.7)), 24) + alarm
            x += (u - 0.5) * 0.034 * breath * chest + bend * v * v + 0.030 * glance * head + 0.010 * listens * head * head * sin(clock * 34)
            y += 0.012 * breath * v + 0.020 * head * sin(clock * 0.52 + phase * 1.3) + 0.030 * alarm * head
        case .bush:
            x += (bend + 0.026 * sin(clock * 1.3 + phase + v * 1.4)) * pow(v, 1.5) + 0.012 * v * sin(clock * 3.6 + phase * 2 + u * 6)
            y += 0.010 * v * sin(clock * 2.9 + phase + u * 7) - abs(bend) * 0.35 * v * v * abs(u - 0.5)
        case .lily:
            let open = 1 + 0.035 * sin(clock * 1.1 + phase) + 0.10 * alarm
            x = 0.5 + (u - 0.5) * (1 + (open - 1) * v * 1.6) + bend * v
            y += 0.030 * v * sin(clock * 1.5 + phase + u * 3.6)
        case .jelly:
            let shut = Self.pulse(clock, seed), bell = Self.rise(0.44, 0.62, v), rim = bell * min(1, max(0, 1.5 - (v - 0.44) * 2.2)), thread = 1 - Self.rise(0.40, 0.64, v), down = max(0, 0.64 - v)
            x = 0.5 + (u - 0.5) * (1 + 0.07 * bell - 0.27 * shut * rim)
            y += 0.050 * shut * bell
            x += thread * down * (0.34 * sin(clock * 2.3 + phase - down * 8.5 + u * 1.2) - bend * 1.5)
            y -= thread * down * (0.05 + 0.13 * (1 - shut))
        case .ray:
            let beat = clock * 2.1 + phase, wing = v - 0.46, tail = max(0, u - 0.60)
            y = 0.46 + wing * (1 + 0.19 * sin(beat - abs(wing) * 1.8)) + 0.028 * sin(beat - 1.2) * (1 - tail)
            x += -0.055 * abs(wing) * 2 * cos(beat - abs(wing) * 1.8)
            y += tail * (0.34 * sin(beat * 0.92 - tail * 6.5) + bend)
        case .bird:
            let beat = clock * 5.6 + phase, wing = Self.rise(0.46, 1, v), tail = max(0, u - 0.56)
            y += wing * 0.17 * sin(beat - wing * 0.9) * (0.7 + 0.6 * abs(u - 0.4)) + 0.018 * sin(beat - 1.4)
            x += wing * 0.030 * cos(beat - wing * 0.9)
            y += tail * (0.22 * sin(beat * 0.5 - tail * 6) + bend)
        case .whale:
            y += 0.075 * (0.22 + u) * sin(clock * 1.25 + phase - u * 3.6) + bend * u
            x += 0.012 * cos(clock * 1.25 + phase - u * 3.6)
        case .branch(let fromRight):
            let arm = fromRight ? 1 - u : u, lever = pow(arm, 1.6)
            y += (bend + 0.022 * sin(clock * 0.9 + phase)) * lever + 0.011 * arm * sin(clock * 3.3 + phase + u * 6 + v * 4)
            x += 0.010 * arm * sin(clock * 2.6 + phase * 1.6 + v * 6)
        case .curtain:
            // Folds that wander along the veil, stronger at its lower hem.
            let hem = 0.45 + 0.55 * (1 - v)
            x += 0.026 * hem * sin(clock * 0.55 + phase + u * 9 + v * 1.4) + 0.012 * sin(clock * 0.93 + phase * 2 + u * 17)
            y += 0.085 * hem * sin(clock * 0.42 + phase * 1.4 + u * 6.5) + 0.030 * sin(clock * 0.81 + u * 13)
        case .flag:
            // The rod stays; the lower the cloth, the further it swings, in waves that run down.
            let free = max(0, 1 - v / 0.86), wave = clock * 3.1 + phase - free * 4.6
            x += free * (0.10 * sin(wave) + bend * 1.3) + 0.03 * free * sin(clock * 5.3 + u * 5)
            y += 0.050 * free * cos(wave + u * 2.4) + abs(bend) * 0.25 * free
        case .cloud:
            let low = 0.35 + 0.65 * v
            x += 0.020 * low * sin(clock * 0.52 + phase + v * 5 + u * 3) + bend * 0.10 * v
            y += 0.040 * low * sin(clock * 0.44 + phase * 1.3 + u * 7.5) + 0.018 * sin(clock * 0.71 + u * 12 + v * 4)
        }
        x = 0.5 + (x - 0.5) * (1 - squash * 0.55)
        y *= 1 + squash
        return CGPoint(x: x, y: y)
    }
}

/// A painting in its own net, moved by springs. It has no poses to change between, so nothing ever fades out and in.
@MainActor
final class LivingMesh {
    let sprite: SKSpriteNode, body: MeshBody
    private(set) var pose = MeshPose()
    private var lean: MeshSpring, give = MeshSpring(pace: 17, calm: 0.30)
    private let columns: Int, rows: Int, rest: [SIMD2<Float>]
    /// How much of the wind it takes.
    private let sail: CGFloat

    init(_ sprite: SKSpriteNode, as body: MeshBody, seed: CGFloat, sail: CGFloat = 1) {
        self.sprite = sprite
        self.body = body
        self.sail = sail
        lean = body.spring
        (columns, rows) = body.cells
        let c = columns, r = rows
        rest = (0...r).flatMap { row in (0...c).map { SIMD2(Float($0) / Float(c), Float(row) / Float(r)) } }
        pose.seed = seed
        // Everybody begins somewhere else in his own rhythm.
        pose.clock = seed * 40
    }

    /// A push from the side, and a push from above.
    func push(_ side: CGFloat, down: CGFloat = 0) {
        lean.speed += side
        give.speed -= down
    }
    func startle() { pose.alarm = 1 }

    func live(_ step: CGFloat, wind: CGVector) {
        pose.clock += step
        pose.alarm = max(0, pose.alarm - step * 0.9)
        lean.move(step, towards: min(0.16, max(-0.16, wind.dx * 0.0022 * sail)))
        give.move(step, towards: 0)
        pose.bend = min(0.45, max(-0.45, lean.place))
        pose.squash = min(0.25, max(-0.25, give.place))
        let now = pose, body = body
        sprite.net = SKWarpGeometryGrid(columns: columns, rows: rows, sourcePositions: rest, destinationPositions: rest.map { point in
            let p = now.place(CGPoint(x: CGFloat(point.x), y: CGFloat(point.y)), of: body)
            return SIMD2(Float(p.x), Float(p.y))
        })
    }
}

/// One thing in the air over the map, as pure numbers.
struct AtlasMote {
    enum Kind: CaseIterable {
        case petal, leaf, snow, bubble, ember, star, drop, cinder

        var art: String {
            switch self {
            case .petal: return "FXPetal"
            case .leaf: return "MagicLeaf1"
            case .snow: return "MagicFlake1"
            case .bubble: return "FXBubble"
            case .ember, .drop, .cinder: return "FXGlow"
            case .star: return "FXSpark"
            }
        }
        /// Its own speed through still air (up is positive), how closely it follows the wind, and how far a flat thing sails.
        var air: (rises: CGFloat, drag: CGFloat, sails: CGFloat) {
            switch self {
            case .petal: return (-27, 1.9, 26)
            case .leaf: return (-34, 1.6, 34)
            case .snow: return (-24, 2.3, 9)
            case .bubble: return (33, 2.2, 0)
            case .ember: return (42, 1.7, 0)
            case .star: return (5, 1.4, 0)
            case .drop, .cinder: return (0, 0.7, 0)
            }
        }
        var size: ClosedRange<CGFloat> {
            switch self {
            case .petal: return 8...15
            case .leaf: return 10...15
            case .snow: return 5...12
            case .bubble: return 5...17
            case .ember: return 6...15
            case .star: return 9...22
            case .drop: return 3...7
            case .cinder: return 4...10
            }
        }
        var life: ClosedRange<CGFloat> {
            switch self {
            case .drop: return 0.6...1.1
            case .cinder: return 0.9...1.9
            case .star: return 2.4...5
            default: return 6...12
            }
        }
        var glows: Bool { self == .ember || self == .star || self == .drop || self == .cinder }
        var falls: Bool { self == .petal || self == .leaf || self == .snow }
        /// Thrown things obey weight alone, and spring back from the ground.
        var isThrown: Bool { self == .drop || self == .cinder }

        /// What flies in a kingdom, by share.
        static func over(_ realm: AtlasRealm, _ dice: CGFloat) -> Kind {
            switch realm {
            case .emerald: return dice < 0.62 ? .petal : dice < 0.76 ? .leaf : .star
            case .crystal: return dice < 0.82 ? .snow : .star
            case .celestial: return dice < 0.58 ? .star : dice < 0.80 ? .petal : .ember
            case .sapphire: return dice < 0.76 ? .bubble : .star
            case .ember: return dice < 0.86 ? .ember : .star
            }
        }
    }

    /// Something round that nothing may fly through: a level's station.
    struct Stone { let place: CGPoint, reach: CGFloat }

    let kind: Kind
    var place: CGPoint, speed: CGVector
    let size: CGFloat, life: CGFloat
    var turn: CGFloat = 0, spin: CGFloat = 0
    /// The tumble of a flat thing about its own axis.
    var flip: CGFloat = 0, tumble: CGFloat = 0
    var age: CGFloat = 0
    /// Lies on a station for a moment before it slides off.
    var rests: CGFloat = 0
    var ground: CGFloat = -.infinity

    mutating func move(_ step: CGFloat, wind: CGVector, stones: [Stone]) {
        age += step
        if rests > 0 {
            // A strong push lifts it off again.
            rests = hypot(wind.dx, wind.dy) > 70 ? 0 : rests - step
            if rests <= 0 { speed = CGVector(dx: wind.dx * 0.4 + (flip.truncatingRemainder(dividingBy: 2) > 1 ? 16 : -16), dy: 6) }
            return
        }
        let air = kind.air
        flip += tumble * step
        turn += spin * step
        if kind.isThrown {
            speed.dx += (wind.dx * 0.5 - speed.dx) * air.drag * step
            speed.dy -= 330 * step
        } else {
            let wobble = kind == .bubble ? 15 * sin(age * 5.2 + size) : kind == .ember ? 24 * sin(age * 3.1 + size * 2) : 0
            // Edge on it drops, flat it sails.
            let flat = abs(cos(flip)), sink = kind.falls ? air.rises * (1.25 - 0.55 * flat) : air.rises * (kind == .bubble ? 0.6 + size / 22 : 1)
            speed.dx += (wind.dx + wobble + air.sails * sin(flip) - speed.dx) * air.drag * step
            speed.dy += (wind.dy + sink - speed.dy) * air.drag * step
        }
        place.x += speed.dx * step
        place.y += speed.dy * step
        if place.y < ground, speed.dy < 0 {
            place.y = ground
            speed.dy *= -0.38
            speed.dx *= 0.6
        }
        for stone in stones {
            let x = place.x - stone.place.x, y = (place.y - stone.place.y) * 1.35, far = hypot(x, y)
            guard far < stone.reach, far > 0.5 else { continue }
            if kind.falls, y > stone.reach * 0.55, speed.dy < 0 {
                rests = 0.8 + life * 0.12
                speed = CGVector(dx: 0, dy: 0)
            } else {
                // Round the edge, not through it.
                place.x += x / far * (stone.reach - far)
                place.y += y / far * (stone.reach - far) / 1.35
                let into = (speed.dx * x + speed.dy * y) / far
                if into < 0 { speed.dx -= 1.5 * into * x / far; speed.dy -= 1.5 * into * y / far }
            }
            return
        }
    }

    var isOver: Bool { age >= life }
    /// Comes and goes softly; a bubble swells and is gone at once.
    var presence: CGFloat {
        let comes = min(1, age * (kind.isThrown ? 12 : 1.8)), left = life - age
        switch kind {
        case .bubble: return comes * min(1, max(0, left * 9))
        case .ember, .star: return comes * min(1, max(0, left / (life * 0.4))) * (0.72 + 0.28 * sin(age * 7 + size * 3))
        default: return comes * min(1, max(0, left / (life * 0.3)))
        }
    }
    var swell: CGFloat { kind == .bubble ? 1 + 0.06 * sin(age * 6) + max(0, 0.14 - (life - age)) * 4 : 1 }
}

/// Everything that flies over the part of the map on screen. One small stock of pictures is used again and again.
@MainActor
final class AtlasAir {
    /// A place that throws something up now and then: the foot of a fall, a crack in the lava, a coral.
    struct Vent { let place: CGPoint, realm: AtlasRealm, kind: AtlasMote.Kind, count: Int, force: CGFloat, spread: CGFloat }
    static let vents: [Vent] = [
        Vent(place: CGPoint(x: 70, y: 332), realm: .emerald, kind: .drop, count: 3, force: 70, spread: 30), Vent(place: CGPoint(x: 408, y: 190), realm: .emerald, kind: .drop, count: 4, force: 86, spread: 36),
        Vent(place: CGPoint(x: 66, y: 934), realm: .crystal, kind: .drop, count: 3, force: 70, spread: 26),
        Vent(place: CGPoint(x: 108, y: 2_186), realm: .sapphire, kind: .drop, count: 5, force: 90, spread: 64), Vent(place: CGPoint(x: 360, y: 2_122), realm: .sapphire, kind: .drop, count: 5, force: 92, spread: 46),
        Vent(place: CGPoint(x: 178, y: 2_280), realm: .sapphire, kind: .drop, count: 4, force: 74, spread: 26), Vent(place: CGPoint(x: 80, y: 2_270), realm: .sapphire, kind: .bubble, count: 4, force: 30, spread: 34),
        Vent(place: CGPoint(x: 300, y: 2_240), realm: .sapphire, kind: .bubble, count: 3, force: 26, spread: 40),
        Vent(place: CGPoint(x: 78, y: 2_832), realm: .ember, kind: .cinder, count: 5, force: 130, spread: 34), Vent(place: CGPoint(x: 426, y: 2_780), realm: .ember, kind: .cinder, count: 6, force: 150, spread: 26),
        Vent(place: CGPoint(x: 354, y: 3_020), realm: .ember, kind: .cinder, count: 4, force: 120, spread: 28), Vent(place: CGPoint(x: 182, y: 3_036), realm: .ember, kind: .cinder, count: 4, force: 110, spread: 16),
        Vent(place: CGPoint(x: 262, y: 3_236), realm: .ember, kind: .ember, count: 5, force: 60, spread: 16)
    ]

    private struct Flyer { var mote: AtlasMote; let node: SKSpriteNode }
    private var flyers: [Flyer] = []
    private var spare: [SKSpriteNode] = []
    private var due: [CGFloat] = []
    private(set) var wind = AtlasWind()
    private var dice: CastDice
    private var detail = SceneryDetail.full
    private let home = SKNode()
    var count: Int { flyers.count }

    init(seed: UInt64 = .random(in: 1...9_999_999)) { dice = CastDice(seed) }

    static func most(_ detail: SceneryDetail) -> Int { Int(64 * detail.share) }

    func build(on world: SKNode, detail: SceneryDetail) {
        self.detail = detail
        home.removeFromParent()
        flyers.forEach { $0.node.removeFromParent() }
        flyers.removeAll()
        spare.removeAll()
        due = Self.vents.indices.map { CGFloat(AtlasLandmark.pace($0, 61, from: 0.2, to: 2.4)) }
        guard detail > .still else { return }
        home.zPosition = 30
        world.addChild(home)
    }

    func puff(at place: CGPoint, reach: CGFloat, force: CGFloat) { if detail > .still { wind.puff(at: place, reach: reach, force: force) } }

    /// Throws `count` pieces of the kingdom's own matter into the air.
    func toss(_ realm: AtlasRealm, at place: CGPoint, count: Int, force: CGFloat = 120) {
        guard detail > .still else { return }
        for _ in 0..<max(2, Int(CGFloat(count) * detail.share)) {
            let kind: AtlasMote.Kind = realm == .emerald ? (dice.roll(0...1) < 0.7 ? .petal : .leaf) : realm == .crystal ? .snow : realm == .celestial ? .star : realm == .sapphire ? .bubble : .cinder
            let angle = dice.roll(0.25...2.9), fast = dice.roll(0.35...1) * force
            launch(kind, at: CGPoint(x: place.x + dice.roll(-18...18), y: place.y + dice.roll(-10...10)), speed: CGVector(dx: cos(angle) * fast, dy: sin(angle) * fast), life: dice.roll(1.6...3.4), ground: kind == .cinder ? place.y - 46 : -.infinity)
        }
    }

    func live(_ step: CGFloat, over visible: ClosedRange<CGFloat>, travel: CGFloat, stones: [AtlasMote.Stone], realm: (CGFloat) -> AtlasRealm, isAwake: (AtlasRealm) -> Bool) {
        guard detail > .still, step > 0 else { return }
        wind.travel = travel
        wind.move(step)
        let low = visible.lowerBound - 30, high = visible.upperBound + 30
        for index in flyers.indices.reversed() {
            var mote = flyers[index].mote
            mote.move(step, wind: wind.at(mote.place), stones: stones)
            if mote.isOver || mote.place.y < low - 40 || mote.place.y > high + 40 || mote.place.x < -50 || mote.place.x > AtlasWorld.width + 50 {
                retire(index)
            } else {
                flyers[index].mote = mote
                show(flyers[index])
            }
        }
        // At first the air is full at once; later new ones come in from the edges, where the wind carries them.
        let most = Self.most(detail), isFirst = flyers.isEmpty
        var room = isFirst ? most : 3
        while flyers.count < most, room > 0 {
            room -= 1
            let anywhere = isFirst || dice.roll(0...1) < 0.4, y = dice.roll(low...high), here = realm(y)
            // Over a hidden kingdom only stars drift.
            let kind = isAwake(here) ? AtlasMote.Kind.over(here, dice.roll(0...1)) : .star
            let start = anywhere || kind == .star ? y : kind.air.rises < 0 ? high : low
            guard realm(start) == here || anywhere else { continue }
            launch(kind, at: CGPoint(x: dice.roll(-10...(AtlasWorld.width + 10)), y: start), speed: CGVector(dx: 0, dy: kind.air.rises), life: dice.roll(kind.life))
        }
        for (index, vent) in Self.vents.enumerated() where vent.place.y > low && vent.place.y < high && isAwake(vent.realm) {
            due[index] -= step
            guard due[index] <= 0 else { continue }
            due[index] = vent.kind == .drop ? dice.roll(0.10...0.34) : dice.roll(0.5...2.2)
            for _ in 0..<(vent.kind == .drop ? 1 : max(1, Int(CGFloat(vent.count) * detail.share))) {
                let side = dice.roll(-1...1)
                launch(vent.kind, at: CGPoint(x: vent.place.x + side * vent.spread / 2, y: vent.place.y), speed: CGVector(dx: side * vent.force * 0.45, dy: vent.force * dice.roll(0.5...1)), life: dice.roll(vent.kind.life) * (vent.kind.isThrown ? 1 : 0.6), ground: vent.kind.isThrown ? vent.place.y - 3 : -.infinity)
            }
        }
    }

    private func launch(_ kind: AtlasMote.Kind, at place: CGPoint, speed: CGVector, life: CGFloat, ground: CGFloat = -.infinity) {
        guard flyers.count < Self.most(detail) + 60 else { return }
        var mote = AtlasMote(kind: kind, place: place, speed: speed, size: dice.roll(kind.size), life: life)
        mote.ground = ground
        mote.turn = dice.roll(0...6.283)
        mote.flip = dice.roll(0...6.283)
        if kind.falls { mote.spin = dice.roll(-1.4...1.4); mote.tumble = dice.roll(1.2...3.2) } else if kind == .star { mote.spin = dice.roll(-0.6...0.6) }
        let node = spare.popLast() ?? SKSpriteNode(), texture = RealmArt.texture(kind.art), side = mote.size
        node.setScale(1)
        node.zRotation = 0
        node.texture = texture
        node.size = CGSize(width: side, height: side * texture.size().height / max(1, texture.size().width))
        node.blendMode = kind.glows ? .add : .alpha
        node.colorBlendFactor = kind.glows ? 1 : 0
        switch kind {
        case .ember, .cinder: node.color = UIColor(red: 1, green: dice.roll(0.42...0.78), blue: 0.18, alpha: 1)
        case .drop: node.color = UIColor(red: 0.62, green: 0.92, blue: 1, alpha: 1)
        case .star: node.color = UIColor(red: 1, green: dice.roll(0.82...0.96), blue: dice.roll(0.55...0.95), alpha: 1)
        default: break
        }
        home.addChild(node)
        let flyer = Flyer(mote: mote, node: node)
        show(flyer)
        flyers.append(flyer)
    }

    private func show(_ flyer: Flyer) {
        let mote = flyer.mote, node = flyer.node
        node.position = mote.place
        node.alpha = mote.presence
        if mote.kind.isThrown {
            // Quick sparks are drawn out along their way.
            let fast = min(1.8, hypot(mote.speed.dx, mote.speed.dy) / 110)
            node.zRotation = atan2(mote.speed.dy, mote.speed.dx)
            node.xScale = 1 + fast
            node.yScale = 1 - fast * 0.25
        } else {
            node.zRotation = mote.turn
            node.xScale = mote.kind.falls ? (mote.kind == .snow ? 1 : 0.30 + 0.70 * abs(cos(mote.flip))) : mote.swell
            node.yScale = mote.kind.falls ? 1 : mote.swell
        }
    }

    private func retire(_ index: Int) {
        let node = flyers[index].node
        node.removeFromParent()
        spare.append(node)
        flyers.swapAt(index, flyers.count - 1)
        flyers.removeLast()
    }
}
