import GameCore
import SpriteKit
import UIKit

/// Staged power-up and rare-reward sequences. Each has the same four beats —
/// gather, hold, release, settle — so big moments have time to be read, while
/// the cells themselves break exactly when the force reaches them.
extension BoardVFX {
    /// When and how each cell clears. The board simulation reads this directly, so
    /// a column starts to fall at the very moment the effect reaches it.
    struct PowerPlan {
        struct Hit { var time: TimeInterval; var style: ClearStyle }
        var hits: [GridPoint: Hit] = [:]
        /// When each firing power-up hands over from its jewel to its effect.
        var fuses: [GridPoint: TimeInterval] = [:]
        /// When the last effect leaves each column. Nothing new falls in before that.
        var holds: [Int: TimeInterval] = [:]
        /// When every fire has burnt out. Only then do the jewels above come down.
        var settles: TimeInterval = 0

        mutating func hit(_ point: GridPoint, at time: TimeInterval, _ style: ClearStyle) {
            holds[point.column] = max(holds[point.column] ?? 0, time)
            if let known = hits[point], known.time <= time { return }
            hits[point] = Hit(time: time, style: style)
        }

        func landings(of points: [GridPoint]) -> [(point: GridPoint, time: TimeInterval)] { points.compactMap { point in hits[point].map { (point, $0.time) } } }

        /// The whole board waits for the end of the show: first the power-up, then the fall.
        mutating func wait(for end: TimeInterval) {
            settles = max(end, hits.values.map(\.time).max() ?? 0)
            for column in 0..<GameEngine.size { holds[column] = max(holds[column] ?? 0, settles) }
        }
    }

    /// How long a power-up is seen, from its first spark until its light has gone.
    static func show(of power: GemPower) -> TimeInterval {
        switch power {
        case .none: return 0
        case .row, .column: return 0.96
        case .bomb: return 0.96
        case .star: return 1.02
        case .butterfly: return 0.40
        case .swirl, .prism: return 0.60
        case .heartlight: return 1.66
        }
    }

    /// `origins` are the gems the player set off. Every other power gem waits until the force of one before it arrives,
    /// so a chain runs through the board in the order it really happens.
    /// `wave` holds the cells another force is already clearing; power gems on them fire as it arrives.
    func activate(_ activations: [SpecialActivation], origins: Set<GridPoint> = [], targets: Set<GridPoint>, board: Board, wave: PowerPlan = PowerPlan()) -> PowerPlan {
        var plan = wave
        guard !reduceMotion else {
            for activation in activations.prefix(8) {
                flash("FXGlow", at: board.center(activation.point), tint: Self.gold, size: board.cell * 2, duration: 0.18, grow: 1.05)
            }
            for target in targets { plan.hit(target, at: 0.08, .match) }
            return plan
        }
        let shown = activations.filter { $0.power != .none }
        // Every power-up that fires is shown, however many there are.
        let led = shown.filter { origins.contains($0.point) }, leaders = led.isEmpty ? (wave.hits.isEmpty ? shown : []) : led
        let spacing = leaders.count > 8 ? 0.55 / Double(leaders.count) : leaders.count > 4 ? 0.09 : leaders.count == 2 && !led.isEmpty ? 0 : 0.16
        var starts: [TimeInterval?] = shown.map { activation in leaders.firstIndex { $0.point == activation.point && $0.power == activation.power }.map { Double($0) * spacing } }
        // Two gems that take whole colours: a storm lifts the board, carries it round and swallows it.
        let colours: [GemPower] = [.prism, .swirl], isStorm = led.count == 2 && led.allSatisfy { colours.contains($0.power) }
        var stormEnds = 0.0
        if isStorm { stormEnds = storm(led, targets: targets, board: board, plan: &plan) }
        var waiting = Set(shown.indices), latest = wave.hits.values.map(\.time).max() ?? 0, ends = 0.0
        while !waiting.isEmpty {
            // Whoever is reached first goes next. One that nothing reaches follows the last.
            for index in waiting where starts[index] == nil { starts[index] = plan.hits[shown[index].point]?.time }
            let index = waiting.min { (starts[$0] ?? .infinity, $0) < (starts[$1] ?? .infinity, $1) }!
            let activation = shown[index], delay = starts[index] ?? latest + 0.16
            waiting.remove(index)
            // A leader's time is fixed; a follower's may still move while others fire.
            for other in waiting where !leaders.contains(where: { $0.point == shown[other].point }) { starts[other] = nil }
            latest = max(latest, delay)
            ends = max(ends, delay + Self.show(of: activation.power))
            plan.fuses[activation.point] = delay
            if isStorm, led.contains(where: { $0.point == activation.point }) { ends = max(ends, stormEnds); continue }
            switch activation.power {
            case .none: break
            case .row: rocket(from: activation.point, horizontal: true, targets: targets, board: board, delay: delay, plan: &plan)
            case .column: rocket(from: activation.point, horizontal: false, targets: targets, board: board, delay: delay, plan: &plan)
            case .bomb: bomb(at: activation.point, targets: targets, board: board, delay: delay, plan: &plan)
            case .heartlight: heartlight(at: activation.point, targets: targets, board: board, delay: delay, plan: &plan)
            case .star: star(at: activation.point, targets: targets, board: board, delay: delay, plan: &plan)
            case .butterfly: butterflies(from: board.center(activation.point), to: activation.targets, cell: activation.point, board: board, delay: delay, plan: &plan)
            case .swirl: swirl(at: activation.point, targets: targets, board: board, delay: delay, plan: &plan)
            case .prism: prism(at: activation.point, targets: targets, board: board, delay: delay, plan: &plan)
            }
        }
        // Two blasts swapped together make one larger blast.
        let blasts: [GemPower] = [.bomb, .heartlight]
        if led.count == 2, led.allSatisfy({ blasts.contains($0.power) }) {
            let heavy = led.contains { $0.power == .heartlight }, middle = CGPoint(x: (board.center(led[0].point).x + board.center(led[1].point).x) / 2, y: (board.center(led[0].point).y + board.center(led[1].point).y) / 2)
            let bang = (heavy ? 1.08 : 0.46) + 0.10
            after(bang) { vfx in vfx.explode(at: middle, reach: heavy ? 2.1 : 1.6, board: board) }
            for target in targets where plan.hits[target] == nil {
                let spot = board.center(target), far = hypot(spot.x - middle.x, spot.y - middle.y) / board.cell
                guard far < (heavy ? 5.2 : 3.8) else { continue }
                plan.hit(target, at: bang + 0.035 * Double(far), .blast(middle))
            }
            ends = max(ends, bang + 0.62)
        }
        // Combined power-ups clear whole extra lines; show the force that does it.
        let size = GameEngine.size
        for line in 0..<size {
            let row = targets.filter { $0.row == line }, column = targets.filter { $0.column == line }
            for (cells, horizontal) in [(row, true), (column, false)] {
                let open = cells.filter { plan.hits[$0] == nil }
                guard cells.count >= size - 2, open.count >= 3, let near = shown.first?.point else { continue }
                let from = horizontal ? GridPoint(row: line, column: near.column) : GridPoint(row: near.row, column: line)
                sweep(from: board.center(from), cell: from, horizontal: horizontal, targets: cells, board: board, launch: 0.34, crossing: 0.46, plan: &plan)
            }
        }
        // Anything left (a line finished by the same swap, thorns) clears with its neighbours.
        for target in targets where plan.hits[target] == nil {
            let near = plan.hits.min { lhs, rhs in
                hypot(CGFloat(lhs.key.row - target.row), CGFloat(lhs.key.column - target.column)) < hypot(CGFloat(rhs.key.row - target.row), CGFloat(rhs.key.column - target.column))
            }
            plan.hit(target, at: (near?.value.time ?? 0.14) + 0.04, .match)
        }
        plan.wait(for: max(ends, (plan.hits.values.map(\.time).max() ?? 0) + 0.16))
        return plan
    }

    private func reach(_ a: GridPoint, _ b: GridPoint) -> CGFloat { hypot(CGFloat(a.row - b.row), CGFloat(a.column - b.column)) }

    /// Under the jewels and over the board, so that what is carried round can be seen on the whirl that carries it.
    static let beneath: CGFloat = -20.3

    // MARK: Rockets

    /// Shared by rockets and combined power-ups: a solid shaft tears both ways along a line.
    private func sweep(from origin: CGPoint, cell point: GridPoint, horizontal: Bool, targets: Set<GridPoint>, board: Board,
                       launch: TimeInterval, crossing: TimeInterval, plan: inout PowerPlan) {
        let travel = board.rect.width * 1.12
        for target in targets where horizontal ? target.row == point.row : target.column == point.column {
            let steps = horizontal ? target.column - point.column : point.row - target.row
            let direction = steps == 0 ? (horizontal ? CGFloat.random(in: 0...1) < 0.5 ? -1 : 1 : 1) : CGFloat(steps.signum())
            // The nose accelerates, so arrival time follows the square root of distance.
            let arrival = launch + crossing * Double((CGFloat(abs(steps)) * board.cell / travel).squareRoot())
            // The shaft needs a moment to close before anything may fall through it.
            plan.holds[target.column] = max(plan.holds[target.column] ?? 0, horizontal ? arrival + 0.10 : launch + crossing + 0.12)
            plan.hit(target, at: arrival, .sweep(horizontal ? CGVector(dx: direction, dy: 0) : CGVector(dx: 0, dy: direction)))
        }
        ray(from: origin, horizontal: horizontal, board: board, launch: launch, crossing: crossing)
        for direction in [CGFloat(-1), 1] {
            let unit = horizontal ? CGPoint(x: direction, y: 0) : CGPoint(x: 0, y: direction)
            let edge = horizontal ? (direction > 0 ? board.rect.maxX - origin.x : origin.x - board.rect.minX)
                                  : (direction > 0 ? board.rect.maxY - origin.y : origin.y - board.rect.minY)
            guard edge > board.cell * 0.2 else { continue }
            let end = CGPoint(x: origin.x + unit.x * edge, y: origin.y + unit.y * edge)
            let time = crossing * Double((edge / travel).squareRoot())
            lance(from: origin, to: end, tint: UIColor(red: 1, green: 0.62, blue: 0.14, alpha: 1), width: board.cell * 0.62,
                  delay: launch, extend: time, hold: 0.06, accelerates: true)
            // Where the shaft meets the frame it throws sparks and splinters of wood back.
            let back = atan2(-unit.y, -unit.x)
            debris.burst(.spark, at: end, count: 9, speed: 8...17, size: 0.35...0.7, aim: back, cone: 2.2, tint: Self.gold, delay: launch + time)
            debris.burst(.splinter, at: end, count: 3, speed: 5...11, size: 0.3...0.5, aim: back, cone: 1.8, lift: 3, delay: launch + time)
            debris.burst(.dust, at: end, count: 6, speed: 3...10, size: 0.4...0.8, aim: back, cone: 2, tint: Self.rose, delay: launch + time)
        }
    }

    /// A beam of light both ways along a line: it shoots out with the shaft, blazes, and thins to a thread.
    private func ray(from origin: CGPoint, horizontal: Bool, board: Board, launch: TimeInterval, crossing: TimeInterval) {
        for direction in [CGFloat(-1), 1] {
            let edge = horizontal ? (direction > 0 ? board.rect.maxX - origin.x : origin.x - board.rect.minX) : (direction > 0 ? board.rect.maxY - origin.y : origin.y - board.rect.minY)
            guard edge > board.cell * 0.2 else { continue }
            let time = crossing * Double((edge / (board.rect.width * 1.12)).squareRoot())
            for coat in 0..<2 {
                let beam = SKSpriteNode(texture: RealmArt.texture("BloomBeam"), size: CGSize(width: edge + board.cell * 0.35, height: board.cell * (coat == 0 ? 2.5 : 1.5)))
                beam.anchorPoint = CGPoint(x: 0, y: 0.5)
                beam.position = CGPoint(x: origin.x - (horizontal ? direction * board.cell * 0.15 : 0), y: origin.y - (horizontal ? 0 : direction * board.cell * 0.15))
                beam.zRotation = horizontal ? (direction > 0 ? 0 : .pi) : direction * .pi / 2
                beam.blendMode = coat == 0 ? .alpha : .add
                beam.zPosition = 6 + CGFloat(coat) * 0.1
                beam.xScale = 0.01
                beam.yScale = coat == 0 ? 0.6 : -0.5
                beam.alpha = 0
                layer.addChild(beam)
                let flicker = SKAction.sequence([.scaleY(to: coat == 0 ? 1.15 : -0.8, duration: 0.05), .scaleY(to: coat == 0 ? 0.9 : -1.1, duration: 0.05)])
                beam.run(.sequence([.wait(forDuration: launch), .fadeIn(withDuration: 0.02), easeIn(.scaleX(to: 1, duration: time)), .fadeAlpha(to: coat == 0 ? 1 : 0.45, duration: 0.04), .repeat(flicker, count: 2),
                                    .group([.scaleY(to: 0.05, duration: 0.26), .fadeOut(withDuration: 0.26)]), .removeFromParent()]))
            }
        }
        after(launch) { $0.flash("BloomBurst", at: origin, tint: .white, size: board.cell * 4.2, duration: 0.44, grow: 1.2, spin: 0.5) }
    }

