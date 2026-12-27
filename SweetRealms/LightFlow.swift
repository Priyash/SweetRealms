import SpriteKit

/// Where something on the board has been lately. Light that belongs to a booster or a meteor runs along this, so it is
/// always exactly where the thing is, and its tail lies where the thing was.
final class FlowAnchor {
    private var way: [(at: Double, place: SIMD2<Double>)] = []
    init(_ place: SIMD2<Double>, at time: Double = 0) { way = [(time, place)] }
    func note(_ place: SIMD2<Double>, at time: Double) {
        guard time > way[way.count - 1].at else { return }
        way.append((time, place))
        if way.count > 48 { way.removeFirst(way.count - 48) }
    }
    func place(at time: Double) -> SIMD2<Double> {
        guard let next = way.lastIndex(where: { $0.at <= time }) else { return way[0].place }
        if next + 1 < way.count { let a = way[next], b = way[next + 1]; return a.place + (b.place - a.place) * ((time - a.at) / max(0.0001, b.at - a.at)) }
        guard next > 0 else { return way[next].place }
        // A blink ahead of what is known: on in the same direction.
        let a = way[next - 1], b = way[next]
        return b.place + (b.place - a.place) / max(0.004, b.at - a.at) * min(0.02, time - b.at)
    }
}

/// The great effects, built from particles. There is no picture of a storm or of a heart here: a few hundred grains of
/// light and the elements of the owner's atlas are pulled by springs towards places that move, and what they draw
/// together is the storm. So everything flows, lags, overshoots and swings, and when the pull ends, it all flies apart.
///
/// Every show goes through the stages of the atlas: a spark, the form grows, full power, the burst, the last sparks.
/// Lengths are cells from the lower left corner of the board; times count from the start of the show.
struct FlowPhysics {
    /// Where a grain is wanted now, how bright and how large it is there, and how it lies.
    struct Seat { var place: SIMD2<Double>, light = 1.0, size = 0.3, turn: Double? = nil, stretch = 1.0
        /// In front of the booster it circles, not behind it.
        var isNear = false
    }
    struct Grain {
        /// `nil` is a plain grain of light, drawn as a streak along its way, in `hue`.
        var art: String?, hue = 0, isSolid = false, isBeneath = false, isMirrored = false
        /// Pictures that open and fade in one place are set there; they are not pulled.
        var isFixed = false
        var seat: (Double) -> Seat
        /// How hard it is pulled. Heavy things are pulled more softly and swing more.
        var pull = 900.0
        /// How it leaves when the show ends, in cells a second, and how long it lasts then.
        var kick = 16.0, lasts = 0.6
        // What the simulation keeps.
        var place = SIMD2<Double>(0, 0), speed = SIMD2<Double>(0, 0), light = 0.0, size = 0.0, turn = 0.0, spin = 0.0, stretch = 1.0, isNear = false, isLive = false, freed = -1.0
    }
    struct Show { var starts: Double, ends: Double, middle: SIMD2<Double>, grains: [Grain] }
    /// Loose light: thrown out by a beat or an impact.
    struct Spark { var place: SIMD2<Double>, speed: SIMD2<Double>, hue: Int, size: Double, born: Double, dies: Double, drag: Double }

    var shows: [Show] = [], sparks: [Spark] = [], pending: [(at: Double, act: (inout FlowPhysics) -> Void)] = []
    private(set) var clock = 0.0
    var width = 8.0
    static let step = 1.0 / 120

    var count: Int { shows.reduce(0) { $0 + $1.grains.count } + sparks.count }
    mutating func clear() { shows.removeAll(); sparks.removeAll(); pending.removeAll() }

    mutating func advance(_ elapsed: Double) {
        let dt = min(0.05, max(0, elapsed))
        clock += dt
        if !pending.isEmpty {
            let due = pending.filter { $0.at <= clock }
            pending.removeAll { $0.at <= clock }
            for item in due { item.act(&self) }
        }
        guard dt > 0 else { return }
        for index in shows.indices where clock >= shows[index].starts { advance(&shows[index], dt) }
        shows.removeAll { $0.grains.isEmpty }
        for index in sparks.indices where clock >= sparks[index].born {
            sparks[index].speed *= max(0, 1 - sparks[index].drag * dt)
            sparks[index].place += sparks[index].speed * dt
        }
        sparks.removeAll { clock >= $0.dies }
    }

    private func advance(_ show: inout Show, _ dt: Double) {
        let time: Double = clock - show.starts, isOver: Bool = clock >= show.ends
        for index in show.grains.indices {
            var grain = show.grains[index]
            if !isOver || grain.isFixed { hold(&grain, time, dt) } else { release(&grain, index, show.middle, dt) }
            show.grains[index] = grain
        }
        show.grains.removeAll { $0.isFixed ? time > 0.05 && isOver && $0.light <= 0.01 : $0.freed >= 0 && clock - $0.freed >= $0.lasts }
    }

    /// Pulled towards its seat, or set there.
    private func hold(_ grain: inout Grain, _ time: Double, _ dt: Double) {
        let steps = max(1, Int((dt / Self.step).rounded(.up))), h: Double = dt / Double(steps)
        let seat = grain.seat(time)
        if grain.isFixed || !grain.isLive || distance(seat.place, grain.place) > 3.2 {
            // It starts here, or came round again.
            let next = grain.seat(time + 0.01).place
            grain.place = seat.place
            grain.speed = (next - seat.place) / 0.01
            grain.isLive = true
        } else {
            let damp = 2 * grain.pull.squareRoot() * (grain.isSolid ? 0.62 : 0.85), drift = (grain.seat(time + 0.01).place - seat.place) / 0.01
            for _ in 0..<steps {
                grain.speed += ((seat.place - grain.place) * grain.pull + (drift - grain.speed) * damp) * h
                grain.place += grain.speed * h
            }
        }
        grain.light = seat.light
        grain.size = seat.size
        grain.stretch = seat.stretch
        grain.isNear = seat.isNear
        if let turn = seat.turn { grain.turn = turn }
    }

