import SpriteKit
import SwiftUI

/// The air round a character, in layers: light, ribbons, shockwaves, and things with weight that fly, spin and fall.
/// It never touches the character's own pictures, so the two can be drawn, filmed or left out separately.
@MainActor
final class CastMagic {
    let behind = SKNode(), before = SKNode()
    private let member: CastMember
    var height: CGFloat
    /// Most things in the air at once.
    var plenty = 26
    /// A small figure gets the bits only.
    private var isRich: Bool { height > 100 && room > 0.5 }
    /// How much room there is to jump and to throw light about, 0 to 1.
    var room: CGFloat = 1
    private(set) var dice: CastDice

    init(_ member: CastMember, height: CGFloat, seed: UInt64) {
        self.member = member
        self.height = height
        dice = CastDice(seed)
    }

    private func tint(_ first: Bool) -> UIColor {
        let light = first ? member.lights.0 : member.lights.1
        return UIColor(red: light.red, green: light.green, blue: light.blue, alpha: 1)
    }
    private func seen(_ place: CGPoint) -> CGPoint { CGPoint(x: place.x * height, y: place.y * height) }

    // MARK: Lights that come and go

    /// One flash, ring or puff: it grows quickly, slows down and dies away.
    private struct Glint { let node: SKSpriteNode, life: CGFloat, from: CGFloat, to: CGFloat, bright: CGFloat, spin: CGFloat, flat: CGFloat, drift: CGVector, holds: Bool; var age: CGFloat, place: CGPoint }
    private var glints: [Glint] = []

    private func glint(_ art: String, at place: CGPoint, from: CGFloat, to: CGFloat, life: CGFloat, bright: CGFloat = 1, first: Bool = true, white: Bool = false, spin: CGFloat = 0, flat: CGFloat = 1, wait: CGFloat = 0, back: Bool = false, adds: Bool = true, drift: CGVector = CGVector(dx: 0, dy: 0), holds: Bool = false) {
        let node = SKSpriteNode(texture: RealmArt.texture(art))
        node.size = CGSize(width: height, height: height)
        node.color = white ? .white : tint(first)
        node.colorBlendFactor = white ? 0 : 1
        node.blendMode = adds ? .add : .alpha
        node.alpha = 0
        node.zRotation = flat < 1 ? 0 : dice.roll(0...6.28)
        (back ? behind : before).addChild(node)
        glints.append(Glint(node: node, life: life, from: from, to: to, bright: bright, spin: spin, flat: flat, drift: drift, holds: holds, age: -wait, place: place))
    }
    private func shine(_ step: CGFloat) {
        for index in glints.indices.reversed() {
            glints[index].age += step
            let it = glints[index]
            guard it.age >= 0 else { continue }
            guard it.age < it.life else { it.node.removeFromParent(); glints.remove(at: index); continue }
            // Fast at first, then slower and slower, as a wave in the air.
            let u = it.age / it.life, grown = 1 - pow(1 - u, 3.2), size = it.from + (it.to - it.from) * grown
            it.node.xScale = size
            it.node.yScale = size * it.flat
            it.node.alpha = it.bright * min(1, u * 12) * pow(1 - u, it.holds ? 0.8 : 1.6)
            it.node.zRotation += it.spin * step * (1 - u)
            it.node.position = seen(CGPoint(x: it.place.x + it.drift.dx * grown, y: it.place.y + it.drift.dy * grown))
        }
    }

    // MARK: Ribbons

    /// A band of light that follows a point, thins out and dies away behind it. Where the point runs round the back of the
    /// character, the band does too.
    @MainActor private final class Ribbon {
        struct Spot { let place: CGPoint, depth: CGFloat; var age: CGFloat }
        var spots: [Spot] = []
        let front = SKSpriteNode(), rear = SKSpriteNode(), wide: CGFloat
        var life: CGFloat
        /// Where its head is after so many seconds, or nil when it has run out.
        let head: (CGFloat) -> (CGPoint, CGFloat)?
        var age: CGFloat = 0, isDone = false
        init(wide: CGFloat, life: CGFloat, head: @escaping (CGFloat) -> (CGPoint, CGFloat)?) { self.wide = wide; self.life = life; self.head = head }
    }
    private var ribbons: [Ribbon] = []
    private static let links = 30
    private static let flatNet: [SIMD2<Float>] = (0...1).flatMap { row in (0...links).map { SIMD2(Float($0) / Float(links), Float(row)) } }

