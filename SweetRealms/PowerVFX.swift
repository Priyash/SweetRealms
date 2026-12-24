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

        mutating func hit(_ point: GridPoint, at time: TimeInterval, _ style: ClearStyle) {
            holds[point.column] = max(holds[point.column] ?? 0, time)
            if let known = hits[point], known.time <= time { return }
            hits[point] = Hit(time: time, style: style)
        }
    }

    func activate(_ activations: [SpecialActivation], targets: Set<GridPoint>, board: Board) -> PowerPlan {
        var plan = PowerPlan()
        guard !reduceMotion else {
            for activation in activations.prefix(8) {
                flash("FXGlow", at: board.center(activation.point), tint: Self.gold, size: board.cell * 2, duration: 0.18, grow: 1.05)
            }
            for target in targets { plan.hit(target, at: 0.08, .match) }
            return plan
        }
        let shown = activations.filter { $0.power != .none }
        // Every power-up that fires is shown, however many there are.
        let staged = shown
        let spacing = staged.count > 8 ? 0.55 / Double(staged.count) : staged.count > 4 ? 0.09 : 0.16
        for (index, activation) in staged.enumerated() {
            let delay = Double(index) * spacing
            plan.fuses[activation.point] = delay
            plan.holds[min(max(activation.point.column, 0), GameEngine.size - 1)] = max(plan.holds[activation.point.column] ?? 0, delay)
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
        return plan
    }

    private func reach(_ a: GridPoint, _ b: GridPoint) -> CGFloat { hypot(CGFloat(a.row - b.row), CGFloat(a.column - b.column)) }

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
            debris.burst(.smoke, at: end, count: 2, speed: 1...3, size: 1.1...1.6, aim: back, cone: 1.6, delay: launch + time)
        }
    }

    /// Two rockets lift, recoil and tear along the line, trailing fire and smoke.
    private func rocket(from point: GridPoint, horizontal: Bool, targets: Set<GridPoint>, board: Board,
                        delay: TimeInterval, plan: inout PowerPlan) {
        let origin = board.center(point), launch = delay + 0.30, crossing = 0.52, travel = board.rect.width * 1.12
        sweep(from: origin, cell: point, horizontal: horizontal, targets: targets, board: board, launch: launch, crossing: crossing, plan: &plan)
        let art = RealmArt.texture("RocketVertical").size()
        for direction in [CGFloat(-1), 1] {
            let unit = horizontal ? CGPoint(x: direction, y: 0) : CGPoint(x: 0, y: direction)
            let craft = sprite("RocketVertical", at: origin, tint: nil, size: board.cell, additive: false)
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
                debris.burst(.fire, at: spot, count: 1, speed: 1...3, size: 1.1...1.6, aim: back, cone: 0.7, delay: time)
                if step.isMultiple(of: 2) { debris.burst(.smoke, at: spot, count: 1, speed: 0.6...2.2, size: 0.8...1.2, aim: back, cone: 2.2, delay: time + 0.08) }
                debris.burst(.spark, at: spot, count: 2, speed: 7...14, size: 0.3...0.6, aim: back, cone: 0.9, tint: Self.gold, delay: time)
            }
        }
        after(launch) { vfx in
            vfx.ring(at: origin, tint: Self.gold, size: board.cell * 2.6, duration: 0.28)
            vfx.debris.burst(.smoke, at: origin, count: 3, speed: 3...6, size: 0.8...1.2)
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
            vfx.debris.burst(.magic, at: origin, count: 1, speed: 0...0.1, size: 2.8...3.2)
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
                let pool = vfx.sprite("SurgeVortex", at: origin, tint: nil, size: cell * (index == 0 ? 8.6 : 5.2), additive: true)
                pool.zPosition = 5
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
            vfx.debris.burst(.magic, at: origin, count: 3, speed: 1...4, size: 2.4...3.4)
            vfx.debris.burst(.smoke, at: origin, count: 5, speed: 3...8, size: 1.0...1.6)
            for (index, tint) in Self.spectrum.enumerated() { vfx.debris.burst(.spark, at: origin, count: 5, speed: 12...28, size: 0.45...0.9, aim: CGFloat(index), tint: tint) }
            vfx.debris.burst(.star, at: origin, count: 8, speed: 8...16, size: 0.3...0.5, lift: 6)
            vfx.onShove?(origin, 4.5, 14)
            vfx.shake(cell * 0.22)
        }
    }

    // MARK: Bomb

    /// Fuse, swell, a breath of stillness, then fire, smoke and a pressure wave.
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
            debris.burst(.spark, at: CGPoint(x: origin.x + board.cell * 0.42, y: origin.y + board.cell * 0.55), count: 3, speed: 4...9, size: 0.22...0.42,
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
        debris.burst(.smoke, at: origin, count: 7, speed: 4...9 * reach, size: 2.0...3.0, lift: 1.5, delay: 0.10)
        debris.burst(.fire, at: origin, count: 1, speed: 0...0.1, size: 3.8 * reach...4.4 * reach)
        debris.burst(.fire, at: origin, count: 7, speed: 5...12 * reach, size: 1.3...2.2)
        debris.burst(.spark, at: origin, count: 22, speed: 14...30, size: 0.5...0.95, tint: Self.gold)
        debris.burst(.dust, at: origin, count: 16, speed: 3...12, size: 0.3...0.7, lift: 2, spread: 0.4, tint: Self.gold, delay: 0.08)
        debris.burst(.splinter, at: origin, count: 5, speed: 8...18, size: 0.3...0.6, lift: 6)
        onShove?(origin, 3.6 * reach, 13)
        shake(cell * 0.20)
    }

    // MARK: Heartlight explosion

    /// The jewel draws matter in, crystals break up through the wooden board one after
    /// another, and the whole cluster shatters into opal.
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
vfx.debris.burst(.magic, at: CGPoint(x: origin.x, y: origin.y - cell * 0.7), count: 3, speed: 4...7, size: 0.8...1.2, aim: .pi / 2, cone: .pi * 1.6)
            vfx.debris.burst(.dust, at: origin, count: 16, speed: 3...9, size: 0.3...0.65, lift: 4, spread: 1.1, tint: Self.rose)
            vfx.onShove?(origin, 3.2, 7)
            vfx.shake(cell * 0.12)
        }
        // Back crystals first, front crystals last, so the cluster overlaps correctly.
        let cluster: [(x: CGFloat, y: CGFloat, height: CGFloat, lean: CGFloat, art: String)] = [
            (-0.55, 0.45, 2.2, 0.16, "FXCrystalA"), (0.50, 0.40, 2.5, -0.12, "FXCrystalC"), (0.0, 0.30, 3.0, 0.02, "FXCrystalA"),
            (-1.10, 0.0, 1.7, 0.42, "FXCrystalB"), (1.12, -0.05, 1.8, -0.40, "FXCrystalA"), (-0.35, -0.25, 2.0, 0.10, "FXCrystalC"), (0.52, -0.30, 1.7, -0.18, "FXCrystalB")
        ]
        for (index, crystal) in cluster.enumerated() {
            let start = rise + 0.03 + Double(index) * 0.055
            let texture = RealmArt.texture(crystal.art), ratio = texture.size().width / max(1, texture.size().height)
            let base = CGPoint(x: origin.x + crystal.x * cell, y: origin.y + (crystal.y - 0.7) * cell)
            let node = painted(crystal.art, at: base, size: CGSize(width: crystal.height * cell * ratio, height: crystal.height * cell))
            node.anchorPoint = CGPoint(x: 0.5, y: 0.02)
            node.zPosition = 4 + CGFloat(index) * 0.1
            node.zRotation = crystal.lean
            node.xScale = 0.5
            node.yScale = 0.01
            node.alpha = 0
            node.run(.sequence([
                .wait(forDuration: start), .fadeIn(withDuration: 0.02),
                .group([easeOut(.scaleY(to: 1.20, duration: 0.11)), easeOut(.scaleX(to: 1, duration: 0.11))]),
                .scaleY(to: 0.93, duration: 0.07), .scaleY(to: 1, duration: 0.07), .wait(forDuration: max(0, burst - start - 0.27)), .removeFromParent()
            ]))
            debris.burst(.opal, at: base, count: 3, speed: 5...11, size: 0.18...0.36, aim: .pi / 2 + crystal.lean, cone: 1.6, lift: 2, delay: start)
            debris.burst(.splinter, at: base, count: 2, speed: 5...10, size: 0.25...0.45, aim: .pi / 2, cone: 2.2, delay: start)
            debris.burst(.dust, at: CGPoint(x: base.x, y: base.y + crystal.height * cell * 0.6), count: 4, speed: 1...3, size: 0.4...0.8, spread: 0.5, tint: index.isMultiple(of: 2) ? Self.rose : Self.gold, delay: start + 0.10)
        }
        after(burst) { vfx in
            let focus = CGPoint(x: origin.x, y: origin.y + cell * 0.4)
            vfx.paint("VFXBloom", at: focus, size: cell * 5.4, duration: 0.46, grow: 1.12)
            vfx.ring(at: origin, tint: .white, size: cell * 5.6, duration: 0.34)
            vfx.ring(at: origin, tint: Self.rose, size: cell * 7.4, duration: 0.52, delay: 0.05)
            vfx.ring(at: origin, tint: violet, size: cell * 9, duration: 0.66, delay: 0.12)
            vfx.debris.burst(.opal, at: focus, count: 34, speed: 8...22, size: 0.28...0.80, lift: 6, spread: 0.6)
            vfx.debris.burst(.chunk("Amethyst"), at: focus, count: 10, speed: 9...20, size: 0.24...0.5, lift: 5, spread: 0.5)
            vfx.debris.burst(.magic, at: focus, count: 1, speed: 0...0.1, size: 5.4...6.0)
            vfx.debris.burst(.magic, at: focus, count: 9, speed: 5...14, size: 1.8...3.2)
            vfx.debris.burst(.spark, at: focus, count: 26, speed: 14...32, size: 0.5...1.0, tint: Self.rose)
            vfx.debris.burst(.star, at: focus, count: 6, speed: 6...13, size: 0.32...0.52, lift: 7)
            vfx.debris.burst(.dust, at: focus, count: 34, speed: 4...17, size: 0.35...0.85, lift: 3, spread: 0.8, tint: Self.rose, delay: 0.04)
            vfx.debris.burst(.dust, at: focus, count: 16, speed: 3...12, size: 0.35...0.8, lift: 3, spread: 0.8, tint: Self.gold, delay: 0.10)
            vfx.onShove?(origin, 6.5, 19)
            vfx.shake(cell * 0.30)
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
        let vortex = sprite("SurgeVortex", at: origin, tint: nil, size: cell * 4.4, additive: false)
        vortex.zPosition = 1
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
            vfx.debris.burst(.magic, at: origin, count: 1, speed: 0...0.1, size: 3.4...3.8)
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
        let side = board.cell * (strikes ? 1.9 : 2.3), art = RealmArt.texture(asset).size(), longest = max(art.width, art.height, 1)
        guard strikes else { return conjure(asset, size: CGSize(width: side * art.width / longest, height: side * art.height / longest), at: position, board: board) }
        let node = sprite(asset, at: CGPoint(x: position.x + board.cell * 0.75, y: position.y + board.cell * 0.75), tint: nil, size: side, additive: false)
        node.size = CGSize(width: side * art.width / longest, height: side * art.height / longest)
        node.zPosition = 9
        node.setScale(0.3)
        node.zRotation = -0.2
        node.run(.sequence([
            .group([easeOut(.scale(to: 1.1, duration: 0.16)), easeOut(.rotate(toAngle: -0.75, duration: 0.20))]),
            .group([easeIn(.rotate(toAngle: 0.55, duration: 0.11)), easeIn(.move(to: CGPoint(x: position.x + board.cell * 0.35, y: position.y + board.cell * 0.35), duration: 0.11))]),
            .rotate(toAngle: 0.35, duration: 0.06), .wait(forDuration: 0.08), .group([.fadeOut(withDuration: 0.14), .scale(to: 0.8, duration: 0.14)]), .removeFromParent()
        ]))
        after(0.31) { vfx in
            vfx.ring(at: position, tint: .white, size: board.cell * 2.6, duration: 0.26)
            vfx.debris.burst(.spark, at: position, count: 14, speed: 9...20, size: 0.4...0.75, tint: Self.gold)
            vfx.debris.burst(.smoke, at: position, count: 4, speed: 2...5, size: 0.9...1.4)
            vfx.onShove?(position, 2.4, 9)
            vfx.shake(board.cell * 0.12)
        }
        return 0.31
    }

    private func conjure(_ asset: String, size: CGSize, at position: CGPoint, board: Board) -> TimeInterval {
        let node = sprite(asset, at: CGPoint(x: position.x, y: position.y + board.cell * 1.2), tint: nil, size: size.width, additive: false)
        node.size = size
        node.zPosition = 9
        node.setScale(0.05)
        node.run(.sequence([
            .group([easeOut(.scale(to: 1.15, duration: 0.20)), easeOut(.move(to: position, duration: 0.24))]), .scale(to: 1, duration: 0.06),
            .rotate(byAngle: 0.16, duration: 0.05), .rotate(byAngle: -0.32, duration: 0.09), .rotate(byAngle: 0.16, duration: 0.05),
            .group([easeIn(.scale(to: 1.7, duration: 0.10)), .fadeOut(withDuration: 0.10)]), .removeFromParent()
        ]))
        for index in 0..<4 { debris.burst(.dust, at: position, count: 4, speed: 1...4, size: 0.35...0.7, spread: 0.9, tint: Self.spectrum[index], delay: 0.12 + Double(index) * 0.08) }
        after(0.52) { vfx in
            vfx.ring(at: position, tint: Self.gold, size: board.cell * 2.8, duration: 0.28)
            vfx.debris.burst(.star, at: position, count: 6, speed: 5...11, size: 0.26...0.42, lift: 4)
            vfx.debris.burst(.magic, at: position, count: 1, speed: 0...0.1, size: 2.0...2.4)
        }
        return 0.54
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
        callout("HEARTLIGHT JEWEL", tint: Self.rose, board: board, size: 0.44, hold: 0.70, clearOf: focus)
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
        let core = sprite("PrismaticSurge", at: board.middle, tint: nil, size: board.cell * 2.2, additive: false)
        core.zPosition = 7
        core.setScale(0.05)
        core.run(.sequence([
            .wait(forDuration: 0.30), easeOut(.scale(to: 1.25, duration: 0.34)), .scale(to: 1.05, duration: 0.16),
            .repeat(.sequence([.scale(to: 1.18, duration: 0.10), .scale(to: 1.02, duration: 0.10)]), count: max(1, reward.points.count)),
            .group([.scale(to: 2.6, duration: 0.24), .fadeOut(withDuration: 0.24)]), .removeFromParent()
        ]))
        core.run(.rotate(byAngle: -6, duration: landing))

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
                vfx.debris.burst(.smoke, at: end, count: 3, speed: 2...4, size: 0.9...1.4)
                vfx.onShove?(end, 2.2, 7)
                vfx.sparkle(at: end, tint: tint, count: 20, speed: board.cell * 2.8, spread: board.cell * 0.2)
                vfx.shake(board.cell * 0.10)
            }
        }
        return landing + 0.36
    }

    /// Twelve cut jewels spiral in from the frame and circle a winged crown, passing in front of it
    /// and behind it. The heart stone wakes, beats three times, draws them in, and everything bursts.
    private func overdrive(_ reward: RareReward, board: Board, multiplier: Int) -> TimeInterval {
        let numerals = ["I", "II", "III"], tier = min(3, max(1, reward.tier))
        callout("OVERDRIVE \(numerals[tier - 1])  ×\(multiplier)", tint: Self.gold, board: board, size: 0.56 + CGFloat(tier) * 0.04, hold: 1.55,
                clearOf: CGPoint(x: board.middle.x, y: board.middle.y + 1))
        guard !reduceMotion else { return 0.25 }
        let cell = board.cell, centre = CGPoint(x: board.middle.x, y: board.middle.y + cell * 0.55)
        let lock = 0.62, beat = 0.24, gather = lock + beat * 3 + 0.06, burst = gather + 0.20
        veil(board, strength: 0.66, hold: burst - 0.10)
        glow(at: centre, tint: Self.rose, size: cell * 8.5, from: 0.15, until: burst)
        glow(at: centre, tint: Self.gold, size: cell * 5.0, from: lock - 0.1, until: burst)
        ringOfJewels(12, around: centre, board: board, arrive: lock, gather: gather, leave: burst)

        let crown = sprite("OverdriveCrown", at: centre, tint: nil, size: cell * 5.2, additive: false)
        crown.zPosition = 6
        crown.setScale(0.05)
        crown.run(.sequence([
            .wait(forDuration: 0.20), easeOut(.scale(to: 1.22, duration: 0.26)), .scale(to: 0.95, duration: 0.10), .scale(to: 1.03, duration: 0.08), .scale(to: 1, duration: 0.06),
            .wait(forDuration: max(0, gather - 0.70)), easeIn(.scale(to: 0.86, duration: burst - gather)),
            .group([easeOut(.scale(to: 1.75, duration: 0.30)), .fadeOut(withDuration: 0.30)]), .removeFromParent()
        ]))
        let heart = turning("TurnHeart", at: centre, size: cell * 1.9, pace: 15)
        heart.zPosition = 6.5
        heart.setScale(0.02)
        var pulse: [SKAction] = [.wait(forDuration: lock - 0.16), easeOut(.scale(to: 1.30, duration: 0.16)), .scale(to: 1, duration: 0.06)]
        for _ in 0..<3 { pulse += [easeOut(.scale(to: 1.34, duration: beat * 0.34)), .scale(to: 1, duration: beat * 0.66)] }
        pulse += [easeIn(.scale(to: 0.72, duration: 0.16)), .group([easeOut(.scale(to: 3.4, duration: 0.26)), .fadeOut(withDuration: 0.26)]), .removeFromParent()]
        heart.run(.sequence(pulse))

        after(lock) { vfx in
            vfx.shake(cell * 0.16)
            vfx.solidRing(at: centre, size: cell * 6.4, duration: 0.46)
            vfx.debris.burst(.star, at: centre, count: 10, speed: 7...15, size: 0.28...0.50, lift: 5, spread: 0.5)
            vfx.debris.burst(.spark, at: centre, count: 18, speed: 14...28, size: 0.5...0.95, tint: Self.gold)
            vfx.onShove?(centre, 4.5, 8)
        }
        for index in 0..<3 {
            // Each heartbeat pushes a wave of colour and jewel splinters outward.
            after(lock + 0.06 + Double(index) * beat) { vfx in
                let colours = [Self.spectrum[(index * 2) % 6], Self.spectrum[(index * 2 + 3) % 6]]
                vfx.solidRing(at: centre, size: cell * (6.8 + CGFloat(index) * 1.3), duration: 0.42)
                for (side, colour) in colours.enumerated() {
                    let aim = CGFloat(side) * .pi + CGFloat(index) * 0.9, edge = CGPoint(x: centre.x + cos(aim) * cell * 2.7, y: centre.y + sin(aim) * cell * 2.3)
                    vfx.debris.burst(.magic, at: edge, count: 2, speed: 6...10, size: 1.2...1.8, aim: aim, cone: 1.2, tint: Self.candy(colour))
                    vfx.debris.burst(.dust, at: centre, count: 14, speed: 6...17, size: 0.45...0.95, lift: 1, spread: 1.4, tint: colour)
                }
                vfx.debris.burst(.opal, at: centre, count: 6, speed: 8...16, size: 0.22...0.42, lift: 5, spread: 0.8)
                vfx.onShove?(centre, 3.5 + CGFloat(index), 5)
                vfx.shake(cell * 0.06)
            }
        }
        after(burst) { vfx in
            vfx.flash("FXRays", at: centre, tint: Self.gold, size: board.rect.width * 1.5, duration: 0.90, grow: 1.2, spin: 0.7)
            vfx.paint("VFXBurst", at: centre, size: cell * 7.5, duration: 0.70, grow: 1.2, spin: 0.4)
            vfx.shake(cell * (0.22 + 0.06 * CGFloat(tier)))
            vfx.solidRing(at: centre, size: board.rect.width * 1.25, duration: 0.55)
            vfx.flingJewels(10 + tier * 3, from: centre, board: board)
            for (index, kind) in GemKind.allCases.enumerated() {
                let aim = CGFloat(index) / 6 * .pi * 2
                vfx.debris.burst(.chunk(kind.artName), at: centre, count: 4 + tier, speed: 9...24, size: 0.26...0.55, lift: 7, spread: 0.6)
                vfx.debris.burst(.magic, at: centre, count: 2, speed: 9...15, size: 2.2...3.4, aim: aim, cone: 0.6, tint: Self.candy(Self.spectrum[index]))
                vfx.debris.burst(.smoke, at: centre, count: 1, speed: 6...10, size: 1.8...2.6, aim: aim + 0.5, cone: 0.6, tint: Self.candy(Self.spectrum[(index + 2) % 6]))
            }
            vfx.debris.burst(.star, at: centre, count: 10 + tier * 3, speed: 8...20, size: 0.30...0.58, lift: 8, spread: 0.6)
            vfx.debris.burst(.spark, at: centre, count: 26, speed: 16...36, size: 0.6...1.1, tint: Self.gold)
            vfx.onShove?(centre, 8, 16)
        }
        for column in 0..<GameEngine.size {
            let foot = board.center(GridPoint(row: GameEngine.size - 1, column: column))
            after(burst + 0.10 + Double(abs(Double(column) - 3.5)) * 0.06) { $0.pillar(at: foot, board: board) }
        }
        for x in [board.rect.minX, board.rect.maxX] {
            after(burst + 0.12) { vfx in
                for (index, colour) in Self.spectrum.enumerated() where index % 2 == (x == board.rect.minX ? 0 : 1) {
                    vfx.debris.burst(.dust, at: CGPoint(x: x, y: board.rect.minY), count: 10 + tier * 2, speed: 12...30, size: 0.5...1.0, aim: .pi / 2 + (x == board.rect.minX ? -0.35 : 0.35), cone: 0.7, tint: colour)
                }
            }
        }
        for index in 0..<4 { after(burst + 0.16 + Double(index) * 0.09) { $0.butterfly(from: centre, index: index, board: board) } }
        return burst + 0.62
    }

    /// A soft pool of light that breathes in, holds and goes.
    private func glow(at position: CGPoint, tint: UIColor, size: CGFloat, from start: TimeInterval, until end: TimeInterval) {
        let light = sprite("FXGlow", at: position, tint: tint, size: size)
        light.zPosition = 0.5
        light.alpha = 0
        light.run(.sequence([.wait(forDuration: start), .group([.fadeAlpha(to: 0.72, duration: 0.28), .scale(to: 1.12, duration: 0.28)]),
                             .wait(forDuration: max(0, end - start - 0.28)), .group([.fadeOut(withDuration: 0.30), .scale(to: 1.7, duration: 0.30)]), .removeFromParent()]))
    }

    /// The modelled gold hoop, thrown wide.
    private func solidRing(at position: CGPoint, size: CGFloat, duration: TimeInterval) {
        let hoop = sprite("SolidRing", at: position, tint: Self.candy(Self.gold), size: size, additive: false)
        hoop.zPosition = 2
        hoop.setScale(0.12)
        hoop.run(.group([easeOut(.scale(to: 1, duration: duration)), .rotate(byAngle: 0.8, duration: duration)]))
        hoop.run(.sequence([.wait(forDuration: duration * 0.45), .fadeOut(withDuration: duration * 0.55), .removeFromParent()]))
    }

    /// A solid object played from its filmed turn, `pace` pictures a second.
    private func turning(_ film: String, at position: CGPoint, size: CGFloat, pace: Double) -> SKSpriteNode {
        let node = sprite(film + "00", at: position, tint: nil, size: size, additive: false)
        let offset = Int.random(in: 0..<TreasureFilm.length)
        node.run(.customAction(withDuration: 8) { node, elapsed in
            let shot = (offset + Int(Double(elapsed) * pace)) % TreasureFilm.length
            (node as? SKSpriteNode)?.texture = RealmArt.texture(film + (shot < 10 ? "0" : "") + "\(shot)")
        })
        return node
    }

    /// Jewels on one tilted orbit. Near ones are larger and pass before the crown, far ones behind it.
    private func ringOfJewels(_ count: Int, around centre: CGPoint, board: Board, arrive: TimeInterval, gather: TimeInterval, leave: TimeInterval) {
        for index in 0..<count {
            let film = TreasureFilm.gems[index % 6], node = turning("Turn" + film.rawValue, at: centre, size: board.cell * 1.02, pace: 16 + Double(index % 3) * 4)
            let start = CGFloat(index) / CGFloat(count) * .pi * 2, late = Double(index % 4) * 0.03
            node.alpha = 0
            node.run(.fadeIn(withDuration: 0.12))
            node.run(.sequence([.customAction(withDuration: leave) { node, elapsed in
                let time = Double(elapsed), fly = min(1, max(0, (time - late) / (arrive - late))), settle = CGFloat(1 - pow(1 - fly, 3)), pull = CGFloat(min(1, max(0, (time - gather) / (leave - gather))))
                let reach = (board.rect.width * 0.86 * (1 - settle) + board.cell * 2.75 * settle) * (1 - pull * pull)
                let angle = start + CGFloat(time) * 2.5 + (1 - settle) * 2.6 + pull * pull * 2.4, depth = -sin(angle), near = 1 + 0.30 * depth
                node.position = CGPoint(x: centre.x + cos(angle) * reach, y: centre.y + sin(angle) * reach * (0.36 + 0.5 * (1 - settle)))
                node.xScale = near * (1 - pull * 0.5)
                node.yScale = near * (1 - pull * 0.5)
                node.zPosition = depth > 0 ? 7.2 : 5
            }, .removeFromParent()]))
        }
    }

    /// Whole jewels thrown out by the burst. They arc under gravity and grow as they near the player.
    private func flingJewels(_ count: Int, from centre: CGPoint, board: Board) {
        for index in 0..<count {
            let film = TreasureFilm.gems[index % 6], node = turning("Turn" + film.rawValue, at: centre, size: board.cell * CGFloat.random(in: 0.7...1.15), pace: Double.random(in: 22...40))
            let angle = CGFloat(index) / CGFloat(count) * .pi * 2 + CGFloat.random(in: -0.2...0.2), speed = board.cell * CGFloat.random(in: 7...13), lift = board.cell * 5, pull = board.cell * 22, grow = CGFloat.random(in: 0.3...1.1)
            node.zPosition = 9
            node.run(.sequence([.customAction(withDuration: 0.95) { node, elapsed in
                node.position = CGPoint(x: centre.x + cos(angle) * speed * elapsed, y: centre.y + (sin(angle) * speed + lift) * elapsed - pull * elapsed * elapsed / 2)
                node.xScale = 1 + grow * elapsed
                node.yScale = 1 + grow * elapsed
                node.alpha = elapsed < 0.65 ? 1 : max(0, 1 - (elapsed - 0.65) / 0.30)
            }, .removeFromParent()]))
        }
    }
}