    /// Let go: it flies out, and what is solid falls and bounces.
    private func release(_ grain: inout Grain, _ index: Int, _ middle: SIMD2<Double>, _ dt: Double) {
        if grain.freed < 0 {
            // Let go: outwards from the middle, with what speed it had.
            grain.freed = clock
            let way = grain.place - middle, far = max(0.2, (way * way).sum().squareRoot()), mix = 0.75 + 0.5 * Double((index * 7919) % 97) / 97
            grain.speed = way / far * grain.kick * mix + grain.speed * 0.25
            grain.spin = Double((index * 31) % 17 - 8) * (grain.isSolid ? 1.6 : 0.3)
        }
        let age = clock - grain.freed, left = grain.lasts - age
        if grain.isSolid {
            grain.speed.y -= 24 * dt * min(1, age / 0.12)
            grain.speed *= max(0, 1 - 0.7 * dt)
            grain.turn += grain.spin * dt
            let edge = grain.size * 0.3
            if grain.place.y < edge, grain.speed.y < 0 { grain.place.y = edge; grain.speed.y *= -0.42; grain.speed.x *= 0.7; grain.spin *= 0.5 }
            if grain.place.x < edge { grain.place.x = edge; grain.speed.x = abs(grain.speed.x) * 0.5 }
            if grain.place.x > width - edge { grain.place.x = width - edge; grain.speed.x = -abs(grain.speed.x) * 0.5 }
            grain.light = min(1, left / 0.25)
        } else {
            grain.speed *= max(0, 1 - 3.2 * dt)
            grain.light = max(0, min(grain.light, left / grain.lasts))
            grain.size *= max(0, 1 - 0.9 * dt)
        }
        grain.place += grain.speed * dt
    }
    private func distance(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double { let d = a - b; return (d * d).sum().squareRoot() }

    // MARK: Shapes and time

    static func smooth(_ x: Double) -> Double { let t = min(1, max(0, x)); return t * t * (3 - 2 * t) }
    /// Past the mark and back, as something with weight arrives.
    static func spring(_ x: Double) -> Double { x <= 0 ? 0 : 1 - exp(-7 * x) * cos(9 * x) }
    static func heart(_ turn: Double) -> SIMD2<Double> { let s = sin(turn); return [s * s * s, (13 * cos(turn) - 5 * cos(2 * turn) - 2 * cos(3 * turn) - cos(4 * turn)) / 16 + 0.08] }
    static func round(_ angle: Double) -> SIMD2<Double> { [cos(angle), sin(angle)] }
    /// A beat: drawn in, out with force, back.
    static func beat(_ time: Double, _ beats: [Double]) -> Double {
        beats.reduce(0) { sum, at in let t = time - at; return sum + (t < -0.09 || t > 0.5 ? 0 : t < 0 ? -0.35 * sin((t + 0.09) / 0.09 * .pi) : exp(-9 * t) * cos(13 * t)) }
    }
    static func part(_ x: Double) -> Double { x - floor(x) }

    /// A picture of the atlas that opens at one moment and is gone after `lasts`: a ring, a flare, a burst.
    static func flash(_ art: String, at place: @escaping (Double) -> SIMD2<Double>, from: Double, to: Double, when: Double, lasts: Double, spin: Double = 0, flat: Double = 1, light: Double = 1, beneath: Bool = false) -> Grain {
        Grain(art: art, isBeneath: beneath, isFixed: true, seat: { t in
            let x = (t - when) / lasts
            guard x > 0, x < 1 else { return Seat(place: place(t), light: 0, size: 0.01, turn: 0) }
            let open = 1 - (1 - x) * (1 - x) * (1 - x)
            return Seat(place: place(t), light: light * min(1, x / 0.10) * smooth((1 - x) / 0.55), size: from + (to - from) * open, turn: spin * x, stretch: flat)
        })
    }
}

extension FlowPhysics.Show {
    typealias Grain = FlowPhysics.Grain
    typealias Seat = FlowPhysics.Seat

    /// Color Storm, and in small the whirls of the Color Bomb and the Rainbow Gem. Seven arms of light run round the eye,
    /// faster the nearer they come, and in the end the eye swallows them and gives everything back at once.
    static func storm(eye: SIMD2<Double>, reach: Double, starts: Double, ends: Double, grand: Bool, thin: Double) -> Self {
        let life = ends - starts, grow = { (t: Double) in FlowPhysics.smooth(t / (life * 0.34)) * (1 - 0.86 * FlowPhysics.smooth((t - life + 0.16) / 0.16)) }
        let turned = { (t: Double) in t * 5.2 + 2.2 * t * t / max(0.6, life) }
        /// The current: how far out and how far round something is that started at `share` on `arm`.
        func current(_ arm: Double, _ share: Double, _ t: Double) -> (at: SIMD2<Double>, out: Double, angle: Double) {
            let s = FlowPhysics.part(share - t * 0.34), out = reach * (0.07 + 0.93 * s) * grow(t), angle = arm * 2 * .pi / 7 + 3.9 * log(s + 0.09) - turned(t)
            return (eye + FlowPhysics.round(angle) * out, s, angle)
        }
        var grains: [Grain] = []
        let each = Int((grand ? 40 : 20) * thin)
        for arm in 0..<7 { for index in 0..<each {
            let share = (Double(index) + Double((index * 37 + arm * 11) % 17) / 17) / Double(each), off = Double((index * 53 + arm * 7) % 23) / 23 - 0.5
            grains.append(Grain(art: nil, hue: arm, isBeneath: index % 4 != 0, seat: { t in
                let c = current(Double(arm) + off * 0.34, share, t)
                return Seat(place: c.at, light: min(1, c.out / 0.10, (1 - c.out) / 0.16) * min(1, t / 0.12), size: 0.20 + 0.34 * c.out)
            }, pull: 1100, kick: grand ? 26 : 17, lasts: 0.45 + 0.35 * abs(off)))
        } }
        // The glow of the arms, under everything. It turns with them; what is seen to move is the light on it.
        grains.append(Grain(art: "BloomSwirl", isBeneath: true, isMirrored: true, isFixed: true, seat: { t in
            Seat(place: eye, light: t > life ? 0 : 0.85 * FlowPhysics.smooth(t / 0.3), size: max(0.05, reach * 2.25 * grow(t)), turn: -turned(t))
        }))
        // The atlas' own rainbow arcs and ribbon lie in the arms and are carried round.
        for index in 0..<Int((grand ? 32 : 11) * thin) {
            let art = ["SheetArc1", "SheetArc2", "SheetRibbon1"][index % 3], share = Double(index) / (grand ? 32 : 11), lean = art == "SheetRibbon1" ? Double.pi / 2 : 0
            grains.append(Grain(art: art, isBeneath: true, seat: { t in
                let c = current(Double(index) * 1.75, share, t)
                return Seat(place: c.at, light: min(1, c.out / 0.16, (1 - c.out) / 0.22) * 0.95, size: (grand ? 0.9 : 0.7) + reach * 0.50 * c.out, turn: c.angle + .pi + lean)
            }, pull: 700, kick: 14, lasts: 0.35))
        }
        // Cut stones ride outside on the current.
        for index in 0..<(grand ? 15 : 5) {
            grains.append(Grain(art: "SheetGem\(index % 5 + 1)", isSolid: true, seat: { t in
                let angle = Double(index) * 2.4 - t * (3.4 + 0.5 * Double(index % 3)), out = reach * (0.62 + 0.30 * Double((index * 5) % 7) / 7) * grow(t)
                return Seat(place: eye + FlowPhysics.round(angle) * out, light: min(1, t / 0.15), size: 0.40 + 0.08 * Double(index % 4), turn: angle * 1.7)
            }, pull: 260, kick: 13, lasts: 1.1 + 0.05 * Double(index % 5)))
        }
        let still = { (_: Double) in eye }
        grains += [
            .init(FlowPhysics.flash("SheetRing2", at: still, from: 0.3, to: reach * 0.9, when: 0, lasts: 0.42, spin: 2)),
            .init(FlowPhysics.flash("SheetOval1", at: still, from: reach * 0.5, to: reach * 2.1, when: life * 0.25, lasts: life * 0.45, spin: -1.2, light: 0.8, beneath: true)),
            .init(FlowPhysics.flash("SheetOval2", at: still, from: reach * 0.4, to: reach * 2.0, when: life * 0.45, lasts: life * 0.45, spin: 1.4, light: 0.8, beneath: true)),
            .init(FlowPhysics.flash("SheetBurst4", at: still, from: 0.6, to: reach * 1.9, when: life - 0.02, lasts: 0.46, spin: -0.5)),
            .init(FlowPhysics.flash("SheetBurst1", at: still, from: 0.4, to: reach * 1.5, when: life, lasts: 0.34, spin: 0.3)),
            .init(FlowPhysics.flash("SheetRing1", at: still, from: 0.6, to: reach * 2.5, when: life + 0.02, lasts: 0.50, spin: -1)),
            .init(FlowPhysics.flash("SheetBurst2", at: still, from: 1.0, to: reach * 2.3, when: life + 0.10, lasts: 0.60, spin: 0.2))
        ]
        return Self(starts: starts, ends: ends, middle: eye, grains: grains)
    }