    private func ribbon(first: Bool, wide: CGFloat, life: CGFloat, head: @escaping (CGFloat) -> (CGPoint, CGFloat)?) {
        guard isRich, ribbons.count < 7 else { return }
        let band = Ribbon(wide: wide, life: life, head: head)
        for (node, home) in [(band.front, before), (band.rear, behind)] {
            node.texture = RealmArt.texture("MagicRibbon")
            node.anchorPoint = .zero
            node.size = CGSize(width: height, height: height)
            node.color = tint(first)
            node.colorBlendFactor = 0.86
            node.blendMode = .alpha
            node.zPosition = home === before ? 0.02 : 0
            node.isHidden = true
            home.addChild(node)
        }
        ribbons.append(band)
    }

    private func flow(_ step: CGFloat) {
        for index in ribbons.indices.reversed() {
            let band = ribbons[index]
            // Several points a frame keep a quick curve round.
            for part in 1...3 {
                band.age += step / 3
                for spot in band.spots.indices { band.spots[spot].age += step / 3 }
                if !band.isDone, part > 0 {
                    if let (place, depth) = band.head(band.age) { band.spots.append(.init(place: place, depth: depth, age: 0)) } else { band.isDone = true }
                }
            }
            band.spots.removeAll { $0.age > band.life }
            guard band.spots.count > 2 else {
                band.front.isHidden = true
                band.rear.isHidden = true
                if band.isDone { band.front.removeFromParent(); band.rear.removeFromParent(); ribbons.remove(at: index) }
                continue
            }
            lay(band)
        }
    }

    private func lay(_ band: Ribbon) {
        let links = Self.links, spots = band.spots, last = CGFloat(spots.count - 1)
        // Along the band from its tail to its head, evenly.
        let line = (0...links).map { link -> (CGPoint, CGFloat, CGFloat) in
            let at = last * CGFloat(link) / CGFloat(links), low = min(spots.count - 2, Int(at)), rest = at - CGFloat(low), a = spots[low], b = spots[low + 1]
            return (CGPoint(x: a.place.x + (b.place.x - a.place.x) * rest, y: a.place.y + (b.place.y - a.place.y) * rest), a.depth + (b.depth - a.depth) * rest, a.age + (b.age - a.age) * rest)
        }
        var front: [[SIMD2<Float>]] = [[], []], rear: [[SIMD2<Float>]] = [[], []]
        for link in 0...links {
            let (place, depth, age) = line[link], a = line[max(0, link - 2)].0, b = line[min(links, link + 2)].0, far = max(1e-4, hypot(b.x - a.x, b.y - a.y))
            let along = CGFloat(link) / CGFloat(links), fresh = max(0, 1 - age / band.life)
            // Thin at the tail, full near the head, and a round end.
            let half = band.wide * pow(fresh, 0.7) * min(1, along * 3) * min(1, (1 - along) * 9 + 0.25) * 0.5, nx = -(b.y - a.y) / far * half, ny = (b.x - a.x) / far * half
            let isFront = CastSkeleton.smooth(-0.12, 0.12, depth)
            for (row, side) in [(0, CGFloat(-1)), (1, CGFloat(1))] {
                front[row].append(SIMD2(Float(place.x + nx * side * isFront), Float(place.y + ny * side * isFront)))
                rear[row].append(SIMD2(Float(place.x + nx * side * (1 - isFront)), Float(place.y + ny * side * (1 - isFront))))
            }
        }
        for (node, rows) in [(band.front, front), (band.rear, rear)] {
            node.size = CGSize(width: height, height: height)
            node.isHidden = false
            node.warpGeometry = SKWarpGeometryGrid(columns: links, rows: 1, sourcePositions: Self.flatNet, destinationPositions: rows[0] + rows[1])
        }
    }

    // MARK: Things in the air

    private var bits: [(CastBit, SKSpriteNode)] = []
    private var spare: [SKSpriteNode] = []
    private var debt: CGFloat = 0

