import SpriteKit
import SwiftUI

// The fox on Home, after the owner's sheet of 28 December. He looks about, blinks, winks, thinks, follows a golden butterfly,
// laughs, cheers and dozes off. The moods are written here as targets; springs carry his body to them, so nothing ever
// starts or stops dead, and everything that flies about him has weight, air and life of its own.
// Places are on his painting, 280 x 256, y down.

/// What he is doing.
enum FoxAct: CaseIterable, Equatable {
    case idle, look, wave, wink, think, laugh, cheer, surprise, love, doze, follow

    var length: CGFloat {
        switch self {
        case .idle: return 2.6
        case .look: return 3.4
        case .wave: return 2.8
        case .wink: return 1.7
        case .think: return 4.0
        case .laugh: return 2.6
        case .cheer: return 3.2
        case .surprise: return 1.3
        case .love: return 2.8
        case .doze: return 8
        case .follow: return 6.4
        }
    }
}

/// His face at one moment.
struct FoxFace: Equatable {
    enum Mouth { case laugh, smile, oh }
    /// Where he looks: -1 to 1, right and down. At zero he looks up to the castle.
    var look = CGVector(dx: 0, dy: 0)
    /// How far each eye is shut, his left picture eye first.
    var left: CGFloat = 0, right: CGFloat = 0
    /// The size of his irises. Small when he is startled.
    var wide: CGFloat = 1
    var mouth = Mouth.smile
    /// Hearts for eyes.
    var hearts: CGFloat = 0
}

/// Things that fly about him.
enum FoxVFX: Equatable { case heart, sparkle, star, paw, puff, confetti, zed, ring, bang, ask, bulb }

