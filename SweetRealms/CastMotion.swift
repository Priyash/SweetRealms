import CoreGraphics
import Foundation

/// What happens in the air at a certain moment of a doing.
enum CastBeat: Equatable { case gather, trail, strike, dust, pop, shine }

/// The acting. Every doing is one line of movement: it winds up, acts, overshoots, follows through and comes back to rest.
/// All of it is numbers over time, so nothing jumps and everything can be tested.
enum CastMotion {
    /// The idle loop comes back to where it began after this long.
    static let round: CGFloat = 4
    private static let turn = 2 * CGFloat.pi / round

    // MARK: Curves

    static func smooth(_ share: CGFloat) -> CGFloat { let u = min(1, max(0, share)); return u * u * (3 - 2 * u) }
    private static func out(_ share: CGFloat) -> CGFloat { let u = 1 - min(1, max(0, share)); return 1 - u * u * u }
    /// Runs to 1, past it, and settles there.
    static func spring(_ time: CGFloat, _ speed: CGFloat, _ calm: CGFloat) -> CGFloat { time <= 0 ? 0 : 1 - exp(-calm * time) * cos(2 * .pi * speed * time) }
    /// A knock that rings out.
    static func ring(_ time: CGFloat, _ speed: CGFloat, _ calm: CGFloat) -> CGFloat { time <= 0 ? 0 : exp(-calm * time) * sin(2 * .pi * speed * time) }
    private static func bump(_ time: CGFloat, _ length: CGFloat) -> CGFloat { time <= 0 || time >= length ? 0 : sin(time / length * .pi) }

    // MARK: The six stages

    /// When the stages of a doing begin.
    struct Stages: Equatable { let act, strike, back, end: CGFloat }
    static func stages(_ member: CastMember, _ act: CastMember.Act, _ length: CGFloat) -> Stages {
        // For good: there is no end to come back from.
        guard length > 0 else { return Stages(act: 0, strike: .infinity, back: .infinity, end: .infinity) }
        let pace = member.temper.pace, short = min(1, length / 2.4)
        switch act {
        case .magic: return Stages(act: 0.40 * pace * short, strike: max(0.55, length - 1.30 * pace * short), back: length - 0.55 * pace * short, end: length)
        case .cheer: return Stages(act: 0.30 * pace * short, strike: 0.30 * pace * short, back: length - 0.50 * pace * short, end: length)
        case .laugh: return Stages(act: 0.24 * pace, strike: 0.24 * pace, back: length - 0.45 * pace, end: length)
        default: return Stages(act: 0, strike: 0, back: length, end: length)
        }
    }

    /// The painting that is worn at this moment. The change always falls into the quickest part of the movement.
    static func pose(_ member: CastMember, _ act: CastMember.Act, _ t: CGFloat, _ length: CGFloat) -> String {
        let idle = member.art + "Idle", full = member.pose(for: act)
        guard length > 0 else { return full }
        let at = stages(member, act, length)
        switch act {
        case .magic, .laugh: return t < at.act || t >= at.back ? idle : full
        case .cheer:
            if t < at.act || t >= at.back { return idle }
            return member == .spark && t < at.act + hop(member) * 0.30 ? "SparkLeap" : full
        default: return full
        }
    }

    static func beats(_ member: CastMember, _ act: CastMember.Act, _ length: CGFloat) -> [(CGFloat, CastBeat)] {
        guard length > 0 else { return [] }
        let at = stages(member, act, length)
        switch act {
        case .magic: return [(at.act * 0.45, .gather), (at.act + 0.05, .trail), (at.strike, .strike)]
        case .cheer:
            var all: [(CGFloat, CastBeat)] = [(at.act, .trail), (at.act + 0.02, .dust), (at.act + hop(member) * 0.34, .pop)]
            guard member.beats == 0 else { return all + [(at.act + 1.3, .shine)] }
            var next = at.act + hop(member)
            while next < at.back - 0.1 { all += [(next - hop(member) * 0.30, .dust), (next + hop(member) * 0.30, .shine)]; next += hop(member) }
            return all
        case .laugh: return [(at.act + 0.22, .dust), (at.act + 0.5, .shine), (at.act + 1.2, .shine)]
        case .leap: return [(0, .trail), (0, .dust)]
        case .land: return [(0.02, .dust)]
        default: return []
        }
    }