    /// Two rockets lift, recoil and tear along the line, trailing sparks and coloured dust in a beam of light.
    private func rocket(from point: GridPoint, horizontal: Bool, targets: Set<GridPoint>, board: Board,
                        delay: TimeInterval, plan: inout PowerPlan) {
        let origin = board.center(point), launch = delay + 0.30, crossing = 0.52, travel = board.rect.width * 1.12
        sweep(from: origin, cell: point, horizontal: horizontal, targets: targets, board: board, launch: launch, crossing: crossing, plan: &plan)
        let name = horizontal ? "RocketRow" : "RocketVertical", art = RealmArt.texture(name).size()
        for direction in [CGFloat(-1), 1] {
            let unit = horizontal ? CGPoint(x: direction, y: 0) : CGPoint(x: 0, y: direction)
            let craft = sprite(name, at: origin, tint: nil, size: board.cell, additive: false)
            craft.size = CGSize(width: board.cell * 1.2 * art.width / max(1, art.height), height: board.cell * 1.2)
            craft.zPosition = 7
            craft.zRotation = atan2(unit.y, unit.x) - .pi / 2
            craft.alpha = 0
            craft.run(.sequence([
                .wait(forDuration: delay), .group([.fadeIn(withDuration: 0.05), easeOut(.scale(to: 1.35, duration: 0.14))]),
                .group([easeOut(.move(to: CGPoint(x: origin.x - unit.x * board.cell * 0.24, y: origin.y - unit.y * board.cell * 0.24), duration: 0.12)),
                        .scaleX(to: 1.55, duration: 0.12), .scaleY(to: 1.10, duration: 0.12)]),
                .wait(forDuration: 0.04),
                .group([easeIn(.move(to: CGPoint(x: origin.x + unit.x * travel, y: origin.y + unit.y * travel), duration: crossing)),
                        .scaleX(to: 1.15, duration: 0.10), .scaleY(to: 1.5, duration: 0.10)]), .removeFromParent()
            ]))
            // Exhaust is thrown from wherever the rocket really is at that moment.
            for step in 0..<7 {
                let share = CGFloat(step) / 7, distance = travel * share * share
                let spot = CGPoint(x: origin.x + unit.x * (distance - board.cell * 0.4), y: origin.y + unit.y * (distance - board.cell * 0.4))
                guard board.rect.insetBy(dx: -4, dy: -4).contains(spot) else { continue }
                let time = launch + crossing * Double(share), back = atan2(-unit.y, -unit.x)
                debris.burst(.dust, at: spot, count: 3, speed: 2...6, size: 0.4...0.8, aim: back, cone: 1.4, tint: step.isMultiple(of: 2) ? Self.rose : Self.gold, delay: time)
                debris.burst(.spark, at: spot, count: 2, speed: 7...14, size: 0.3...0.6, aim: back, cone: 0.9, tint: Self.gold, delay: time)
            }
        }
        after(launch) { vfx in
            vfx.ring(at: origin, tint: Self.gold, size: board.cell * 2.6, duration: 0.28)
            vfx.debris.burst(.dust, at: origin, count: 10, speed: 3...9, size: 0.4...0.8, tint: Self.gold)
            vfx.shake(board.cell * 0.09)
        }
    }

    // MARK: Star

    /// The star gathers itself, flares, and four solid shafts leave it at once.
    private func star(at point: GridPoint, targets: Set<GridPoint>, board: Board, delay: TimeInterval, plan: inout PowerPlan) {
        let origin = board.center(point), launch = delay + 0.40, cell = board.cell
        for horizontal in [true, false] {
            sweep(from: origin, cell: point, horizontal: horizontal, targets: targets, board: board, launch: launch, crossing: 0.44, plan: &plan)
        }
        let core = sprite("StarCrystal", at: origin, tint: nil, size: cell * 1.2, additive: false)
        core.zPosition = 7
        core.run(.sequence([
            .wait(forDuration: delay), .group([easeOut(.scale(to: 1.9, duration: 0.24)), .rotate(byAngle: 1.2, duration: 0.24)]),
            .group([easeIn(.scale(to: 0.8, duration: 0.14)), .rotate(byAngle: 1.6, duration: 0.14)]),
            .group([.scale(to: 2.8, duration: 0.10), .fadeOut(withDuration: 0.10)]), .removeFromParent()
        ]))
        for index in 0..<10 {
            debris.burst(.dust, at: origin, count: 1, speed: 1...4, size: 0.4...0.8, spread: 1.2, tint: Self.spectrum[index % 6], delay: delay + Double(index) * 0.03)
        }
        after(launch) { vfx in
            vfx.ring(at: origin, tint: .white, size: cell * 3.6, duration: 0.30)
            vfx.flash("BloomBurst", at: origin, tint: .white, size: cell * 6, duration: 0.5, grow: 1.15, spin: 0.7)
            vfx.debris.burst(.star, at: origin, count: 7, speed: 7...15, size: 0.3...0.5, lift: 5)
            for (index, tint) in Self.spectrum.enumerated() {
                vfx.debris.burst(.spark, at: origin, count: 3, speed: 12...26, size: 0.45...0.85, aim: CGFloat(index), tint: tint)
            }
            vfx.onShove?(origin, 3.4, 10)
            vfx.shake(cell * 0.16)
        }
    }

    // MARK: Butterflies

    /// Winged jewels leave in curves and each lands on one cell that needed help.
    private func butterflies(from origin: CGPoint, to goals: [GridPoint], cell point: GridPoint?, board: Board, delay: TimeInterval, plan: inout PowerPlan) {
        let cell = board.cell, takeOff = delay + 0.22
        if let point, (0..<GameEngine.size).contains(point.row) { plan.hit(point, at: takeOff, .match) }
        for (index, goal) in goals.enumerated() {
            let end = board.center(goal), leaves = takeOff + Double(index) * 0.07
            let flight = 0.44 + 0.05 * Double(hypot(end.x - origin.x, end.y - origin.y) / cell)
            let bend: CGFloat = index.isMultiple(of: 2) ? 1 : -1
            let path = CGMutablePath()
            path.move(to: origin)
            path.addCurve(to: end, control1: CGPoint(x: origin.x + bend * cell * 2.6, y: origin.y + cell * 2.2),
                          control2: CGPoint(x: end.x - bend * cell * 1.8, y: end.y + cell * 2.0))
            let wings = sprite("ButterflyJewel", at: origin, tint: nil, size: cell * 1.15, additive: false)
            wings.zPosition = 9
            wings.alpha = 0
            wings.setScale(0.3)
            // Wings beat in width while the path carries the body.
            wings.run(.repeatForever(.sequence([.scaleX(to: 0.42, duration: 0.07), .scaleX(to: 1.05, duration: 0.08)])))
            wings.run(.sequence([.wait(forDuration: leaves), .group([.fadeIn(withDuration: 0.05), .scaleY(to: 1.05, duration: 0.12)]),
                                 easeIn(.follow(path, asOffset: false, orientToPath: false, duration: flight)), .removeFromParent()]))
            for step in 1..<6 {
                // Dust falls from where the butterfly is at that moment on its curve.
                let u = CGFloat(step) / 6, t = u * u, v = 1 - t
                let c1 = CGPoint(x: origin.x + bend * cell * 2.6, y: origin.y + cell * 2.2), c2 = CGPoint(x: end.x - bend * cell * 1.8, y: end.y + cell * 2.0)
                let spot = CGPoint(x: v * v * v * origin.x + 3 * v * v * t * c1.x + 3 * v * t * t * c2.x + t * t * t * end.x,
                                   y: v * v * v * origin.y + 3 * v * v * t * c1.y + 3 * v * t * t * c2.y + t * t * t * end.y)
                debris.burst(.dust, at: spot, count: 2, speed: 0.5...2, size: 0.35...0.7, tint: Self.rose, delay: leaves + 0.12 + flight * Double(u))
            }
            let lands = leaves + 0.12 + flight
            plan.hit(goal, at: lands, .match)
            ring(at: end, tint: Self.rose, size: cell * 2.2, duration: 0.28, delay: lands)
            debris.burst(.spark, at: end, count: 6, speed: 7...14, size: 0.3...0.6, tint: Self.rose, delay: lands)
        }
        debris.burst(.magic, at: origin, count: 2, speed: 1...3, size: 1.3...1.8, delay: takeOff)
        debris.burst(.dust, at: origin, count: 12, speed: 2...7, size: 0.35...0.7, tint: Self.rose, delay: takeOff)
    }

    // MARK: Swirl

    /// The orb spins up and opens into a whirlpool. Jewels of two colours are lifted out of
    /// the board and spiral in, nearest first; when the last is swallowed the whirlpool bursts.
    private func swirl(at point: GridPoint, targets: Set<GridPoint>, board: Board, delay: TimeInterval, plan: inout PowerPlan) {
        let origin = board.center(point), cell = board.cell, opens = delay + 0.42
        let drawn = targets.filter { $0 != point && plan.hits[$0] == nil }
        let far = max(1, drawn.map { reach($0, point) }.max() ?? 1)
        var last = opens + 0.30
        for target in drawn {
            let share = Double(reach(target, point) / far), time = opens + 0.30 + 0.62 * share
            last = max(last, time)
            plan.hit(target, at: time, .whirl(origin, opens + 0.10 * share))
            // Dust is torn loose in the direction the jewel is about to be pulled.
            let start = board.center(target), aim = atan2(start.y - origin.y, start.x - origin.x) - .pi * 0.62
            debris.burst(.dust, at: start, count: 2, speed: 3...8, size: 0.3...0.6, aim: aim, cone: 0.7, tint: Self.spectrum[(target.row + target.column) % 6], delay: opens + 0.10 * share)
        }
        plan.hit(point, at: last + 0.05, .match)
        for column in drawn.map(\.column) { plan.holds[column] = max(plan.holds[column] ?? 0, last) }

        let orb = sprite("SwirlOrb", at: origin, tint: nil, size: cell * 1.05, additive: false)
        orb.zPosition = 8
        orb.run(.rotate(byAngle: -.pi * 9, duration: last - delay + 0.1))
        orb.run(.sequence([.wait(forDuration: delay), easeOut(.scale(to: 1.7, duration: 0.30)), easeIn(.scale(to: 1.25, duration: 0.12)), .wait(forDuration: max(0.01, last - opens - 0.06)),
                           .group([.scale(to: 2.6, duration: 0.12), .fadeOut(withDuration: 0.12)]), .removeFromParent()]))
        after(opens) { vfx in
            for (index, spin) in [CGFloat(-5.5), -8.5].enumerated() {
                let pool = vfx.sprite("BloomSwirl", at: origin, tint: nil, size: cell * (index == 0 ? 9.6 : 5.6), additive: index == 1)
                pool.zPosition = Self.beneath + CGFloat(index) * 0.01
                pool.alpha = 0
                pool.setScale(0.25)
                pool.run(.rotate(byAngle: spin, duration: last - opens + 0.2))
                pool.run(.sequence([.group([.fadeAlpha(to: 0.85, duration: 0.14), vfx.easeOut(.scale(to: 1, duration: 0.26))]), .wait(forDuration: max(0.01, last - opens - 0.34)),
                                    .group([vfx.easeIn(.scale(to: 0.12, duration: 0.16)), .fadeOut(withDuration: 0.16)]), .removeFromParent()]))
            }
        }
        // A river of sparks runs round the rim and tightens with it.
        for step in 0..<12 {
            let share = CGFloat(step) / 12, angle = -share * .pi * 5, radius = cell * (3.4 * (1 - share) + 0.6)
            debris.burst(.spark, at: CGPoint(x: origin.x + radius * cos(angle), y: origin.y + radius * sin(angle)), count: 3, speed: 6...12, size: 0.35...0.65,
                         aim: angle - .pi / 2, cone: 0.5, tint: Self.spectrum[step % 6], delay: opens + (last - opens) * Double(share))
        }
        after(last + 0.05) { vfx in
            vfx.ring(at: origin, tint: .white, size: cell * 6.4, duration: 0.40)
            vfx.whirl(at: origin, size: cell * 8.6, duration: 0.55)
            for (index, tint) in Self.spectrum.enumerated() { vfx.debris.burst(.spark, at: origin, count: 5, speed: 12...28, size: 0.45...0.9, aim: CGFloat(index), tint: tint) }
            vfx.debris.burst(.star, at: origin, count: 8, speed: 8...16, size: 0.3...0.5, lift: 6)
            vfx.onShove?(origin, 4.5, 14)
            vfx.shake(cell * 0.22)
        }
    }