    /// Heartlight and Overdrive. Pieces of crystal fly together and lock; light runs along the edge; wings of golden
    /// light unfold and strike with every beat.
    static func heart(middle: SIMD2<Double>, side: Double, starts: Double, ends: Double, beats: [Double], hasWings: Bool, thin: Double) -> Self {
        let life = ends - starts, times = beats.map { $0 - starts }
        let lift = { (t: Double) in SIMD2(0.0, sin(t * 5) * side * 0.03) }, swell = { (t: Double) in 1 + 0.17 * FlowPhysics.beat(t, times) - 0.18 * FlowPhysics.smooth((t - life + 0.10) / 0.10) }
        var grains: [Grain] = []
        // The stone, piece by piece.
        for (index, piece) in CrystalPiece.heart.enumerated() {
            let home = SIMD2(piece.x, piece.y), angle = atan2(piece.y, piece.x) + Double((index * 13) % 7 - 3) * 0.12, from = FlowPhysics.round(angle) * (1.5 + 0.12 * Double(index % 4)), late = 0.012 * Double((index * 5) % 13)
            grains.append(Grain(art: piece.art, isSolid: true, seat: { t in
                let x = FlowPhysics.smooth((t - late) / 0.24), whirl = (1 - x) * 1.5, at = from * (1 - x) + home * x, bent = SIMD2(at.x * cos(whirl) - at.y * sin(whirl), at.x * sin(whirl) + at.y * cos(whirl))
                return Seat(place: middle + lift(t) + bent * side * swell(t), light: min(1, t / 0.06), size: side * max(piece.wide, piece.tall) * swell(t), turn: whirl * 2.4)
            }, pull: 1500, kick: 11, lasts: 1.0 + 0.04 * Double(index % 6)))
        }
        // Light that never stops running round its edge, and a second line inside that runs the other way.
        for index in 0..<Int(104 * thin) {
            let share = Double(index) / (104 * thin), off = Double((index * 29) % 19) / 19 - 0.5
            grains.append(Grain(art: nil, hue: [7, 9, 8, 7][index % 4], seat: { t in
                Seat(place: middle + lift(t) + FlowPhysics.heart(share * 2 * .pi + t * 2.6) * side * (0.60 + 0.07 * off) * FlowPhysics.spring(t / 0.5) * swell(t), light: 0.65 + 0.35 * sin(t * 19 + share * 40), size: 0.20 + side * 0.035)
            }, pull: 800, kick: 20, lasts: 0.5 + 0.3 * abs(off)))
        }
        for index in 0..<Int(46 * thin) {
            let share = Double(index) / (46 * thin)
            grains.append(Grain(art: nil, hue: index % 3 == 0 ? 8 : 9, seat: { t in
                Seat(place: middle + lift(t) + FlowPhysics.heart(share * 2 * .pi - t * 3.4) * side * 0.27 * swell(t), light: FlowPhysics.smooth((t - 0.2) / 0.2) * 0.8, size: 0.16 + side * 0.02)
            }, pull: 800, kick: 15, lasts: 0.45))
        }
        if hasWings {
            /// How far the wing is open and how it is raised.
            let open = { (t: Double) in FlowPhysics.spring((t - 0.14) / 0.42) }, raise = { (t: Double) in 0.10 * sin(t * 6) + 0.42 * FlowPhysics.beat(t + 0.02, times) }
            for hand in [1.0, -1.0] {
                // Seven feathers a side; the light runs from the shoulder out to the tip.
                for feather in 0..<7 {
                    let angle = 1.18 - Double(feather) * 0.24, long = side * (1.02 - 0.09 * Double(feather)), each = max(4, Int(10 * thin))
                    for index in 0..<each {
                        let share = Double(index) / Double(each)
                        grains.append(Grain(art: nil, hue: index % 4 == 0 ? 1 : 7, seat: { t in
                            let u = FlowPhysics.part(share + t * 1.5), a = angle * open(t) + raise(t) * (0.4 + 0.6 * u) - (1 - open(t)) * 0.9 - 0.42 * u, out = long * u * max(0.05, open(t))
                            return Seat(place: middle + lift(t) + SIMD2(hand * (side * 0.33 + cos(a) * out), side * 0.02 + sin(a) * out) * (0.9 + 0.1 * swell(t)), light: min(1, u / 0.1, (1 - u) / 0.25) * min(1, max(0, open(t) * 2)), size: 0.18 + side * 0.055 * (1 - 0.5 * u))
                        }, pull: 620, kick: 22, lasts: 0.55))
                    }
                }
                // The atlas' golden wing gives the light its body, three times, one behind the other.
                for layer in 0..<3 {
                    grains.append(Grain(art: "SheetWing", isMirrored: hand < 0, seat: { t in
                        let a = (0.42 - 0.34 * Double(layer)) * open(t) + raise(t) - (1 - open(t)) * 1.1, long = side * (0.98 - 0.12 * Double(layer))
                        return Seat(place: middle + lift(t) + SIMD2(hand * (side * 0.36 + cos(a + 0.55) * long * 0.44), side * 0.02 + sin(a + 0.55) * long * 0.44), light: min(1, max(0, open(t) * 1.6 - 0.2)), size: long * max(0.1, open(t)), turn: hand * a)
                    }, pull: 420, kick: 12, lasts: 0.4))
                }
            }
        }
        // Hearts and ribbons circle it.
        for index in 0..<8 {
            grains.append(Grain(art: index % 2 == 0 ? "SheetHeart1" : "SheetHeart2", isSolid: true, seat: { t in
                let angle = Double(index) * .pi / 4 + t * 2.7, near = 0.9 + 0.1 * FlowPhysics.beat(t, times)
                return Seat(place: middle + SIMD2(cos(angle) * side * 1.02, sin(angle) * side * 0.62) * FlowPhysics.spring(t / 0.55) * near, light: min(1, t / 0.2), size: 0.34 + 0.07 * Double(index % 3), turn: sin(t * 5 + Double(index)) * 0.35)
            }, pull: 220, kick: 13, lasts: 1.15))
        }
        for index in 0..<4 {
            grains.append(Grain(art: "SheetRibbon2", seat: { t in
                let angle = Double(index) * .pi / 2 - t * 4.2
                return Seat(place: middle + SIMD2(cos(angle) * side * 0.86, sin(angle) * side * 0.70), light: 0.85 * FlowPhysics.smooth(t / 0.3), size: side * 0.85, turn: angle - .pi / 2)
            }, pull: 500, kick: 9, lasts: 0.35))
        }
        let place = { (t: Double) in middle + lift(t) }
        grains.append(.init(FlowPhysics.flash("SheetSparkle2", at: place, from: 0.2, to: side * 0.9, when: 0, lasts: 0.26, spin: 1.5)))
        // Glints wander over the cut faces while it is whole.
        for index in 0..<5 {
            let spot = SIMD2([-0.24, 0.26, 0.02, -0.12, 0.17][index], [0.16, 0.20, -0.18, -0.02, 0.0][index]) * side
            grains.append(.init(FlowPhysics.flash("SheetSparkle1", at: { t in middle + lift(t) + spot }, from: 0.1, to: side * 0.30, when: 0.34 + (life - 0.5) * Double(index) / 5, lasts: 0.26, spin: 0.8)))
        }
        grains.append(.init(FlowPhysics.flash("SheetHeartGlow", at: place, from: side * 0.5, to: side * 1.9, when: 0.24, lasts: 0.42, light: 0.9)))
        for beat in times { grains.append(.init(FlowPhysics.flash("SheetHeartRing", at: place, from: side * 0.9, to: side * 2.7, when: beat, lasts: 0.50))) }
        grains += [.init(FlowPhysics.flash("SheetStarBurst", at: place, from: side * 0.4, to: side * 2.4, when: life - 0.01, lasts: 0.42, spin: 0.4)), .init(FlowPhysics.flash("SheetHeartBurst", at: place, from: side * 0.5, to: side * 2.9, when: life + 0.03, lasts: 0.60))]
        return Self(starts: starts, ends: ends, middle: middle, grains: grains)
    }