    /// One jump, from ground to ground, with the landing.
    static func hop(_ member: CastMember) -> CGFloat { 0.74 * member.temper.pace }

    // MARK: Holds

    /// How it holds itself `t` seconds into a doing that takes `length` (0: for good). `clock` runs on for ever.
    static func hold(_ member: CastMember, _ act: CastMember.Act, _ t: CGFloat, _ length: CGFloat, clock: CGFloat, flies: Bool) -> CastHold {
        var now = posed(member, act, t, length, clock: clock, flies: flies)
        guard act != .idle, act != .sleep else { return now }
        // A body needs a few hundredths of a second to go from flat to long, or it would snap.
        for step in 1...3 {
            let late = CGFloat(step) * 0.0167
            now.squash += posed(member, act, max(0, t - late), length, clock: clock - late, flies: flies).squash
        }
        now.squash /= 4
        return now
    }
    private static func posed(_ member: CastMember, _ act: CastMember.Act, _ t: CGFloat, _ length: CGFloat, clock: CGFloat, flies: Bool) -> CastHold {
        let give = member.temper.spring
        switch act {
        case .idle: return idle(member, clock)
        case .sleep:
            var hold = idle(member, clock)
            hold = CastHold(squash: 0.022 * sin(turn * 1 * clock), tilt: -0.05 + 0.012 * sin(turn * clock), breath: 1.6 * sin(turn * clock), ears: -0.10, tail: hold.tail * 0.4, blink: 1)
            return hold
        case .magic: return magic(member, t, length, clock)
        case .cheer: return member.beats > 0 ? flight(member, t, length, clock) : cheer(member, t, length, clock)
        case .laugh: return member == .spark ? laugh(member, t, length, clock) : posed(member, .cheer, t, length, clock: clock, flies: flies)
        case .surprised:
            let up = bump(t, 0.34), k = spring(t, 2.2, 5)
            return CastHold(lift: 0.10 * up * member.temper.jump, squash: 0.16 * give * ring(t, 1.9, 5) - 0.10 * give * bump(t - 0.32, 0.18), lean: -0.03 * k, tilt: -0.05 * k, nod: 0.012 * k, look: 0.5 * k, breath: 1, ears: 0.30 * k, wings: 0.45 * k, tail: 0.35 * k, arms: 0.30 * k)
        case .worried:
            let shiver = sin(t * 41) * (0.5 + 0.5 * sin(t * 2.3))
            return CastHold(squash: -0.055 * give + 0.006 * sin(t * 5), lean: -0.025 + 0.004 * shiver, tilt: -0.055 + 0.006 * shiver, nod: -0.012, turn: 0.6 * sin(t * 1.5), look: -0.35, breath: sin(t * 5.4), ears: -0.42, wings: -0.35, tail: -0.35, arms: 0.10 + 0.03 * shiver, blink: 0.18)
        case .hurt:
            let knock = exp(-t * 5)
            return CastHold(across: 0.05 * ring(t, 5, 5), squash: -0.17 * give * ring(t, 2.6, 6), lean: -0.10 * knock * give + 0.05 * ring(t, 3.2, 5), tilt: 0.13 * ring(t, 3.6, 4.5), breath: 1, ears: -0.45 * knock, wings: 0.5 * ring(t, 3, 4), tail: 0.5 * ring(t, 2, 4), arms: 0.35 * ring(t, 3, 4), blink: t < 0.5 || length - t > 0.15 ? 1 : 0, light: knock)
        case .crouch:
            let low = out(t / 0.22)
            return CastHold(squash: -0.09 * low + 0.010 * sin(t * 24) * low, lean: -0.015 * low, turn: 0.3, ears: -0.10 * low, wings: -0.25 * low, tail: 0.42 * sin(t * 17) * low)
        case .leap:
            guard length > 0 else { return flight(member, t + 1, 0, clock) }
            let u = min(1, t / length)
            return CastHold(lift: 4 * 0.42 * u * (1 - u), across: 0.10 * (u - 0.5), squash: 0.14 * cos(u * .pi) * (u < 0.5 ? 1 : 0.5), roll: 0.16 - 0.34 * u, ears: -0.25 + 0.4 * u, wings: 0.45 * sin(u * 5 * .pi), tail: 0.35 - 0.7 * u, light: 0.35)
        case .land: return CastHold(across: 0.05 * (1 - smooth(t / 0.4)), squash: -0.20 * exp(-t * 7) + 0.07 * ring(t, 2.8, 7), ears: 0.25 * ring(t, 3, 5), wings: 0.4 * exp(-t * 5), tail: 0.4 * ring(t, 2.4, 4))
        }
    }