    /// Color Storm. The two orbs circle each other to the middle of the board and open into one whirlpool as wide as the
    /// frame. Every jewel is torn loose, carried round and drawn into the eye, the nearest first.
    private func storm(_ pair: [SpecialActivation], targets: Set<GridPoint>, board: Board, plan: inout PowerPlan) -> TimeInterval {
        let eye = board.middle, cell = board.cell, opens = 0.44
        func far(_ point: GridPoint) -> Double { let spot = board.center(point); return Double(hypot(spot.x - eye.x, spot.y - eye.y) / cell) }
        let widest = max(1, targets.map(far).max() ?? 1), own = Set(pair.map(\.point))
        var last = opens + 0.5
        for target in targets where !own.contains(target) {
            let share = far(target) / widest, time = opens + 0.36 + 0.86 * share
            last = max(last, time)
            plan.hit(target, at: time, .whirl(eye, opens + 0.05 * share))
        }
        for activation in pair {
            plan.hit(activation.point, at: 0.02, .match)
            let start = board.center(activation.point), art = activation.power == .prism ? "PrismaticSurge" : "SwirlOrb"
            let side = activation.point == pair[0].point ? CGFloat(1) : -1, path = CGMutablePath()
            path.move(to: start)
            for step in 1...12 {
                let t = CGFloat(step) / 12, angle = t * .pi * 2.5 + (side > 0 ? 0 : .pi), ring = cell * 1.5 * sin(t * .pi)
                path.addLine(to: CGPoint(x: start.x + (eye.x - start.x) * t + cos(angle) * ring, y: start.y + (eye.y - start.y) * t + sin(angle) * ring))
            }
            let orb = sprite(art, at: start, tint: nil, size: cell * 1.1, additive: false)
            orb.zPosition = 9
            orb.run(.rotate(byAngle: side * 18, duration: last))
            orb.run(.sequence([.group([easeIn(.follow(path, asOffset: false, orientToPath: false, duration: opens)), .scale(to: 1.7, duration: opens)]),
                               .scale(to: 1.35, duration: 0.10), .wait(forDuration: max(0.01, last - opens - 0.14)), .group([.scale(to: 2.8, duration: 0.14), .fadeOut(withDuration: 0.14)]), .removeFromParent()]))
        }
        after(opens - 0.06) { vfx in
            for (index, spin) in [CGFloat(-7), -11, -16].enumerated() {
                let pool = vfx.sprite("BloomSwirl", at: eye, tint: nil, size: cell * [9.8, 8.4, 4.6][index], additive: index == 1)
                pool.zPosition = index == 2 ? 1 : Self.beneath + CGFloat(index) * 0.01
                pool.alpha = 0
                pool.setScale(0.15)
                pool.run(.rotate(byAngle: spin, duration: last - opens + 0.3))
                pool.run(.sequence([.group([.fadeAlpha(to: index == 1 ? 0.5 : 1, duration: 0.12), vfx.easeOut(.scale(to: 1, duration: 0.34))]), .wait(forDuration: max(0.01, last - opens - 0.36)),
                                    .group([vfx.easeIn(.scale(to: 0.10, duration: 0.20)), .fadeOut(withDuration: 0.20)]), .removeFromParent()]))
            }
            vfx.onShove?(eye, 6, 9)
            vfx.shake(cell * 0.12)
        }
        // Coloured dust is torn off along the rim and runs in with the current.
        for step in 0..<22 {
            let share = CGFloat(step) / 22, angle = -share * .pi * 6, radius = cell * (4.0 * (1 - share) + 0.6)
            debris.burst(.dust, at: CGPoint(x: eye.x + radius * cos(angle), y: eye.y + radius * sin(angle)), count: 3, speed: 6...13, size: 0.4...0.8, aim: angle - .pi / 2, cone: 0.5,
                         tint: Self.spectrum[step % 6], delay: opens + (last - opens) * Double(share))
        }
        after(last + 0.04) { vfx in
            vfx.show("BloomBurst", at: eye, size: cell * 8, duration: 0.5, grow: 1.2, spin: 0.6)
            vfx.ring(at: eye, tint: .white, size: cell * 8.6, duration: 0.42)
            for (index, tint) in Self.spectrum.enumerated() { vfx.debris.burst(.spark, at: eye, count: 7, speed: 14...32, size: 0.5...1.0, aim: CGFloat(index), tint: tint) }
            vfx.shake(cell * 0.30)
        }
        return last + 0.10
    }

    // MARK: Bomb

    /// Fuse, swell, a breath of stillness, then a golden burst, fire and a pressure wave.
    private func bomb(at point: GridPoint, targets: Set<GridPoint>, board: Board, delay: TimeInterval, plan: inout PowerPlan) {
        let origin = board.center(point), bang = delay + 0.46
        for target in targets where max(abs(target.row - point.row), abs(target.column - point.column)) <= 1 {
            plan.hit(target, at: bang + 0.045 * Double(reach(target, point)), .blast(origin))
        }
        let body = sprite("BoosterBomb", at: origin, tint: nil, size: board.cell, additive: false)
        let art = RealmArt.texture("BoosterBomb").size()
        body.size = CGSize(width: board.cell, height: board.cell * art.height / max(1, art.width))
        body.zPosition = 6
        body.run(.sequence([
            .wait(forDuration: delay), .group([easeOut(.scaleX(to: 1.55, duration: 0.14)), easeOut(.scaleY(to: 1.30, duration: 0.14))]),
            .group([.scaleX(to: 1.30, duration: 0.08), .scaleY(to: 1.55, duration: 0.08)]),
            .rotate(byAngle: 0.18, duration: 0.03), .rotate(byAngle: -0.36, duration: 0.05), .rotate(byAngle: 0.18, duration: 0.03),
            easeIn(.scale(to: 0.95, duration: 0.10)), .scale(to: 1.9, duration: 0.03), .removeFromParent()
        ]))
        for index in 0..<6 {
            debris.burst(.spark, at: CGPoint(x: origin.x, y: origin.y), count: 3, speed: 4...9, size: 0.22...0.42,
                         aim: .pi / 2, cone: 2.4, tint: Self.gold, delay: delay + Double(index) * 0.06)
        }
        after(bang) { vfx in
            vfx.explode(at: origin, reach: 1, board: board)
        }
    }

    /// The explosion itself, scaled by `reach`: used by bombs and by the grand finale.
    func explode(at origin: CGPoint, reach: CGFloat, board: Board) {
        let ember = UIColor(red: 1, green: 0.60, blue: 0.16, alpha: 1), cell = board.cell
        flash("FXGlow", at: origin, tint: ember, size: cell * 5 * reach, duration: 0.30, grow: 1.1)
        ring(at: origin, tint: .white, size: cell * 4.2 * reach, duration: 0.30)
        ring(at: origin, tint: ember, size: cell * 5.4 * reach, duration: 0.42, delay: 0.05)
        show("BloomBurst", at: origin, size: cell * 8.2 * reach, duration: 0.62, grow: 1.12, spin: 0.35)
        flash("BloomBurst", at: origin, tint: UIColor(red: 1, green: 0.45, blue: 0.62, alpha: 1), size: cell * 6 * reach, duration: 0.70, grow: 1.35, spin: -0.6)
        for tint in [Self.rose, Self.gold, ember] { debris.burst(.dust, at: origin, count: 9, speed: 5...16, size: 0.5...1.0, lift: 2, spread: 0.4, tint: tint) }
        debris.burst(.spark, at: origin, count: 22, speed: 14...30, size: 0.5...0.95, tint: Self.gold)
        debris.burst(.dust, at: origin, count: 16, speed: 3...12, size: 0.3...0.7, lift: 2, spread: 0.4, tint: Self.gold, delay: 0.08)
        debris.burst(.splinter, at: origin, count: 5, speed: 8...18, size: 0.3...0.6, lift: 6)
        onShove?(origin, 3.6 * reach, 13)
        shake(cell * 0.20)
    }

    // MARK: The winged heart

    /// A cut crystal heart in a golden frame. It springs up out of a light, its wings unfold, it beats at every time in
    /// `beats`, the wings striking with it, and at `ends` it draws itself together and bursts. Times count from now.
    func wingedHeart(at place: CGPoint, side: CGFloat, delay: TimeInterval, beats: [TimeInterval], ends: TimeInterval) {
        let body = SKNode(), rises = 0.26
        body.position = place
        body.zPosition = 7
        layer.addChild(body)
        body.run(.sequence([.wait(forDuration: ends + 0.34), .removeFromParent()]))
        // It floats while it lives.
        body.run(.sequence([.wait(forDuration: delay), .repeat(.sequence([.moveBy(x: 0, y: side * 0.035, duration: 0.24), .moveBy(x: 0, y: -side * 0.035, duration: 0.24)]), count: max(1, Int((ends - delay) / 0.48)))]))
        func part(_ name: String, _ size: CGSize, _ depth: CGFloat, adds: Bool = false) -> SKSpriteNode {
            let node = sprite(name, at: .zero, tint: nil, size: size.width, additive: adds)
            node.removeFromParent()
            node.size = size
            node.zPosition = depth
            node.alpha = 0
            body.addChild(node)
            return node
        }
        // The light it stands in.
        let light = part("BloomHeart", CGSize(width: side * 2.3, height: side * 2.3), 0)
        light.position = CGPoint(x: 0, y: -side * 0.02)
        light.setScale(0.3)
        light.run(.sequence([.wait(forDuration: delay), .group([.fadeAlpha(to: 0.9, duration: 0.10), easeOut(.scale(to: 1, duration: rises))])]))
        let wing = RealmArt.texture("HeartWing").size(), tall = side * 0.86
        for edge in [CGFloat(1), -1] {
            let node = part("HeartWing", CGSize(width: tall * wing.width / max(1, wing.height), height: tall), 0.1)
            node.anchorPoint = CGPoint(x: 0.04, y: 0.24)
            node.position = CGPoint(x: edge * side * 0.26, y: side * 0.04)
            node.zRotation = edge * -1.15
            node.xScale = edge * 0.12
            node.yScale = 0.4
            var acts: [SKAction] = [.wait(forDuration: delay + 0.10), .group([.fadeIn(withDuration: 0.06), easeOut(.scaleX(to: edge * 1.06, duration: 0.24)), easeOut(.scaleY(to: 1.06, duration: 0.24)), easeOut(.rotate(toAngle: edge * 0.16, duration: 0.24))]),
                                    .group([.scaleX(to: edge, duration: 0.08), .scaleY(to: 1, duration: 0.08), .rotate(toAngle: 0, duration: 0.08)])]
            var clock = delay + 0.42
            for beat in beats where beat > clock {
                // Up before the beat, down with it.
                acts += [.wait(forDuration: max(0, beat - clock - 0.09)), .group([easeOut(.rotate(toAngle: edge * 0.30, duration: 0.09)), .scaleX(to: edge * 0.90, duration: 0.09)]),
                         .group([easeIn(.rotate(toAngle: edge * -0.26, duration: 0.09)), .scaleX(to: edge * 1.12, duration: 0.09)]), .group([.rotate(toAngle: 0, duration: 0.10), .scaleX(to: edge, duration: 0.10)])]
                clock = beat + 0.19
            }
            acts += [.wait(forDuration: max(0.01, ends - clock - 0.10)), .group([easeIn(.rotate(toAngle: edge * -0.7, duration: 0.10)), .scaleX(to: edge * 0.5, duration: 0.10)]),
                     .group([easeOut(.rotate(toAngle: edge * 0.5, duration: 0.22)), .scaleX(to: edge * 1.7, duration: 0.22), .scaleY(to: 1.7, duration: 0.22), .fadeOut(withDuration: 0.22)])]
            node.run(.sequence(acts))
        }
        let stone = part("HeartCrystal", CGSize(width: side, height: side), 0.3), shine = part("HeartCrystal", CGSize(width: side, height: side), 0.4, adds: true)
        for (node, glow) in [(stone, false), (shine, true)] {
            node.setScale(0.05)
            node.zRotation = -0.5
            var acts: [SKAction] = [.wait(forDuration: delay), .group([glow ? .fadeAlpha(to: 0.8, duration: 0.05) : .fadeIn(withDuration: 0.05), easeOut(.scale(to: 1.18, duration: rises * 0.7)), easeOut(.rotate(toAngle: 0.08, duration: rises * 0.7))]),
                                    .group([.scale(to: 0.95, duration: rises * 0.3), .rotate(toAngle: 0, duration: rises * 0.3), glow ? .fadeOut(withDuration: rises * 0.3) : .wait(forDuration: rises * 0.3)]), .scale(to: 1, duration: 0.06)]
            var clock = delay + rises + 0.06
            for (index, beat) in beats.enumerated() where beat > clock {
                let swell = 1.16 + 0.05 * CGFloat(index)
                acts += [.wait(forDuration: max(0, beat - clock - 0.06)), .group([.scaleX(to: 0.93, duration: 0.06), .scaleY(to: 0.95, duration: 0.06)]),
                         .group([easeOut(.scale(to: swell, duration: 0.07)), glow ? .fadeAlpha(to: 0.65, duration: 0.05) : .wait(forDuration: 0.05)]), .group([.scale(to: 1, duration: 0.12), glow ? .fadeOut(withDuration: 0.12) : .wait(forDuration: 0.12)])]
                clock = beat + 0.19
            }
            acts += [.wait(forDuration: max(0.01, ends - clock - 0.10)), easeIn(.scale(to: 0.74, duration: 0.10)), .group([easeOut(.scale(to: 2.0, duration: 0.18)), .fadeOut(withDuration: 0.18)])]
            node.run(.sequence(acts))
        }
        light.run(.sequence([.wait(forDuration: ends), .group([.scale(to: 1.5, duration: 0.24), .fadeOut(withDuration: 0.24)])]))
        // Every beat sends a heart of light through the board, and small hearts with it.
        for (index, beat) in beats.enumerated() {
            after(beat) { vfx in
                vfx.show("BloomHeart", at: place, size: side * (2.6 + 0.7 * CGFloat(index)), duration: 0.46, grow: 1.25)
                vfx.debris.burst(Self.heart, at: place, count: 5, speed: 7...14, size: 0.24...0.46, lift: 6, spread: 0.6)
                vfx.debris.burst(.dust, at: place, count: 12, speed: 4...12, size: 0.4...0.9, spread: 0.8, tint: index.isMultiple(of: 2) ? Self.rose : Self.gold)
                vfx.onShove?(place, 4 + CGFloat(index), 7 + CGFloat(index) * 2)
                vfx.shake(side * 0.02)
            }
        }
    }