    private func add(_ bit: CastBit, size share: CGFloat, near: Bool? = nil) {
        guard bits.count < plenty * 3 else { return }
        let node = spare.popLast() ?? SKSpriteNode(), art = bit.stuff.art, texture = RealmArt.texture(art[Int(dice.next() % UInt64(art.count))]), size = texture.size(), side = share * height / max(size.width, size.height, 1)
        node.removeFromParent()
        // Half of it passes behind the figure, so the face stays clear.
        (near ?? (dice.roll(0...1) < 0.4) ? before : behind).addChild(node)
        node.isHidden = false
        node.setScale(1)
        node.texture = texture
        node.size = CGSize(width: size.width * side, height: size.height * side)
        node.blendMode = bit.stuff.air.glows ? .add : .alpha
        node.colorBlendFactor = bit.stuff == .ember ? 1 : bit.stuff == .spark ? 0.60 : 0
        if bit.stuff == .spark { node.color = tint(dice.roll(0...1) < 0.6) }
        node.zPosition = 0.05
        node.alpha = 0
        bits.append((bit, node))
    }
    private func bit(_ stuff: CastStuff, at place: CGPoint, speed: CGVector, life: ClosedRange<CGFloat>) -> CastBit {
        CastBit(place: place, speed: speed, turn: dice.roll(0...6.28), spin: dice.roll(-4...4), flip: dice.roll(0...6.28), tumble: dice.roll(1.5...6), stuff: stuff, life: dice.roll(life))
    }
    private func stuff() -> CastStuff { member.stuff[Int(dice.next() % UInt64(member.stuff.count))] }

    private func fly(_ step: CGFloat, clock: CGFloat, stir: CastBit.Stir?) {
        for index in bits.indices.reversed() {
            bits[index].0.move(step, time: clock, stir: stir, floor: 0.01)
            let bit = bits[index].0, node = bits[index].1
            if bit.isOver {
                node.isHidden = true
                spare.append(node)
                bits.remove(at: index)
                continue
            }
            node.position = seen(bit.place)
            node.zRotation = bit.turn
            let air = bit.stuff.air
            if bit.stuff == .ember {
                // From white heat through orange to dark red, growing as it cools.
                let u = bit.age / bit.life
                node.color = UIColor(red: 1, green: max(0.10, 0.92 - u * 1.05), blue: max(0.02, 0.55 - u * 1.4), alpha: 1)
                node.setScale(0.55 + u * 1.7)
                node.alpha = (1 - u) * 0.85
            } else {
                let turned = air.flutter > 0 ? cos(bit.flip) : 1
                node.xScale = bit.stuff == .butterfly ? 0.35 + 0.65 * abs(sin(bit.flip * 2.4)) : abs(turned) < 0.18 ? 0.18 : turned
                node.alpha = air.glows ? bit.presence * (0.82 + 0.18 * sin(bit.flip * 3)) : bit.presence
                if air.glows {
                    // A quick spark draws out into a line.
                    let pace = hypot(bit.speed.dx, bit.speed.dy)
                    if pace > 0.7 { node.zRotation = atan2(bit.speed.dy, bit.speed.dx); node.xScale = 1 + min(2.2, pace * 0.7); node.yScale = 0.62 } else { node.yScale = 1 }
                }
            }
        }
    }

    /// Something falls or floats by.
    func drift() {
        let stuff = stuff(), rises = stuff.air.weight < 0.3
        add(bit(stuff, at: CGPoint(x: dice.roll(-0.62...0.62), y: rises ? dice.roll(0.05...0.7) : dice.roll(0.85...1.2)), speed: CGVector(dx: dice.roll(-0.12...0.12), dy: rises ? 0.12 : 0), life: 1.6...3.0), size: stuff.air.size * dice.roll(0.65...1.05))
    }
    /// Called up round the hand, where the whirl takes it.
    private func conjure(at hand: CGPoint) {
        let stuff = stuff(), angle = dice.roll(0...6.28), far = dice.roll(0.10...0.40)
        add(bit(stuff, at: CGPoint(x: hand.x + cos(angle) * far, y: hand.y + sin(angle) * far), speed: CGVector(dx: -sin(angle) * 0.7, dy: cos(angle) * 0.7), life: 0.9...1.9), size: stuff.air.size * dice.roll(0.6...1.05))
    }
    private func flame(at mouth: CGPoint) {
        let push = dice.roll(1.6...3.0), spread = dice.roll(-0.17...0.17)
        add(bit(.ember, at: CGPoint(x: mouth.x + dice.roll(0...0.05), y: mouth.y + dice.roll(-0.02...0.02)), speed: CGVector(dx: push, dy: push * spread + 0.10), life: 0.35...0.8), size: CastStuff.ember.air.size * dice.roll(0.6...1.3), near: true)
    }
    /// Everything at once, in all directions from one point.
    func burst(_ count: Int, power: CGFloat, at place: CGPoint, low: Bool = false) {
        for index in 0..<count {
            let stuff: CastStuff = index % 3 == 2 ? .spark : self.stuff(), angle = low ? dice.roll(0.1...3.04) : dice.roll(0...6.28), force = power * dice.roll(0.45...1.25)
            add(bit(stuff, at: CGPoint(x: place.x + cos(angle) * 0.05, y: place.y + sin(angle) * 0.05), speed: CGVector(dx: cos(angle) * force, dy: sin(angle) * force + (low ? 0.15 : 0.55)), life: 0.8...1.7), size: stuff.air.size * dice.roll(0.6...1.15))
        }
    }