    /// Prismatic Surge. Rings turn on the ground, pillars of light rise out of them, and between them a crystal builds
    /// itself, with light winding up around it.
    static func surge(foot: SIMD2<Double>, tall: Double, starts: Double, ends: Double, beats: [Double], thin: Double) -> Self {
        let life = ends - starts, times = beats.map { $0 - starts }, heartOf = foot + [0, tall * 0.52], swell = { (t: Double) in 1 + 0.10 * FlowPhysics.beat(t, times) - 0.15 * FlowPhysics.smooth((t - life + 0.10) / 0.10) }
        var grains: [Grain] = []
        for (index, piece) in CrystalPiece.prism.enumerated() {
            let home = SIMD2(piece.x, piece.y), late = 0.16 + (piece.y + 0.5) * 0.22, way = Double((index * 7) % 5 - 2) * 0.35
            grains.append(Grain(art: piece.art, isSolid: true, seat: { t in
                // Out of the ground, turning, from the foot to the tip.
                let x = FlowPhysics.smooth((t - late) / 0.30), at = SIMD2(home.x * x + way * (1 - x) * 1.4, home.y * x - 0.62 * (1 - x))
                return Seat(place: heartOf + at * tall * swell(t), light: min(1, max(0, (t - late + 0.05) / 0.08)), size: tall * max(piece.wide, piece.tall) * swell(t) * (0.5 + 0.5 * x), turn: way * 5 * (1 - x))
            }, pull: 1300, kick: 12, lasts: 1.05))
        }
        for ring in 0..<3 { for index in 0..<Int(26 * thin) {
            let share = Double(index) / (26 * thin)
            grains.append(Grain(art: nil, hue: ring == 0 ? 7 : ring == 1 ? 5 : index % 7, seat: { t in
                let angle = share * 2 * .pi + t * (ring == 1 ? -4.4 : 3.6 - Double(ring) * 0.6), out = tall * (0.34 + 0.20 * Double(ring)) * FlowPhysics.spring((t - 0.05 * Double(ring)) / 0.6)
                return Seat(place: foot + SIMD2(cos(angle) * out, sin(angle) * out * 0.28), light: 0.6 + 0.4 * sin(angle * 3 + t * 9), size: 0.26)
            }, pull: 800, kick: 17, lasts: 0.5))
        } }
        // Two threads of light wind up the crystal.
        for index in 0..<Int(84 * thin) {
            let share = Double(index) / (84 * thin), strand = Double(index % 2) * .pi
            grains.append(Grain(art: nil, hue: index % 7, seat: { t in
                let u = FlowPhysics.part(share + t * 0.75), angle = u * 11 + strand + t * 3
                return Seat(place: foot + SIMD2(cos(angle) * tall * (0.12 + 0.24 * sin(u * .pi)), u * tall * 1.12), light: min(1, u / 0.08, (1 - u) / 0.2) * FlowPhysics.smooth((t - 0.2) / 0.3) * (sin(angle) > 0 ? 1 : 0.45), size: 0.24)
            }, pull: 900, kick: 19, lasts: 0.55))
        }
        for index in 0..<8 {
            let across = [-0.82, -0.62, -0.43, -0.25, 0.25, 0.43, 0.62, 0.82][index] * tall, art = ["SheetPillarViolet", "SheetPillarBlue", "SheetPillarGreen", "SheetPillarGold"][index % 4]
            grains.append(Grain(art: art, seat: { t in
                let rise = FlowPhysics.spring((t - 0.10 - 0.04 * Double((index * 3) % 8)) / 0.55), high = tall * (0.62 + 0.26 * sin(t * 6 + Double(index) * 1.7) + 0.5 * max(0, FlowPhysics.beat(t, times))) * max(0.02, rise)
                return Seat(place: foot + SIMD2(across, high * 0.46 - 0.1), light: min(1, max(0, rise)) * 0.95, size: high, turn: 0)
            }, pull: 900, kick: 0, lasts: 0.25))
            // Light goes up in every one of them.
            for drop in 0..<Int(9 * thin) {
                let share = Double(drop) / (9 * thin)
                grains.append(Grain(art: nil, hue: [5, 4, 3, 7][index % 4], seat: { t in
                    let u = FlowPhysics.part(share + t * (1.1 + 0.1 * Double(index % 3)))
                    return Seat(place: foot + SIMD2(across + sin(u * 9 + share * 20) * 0.10, u * u * tall * 1.25), light: min(1, u / 0.08, (1 - u) / 0.3) * FlowPhysics.smooth((t - 0.12) / 0.2), size: 0.20)
                }, pull: 700, kick: 15, lasts: 0.5))
            }
        }
        for index in 0..<10 {
            grains.append(Grain(art: "SheetGem\(index % 5 + 1)", isSolid: true, seat: { t in
                let angle = Double(index) * 0.628 + t * 2.1, up = 0.45 + 0.30 * sin(t * 3 + Double(index) * 2.2)
                return Seat(place: foot + SIMD2(cos(angle) * tall * 0.80, tall * up + sin(angle) * tall * 0.16) * FlowPhysics.spring((t - 0.2) / 0.6), light: min(1, max(0, (t - 0.2) / 0.15)), size: 0.38 + 0.06 * Double(index % 3), turn: t * 3 + Double(index))
            }, pull: 200, kick: 14, lasts: 1.1))
        }
        let ground = { (_: Double) in foot }, core = { (_: Double) in heartOf }
        grains += [
            .init(FlowPhysics.flash("SheetGround2", at: ground, from: 0.4, to: tall * 1.7, when: 0, lasts: 0.55)), .init(FlowPhysics.flash("SheetDisc", at: ground, from: 0.5, to: tall * 1.5, when: 0.18, lasts: life * 0.7, light: 0.9)),
            .init(FlowPhysics.flash("SheetFan", at: ground, from: 0.4, to: tall * 1.4, when: life - 0.03, lasts: 0.42)), .init(FlowPhysics.flash("SheetBurst3", at: core, from: 0.5, to: tall * 2.0, when: life, lasts: 0.52, spin: 0.3))
        ]
        for beat in times { grains.append(.init(FlowPhysics.flash("SheetGround1", at: ground, from: tall * 0.5, to: tall * 2.3, when: beat, lasts: 0.50))) }
        return Self(starts: starts, ends: ends, middle: heartOf, grains: grains)
    }