    // MARK: Heartlight explosion

    /// The jewel draws matter in, a heart of light beats three times over the board, and bursts into hearts and gold.
    private func heartlight(at point: GridPoint, targets: Set<GridPoint>, board: Board, delay: TimeInterval, plan: inout PowerPlan) {
        let origin = board.center(point), rise = delay + 0.44, burst = delay + 1.08, cell = board.cell
        for target in targets where max(abs(target.row - point.row), abs(target.column - point.column)) <= 2 {
            plan.hit(target, at: burst + 0.05 * Double(reach(target, point)), .crystal(origin))
        }
        let violet = UIColor(red: 0.86, green: 0.22, blue: 1, alpha: 1)
        veil(board, strength: 0.24, hold: burst - delay)

        let core = sprite("HeartlightWrappedJewel", at: origin, tint: nil, size: cell * 1.15, additive: false)
        core.zPosition = 7
        core.run(.sequence([
            .wait(forDuration: delay),
            .group([easeOut(.scale(to: 1.75, duration: 0.28)), easeOut(.moveBy(x: 0, y: cell * 0.42, duration: 0.28))]),
            .group([easeIn(.scale(to: 0.7, duration: 0.14)), easeIn(.moveBy(x: 0, y: -cell * 0.42, duration: 0.14))]),
            .group([.scale(to: 2.0, duration: 0.08), .fadeOut(withDuration: 0.08)]), .removeFromParent()
        ]))
        for index in 0..<14 {
            // Splinters of opal spiral inward before anything is thrown out.
            let angle = CGFloat(index) / 14 * .pi * 2, far = cell * (index.isMultiple(of: 2) ? 2.9 : 2.1)
            let start = CGPoint(x: origin.x + cos(angle) * far, y: origin.y + sin(angle) * far)
            let path = CGMutablePath()
            path.move(to: start)
            path.addQuadCurve(to: origin, control: CGPoint(x: origin.x + cos(angle + 1.1) * far * 0.8, y: origin.y + sin(angle + 1.1) * far * 0.8))
            let mote = sprite(index.isMultiple(of: 3) ? "ChunkOpal1" : index % 3 == 1 ? "ChunkAmethyst2" : "ChunkRuby1", at: start, tint: nil, size: cell * 0.34, additive: false)
            mote.zPosition = 5
            mote.alpha = 0
            mote.run(.sequence([.wait(forDuration: delay + Double(index % 5) * 0.025), .fadeIn(withDuration: 0.05),
                                .group([easeIn(.follow(path, asOffset: false, orientToPath: false, duration: 0.30)), .rotate(byAngle: 5, duration: 0.30), .scale(to: 0.4, duration: 0.30)]),
                                .removeFromParent()]))
        }
        after(rise) { vfx in
            vfx.ring(at: origin, tint: violet, size: cell * 4.6, duration: 0.40)
            vfx.flash("FXGlow", at: origin, tint: violet, size: cell * 5, duration: 0.8, grow: 1.05)
            vfx.debris.burst(.splinter, at: origin, count: 9, speed: 6...15, size: 0.3...0.6, lift: 7)
            vfx.debris.burst(.dust, at: origin, count: 16, speed: 3...9, size: 0.3...0.65, lift: 4, spread: 1.1, tint: Self.rose)
            vfx.onShove?(origin, 3.2, 7)
            vfx.shake(cell * 0.12)
        }
        // The jewel opens into the winged heart. It beats twice, and the jewels round it beat too; then it bursts.
        wingedHeart(at: CGPoint(x: origin.x, y: origin.y + cell * 0.1), side: cell * 3.1, delay: rise - 0.04, beats: [burst - 0.26, burst - 0.02], ends: burst + 0.02)
        after(burst) { vfx in
            let focus = CGPoint(x: origin.x, y: origin.y + cell * 0.4)
            vfx.show("BloomBurst", at: origin, size: cell * 6.6, duration: 0.40, grow: 1.15, spin: 0.4)
            vfx.show("BloomHeart", at: origin, size: cell * 10, duration: 0.72, grow: 1.14)
            vfx.debris.burst(Self.heart, at: origin, count: 14, speed: 8...20, size: 0.34...0.72, lift: 7, spread: 0.6)
            vfx.ring(at: origin, tint: .white, size: cell * 5.6, duration: 0.34)
            vfx.ring(at: origin, tint: Self.rose, size: cell * 7.4, duration: 0.52, delay: 0.05)
            vfx.ring(at: origin, tint: violet, size: cell * 9, duration: 0.66, delay: 0.12)
            vfx.debris.burst(.opal, at: focus, count: 8, speed: 8...22, size: 0.24...0.50, lift: 6, spread: 0.6)
            vfx.debris.burst(.chunk("Amethyst"), at: focus, count: 10, speed: 9...20, size: 0.24...0.5, lift: 5, spread: 0.5)
            vfx.debris.burst(.spark, at: focus, count: 26, speed: 14...32, size: 0.5...1.0, tint: Self.rose)
            vfx.debris.burst(.star, at: focus, count: 6, speed: 6...13, size: 0.32...0.52, lift: 7)
            vfx.debris.burst(.dust, at: focus, count: 34, speed: 4...17, size: 0.35...0.85, lift: 3, spread: 0.8, tint: Self.rose, delay: 0.04)
            vfx.debris.burst(.dust, at: focus, count: 16, speed: 3...12, size: 0.35...0.8, lift: 3, spread: 0.8, tint: Self.gold, delay: 0.10)
            vfx.onShove?(origin, 6.5, 19)
            vfx.shake(cell * 0.30)
        }
    }

    /// Painted light in its own colours: laid over the board, not added to it, so it never burns out to white.
    func show(_ asset: String, at origin: CGPoint, size: CGFloat, duration: TimeInterval, grow: CGFloat, spin: CGFloat = 0) {
        let node = sprite(asset, at: origin, tint: nil, size: size, additive: false)
        node.zPosition = 5
        node.setScale(0.35)
        node.run(.sequence([.group([easeOut(.scale(to: grow, duration: duration)), .rotate(byAngle: spin, duration: duration), .sequence([.wait(forDuration: duration * 0.40), .fadeOut(withDuration: duration * 0.60)])]), .removeFromParent()]))
    }

    /// The rainbow whirl springs open over the board and turns away.
    func whirl(at origin: CGPoint, size: CGFloat, duration: TimeInterval) {
        for index in 0..<2 {
            let node = sprite("BloomSwirl", at: origin, tint: nil, size: size * (index == 0 ? 1 : 0.62), additive: index == 1)
            node.zPosition = 5
            node.alpha = index == 0 ? 1 : 0.5
            node.setScale(0.25)
            node.run(.rotate(byAngle: index == 0 ? -3.2 : -5.5, duration: duration))
            node.run(.sequence([easeOut(.scale(to: 1, duration: duration * 0.45)), .group([.scale(to: 1.18, duration: duration * 0.55), .fadeOut(withDuration: duration * 0.55)]), .removeFromParent()]))
        }
    }

    // MARK: Prism

    /// The orb spins up and lightning finds exactly the jewels the engine cleared.
    /// Each shudders under the charge, then they burst outward in one rolling wave.
    private func prism(at point: GridPoint, targets: Set<GridPoint>, board: Board, delay: TimeInterval, plan: inout PowerPlan) {
        let origin = board.center(point), charge = delay + 0.36, cell = board.cell
        let ordered = targets.filter { $0 != point }.sorted { reach($0, point) < reach($1, point) }
        let step = min(0.05, 0.62 / Double(max(1, ordered.count)))
        let release = charge + step * Double(ordered.count) + 0.16
        plan.hit(point, at: release, .crystal(origin))
        discharge(from: origin, start: delay, charge: charge, release: release, board: board)
        for (index, target) in ordered.enumerated() {
            let goal = board.center(target), tint = Self.spectrum[index % Self.spectrum.count], strike = charge + step * Double(index)
            let pop = release + 0.035 * Double(reach(target, point))
            plan.hit(target, at: pop, .zap(pop - strike))
            let lasts = min(0.34, release - strike)
            after(strike) { vfx in
                vfx.lightning(from: origin, to: goal, tint: tint, width: cell * 0.95, duration: lasts)
                vfx.debris.burst(.spark, at: goal, count: 4, speed: 6...13, size: 0.28...0.55, tint: tint)
            }
        }
    }

    /// The orb of a Prismatic Surge: rises, spins faster and faster, then gives way.
    private func discharge(from origin: CGPoint, start: TimeInterval, charge: TimeInterval, release: TimeInterval, board: Board) {
        let cell = board.cell
        let vortex = sprite("BloomSwirl", at: origin, tint: nil, size: cell * 6.6, additive: false)
        vortex.zPosition = Self.beneath
        vortex.setScale(0.1)
        vortex.run(easeIn(.rotate(byAngle: -14, duration: release - start + 0.2)))
        vortex.run(.sequence([.wait(forDuration: start), easeOut(.scale(to: 0.85, duration: 0.34)), .scale(to: 1.0, duration: max(0.05, release - charge)),
                              easeIn(.scale(to: 0.01, duration: 0.16)), .removeFromParent()]))
        let orb = sprite("PrismaticSurge", at: origin, tint: nil, size: cell * 1.15, additive: false)
        orb.zPosition = 7
        orb.run(easeIn(.rotate(byAngle: -10, duration: release - start)))
        orb.run(.sequence([
            .wait(forDuration: start), easeOut(.scale(to: 1.8, duration: 0.30)), .scale(to: 1.55, duration: 0.06), .scale(to: 1.75, duration: max(0.05, release - charge - 0.12)),
            easeIn(.scale(to: 1.0, duration: 0.10)), .scale(to: 2.2, duration: 0.03), .removeFromParent()
        ]))
        after(release) { vfx in
            vfx.ring(at: origin, tint: .white, size: cell * 4, duration: 0.30)
            vfx.whirl(at: origin, size: cell * 8, duration: 0.6)
            vfx.debris.burst(.dust, at: origin, count: 20, speed: 4...14, size: 0.35...0.75, tint: Self.sky)
            for (index, tint) in Self.spectrum.enumerated() {
                vfx.debris.burst(.spark, at: origin, count: 4, speed: 12...26, size: 0.45...0.85, aim: CGFloat(index), tint: tint)
            }
            for kind in GemKind.allCases { vfx.debris.burst(.chunk(kind.artName), at: origin, count: 2, speed: 7...16, size: 0.2...0.4, lift: 4) }
            vfx.onShove?(origin, 4, 9)
            vfx.shake(cell * 0.16)
        }
    }

    // MARK: Planting

