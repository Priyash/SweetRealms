import GameCore
import SpriteKit
import UIKit

/// Staged power-up and rare-reward sequences. Each has the same four beats —
/// gather, hold, release, settle — so big moments have time to be read, while
/// the cells themselves pop exactly when the light reaches them.
extension BoardVFX {
    struct PowerPlan {
        var hold: TimeInterval = 0.2
        /// Seconds until each jewel should burst.
        var pops: [GridPoint: TimeInterval] = [:]

        mutating func pop(_ point: GridPoint, at time: TimeInterval) { pops[point] = min(pops[point] ?? .infinity, time) }
    }

    /// Long chains overlap their stages, so a huge combo stays under this limit.
    static let longestHold: TimeInterval = 2.4

    func activate(_ activations: [SpecialActivation], targets: Set<GridPoint>, board: Board) -> PowerPlan {
        var plan = PowerPlan()
        guard !reduceMotion else {
            for activation in activations.prefix(8) {
                flash("FXGlow", at: board.center(activation.point), tint: Self.gold, size: board.cell * 2, duration: 0.18, grow: 1.05)
            }
            plan.hold = 0.08
            return plan
        }
        let shown = activations.filter { $0.power != .none }.prefix(12)
        let spacing = shown.count > 5 ? 0.10 : 0.20
        let isGrand = shown.count > 1 || shown.contains { $0.power == .heartlight || $0.power == .prism }
        for (index, activation) in shown.enumerated() {
            let delay = Double(index) * spacing
            switch activation.power {
            case .none: break
            case .row: rocket(from: activation.point, horizontal: true, targets: targets, board: board, delay: delay, plan: &plan)
            case .column: rocket(from: activation.point, horizontal: false, targets: targets, board: board, delay: delay, plan: &plan)
            case .bomb: bomb(at: activation.point, targets: targets, board: board, delay: delay, plan: &plan)
            case .heartlight: heartlight(at: activation.point, targets: targets, board: board, delay: delay, plan: &plan)
            case .prism: prism(at: activation.point, targets: targets, board: board, delay: delay, plan: &plan)
            }
        }
        plan.hold = min(Self.longestHold, plan.hold)
        for target in targets where plan.pops[target] == nil { plan.pops[target] = plan.hold * 0.8 }
        for (target, time) in plan.pops { plan.pops[target] = min(time, plan.hold) }
        if isGrand { veil(board, strength: 0.46, hold: max(0.4, plan.hold - 0.1)) }
        return plan
    }

    // MARK: Rockets

    /// Two rockets lift, tremble and tear along the line; jewels burst as they pass.
    private func rocket(from point: GridPoint, horizontal: Bool, targets: Set<GridPoint>, board: Board,
                        delay: TimeInterval, plan: inout PowerPlan) {
        let origin = board.center(point), launch = delay + 0.26, crossing = 0.62
        for target in targets where horizontal ? target.row == point.row : target.column == point.column {
            let steps = abs(horizontal ? target.column - point.column : target.row - point.row)
            plan.pop(target, at: launch + 0.04 + crossing * Double(steps) / 8)
        }
        plan.hold = max(plan.hold, launch + crossing * 0.86)
        flash("FXRing", at: origin, tint: Self.gold, size: board.cell * 2.4, duration: 0.30, grow: 0.4)
        for direction in [CGFloat(-1), 1] {
            let travel = board.rect.width * 1.12
            let unit = horizontal ? CGPoint(x: direction, y: 0) : CGPoint(x: 0, y: direction)
            let end = CGPoint(x: origin.x + unit.x * travel, y: origin.y + unit.y * travel)
            let craft = sprite("RocketVertical", at: origin, tint: nil, size: board.cell * 1.15, additive: false)
            let art = RealmArt.texture("RocketVertical").size()
            craft.size = CGSize(width: board.cell * 1.15 * art.width / max(1, art.height), height: board.cell * 1.15)
            craft.zPosition = 6
            craft.zRotation = atan2(unit.y, unit.x) - .pi / 2
            craft.alpha = 0
            let recoil = CGPoint(x: origin.x - unit.x * board.cell * 0.22, y: origin.y - unit.y * board.cell * 0.22)
            let fly = SKAction.move(to: end, duration: crossing * Double(travel / board.rect.width))
            craft.run(.sequence([
                .wait(forDuration: delay), .group([.fadeIn(withDuration: 0.08), easeOut(.scale(to: 1.25, duration: 0.14))]),
                easeOut(.move(to: recoil, duration: 0.12)), easeIn(fly), .removeFromParent()
            ]))
            // The flame is parented to the rocket, so it always trails the nose.
            let flame = SKSpriteNode(texture: RealmArt.texture("FXBeam"))
            flame.size = CGSize(width: board.cell * 2.6, height: board.cell * 0.9)
            flame.anchorPoint = CGPoint(x: 1, y: 0.5)
            flame.zRotation = .pi / 2
            flame.position = CGPoint(x: 0, y: -board.cell * 0.36)
            flame.color = UIColor(red: 1, green: 0.58, blue: 0.16, alpha: 1)
            flame.colorBlendFactor = 1
            flame.blendMode = .add
            flame.xScale = 0.1
            flame.run(.sequence([.wait(forDuration: launch), .scaleX(to: 1, duration: 0.12)]))
            craft.addChild(flame)
            let ribbon = painted("VFXRibbon", at: CGPoint(x: origin.x + unit.x * travel * 0.45, y: origin.y + unit.y * travel * 0.45),
                                 size: CGSize(width: board.cell * 1.7, height: travel * 0.9))
            ribbon.zRotation = horizontal ? .pi / 2 : 0
            ribbon.alpha = 0
            ribbon.run(.sequence([
                .wait(forDuration: launch + crossing * 0.45), .fadeAlpha(to: 0.9, duration: 0.12),
                .group([.fadeOut(withDuration: 0.62), .scaleX(to: 1.6, duration: 0.62)]), .removeFromParent()
            ]))
        }
        after(launch) { vfx in
            vfx.paint("VFXBurst", at: origin, size: board.cell * 2.8, duration: 0.50, grow: 1.2, spin: 0.4)
            vfx.shake(board.cell * 0.09)
        }
    }