    /// Breathing, looking about, blinking, shifting the weight, a light float. Every wave fits the round, so it loops.
    private static func idle(_ member: CastMember, _ t: CGFloat) -> CastHold {
        let w = turn, u = (t / round - (t / round).rounded(.down)) * round, give = member.temper.spring
        func shut(_ at: CGFloat, _ long: CGFloat = 0.20) -> CGFloat { u > at && u < at + long ? min(1, 2.2 * sin((u - at) / long * .pi)) : 0 }
        // The breath draws in quicker than it lets go.
        let breath = sin(2 * w * t + 0.35 * sin(2 * w * t))
        var hold = CastHold()
        hold.breath = 1.15 * breath
        hold.squash = 0.013 * give * sin(2 * w * t - 0.4)
        hold.lift = member.temper.floats * (1 + sin(w * t - 0.6))
        hold.lean = 0.018 * sin(w * t - 0.3)
        hold.sway = 0.010 * sin(w * t + 0.5)
        hold.tilt = 0.038 * sin(w * t + 0.9) + 0.012 * sin(3 * w * t)
        hold.turn = 0.85 * sin(w * t + 1.5) + 0.25 * sin(2 * w * t)
        hold.look = 0.45 * sin(w * t + 0.2) + 0.15 * breath
        hold.nod = 0.004 * breath
        hold.ears = 0.05 * sin(w * t + 1) + 0.30 * bump(u - 0.55, 0.16) - 0.20 * bump(u - 0.75, 0.16)
        hold.wings = member.beats > 0 && !member.isBird ? 0.10 * sin(2 * w * t) + 0.05 * sin(6 * w * t) : 0.13 * sin(2 * w * t - 0.5)
        hold.tail = 0.16 * sin(w * t) + 0.05 * sin(3 * w * t)
        hold.arms = 0.035 * sin(2 * w * t - 0.8)
        if member == .petal { hold.wings = 0.24 * sin(12 * w * t); hold.lift += 0.006 * sin(12 * w * t) }
        hold.blink = max(shut(1.35), shut(3.05), shut(3.30, 0.16))
        return hold
    }

    /// Anticipation, action, impact, recovery.
    private static func magic(_ member: CastMember, _ t: CGFloat, _ length: CGFloat, _ clock: CGFloat) -> CastHold {
        let give = member.temper.spring, at = stages(member, .magic, length), rest = idle(member, clock)
        // Down and back, slower and slower, with a little shiver at the bottom.
        let low = out(t / max(0.01, at.act * 0.80)), shiver = low * 0.006 * sin(t * 46)
        let wound = CastHold(squash: -0.17 * give * low + shiver, lean: -0.055 * low, sway: -0.035 * low, tilt: -0.075 * low, nod: -0.018 * low, look: -0.5 * low, breath: 1.4 * low, ears: -0.38 * low, wings: -0.26 * low, tail: 0.45 * low, arms: -0.22 * low, blink: 0.62 * smooth((low - 0.35) / 0.4), light: 0.25 * low)
        if t < at.act { return rest.mixed(wound, smooth(t / (at.act * 0.35))) }
        // Out: past the pose, back, and into it. The charge grows.
        let r = t - at.act, k = spring(r, 2.1, 5.6), charge = smooth(r / max(0.2, at.strike - at.act))
        var hold = CastHold(squash: -0.17 * give * (1 - k) + 0.05 * give * ring(r, 2.6, 5), lean: -0.055 + 0.085 * k, sway: -0.035 + 0.050 * k, tilt: -0.075 + 0.125 * k, nod: -0.018 + 0.024 * k, look: -0.5 + 0.9 * k, breath: 1, ears: -0.38 + 0.55 * k, wings: -0.26 + 0.61 * k, tail: 0.45 - 0.65 * k, arms: -0.22 + 0.34 * k)
        hold.lift = 0.10 * give * bump(r, 0.30) + member.temper.floats * 2 * smooth(r / 0.6)
        let calm = smooth((r - 0.35) / 0.4)
        hold.squash += calm * 0.016 * give * sin(r * 5.6)
        hold.lean += calm * 0.016 * sin(r * 3.4)
        hold.tilt += calm * 0.040 * sin(r * 3.4 - 0.5)
        hold.turn = calm * 0.7 * sin(r * 2.6)
        hold.arms += calm * 0.17 * sin(r * 5.2)
        hold.wings += calm * (0.10 * sin(r * 13) + 0.10 * sin(r * 5.2))
        hold.tail += calm * 0.22 * sin(r * 4.1)
        hold.light = 0.25 + 0.45 * charge + 0.06 * sin(r * 21) * charge
        if member.breathesFire {
            // Breathing fire shakes the whole dragon.
            hold.lean += 0.007 * sin(r * 39) * calm
            hold.squash += 0.008 * sin(r * 47) * calm
            hold.wings += 0.12 * sin(r * 9) * calm
        }
        // A short drawing back, then everything at once.
        let x = t - at.strike, draw = bump(x + 0.16, 0.20)
        hold.squash -= 0.10 * give * draw
        hold.lean -= 0.040 * draw
        hold.arms -= 0.30 * draw
        if x > 0 {
            hold.squash += 0.21 * give * exp(-6.5 * x) * cos(2 * .pi * 2.4 * x)
            hold.lean += 0.055 * exp(-5 * x) * cos(2 * .pi * 1.9 * x)
            hold.across = -0.030 * give * bump(x, 0.34)
            hold.lift += 0.075 * give * bump(x, 0.30)
            hold.tilt += 0.07 * ring(x, 2.2, 5)
            hold.arms += 0.40 * exp(-5 * x)
            hold.ears -= 0.55 * exp(-5 * x)
            hold.wings += 0.75 * exp(-4.2 * x)
            hold.tail += 0.55 * ring(x, 1.6, 3.2)
            hold.light = max(exp(-2.6 * x), 0.7 * (1 - smooth(x / 0.6)))
        }
        return home(hold, rest, t - at.back, at.end - at.back, give)
    }

