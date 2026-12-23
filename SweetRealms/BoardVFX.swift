import GameCore
import SpriteKit
import UIKit

/// Presents turn events on the board. It never reads or changes game rules:
/// every effect is driven by the event it is given, every node it creates lives
/// in one capped layer, and `clear()` removes all of it at once.
///
/// Escalation is deliberate. A plain match is small and quick, each cascade adds
/// light, power-ups add motion, and only the rare rewards take over the board.
@MainActor
final class BoardVFX {
    static let nodeLimit = 190
    static let bodyLimit = 72
    private static let wallCategory: UInt32 = 0b10

    struct Board {
        let rect: CGRect
        let cell: CGFloat
        func center(_ point: GridPoint) -> CGPoint {
            CGPoint(x: rect.minX + (CGFloat(point.column) + 0.5) * cell, y: rect.maxY - (CGFloat(point.row) + 0.5) * cell)
        }
        var middle: CGPoint { CGPoint(x: rect.midX, y: rect.midY) }
    }

    let layer = SKNode()
    private let auraLayer = SKNode()
    private weak var scene: SKScene?
    private let shakeCamera = SKCameraNode()
    private var auraTier = 0
    private var idleShards: [SKSpriteNode] = []
    private var livingShards = 0
    private let walls = SKNode()
    private var walledRect = CGRect.null

    static let gold = UIColor(red: 1, green: 0.82, blue: 0.38, alpha: 1)
    static let rose = UIColor(red: 1, green: 0.36, blue: 0.72, alpha: 1)
    static let sky = UIColor(red: 0.42, green: 0.86, blue: 1, alpha: 1)
    static let spectrum: [UIColor] = [
        UIColor(red: 1, green: 0.30, blue: 0.42, alpha: 1), UIColor(red: 1, green: 0.66, blue: 0.22, alpha: 1),
        UIColor(red: 1, green: 0.94, blue: 0.36, alpha: 1), UIColor(red: 0.36, green: 0.95, blue: 0.52, alpha: 1),
        UIColor(red: 0.34, green: 0.78, blue: 1, alpha: 1), UIColor(red: 0.78, green: 0.46, blue: 1, alpha: 1)
    ]

    var reduceMotion: Bool { UIAccessibility.isReduceMotionEnabled }
    var activeNodeCount: Int { layer.children.count }

    func attach(to scene: SKScene) {
        self.scene = scene
        layer.name = "vfx.layer"
        layer.zPosition = 20
        auraLayer.name = "vfx.aura"
        auraLayer.zPosition = 14
        walls.name = "vfx.walls"
        for node in [layer, auraLayer, walls] where node.parent !== scene {
            node.removeFromParent()
            scene.addChild(node)
        }
        if shakeCamera.parent !== scene {
            shakeCamera.removeFromParent()
            scene.addChild(shakeCamera)
            scene.camera = shakeCamera
        }
        centerCamera()
    }

    func centerCamera() {
        guard let scene else { return }
        shakeCamera.removeAllActions()
        shakeCamera.position = CGPoint(x: scene.size.width / 2, y: scene.size.height / 2)
    }

    func clear() {
        layer.removeAllChildren()
        layer.removeAllActions()
        livingShards = 0
        centerCamera()
    }

    // MARK: Matches