/// The play itself: what body and face want at any moment of an act, and what is thrown when.
struct FoxPlay {
    static func smooth(_ a: CGFloat, _ b: CGFloat, _ x: CGFloat) -> CGFloat { FoxMesh.smooth(a, b, x) }
    /// Up between `a` and `b`, down again before `c` and `d`.
    static func hold(_ x: CGFloat, _ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat { smooth(a, b, x) * (1 - smooth(c, d, x)) }

    static func want(_ act: FoxAct, at t: CGFloat, clock: CGFloat, butterfly: CGPoint?) -> (body: FoxPose, face: FoxFace) {
        func wave(_ period: CGFloat, _ shift: CGFloat = 0) -> CGFloat { sin((clock / period + shift) * 2 * .pi) }
        var body = FoxPose(), face = FoxFace()
        body.breath = wave(3.1)
        body.nod = 0.016 * wave(3.1, 0.1)
        body.tail = 0.10 * wave(1.9)
        body.tuft = 0.08 * wave(2.3, 0.2)
        body.arm = 0.04 * wave(3.1, 0.3)
        body.paw = 0.03 * wave(3.1, 0.6)
        body.foot = 0.05 * wave(2.6)
        // At rest he looks at the player.
        face.look = CGVector(dx: -0.42 + 0.10 * wave(5.3), dy: 0.62 + 0.08 * wave(4.1))
        switch act {
        case .idle: break
        case .look:
            let right = hold(t, 1.25, 1.45, 2.15, 2.35), up = smooth(2.2, 2.4, t) * (1 - smooth(3.1, 3.3, t)), left = hold(t, 0.10, 0.28, 1.15, 1.35)
            face.look = CGVector(dx: -0.42 * (1 - max(left, right, up)) - 1.0 * left + 0.95 * right + 0.10 * up, dy: 0.62 * (1 - up) - 0.15 * right)
            body.nod += -0.040 * left + 0.045 * right - 0.030 * up
            body.ear = -0.12 * left - 0.16 * up
            face.mouth = up > 0.4 ? .laugh : .smile
        case .wave:
            let on = hold(t, 0.05, 0.3, 2.3, 2.7)
            body.arm = 0.30 * on * sin(t * 13)
            body.nod += 0.026 * on * sin(t * 6.5)
            body.tail = 0.20 * wave(0.62) * on
            body.laugh = 0.6 * on
            face.mouth = .laugh
        case .wink:
            face.right = hold(t, 0.22, 0.30, 0.92, 1.02)
            face.mouth = face.right > 0.3 ? .laugh : .smile
            body.nod += -0.050 * hold(t, 0.12, 0.34, 0.95, 1.3)
            body.ear = -0.20 * hold(t, 0.12, 0.3, 0.9, 1.2)
        case .think:
            let on = hold(t, 0.1, 0.55, 2.45, 2.65), has = smooth(2.45, 2.6, t)
            body.paw = 0.46 * on + 0.03 * sin(t * 7) * on
            body.nod += 0.045 * on - 0.050 * has * (1 - smooth(3.2, 3.8, t))
            body.tail = 0.05 * wave(2.6) + 0.22 * has * wave(0.5)
            body.ear = -0.24 * has * (1 - smooth(3.0, 3.6, t))
            face.look = on > 0.3 ? CGVector(dx: 0.55 + 0.30 * sin(t * 2.4), dy: -0.05) : CGVector(dx: -0.42, dy: 0.62)
            face.mouth = has > 0.4 ? .laugh : .smile
        case .laugh:
            let on = hold(t, 0.05, 0.25, 2.1, 2.5), giggle = sin(t * 21)
            face.left = on; face.right = on
            face.mouth = .laugh
            body.laugh = on * (0.5 + 0.5 * giggle)
            body.nod += on * (0.034 * sin(t * 5.2) + 0.012 * giggle)
            body.arm = 0.13 * on * sin(t * 10.5); body.paw = -0.12 * on * sin(t * 10.5 + 1)
            body.foot = 0.20 * on * sin(t * 12)
            body.tail = 0.18 * wave(0.7)
        case .cheer:
            let on = hold(t, 0.1, 0.35, 2.7, 3.1), beat = sin(t * 11)
            face.mouth = .laugh
            face.left = hold(t, 0.55, 0.65, 1.7, 1.85); face.right = face.left
            face.look = CGVector(dx: 0.1, dy: 0)
            body.arm = on * (-0.10 + 0.24 * beat); body.paw = on * (0.16 - 0.24 * beat)
            body.nod += on * 0.040 * sin(t * 5.5)
            body.foot = 0.18 * on * beat
            body.tail = 0.24 * on * wave(0.45)
            body.ear = -0.14 * on
            body.laugh = 0.8 * on
        case .surprise:
            let on = hold(t, 0, 0.08, 0.95, 1.25)
            face.mouth = on > 0.35 ? .oh : .smile
            face.wide = 1 - 0.16 * on
            face.look = CGVector(dx: -0.35, dy: 0.45)
            body.ear = -0.30 * on; body.tuft = 0.22 * on
            body.nod += -0.055 * on
            body.arm = 0.16 * on; body.paw = 0.16 * on
        case .love:
            face.hearts = hold(t, 0.12, 0.30, 2.3, 2.6)
            face.mouth = .laugh
            body.nod += 0.040 * sin(t * 4.2)
            body.paw = 0.24 * face.hearts; body.arm = -0.12 * face.hearts
            body.tail = 0.24 * wave(0.55)
            body.laugh = 0.5
        case .doze:
            let on = hold(t, 0.2, 1.4, 7.2, 7.5), breath = sin(t * 1.5)
            face.left = smooth(0.7, 1.3, t) * (1 - smooth(7.3, 7.45, t)); face.right = face.left
            body.breath = 1.2 * breath
            body.nod = 0.062 * on + 0.010 * breath
            body.ear = 0.12 * on; body.tail = 0.03 * breath; body.arm = 0.20 * on; body.paw = 0.14 * on
        case .follow:
            if let butterfly {
                // From between his eyes to the wings.
                let away = CGVector(dx: butterfly.x - 172, dy: butterfly.y - 84), far = max(40, hypot(away.dx, away.dy))
                face.look = CGVector(dx: min(1, max(-1, away.dx / far * 1.15)), dy: min(1, max(-0.4, away.dy / far * 1.25)))
                body.nod += 0.050 * face.look.dx + 0.022 * face.look.dy
                body.ear = -0.12 - 0.05 * wave(0.8)
                body.paw = 0.10 + 0.10 * wave(1.3); body.arm = 0.12 * wave(1.1)
                body.tail = 0.16 * wave(0.9)
            }
            face.mouth = t.truncatingRemainder(dividingBy: 3.2) > 1.5 ? .laugh : .smile
        }
        return (body, face)
    }

    /// What flies, and when. Places are on the painting.
    static func thrown(_ act: FoxAct) -> [(at: CGFloat, what: FoxVFX, count: Int, place: CGPoint)] {
        let eye = CGPoint(x: 206, y: 70), head = CGPoint(x: 150, y: 20), paw = CGPoint(x: 256, y: 108), over = CGPoint(x: 226, y: 22)
        switch act {
        case .idle, .look: return []
        case .wave: return [(0.35, .paw, 1, CGPoint(x: 262, y: 92)), (0.4, .sparkle, 5, paw), (1.2, .sparkle, 5, paw), (1.3, .paw, 1, CGPoint(x: 276, y: 84)), (2.0, .sparkle, 5, paw)]
        case .wink: return [(0.30, .star, 1, eye), (0.32, .sparkle, 8, eye)]
        case .think: return [(0.5, .ask, 1, over), (2.5, .bulb, 1, over), (2.55, .sparkle, 12, over)]
        case .laugh: return [(0.3, .sparkle, 4, head), (1.1, .sparkle, 4, head)]
        case .cheer: return [(0.35, .ring, 1, CGPoint(x: 150, y: 236)), (0.45, .confetti, 18, CGPoint(x: 40, y: 60)), (0.45, .confetti, 18, CGPoint(x: 268, y: 60)), (0.9, .sparkle, 10, head), (1.6, .confetti, 12, head), (1.9, .star, 1, CGPoint(x: 268, y: 70))]
        case .surprise: return [(0.02, .bang, 1, over)]
        case .love: return [(0.2, .heart, 4, head), (0.8, .heart, 4, eye), (1.4, .heart, 4, head), (2.0, .heart, 3, eye)]
        case .doze: return [(1.7, .zed, 1, over), (2.7, .zed, 1, over), (3.7, .zed, 1, over), (4.7, .zed, 1, over), (5.7, .zed, 1, over), (6.6, .zed, 1, over)]
        case .follow: return []
        }
    }
    /// When he leaves the ground.
    static func leaps(_ act: FoxAct) -> [CGFloat] { act == .cheer ? [0.40, 1.65] : act == .surprise ? [0.02] : act == .love ? [1.0] : [] }
}

/// One joint on a spring: it is pulled to where the play wants it, swings a little past, and settles.
struct FoxSpring: Equatable {
    var value: CGFloat = 0, speed: CGFloat = 0
    let pull: CGFloat, brake: CGFloat, most: CGFloat

