import CoreGraphics
import Foundation
import GameCore

/// Everyone who lives in the game, painted by the owner in several poses each. Spark is the hero and the only face of
/// the game; everybody else belongs to a kingdom.
enum CastMember: String, CaseIterable, Identifiable {
    case spark, wizard, oak, frost, sol, petal, nova, skye, pip, hoot

    var id: String { rawValue }
    /// The character whose standing picture this is, if it is one.
    static func living(in picture: String) -> CastMember? { allCases.first { picture == $0.art + "Idle" || picture == $0.art + "Cheer" } }
    /// From which level on it walks with the player. A master must be beaten first.
    var joins: Int {
        switch self {
        case .spark: return 1
        case .petal: return 3
        case .nova: return 6
        case .skye: return 11
        case .wizard: return 15
        case .pip: return 21
        case .hoot: return 25
        case .oak: return 11
        case .frost: return 21
        case .sol: return 31
        }
    }
    /// The first part of the names of its pictures.
    var art: String { rawValue.capitalized }

    var name: String {
        switch self {
        case .spark: return "Spark"
        case .wizard: return "Spark the Wizard"
        case .oak: return "Oakheart"
        case .frost: return "Glacira"
        case .sol: return "Astrion"
        case .petal: return "Petal"
        case .nova: return "Nova"
        case .skye: return "Skye"
        case .pip: return "Pip"
        case .hoot: return "Hoot"
        }
    }

    /// Where it lives. Spark is at home everywhere.
    var realm: AtlasRealm? {
        switch self {
        case .spark, .wizard: return nil
        case .oak, .petal, .nova: return .emerald
        case .frost, .skye: return .crystal
        case .sol, .pip, .hoot: return .celestial
        }
    }

    /// The friends of a kingdom, without its master.
    static func friends(of realm: AtlasRealm) -> [CastMember] {
        switch realm {
        case .emerald: return [.petal, .nova]
        case .crystal: return [.skye]
        case .celestial: return [.pip, .hoot]
        }
    }
    /// Who keeps the player company on a level: the friends of the kingdom take turns.
    static func friend(for level: Int) -> CastMember {
        let friends = friends(of: .containing(level: level))
        return friends[max(0, level) % friends.count]
    }

    /// What it is doing. Each doing has its own pose, or its own way to move.
    enum Act: Equatable { case idle, magic, cheer, laugh, surprised, worried, sleep, hurt, crouch, leap, land }

    func pose(for act: Act) -> String {
        let name: String
        switch (self, act) {
        case (.spark, .magic): name = "Cast"
        case (.spark, .cheer): name = "Cheer"
        case (.spark, .laugh): name = "Roll"
        case (.spark, .crouch), (.spark, .worried): name = "Crouch"
        case (.spark, .leap): name = "Leap"
        case (.spark, .land): name = "Land"
        case (.spark, .sleep): name = "Blink"
        case (.oak, .magic), (.frost, .magic), (.sol, .magic): name = "Magic"
        case (.oak, .cheer), (.oak, .laugh), (.frost, .cheer), (.frost, .laugh), (.sol, .cheer), (.sol, .laugh): name = "Cheer"
        case (.wizard, .magic), (.nova, .magic): name = "Cast"
        case (.wizard, .cheer), (.wizard, .laugh), (.nova, .cheer), (.nova, .laugh), (.petal, .cheer), (.petal, .laugh), (.petal, .magic): name = "Cheer"
        case (.petal, .sleep): name = "Sleep"
        case (.pip, .magic): name = "Fire"
        case (.pip, .cheer), (.pip, .laugh), (.pip, .leap), (.skye, .cheer), (.skye, .leap), (.hoot, .cheer), (.hoot, .leap): name = "Fly"
        case (.skye, .magic), (.skye, .laugh), (.hoot, .magic), (.hoot, .laugh): name = "Cheer"
        default: name = "Idle"
        }
        return art + name
    }

    /// What it does when it is greeted; one after the other, touch by touch.
    var greetings: [[(Act, TimeInterval)]] {
        switch self {
        case .spark: return [[(.crouch, 0.34), (.leap, 0.72), (.land, 0.34), (.cheer, 1.5)], [(.magic, 2.2)], [(.laugh, 2.3)]]
        case .wizard: return [[(.magic, 2.3)], [(.cheer, 1.8)]]
        case .oak, .frost, .sol: return [[(.magic, 2.4)], [(.cheer, 2.0)]]
        case .petal: return [[(.cheer, 2.0)]]
        case .nova: return [[(.magic, 2.2)], [(.cheer, 1.8)]]
        case .skye, .hoot: return [[(.cheer, 2.2)], [(.magic, 2.2)]]
        case .pip: return [[(.magic, 1.9)], [(.cheer, 2.2)]]
        }
    }