    func match(_ cells: [(point: GridPoint, color: UIColor)], cascade: Int, board: Board) {
        let energy = min(1.8, 1 + CGFloat(cascade - 1) * 0.22)
        if reduceMotion {
            for cell in cells.prefix(24) { flash("FXGlow", at: board.center(cell.point), tint: cell.color, size: board.cell * 1.3, duration: 0.16, grow: 1.05) }
            return
        }
        // Large clears share a fixed particle budget instead of multiplying it.
        let density = cells.count > 14 ? 0.4 : 1.0
        for (index, cell) in cells.prefix(40).enumerated() {
            let center = board.center(cell.point)
            flash("FXGlow", at: center, tint: cell.color, size: board.cell * 1.9 * energy, duration: 0.40, grow: 1.35)
            if index.isMultiple(of: density < 1 ? 3 : 1) {
                flash("FXRing", at: center, tint: cell.color, size: board.cell * 1.5 * energy, duration: 0.52, grow: 1.6)
            }
            shatter(at: center, tint: cell.color, count: max(1, Int(3 * density)), force: board.cell * 4.4 * energy, size: board.cell * 0.22, board: board)
        }
        let focus = centroid(cells.map { board.center($0.point) })
        paint("VFXBurst", at: focus, size: board.cell * min(3.6, 1.7 + CGFloat(cells.count) * 0.12) * energy, duration: 0.55, grow: 1.2, spin: 0.35)
        if cascade >= 2 {
            // Each deeper wave raises more light from the columns it cleared.
            let columns = Dictionary(grouping: cells, by: \.point.column).sorted { $0.key < $1.key }.prefix(min(6, cascade + 1))
            for (index, column) in columns.enumerated() {
                let lowest = column.value.max { $0.point.row < $1.point.row }!.point
                after(Double(index) * 0.045) { $0.pillar(at: board.center(lowest), board: board) }
            }
        }
        if cells.count >= 4 || cascade >= 2 {
            for index in 0..<min(4, 1 + cells.count / 4 + cascade / 2) {
                after(0.08 + Double(index) * 0.07) { $0.butterfly(from: focus, index: index, board: board) }
            }
        }
        sparkle(at: focus, tint: Self.gold, count: min(46, cells.count * 5), speed: board.cell * 3.2 * energy, spread: board.cell)
        if cascade >= 3 { shake(board.cell * 0.05 * CGFloat(min(5, cascade))) }
    }

    /// One jewel bursting inside a power-up's path.
    func pop(at position: CGPoint, tint: UIColor, board: Board) {
        flash("FXGlow", at: position, tint: tint, size: board.cell * 1.9, duration: 0.34, grow: 1.3)
        flash("FXSpark", at: position, tint: .white, size: board.cell * 1.3, duration: 0.26, grow: 1.2, spin: 0.9)
        shatter(at: position, tint: tint, count: 3, force: board.cell * 5, size: board.cell * 0.22, board: board)
    }

    /// A puff of dust where a heavy jewel lands.
    func land(at position: CGPoint, weight: CGFloat, board: Board) {
        guard !reduceMotion else { return }
        let puff = sprite("FXGlow", at: position, tint: Self.gold, size: board.cell * 0.9)
        puff.size.height *= 0.35
        puff.alpha = 0.30 * weight
        puff.run(.sequence([.group([easeOut(.scaleX(to: 1.5, duration: 0.20)), .fadeOut(withDuration: 0.20)]), .removeFromParent()]))
    }

    /// Flames of light around the board for as long as Overdrive is active.
    func setOverdriveAura(tier: Int, board: Board) {
        guard tier != auraTier || (tier > 0 && auraLayer.children.isEmpty) else { return }
        auraTier = tier
        auraLayer.removeAllChildren()
        guard tier > 0 else { return }
        for (index, edge) in [CGPoint(x: board.rect.midX, y: board.rect.minY), CGPoint(x: board.rect.midX, y: board.rect.maxY)].enumerated() {
            let glow = SKSpriteNode(texture: RealmArt.texture("FXBeam"))
            glow.size = CGSize(width: board.rect.width * 1.06, height: board.cell * (0.9 + CGFloat(tier) * 0.25))
            glow.position = edge
            glow.color = tier >= 3 ? Self.rose : Self.gold
            glow.colorBlendFactor = 1
            glow.blendMode = .add
            glow.alpha = 0.55
            auraLayer.addChild(glow)
            guard !reduceMotion else { continue }
            glow.run(.repeatForever(.sequence([.fadeAlpha(to: 0.95, duration: 0.30 + Double(index) * 0.05), .fadeAlpha(to: 0.45, duration: 0.38)])))
        }
        guard !reduceMotion else { return }
        let embers = SKEmitterNode()
        embers.particleTexture = RealmArt.texture("FXSpark")
        embers.particleBirthRate = 16 * CGFloat(tier)
        embers.particleLifetime = 1.5
        embers.particlePositionRange = CGVector(dx: board.rect.width, dy: 4)
        embers.position = CGPoint(x: board.rect.midX, y: board.rect.minY)
        embers.emissionAngle = .pi / 2
        embers.emissionAngleRange = 0.35
        embers.particleSpeed = board.cell * 2.6
        embers.particleSpeedRange = board.cell * 1.4
        embers.particleScale = 0.16
        embers.particleScaleRange = 0.10
        embers.particleAlphaSpeed = -0.62
        embers.particleColor = tier >= 3 ? Self.rose : Self.gold
        embers.particleColorBlendFactor = 1
        embers.particleBlendMode = .add
        auraLayer.addChild(embers)
    }