    mutating func advance(_ step: CGFloat, to want: CGFloat) {
        let goal = min(most, max(-most, want))
        speed += ((goal - value) * pull - speed * brake) * step
        value = min(most, max(-most, value + speed * step))
    }
}

/// His whole state, without a picture, so that it can be tested by itself.
struct FoxActor {
    private(set) var act = FoxAct.idle, into: CGFloat = 0, clock: CGFloat = 0
    private(set) var pose = FoxPose(), face = FoxFace(), hop = FoxHop()
    private(set) var butterfly: CGPoint?
    /// What was thrown since the last step.
    private(set) var news: [(what: FoxVFX, count: Int, place: CGPoint)] = []
    private(set) var landed = false
    private var queue: [FoxAct] = [], deck: [FoxAct] = [], pokes = 0, quiet: CGFloat = 0, nextBlink: CGFloat = 1.6, blinkAge: CGFloat = 9, shut: CGFloat = 0
    private var nod = FoxSpring(pull: 130, brake: 14, most: 0.075), ear = FoxSpring(pull: 260, brake: 13, most: 0.30), tuft = FoxSpring(pull: 120, brake: 6, most: 0.24), arm = FoxSpring(pull: 420, brake: 24, most: 0.32),
                paw = FoxSpring(pull: 300, brake: 22, most: 0.46), foot = FoxSpring(pull: 380, brake: 24, most: 0.20), tail = FoxSpring(pull: 90, brake: 8, most: 0.26), laugh = FoxSpring(pull: 300, brake: 24, most: 1)
    private var lookX = FoxSpring(pull: 420, brake: 34, most: 1), lookY = FoxSpring(pull: 420, brake: 34, most: 1)
    private var dice: CastDice

    init(seed: UInt64) { dice = CastDice(seed) }

    /// A finger: every time he answers another way.
    mutating func poke() {
        let answers: [[FoxAct]] = act == .doze ? [[.surprise, .laugh]] : [[.surprise, .laugh], [.love], [.cheer], [.wink, .wave]]
        queue = Array(answers[pokes % answers.count].dropFirst())
        begin(answers[pokes % answers.count][0])
        pokes += 1
        quiet = 0
    }

    mutating func begin(_ next: FoxAct) {
        act = next
        into = 0
        if next != .follow { butterfly = nil }
    }

    private mutating func next() {
        if !queue.isEmpty { return begin(queue.removeFirst()) }
        guard act == .idle else { return begin(.idle) }
        if quiet > 55 { quiet = 0; queue = [.surprise]; return begin(.doze) }
        if deck.isEmpty {
            deck = [.look, .wave, .follow, .wink, .think, .laugh, .follow, .cheer]
            for index in deck.indices.dropFirst().reversed() { deck.swapAt(index, min(index, Int(dice.roll(0...CGFloat(index) + 0.99)))) }
        }
        begin(deck.removeLast())
    }