    /// What it is made of, to the eye: the bits its magic throws.
    var stuff: [CastStuff] {
        switch self {
        case .spark: return [.star, .spark, .spark]
        case .wizard: return [.star, .petal, .spark]
        case .oak: return [.leaf, .leaf, .blossom]
        case .frost: return [.flake, .crystal, .flake]
        case .sol: return [.star, .spark, .spark]
        case .petal: return [.petal, .blossom, .spark]
        case .nova: return [.butterfly, .petal, .spark]
        case .skye: return [.gem, .spark, .gem]
        case .pip: return [.ember, .spark]
        case .hoot: return [.star, .leaf, .spark]
        }
    }
}

/// One kind of thing that flies about, and how the air treats it.
enum CastStuff: CaseIterable {
    case leaf, petal, blossom, crystal, flake, star, spark, ember, gem, heart, butterfly

    var art: [String] {
        switch self {
        case .leaf: return ["MagicLeaf1", "MagicLeaf2"]
        case .petal: return ["MagicPetal"]
        case .blossom: return ["MagicBlossom"]
        case .crystal: return ["MagicCrystal1"]
        case .flake: return ["MagicFlake1", "MagicFlake2"]
        case .star: return ["MagicStar"]
        case .spark: return ["MagicSpark"]
        case .ember: return ["FXGlow"]
        case .gem: return ["MagicGem"]
        case .heart: return ["CurrencyHeart"]
        case .butterfly: return ["MagicButterfly"]
        }
    }
    struct Air { let weight, drag, flutter, size, bounce: CGFloat; let glows: Bool }
    /// Weight pulls down, drag ties to the wind, flutter lets a flat thing sail. In heights of the character per second.
    var air: Air {
        switch self {
        case .leaf: return Air(weight: 1.0, drag: 2.2, flutter: 0.95, size: 0.15, bounce: 0.1, glows: false)
        case .petal: return Air(weight: 0.7, drag: 2.8, flutter: 0.9, size: 0.09, bounce: 0.05, glows: false)
        case .blossom: return Air(weight: 0.9, drag: 1.8, flutter: 0.5, size: 0.10, bounce: 0.15, glows: false)
        case .crystal: return Air(weight: 2.1, drag: 0.5, flutter: 0, size: 0.12, bounce: 0.45, glows: false)
        case .flake: return Air(weight: 0.45, drag: 2.6, flutter: 0.35, size: 0.11, bounce: 0.05, glows: false)
        case .star: return Air(weight: 1.1, drag: 0.9, flutter: 0, size: 0.10, bounce: 0.5, glows: false)
        case .spark: return Air(weight: 0.25, drag: 1.4, flutter: 0, size: 0.09, bounce: 0, glows: true)
        case .ember: return Air(weight: -0.9, drag: 1.7, flutter: 0, size: 0.15, bounce: 0, glows: true)
        case .gem: return Air(weight: 2.0, drag: 0.6, flutter: 0, size: 0.11, bounce: 0.45, glows: false)
        case .heart: return Air(weight: -0.35, drag: 1.5, flutter: 0.2, size: 0.12, bounce: 0, glows: false)
        case .butterfly: return Air(weight: 0, drag: 2.0, flutter: 0.5, size: 0.14, bounce: 0, glows: false)
        }
    }
}

/// One thing in the air, as pure numbers, so the physics can be tested.
struct CastBit {
    var place: CGPoint, speed: CGVector
    var turn: CGFloat, spin: CGFloat
    /// The tumble of a flat thing about its own axis.
    var flip: CGFloat, tumble: CGFloat
    let stuff: CastStuff
    var age: CGFloat = 0
    let life: CGFloat

    /// A hand that stirs the air round itself, if there is magic in it.
    struct Stir { let middle: CGPoint, reach: CGFloat, force: CGFloat }