    /// Cross Blast. Light races from the middle out along four arms, dotted rays run between them, and everything ends
    /// in one flare. `arms` are the ways to the edges: right, up, left, down.
    static func cross(middle: SIMD2<Double>, arms: [Double], starts: Double, ends: Double, thin: Double) -> Self {
        let life = ends - starts, grow = { (t: Double) in FlowPhysics.smooth(t / 0.24) }
        var grains: [Grain] = []
        for (arm, long) in arms.enumerated() {
            let way = FlowPhysics.round(Double(arm) * .pi / 2), side = SIMD2(-way.y, way.x)
            for index in 0..<Int(44 * thin) {
                let share = Double(index) / (44 * thin), off = Double((index * 31) % 23) / 23 - 0.5
                grains.append(Grain(art: nil, hue: abs(off) < 0.12 ? 8 : index % 3 == 0 ? 5 : index % 3 == 1 ? 9 : 7, seat: { t in
                    let u = FlowPhysics.part(share + t * 1.9), out = pow(u, 1.25) * long * grow(t)
                    return Seat(place: middle + way * out + side * (off * 0.75 + 0.12 * sin(u * 14 + share * 30 + t * 9)) * (0.4 + u * 0.8), light: min(1, u / 0.05, (1 - u) / 0.18), size: 0.24 + 0.20 * (1 - abs(off) * 2))
                }, pull: 1300, kick: 21, lasts: 0.5))
            }
            // The atlas' beams and spikes lie in the arms and pulse.
            let art = arm % 2 == 0 ? (arm == 0 ? "SheetBeamGold" : "SheetBeamViolet") : (arm == 1 ? "SheetSpikeGold" : "SheetSpikeViolet"), isBeam = arm % 2 == 0
            grains.append(Grain(art: art, seat: { t in
                let reach = long * grow(t) * (0.96 + 0.06 * sin(t * 24 + Double(arm)))
                return Seat(place: middle + way * reach * 0.5, light: grow(t) * (0.85 + 0.15 * sin(t * 31)), size: max(0.1, reach * 1.08), turn: isBeam ? (arm == 0 ? .pi : 0) : (arm == 1 ? 0 : .pi), stretch: 1.25)
            }, pull: 2600, kick: 0, lasts: 0.22))
        }
        // Dotted rays, as they stand round the star on the sheet.
        for ray in 0..<20 where ray % 5 != 0 { for index in 0..<Int(5 * thin) {
            let angle = Double(ray) * .pi / 10, share = Double(index) / (5 * thin)
            grains.append(Grain(art: nil, hue: ray % 2 == 0 ? 7 : 9, seat: { t in
                let u = FlowPhysics.part(share + t * 1.2)
                return Seat(place: middle + FlowPhysics.round(angle + t * 0.35) * (0.4 + u * 2.7) * grow(t), light: min(1, u / 0.1, (1 - u) / 0.3) * grow(t), size: 0.16 + 0.10 * u)
            }, pull: 900, kick: 24, lasts: 0.55))
        } }
        for index in 0..<8 {
            grains.append(Grain(art: index % 3 == 0 ? "SheetShard" : "SheetGem\(index % 5 + 1)", isSolid: true, seat: { t in
                let angle = Double(index) * .pi / 4 + 0.4 + t * 3.0
                return Seat(place: middle + FlowPhysics.round(angle) * (1.7 + 0.2 * Double(index % 3)) * FlowPhysics.spring(t / 0.4), light: min(1, t / 0.1), size: 0.40 + 0.05 * Double(index % 3), turn: angle * 2)
            }, pull: 240, kick: 14, lasts: 1.05))
        }
        for index in 0..<6 {
            grains.append(Grain(art: index % 2 == 0 ? "SheetRibbon3" : "SheetRibbon4", seat: { t in
                let angle = Double(index) * .pi / 3 + t * 5.2
                return Seat(place: middle + FlowPhysics.round(angle) * 1.35, light: 0.9 * grow(t), size: 1.7, turn: angle + .pi / 2)
            }, pull: 500, kick: 12, lasts: 0.35))
        }
        let still = { (_: Double) in middle }, wide = arms.reduce(0, +) / 2
        grains += [
            .init(FlowPhysics.flash("SheetFlare1", at: still, from: 0.3, to: 3.0, when: 0, lasts: 0.34, spin: 0.2)), .init(FlowPhysics.flash("SheetRing3", at: still, from: 0.4, to: wide * 0.8, when: 0.10, lasts: 0.48, spin: 1)),
            .init(FlowPhysics.flash("SheetFlare2", at: still, from: 1.0, to: wide * 1.2, when: life - 0.04, lasts: 0.44)), .init(FlowPhysics.flash("SheetBurst5", at: still, from: 0.6, to: wide * 1.0, when: life, lasts: 0.52, spin: 0.3)), .init(FlowPhysics.flash("SheetRing4", at: still, from: 0.8, to: wide * 1.25, when: life + 0.03, lasts: 0.55, spin: -0.8))
        ]
        return Self(starts: starts, ends: ends, middle: middle, grains: grains)
    }

