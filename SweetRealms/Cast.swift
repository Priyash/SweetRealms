import CoreGraphics
import Foundation
import GameCore

/// Everyone who lives in the game, painted by the owner in several poses each. Spark is the hero and the only face of
/// the game; everybody else belongs to a kingdom.
enum CastMember: String, CaseIterable, Identifiable {
    case spark, wizard, oak, frost, sol, petal, nova, skye, pip, hoot, reef, ember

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
        case .reef: return 41
        case .ember: return 51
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
        case .reef: return "Coralyn"
        case .ember: return "Ignar"
        }
    }

    /// Where it lives. Spark is at home everywhere.
    var realm: AtlasRealm? {
        switch self {
        case .spark, .wizard: return nil
        case .oak, .petal, .nova: return .emerald
        case .frost, .skye: return .crystal
        case .sol, .pip, .hoot: return .celestial
        case .reef: return .sapphire
        case .ember: return .ember
        }
    }

    /// The friends of a kingdom, without its master.
    static func friends(of realm: AtlasRealm) -> [CastMember] {
        switch realm {
        case .emerald: return [.petal, .nova]
        case .crystal: return [.skye]
        case .celestial: return [.pip, .hoot]
        case .sapphire, .ember: return []
        }
    }
    /// An animal of a kingdom makes friends when the player has won this many stars there. Nobody else is won this way.
    var starsToMeet: Int? {
        switch self {
        case .petal: return 3
        case .nova: return 12
        case .skye: return 9
        case .pip: return 6
        case .hoot: return 15
        default: return nil
        }
    }
    static let animals: [CastMember] = [.petal, .nova, .skye, .pip, .hoot]
    /// Those who are friends already, as `GameSession` wrote them down.
    static let metKey = "sr.friendsMet"
    static func met(in list: String) -> [CastMember] { list.split(separator: ",").compactMap { CastMember(rawValue: String($0)) } }

    /// Who keeps the player company on a level: the friends made in this kingdom take turns, and before there is one,
    /// the friend made last comes along. Nobody comes before the first quest is done.
    static func friend(for level: Int, met: [CastMember]) -> CastMember? {
        let here = friends(of: .containing(level: level)).filter { met.contains($0) }
        return here.isEmpty ? animals.last { met.contains($0) } : here[max(0, level) % here.count]
    }

    /// What it is doing. Each doing has its own pose, or its own way to move.
    enum Act: Equatable { case idle, magic, cheer, laugh, surprised, worried, sleep, hurt, crouch, leap, land }

    /// The painting for a doing at its height.
    func pose(for act: Act) -> String {
        // The two masters of the later kingdoms have one painting each. Their bones do all of it, so nothing is ever swapped.
        guard self != .reef, self != .ember else { return art + "Idle" }
        let name: String
        switch (self, act) {
        case (.spark, .magic), (.wizard, .magic), (.nova, .magic): name = "Cast"
        case (.oak, .magic), (.frost, .magic), (.sol, .magic): name = "Magic"
        case (.pip, .magic): name = "Fire"
        case (.petal, .magic), (.skye, .magic), (.hoot, .magic): name = "Cheer"
        case (.spark, .laugh): name = "Roll"
        case (.skye, .laugh), (.hoot, .laugh): name = "Cheer"
        case (.skye, .cheer), (.hoot, .cheer), (.pip, .cheer), (.pip, .laugh), (.skye, .leap), (.hoot, .leap), (.pip, .leap): name = "Fly"
        case (_, .cheer), (_, .laugh): name = "Cheer"
        case (.spark, .crouch): name = "Crouch"
        case (.spark, .leap): name = "Leap"
        case (.spark, .land): name = "Land"
        case (.petal, .sleep): name = "Sleep"
        default: name = "Idle"
        }
        return art + name
    }

    /// How it moves: slow and heavy or quick and light. `pace` stretches time, `spring` is how much it gives.
    var temper: (pace: CGFloat, spring: CGFloat, jump: CGFloat, floats: CGFloat) {
        switch self {
        case .spark: return (1, 1, 1, 0.010)
        case .wizard: return (1, 1, 0.95, 0.008)
        case .oak: return (1.28, 0.62, 0.50, 0)
        case .frost: return (1.14, 0.55, 0.55, 0.012)
        case .sol: return (1.08, 0.65, 0.72, 0.010)
        case .petal: return (0.92, 1.15, 0.9, 0.028)
        case .nova: return (0.92, 1.1, 1.25, 0)
        case .skye: return (0.94, 1, 1, 0.006)
        case .pip: return (1, 0.9, 1, 0.006)
        case .hoot: return (1.04, 1, 0.9, 0.006)
        case .reef: return (1.10, 0.9, 0.5, 0.034)
        case .ember: return (1.34, 0.55, 0.35, 0)
        }
    }
    /// Beats of its wings in a second, if it can fly.
    var beats: CGFloat { switch self { case .skye: return 2.75; case .hoot: return 2.5; case .pip: return 2.25; case .petal: return 5; default: return 0 } }
    /// Fire comes out of its mouth.
    var breathesFire: Bool { self == .pip || self == .ember }
    /// Its arms are its wings.
    var isBird: Bool { self == .skye || self == .hoot }
    /// The two colours of its magic.
    var lights: (CastLight, CastLight) {
        switch self {
        case .spark: return (CastLight(1, 0.80, 0.30), CastLight(0.93, 0.45, 1))
        case .wizard: return (CastLight(1, 0.82, 0.32), CastLight(0.72, 0.38, 1))
        case .oak: return (CastLight(0.62, 1, 0.28), CastLight(1, 0.86, 0.35))
        case .frost: return (CastLight(0.45, 0.85, 1), CastLight(0.80, 0.86, 1))
        case .sol: return (CastLight(1, 0.76, 0.25), CastLight(0.70, 0.40, 1))
        case .petal: return (CastLight(1, 0.52, 0.86), CastLight(1, 0.88, 0.42))
        case .nova: return (CastLight(1, 0.84, 0.35), CastLight(1, 0.55, 0.75))
        case .skye: return (CastLight(1, 0.45, 0.95), CastLight(0.38, 0.66, 1))
        case .pip: return (CastLight(1, 0.55, 0.14), CastLight(1, 0.30, 0.55))
        case .hoot: return (CastLight(1, 0.82, 0.28), CastLight(0.36, 0.72, 1))
        case .reef: return (CastLight(0.36, 0.86, 1), CastLight(1, 0.56, 0.86))
        case .ember: return (CastLight(1, 0.56, 0.16), CastLight(1, 0.26, 0.14))
        }
    }

    /// What it does when it is greeted; one after the other, touch by touch.
    var greetings: [[(Act, TimeInterval)]] {
        switch self {
        case .spark: return [[(.cheer, 3.0)], [(.magic, 3.1)], [(.crouch, 0.62), (.leap, 0.62), (.land, 0.50)], [(.laugh, 3.0)]]
        case .wizard, .nova: return [[(.magic, 3.1)], [(.cheer, 2.8)]]
        case .oak, .frost, .sol, .reef, .ember: return [[(.magic, 3.5)], [(.cheer, 3.0)]]
        case .petal: return [[(.cheer, 2.8)], [(.magic, 3.0)]]
        case .skye, .hoot: return [[(.cheer, 3.0)], [(.magic, 3.1)]]
        case .pip: return [[(.magic, 3.0)], [(.cheer, 3.0)]]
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
        case .reef: return [.gem, .spark, .star]
        case .ember: return [.ember, .spark]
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
        case .ember: return ["MagicGlow"]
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

/// A colour of light, without needing a screen.
struct CastLight: Equatable {
    let red, green, blue: CGFloat
    init(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) { self.red = red; self.green = green; self.blue = blue }
}

/// Chance that can be repeated, so a film of a character is the same every time.
struct CastDice: RandomNumberGenerator {
    private var state: UInt64
    init(_ seed: UInt64) { state = seed &* 0x9E37_79B9_7F4A_7C15 | 1 }
    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
    mutating func roll(_ range: ClosedRange<CGFloat>) -> CGFloat { .random(in: range, using: &self) }
}