    /// Power-ups are thrown onto the board and land one by one. Returns landing times.
    func plant(_ planted: [SpecialActivation], from source: CGPoint?, board: Board) -> [GridPoint: TimeInterval] {
        var landings: [GridPoint: TimeInterval] = [:]
        guard !reduceMotion else { return Dictionary(uniqueKeysWithValues: planted.map { ($0.point, 0.02) }) }
        let origin = source ?? CGPoint(x: board.middle.x, y: board.rect.maxY + board.cell * 0.4)
        let step = min(0.09, 0.8 / Double(max(1, planted.count))), first = source == nil ? 0.10 : 0.34
        if let source { discharge(from: source, start: 0, charge: first, release: first + step * Double(planted.count) + 0.10, board: board) }
        for (index, activation) in planted.enumerated() {
            let goal = board.center(activation.point), tint = Self.spectrum[index % Self.spectrum.count], launch = first + Double(index) * step
            let flight = 0.30
            landings[activation.point] = launch + flight
            if source != nil {
                after(launch) { $0.lightning(from: origin, to: goal, tint: tint, width: board.cell * 0.95, duration: flight) }
            } else {
                let path = CGMutablePath()
                path.move(to: origin)
                path.addQuadCurve(to: goal, control: CGPoint(x: (origin.x + goal.x) / 2 + (index.isMultiple(of: 2) ? 1 : -1) * board.cell * 1.8, y: max(origin.y, goal.y) + board.cell * 1.2))
                let star = sprite("ChunkStar1", at: origin, tint: nil, size: board.cell * 0.72, additive: false)
                star.zPosition = 8
                star.alpha = 0
                star.run(.sequence([.wait(forDuration: launch), .fadeIn(withDuration: 0.02),
                                    .group([easeIn(.follow(path, asOffset: false, orientToPath: false, duration: flight)), .rotate(byAngle: 9, duration: flight)]), .removeFromParent()]))
            }
            after(launch + flight) { vfx in
                vfx.ring(at: goal, tint: tint, size: board.cell * 1.9, duration: 0.28)
                vfx.debris.burst(.spark, at: goal, count: 7, speed: 7...14, size: 0.3...0.6, tint: tint)
                vfx.debris.burst(.star, at: goal, count: 2, speed: 4...8, size: 0.2...0.3, lift: 4)
                vfx.onShove?(goal, 1.7, 5)
            }
        }
        return landings
    }

    /// A booster appears, swings or shimmers over its cell, and acts. Returns the moment it does.
    func wield(_ asset: String, at position: CGPoint, board: Board, strikes: Bool) -> TimeInterval {
        guard !reduceMotion else { return 0.05 }
        let side = board.cell * (strikes ? 2.9 : 3.2), art = RealmArt.texture(asset).size(), longest = max(art.width, art.height, 1), cell = board.cell
        let size = CGSize(width: side * art.width / longest, height: side * art.height / longest)
        guard strikes else { return conjure(asset, size: size, at: position, board: board) }
        // The hammer: it swings up over the shoulder, hangs, comes down with its whole weight, and bounces off the blow.
        let node = sprite(asset, at: CGPoint(x: position.x + cell * 1.3, y: position.y + cell * 0.7), tint: nil, size: side, additive: false), blow = 0.46
        node.size = size
        node.zPosition = 9
        node.setScale(0.2)
        node.zRotation = 0.3
        node.run(.sequence([
            .group([easeOut(.scale(to: 1.0, duration: 0.14)), easeOut(.rotate(toAngle: 0.1, duration: 0.14))]),
            .group([easeOut(.rotate(toAngle: -1.05, duration: 0.18)), easeOut(.move(to: CGPoint(x: position.x + cell * 1.7, y: position.y + cell * 1.9), duration: 0.18)), .scale(to: 1.22, duration: 0.18)]),
            .wait(forDuration: 0.05),
            .group([easeIn(.rotate(toAngle: 0.42, duration: 0.09)), easeIn(.move(to: CGPoint(x: position.x + cell * 0.75, y: position.y + cell * 0.45), duration: 0.09)), .scaleX(to: 1.05, duration: 0.09), .scaleY(to: 1.30, duration: 0.09)]),
            .group([.scaleX(to: 1.30, duration: 0.04), .scaleY(to: 0.86, duration: 0.04)]),
            .group([easeOut(.rotate(toAngle: -0.20, duration: 0.16)), easeOut(.moveBy(x: cell * 0.35, y: cell * 0.75, duration: 0.16)), .scale(to: 1.05, duration: 0.16)]),
            .group([easeIn(.moveBy(x: cell * 0.2, y: -cell * 0.2, duration: 0.16)), .fadeOut(withDuration: 0.16), .scale(to: 0.8, duration: 0.16)]), .removeFromParent()
        ]))
        // The air it cuts through.
        for step in 0..<5 {
            let t = CGFloat(step) / 4, angle = 0.95 - t * 1.0
            debris.burst(.dust, at: CGPoint(x: position.x + cos(angle) * cell * 1.9, y: position.y + sin(angle) * cell * 1.9), count: 2, speed: 1...3, size: 0.5...0.9, tint: step.isMultiple(of: 2) ? Self.gold : Self.rose, delay: 0.37 + Double(t) * 0.08)
        }
        after(blow) { vfx in
            vfx.show("BloomBurst", at: position, size: cell * 5.4, duration: 0.42, grow: 1.15, spin: 0.3)
            vfx.ring(at: position, tint: .white, size: cell * 3.4, duration: 0.24)
            vfx.ring(at: position, tint: Self.gold, size: cell * 5.0, duration: 0.40, delay: 0.05)
            vfx.debris.burst(.spark, at: position, count: 20, speed: 10...24, size: 0.45...0.85, tint: Self.gold)
            vfx.debris.burst(.star, at: position, count: 7, speed: 6...13, size: 0.28...0.46, lift: 6)
            vfx.debris.burst(.dust, at: position, count: 16, speed: 4...11, size: 0.4...0.9, tint: Self.rose)
            vfx.onShove?(position, 3.6, 13)
            vfx.shake(cell * 0.22)
        }
        return blow
    }

    /// Shuffle's own whirl, with its two golden arrows turning in the eye.
    func stir(board: Board, lasts: TimeInterval) {
        let eye = board.middle, cell = board.cell, arrows = sprite("BoosterShuffle", at: eye, tint: nil, size: cell * 3.2, additive: false)
        arrows.zPosition = 9
        arrows.setScale(0.1)
        arrows.run(.rotate(byAngle: -.pi * 3, duration: lasts + 0.1))
        arrows.run(.sequence([easeOut(.scale(to: 1.1, duration: 0.18)), .wait(forDuration: max(0.01, lasts - 0.30)), .group([.scale(to: 1.7, duration: 0.18), .fadeOut(withDuration: 0.18)]), .removeFromParent()]))
        for index in 0..<2 {
            let pool = sprite("BloomSwirl", at: eye, tint: nil, size: cell * (index == 0 ? 9.8 : 6), additive: index == 1)
            pool.zPosition = Self.beneath + CGFloat(index) * 0.01
            pool.alpha = 0
            pool.setScale(0.2)
            pool.run(.rotate(byAngle: index == 0 ? -8 : -12, duration: lasts + 0.2))
            pool.run(.sequence([.group([.fadeAlpha(to: index == 0 ? 1 : 0.5, duration: 0.12), easeOut(.scale(to: 1, duration: 0.30))]), .wait(forDuration: max(0.01, lasts - 0.34)), .fadeOut(withDuration: 0.24), .removeFromParent()]))
        }
        after(lasts * 0.54) { vfx in
            vfx.ring(at: eye, tint: .white, size: cell * 8, duration: 0.40)
            for (index, tint) in Self.spectrum.enumerated() { vfx.debris.burst(.spark, at: eye, count: 5, speed: 12...26, size: 0.4...0.8, aim: CGFloat(index), tint: tint) }
        }
    }

    /// The other boosters come onto the board in their own way, large and in front, and give their magic to the jewels.
    private func conjure(_ asset: String, size: CGSize, at position: CGPoint, board: Board) -> TimeInterval {
        let cell = board.cell, node = sprite(asset, at: position, tint: nil, size: size.width, additive: false)
        node.size = size
        node.zPosition = 9
        func dust(_ count: Int, _ first: TimeInterval, _ step: TimeInterval) {
            for index in 0..<count { debris.burst(.dust, at: position, count: 4, speed: 1...5, size: 0.4...0.8, spread: 1.0, tint: Self.spectrum[index % 6], delay: first + Double(index) * step) }
        }
        func pop(_ time: TimeInterval, _ picture: String = "BloomBurst", wide: CGFloat = 6) {
            after(time) { vfx in
                vfx.show(picture, at: position, size: cell * wide, duration: 0.55, grow: 1.18, spin: picture == "BloomHeart" ? 0 : 0.4)
                vfx.ring(at: position, tint: Self.gold, size: cell * wide * 0.8, duration: 0.36)
                vfx.debris.burst(.star, at: position, count: 9, speed: 6...14, size: 0.28...0.48, lift: 5)
                for tint in [Self.rose, Self.gold, Self.sky] { vfx.debris.burst(.spark, at: position, count: 7, speed: 10...22, size: 0.4...0.8, tint: tint) }
                vfx.onShove?(position, 4, 11)
                vfx.shake(cell * 0.16)
            }
        }
        switch asset {
        case "BoosterBlast":
            // The bomb drops in, squashes, hops once, swells on its last spark, and goes.
            node.position = CGPoint(x: position.x, y: position.y + cell * 5)
            node.zRotation = 0.5
            node.run(.sequence([
                .group([easeIn(.move(to: position, duration: 0.24)), .rotate(toAngle: -0.12, duration: 0.24)]),
                .group([.scaleX(to: 1.28, duration: 0.05), .scaleY(to: 0.72, duration: 0.05)]),
                .group([easeOut(.moveBy(x: 0, y: cell * 0.8, duration: 0.11)), .scaleX(to: 0.92, duration: 0.11), .scaleY(to: 1.12, duration: 0.11)]),
                .group([easeIn(.move(to: position, duration: 0.10)), .rotate(toAngle: 0.10, duration: 0.10)]),
                .group([.scaleX(to: 1.16, duration: 0.05), .scaleY(to: 0.86, duration: 0.05)]),
                .scale(to: 0.90, duration: 0.07), easeOut(.scale(to: 1.42, duration: 0.10)), .group([.scale(to: 2.0, duration: 0.06), .fadeOut(withDuration: 0.06)]), .removeFromParent()
            ]))
            for index in 0..<8 { debris.burst(.spark, at: CGPoint(x: position.x + cell * 0.45, y: position.y + cell * 1.4), count: 3, speed: 4...10, size: 0.3...0.5, aim: .pi / 2, cone: 2.4, tint: Self.gold, delay: 0.26 + Double(index) * 0.055) }
            after(0.24) { vfx in vfx.onShove?(position, 2.6, 8); vfx.shake(cell * 0.08); vfx.debris.burst(.dust, at: CGPoint(x: position.x, y: position.y - cell), count: 10, speed: 4...9, size: 0.4...0.7, tint: Self.gold) }
            // The blast itself gathers for 0.46 s; it starts under the falling bomb, so both go off as one.
            return 0.32
        case "BoosterPotion":
            // The potion rises, tips over, and pours hearts of light over the board. The jewels beat with every splash.
            veil(board, strength: 0.34, hold: 1.05)
            node.position = CGPoint(x: position.x, y: position.y - cell * 3)
            node.setScale(0.3)
            node.run(.sequence([
                .group([easeOut(.move(to: CGPoint(x: position.x, y: position.y + cell * 1.4), duration: 0.30)), easeOut(.scale(to: 1.15, duration: 0.30))]), .scale(to: 1.0, duration: 0.07),
                easeIn(.rotate(toAngle: 0.35, duration: 0.10)), easeOut(.rotate(toAngle: -2.25, duration: 0.20)),
                .repeat(.sequence([.rotate(byAngle: 0.20, duration: 0.07), .rotate(byAngle: -0.20, duration: 0.07)]), count: 3),
                .group([.rotate(toAngle: 0, duration: 0.18), .scale(to: 1.5, duration: 0.18), .fadeOut(withDuration: 0.18)]), .removeFromParent()
            ]))
            for index in 0..<9 {
                let mouth = CGPoint(x: position.x + cell * 1.3, y: position.y + cell * 0.7)
                debris.burst(Self.heart, at: mouth, count: 3, speed: 4...12, size: 0.24...0.50, aim: -.pi / 2 + CGFloat(index % 3 - 1) * 0.6, cone: 1.2, delay: 0.64 + Double(index) * 0.05)
                debris.burst(.dust, at: mouth, count: 4, speed: 3...10, size: 0.4...0.9, aim: -.pi / 2, cone: 1.4, tint: index.isMultiple(of: 2) ? Self.rose : Self.gold, delay: 0.64 + Double(index) * 0.05)
            }
            for beat in 0..<3 {
                after(0.72 + Double(beat) * 0.13) { vfx in
                    vfx.show("BloomHeart", at: position, size: cell * (5 + 2.4 * CGFloat(beat)), duration: 0.42, grow: 1.12)
                    vfx.onShove?(position, 7, 7 + CGFloat(beat) * 2)
                }
            }
            return 1.14
        case "BoosterGift":
            // The present lands, rattles three times, and springs open.
            veil(board, strength: 0.26, hold: 0.80)
            node.position = CGPoint(x: position.x, y: position.y + cell * 5)
            let rattle = SKAction.sequence([.group([.rotate(toAngle: 0.13, duration: 0.05), .scaleY(to: 1.10, duration: 0.05)]), .group([.rotate(toAngle: -0.13, duration: 0.06), .scaleY(to: 0.94, duration: 0.06)])])
            node.run(.sequence([easeIn(.move(to: position, duration: 0.22)), .group([.scaleX(to: 1.24, duration: 0.05), .scaleY(to: 0.74, duration: 0.05)]), .scale(to: 1, duration: 0.08), .repeat(rattle, count: 3),
                                .group([.scaleX(to: 1.25, duration: 0.07), .scaleY(to: 0.70, duration: 0.07)]), .group([.scaleX(to: 1.1, duration: 0.10), .scaleY(to: 1.9, duration: 0.10), .fadeOut(withDuration: 0.12)]), .removeFromParent()]))
            for (index, name) in ["Ruby", "Sapphire", "Emerald", "Citrine", "Amethyst"].enumerated() { debris.burst(.chunk(name), at: position, count: 4, speed: 9...19, size: 0.28...0.5, aim: .pi / 2 + CGFloat(index - 2) * 0.35, cone: 0.5, lift: 4, delay: 0.76) }
            pop(0.74, wide: 7)
            return 0.80
        case "BoosterStarWand":
            // The wand draws an arc of stars and touches the jewel.
            let from = CGPoint(x: position.x - cell * 2.6, y: position.y + cell * 1.8), tip = CGPoint(x: position.x - cell * 0.75, y: position.y - cell * 0.75), path = CGMutablePath()
            node.position = from
            node.setScale(0.2)
            path.move(to: from)
            path.addQuadCurve(to: tip, control: CGPoint(x: position.x + cell * 2.4, y: position.y + cell * 3.2))
            node.run(.sequence([.group([easeOut(.scale(to: 1, duration: 0.14)), .rotate(toAngle: 0.4, duration: 0.14)]), .group([easeIn(.follow(path, asOffset: false, orientToPath: false, duration: 0.34)), .rotate(toAngle: -0.15, duration: 0.34)]),
                                .group([.scale(to: 1.15, duration: 0.05), .rotate(byAngle: -0.25, duration: 0.05)]), .wait(forDuration: 0.12), .group([.scale(to: 1.4, duration: 0.14), .fadeOut(withDuration: 0.14)]), .removeFromParent()]))
            for step in 0..<10 {
                let t = CGFloat(step) / 9, u = 1 - t, q = CGPoint(x: position.x + cell * 2.4, y: position.y + cell * 3.2)
                let spot = CGPoint(x: u * u * from.x + 2 * u * t * q.x + t * t * tip.x + cell * 0.6, y: u * u * from.y + 2 * u * t * q.y + t * t * tip.y + cell * 0.6)
                debris.burst(.star, at: spot, count: 1, speed: 1...4, size: 0.24...0.42, delay: 0.14 + 0.34 * Double(t.squareRoot()))
                debris.burst(.dust, at: spot, count: 3, speed: 1...4, size: 0.5...0.9, tint: Self.spectrum[step % 6], delay: 0.14 + 0.34 * Double(t.squareRoot()))
            }
            after(0.50) { vfx in vfx.whirl(at: position, size: cell * 4.6, duration: 0.55) }
            pop(0.50, wide: 4.6)
            return 0.60
        case "BoosterRockets":
            // The pair rises, shivers, and splits up along both lines.
            node.position = CGPoint(x: position.x, y: position.y - cell * 2)
            node.setScale(0.3)
            node.run(.sequence([.group([easeOut(.move(to: position, duration: 0.22)), easeOut(.scale(to: 1.12, duration: 0.22))]),
                                .repeat(.sequence([.moveBy(x: cell * 0.07, y: 0, duration: 0.025), .moveBy(x: -cell * 0.14, y: 0, duration: 0.05), .moveBy(x: cell * 0.07, y: 0, duration: 0.025)]), count: 3),
                                .group([.scaleX(to: 1.25, duration: 0.07), .scaleY(to: 0.78, duration: 0.07)]), .group([.scale(to: 1.8, duration: 0.08), .fadeOut(withDuration: 0.08)]), .removeFromParent()]))
            for index in 0..<7 { debris.burst(.spark, at: CGPoint(x: position.x, y: position.y - cell * 1.3), count: 4, speed: 7...15, size: 0.35...0.65, aim: -.pi / 2, cone: 0.8, tint: index.isMultiple(of: 2) ? Self.gold : Self.rose, delay: 0.12 + Double(index) * 0.055) }
            return 0.30   // the rockets need 0.30 s to ignite, under the pair
        default:
            // Extra moves and the rest: up with a turn, a deep breath, and a burst.
            veil(board, strength: 0.24, hold: 0.62)
            node.position = CGPoint(x: position.x, y: position.y - cell * 2.4)
            node.setScale(0.05)
            node.zRotation = -1.2
            node.run(.sequence([.group([easeOut(.scale(to: 1.20, duration: 0.26)), easeOut(.move(to: position, duration: 0.26)), easeOut(.rotate(toAngle: 0.10, duration: 0.26))]), .group([.scale(to: 0.94, duration: 0.09), .rotate(toAngle: 0, duration: 0.09)]),
                                .scale(to: 1.06, duration: 0.09), .wait(forDuration: 0.10), .group([easeIn(.scale(to: 1.8, duration: 0.14)), .fadeOut(withDuration: 0.14)]), .removeFromParent()]))
            dust(7, 0.10, 0.06)
            pop(0.56, wide: 6.4)
            return 0.62
        }
    }