    // MARK: The beats

    /// Light creeps up from the ground while the character winds up.
    func gather(at place: CGPoint) {
        glint("MagicGlow", at: CGPoint(x: 0, y: 0.35), from: 0.6, to: 1.5, life: 0.8, bright: 0.42, back: true)
        guard isRich else { return }
        // Rings that close in on it.
        for index in 0..<2 { glint("MagicRing", at: CGPoint(x: 0, y: 0.05), from: 1.5, to: 0.35, life: 0.42, bright: 0.55, first: index == 0, flat: 0.24, wait: CGFloat(index) * 0.13, back: true, adds: false) }
    }

    /// Two ribbons wind up round the character and meet in the hand, where they keep turning until the blow.
    func wind(to hand: @escaping () -> CGPoint, for time: CGFloat) {
        let rise: CGFloat = 0.62
        for index in 0..<2 {
            let phase = CGFloat(index) * .pi
            ribbon(first: index == 0, wide: 0.125, life: 0.40) { t in
                guard t < time else { return nil }
                let end = hand()
                if t < rise {
                    let u = t / rise, angle = phase + u * u * 1.0 * .pi + u * 3.1 * .pi, r = 0.60 * (1 - 0.50 * u), near = CastMotion.smooth((u - 0.70) / 0.30)
                    let x = cos(angle) * r, y = 0.04 + 0.86 * u + sin(angle) * r * 0.24
                    return (CGPoint(x: x + (end.x + cos(angle) * 0.17 - x) * near, y: y + (end.y + sin(angle) * 0.13 - y) * near), -sin(angle) * (1 - near) + near)
                }
                let v = t - rise, angle = phase + 4.1 * .pi + v * 11.5, r = 0.17 + 0.04 * sin(v * 5) - 0.09 * CastMotion.smooth((t - time + 0.25) / 0.25)
                return (CGPoint(x: end.x + cos(angle) * r, y: end.y + sin(angle) * r * 0.76), sin(angle) + 0.4)
            }
        }
    }
    /// Bands that follow the hands and the tail through a jump.
    func trail(after points: [() -> CGPoint], for time: CGFloat) {
        for (index, point) in points.enumerated() { ribbon(first: index % 2 == 0, wide: 0.095, life: 0.30) { t in t < time ? (point(), index == 0 ? 1 : -1) : nil } }
    }