    /// Forces the next `setOverdriveAura` to rebuild after actions were cancelled.
    func resetAura() {
        auraTier = 0
        auraLayer.removeAllChildren()
    }

    // MARK: Blockers and words

    func blockerHit(at position: CGPoint, kind: BlockerKind, destroyed: Bool, board: Board) {
        let look: (tint: UIColor, debris: Debris)
        switch kind {
        case .ice: look = (UIColor(red: 0.74, green: 0.94, blue: 1, alpha: 1), .crystal)
        case .chain: look = (UIColor(red: 0.62, green: 0.56, blue: 0.74, alpha: 1), .stone)
        case .moss: look = (UIColor(red: 0.54, green: 0.88, blue: 0.24, alpha: 1), .leaf)
        case .honey: look = (UIColor(red: 1, green: 0.70, blue: 0.12, alpha: 1), .honey)
        case .thorn: look = (UIColor(red: 1, green: 0.46, blue: 0.70, alpha: 1), .leaf)
        }
        let cell = board.cell
        flash("FXGlow", at: position, tint: look.tint, size: cell * (destroyed ? 2.6 : 1.5), duration: 0.34, grow: 1.2)
        guard !reduceMotion else { return }
        shatter(at: position, tint: look.tint, count: destroyed ? 11 : 4, force: cell * (destroyed ? 7.5 : 4),
                size: cell * (destroyed ? 0.34 : 0.22), debris: look.debris, board: board)
        if kind == .chain && destroyed {
            shatter(at: position, tint: Self.gold, count: 5, force: cell * 8, size: cell * 0.22, debris: .blast, board: board)
        }
        guard destroyed else { return }
        flash("FXRing", at: position, tint: look.tint, size: cell * 1.6, duration: 0.46, grow: 1.9)
        sparkle(at: position, tint: look.tint, count: 22, speed: cell * 3, spread: cell * 0.3)
        shake(cell * 0.06)
    }

    /// Moss and honey visibly creep, so the player sees why the board changed.
    func blockerGrew(at position: CGPoint, from source: CGPoint?, kind: BlockerKind, board: Board) {
        let tint = kind == .honey ? UIColor(red: 1, green: 0.66, blue: 0.10, alpha: 1) : UIColor(red: 0.50, green: 0.86, blue: 0.22, alpha: 1)
        if let source { beam(from: source, to: position, tint: tint, width: board.cell * 0.7, duration: 0.45) }
        flash("FXGlow", at: position, tint: tint, size: board.cell * 2.0, duration: 0.50, grow: 1.15)
        shatter(at: position, tint: tint, count: 5, force: board.cell * 2.2, size: board.cell * 0.2,
                debris: kind == .honey ? .honey : .leaf, board: board)
    }