    mutating func advance(_ step: CGFloat) {
        news = []
        landed = false
        guard step > 0 else { return }
        clock += step
        quiet += step
        let before = into
        into += step
        for cue in FoxPlay.thrown(act) where cue.at > before && cue.at <= into { news.append((cue.what, cue.count, cue.place)) }
        for moment in FoxPlay.leaps(act) where moment > before && moment <= into { hop.start() }
        if act == .follow { fly() }
        let play = FoxPlay.want(act, at: into, clock: clock, butterfly: butterfly)
        // Lids: his own blinks come on top of what the mood wants.
        if clock > nextBlink { blinkAge = 0; nextBlink = clock + (dice.roll(0...1) < 0.2 ? 0.34 : dice.roll(2.0...4.4)) }
        blinkAge += step
        let blink: CGFloat = blinkAge < 0.17 ? sin(blinkAge / 0.17 * .pi) : 0
        face = play.face
        lookX.advance(step, to: play.face.look.dx)
        lookY.advance(step, to: play.face.look.dy)
        face.look = CGVector(dx: lookX.value, dy: lookY.value)
        face.left = max(face.left, blink)
        face.right = max(face.right, blink)
        nod.advance(step, to: play.body.nod)
        ear.advance(step, to: play.body.ear)
        tuft.advance(step, to: play.body.tuft - nod.speed * 0.10)
        arm.advance(step, to: play.body.arm)
        paw.advance(step, to: play.body.paw)
        foot.advance(step, to: play.body.foot)
        // The tail feels every leap.
        tail.advance(step, to: play.body.tail - hop.stretch * 0.9)
        laugh.advance(step, to: play.body.laugh)
        let was = hop.height
        hop.advance(step)
        landed = was > 0 && hop.height == 0
        pose = FoxPose()
        pose.breath = play.body.breath
        pose.nod = nod.value; pose.ear = ear.value; pose.tuft = tuft.value; pose.arm = arm.value; pose.paw = paw.value; pose.foot = foot.value; pose.tail = tail.value; pose.laugh = max(0, laugh.value)
        // The lids draw the skin with them a little when both close.
        pose.blink = min(face.left, face.right) * 0.55 * (1 - FoxPlay.smooth(0.55, 0.9, min(face.left, face.right)))
        if into >= act.length { next() }
    }

    /// In from the castle's side, twice round his head, once to his nose, and away.
    private mutating func fly() {
        let t = into / FoxAct.follow.length, turn = t * 4.4 * .pi - 0.6
        let home = CGPoint(x: 168, y: 58), wide: CGFloat = 104 - 26 * sin(t * .pi), high: CGFloat = 50
        var place = CGPoint(x: home.x + cos(turn) * wide, y: home.y + sin(turn) * high + 7 * sin(clock * 9))
        let near = FoxPlay.hold(t, 0.62, 0.70, 0.80, 0.88), away = FoxPlay.smooth(0.88, 1, t), come = 1 - FoxPlay.smooth(0, 0.12, t)
        place.x += (212 - place.x) * near + 130 * away + 120 * come
        place.y += (52 - place.y) * near - 70 * away - 60 * come
        butterfly = place
    }
}

/// Bits in the air about him. Hearts rise, confetti flutters down, dust spreads and stands still, Z's drift.
struct FoxAir {
    struct Bit { var kind = FoxVFX.sparkle, place = CGPoint.zero, speed = CGVector(dx: 0, dy: 0), age: CGFloat = 9, life: CGFloat = 0, size: CGFloat = 0, turn: CGFloat = 0, spin: CGFloat = 0, sway: CGFloat = 0, tint = 0; var isAlive: Bool { age < life } }
    private(set) var bits: [Bit]
    private var next = 0
    var alive: Int { bits.reduce(0) { $0 + ($1.isAlive ? 1 : 0) } }
    init(room: Int) { bits = Array(repeating: Bit(), count: room) }

    private mutating func add(_ bit: Bit) { bits[next] = bit; next = (next + 1) % bits.count }