    /// The blow: a white flash, a star of rays, two shockwaves through the air and one over the ground, shards and sparks.
    func strike(at place: CGPoint) {
        // What wound round the hand flies apart.
        for band in ribbons { band.life *= 0.4 }
        glint("MagicGlow", at: place, from: 0.45, to: 1.9, life: 0.50, bright: 1, back: true)
        glint("MagicGlow", at: place, from: 0.30, to: 0.9, life: 0.24, bright: 1, white: true)
        glint("MagicFlare", at: place, from: 0.35, to: 1.25, life: 0.36, bright: 1, white: true, spin: 0.8)
        glint("MagicRing", at: place, from: 0.10, to: 1.55, life: 0.58, bright: 1, back: true, adds: false, holds: true)
        if isRich {
            glint("MagicRays", at: place, from: 0.45, to: 2.1, life: 0.66, bright: 1, spin: 1.1, back: true, adds: false, holds: true)
            glint("MagicRays", at: place, from: 0.40, to: 1.8, life: 0.55, bright: 1, spin: 0.7, back: true)
            glint("MagicRays", at: place, from: 0.25, to: 1.35, life: 0.50, bright: 0.9, first: false, spin: -1.6, back: true)
            glint("MagicRing", at: place, from: 0.08, to: 1.05, life: 0.52, bright: 1, first: false, wait: 0.08, back: true, adds: false, holds: true)
            glint("MagicRing", at: CGPoint(x: 0, y: 0.03), from: 0.25, to: 2.1, life: 0.62, bright: 1, flat: 0.22, back: true, adds: false, holds: true)
            glint("MagicRing", at: CGPoint(x: 0, y: 0.03), from: 0.15, to: 1.6, life: 0.72, bright: 0.9, first: false, flat: 0.22, wait: 0.10, back: true, adds: false, holds: true)
            // Streamers that shoot out, slow down and fall.
            for index in 0..<4 {
                let angle = CGFloat(index) / 4 * 2 * .pi + dice.roll(0.2...1.1), force = dice.roll(1.5...2.3)
                ribbon(first: index % 2 == 0, wide: 0.080, life: 0.28) { t in t < 0.42 ? (CGPoint(x: place.x + cos(angle) * force * t * (1 - t * 0.95), y: place.y + sin(angle) * force * t * (1 - t * 0.95) + 0.35 * t - 1.4 * t * t), index < 2 ? 1 : -1) : nil }
            }
        }
        burst(isRich ? 30 : 9, power: 1.85, at: place)
    }

    /// What a landing kicks up.
    func dust(_ force: CGFloat = 1) {
        for side: CGFloat in [-1, 1] {
            for index in 0..<(isRich ? 3 : 1) {
                glint("MagicPuff", at: CGPoint(x: side * (0.10 + 0.05 * CGFloat(index)), y: 0.03), from: 0.10, to: 0.26 + 0.05 * CGFloat(index), life: 0.50, bright: 0.40 * force, white: true, spin: side * -2, back: index != 0, adds: false, drift: CGVector(dx: side * (0.15 + 0.10 * CGFloat(index)), dy: 0.05 + 0.03 * CGFloat(2 - index)))
            }
        }
        if isRich { glint("MagicRing", at: CGPoint(x: 0, y: 0.02), from: 0.20, to: 1.15, life: 0.45, bright: 0.45 * force, flat: 0.20, back: true, adds: false) }
        burst(isRich ? 7 : 3, power: 0.85 * force, at: CGPoint(x: 0, y: 0.04), low: true)
    }
    /// At the top of a jump.
    func pop(at place: CGPoint) {
        glint("MagicRays", at: place, from: 0.4, to: 1.6, life: 0.7, bright: 0.55, spin: 0.9, back: true, adds: false)
        glint("MagicRing", at: place, from: 0.2, to: 1.3, life: 0.5, bright: 0.5, first: false, back: true, adds: false)
        burst(isRich ? 14 : 6, power: 1.35, at: place)
    }
    func twinkle(at place: CGPoint) {
        glint("MagicFlare", at: place, from: 0.05, to: 0.34, life: 0.42, bright: 0.9, white: true, spin: 1.4)
        burst(5, power: 0.9, at: place)
    }
    /// A blow from outside.
    func knock(_ force: CGFloat) {
        glint("MagicFlare", at: CGPoint(x: 0, y: 0.55), from: 0.2, to: 0.8 + force * 0.3, life: 0.30, bright: 1, white: true)
        glint("MagicRing", at: CGPoint(x: 0, y: 0.55), from: 0.2, to: 1.1 + force * 0.5, life: 0.42, adds: false)
        burst(Int(8 + force * 14), power: 1.1 + force * 0.9, at: CGPoint(x: 0, y: 0.55))
    }

    // MARK: Time

    func move(_ step: CGFloat, clock: CGFloat, act: CastMember.Act, casts: Bool, breathesFire: Bool, hand: CGPoint) {
        debt += step * (breathesFire ? 78 : casts ? 17 : act == .cheer || act == .laugh ? 6 : act == .sleep ? 0.8 : 1.6) * (isRich ? 1 : 0.6)
        while debt >= 1 {
            debt -= 1
            guard bits.count < (casts || breathesFire ? plenty * 2 : plenty) else { continue }
            if breathesFire { flame(at: hand) } else if casts { conjure(at: hand) } else { drift() }
        }
        fly(step, clock: clock, stir: casts ? CastBit.Stir(middle: hand, reach: 0.42, force: 1.6) : nil)
        shine(step)
        flow(step)
    }
}