    func callout(_ text: String, tint: UIColor, board: Board, size: CGFloat, hold: TimeInterval = 0.62, clearOf focus: CGPoint? = nil) {
        layer.childNode(withName: "vfx.callout")?.removeFromParent()
        let banner = SKNode()
        banner.name = "vfx.callout"
        // Words step aside for whatever they are naming.
        let lift = focus.map { $0.y > board.middle.y ? -board.cell * 2.4 : board.cell * 2.4 } ?? board.cell * 0.4
        banner.position = CGPoint(x: board.middle.x, y: board.middle.y + lift)
        banner.zPosition = 30
        let fontSize = min(board.cell * size, board.rect.width * 1.55 / CGFloat(max(6, text.count)))
        for (offset, color, z) in [(-fontSize * 0.09, UIColor(red: 0.24, green: 0.03, blue: 0.34, alpha: 1), CGFloat(0)), (0, UIColor.white, 0.1)] {
            let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            label.text = text
            label.fontSize = fontSize
            label.fontColor = color
            label.verticalAlignmentMode = .center
            label.position = CGPoint(x: 0, y: offset)
            label.zPosition = z
            banner.addChild(label)
        }
        let halo = SKSpriteNode(texture: RealmArt.texture("FXBeam"))
        halo.size = CGSize(width: fontSize * CGFloat(text.count) * 1.0, height: fontSize * 3.2)
        halo.color = tint
        halo.colorBlendFactor = 1
        halo.zPosition = -0.1
        halo.alpha = 0.95
        banner.addChild(halo)
        insert(banner)
        banner.setScale(reduceMotion ? 1 : 0.2)
        banner.alpha = 0
        let settle: SKAction = reduceMotion ? .fadeIn(withDuration: 0.08) : .sequence([
            .group([.fadeIn(withDuration: 0.06), easeOut(.scale(to: 1.18, duration: 0.14))]), .scale(to: 0.96, duration: 0.08), .scale(to: 1, duration: 0.06)
        ])
        let leave: SKAction = reduceMotion ? .fadeOut(withDuration: 0.12)
            : .group([.fadeOut(withDuration: 0.24), .moveBy(x: 0, y: board.cell * 0.7, duration: 0.24)])
        banner.run(.sequence([settle, .wait(forDuration: hold), leave, .removeFromParent()]))
    }

    // MARK: Painted effects

    /// Full-colour light painted for SweetRealms; never tinted. Normal blending keeps
    /// its colours intact over bright jewels, where additive light burns to white.
    @discardableResult
    func painted(_ asset: String, at position: CGPoint, size: CGSize) -> SKSpriteNode {
        let node = SKSpriteNode(texture: RealmArt.texture(asset))
        node.size = size
        node.position = position
        node.zPosition = 2
        insert(node)
        return node
    }

    /// Dims the board behind a big moment. Contrast makes light feel brighter
    /// without full-screen flashes, which are unsafe for photosensitive players.
    func veil(_ board: Board, strength: CGFloat, hold: TimeInterval) {
        layer.childNode(withName: "vfx.veil")?.removeFromParent()
        let node = SKSpriteNode(color: UIColor(red: 0.05, green: 0.01, blue: 0.13, alpha: 1), size: board.rect.size)
        node.name = "vfx.veil"
        node.position = board.middle
        node.zPosition = -1
        node.alpha = 0
        insert(node)
        node.run(.sequence([.fadeAlpha(to: strength, duration: 0.10), .wait(forDuration: hold), .fadeOut(withDuration: 0.30), .removeFromParent()]))
    }

    func paint(_ asset: String, at position: CGPoint, size: CGFloat, duration: TimeInterval, grow: CGFloat, spin: CGFloat = 0) {
        guard !reduceMotion else { return }
        let source = RealmArt.texture(asset).size()
        let node = painted(asset, at: position, size: CGSize(width: size, height: size * source.height / max(1, source.width)))
        node.setScale(0.3)
        node.run(.sequence([
            .group([easeOut(.scale(to: grow, duration: duration)), .rotate(byAngle: spin, duration: duration),
                    .sequence([.wait(forDuration: duration * 0.45), .fadeOut(withDuration: duration * 0.55)])]),
            .removeFromParent()
        ]))
    }