    /// Back to the idle pose: a soft landing in itself, a little too low, and up again.
    private static func home(_ hold: CastHold, _ rest: CastHold, _ t: CGFloat, _ length: CGFloat, _ give: CGFloat) -> CastHold {
        guard t > -0.10 else { return hold }
        var back = hold.mixed(rest, smooth((t + 0.10) / (length * 0.75 + 0.10)))
        let u = max(0, t)
        back.squash -= 0.095 * give * bump(u, length * 0.62)
        back.squash += 0.030 * give * bump(u - length * 0.58, length * 0.42)
        back.tilt -= 0.035 * bump(u, length * 0.7)
        back.blink = max(back.blink, min(1, 1.6 * bump(u, length * 0.55)))
        return back
    }

    /// Jumps for joy. Each jump is thrown and falls as a thing with weight does, and the landing gives.
    private static func cheer(_ member: CastMember, _ t: CGFloat, _ length: CGFloat, _ clock: CGFloat) -> CastHold {
        let give = member.temper.spring, jump = member.temper.jump, at = stages(member, .cheer, length), rest = idle(member, clock)
        let low = out(t / max(0.01, at.act * 0.75))
        let wound = CastHold(squash: -0.21 * give * low, lean: -0.020 * low, tilt: -0.05 * low, nod: -0.015 * low, look: -0.35 * low, breath: 1 * low, ears: -0.32 * low, wings: -0.26 * low, tail: 0.45 * low, arms: -0.25 * low, blink: 0.4 * low)
        if t < at.act { return rest.mixed(wound, smooth(t / (at.act * 0.35))) }
        let span = hop(member), r = t - at.act, count = Int(r / span), into = r - CGFloat(count) * span, air = span * 0.70, side: CGFloat = count % 2 == 0 ? 1 : -1
        let high: CGFloat = [0.40, 0.27, 0.32, 0.24][count % 4] * jump
        var hold = CastHold(breath: 1)
        if into < air {
            let u = into / air
            hold.lift = 4 * high * u * (1 - u)
            // Long on the way up and on the way down, round at the top.
            hold.squash = give * (0.17 * pow(1 - u, 3) - 0.045 * sin(u * .pi) + 0.10 * pow(u, 4))
            hold.roll = side * 0.10 * sin(u * .pi) * (count == 0 ? 0.6 : 1)
            hold.tilt = side * (0.11 * sin(u * .pi) + 0.03)
            hold.arms = 0.30 * sin(u * 3 * .pi) + 0.10
            hold.wings = 0.55 * sin(u * 4 * .pi + 0.6)
            hold.tail = 0.45 - 0.9 * u
            hold.ears = -0.30 + 0.65 * u
        } else {
            let v = (into - air) / (span - air)
            hold.squash = -0.23 * give * sin(v * .pi) * (1 - 0.25 * v)
            hold.lean = side * 0.03 * sin(v * .pi)
            hold.tilt = side * 0.03 * cos(v * .pi)
            hold.nod = -0.020 * sin(v * .pi)
            hold.arms = -0.15 * sin(v * .pi)
            hold.wings = 0.25 * sin(v * .pi)
            hold.tail = -0.45 * sin(v * .pi)
            hold.ears = 0.30 * sin(v * .pi)
        }
        hold.light = 0.30
        // The last jump ends in the coming home: never leave it hanging in the air.
        let whole = length > 0 ? max(1, Int(((at.back - at.act) / span).rounded(.down))) : .max
        if whole < .max, CGFloat(whole) * span < r {
            hold = CastHold(squash: 0.05 * give * ring(r - CGFloat(whole) * span, 2.5, 5), breath: 1, tail: 0.3 * sin(r * 7), arms: 0.22 * sin(r * 11))
            hold.tilt = 0.06 * sin(r * 5.5)
        }
        return home(hold, rest, t - at.back, at.end - at.back, give)
    }