    // MARK: Bomb

    /// Fuse, swell, a breath of stillness, then a wave that bursts jewels outward.
    private func bomb(at point: GridPoint, targets: Set<GridPoint>, board: Board, delay: TimeInterval, plan: inout PowerPlan) {
        let origin = board.center(point), bang = delay + 0.46
        for target in targets where max(abs(target.row - point.row), abs(target.column - point.column)) <= 2 {
            plan.pop(target, at: bang + 0.03 + 0.09 * Double(hypot(CGFloat(target.row - point.row), CGFloat(target.column - point.column))))
        }
        plan.hold = max(plan.hold, bang + 0.36)
        let body = sprite("BoosterBomb", at: origin, tint: nil, size: board.cell, additive: false)
        let art = RealmArt.texture("BoosterBomb").size()
        body.size = CGSize(width: board.cell, height: board.cell * art.height / max(1, art.width))
        body.zPosition = 5
        body.run(.sequence([
            .wait(forDuration: delay), easeOut(.scale(to: 1.5, duration: 0.20)),
            .repeat(.sequence([.rotate(byAngle: 0.16, duration: 0.03), .rotate(byAngle: -0.32, duration: 0.05), .rotate(byAngle: 0.16, duration: 0.03)]), count: 1),
            easeIn(.scale(to: 1.05, duration: 0.12)),
            .group([.scale(to: 2.2, duration: 0.08), .fadeOut(withDuration: 0.08)]), .removeFromParent()
        ]))
        for index in 0..<4 {
            after(delay + Double(index) * 0.08) {
                $0.sparkle(at: CGPoint(x: origin.x + board.cell * 0.42, y: origin.y + board.cell * 0.55), tint: Self.gold,
                           count: 6, speed: board.cell * 1.8, spread: 2)
            }
        }
        after(bang) { vfx in
            let ember = UIColor(red: 1, green: 0.52, blue: 0.18, alpha: 1)
            vfx.paint("VFXBurst", at: origin, size: board.cell * 6.0, duration: 0.70, grow: 1.12, spin: 0.35)
            vfx.flash("FXArc", at: origin, tint: ember, size: board.cell * 3.4, duration: 0.62, grow: 1.9, spin: 1.6)
            vfx.after(0.08) { $0.flash("FXRing", at: origin, tint: Self.gold, size: board.cell * 3.2, duration: 0.60, grow: 1.9) }
            vfx.shatter(at: origin, tint: ember, count: 14, force: board.cell * 11, size: board.cell * 0.30, debris: .blast, board: board)
            vfx.sparkle(at: origin, tint: Self.gold, count: 44, speed: board.cell * 6, spread: board.cell * 0.3)
            vfx.shake(board.cell * 0.20)
        }
    }

    // MARK: Heartlight explosion