    func pillar(at base: CGPoint, board: Board) {
        guard !reduceMotion else { return }
        let node = painted("VFXPillar", at: CGPoint(x: base.x, y: base.y - board.cell * 0.5), size: CGSize(width: board.cell * 1.35, height: board.cell * 3.4))
        node.anchorPoint = CGPoint(x: 0.5, y: 0.04)
        node.yScale = 0.1
        node.run(.sequence([
            easeOut(.scaleY(to: 1.1, duration: 0.16)),
            .group([.fadeOut(withDuration: 0.34), .scaleX(to: 0.55, duration: 0.34)]), .removeFromParent()
        ]))
    }

    /// Carries match energy up to the surge meter above the board.
    func butterfly(from origin: CGPoint, index: Int, board: Board) {
        guard !reduceMotion else { return }
        let side = board.cell * 1.15
        let node = painted("VFXButterfly", at: origin, size: CGSize(width: side, height: side * 1.1))
        let bend: CGFloat = index.isMultiple(of: 2) ? 1 : -1
        let goal = CGPoint(x: board.middle.x + bend * board.cell * CGFloat(index), y: board.rect.maxY + board.cell * 0.2)
        let path = CGMutablePath()
        path.move(to: origin)
        path.addCurve(to: goal, control1: CGPoint(x: origin.x + bend * board.cell * 2.2, y: origin.y + board.cell * 0.4),
                      control2: CGPoint(x: goal.x - bend * board.cell * 1.6, y: goal.y - board.cell * 1.8))
        node.setScale(0.2)
        node.run(.repeatForever(.sequence([.scaleX(to: 0.35, duration: 0.09), .scaleX(to: 1, duration: 0.10)])), withKey: "flap")
        node.run(.sequence([
            .group([.scaleY(to: 1, duration: 0.12), easeIn(.follow(path, asOffset: false, orientToPath: false, duration: 0.85)),
                    .sequence([.wait(forDuration: 0.62), .fadeOut(withDuration: 0.23)])]),
            .removeFromParent()
        ]))
    }

    // MARK: Primitives

    func insert(_ node: SKNode) {
        if layer.children.count >= Self.nodeLimit {
            // Make room by dropping background sparkle, never the subject of an effect.
            layer.children.first { $0.zPosition < 4 && $0.name != "vfx.veil" && $0.physicsBody == nil }?.removeFromParent()
        }
        layer.addChild(node)
    }

    @discardableResult
    func sprite(_ asset: String, at position: CGPoint, tint: UIColor?, size: CGFloat, additive: Bool = true) -> SKSpriteNode {
        let node = SKSpriteNode(texture: RealmArt.texture(asset))
        node.size = CGSize(width: size, height: size)
        node.position = position
        if let tint {
            node.color = tint
            node.colorBlendFactor = 1
        }
        node.blendMode = additive ? .add : .alpha
        insert(node)
        return node
    }

    func flash(_ asset: String, at position: CGPoint, tint: UIColor, size: CGFloat, duration: TimeInterval, grow: CGFloat, spin: CGFloat = 0) {
        let node = sprite(asset, at: position, tint: tint, size: size)
        node.alpha = asset == "FXGlow" ? 0.42 : 0.80
        node.setScale(grow > 1 ? 0.45 : 1.4)
        node.run(.sequence([
            .group([easeOut(.scale(to: grow, duration: duration)), .rotate(byAngle: spin, duration: duration),
                    .sequence([.wait(forDuration: duration * 0.35), .fadeOut(withDuration: duration * 0.65)])]),
            .removeFromParent()
        ]))
    }

    func beam(from start: CGPoint, to end: CGPoint, tint: UIColor, width: CGFloat, duration: TimeInterval) {
        let node = sprite("FXBeam", at: start, tint: tint, size: width)
        node.size = CGSize(width: max(1, hypot(end.x - start.x, end.y - start.y)), height: width)
        node.anchorPoint = CGPoint(x: 0, y: 0.5)
        node.zRotation = atan2(end.y - start.y, end.x - start.x)
        node.xScale = 0.05
        node.run(.sequence([
            easeOut(.scaleX(to: 1, duration: duration * 0.35)),
            .group([.fadeOut(withDuration: duration * 0.65), .scaleY(to: 0.1, duration: duration * 0.65)]), .removeFromParent()
        ]))
    }