    /// The magic round a booster. Two comets of light circle it, behind it and in front of it, wherever it goes; stones and
    /// ribbons ride along; light is drawn in from the board, and when it acts everything is let go.
    static func charm(on anchor: FlowAnchor, side: Double, look: FlowLook, starts: Double, ends: Double, thin: Double) -> Self {
        let life = ends - starts, hues = look.hues, path = { (t: Double) in anchor.place(at: starts + t) }
        // It opens with the booster and closes in on it just before it acts.
        let wide = { (t: Double) in side * FlowPhysics.spring(t / 0.30) * (1 - 0.62 * FlowPhysics.smooth((t - life + 0.12) / 0.12)) }
        var grains: [Grain] = []
        // The turning halo behind it.
        for (index, art) in [look.ring, look.rays].enumerated() {
            grains.append(Grain(art: art, isFixed: true, seat: { t in
                Seat(place: path(t), light: t > life ? 0 : (index == 0 ? 0.95 : 0.80) * FlowPhysics.smooth(t / 0.16), size: max(0.05, wide(t) * (index == 0 ? 2.0 : 2.5) * (1 + 0.06 * sin(t * 17))), turn: index == 0 ? t * 5 : -t * 2.2)
            }))
        }
        for strand in 0..<3 { for index in 0..<Int(34 * thin) {
            let share = Double(index) / (34 * thin), lean = [0.55, -0.55, 1.45][strand], sense = strand == 1 ? -1.0 : 1.0
            grains.append(Grain(art: nil, hue: hues[(index / 6 + strand) % hues.count], seat: { t in
                // Bright at the head, thin at the tail, on a ring that leans.
                let angle = sense * (t * 9.4 - share * 4.0) + Double(strand) * 2.1, flat = SIMD2(cos(angle), sin(angle) * 0.40) * wide(t)
                return Seat(place: path(t) + SIMD2(flat.x * cos(lean) - flat.y * sin(lean), flat.x * sin(lean) + flat.y * cos(lean)), light: min(1, t / 0.08) * (1.3 - share), size: 0.80 * (1 - share * 0.72), isNear: sin(angle) < 0)
            }, pull: 4200, kick: 19, lasts: 0.45 + 0.3 * share))
        } }
        // Light drawn in from all sides, and what it leaves behind on its way.
        for index in 0..<Int(54 * thin) {
            let angle = Double(index) * 2.399, share = Double((index * 29) % 53) / 53, isTrail = index % 3 == 0
            grains.append(Grain(art: nil, hue: hues[index % hues.count], isBeneath: index % 2 == 0 && !isTrail, seat: { t in
                let u = 1 - FlowPhysics.part(share + t * 1.7)
                if isTrail { return Seat(place: path(t - share * 0.22) + FlowPhysics.round(angle) * (0.15 + share * 0.55), light: min(1, t / 0.1) * (1 - share * 0.8), size: 0.50 * (1 - share * 0.5)) }
                return Seat(place: path(t) + FlowPhysics.round(angle + (1 - u) * 2.2) * (0.35 + u * side * 1.75), light: min(1, t / 0.14, (1 - u) / 0.25, u / 0.12), size: 0.20 + 0.26 * (1 - u))
            }, pull: 1900, kick: 24, lasts: 0.55))
        }
        for index in 0..<6 {
            let isStone = index % 2 == 0
            grains.append(Grain(art: isStone ? look.rider : ["SheetRibbon3", "SheetRibbon2", "SheetRibbon4"][index / 2], isSolid: isStone, seat: { t in
                let angle = Double(index) * .pi / 3 - t * (isStone ? 5.0 : 6.4), ring = SIMD2(cos(angle), sin(angle) * (isStone ? 0.5 : 0.8)) * wide(t)
                return Seat(place: path(t) + ring, light: min(1, t / 0.14), size: isStone ? 0.50 : side * 0.62, turn: isStone ? t * 6 + Double(index) : angle + .pi / 2, isNear: isStone && sin(angle) < 0)
            }, pull: isStone ? 900 : 1500, kick: isStone ? 12 : 9, lasts: isStone ? 1.0 : 0.3))
        }
        for index in 0..<5 {
            let spot = FlowPhysics.round(Double(index) * 2.4 + 0.6) * side * (0.55 + 0.12 * Double(index % 3))
            grains.append(.init(FlowPhysics.flash(index % 2 == 0 ? "SheetSparkle1" : "SheetSparkle2", at: { t in path(t) + spot }, from: 0.1, to: 0.95, when: 0.08 + life * Double(index) / 6, lasts: 0.26, spin: 0.9)))
        }
        grains += [.init(FlowPhysics.flash(look.ring, at: path, from: side * 0.4, to: side * 2.5, when: life, lasts: 0.44, spin: 0.8)), .init(FlowPhysics.flash(look.burst, at: path, from: side * 0.4, to: side * 2.2, when: life - 0.01, lasts: 0.40, spin: 0.4))]
        return Self(starts: starts, ends: ends, middle: path(life), grains: grains)
    }

    /// A meteor's fire: a long tail of light along the way it came, and a burst where it lands.
    static func comet(on anchor: FlowAnchor, goal: SIMD2<Double>, size: Double, starts: Double, ends: Double, thin: Double) -> Self {
        let life = ends - starts, path = { (t: Double) in anchor.place(at: starts + t) }
        var grains: [Grain] = []
        for index in 0..<Int(72 * thin) {
            let share = Double(index) / (72 * thin), off = Double((index * 31) % 23) / 23 - 0.5, angle = Double(index) * 2.399
            grains.append(Grain(art: nil, hue: share < 0.25 ? 8 : [1, 7, 9, 0][index % 4], seat: { t in
                let wave = SIMD2(cos(angle), sin(angle)) * (0.12 + share * 0.50 + 0.10 * sin(t * 31 + angle))
                return Seat(place: path(t - share * 0.20) + wave * size * (0.6 + abs(off)), light: min(1, t / 0.05) * (1.15 - share), size: size * (0.95 - 0.70 * share))
            }, pull: 5200, kick: 17, lasts: 0.35 + 0.35 * abs(off)))
        }
        for index in 0..<4 {
            grains.append(Grain(art: index % 2 == 0 ? "SheetGem\(index + 1)" : "SheetShard", isSolid: true, seat: { t in
                Seat(place: path(t - 0.03 * Double(index + 1)) + FlowPhysics.round(t * 12 + Double(index) * 1.6) * size * 0.55, light: min(1, t / 0.1), size: 0.42, turn: t * 9)
            }, pull: 1600, kick: 13, lasts: 0.9))
        }
        let still = { (_: Double) in goal }
        grains += [.init(FlowPhysics.flash("SheetFlare1", at: path, from: size * 1.4, to: size * 2.4, when: 0.02, lasts: max(0.1, life * 1.1), spin: 1.4)),
                   .init(FlowPhysics.flash("SheetGround2", at: still, from: size * 0.4, to: size * 2.6, when: life * 0.30, lasts: life * 0.75, spin: 1.2, light: 0.8, beneath: true)),
                   .init(FlowPhysics.flash("SheetBurst1", at: still, from: size * 0.6, to: size * 3.2, when: life, lasts: 0.36, spin: 0.4)), .init(FlowPhysics.flash("SheetRing4", at: still, from: size * 0.5, to: size * 3.2, when: life + 0.02, lasts: 0.42, spin: 0.8)),
                   .init(FlowPhysics.flash("SheetFan", at: { _ in goal + SIMD2(0, size * 0.5) }, from: size * 0.5, to: size * 2.4, when: life + 0.01, lasts: 0.34))]
        return Self(starts: starts, ends: ends, middle: goal, grains: grains)
    }