    /// On the wing: each beat lifts, each upstroke lets it sink a little.
    private static func flight(_ member: CastMember, _ t: CGFloat, _ length: CGFloat, _ clock: CGFloat) -> CastHold {
        let give = member.temper.spring, rest = idle(member, clock), at = length > 0 ? stages(member, .cheer, length) : Stages(act: 0, strike: 0, back: .infinity, end: .infinity)
        let low = out(t / max(0.01, at.act * 0.75))
        let wound = CastHold(squash: -0.20 * give * low, tilt: -0.05 * low, nod: -0.012 * low, ears: -0.2 * low, wings: 0.55 * low, tail: 0.3 * low, arms: (member.isBird ? 0.45 : -0.2) * low, blink: 0.3 * low)
        if length > 0, t < at.act { return rest.mixed(wound, smooth(t / (at.act * 0.35))) }
        let r = t - at.act, beat = 2 * .pi * member.beats * r, up = smooth(r / 0.45), stroke = member == .petal ? CGFloat(0.42) : 0.55
        // Down quickly, up slowly.
        let wing = sin(beat + 0.45 * sin(beat))
        var hold = CastHold(breath: 1)
        hold.wings = stroke * wing + 0.05
        hold.arms = member.isBird ? stroke * wing + 0.05 : 0.14 * sin(r * 6)
        let base = length > 0 ? 0.22 * member.temper.jump : 0.06
        hold.lift = up * (base + 0.055 * sin(r * 3.1)) - 0.020 * sin(beat + 0.9) + 0.05 * ring(r, 1.3, 3.5)
        hold.across = up * (length > 0 ? 0.075 : 0.03) * sin(r * 2.5)
        hold.squash = 0.15 * give * exp(-6 * r) - 0.020 * give * wing
        hold.roll = up * -0.10 * cos(r * 2.5) * (length > 0 ? 1 : 0.5)
        hold.tilt = up * 0.07 * sin(r * 2.5 + 0.6)
        hold.turn = 0.6 * sin(r * 1.7)
        hold.tail = -0.25 * wing + 0.15 * sin(r * 2.5)
        hold.ears = -0.20 * exp(-3 * r) + 0.06 * sin(beat)
        hold.light = 0.25
        guard length > 0 else { return hold }
        // Sinks, and touches down.
        let down = t - at.back
        hold.lift *= 1 - smooth((down + 0.30) / 0.34)
        hold.across *= 1 - smooth((down + 0.30) / 0.40)
        return home(hold, rest, down, at.end - at.back, give)
    }