    mutating func toss(_ what: FoxVFX, count: Int, at place: CGPoint, dice: inout CastDice) {
        for index in 0..<count {
            var bit = Bit()
            bit.kind = what
            bit.age = 0
            bit.tint = index
            bit.sway = dice.roll(0...6.28)
            let angle: CGFloat = dice.roll(0...6.28), pace: CGFloat = dice.roll(0.4...1)
            bit.place = place
            switch what {
            case .heart: bit.place.x += dice.roll(-26...26); bit.speed = CGVector(dx: dice.roll(-16...16), dy: dice.roll(-34 ... -12)); bit.size = dice.roll(13...27); bit.life = dice.roll(1.5...2.4)
            case .sparkle: bit.speed = CGVector(dx: cos(angle) * 78 * pace, dy: sin(angle) * 78 * pace - 16); bit.size = dice.roll(8...20); bit.life = dice.roll(0.5...1.1); bit.spin = dice.roll(-3...3)
            case .confetti: bit.speed = CGVector(dx: (place.x < 140 ? 1 : -1) * dice.roll(10...210), dy: dice.roll(-300 ... -90)); bit.size = dice.roll(8...14); bit.life = dice.roll(1.8...2.8); bit.spin = dice.roll(-9...9)
            case .puff: bit.speed = CGVector(dx: (index.isMultiple(of: 2) ? 1 : -1) * dice.roll(50...190), dy: dice.roll(-40 ... -4)); bit.size = dice.roll(30...54); bit.life = dice.roll(0.6...1.0)
            case .zed: bit.speed = CGVector(dx: 13, dy: -22); bit.size = 20; bit.life = 2.4
            case .paw: bit.speed = CGVector(dx: 5, dy: -20); bit.size = 26; bit.life = 1.1
            case .star: bit.size = 62; bit.life = 0.6; bit.spin = 1.6
            case .ring: bit.size = 200; bit.life = 0.8
            case .bang: bit.size = 44; bit.life = 1.05
            case .ask: bit.size = 48; bit.life = 1.95
            case .bulb: bit.size = 50; bit.life = 1.4
            }
            add(bit)
        }
    }

    mutating func advance(_ step: CGFloat) {
        for index in bits.indices where bits[index].isAlive {
            var bit = bits[index]
            bit.age += step
            var weight: CGFloat = 0, drag: CGFloat = 0
            switch bit.kind {
            case .heart: weight = -30; drag = 1.1; bit.speed.dx += 60 * sin(bit.sway + bit.age * 4.4) * step; bit.turn = 0.22 * sin(bit.sway + bit.age * 4.4)
            case .sparkle: weight = 46; drag = 2.2
            case .confetti: weight = 260; drag = 1.9 + 1.5 * abs(sin(bit.sway + bit.age * 7)); bit.speed.dx += 90 * sin(bit.sway + bit.age * 5) * step
            case .puff: weight = -8; drag = 4.5
            case .zed: bit.speed.dx = 13 + 14 * sin(bit.age * 3); bit.turn = 0.2 * sin(bit.age * 3)
            default: break
            }
            let keep = max(0, 1 - drag * step)
            bit.speed.dx *= keep
            bit.speed.dy = bit.speed.dy * keep + weight * step
            bit.place.x += bit.speed.dx * step
            bit.place.y += bit.speed.dy * step
            bit.turn += bit.spin * step
            bits[index] = bit
        }
    }

    /// Size and light over a bit's life. Signs spring open; the rest swells or shrinks.
    static func look(_ bit: Bit) -> (scale: CGFloat, alpha: CGFloat) {
        let share = bit.age / max(0.01, bit.life), out = 1 - FoxPlay.smooth(0.72, 1, share), pop = 1 - exp(-9 * bit.age) * cos(15 * bit.age)
        switch bit.kind {
        case .bang, .ask, .bulb, .paw: return (pop, out)
        case .heart: return (min(1.1, pop), out)
        case .star: return (sin(share * .pi) * 1.1, 1 - share * 0.6)
        case .ring: return (0.35 + 0.85 * (1 - (1 - share) * (1 - share)), 1 - share)
        case .puff: return (0.5 + 1.1 * (1 - (1 - share) * (1 - share)), 0.85 * (1 - share))
        case .zed: return (0.5 + 0.75 * share, FoxPlay.smooth(0, 0.15, share) * out)
        case .sparkle: return (sin(min(1, share * 1.3 + 0.12) * .pi), 1)
        case .confetti: return (1, out)
        }
    }
}

// MARK: The picture

@MainActor
final class HomeFoxScene: SKScene {
    /// Room about the painting for what flies.
    static let margin: CGFloat = 78
    static let painting = CGSize(width: 280, height: 256)