    /// How a kind of debris moves. Each material keeps its own weight and bounce.
    struct Debris {
        var texture = "FXShard"
        var restitution: CGFloat = 0.45
        var damping: CGFloat = 0.5
        var lift: CGFloat = 0.45
        var spin: CGFloat = 14
        var life: TimeInterval = 0.62
        var falls = true

        static let jewel = Debris()
        /// Heavy fragments that ricochet off the frame.
        static let blast = Debris(restitution: 0.70, damping: 0.2, lift: 0.25, spin: 20, life: 0.95)
        /// Opal splinters: fast out, then almost weightless.
        static let crystal = Debris(texture: "FXBolt", restitution: 0.55, damping: 1.7, lift: 0.55, spin: 5, life: 1.05)
        static let stone = Debris(restitution: 0.25, damping: 0.3, lift: 0.35, spin: 9, life: 0.80)
        /// Sticky drops that barely bounce.
        static let honey = Debris(texture: "FXGlow", restitution: 0.04, damping: 2.6, lift: 0.7, spin: 0, life: 0.75)
        /// Leaves and petals flutter instead of falling.
        static let leaf = Debris(texture: "FXPetal", restitution: 0, damping: 3.4, lift: 0.8, spin: 7, life: 1.2, falls: false)
    }

    /// Keeps fragments inside the wooden frame, so they bounce off its edges.
    private func raiseWalls(_ board: Board) {
        guard walledRect != board.rect else { return }
        walledRect = board.rect
        let body = SKPhysicsBody(edgeLoopFrom: board.rect.insetBy(dx: -board.cell * 0.05, dy: -board.cell * 0.05))
        body.categoryBitMask = Self.wallCategory
        body.collisionBitMask = 0
        body.isDynamic = false
        walls.physicsBody = body
    }