    // MARK: Rare rewards

    /// Returns how long to hold the turn while the reward is presented.
    func present(_ reward: RareReward, board: Board, multiplier: Int) -> TimeInterval {
        switch reward.kind {
        case .heartlightJewel: return heartlightForged(reward, board: board)
        case .prismaticSurge: return prismaticSurge(reward, board: board)
        case .heartlightOverdrive: return overdrive(reward, board: board, multiplier: multiplier)
        }
    }

    private func heartlightForged(_ reward: RareReward, board: Board) -> TimeInterval {
        let focus = centroid(reward.points.map(board.center))
        callout("HEARTLIGHT GEM", tint: Self.rose, board: board, size: 0.44, hold: 0.70, clearOf: focus)
        guard !reduceMotion else { return 0.10 }
        veil(board, strength: 0.38, hold: 0.62)
        for (index, point) in reward.points.enumerated() {
            let center = board.center(point)
            after(Double(index) * 0.05) { vfx in
                vfx.beam(from: center, to: focus, tint: Self.rose, width: board.cell * 0.8, duration: 0.45)
                vfx.flash("FXSpark", at: center, tint: Self.gold, size: board.cell * 1.8, duration: 0.45, grow: 1.2, spin: 1.2)
            }
        }
        flash("FXArc", at: focus, tint: Self.rose, size: board.cell * 4.2, duration: 0.50, grow: 0.35, spin: -3)
        let jewel = sprite("HeartlightWrappedJewel", at: focus, tint: nil, size: board.cell * 1.5, additive: false)
        jewel.zPosition = 7
        jewel.setScale(0.05)
        jewel.run(.sequence([
            .wait(forDuration: 0.30), easeOut(.scale(to: 1.7, duration: 0.18)), .scale(to: 1.35, duration: 0.10), .scale(to: 1.45, duration: 0.08),
            .wait(forDuration: 0.18), easeIn(.scale(to: 0.7, duration: 0.14)), .removeFromParent()
        ]))
        after(0.34) { vfx in
            vfx.paint("VFXBloom", at: focus, size: board.cell * 4.0, duration: 0.50, grow: 1.1)
            vfx.ring(at: focus, tint: Self.rose, size: board.cell * 4.2, duration: 0.40)
            vfx.debris.burst(.magic, at: focus, count: 3, speed: 1...4, size: 2.0...2.8)
            vfx.debris.burst(.opal, at: focus, count: 14, speed: 6...14, size: 0.2...0.42, lift: 5)
            vfx.debris.burst(.star, at: focus, count: 5, speed: 5...10, size: 0.26...0.42, lift: 6)
            vfx.onShove?(focus, 3.2, 8)
            vfx.sparkle(at: focus, tint: Self.gold, count: 32, speed: board.cell * 4, spread: board.cell * 0.4)
            vfx.shake(board.cell * 0.08)
        }
        return 0.95
    }

    /// The board darkens, a galaxy opens over it, and comets plant power-ups.
    private func prismaticSurge(_ reward: RareReward, board: Board) -> TimeInterval {
        let names = ["PRISMATIC SURGE", "GRAND SURGE", "ROYAL SURGE"], tier = min(3, max(1, reward.tier))
        callout(names[tier - 1], tint: Self.spectrum[4], board: board, size: 0.50 + CGFloat(tier) * 0.04, hold: 1.05, clearOf: board.middle)
        guard !reduceMotion else { return 0.20 }
        let first = 0.92, landing = first + Double(reward.points.count) * 0.16 + 0.34
        veil(board, strength: 0.66, hold: landing)

        for (index, spec) in [(size: CGFloat(0.98), turn: CGFloat(-10), alpha: CGFloat(1)), (size: 0.62, turn: 14, alpha: 0.85)].enumerated() {
            let vortex = sprite("SurgeVortex", at: board.middle, tint: nil, size: board.rect.width * spec.size, additive: index == 1)
            vortex.zPosition = 1 + CGFloat(index) * 0.1
            vortex.alpha = 0
            vortex.setScale(0.1)
            vortex.run(.rotate(byAngle: spec.turn, duration: landing + 0.5))
            vortex.run(.sequence([
                .group([.fadeAlpha(to: spec.alpha, duration: 0.25), easeOut(.scale(to: 0.92, duration: 0.60))]), .scale(to: 1.10, duration: max(0.1, landing - 0.60)),
                .group([.scale(to: 1.6, duration: 0.42), .fadeOut(withDuration: 0.42)]), .removeFromParent()
            ]))
        }
        // Stars are pulled into the spiral before anything is given back.
        for index in 0..<18 {
            let angle = CGFloat(index) / 18 * .pi * 2, start = CGPoint(x: board.middle.x + cos(angle) * board.rect.width * 0.62, y: board.middle.y + sin(angle) * board.rect.width * 0.62)
            let path = CGMutablePath()
            path.move(to: start)
            path.addQuadCurve(to: board.middle, control: CGPoint(x: board.middle.x + cos(angle + 1.2) * board.rect.width * 0.46, y: board.middle.y + sin(angle + 1.2) * board.rect.width * 0.46))
            let star = sprite("FXSpark", at: start, tint: Self.spectrum[index % 6], size: board.cell * CGFloat.random(in: 0.7...1.3))
            star.alpha = 0
            star.zPosition = 3
            star.run(.sequence([.wait(forDuration: Double(index % 6) * 0.07), .fadeIn(withDuration: 0.1),
                                easeIn(.follow(path, asOffset: false, orientToPath: false, duration: 0.55)), .removeFromParent()]))
        }
        let core = sprite("ComboSurge", at: board.middle, tint: nil, size: board.cell * 4.6, additive: false)
        core.zPosition = 7
        core.setScale(0.05)
        core.run(.sequence([
            .wait(forDuration: 0.30), easeOut(.scale(to: 1.25, duration: 0.34)), .scale(to: 1.05, duration: 0.16),
            .repeat(.sequence([.scale(to: 1.18, duration: 0.10), .scale(to: 1.02, duration: 0.10)]), count: max(1, reward.points.count)),
            .group([.scale(to: 2.6, duration: 0.24), .fadeOut(withDuration: 0.24)]), .removeFromParent()
        ]))

        for (index, point) in reward.points.enumerated() {
            let end = board.center(point), tint = Self.spectrum[(index * 2) % Self.spectrum.count], launch = first + Double(index) * 0.16
            let path = CGMutablePath()
            path.move(to: board.middle)
            path.addQuadCurve(to: end, control: CGPoint(x: (board.middle.x + end.x) / 2 + (index.isMultiple(of: 2) ? 1 : -1) * board.cell * 2.0,
                                                       y: max(board.middle.y, end.y) + board.cell * 1.6))
            let comet = sprite("FXSpark", at: board.middle, tint: tint, size: board.cell * 2.4)
            comet.alpha = 0
            comet.zPosition = 8
            comet.run(.sequence([.wait(forDuration: launch), .fadeIn(withDuration: 0.03),
                                 easeIn(.follow(path, asOffset: false, orientToPath: false, duration: 0.36)), .removeFromParent()]))
            after(launch) { $0.flash("FXArc", at: board.middle, tint: tint, size: board.cell * 2.6, duration: 0.40, grow: 1.7, spin: 1.5) }
            after(launch + 0.36) { vfx in
                vfx.ring(at: end, tint: tint, size: board.cell * 2.8, duration: 0.34)
                vfx.debris.burst(.star, at: end, count: 4, speed: 5...11, size: 0.24...0.42, lift: 5)
                vfx.debris.burst(.spark, at: end, count: 10, speed: 9...18, size: 0.35...0.7, tint: tint)
                vfx.debris.burst(.dust, at: end, count: 9, speed: 3...8, size: 0.4...0.8, tint: Self.gold)
                vfx.onShove?(end, 2.2, 7)
                vfx.sparkle(at: end, tint: tint, count: 20, speed: board.cell * 2.8, spread: board.cell * 0.2)
                vfx.shake(board.cell * 0.10)
            }
        }
        return landing + 0.36
    }