    /// A piece of the painting on its own net, bent by the same rule as the whole, so that seams cannot open.
    @MainActor private final class Piece {
        let node: SKSpriteNode, box: CGRect, columns: Int, rows: Int, rest: [CGPoint], source: [SIMD2<Float>]
        init(_ art: String, _ box: CGRect, columns: Int, rows: Int) {
            node = SKSpriteNode(texture: SKTexture(imageNamed: art))
            node.anchorPoint = CGPoint(x: 0, y: 0)
            self.box = box
            self.columns = columns
            self.rows = rows
            rest = (0...rows).flatMap { row in (0...columns).map { CGPoint(x: box.minX + box.width * CGFloat($0) / CGFloat(columns), y: box.maxY - box.height * CGFloat(row) / CGFloat(rows)) } }
            source = (0...rows).flatMap { row in (0...columns).map { SIMD2(Float($0) / Float(columns), Float(row) / Float(rows)) } }
        }
        func bend(_ unit: CGFloat, _ rule: (CGPoint) -> CGPoint) {
            node.size = CGSize(width: box.width * unit, height: box.height * unit)
            node.position = CGPoint(x: (box.minX - HomeFoxScene.painting.width / 2) * unit, y: (HomeFoxScene.painting.height - box.maxY) * unit)
            node.warpGeometry = SKWarpGeometryGrid(columns: columns, rows: rows, sourcePositions: source, destinationPositions: rest.map { let p = rule($0); return SIMD2(Float((p.x - box.minX) / box.width), Float((box.maxY - p.y) / box.height)) })
        }
    }

    private static func box(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat) -> CGRect { CGRect(x: x0 / 4, y: y0 / 4, width: (x1 - x0) / 4, height: (y1 - y0) / 4) }
    /// Where the parts lie on the painting, in its own points; `home_fox.py` prints them.
    static let places: [String: CGRect] = ["FoxIrisL": box(544, 319, 648, 412), "FoxIrisR": box(770, 250, 840, 325), "FoxRimL": box(488, 300, 677, 457), "FoxLidL": box(436, 276, 688, 467),
                                           "FoxRimR": box(752, 230, 875, 356), "FoxLidR": box(746, 211, 882, 361), "FoxSmile": box(670, 339, 839, 496), "FoxOh": box(670, 339, 839, 496)]
    static let rig = FoxRig(art: "FoxOpen", size: painting, mood: .welcoming, neck: FoxRig.home.neck, base: FoxRig.home.base, parts: FoxRig.home.parts,
                            eyes: [.init(middle: CGPoint(x: 145.6, y: 95), reach: CGSize(width: 19, height: 14)), .init(middle: CGPoint(x: 203, y: 73.5), reach: CGSize(width: 10.5, height: 11))], name: FoxRig.home.name)

    private(set) var actor = FoxActor(seed: .random(in: 1...9_999_999))
    private(set) var air = FoxAir(room: 84)
    private var dice = CastDice(4_711)
    private let figure = SKNode(), sky = SKNode(), shade = SKSpriteNode(texture: RealmArt.texture("FXGlow"))
    private var body: Piece?, pieces: [String: Piece] = [:]
    private var hearts: [SKSpriteNode] = [], bitNodes: [SKSpriteNode] = [], shown: [FoxVFX?] = []
    private let insect = SKNode()
    private var wings: [SKSpriteNode] = []
    private var unit: CGFloat = 1, last: TimeInterval?, dustDue: CGFloat = 0
    private static let paper: [UIColor] = [UIColor(red: 1, green: 0.80, blue: 0.24, alpha: 1), UIColor(red: 1, green: 0.36, blue: 0.68, alpha: 1), UIColor(red: 0.36, green: 0.82, blue: 1, alpha: 1), UIColor(red: 0.52, green: 0.92, blue: 0.40, alpha: 1), UIColor(red: 0.74, green: 0.46, blue: 1, alpha: 1)]

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        view.allowsTransparency = true
        view.stayDecoration()
    }

    func seed(_ number: UInt64) { actor = FoxActor(seed: number) }

    func show(unit next: CGFloat) {
        unit = next
        scaleMode = .resizeFill
        backgroundColor = .clear
        size = CGSize(width: (Self.painting.width + Self.margin * 2) * unit, height: (Self.painting.height + Self.margin * 2) * unit)
        if body == nil { build() }
        draw()
    }