    /// The jewel draws light in, the ground splits in a violet ring, and opal
    /// crystals erupt one after another before the whole cluster shatters.
    private func heartlight(at point: GridPoint, targets: Set<GridPoint>, board: Board, delay: TimeInterval, plan: inout PowerPlan) {
        let origin = board.center(point), rise = delay + 0.44, burst = delay + 1.30
        for target in targets where max(abs(target.row - point.row), abs(target.column - point.column)) <= 3 {
            plan.pop(target, at: burst + 0.02 + 0.06 * Double(hypot(CGFloat(target.row - point.row), CGFloat(target.column - point.column))))
        }
        plan.hold = max(plan.hold, burst + 0.26)
        let violet = UIColor(red: 0.86, green: 0.22, blue: 1, alpha: 1)

        let core = sprite("HeartlightWrappedJewel", at: origin, tint: nil, size: board.cell * 1.15, additive: false)
        core.zPosition = 7
        core.run(.sequence([
            .wait(forDuration: delay),
            .group([easeOut(.scale(to: 1.7, duration: 0.30)), easeOut(.moveBy(x: 0, y: board.cell * 0.35, duration: 0.30))]),
            .group([easeIn(.scale(to: 0.7, duration: 0.14)), easeIn(.moveBy(x: 0, y: -board.cell * 0.35, duration: 0.14))]),
            .group([.scale(to: 2.4, duration: 0.14), .fadeOut(withDuration: 0.14)]), .removeFromParent()
        ]))
        for index in 0..<12 {
            let angle = CGFloat(index) / 12 * .pi * 2, reach = board.cell * (index.isMultiple(of: 2) ? 2.9 : 2.2)
            let mote = sprite(index.isMultiple(of: 3) ? "FXPetal" : "FXSpark", at: CGPoint(x: origin.x + cos(angle) * reach, y: origin.y + sin(angle) * reach),
                              tint: index.isMultiple(of: 2) ? Self.rose : violet, size: board.cell * 0.7)
            mote.alpha = 0
            mote.run(.sequence([.wait(forDuration: delay + Double(index % 4) * 0.04), .fadeIn(withDuration: 0.08),
                                .group([easeIn(.move(to: origin, duration: 0.30)), .rotate(byAngle: 3, duration: 0.30)]), .removeFromParent()]))
        }

        after(rise) { vfx in
            for (index, spec) in [(CGFloat(2.6), CGFloat(2.2)), (3.6, -1.6)].enumerated() {
                let arc = vfx.sprite("FXArc", at: origin, tint: index == 0 ? violet : Self.rose, size: board.cell * spec.0)
                arc.zPosition = 1
                arc.setScale(0.2)
                arc.run(.sequence([
                    .group([vfx.easeOut(.scale(to: 1.25, duration: 0.34)), .rotate(byAngle: spec.1, duration: 0.34)]),
                    .group([.scale(to: 1.45, duration: 0.62), .rotate(byAngle: spec.1 * 0.8, duration: 0.62)]),
                    .group([.fadeOut(withDuration: 0.22), .scale(to: 2.2, duration: 0.22)]), .removeFromParent()
                ]))
            }
            vfx.flash("FXGlow", at: origin, tint: violet, size: board.cell * 6, duration: 1.0, grow: 1.1)
            vfx.shake(board.cell * 0.10)
        }
        // Back crystals first, front crystals last, so the cluster overlaps correctly.
        let cluster: [(x: CGFloat, y: CGFloat, height: CGFloat, lean: CGFloat, art: String)] = [
            (-0.55, 0.45, 2.2, 0.16, "FXCrystalA"), (0.50, 0.40, 2.5, -0.12, "FXCrystalC"), (0.0, 0.30, 3.0, 0.02, "FXCrystalA"),
            (-1.10, 0.0, 1.7, 0.42, "FXCrystalB"), (1.12, -0.05, 1.8, -0.40, "FXCrystalA"), (-0.35, -0.25, 2.0, 0.10, "FXCrystalC"), (0.52, -0.30, 1.7, -0.18, "FXCrystalB")
        ]
        for (index, crystal) in cluster.enumerated() {
            let start = rise + 0.05 + Double(index) * 0.065
            let texture = RealmArt.texture(crystal.art), ratio = texture.size().width / max(1, texture.size().height)
            let base = CGPoint(x: origin.x + crystal.x * board.cell, y: origin.y + (crystal.y - 0.7) * board.cell)
            let node = painted(crystal.art, at: base, size: CGSize(width: crystal.height * board.cell * ratio, height: crystal.height * board.cell))
            node.anchorPoint = CGPoint(x: 0.5, y: 0.02)
            node.zPosition = 4 + CGFloat(index) * 0.1
            node.zRotation = crystal.lean
            node.xScale = 0.5
            node.yScale = 0.01
            node.alpha = 0
            node.run(.sequence([
                .wait(forDuration: start), .fadeIn(withDuration: 0.02),
                .group([easeOut(.scaleY(to: 1.16, duration: 0.13)), easeOut(.scaleX(to: 1, duration: 0.13))]),
                .scaleY(to: 0.94, duration: 0.07), .scaleY(to: 1, duration: 0.07), .wait(forDuration: max(0, burst - start - 0.29)), .removeFromParent()
            ]))
            after(start) { $0.shatter(at: base, tint: violet, count: 2, force: board.cell * 7, size: board.cell * 0.55, debris: .crystal, board: board) }
        }
        // Light and splinters at the roots tie the cluster to the board.
        after(rise + 0.04) { vfx in
            for index in 0..<7 {
                let spread = (CGFloat(index) - 3) / 3
                let spike = vfx.sprite("FXBolt", at: CGPoint(x: origin.x + spread * board.cell * 1.5, y: origin.y - board.cell * (0.62 - 0.2 * abs(spread))), tint: index.isMultiple(of: 2) ? violet : Self.rose, size: board.cell * 2.2)
                spike.anchorPoint = CGPoint(x: 0.5, y: 0.1)
                spike.zRotation = -spread * 0.95
                spike.zPosition = 5
                spike.yScale = 0.05
                spike.run(.sequence([.wait(forDuration: Double(index) * 0.03), vfx.easeOut(.scaleY(to: 1.1, duration: 0.14)), .scaleY(to: 0.7, duration: 0.40), .fadeOut(withDuration: 0.25), .removeFromParent()]))
            }
            let root = vfx.sprite("FXGlow", at: CGPoint(x: origin.x, y: origin.y - board.cell * 0.72), tint: violet, size: board.cell * 4.2)
            root.size.height = board.cell * 1.5
            root.zPosition = 5.2
            root.alpha = 0
            root.run(.sequence([.fadeAlpha(to: 0.95, duration: 0.16), .wait(forDuration: 0.55), .fadeOut(withDuration: 0.25), .removeFromParent()]))
        }
        after(burst) { vfx in
            let focus = CGPoint(x: origin.x, y: origin.y + board.cell * 0.3)
            vfx.paint("VFXBloom", at: focus, size: board.cell * 6.2, duration: 0.95, grow: 1.16)
            vfx.flash("FXArc", at: origin, tint: Self.rose, size: board.cell * 4.4, duration: 0.70, grow: 2.1, spin: 1.4)
            vfx.after(0.10) { $0.flash("FXRing", at: origin, tint: Self.gold, size: board.cell * 4, duration: 0.70, grow: 2.2) }
            vfx.shatter(at: focus, tint: UIColor(red: 0.80, green: 0.62, blue: 1, alpha: 1), count: 18, force: board.cell * 12, size: board.cell * 0.36, debris: .blast, board: board)
            vfx.shatter(at: focus, tint: violet, count: 12, force: board.cell * 15, size: board.cell * 0.75, debris: .crystal, board: board)
            vfx.sparkle(at: focus, tint: Self.rose, count: 60, speed: board.cell * 7, spread: board.cell * 0.6)
            vfx.shake(board.cell * 0.30)
        }
    }