    /// The crest assembles from four sides, gold rings lock around it, and
    /// ribbons of light and confetti burst across the board.
    private func overdrive(_ reward: RareReward, board: Board, multiplier: Int) -> TimeInterval {
        let numerals = ["I", "II", "III"], tier = min(3, max(1, reward.tier))
        callout("OVERDRIVE \(numerals[tier - 1])  ×\(multiplier)", tint: Self.gold, board: board, size: 0.52 + CGFloat(tier) * 0.04, hold: 1.15, clearOf: CGPoint(x: board.middle.x, y: board.middle.y + 1))
        guard !reduceMotion else { return 0.25 }
        veil(board, strength: 0.60, hold: 1.30)
        let centre = CGPoint(x: board.middle.x, y: board.middle.y + board.cell * 0.5), lock = 0.46

        for index in 0..<4 {
            // Four wedges of light rush in and lock together.
            let angle = CGFloat(index) * .pi / 2, start = CGPoint(x: centre.x + cos(angle) * board.rect.width * 0.7, y: centre.y + sin(angle) * board.rect.width * 0.7)
            let wedge = sprite("FXBolt", at: start, tint: index.isMultiple(of: 2) ? Self.gold : Self.rose, size: board.cell * 2.6)
            wedge.zRotation = angle + .pi / 2
            wedge.run(.sequence([easeIn(.move(to: centre, duration: lock)), .removeFromParent()]))
        }
        for index in 0...tier {
            let ring = sprite("FXArc", at: centre, tint: index.isMultiple(of: 2) ? Self.gold : Self.rose, size: board.rect.width * (0.56 + 0.15 * CGFloat(index)))
            ring.zPosition = 1
            ring.alpha = 0
            ring.setScale(1.7)
            ring.run(.sequence([
                .wait(forDuration: 0.10 + Double(index) * 0.10),
                .group([.fadeAlpha(to: 0.95, duration: 0.16), easeOut(.scale(to: 1, duration: 0.34)), .rotate(byAngle: index.isMultiple(of: 2) ? 2.4 : -2.4, duration: 0.34)]),
                .group([.rotate(byAngle: index.isMultiple(of: 2) ? 2.2 : -2.2, duration: 0.72), .scale(to: 1.08, duration: 0.72)]),
                .group([.fadeOut(withDuration: 0.30), .scale(to: 1.7, duration: 0.30)]), .removeFromParent()
            ]))
        }
        wingedHeart(at: centre, side: board.cell * (3.7 + 0.25 * CGFloat(tier)), delay: lock - 0.06, beats: [lock + 0.42, lock + 0.70], ends: lock + 0.98)
        // Each heartbeat sends out a heart of light.
        for (index, beat) in [lock + 0.02, lock + 0.42, lock + 0.70].enumerated() {
            after(beat) { vfx in
                vfx.heartRing(at: centre, size: board.cell * (5.4 + CGFloat(index) * 0.8), duration: 0.62)
                vfx.debris.burst(Self.heart, at: centre, count: 3 + tier, speed: 7...15, size: 0.34...0.62, lift: 7, spread: 0.7)
            }
        }
        after(lock) { vfx in
            vfx.flash("FXRays", at: centre, tint: Self.gold, size: board.rect.width * 1.5, duration: 1.10, grow: 1.15, spin: 0.8)
            vfx.paint("VFXBurst", at: centre, size: board.cell * 6.5, duration: 0.80, grow: 1.1, spin: 0.4)
            vfx.shake(board.cell * (0.18 + 0.06 * CGFloat(tier)))
            vfx.ring(at: centre, tint: .white, size: board.rect.width * 0.9, duration: 0.42)
            vfx.ring(at: centre, tint: Self.gold, size: board.rect.width * 1.2, duration: 0.60, delay: 0.07)
            for kind in GemKind.allCases {
                vfx.debris.burst(.chunk(kind.artName), at: centre, count: 3 + tier, speed: 9...22, size: 0.24...0.5, lift: 6, spread: 0.6)
            }
            vfx.debris.burst(.star, at: centre, count: 8 + tier * 3, speed: 8...18, size: 0.30...0.55, lift: 8, spread: 0.6)
            vfx.debris.burst(.spark, at: centre, count: 24, speed: 16...34, size: 0.6...1.1, tint: Self.gold)
            for tint in [Self.rose, Self.gold, Self.rose] { vfx.debris.burst(.dust, at: centre, count: 14, speed: 6...18, size: 0.5...1.1, lift: 3, spread: 0.6, tint: tint) }
            vfx.debris.burst(.dust, at: centre, count: 40, speed: 5...20, size: 0.4...0.9, lift: 3, spread: 0.8, tint: Self.gold)
            vfx.onShove?(centre, 8, 16)
        }
        for column in 0..<GameEngine.size {
            let foot = board.center(GridPoint(row: GameEngine.size - 1, column: column))
            after(lock + 0.12 + Double(abs(Double(column) - 3.5)) * 0.07) { $0.pillar(at: foot, board: board) }
        }
        for x in [board.rect.minX, board.rect.maxX] {
            after(lock + 0.2) {
                $0.sparkle(at: CGPoint(x: x, y: board.rect.minY), tint: Self.gold, count: 30 + tier * 10, speed: board.cell * 9, spread: board.cell * 0.4,
                           angle: .pi / 2 + (x == board.rect.minX ? -0.35 : 0.35), cone: 0.6)
            }
        }
        for index in 0..<4 { after(lock + 0.3 + Double(index) * 0.10) { $0.butterfly(from: centre, index: index, board: board) } }
        return 1.44
    }

    // MARK: Golden Key and Meteor Shower

    /// The key rises, turns in the air with a click, and sends one ray of gold to everything that is shut.
    func turnKey(_ targets: [GridPoint], board: Board) -> PowerPlan {
        var plan = PowerPlan()
        let heart = CGPoint(x: board.middle.x, y: board.middle.y + board.cell * 0.4), side = board.cell * 3.1, click = 0.62
        for (index, point) in targets.enumerated() {
            let goal = board.center(point), launch = click + 0.05 + Double(index % 12) * 0.035
            let lands = reduceMotion ? 0.1 : launch + 0.20 + 0.02 * Double(hypot(goal.x - heart.x, goal.y - heart.y) / board.cell)
            plan.hit(point, at: lands, .match)
            guard !reduceMotion else { continue }
            let ray = sprite("SolidSpark", at: heart, tint: Self.gold, size: board.cell * 1.3)
            ray.zPosition = 8
            ray.alpha = 0
            ray.zRotation = atan2(goal.y - heart.y, goal.x - heart.x)
            ray.run(.sequence([.wait(forDuration: launch), .fadeIn(withDuration: 0.02), easeIn(.move(to: goal, duration: lands - launch)), .removeFromParent()]))
            for step in 1...4 {
                let t = CGFloat(step) / 5
                debris.burst(.dust, at: CGPoint(x: heart.x + (goal.x - heart.x) * t, y: heart.y + (goal.y - heart.y) * t), count: 1, speed: 0.3...1.5, size: 0.4...0.8, tint: Self.gold, delay: launch + (lands - launch) * Double(t.squareRoot()))
            }
            ring(at: goal, tint: Self.gold, size: board.cell * 2.1, duration: 0.30, delay: lands)
            debris.burst(.spark, at: goal, count: 7, speed: 7...14, size: 0.35...0.6, tint: Self.gold, delay: lands)
            debris.burst(.star, at: goal, count: 1, speed: 3...7, size: 0.26...0.38, lift: 5, delay: lands)
        }
        plan.wait(for: (plan.hits.values.map(\.time).max() ?? click) + 0.18)
        guard !reduceMotion else { return plan }
        let key = sprite("BoosterKey", at: CGPoint(x: heart.x, y: heart.y - board.cell * 1.6), tint: nil, size: side, additive: false)
        key.zPosition = 9
        key.setScale(0.1)
        key.zRotation = 0.5
        key.run(.sequence([
            .group([easeOut(.scale(to: 1.08, duration: 0.24)), easeOut(.move(to: heart, duration: 0.28)), .rotate(toAngle: 0.15, duration: 0.28)]),
            .rotate(toAngle: 0.35, duration: 0.10), easeIn(.rotate(toAngle: -1.35, duration: 0.24)),
            .scale(to: 1.22, duration: 0.07), .scale(to: 1.05, duration: 0.08), .wait(forDuration: 0.30),
            .group([.scale(to: 1.6, duration: 0.18), .fadeOut(withDuration: 0.18)]), .removeFromParent()
        ]))
        for index in 0..<6 { debris.burst(.dust, at: heart, count: 3, speed: 1...4, size: 0.35...0.7, spread: 0.9, tint: index.isMultiple(of: 2) ? Self.gold : Self.rose, delay: 0.10 + Double(index) * 0.07) }
        after(click) { vfx in
            vfx.flash("FXRays", at: heart, tint: Self.gold, size: board.cell * 9, duration: 0.85, grow: 1.2, spin: 0.8)
            vfx.ring(at: heart, tint: Self.gold, size: board.cell * 4.4, duration: 0.36)
            vfx.debris.burst(.star, at: heart, count: 10, speed: 7...15, size: 0.28...0.48, lift: 5)
            vfx.debris.burst(.spark, at: heart, count: 18, speed: 10...22, size: 0.4...0.8, tint: Self.gold)
            vfx.shake(board.cell * 0.14)
        }
        return plan
    }

    /// Rocks from the night sky, each with its own fire behind it. The board shakes under every one.
    func meteors(_ impacts: [GridPoint], targets: Set<GridPoint>, board: Board) -> PowerPlan {
        var plan = PowerPlan()
        let flight = 0.46, cell = board.cell
        for (index, point) in impacts.enumerated() {
            let goal = board.center(point), launch = 0.08 + Double(index) * 0.17, lands = reduceMotion ? 0.1 : launch + flight
            for target in [point] + GridPoint.neighbours(of: point) where targets.contains(target) { plan.hit(target, at: lands + (target == point ? 0 : 0.05), .blast(goal)) }
            guard !reduceMotion else { continue }
            let from = CGPoint(x: goal.x + cell * 6.2, y: goal.y + cell * 7.4), lean = atan2(goal.y - from.y, goal.x - from.x)
            // A shadow on the board says where it will come down.
            let mark = sprite("FXGlow", at: goal, tint: Self.ember, size: cell * 2.4)
            mark.zPosition = 4
            mark.alpha = 0
            mark.run(.sequence([.wait(forDuration: max(0, launch - 0.08)), .fadeAlpha(to: 0.9, duration: 0.10), .repeat(.sequence([.scale(to: 0.75, duration: 0.08), .scale(to: 1, duration: 0.08)]), count: 3), .removeFromParent()]))
            let rock = sprite("MeteorRock", at: from, tint: nil, size: cell * 1.5, additive: false)
            rock.zPosition = 9
            rock.alpha = 0
            rock.run(.sequence([.wait(forDuration: launch), .fadeIn(withDuration: 0.02), .group([easeIn(.move(to: goal, duration: flight)), .rotate(byAngle: -5, duration: flight), .scale(to: 0.92, duration: flight)]), .removeFromParent()]))
            let tail = sprite("FXGlow", at: from, tint: Self.ember, size: cell * 2.6)
            tail.zPosition = 8
            tail.alpha = 0
            tail.run(.sequence([.wait(forDuration: launch), .fadeAlpha(to: 0.95, duration: 0.03), easeIn(.move(to: goal, duration: flight)), .removeFromParent()]))
            for step in 1..<10 {
                let share = CGFloat(step) / 10, way = share * share, spot = CGPoint(x: from.x + (goal.x - from.x) * way, y: from.y + (goal.y - from.y) * way)
                guard board.rect.insetBy(dx: -cell * 1.5, dy: -cell * 1.5).contains(spot) else { continue }
                let time = launch + flight * Double(share)
                debris.burst(.fire, at: spot, count: 2, speed: 1...4, size: 1.0...1.6, aim: lean + .pi, cone: 0.6, spread: 0.12, delay: time)
                debris.burst(.spark, at: spot, count: 2, speed: 6...13, size: 0.3...0.65, aim: lean + .pi, cone: 0.9, tint: step.isMultiple(of: 2) ? Self.gold : Self.rose, delay: time)
            }
            after(lands) { vfx in
                vfx.explode(at: goal, board: board, power: index == 0 ? 1.15 : 0.9)
            }
        }
        plan.wait(for: (plan.hits.values.map(\.time).max() ?? 0) + 0.34)
        return plan
    }

    private static let ember = UIColor(red: 1, green: 0.45, blue: 0.12, alpha: 1)