    private func build() {
        shade.color = UIColor(red: 0.12, green: 0.02, blue: 0.22, alpha: 1)
        shade.colorBlendFactor = 1
        shade.zPosition = -1
        addChild(shade)
        addChild(figure)
        addChild(sky)
        sky.zPosition = 5
        let whole = Piece("FoxOpen", CGRect(origin: .zero, size: Self.painting), columns: FoxMesh.columns, rows: FoxMesh.rows)
        figure.addChild(whole.node)
        body = whole
        for (level, name) in ["FoxIrisL", "FoxIrisR", "FoxRimL", "FoxRimR", "FoxLidL", "FoxLidR", "FoxSmile", "FoxOh"].enumerated() {
            guard let place = Self.places[name] else { continue }
            let piece = Piece(name, place, columns: 7, rows: 6)
            piece.node.zPosition = 0.1 * CGFloat(level + 1)
            figure.addChild(piece.node)
            pieces[name] = piece
        }
        for _ in 0..<2 {
            let heart = SKSpriteNode(texture: SKTexture(imageNamed: "FoxHeart"))
            heart.zPosition = 1.2
            heart.isHidden = true
            figure.addChild(heart)
            hearts.append(heart)
        }
        for _ in air.bits {
            let node = SKSpriteNode(texture: SKTexture(imageNamed: "FoxSparkle"))
            node.isHidden = true
            sky.addChild(node)
            bitNodes.append(node)
            shown.append(nil)
        }
        for side in [CGFloat(1), -1] {
            let wing = SKSpriteNode(texture: SKTexture(imageNamed: "FoxWing"))
            wing.anchorPoint = CGPoint(x: 0, y: 0.5)
            wing.xScale = side
            insect.addChild(wing)
            wings.append(wing)
        }
        let glow = SKSpriteNode(texture: RealmArt.texture("FXGlow"))
        glow.color = UIColor(red: 1, green: 0.76, blue: 0.26, alpha: 1)
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.alpha = 0.55
        glow.name = "glow"
        insect.addChild(glow)
        insect.zPosition = 6
        insect.isHidden = true
        addChild(insect)
    }

    func poke() { actor.poke() }
    func perform(_ act: FoxAct) { actor.begin(act) }

    override func update(_ currentTime: TimeInterval) {
        defer { last = currentTime }
        guard let last, body != nil else { return }
        advance(CGFloat(min(0.05, max(0, currentTime - last))))
    }

    func advance(_ step: CGFloat) {
        actor.advance(step)
        for item in actor.news { air.toss(item.what, count: item.count, at: item.place, dice: &dice) }
        if actor.landed { air.toss(.puff, count: 10, at: CGPoint(x: 152, y: 228), dice: &dice) }
        if let place = actor.butterfly {
            dustDue += step * 16
            while dustDue >= 1 { dustDue -= 1; air.toss(.sparkle, count: 1, at: place, dice: &dice) }
        }
        air.advance(step)
        draw()
    }

    /// From the painting to the stage.
    private func spot(_ p: CGPoint) -> CGPoint { CGPoint(x: (p.x + Self.margin) * unit, y: (Self.painting.height - p.y + Self.margin) * unit) }

    private func draw() {
        let pose = actor.pose, face = actor.face, hop = actor.hop, rig = Self.rig
        figure.position = CGPoint(x: size.width / 2, y: (Self.margin + hop.height) * unit)
        figure.xScale = 1 - hop.stretch * 0.7
        figure.yScale = 1 + hop.stretch
        shade.size = CGSize(width: (190 - hop.height * 1.3) * unit, height: (30 - hop.height * 0.2) * unit)
        shade.position = spot(CGPoint(x: 158, y: 238))
        shade.alpha = hop.height > 0 ? 0.55 : 0.32
        body?.bend(unit) { FoxMesh.bend($0, rig, pose) }
        for (name, piece) in pieces {
            switch name {
            case "FoxIrisL", "FoxIrisR":
                let reach: CGFloat = name == "FoxIrisL" ? 1 : 0.66, middle = CGPoint(x: piece.box.midX, y: piece.box.midY)
                let dx: CGFloat = face.look.dx * (face.look.dx < 0 ? 6.2 : 2.6) * reach, dy: CGFloat = face.look.dy * (face.look.dy < 0 ? 0.6 : 3.4) * (name == "FoxIrisL" ? 1 : 0.8)
                piece.bend(unit) { FoxMesh.bend(CGPoint(x: middle.x + ($0.x - middle.x) * face.wide + dx, y: middle.y + ($0.y - middle.y) * face.wide + dy), rig, pose) }
            case "FoxLidL", "FoxLidR":
                piece.node.alpha = FoxPlay.smooth(0.50, 0.60, name == "FoxLidL" ? face.left : face.right)
                piece.node.isHidden = piece.node.alpha < 0.01
                if !piece.node.isHidden { piece.bend(unit) { FoxMesh.bend($0, rig, pose) } }
            case "FoxSmile", "FoxOh":
                let isOn = (name == "FoxSmile" && face.mouth == .smile) || (name == "FoxOh" && face.mouth == .oh)
                // Mouths change in a few frames, never in one.
                piece.node.alpha += ((isOn ? 1 : 0) - piece.node.alpha) * 0.45
                piece.node.isHidden = piece.node.alpha < 0.02
                if !piece.node.isHidden { piece.bend(unit) { FoxMesh.bend($0, rig, pose) } }
            default:
                piece.bend(unit) { FoxMesh.bend($0, rig, pose) }
            }
        }
        for (index, heart) in hearts.enumerated() {
            heart.isHidden = face.hearts < 0.02
            guard !heart.isHidden else { continue }
            let at = FoxMesh.bend(index == 0 ? CGPoint(x: 145, y: 93) : CGPoint(x: 203, y: 72), rig, pose), beat: CGFloat = 1 + 0.12 * sin(actor.clock * 13), side: CGFloat = (index == 0 ? 43 : 29) * face.hearts * beat * unit
            heart.size = CGSize(width: side, height: side * 0.92)
            heart.position = CGPoint(x: (at.x - Self.painting.width / 2) * unit, y: (Self.painting.height - at.y) * unit)
            heart.zRotation = 0.16
        }
        insect.isHidden = actor.butterfly == nil
        if let place = actor.butterfly {
            insect.position = spot(place)
            insect.zRotation = 0.25 * sin(actor.clock * 2.3)
            let flap: CGFloat = 0.25 + 0.75 * abs(cos(actor.clock * 15))
            for (index, wing) in wings.enumerated() {
                wing.size = CGSize(width: 26 * unit, height: 45 * unit)
                wing.xScale = (index == 0 ? 1 : -1) * flap
            }
            (insect.childNode(withName: "glow") as? SKSpriteNode)?.size = CGSize(width: 92 * unit, height: 92 * unit)
        }
        for (index, bit) in air.bits.enumerated() { show(bit, at: index) }
    }