    /// One step of time. Everything is measured in heights of the character; the ground lies at `floor`.
    mutating func move(_ step: CGFloat, time t: CGFloat, stir: Stir?, floor: CGFloat) {
        let air = stuff.air
        // The wind: slow whirls that never quite repeat.
        var wind = CGVector(dx: 0.16 * sin(place.y * 5.1 + t * 1.3) + 0.08 * sin(t * 2.9 + place.x * 7), dy: 0.10 * cos(place.x * 4.3 - t * 1.1))
        var pull = CGVector(dx: 0, dy: 0), hold = air.drag
        if let stir, stir.force > 0 {
            let x = place.x - stir.middle.x, y = place.y - stir.middle.y, far = max(0.02, hypot(x, y)), near = exp(-pow(far / stir.reach, 2))
            // Round the hand, and gently back to the ring it flies on.
            wind.dx += -y / far * stir.force * near
            wind.dy += x / far * stir.force * near
            let ring = stir.reach * 0.62
            pull = CGVector(dx: -x / far * (far - ring) * 9 * near * stir.force, dy: -y / far * (far - ring) * 9 * near * stir.force)
            hold += 3 * near
        }
        let sail = air.flutter * abs(cos(flip))
        speed.dx += ((wind.dx - speed.dx) * hold + pull.dx + air.flutter * sin(flip) * 0.9) * step
        speed.dy += ((wind.dy - speed.dy) * hold + pull.dy - air.weight * (1 - 0.55 * min(1, sail))) * step
        place.x += speed.dx * step
        place.y += speed.dy * step
        if place.y < floor, speed.dy < 0, air.weight > 0 {
            place.y = floor
            speed.dy *= -air.bounce
            speed.dx *= 0.55
            spin *= 0.4
            tumble *= 0.3
        }
        turn += spin * step
        flip += tumble * step
        age += step
    }

    var isOver: Bool { age >= life }
    /// Comes quickly, goes gently.
    var presence: CGFloat { min(1, age * 9) * min(1, max(0, (life - age) / (life * 0.35))) }
}

/// Something in a pose that turns by itself: an ear, a hand, a tail, a wing, a cloak.
struct CastJoint {
    enum Kind { case ear, paw, tail, wing, cloth, hair, hat, beard }
    let kind: Kind, pivot: CGPoint, tip: CGPoint, width: CGFloat
    init(_ kind: Kind, _ px: CGFloat, _ py: CGFloat, _ tx: CGFloat, _ ty: CGFloat, _ width: CGFloat) {
        self.kind = kind
        pivot = CGPoint(x: px, y: py)
        tip = CGPoint(x: tx, y: ty)
        self.width = width
    }
}

/// How a pose moves: where the head sits, what hinges where, where the eyes are and where the magic comes from.
/// Everything as shares of the picture from its bottom left.
struct CastRig {
    var neck: CGPoint
    var joints: [CastJoint] = []
    /// Open eyes that can blink: middle and half size.
    var eyes: [CGRect] = []
    var hand: CGPoint?
    /// A pose in the air: it hovers, and its wings beat.
    var flies = false
}

/// How a character holds itself at one moment.
struct CastHold: Equatable {
    var breath: CGFloat = 0, tilt: CGFloat = 0, turn: CGFloat = 0, squash: CGFloat = 0, lean: CGFloat = 0, blink: CGFloat = 0
    /// Loose things follow late.
    var drag: CGFloat = 0
}

/// The mesh of every pose. Pure, so the shapes can be tested.
enum CastMesh {
    static let columns = 18, rows = 18

    static func smooth(_ low: CGFloat, _ high: CGFloat, _ value: CGFloat) -> CGFloat {
        let share = min(1, max(0, (value - low) / (high - low)))
        return share * share * (3 - 2 * share)
    }