    /// Pooled rigid bodies: a fixed set of sprites is reused, so long chains
    /// never allocate their way into a dropped frame.
    func shatter(at position: CGPoint, tint: UIColor, count: Int, force: CGFloat, size: CGFloat,
                 debris: Debris = .jewel, board: Board? = nil) {
        guard !reduceMotion else { return }
        if let board { raiseWalls(board) }
        for index in 0..<min(count, max(0, Self.bodyLimit - livingShards)) {
            let shard = idleShards.popLast() ?? SKSpriteNode()
            let side = size * CGFloat.random(in: 0.7...1.3)
            shard.texture = RealmArt.texture(debris.texture)
            shard.size = CGSize(width: side, height: side)
            shard.position = position
            shard.color = tint
            shard.colorBlendFactor = debris.texture == "FXShard" ? 0.72 : 1
            shard.blendMode = debris.texture == "FXBolt" ? .add : .alpha
            shard.alpha = 1
            shard.setScale(1)
            shard.zRotation = CGFloat.random(in: 0...(.pi * 2))
            shard.zPosition = 3
            let body = SKPhysicsBody(circleOfRadius: max(1, size * 0.32))
            body.categoryBitMask = 0b1
            body.collisionBitMask = board == nil ? 0 : Self.wallCategory
            body.contactTestBitMask = 0
            body.restitution = debris.restitution
            body.friction = 0.2
            body.linearDamping = debris.damping
            body.angularDamping = debris.damping * 0.4
            body.affectedByGravity = debris.falls
            let angle = CGFloat(index) / CGFloat(max(1, count)) * .pi * 2 + CGFloat.random(in: -0.5...0.5)
            let speed = force * CGFloat.random(in: 0.55...1.1)
            body.velocity = CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed + force * debris.lift)
            body.angularVelocity = CGFloat.random(in: -1...1) * debris.spin
            shard.physicsBody = body
            livingShards += 1
            insert(shard)
            shard.run(.sequence([
                .wait(forDuration: debris.life * 0.5),
                .group([.fadeOut(withDuration: debris.life * 0.5), .scale(to: 0.3, duration: debris.life * 0.5)]),
                .run { [weak self, weak shard] in
                    guard let self, let shard else { return }
                    shard.physicsBody = nil
                    shard.removeFromParent()
                    self.livingShards = max(0, self.livingShards - 1)
                    if self.idleShards.count < Self.bodyLimit { self.idleShards.append(shard) }
                }
            ]))
        }
    }

    func sparkle(at position: CGPoint, tint: UIColor, count: Int, speed: CGFloat, spread: CGFloat,
                         angle: CGFloat = 0, cone: CGFloat = .pi * 2) {
        let node = emitter("FXSpark", tint: tint, count: count, lifetime: 0.75, speed: speed, scale: 0.26)
        node.position = position
        node.particlePositionRange = CGVector(dx: spread, dy: spread)
        node.emissionAngle = angle
        node.emissionAngleRange = cone
        schedule(node, delay: 0, life: 1.4)
    }

    func emitter(_ asset: String, tint: UIColor, count: Int, lifetime: CGFloat, speed: CGFloat, scale: CGFloat) -> SKEmitterNode {
        let node = SKEmitterNode()
        node.particleTexture = RealmArt.texture(asset)
        node.numParticlesToEmit = max(1, count)
        node.particleBirthRate = CGFloat(count) * 14
        node.particleLifetime = lifetime
        node.particleLifetimeRange = lifetime * 0.5
        node.particleSpeed = speed
        node.particleSpeedRange = speed * 0.7
        node.emissionAngleRange = .pi * 2
        node.yAcceleration = -speed * 0.8
        node.particleScale = scale
        node.particleScaleRange = scale * 0.6
        node.particleScaleSpeed = -scale / max(0.1, lifetime)
        node.particleAlphaSpeed = -0.9 / max(0.1, lifetime)
        node.particleColor = tint
        node.particleColorBlendFactor = 0.8
        node.particleBlendMode = .add
        return node
    }

    func schedule(_ node: SKNode, delay: TimeInterval, life: TimeInterval) {
        let start: (BoardVFX) -> Void = { vfx in
            vfx.insert(node)
            node.run(.sequence([.wait(forDuration: life), .removeFromParent()]))
        }
        if delay <= 0 { start(self) } else { after(delay, start) }
    }

    /// Timers live on the layer, so `clear()` also cancels everything still queued.
    func after(_ delay: TimeInterval, _ action: @escaping (BoardVFX) -> Void) {
        layer.run(.sequence([.wait(forDuration: max(0, delay)), .run { [weak self] in self.map(action) }]))
    }

    func shake(_ strength: CGFloat) {
        guard let scene, !reduceMotion, strength > 0 else { return }
        let home = CGPoint(x: scene.size.width / 2, y: scene.size.height / 2)
        var steps: [SKAction] = []
        for index in 0..<6 {
            let decay = strength * (1 - CGFloat(index) / 6)
            let angle = CGFloat(index) * 2.4 + CGFloat.random(in: 0...0.8)
            steps.append(.move(to: CGPoint(x: home.x + cos(angle) * decay, y: home.y + sin(angle) * decay), duration: 0.028))
        }
        steps.append(.move(to: home, duration: 0.04))
        shakeCamera.run(.sequence(steps), withKey: "shake")
    }

    func centroid(_ points: [CGPoint]) -> CGPoint {
        guard !points.isEmpty else { return .zero }
        let sum = points.reduce(CGPoint.zero) { CGPoint(x: $0.x + $1.x, y: $0.y + $1.y) }
        return CGPoint(x: sum.x / CGFloat(points.count), y: sum.y / CGFloat(points.count))
    }

    func easeIn(_ action: SKAction) -> SKAction { action.timingMode = .easeIn; return action }
    func easeOut(_ action: SKAction) -> SKAction { action.timingMode = .easeOut; return action }
}
