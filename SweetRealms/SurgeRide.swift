import CoreGraphics
import GameCore

/// What the jewels do during a Prismatic Surge. The crystal shakes them loose, draws them up into rings that turn round
/// it, behind it and in front of it, and throws them out over the top when it breaks; from there they pour back down
/// their own columns. The jewels it has chosen swing up to its heart one by one and come out of it as power gems.
///
/// Only the picture moves: the board is the same before and after, but for the power gems the rules have planted.
/// Lengths are cells from the lower left corner of the board; times count from the start.
struct SurgeRide {
    /// The beat of the show, shared by the crystal, its sound of light and the jewels.
    struct Score {
        let beats: [Double], breaks: Double
        /// When the first column begins to pour.
        var pours: Double { breaks + 0.24 }
        init(chosen: Int) {
            beats = (0..<max(0, chosen)).map { 0.84 + Double($0) * 0.14 }
            breaks = 0.84 + Double(max(1, chosen) - 1) * 0.14 + 0.32
        }
        func pour(ofColumn column: Int) -> Double { pours + 0.028 * abs(Double(column) - Double(GameEngine.size - 1) / 2) }
    }

    struct Rider {
        let id: GemIdentity, home: SIMD2<Double>, exit: SIMD2<Double>
        /// Which beat turns it into a power gem.
        let beat: Int?
        var leaves = 0.0
        fileprivate var ring = 0, seat = 0.0
        fileprivate(set) var place: SIMD2<Double>, size = 1.0, turn = 0.0, light = 1.0, isNear = false, depth = 0.0
        fileprivate var speed = SIMD2<Double>(0, 0)

        init(id: GemIdentity, home: SIMD2<Double>, exit: SIMD2<Double>, beat: Int?) { self.id = id; self.home = home; self.exit = exit; self.beat = beat; place = home }

        fileprivate mutating func ride(to goal: SIMD2<Double>, pull: Double, _ h: Double) {
            speed += ((goal - place) * pull - speed * (2 * pull.squareRoot() * 0.72)) * h
            place += speed * h
        }
        fileprivate mutating func look(size: Double, turn: Double, light: Double, isNear: Bool, depth: Double) { self.size = size; self.turn = turn; self.light = light; self.isNear = isNear; self.depth = depth }
    }

    let score: Score, foot: SIMD2<Double>, tall: Double
    private(set) var riders: [Rider], clock = 0.0, born = 0
    var isOver: Bool { clock >= score.pours }
    /// The heart of the crystal, where jewels become power gems.
    var heart: SIMD2<Double> { foot + [0, tall * 0.55] }

    init(riders: [Rider], foot: SIMD2<Double>, tall: Double) {
        score = Score(chosen: riders.compactMap(\.beat).count)
        self.foot = foot
        self.tall = tall
        // The nearest are drawn in first and take the lowest ring.
        var line = riders.sorted { Self.far($0.home, foot) < Self.far($1.home, foot) }
        let rooms = [0.32, 0.28, 0.22, 0.18]
        var first = 0
        for (ring, room) in rooms.enumerated() {
            let last = ring == rooms.count - 1 ? line.count : min(line.count, first + Int((Double(line.count) * room).rounded()))
            for index in first..<max(first, last) {
                line[index].ring = ring
                line[index].seat = Double(index - first) / Double(max(1, last - first)) * 2 * .pi
                line[index].leaves = 0.12 + 0.048 * Self.far(line[index].home, foot)
            }
            first = max(first, last)
        }
        self.riders = line
    }