    /// How far a joint is turned now.
    static func swing(_ joint: CastJoint, index: Int, act: CastMember.Act, flies: Bool, hold: CastHold, time t: CGFloat) -> CGFloat {
        let up: CGFloat = joint.tip.x < joint.pivot.x ? -1 : 1, i = CGFloat(index), lively = act == .cheer || act == .laugh
        let into = (t + i * 1.7).truncatingRemainder(dividingBy: 4.3 + i * 0.6), flick = into < 0.55 ? sin(into / 0.55 * 4 * .pi) * (1 - into / 0.55) : 0
        switch joint.kind {
        case .ear:
            let mood: CGFloat = act == .surprised ? up * 0.10 : act == .worried || act == .hurt ? up * -0.14 : lively ? 0.08 * sin(t * 9 + i) : 0.13 * flick
            return 0.030 * sin(t * 1.4 + i * 0.8) + mood - hold.drag * 0.4
        case .paw:
            return lively ? 0.13 * sin(t * 9 + i * 1.6) : act == .magic ? 0.08 * sin(t * 3.1 + i) : act == .hurt ? 0.10 * sin(t * 24 + i) : 0.028 * sin(t * 1.7 + i)
        case .tail:
            return (lively ? 0.13 * sin(t * 6.4) : 0.075 * sin(t * 1.6) + 0.025 * sin(t * 3.7)) - hold.drag * 0.4
        case .wing:
            if flies { return up * (0.05 + 0.17 * sin(t * 11)) }
            return up * (lively ? 0.12 * sin(t * 12) : act == .magic ? 0.08 * sin(t * 6) : 0.045 * sin(t * 2.6 - 0.5) + 0.02 * sin(t * 1.1 + i))
        case .cloth:
            return 0.055 * sin(t * (lively || flies ? 5.2 : 2.0) + i) + 0.02 * sin(t * 3.3 + i * 2) - hold.drag * 0.7
        case .hair:
            return 0.045 * sin(t * (lively ? 4.2 : 1.7) + i * 1.2) + 0.015 * sin(t * 3.1 + i) - hold.drag * 0.8
        case .hat:
            return 0.045 * sin(t * 1.9 + i) + (lively ? 0.05 * sin(t * 9) : 0) - hold.drag * 0.6
        case .beard:
            return 0.030 * sin(t * 1.8) + (lively ? 0.035 * sin(t * 11) : 0) - hold.drag * 0.6
        }
    }

    /// Where a point of the picture goes.
    static func move(_ point: CGPoint, rig: CastRig, act: CastMember.Act, hold: CastHold, time t: CGFloat) -> CGPoint {
        var shift = CGPoint.zero
        for (index, joint) in rig.joints.enumerated() {
            let ax = joint.tip.x - joint.pivot.x, ay = joint.tip.y - joint.pivot.y, length = max(0.01, hypot(ax, ay)), x = point.x - joint.pivot.x, y = point.y - joint.pivot.y
            let along = (x * ax + y * ay) / (length * length), beside = abs(x * ay - y * ax) / (length * length)
            let grip = smooth(0, 0.90, along) * (1 - smooth(joint.width * 0.9, joint.width * 2.4, beside)) * (1 - smooth(1.3, 2.0, along))
            guard grip > 0 else { continue }
            // Soft things pass the movement on: the wave runs from the hinge to the tip.
            let soft = joint.kind == .cloth || joint.kind == .hair || joint.kind == .tail || joint.kind == .hat
            // A narrow thing may turn only a little, or the picture beside it would crumple.
            let most = min(0.24, joint.width * 0.40)
            let turned = max(-most, min(most, swing(joint, index: index, act: act, flies: rig.flies, hold: hold, time: soft ? t - max(0, along) * 0.42 : t))) * grip
            shift.x += x * cos(turned) - y * sin(turned) - x
            shift.y += x * sin(turned) + y * cos(turned) - y
        }
        var p = CGPoint(x: point.x + shift.x, y: point.y + shift.y)
        if hold.blink > 0 {
            for eye in rig.eyes {
                let across = (point.x - eye.midX) / (eye.width / 2), down = (point.y - eye.midY) / (eye.height / 2)
                let grip = (1 - smooth(0.80, 1.40, abs(across))) * (1 - smooth(0.80, 1.80, abs(down))), line = eye.midY - eye.height * 0.12
                p.y += (line - p.y) * 0.84 * hold.blink * grip
            }
        }
        let head = smooth(rig.neck.y - 0.06, rig.neck.y + 0.16, point.y) * (1 - smooth(0.34, 0.62, abs(point.x - rig.neck.x)) * 0.5)
        if head > 0 {
            let x = p.x - rig.neck.x, y = p.y - rig.neck.y, angle = hold.tilt * head
            p = CGPoint(x: rig.neck.x + x * cos(angle) - y * sin(angle) + hold.turn * 0.016 * head * max(0, 1 - pow(x / 0.4, 2)), y: rig.neck.y + x * sin(angle) + y * cos(angle))
        }
        let chest = exp(-pow((point.y - rig.neck.y * 0.62) / 0.20, 2))
        p.x += (p.x - rig.neck.x) * hold.breath * 0.016 * chest
        p.y += hold.breath * 0.008 * smooth(0.05, 0.5, point.y)
        p.x += hold.lean * p.y * p.y
        return CGPoint(x: (p.x - rig.neck.x) * (1 - hold.squash * 0.55) + rig.neck.x, y: p.y * (1 + hold.squash))
    }
}