    /// Drops on its back and shakes with laughter.
    private static func laugh(_ member: CastMember, _ t: CGFloat, _ length: CGFloat, _ clock: CGFloat) -> CastHold {
        let at = stages(member, .laugh, length), rest = idle(member, clock), low = out(t / (at.act * 0.8))
        let wound = CastHold(squash: -0.18 * low, tilt: -0.06 * low, ears: -0.25 * low, wings: -0.3 * low, tail: 0.4 * low, blink: 0.5 * low)
        if t < at.act { return rest.mixed(wound, smooth(t / (at.act * 0.35))) }
        let r = t - at.act, down = r - 0.30, fits = max(0, sin(r * 2.1 + 0.3)), giggle = sin(2 * .pi * 5.2 * r) * (0.35 + 0.65 * fits)
        var hold = CastHold(lift: 0.20 * bump(r, 0.30), squash: 0.14 * exp(-9 * r), breath: 1)
        if down > 0 {
            let ease = smooth(down / 0.25)
            hold.squash = -0.20 * exp(-8 * down) * cos(2 * .pi * 2.6 * down) + 0.030 * giggle * ease
            hold.roll = ease * (0.10 * sin(r * 5.1) + 0.012 * giggle)
            hold.tilt = ease * (0.07 * sin(r * 5.1 + 0.8) + 0.022 * giggle)
            hold.arms = ease * (0.30 * sin(r * 10.2) + 0.06 * giggle)
            hold.tail = ease * 0.40 * sin(r * 6.3)
            hold.ears = ease * (0.14 * giggle)
            hold.wings = ease * 0.22 * sin(r * 12)
        }
        hold.lift += 0.16 * bump(t - at.back + 0.20, 0.34)
        return home(hold, rest, t - at.back, at.end - at.back, 1)
    }

    // MARK: What the bones want

    /// The wish of a bone's three links, one a little after the other.
    static func wants(_ name: String, _ member: CastMember, root: CGPoint, tip: CGPoint, hold: CastHold, act: CastMember.Act, clock: CGFloat) -> [CGFloat] {
        // Up is left for what points left, and right for what points right.
        let up: CGFloat = tip.x < root.x ? -1 : 1, w = turn, lively: CGFloat = act == .idle || act == .sleep ? 1 : 1.4, side = root.x < 0.05 ? CGFloat(0) : 1.3
        func wave(_ size: CGFloat, _ rounds: CGFloat, _ late: CGFloat, _ link: Int) -> CGFloat { size * sin(rounds * w * clock - CGFloat(link) * late + side) }
        func links(_ all: CGFloat, _ parts: [CGFloat], _ own: (Int) -> CGFloat) -> [CGFloat] { (0..<3).map { all * parts[$0] + own($0) } }
        switch name {
        case "Tail", "Tail2": return links(hold.tail * up * -1, [0.36, 0.32, 0.32]) { wave(0.075 * lively, 2, 1.1, $0) + wave(0.022, 5, 1.4, $0) }
        case "Wing", "WingR": return links(hold.wings * up, [0.50, 0.30, 0.20]) { wave(0.012, 3, 0.8, $0) }
        case "Wing2", "Wing3", "Wing4": return links(hold.wings * up * 0.75, [0.50, 0.30, 0.20]) { wave(0.018, 3, 0.8, $0) }
        case "ArmL", "ArmR": return links(hold.arms * up * (name == "ArmL" && !member.isBird ? -0.8 : 1), member.isBird ? [0.50, 0.30, 0.20] : [0.55, 0.30, 0.15]) { wave(0.008, 2, 0.6, $0) }
        case "Cloak", "Scarf": return links(0, [0, 0, 0]) { wave(0.090 * lively, 3, 1.3, $0) + wave(0.035, 7, 1.7, $0) }
        case "Hair", "Hair2": return links(0, [0, 0, 0]) { wave(0.048 * lively, 2, 1.1, $0) + wave(0.022, 5, 1.5, $0) }
        case "EarL", "EarR": return links(hold.ears * up, [0.5, 0.3, 0.2]) { wave(0.030, 2, 0.9, $0) }
        case "ear": return links(hold.ears * up, [0.6, 0.3, 0.1]) { wave(0.008, 3, 0.7, $0) }
        case "hat", "hair": return links(0, [0, 0, 0]) { wave(0.040 * lively, 2, 1.0, $0) }
        case "beard": return links(0, [0, 0, 0]) { wave(0.030 * lively, 2, 0.9, $0) }
        case "cloth": return links(0, [0, 0, 0]) { wave(0.045 * lively, 2, 1.2, $0) + wave(0.016, 5, 1.5, $0) }
        case "Gem": return links(0, [0, 0, 0]) { wave(0.012, 3, 0.5, $0) }
        default: return [0, 0, 0]
        }
    }
}