    /// A heart drawn by running light, which opens from one size to another and beats. The potion's heart, and the wave of
    /// Overdrive.
    static func love(middle: SIMD2<Double>, from: Double, to: Double, starts: Double, ends: Double, beats: [Double], thin: Double) -> Self {
        let life = ends - starts, times = beats.map { $0 - starts }, count = 150 * thin
        let wide = { (t: Double) -> Double in let x = min(1, t / life), open = 1 - (1 - x) * (1 - x); return (from + (to - from) * open) * (1 + 0.14 * FlowPhysics.beat(t, times)) }
        var grains: [Grain] = []
        for index in 0..<Int(count) {
            let share = Double(index) / count, line = index % 3, off = Double((index * 29) % 19) / 19 - 0.5
            grains.append(Grain(art: nil, hue: [9, 7, 9, 8][index % 4], isBeneath: line == 2, seat: { t in
                let turn = (share + t * (line == 1 ? -0.42 : 0.55)) * 2 * .pi
                return Seat(place: middle + FlowPhysics.heart(turn) * wide(t) * ([1.0, 0.80, 1.12][line] + off * 0.08), light: min(1, t / 0.08), size: [0.44, 0.30, 0.26][line] * (0.8 + 0.5 * abs(sin(share * 21 + t * 13))))
            }, pull: 1500, kick: 15, lasts: 0.5 + 0.3 * abs(off)))
        }
        for index in 0..<12 {
            grains.append(Grain(art: index % 2 == 0 ? "SheetHeart1" : "SheetHeart2", isSolid: true, seat: { t in
                let turn = Double(index) / 12 * 2 * .pi + t * 1.6
                return Seat(place: middle + FlowPhysics.heart(turn) * wide(t) * 1.02, light: min(1, t / 0.12), size: 0.36 + 0.10 * Double(index % 3), turn: sin(t * 7 + Double(index)) * 0.4)
            }, pull: 380, kick: 11, lasts: 0.95))
        }
        let still = { (_: Double) in middle }
        for beat in times { grains.append(.init(FlowPhysics.flash("SheetHeartRing", at: still, from: wide(beat) * 1.2, to: wide(beat) * 3.0, when: beat, lasts: 0.42, light: 0.9))) }
        grains += [.init(FlowPhysics.flash("SheetHeartGlow", at: still, from: from * 1.4, to: to * 2.2, when: 0, lasts: life, light: 0.55, beneath: true)), .init(FlowPhysics.flash("SheetHeartBurst", at: still, from: to, to: to * 2.6, when: life, lasts: 0.45, light: 0.8))]
        return Self(starts: starts, ends: ends, middle: middle, grains: grains)
    }
}
/// The colours and elements of one booster.
struct FlowLook {
    var hues: [Int], burst = "SheetBurst3", ring = "SheetRing1", rays = "SheetBurst1", rider = "SheetGem1"
    static let hammer = Self(hues: [7, 8, 9], burst: "SheetBurst1", ring: "SheetRing4", rays: "SheetFlare1", rider: "SheetGem2"), bomb = Self(hues: [9, 5, 7], burst: "SheetBurst5", ring: "SheetRing2", rays: "SheetBurst3", rider: "SheetGem5")
    static let rockets = Self(hues: [7, 9, 5], burst: "SheetFlare2", ring: "SheetRing3", rays: "SheetBurst2", rider: "SheetShard"), wand = Self(hues: [0, 1, 2, 3, 4, 5, 6], burst: "SheetBurst4", ring: "SheetRing1", rays: "SheetBurst4", rider: "SheetGem3")
    static let gift = Self(hues: [7, 9, 4, 3], burst: "SheetBurst2", ring: "SheetRing1", rays: "SheetStarBurst", rider: "SheetGem1"), potion = Self(hues: [9, 7, 8], burst: "SheetHeartBurst", ring: "SheetHeartRing", rays: "SheetBurst5", rider: "SheetHeart1")
    static let gold = Self(hues: [7, 8, 7, 9], burst: "SheetStarBurst", ring: "SheetRing4", rays: "SheetStarBurst", rider: "SheetGem2")
}
private extension FlowPhysics.Grain { init(_ other: Self) { self = other } }

/// Draws the simulated light. Grains of light share one texture and are added to the board, so hundreds of them are one
/// drawing; the elements of the atlas lie over it in their own colours, so that dense light never burns out to white.
@MainActor
final class LightFlow {
    /// What the effects ask for. Places are points of the scene.
    enum Request {
        case storm(eye: CGPoint, reach: CGFloat, starts: TimeInterval, ends: TimeInterval, grand: Bool)
        case heart(at: CGPoint, side: CGFloat, starts: TimeInterval, ends: TimeInterval, beats: [TimeInterval], hasWings: Bool)
        case surge(foot: CGPoint, tall: CGFloat, starts: TimeInterval, ends: TimeInterval, beats: [TimeInterval])
        case cross(at: CGPoint, starts: TimeInterval, ends: TimeInterval)
        /// A booster's own magic, and a meteor's fire: they follow what they are given.
        case charm(on: SKNode, side: CGFloat, look: FlowLook, ends: TimeInterval)
        case comet(on: SKNode, goal: CGPoint, size: CGFloat, starts: TimeInterval, ends: TimeInterval)
        case love(at: CGPoint, from: CGFloat, to: CGFloat, starts: TimeInterval, ends: TimeInterval, beats: [TimeInterval])
    }
    private(set) var physics = FlowPhysics()
    let front = SKNode(), back = SKNode()
    var isCalm = false
    /// Lifts light over the booster it circles, which stands at 9 in the layer of the effects.
    private static let near: CGFloat = 5
    private var frame = CGRect.zero, cell: CGFloat = 1, streaks: [SKSpriteNode] = [], pictures: [String: [SKSpriteNode]] = [:], used: [String: Int] = [:], followed: [(node: SKNode, anchor: FlowAnchor, until: Double)] = []
    static let tints: [UIColor] = JewelSwarm.hues + [(1, 0.80, 0.30), (1, 0.97, 0.88), (1, 0.36, 0.72)].map { UIColor(red: $0.0, green: $0.1, blue: $0.2, alpha: 1) }
    static let art = ["Arc1", "Arc2", "BeamGold", "BeamViolet", "Burst1", "Burst2", "Burst3", "Burst4", "Burst5", "Disc", "Fan", "Flare1", "Flare2", "Gem1", "Gem2", "Gem3", "Gem4", "Gem5", "Ground1", "Ground2", "Heart1", "Heart2", "HeartBurst", "HeartGlow", "HeartRing",
                      "Oval1", "Oval2", "PillarBlue", "PillarGold", "PillarGreen", "PillarViolet", "Ribbon1", "Ribbon2", "Ribbon3", "Ribbon4", "Ring1", "Ring2", "Ring3", "Ring4", "Shard", "Sparkle1", "Sparkle2", "SpikeGold", "SpikeViolet", "StarBurst", "Wing"].map { "Sheet" + $0 }

    func setBounds(_ rect: CGRect, cell: CGFloat) { frame = rect; self.cell = max(1, cell); physics.width = Double(rect.width / self.cell) }
    func clear() { physics.clear(); followed.removeAll(); show() }
    private func spot(_ place: CGPoint) -> SIMD2<Double> { [Double((place.x - frame.minX) / cell), Double((place.y - frame.minY) / cell)] }