    private func show(_ bit: FoxAir.Bit, at index: Int) {
        let node = bitNodes[index]
        node.isHidden = !bit.isAlive
        guard bit.isAlive else { shown[index] = nil; return }
        if shown[index] != bit.kind {
            shown[index] = bit.kind
            node.texture = SKTexture(imageNamed: Self.art(bit.kind))
            node.colorBlendFactor = bit.kind == .confetti ? 1 : 0
            node.blendMode = [.sparkle, .star, .ring].contains(bit.kind) ? .add : .alpha
        }
        if bit.kind == .confetti { node.color = Self.paper[bit.tint % Self.paper.count] }
        let look = FoxAir.look(bit), shape = node.texture?.size() ?? CGSize(width: 1, height: 1), long = max(shape.width, shape.height, 1), side: CGFloat = bit.size * look.scale * unit
        node.size = CGSize(width: max(0.1, side * shape.width / long), height: max(0.1, side * shape.height / long * (bit.kind == .confetti ? 0.25 + 0.75 * abs(cos(bit.sway + bit.age * 9)) : 1)))
        node.position = spot(bit.place)
        node.zRotation = bit.turn
        node.alpha = max(0, look.alpha)
    }

    private static func art(_ kind: FoxVFX) -> String {
        switch kind {
        case .heart: return "FoxHeart"
        case .sparkle: return "FoxSparkle"
        case .star: return "FoxStar"
        case .paw: return "FoxPaw"
        case .puff: return "FoxPuff"
        case .confetti: return "FXPetal"
        case .zed: return "FoxZed"
        case .ring: return "FoxRing"
        case .bang: return "FoxBang"
        case .ask: return "FoxAsk"
        case .bulb: return "FoxBulb"
        }
    }
}

/// The fox at his place on Home. With calm motion he sits still, with open eyes.
struct HomeFox: View {
    let unit: CGFloat
    let isCalm: Bool
    /// Every change is a finger on him.
    var greets = 0
    @AppStorage(PowerSaving.key) private var saving = false
    @State private var scene = HomeFoxScene(size: CGSize(width: 200, height: 200))

    var body: some View {
        let size = HomeFoxScene.painting, edge = HomeFoxScene.margin * 2 * unit
        Group {
            if isCalm {
                ZStack(alignment: .topLeading) {
                    Image("FoxOpen").resizable().frame(width: size.width * unit, height: size.height * unit)
                    ForEach(["FoxIrisL", "FoxIrisR", "FoxRimL", "FoxRimR"], id: \.self) { name in
                        let box = HomeFoxScene.places[name] ?? .zero
                        Image(name).resizable().frame(width: box.width * unit, height: box.height * unit).offset(x: box.minX * unit, y: box.minY * unit)
                    }
                }
                .frame(width: size.width * unit, height: size.height * unit)
            } else {
                SpriteView(scene: scene, preferredFramesPerSecond: PowerSaving.boardFrameRate(saving), options: [.allowsTransparency, .ignoresSiblingOrder])
                    .frame(width: size.width * unit + edge, height: size.height * unit + edge)
                    .onAppear { scene.show(unit: unit) }
                    .onChange(of: unit) { _, next in scene.show(unit: next) }
                    .onChange(of: greets) { _, _ in scene.poke() }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