    private static func far(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double { let d = a - b; return (d * d).sum().squareRoot() }
    private static func smooth(_ x: Double) -> Double { let t = min(1, max(0, x)); return t * t * (3 - 2 * t) }

    /// Steps the simulation. Returns the jewels that became power gems just now.
    mutating func advance(_ elapsed: Double) -> [GemIdentity] {
        let dt = min(0.05, max(0, elapsed)), steps = max(1, Int((dt * 120).rounded(.up))), h = dt / Double(steps)
        for _ in 0..<steps {
            clock += h
            for index in riders.indices { move(&riders[index], h) }
        }
        var fresh: [GemIdentity] = []
        while born < score.beats.count, clock >= score.beats[born] {
            if let rider = riders.first(where: { $0.beat == born }) { fresh.append(rider.id) }
            born += 1
        }
        return fresh
    }

    private func move(_ rider: inout Rider, _ h: Double) {
        let t = clock
        guard t >= rider.leaves else {
            // It begins to shake before it lets go.
            let shake = 0.07 * Self.smooth(t / rider.leaves), phase = rider.home.x * 5 + rider.home.y * 3
            rider.ride(to: rider.home + SIMD2(sin(t * 61 + phase), cos(t * 53 + phase)) * shake, pull: 3000, h)
            rider.look(size: 1 + shake * 0.8, turn: sin(t * 47 + phase) * shake * 1.6, light: 1, isNear: false, depth: 0)
            return
        }
        if t >= score.breaks { return fly(&rider, t - score.breaks, h) }

        // Round the crystal: faster and faster, wide at the foot, narrow at the tip, one breath wider with each beat.
        let up = [0.10, 0.36, 0.62, 0.88][rider.ring], wide = [3.55, 3.15, 2.65, 2.05][rider.ring], open = Self.smooth((t - rider.leaves) / 0.34)
        var breath = 0.0
        for beat in score.beats where t > beat { breath += exp(-9 * (t - beat)) }
        let angle = rider.seat + Double(rider.ring) * 0.7 - 2.6 * t - 1.9 * t * t, out = wide * (1 + 0.13 * breath) * (1 - 0.30 * Self.smooth((t - score.breaks + 0.14) / 0.14))
        var goal = foot + SIMD2(cos(angle) * out, up * tall + sin(angle) * out * 0.26), depth = -sin(angle), size = 0.66 + 0.16 * depth
        if let beat = rider.beat {
            // The chosen swing in front, up to the heart, and stay there as power gems, larger than the rest.
            let at = score.beats[beat], comes = Self.smooth((t - at + 0.30) / 0.26), after = Self.smooth((t - at - 0.03) / 0.16)
            let turn = Double(beat) / Double(max(1, score.beats.count)) * 2 * .pi - t * 2.4, wreath = heart + SIMD2(cos(turn) * 1.45, sin(turn) * 1.05)
            goal += (heart - goal) * comes
            goal += (wreath - goal) * after
            size += (1.05 - size) * comes + 0.45 * exp(-10 * max(0, t - at)) * (t >= at ? 1 : 0)
            depth += (1.2 - depth) * comes
        }
        goal = rider.home + (goal - rider.home) * open
        size = 1 + (size - 1) * open
        rider.ride(to: goal, pull: 620, h)
        // It leans into its way.
        let lean = max(-0.7, min(0.7, -rider.speed.x * 0.045))
        rider.look(size: size, turn: lean, light: 1, isNear: depth > 0, depth: depth)
    }

    /// Thrown out: first away from the crystal, then up and over the edge of its own column.
    private func fly(_ rider: inout Rider, _ t: Double, _ h: Double) {
        let lasts = score.pours - score.breaks, x = min(1, t / lasts), way = rider.place - heart, reach = max(0.5, Self.far(rider.place, heart))
        rider.speed += way / reach * 95 * h * max(0, 1 - x * 2.4)
        rider.speed += (rider.exit - rider.place) * (30 + 900 * x * x) * h
        rider.speed *= max(0, 1 - (4 + 26 * x) * h)
        rider.place += rider.speed * h
        rider.look(size: rider.size + (0.62 - rider.size) * min(1, h * 12), turn: rider.turn + (rider.home.x < heart.x ? 9 : -9) * h, light: 1 - Self.smooth((x - 0.70) / 0.30), isNear: rider.isNear, depth: rider.depth)
    }
}