    // MARK: Prism

    /// The orb rises and spins up; one beam at a time marks exactly the jewels
    /// the engine cleared, and each bursts where its beam lands.
    private func prism(at point: GridPoint, targets: Set<GridPoint>, board: Board, delay: TimeInterval, plan: inout PowerPlan) {
        let origin = board.center(point), charge = delay + 0.42
        let ordered = targets.filter { $0 != point }.sorted {
            hypot(CGFloat($0.row - point.row), CGFloat($0.column - point.column)) < hypot(CGFloat($1.row - point.row), CGFloat($1.column - point.column))
        }
        let step = min(0.055, 0.80 / Double(max(1, ordered.count)))
        let end = charge + step * Double(ordered.count)
        plan.pop(point, at: end + 0.12)
        plan.hold = max(plan.hold, end + 0.30)

        let vortex = sprite("SurgeVortex", at: origin, tint: nil, size: board.cell * 5.4, additive: false)
        vortex.zPosition = 1
        vortex.setScale(0.1)
        vortex.run(.rotate(byAngle: -9, duration: end - delay + 0.5))
        vortex.run(.sequence([.wait(forDuration: delay), easeOut(.scale(to: 0.85, duration: 0.42)), .scale(to: 1.05, duration: max(0.05, end - charge)),
                              .group([.scale(to: 1.7, duration: 0.34), .fadeOut(withDuration: 0.34)]), .removeFromParent()]))
        let orb = sprite("PrismaticSurge", at: origin, tint: nil, size: board.cell * 1.15, additive: false)
        orb.zPosition = 7
        orb.run(.sequence([
            .wait(forDuration: delay), easeOut(.scale(to: 1.7, duration: 0.42)), .rotate(byAngle: -4, duration: max(0.05, end - charge)),
            .scale(to: 1.4, duration: 0.10), .group([.scale(to: 2.8, duration: 0.16), .fadeOut(withDuration: 0.16)]), .removeFromParent()
        ]))
        for (index, target) in ordered.enumerated() {
            let goal = board.center(target), tint = Self.spectrum[index % Self.spectrum.count], strike = charge + step * Double(index)
            plan.pop(target, at: strike + 0.16)
            after(strike) { vfx in
                vfx.beam(from: origin, to: goal, tint: tint, width: board.cell * 0.55, duration: 0.42)
                vfx.flash("FXSpark", at: goal, tint: .white, size: board.cell * 1.7, duration: 0.40, grow: 1.3, spin: 1.4)
                if index.isMultiple(of: 4) { vfx.sparkle(at: goal, tint: tint, count: 8, speed: board.cell * 2.4, spread: board.cell * 0.2) }
            }
        }
        after(end + 0.10) { vfx in
            vfx.flash("FXArc", at: origin, tint: Self.sky, size: board.cell * 3.2, duration: 0.60, grow: 2.2, spin: -1.8)
            vfx.shatter(at: origin, tint: Self.spectrum[5], count: 10, force: board.cell * 10, size: board.cell * 0.6, debris: .crystal, board: board)
            vfx.shake(board.cell * 0.16)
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
            vfx.paint("VFXBloom", at: focus, size: board.cell * 4.4, duration: 0.72, grow: 1.1)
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
                vfx.paint("VFXBurst", at: end, size: board.cell * 3.0, duration: 0.52, grow: 1.2, spin: 0.4)
                vfx.flash("FXRing", at: end, tint: tint, size: board.cell * 1.8, duration: 0.55, grow: 1.9)
                vfx.shatter(at: end, tint: tint, count: 5, force: board.cell * 6, size: board.cell * 0.24, board: board)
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
        veil(board, strength: 0.60, hold: 1.55)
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
                .group([.rotate(byAngle: index.isMultiple(of: 2) ? 2.2 : -2.2, duration: 0.95), .scale(to: 1.08, duration: 0.95)]),
                .group([.fadeOut(withDuration: 0.30), .scale(to: 1.7, duration: 0.30)]), .removeFromParent()
            ]))
        }
        let crest = sprite("OverdriveEmblem", at: centre, tint: nil, size: board.cell * 3.6, additive: false)
        crest.zPosition = 7
        crest.setScale(0.05)
        crest.run(.sequence([
            .wait(forDuration: lock - 0.06), easeOut(.scale(to: 1.28, duration: 0.18)), .scale(to: 0.94, duration: 0.10), .scale(to: 1.04, duration: 0.08), .scale(to: 1, duration: 0.06),
            .repeat(.sequence([.scale(to: 1.07, duration: 0.14), .scale(to: 1, duration: 0.14)]), count: 2),
            .group([.scale(to: 1.8, duration: 0.24), .fadeOut(withDuration: 0.24)]), .removeFromParent()
        ]))
        after(lock) { vfx in
            vfx.flash("FXRays", at: centre, tint: Self.gold, size: board.rect.width * 1.5, duration: 1.10, grow: 1.15, spin: 0.8)
            vfx.paint("VFXBurst", at: centre, size: board.cell * 6.5, duration: 0.80, grow: 1.1, spin: 0.4)
            vfx.shake(board.cell * (0.18 + 0.06 * CGFloat(tier)))
            for (index, tint) in Self.spectrum.enumerated() {
                vfx.shatter(at: centre, tint: tint, count: 3 + tier, force: board.cell * (9 + CGFloat(index)), size: board.cell * 0.26,
                            debris: index.isMultiple(of: 2) ? .blast : .leaf, board: board)
            }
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
        return 1.75
    }
}