    /// One landing: a white flash, fire, smoke, sparks, and a wave through the jewels around it.
    private func explode(at position: CGPoint, board: Board, power: CGFloat) {
        let cell = board.cell
        flash("FXGlow", at: position, tint: .white, size: cell * 3.4 * power, duration: 0.18, grow: 1.3)
        ring(at: position, tint: Self.ember, size: cell * 4.2 * power, duration: 0.34)
        debris.burst(.fire, at: position, count: 5, speed: 3...8, size: 1.3...2.1)
        flash("BloomBurst", at: position, tint: .white, size: board.cell * 4.4, duration: 0.40, grow: 1.15, spin: 0.4)
        debris.burst(.spark, at: position, count: 14, speed: 10...24, size: 0.4...0.85, tint: Self.gold)
        debris.burst(.stone, at: position, count: 5, speed: 6...15, size: 0.18...0.36, lift: 6, tint: UIColor(red: 0.62, green: 0.25, blue: 0.95, alpha: 1))
        debris.burst(.star, at: position, count: 3, speed: 6...13, size: 0.26...0.42, lift: 6)
        onShove?(position, 2.8 * power, 11)
        shake(cell * 0.15 * power)
    }

    // MARK: Named pairs

    /// Once the blast has passed, the pair shows its emblem and its name, and leaves in a shower of stars.
    func salute(_ combo: PowerCombo, at position: CGPoint, board: Board) {
        let storm = combo == .colorStorm, half = board.cell * 2.1
        let spot = CGPoint(x: min(board.rect.maxX - half, max(board.rect.minX + half, position.x)), y: min(board.rect.maxY - half, max(board.rect.minY + half, position.y)))
        callout(storm ? "COLOR STORM!" : "CROSS BLAST!", tint: storm ? Self.spectrum[4] : Self.gold, board: board, size: 0.50, hold: 0.75, clearOf: spot)
        guard !reduceMotion else { return }
        let emblem = sprite(storm ? "ComboColorStorm" : "ComboCrossBlast", at: spot, tint: nil, size: board.cell * 4.4, additive: false)
        emblem.zPosition = 8
        emblem.setScale(0.1)
        emblem.run(.sequence([
            easeOut(.scale(to: 1.18, duration: 0.16)), .scale(to: 0.96, duration: 0.08), .scale(to: 1, duration: 0.06), .wait(forDuration: 0.34),
            .group([.scale(to: 1.5, duration: 0.18), .fadeOut(withDuration: 0.18)]), .removeFromParent()
        ]))
        flash("FXRays", at: spot, tint: storm ? Self.spectrum[4] : Self.gold, size: board.cell * 6, duration: 0.7, grow: 1.1, spin: 0.6)
        after(0.62) { vfx in
            vfx.ring(at: spot, tint: Self.gold, size: board.cell * 3.4, duration: 0.32)
            vfx.debris.burst(.star, at: spot, count: 9, speed: 6...14, size: 0.24...0.42, lift: 5)
            for index in 0..<6 { vfx.debris.burst(.spark, at: spot, count: 3, speed: 9...17, size: 0.35...0.65, tint: storm ? Self.spectrum[index % Self.spectrum.count] : Self.gold) }
        }
    }

    // MARK: Overdrive's heart wave

    /// Cut heart crystals. They tumble, bounce on the frame and settle like any other splinter.
    private static let heart = DebrisField.Material(textures: ["ChunkHeart1", "ChunkHeart1", "ChunkHeart2"], gravity: -24, drag: 0.8, bounce: 0.56, spin: 9, life: 1.0...1.7, level: 5)

    /// The heart's outline, one unit from its middle to its widest point.
    private static let outline: [CGPoint] = (0..<72).map { step in
        let t = CGFloat(step) / 72 * .pi * 2, s = sin(t)
        return CGPoint(x: s * s * s, y: (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)) / 16 + 0.08)
    }

    /// How large the heart has to be, in units, for its line to pass through `offset`.
    private static func reachOfHeart(to offset: CGPoint) -> CGFloat {
        let far = hypot(offset.x, offset.y)
        guard far > 0.01 else { return 0 }
        let near = outline.max { a, b in
            (a.x * offset.x + a.y * offset.y) / max(0.01, hypot(a.x, a.y)) < (b.x * offset.x + b.y * offset.y) / max(0.01, hypot(b.x, b.y))
        } ?? CGPoint(x: 1, y: 0)
        return far / max(0.2, hypot(near.x, near.y))
    }

    /// A luminous heart that grows out of `position` and thins away.
    func heartRing(at position: CGPoint, size: CGFloat, duration: TimeInterval, delay: TimeInterval = 0, turn: CGFloat = 0, glow: CGFloat = 1) {
        guard !reduceMotion else { return }
        let node = sprite("VFXHeartWave", at: position, tint: nil, size: size)
        node.zPosition = 6
        node.zRotation = turn
        node.alpha = 0
        node.setScale(0.12)
        node.run(.sequence([
            .wait(forDuration: delay), .fadeAlpha(to: glow, duration: 0.03),
            .group([easeOut(.scale(to: 1, duration: duration)), .rotate(toAngle: 0, duration: duration),
                    .sequence([.wait(forDuration: duration * 0.62), .fadeOut(withDuration: duration * 0.38)])]),
            .removeFromParent()
        ]))
    }

    /// Overdrive lets go: a heart of light sweeps outward from the crest. Every jewel shatters to crystal as the line
    /// crosses it, power gems on the way go off, and fresh jewels rain in along shafts of light once it has passed.
    func heartWave(tier: Int, activations: [SpecialActivation], targets: Set<GridPoint>, board: Board) -> PowerPlan {
        guard !reduceMotion else { return activate(activations, targets: targets, board: board) }
        let heart = RareMatchRules.overdriveHeart(tier: tier), rows = heart.map(\.row)
        let middle = CGFloat((rows.min() ?? 0) + (rows.max() ?? 7)) / 2, cell = board.cell
        let centre = CGPoint(x: board.middle.x, y: board.rect.maxY - (middle + 0.5) * cell)
        let widest = CGFloat(tier) + 1.35, sweep = 0.40 + 0.10 * Double(tier), start = 0.06
        var plan = PowerPlan()
        for point in heart where targets.contains(point) {
            let spot = board.center(point), reach = Self.reachOfHeart(to: CGPoint(x: (spot.x - centre.x) / cell, y: (spot.y - centre.y) / cell)) / widest
            // The line slows as it opens, so arrival follows the inverse of an ease-out.
            let time = start + sweep * Double(1 - max(0, 1 - min(1, reach)).squareRoot())
            plan.hit(point, at: time, .crystal(centre))
            after(max(0, time - 0.05)) { vfx in
                vfx.flash("FXGlow", at: spot, tint: (point.row + point.column).isMultiple(of: 2) ? Self.rose : Self.gold, size: cell * 1.3, duration: 0.24, grow: 1.1)
            }
        }
        plan = activate(activations, targets: targets, board: board, wave: plan)

        // Three hearts, one inside the other. The art's own line sits at 0.36 of its width.
        let full = widest * cell / 0.36
        for (index, share) in [CGFloat(1), 0.86, 1.22].enumerated() {
            heartRing(at: centre, size: full * share, duration: sweep * (index == 2 ? 1.5 : 1.12), delay: Double(index) * 0.09, turn: index == 1 ? 0.22 : index == 2 ? -0.16 : 0, glow: index == 0 ? 0.42 : 0.18)
        }
        flash("FXRays", at: centre, tint: Self.rose, size: board.rect.width * 1.5, duration: 0.95, grow: 1.2, spin: -0.9)
        show("BloomHeart", at: centre, size: full * 1.5, duration: sweep * 1.5, grow: 1.10)
        show("BloomBurst", at: centre, size: cell * (4 + CGFloat(tier)), duration: 0.42, grow: 1.2, spin: 0.4)
        shake(cell * (0.16 + 0.05 * CGFloat(tier)))
        onShove?(centre, 6 + CGFloat(tier) * 2, 16)
        debris.burst(Self.heart, at: centre, count: 10 + tier * 5, speed: 8...20, size: 0.34...0.74, lift: 8, spread: 0.5)
        debris.burst(.star, at: centre, count: 6 + tier * 2, speed: 9...19, size: 0.26...0.46, lift: 7, spread: 0.4)
        // Fairy dust is shed by the line itself, so the heart can still be read after it has gone.
        for (stage, share) in [CGFloat(0.45), 0.75, 1].enumerated() {
            let time = start + sweep * Double(1 - (1 - share).squareRoot())
            for index in stride(from: stage, to: Self.outline.count, by: 5) {
                let mark = Self.outline[index], spot = CGPoint(x: centre.x + mark.x * widest * share * cell, y: centre.y + mark.y * widest * share * cell)
                guard board.rect.contains(spot) else { continue }
                debris.burst(.dust, at: spot, count: 1, speed: 1...4, size: 0.4...0.9, aim: atan2(mark.y, mark.x), cone: 0.9, lift: 1, spread: 0.1, tint: index.isMultiple(of: 2) ? Self.gold : Self.rose, delay: time)
            }
        }
        // Then the new jewels come, each column down its own shaft of light.
        for column in Set(targets.map(\.column)) {
            let top = CGPoint(x: board.center(GridPoint(row: 0, column: column)).x, y: board.rect.maxY), tint = Self.spectrum[column % Self.spectrum.count]
            let foot = targets.filter { $0.column == column }.map(\.row).max() ?? 0
            after(plan.settles + Double(abs(CGFloat(column) - 3.5)) * 0.05) { vfx in
                vfx.beam(from: top, to: board.center(GridPoint(row: foot, column: column)), tint: tint, width: cell * 1.5, duration: 0.62)
                vfx.debris.burst(.dust, at: top, count: 4, speed: 5...13, size: 0.4...0.8, aim: -.pi / 2, cone: 0.35, spread: 0.3, tint: tint)
                vfx.debris.burst(.star, at: top, count: 1, speed: 3...8, size: 0.24...0.36, aim: -.pi / 2, cone: 0.5, spread: 0.3)
            }
        }
        return plan
    }

    /// The crest comes back for a moment and gives its power gems to the board, one heart comet each.
    func crown(_ planted: [SpecialActivation], board: Board) -> [GridPoint: TimeInterval] {
        guard !reduceMotion else { return Dictionary(uniqueKeysWithValues: planted.map { ($0.point, 0.02) }) }
        let origin = CGPoint(x: board.middle.x, y: board.middle.y + board.cell * 0.5), first = 0.36, step = 0.15, flight = 0.42
        // It beats once for every power gem it gives away.
        wingedHeart(at: origin, side: board.cell * 3.0, delay: 0, beats: planted.indices.map { first + Double($0) * step }, ends: first + step * Double(max(1, planted.count)) + 0.06)
        flash("FXRays", at: origin, tint: Self.gold, size: board.cell * 6, duration: 0.7, grow: 1.1, spin: 0.7)
        var landings: [GridPoint: TimeInterval] = [:]
        for (index, activation) in planted.enumerated() {
            let goal = board.center(activation.point), launch = first + Double(index) * step, bend: CGFloat = index.isMultiple(of: 2) ? 1 : -1
            landings[activation.point] = launch + flight
            let path = CGMutablePath(), control = CGPoint(x: (origin.x + goal.x) / 2 + bend * board.cell * 2.2, y: max(origin.y, goal.y) + board.cell * 1.6)
            path.move(to: origin)
            path.addQuadCurve(to: goal, control: control)
            let comet = sprite("ChunkHeart1", at: origin, tint: nil, size: board.cell * 0.95, additive: false)
            comet.zPosition = 9
            comet.alpha = 0
            comet.run(.sequence([.wait(forDuration: launch), .fadeIn(withDuration: 0.02),
                                 .group([easeIn(.follow(path, asOffset: false, orientToPath: false, duration: flight)), .rotate(byAngle: bend * 6.28, duration: flight)]), .removeFromParent()]))
            // The tail: dust left hanging where the comet has been.
            for mark in 1...7 {
                let t = CGFloat(mark) / 8, spot = CGPoint(x: (1 - t) * (1 - t) * origin.x + 2 * t * (1 - t) * control.x + t * t * goal.x, y: (1 - t) * (1 - t) * origin.y + 2 * t * (1 - t) * control.y + t * t * goal.y)
                debris.burst(.dust, at: spot, count: 2, speed: 0.4...2, size: 0.5...0.9, tint: mark.isMultiple(of: 2) ? Self.gold : Self.rose, delay: launch + flight * Double(t.squareRoot()))
            }
            after(launch + flight) { vfx in
                vfx.heartRing(at: goal, size: board.cell * 3.6, duration: 0.46)
                vfx.debris.burst(Self.heart, at: goal, count: 5, speed: 5...12, size: 0.24...0.42, lift: 5)
                vfx.debris.burst(.spark, at: goal, count: 9, speed: 8...16, size: 0.35...0.65, tint: Self.gold)
                vfx.onShove?(goal, 2.4, 7)
                vfx.shake(board.cell * 0.07)
            }
        }
        return landings
    }
}