    func play(_ request: Request) {
        guard !isCalm else { return }
        let now = physics.clock, crowded = physics.count > 500, thin = (PowerSaving.enabled ? 0.5 : 1) * (crowded ? 0.5 : 1)
        switch request {
        case .storm(let eye, let reach, let starts, let ends, let grand):
            physics.shows.append(.storm(eye: spot(eye), reach: Double(reach / cell), starts: now + starts, ends: now + ends, grand: grand, thin: thin))
            throwSparks(at: spot(eye), after: ends, count: grand ? 70 : 30, speed: 10...(grand ? 34 : 22), hues: Array(0..<7), heart: false, thin: thin)
        case .heart(let at, let side, let starts, let ends, let beats, let wings):
            let middle = spot(at)
            physics.shows.append(.heart(middle: middle, side: Double(side / cell), starts: now + starts, ends: now + ends, beats: beats.map { now + $0 }, hasWings: wings, thin: thin))
            for (index, beat) in beats.enumerated() { throwSparks(at: middle, after: beat, count: 44 + 10 * index, speed: 9...(15 + 3 * Double(index)), hues: [7, 9, 8], heart: true, thin: thin) }
            throwSparks(at: middle, after: ends, count: 60, speed: 8...30, hues: [7, 9, 0, 8], heart: false, thin: thin)
        case .surge(let foot, let tall, let starts, let ends, let beats):
            physics.shows.append(.surge(foot: spot(foot), tall: Double(tall / cell), starts: now + starts, ends: now + ends, beats: beats.map { now + $0 }, thin: thin))
            throwSparks(at: spot(CGPoint(x: foot.x, y: foot.y + tall * 0.5)), after: ends, count: 64, speed: 9...30, hues: [7, 8, 7, 5, 4, 3], heart: false, thin: thin)
        case .cross(let at, let starts, let ends):
            let middle = spot(at), wide = Double(frame.width / cell), high = Double(frame.height / cell)
            physics.shows.append(.cross(middle: middle, arms: [wide - middle.x, high - middle.y, middle.x, middle.y], starts: now + starts, ends: now + ends, thin: thin))
            throwSparks(at: middle, after: ends, count: 60, speed: 9...30, hues: [7, 8, 9, 5], heart: false, thin: thin)
        case .charm(let node, let side, let look, let ends):
            let anchor = follow(node, until: now + ends)
            physics.shows.append(.charm(on: anchor, side: Double(side / cell), look: look, starts: now, ends: now + ends, thin: thin))
            throwSparks(at: spot(node.position), on: anchor, after: ends, count: 46, speed: 8...26, hues: look.hues, heart: false, thin: thin)
        case .comet(let node, let goal, let size, let starts, let ends):
            physics.shows.append(.comet(on: follow(node, until: now + ends), goal: spot(goal), size: Double(size / cell), starts: now + starts, ends: now + ends, thin: thin * 0.8))
            throwSparks(at: spot(goal), after: ends, count: 30, speed: 8...24, hues: [7, 8, 1, 9], heart: false, thin: thin)
        case .love(let at, let from, let to, let starts, let ends, let beats):
            physics.shows.append(.love(middle: spot(at), from: Double(from / cell), to: Double(to / cell), starts: now + starts, ends: now + ends, beats: beats.map { now + $0 }, thin: thin))
            throwSparks(at: spot(at), after: ends - 0.04, count: 50, speed: 9...22, hues: [9, 7, 8], heart: true, thin: thin)
        }
    }

    /// A wave of loose light: round, or in the shape of a heart that keeps its shape while it grows.
    private func throwSparks(at place: SIMD2<Double>, on anchor: FlowAnchor? = nil, after delay: Double, count: Int, speed: ClosedRange<Double>, hues: [Int], heart: Bool, thin: Double) {
        let total = Int(Double(count) * thin)
        physics.pending.append((physics.clock + delay, { physics in
            let middle = anchor?.place(at: physics.clock) ?? place
            for index in 0..<total {
                let turn = (Double(index) + Double.random(in: 0...0.5)) / Double(total) * 2 * .pi, way = heart ? FlowPhysics.heart(turn) : FlowPhysics.round(turn), pace = heart ? speed.upperBound * Double.random(in: 0.94...1.04) : Double.random(in: speed)
                physics.sparks.append(.init(place: middle + way * 0.4, speed: way * pace, hue: hues[index % hues.count], size: Double.random(in: 0.20...0.42), born: physics.clock, dies: physics.clock + Double.random(in: 0.38...0.80), drag: heart ? 2.6 : 3.0))
            }
        }))
    }

    private func follow(_ node: SKNode, until: Double) -> FlowAnchor {
        let anchor = FlowAnchor(spot(node.position), at: physics.clock)
        followed.append((node, anchor, until))
        return anchor
    }

    func advance(_ elapsed: TimeInterval) {
        for item in followed where item.node.parent != nil { item.anchor.note(spot(item.node.position), at: physics.clock + elapsed) }
        followed.removeAll { physics.clock > $0.until }
        physics.advance(elapsed)
        guard physics.count > 0 || !used.isEmpty else { return }
        show()
    }

    private func take(_ art: String, beneath: Bool, additive: Bool) -> SKSpriteNode {
        let index = used[art, default: 0]
        used[art] = index + 1
        if index >= pictures[art, default: []].count { pictures[art, default: []].append(SKSpriteNode(texture: RealmArt.texture(art))) }
        let node = pictures[art]![index], layer = beneath ? back : front
        if node.parent !== layer { node.removeFromParent(); layer.addChild(node) }
        node.isHidden = false
        node.blendMode = additive ? .add : .alpha
        return node
    }
    private func streak(at place: SIMD2<Double>, speed: SIMD2<Double>, size: Double, light: Double, hue: Int, beneath: Bool, near: Bool = false) {
        guard light > 0.02, size > 0.02 else { return }
        let node = take("BloomMote", beneath: beneath, additive: true), pace = CGFloat((speed * speed).sum().squareRoot()), heading = CGFloat(atan2(speed.y, speed.x)), wide = CGFloat(size) * cell * 0.92, long = min(cell * 1.7, pace * cell * 0.038)
        node.size = CGSize(width: wide + long, height: wide)
        node.zRotation = heading
        node.position = CGPoint(x: frame.minX + CGFloat(place.x) * cell - cos(heading) * long * 0.4, y: frame.minY + CGFloat(place.y) * cell - sin(heading) * long * 0.4)
        node.color = Self.tints[hue % Self.tints.count]
        node.colorBlendFactor = 1
        node.alpha = CGFloat(min(1, light)) * 0.72
        node.zPosition = beneath ? 0.7 : near ? 1.2 + Self.near : 1.2
    }

    private func show() {
        let before = used
        used.removeAll(keepingCapacity: true)
        let now = physics.clock
        for show in physics.shows where now >= show.starts { for grain in show.grains where grain.light > 0.02 {
            guard let art = grain.art else { streak(at: grain.place, speed: grain.speed, size: grain.size, light: grain.light, hue: grain.hue, beneath: grain.isBeneath, near: grain.isNear); continue }
            let node = take(art, beneath: grain.isBeneath, additive: false), source = RealmArt.texture(art).size(), longest = max(source.width, source.height, 1), side = CGFloat(grain.size) * cell
            node.size = CGSize(width: side * source.width / longest * (source.width < source.height ? CGFloat(grain.stretch) : 1), height: side * source.height / longest * (source.width < source.height ? 1 : CGFloat(grain.stretch)))
            node.xScale = grain.isMirrored ? -1 : 1
            node.zRotation = CGFloat(grain.turn)
            node.position = CGPoint(x: frame.minX + CGFloat(grain.place.x) * cell, y: frame.minY + CGFloat(grain.place.y) * cell)
            node.alpha = CGFloat(min(1, max(0, grain.light)))
            node.zPosition = (grain.isSolid ? 1 : grain.isFixed ? -0.2 : 0.5) + (grain.isNear ? Self.near : 0)
        } }
        for spark in physics.sparks where now >= spark.born { streak(at: spark.place, speed: spark.speed, size: spark.size, light: min(1, (spark.dies - now) / 0.25), hue: spark.hue, beneath: false) }
        for (art, count) in before { let now = used[art, default: 0]; if now < count { for index in now..<count { pictures[art]![index].isHidden = true } } }
    }
}
