import SpriteKit
import UIKit
import GameCore

extension GemKind {
    var artName: String {
        switch self {
        case .ruby: return "Ruby"
        case .sapphire: return "Sapphire"
        case .emerald: return "Emerald"
        case .citrine: return "Citrine"
        case .amethyst: return "Amethyst"
        case .pearl: return "Pearl"
        }
    }
}

final class GameScene: SKScene {
    var session: GameSession?
    var onTurnAnimationStarted: (() -> Void)?
    var onTurnAnimationSettled: (() -> Void)?
    var onRareReward: ((RareReward) -> Void)?
    var isTurnAnimating: Bool { isAnimatingTurn }
    var isReadyForUITestTurn: Bool {
        view != nil && !isPaused && size.width > 0 && size.height > 0 && session != nil
    }

    /// True only after SpriteKit has materialized every board cell used by
    /// animateSwap's coordinate-based node lookup.
    var hasRenderedBoardForUITestTurn: Bool {
        guard isReadyForUITestTurn else { return false }
        for row in 0..<GameEngine.size {
            for column in 0..<GameEngine.size {
                if session?.engine.voids.contains(GridPoint(row: row, column: column)) == true { continue }
                guard childNode(withName: "gem-\(row)-\(column)") != nil else { return false }
            }
        }
        return true
    }
    private var firstTouch: GridPoint?
    private var selectionNode: SKNode?
    /// The jewel under the finger, raised off the board until it is let go or swapped.
    private var pickedNode: SKNode?
    private var pickedHeight: CGFloat = 0
    private var isAnimatingTurn = false { didSet { if isAnimatingTurn != oldValue { turnAge = 0; setTempo(1) } } }
    /// How long the present turn has been playing, in real seconds.
    private var turnAge: TimeInterval = 0
    /// 1, or faster once the player has tapped during a long celebration.
    private(set) var tempo: CGFloat = 1
    static let briskTempo: CGFloat = 2.5, celebrationAge: TimeInterval = 2.5
    /// A celebration has begun that takes a while.
    var onLongTurn: (() -> Void)?

    /// Everything on the board keeps one clock: actions, physics and the effects that are moved by hand.
    private func setTempo(_ value: CGFloat) {
        tempo = value
        speed = value
        physicsWorld.speed = value
    }
    private var reduceMotionEnabled: Bool { UIAccessibility.isReduceMotionEnabled }
    private var animationGeneration: UInt64 = 0
    private var boardRect = CGRect.zero
    private var renderedGeometrySize = CGSize.zero
    private var boardBackgroundNode: SKSpriteNode?
    private var gemNodes: [GridPoint: SKNode] = [:]
    /// The board's motion. Falling, landing, recoil and squash all come from here.
    private var jewels = JewelPhysics()
    /// Jewels that already left the board in the rules but are still being cleared on screen.
    private var dying: [GemIdentity: DyingJewel] = [:]
    private var wave: Wave?
    private var lastFrameTime: TimeInterval?
    /// Power-ups fired by a booster rather than by a jewel on the board.
    private var openingActivations: [SpecialActivation] = []
    private var openingStrike: (point: GridPoint, time: TimeInterval)?
    /// The two gems the player swapped, for the first wave of a turn.
    private var openingSwap: Set<GridPoint> = []
    /// The named pair whose blast is the next to play, and where the player put it.
    private var openingCombo: (combo: PowerCombo, point: GridPoint)?
    /// Extra colour over the board's own effects.
    private let bloom = ColorBloom()
    private let signature = PowerBloom()
    /// Where the power gems of this wave went off.
    private var strikers: [CGPoint] = []
    /// When a key's rays or falling meteors reach each cell of the wave that is about to play.
    private var openingPlan: BoardVFX.PowerPlan?
    /// The tier of an Overdrive whose heart wave is the next to play.
    private var heartWave: Int?
    /// Power gems planted for the rest of this turn come out of Overdrive's crest.
    private var isCrowning = false
    private var isPlayingFinale = false

    private struct DyingJewel {
        let node: SKNode
        let kind: GemKind
        let style: BoardVFX.ClearStyle
        let crowd: Int
        let energy: CGFloat
    }

    /// One cascade in progress: `finish` runs once everything has landed.
    private struct Wave {
        let generation: UInt64
        let deadline: TimeInterval
        let earliest: TimeInterval
        let finish: () -> Void
    }

    /// A Prismatic Surge that carries the jewels, and what follows it.
    private struct Surge {
        var ride: SurgeRide
        let gems: [GemIdentity: Gem], board: [[Gem?]], held: Set<GridPoint>, points: [GridPoint], generation: UInt64, finish: () -> Void
    }
    private var surge: Surge?

    private var gemIdentityNodes: [GemIdentity: SKNode] = [:]
    private var blockerNodes: [GridPoint: SKNode] = [:]
    private var lockNodes: [GridPoint: SKNode] = [:]
    private var hintNodes: [SKShapeNode] = []
    private let vfx = BoardVFX()
    private var idleSparkleClock: TimeInterval = 0
    private var vfxBoard: BoardVFX.Board { BoardVFX.Board(rect: boardRect, cell: boardRect.width / CGFloat(GameEngine.size)) }
    override func didMove(to view: SKView) {
        backgroundColor = .clear
        scaleMode = .resizeFill
        physicsWorld.gravity = CGVector(dx: 0, dy: -7.5)
        vfx.attach(to: self)
        bloom.attach(to: self)
        signature.attach(to: self)
        RealmArt.warmUp()
        vfx.onFlow = { [weak self] request in
            self?.signature.flow.play(request)
            self?.feel(request)
        }
        vfx.onShove = { [weak self] center, radius, strength in
            guard let self, self.boardRect.width > 0, !self.reduceMotionEnabled else { return }
            let cell = self.vfxBoard.cell
            self.seatJewels()
            self.jewels.shove(from: CGPoint(x: (center.x - self.boardRect.minX) / cell - 0.5, y: (center.y - self.boardRect.minY) / cell - 0.5),
                              radius: radius, strength: strength)
        }
        drawBoard()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        vfx.centerCamera()
        if isAnimatingTurn {
            // Initial SwiftUI/SpriteView layout can report a second size after the
            // test turn starts. Preserve the ordered event queue; finishTurnAnimation
            // will rebuild nodes against the final scene size.
            let arguments = ProcessInfo.processInfo.arguments
            let holdsTurnForUITest = arguments.contains("--uitesting-trigger-turn") ||
                arguments.contains("--uitesting-win-after-turn")
            if !holdsTurnForUITest { recoverToAuthoritativeState() }
        } else {
            drawBoard()
        }
    }

    func drawBoard(lastTurn: TurnResult? = nil, boardSnapshot: [[Gem?]]? = nil, blockerSnapshot: [GridPoint: Int]? = nil, animateGems: Bool = true) {
        guard let session else {
            removeAllChildren()
            gemNodes.removeAll()
            gemIdentityNodes.removeAll()
            blockerNodes.removeAll()
            lockNodes.removeAll()
            boardBackgroundNode = nil
            hintNodes.removeAll()
            renderedGeometrySize = .zero
            return
        }
        // The outline and its glow reach 6% beyond the playable grid on every side.
        let side = max(0, min(size.width, size.height) / 1.12)
        let cell = side / CGFloat(GameEngine.size)
        boardRect = CGRect(x: (size.width - side) / 2, y: (size.height - side) / 2, width: side, height: side)
        let renderBoard = boardSnapshot ?? session.engine.board
        let renderBlockers = blockerSnapshot ?? session.engine.blockers
        vfx.debris.setBounds(boardRect, cell: cell)
        bloom.field.setBounds(boardRect, cell: cell)
        bloom.isCalm = reduceMotionEnabled
        signature.setBounds(boardRect, cell: cell)
        signature.isCalm = reduceMotionEnabled
        signature.flow.isCalm = reduceMotionEnabled

        // Keep static geometry and keyed gem/blocker nodes alive across checkpoints.
        // Only short-lived feedback and hint nodes are replaced.
        hintNodes.forEach { $0.removeFromParent() }
        hintNodes.removeAll(keepingCapacity: true)

        let panel = GameArt.board(BoardShape(voids: session.engine.voids))
        let geometryChanged = renderedGeometrySize != size || boardBackgroundNode == nil || boardBackgroundNode?.name != panel
        if geometryChanged {
            boardBackgroundNode?.removeFromParent()

            let surface = SKSpriteNode(texture: RealmArt.texture(panel))
            surface.name = panel
            RealmArt.releaseBoardPanels(except: panel)
            surface.size = CGSize(width: side * 1.12, height: side * 1.12)
            surface.position = CGPoint(x: boardRect.midX, y: boardRect.midY)
            surface.zPosition = -3
            addChild(surface)
            boardBackgroundNode = surface
            renderedGeometrySize = size
        }

        if let lastTurn {
            if !reduceMotionEnabled {
                boardBackgroundNode?.run(.sequence([
                    .scale(to: 1.018, duration: 0.08),
                    .scale(to: 1.0, duration: 0.18)
                ]))
            }
            addTurnFeedback(lastTurn, cell: cell)
        }

        var visibleGemIDs = Set<GemIdentity>()
        var visibleBlockers = Set<GridPoint>()
        for row in 0..<GameEngine.size {
            for col in 0..<GameEngine.size {
                let point = GridPoint(row: row, column: col)
                let rect = CGRect(x: boardRect.minX + CGFloat(col) * cell + 2,
                                  y: boardRect.maxY - CGFloat(row + 1) * cell + 2,
                                  width: cell - 4, height: cell - 4)
                if let gem = renderBoard[row][col] {
                    visibleGemIDs.insert(gem.id)
                    addGem(gem, at: point, cell: cell, glides: animateGems)
                }
                if let hitPoints = renderBlockers[point] {
                    visibleBlockers.insert(point)
                    addBlocker(hitPoints, at: point, rect: rect)
                }
            }
        }
        for identity in Array(gemIdentityNodes.keys) where !visibleGemIDs.contains(identity) {
            gemIdentityNodes.removeValue(forKey: identity)?.removeFromParent()
        }
        gemNodes = gemNodes.filter { visibleGemIDs.contains(Self.gemIdentity(from: $0.value) ?? .legacy) }
        for point in Array(blockerNodes.keys) where !visibleBlockers.contains(point) {
            blockerNodes.removeValue(forKey: point)?.removeFromParent()
        }
        // Mid-turn, locks open when `strike` says so; otherwise the rules are the truth.
        if boardSnapshot == nil { layLocks(session.engine.locks) } else if geometryChanged { layLocks(lockNodes.compactMapValues(Self.lock(of:))) }
        vfx.attach(to: self)
        // Mid-turn snapshots must not reveal a reward before its own event plays.
        if boardSnapshot == nil { vfx.setOverdriveAura(tier: session.engine.overdriveTier, board: vfxBoard) }
    }

    private static func gemIdentity(from node: SKNode) -> GemIdentity? {
        guard let namespace = (node.userData?["gemIDNamespace"] as? NSNumber)?.uint64Value,
              let sequence = (node.userData?["gemIDSequence"] as? NSNumber)?.uint64Value else { return nil }
        return GemIdentity(namespace: namespace, sequence: sequence)
    }

    /// Creates or re-keys the sprite of one jewel. While the simulation is moving a
    /// jewel, only its identity changes here; its position belongs to the simulation.
    @discardableResult
    private func addGem(_ gem: Gem, at point: GridPoint, cell: CGFloat, glides: Bool = false, simulated: Bool = false,
                        keepsPower: Bool = false) -> SKNode {
        let center = centerPoint(for: point, cell: cell)
        if let occupant = gemNodes[point], Self.gemIdentity(from: occupant) != gem.id { gemNodes.removeValue(forKey: point) }
        let existing = gemIdentityNodes[gem.id], node = existing ?? SKNode()
        if existing == nil {
            node.userData = NSMutableDictionary()
            configureGemNode(node, gem: gem, cell: cell)
            addChild(node)
            gemIdentityNodes[gem.id] = node
        } else {
            if let row = node.userData?["gridRow"] as? Int, let column = node.userData?["gridColumn"] as? Int {
                let old = GridPoint(row: row, column: column)
                if old != point, gemNodes[old] === node { gemNodes.removeValue(forKey: old) }
            }
            if !keepsPower, node.userData?["gemKind"] as? Int != gem.kind.rawValue || node.userData?["gemPower"] as? String != gem.power.rawValue {
                node.removeAllChildren()
                configureGemNode(node, gem: gem, cell: cell)
            }
        }
        node.name = "gem-\(point.row)-\(point.column)"
        node.userData?["gemIDNamespace"] = NSNumber(value: gem.id.namespace)
        node.userData?["gemIDSequence"] = NSNumber(value: gem.id.sequence)
        node.userData?["gemKind"] = gem.kind.rawValue
        if !keepsPower || existing == nil { node.userData?["gemPower"] = gem.power.rawValue }
        node.userData?["gridRow"] = point.row
        node.userData?["gridColumn"] = point.column
        gemNodes[point] = node

        if simulated {
            if existing == nil { node.alpha = 0 }
            return node
        }
        // A jewel that is still ringing from its landing keeps its springs.
        guard !(jewels.isActive && existing != nil) else { return node }
        let travels = glides && existing != nil && !reduceMotionEnabled && hypot(node.position.x - center.x, node.position.y - center.y) > cell * 0.5
        node.removeAction(forKey: "glide")
        node.alpha = 1
        node.zRotation = 0
        node.setScale(1)
        if travels {
            // A reshuffle lifts every jewel and sets it down in its new place.
            let start = node.position, middle = CGPoint(x: boardRect.midX, y: boardRect.midY)
            let path = CGMutablePath()
            path.move(to: start)
            path.addQuadCurve(to: center, control: CGPoint(x: middle.x + (start.y - middle.y) * 0.9, y: middle.y - (start.x - middle.x) * 0.9))
            let glide = SKAction.follow(path, asOffset: false, orientToPath: false, duration: 0.40)
            glide.timingMode = .easeInEaseOut
            node.run(.sequence([
                .group([glide, .sequence([.scale(to: 0.82, duration: 0.16), .scale(to: 1.08, duration: 0.24)])]),
                .move(to: center, duration: 0.01), .scale(to: 1, duration: 0.10)
            ]), withKey: "glide")
        } else {
            node.position = center
        }
        return node
    }

    private func configureGemNode(_ node: SKNode, gem: Gem, cell: CGFloat) {
        let color = BoardVFX.tint(gem.kind)
        let texture = RealmArt.texture(gem.kind.artName)
        let sprite = SKSpriteNode(texture: texture)
        sprite.size = fitted(texture, side: cell * 0.86)
        sprite.zPosition = 1
        sprite.name = "gem.face"
        node.addChild(sprite)
        // Lifts the jewel off the glass. All of them share one picture, so the whole board costs one extra draw.
        let shade = SKSpriteNode(texture: RealmArt.texture("FXGlow"))
        shade.size = CGSize(width: cell * 1.06, height: cell * 0.94)
        shade.position = CGPoint(x: 0, y: -cell * 0.12)
        shade.color = UIColor(red: 0.02, green: 0, blue: 0.08, alpha: 1)
        shade.colorBlendFactor = 1
        shade.alpha = 0.62
        shade.zPosition = 0.1
        shade.name = "gem.shade"
        node.addChild(shade)
        guard gem.power != .none else { return }

        let glow = SKSpriteNode(texture: RealmArt.texture("FXGlow"))
        glow.size = CGSize(width: cell * 1.5, height: cell * 1.5)
        glow.color = color
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.zPosition = 0.5
        node.addChild(glow)
        if !reduceMotionEnabled {
            glow.run(.repeatForever(.sequence([.fadeAlpha(to: 0.45, duration: 0.55), .fadeAlpha(to: 1, duration: 0.55)])))
        }

        switch gem.power {
        case .none: break
        case .row, .column:
            let beam = SKSpriteNode(texture: RealmArt.texture("FXBeam"))
            beam.size = CGSize(width: cell * 1.02, height: cell * 0.46)
            beam.zRotation = gem.power == .row ? 0 : .pi / 2
            beam.color = .white
            beam.colorBlendFactor = 1
            beam.blendMode = .add
            beam.alpha = 0.72
            beam.zPosition = 2
            node.addChild(beam)
            addBadge(gem.power == .row ? "LightningRow" : "LightningColumn", to: node, side: cell * 0.66, at: .zero, sway: 0)
        case .bomb:
            addBadge("BoosterBomb", to: node, side: cell * 0.54, at: CGPoint(x: cell * 0.17, y: -cell * 0.17), sway: 0.12)
        case .heartlight:
            let rays = SKSpriteNode(texture: RealmArt.texture("FXRays"))
            rays.size = CGSize(width: cell * 1.7, height: cell * 1.7)
            rays.color = BoardVFX.gold
            rays.colorBlendFactor = 1
            rays.blendMode = .add
            rays.zPosition = 0.6
            node.addChild(rays)
            if !reduceMotionEnabled { rays.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: 9))) }
            addBadge("HeartlightWrappedJewel", to: node, side: cell * 0.66, at: CGPoint(x: cell * 0.08, y: -cell * 0.10), sway: 0.10)
        case .star:
            addBadge("StarCrystal", to: node, side: cell * 0.70, at: .zero, sway: 0.22)
        case .butterfly:
            addBadge("ButterflyJewel", to: node, side: cell * 0.80, at: CGPoint(x: 0, y: cell * 0.04), sway: 0.10)
            if !reduceMotionEnabled {
                node.children.last?.run(.repeatForever(.sequence([.scaleX(to: 0.55, duration: 0.16), .scaleX(to: 1, duration: 0.18), .wait(forDuration: 0.5)])), withKey: "wings")
            }
        case .swirl:
            // The orb carries two colours, so like the prism it wears no gem.
            sprite.isHidden = true
            addBadge("SwirlOrb", to: node, side: cell * 0.94, at: .zero, sway: 0)
            if !reduceMotionEnabled { node.children.last?.run(.repeatForever(.rotate(byAngle: -.pi * 2, duration: 5))) }
        case .prism:
            // A prism matches any colour it is swapped with, so it wears no gem.
            sprite.isHidden = true
            addBadge("PrismaticSurge", to: node, side: cell * 0.94, at: .zero, sway: 0.16)
        }
    }

    private func addBadge(_ asset: String, to node: SKNode, side: CGFloat, at position: CGPoint, sway: CGFloat) {
        let texture = RealmArt.texture(asset)
        let badge = SKSpriteNode(texture: texture)
        badge.size = fitted(texture, side: side)
        badge.position = position
        badge.zPosition = 4
        node.addChild(badge)
        guard sway > 0, !reduceMotionEnabled else { return }
        badge.run(.repeatForever(.sequence([
            .group([.rotate(toAngle: sway, duration: 0.7), .scale(to: 1.07, duration: 0.7)]),
            .group([.rotate(toAngle: -sway, duration: 0.7), .scale(to: 1, duration: 0.7)])
        ])))
    }

    private func fitted(_ texture: SKTexture, side: CGFloat) -> CGSize {
        let source = texture.size()
        let longest = max(source.width, source.height, 1)
        return CGSize(width: side * source.width / longest, height: side * source.height / longest)
    }

    override func update(_ currentTime: TimeInterval) {
        let real = lastFrameTime.map { max(0, currentTime - $0) } ?? 0
        lastFrameTime = currentTime
        guard !isPaused else { return }
        pace(currentTime)
        if isAnimatingTurn {
            let before = turnAge
            turnAge += min(0.1, real)
            if before < 4, turnAge >= 4, !isPlayingFinale { onLongTurn?() }
        }
        let elapsed = real * Double(tempo)
        vfx.debris.advance(elapsed)
        bloom.field.advance(elapsed)
        signature.advance(elapsed)
        advanceSurge(elapsed)
        advanceTugs(elapsed)
        advanceJewels(elapsed)
        glint(currentTime)
    }

    /// Set while Home, a menu or a result page hides the board.
    var isCovered = false
    private var busyUntil: TimeInterval = 0

    /// Full speed while anything moves or a finger is down; a resting board needs only 60 frames
    /// a second, a hidden one hardly any. Less heat between moves leaves more for the big ones.
    private func pace(_ currentTime: TimeInterval) {
        if isAnimatingTurn || firstTouch != nil || jewels.isActive || !vfx.debris.isEmpty { busyUntil = currentTime + 0.6 }
        let full = PowerSaving.boardFrameRate(PowerSaving.enabled)
        let rate = isCovered && !isAnimatingTurn ? PowerSaving.coveredFrameRate : (currentTime < busyUntil ? full : min(full, 60))
        if let view, view.preferredFramesPerSecond != rate { view.preferredFramesPerSecond = rate }
    }

    /// Now and then a resting jewel catches the light, so the board never looks frozen.
    private func glint(_ currentTime: TimeInterval) {
        guard !reduceMotionEnabled, !isAnimatingTurn, currentTime - idleSparkleClock > 0.85,
              let node = gemNodes.values.randomElement() else { return }
        idleSparkleClock = currentTime
        let glint = SKSpriteNode(texture: RealmArt.texture("FXSpark"))
        let side = boardRect.width / 8 * 0.62
        glint.size = CGSize(width: side, height: side)
        glint.position = CGPoint(x: -side * 0.35, y: side * 0.35)
        glint.blendMode = .add
        glint.zPosition = 6
        glint.setScale(0.1)
        node.addChild(glint)
        glint.run(.sequence([
            .group([.scale(to: 1, duration: 0.22), .rotate(byAngle: 0.8, duration: 0.22)]),
            .group([.scale(to: 0.1, duration: 0.26), .rotate(byAngle: 0.8, duration: 0.26)]), .removeFromParent()
        ]))
    }

    private func addBlocker(_ hitPoints: Int, at point: GridPoint, rect: CGRect) {
        // A cleared obstacle leaves the engine before its last frame is drawn, so
        // the node remembers what it was.
        let remembered = (blockerNodes[point]?.userData?["kind"] as? String).flatMap(BlockerKind.init)
        let kind = session?.engine.blockerKinds[point] ?? remembered ?? .ice
        let appearance = kind.artName
        let existing = blockerNodes[point]
        let needsRebuild = existing == nil
            || existing?.userData?["appearance"] as? String != appearance
            || existing?.userData?["hitPoints"] as? Int != hitPoints

        let node: SKNode
        if let existing, !needsRebuild {
            node = existing
            if let label = node.childNode(withName: "blocker-hit-points") as? SKLabelNode {
                label.text = "\(hitPoints)"
            }
        } else {
            existing?.removeFromParent()
            node = SKNode()
            node.name = "blocker-\(point.row)-\(point.column)"
            node.userData = NSMutableDictionary()
            node.userData?["appearance"] = appearance
            node.userData?["kind"] = kind.rawValue
            node.userData?["hitPoints"] = hitPoints

            if let image = UIImage(named: appearance) {
                let sprite = SKSpriteNode(texture: SKTexture(image: image))
                sprite.size = fitted(sprite.texture ?? RealmArt.texture(appearance), side: rect.width * 1.02)
                sprite.zPosition = 5
                node.addChild(sprite)
            } else {
                let fallback = SKShapeNode(rect: CGRect(
                    x: -rect.width / 2 + 3,
                    y: -rect.height / 2 + 3,
                    width: rect.width - 6,
                    height: rect.height - 6
                ), cornerRadius: 8)
                fallback.fillColor = UIColor(red: 0.55, green: 0.88, blue: 1, alpha: 0.58)
                fallback.strokeColor = UIColor(red: 0.88, green: 0.98, blue: 1, alpha: 0.95)
                fallback.lineWidth = 2.2
                fallback.glowWidth = 5
                fallback.zPosition = 5
                node.addChild(fallback)
            }

            // Remaining strength reads as a small numeral; a last hit needs none.
            let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            label.name = "blocker-hit-points"
            label.text = "\(hitPoints)"
            label.isHidden = hitPoints <= 1
            label.fontSize = rect.width * 0.34
            label.fontColor = .white
            label.verticalAlignmentMode = .center
            label.position = CGPoint(x: rect.width * 0.24, y: -rect.height * 0.22)
            label.zPosition = 7
            node.addChild(label)

            addChild(node)
            blockerNodes[point] = node
        }
        node.position = CGPoint(x: rect.midX, y: rect.midY)
    }

    // MARK: Held jewels

    private static func lock(of node: SKNode) -> JewelLock? {
        guard let kind = (node.userData?["kind"] as? String).flatMap(LockKind.init), let layers = node.userData?["layers"] as? Int else { return nil }
        return JewelLock(kind: kind, layers: layers)
    }

    /// The painted lock sits over its jewel, so the player always sees what is inside.
    private func layLocks(_ locks: [GridPoint: JewelLock]) {
        for (point, node) in lockNodes where locks[point] == nil {
            node.removeFromParent()
            lockNodes[point] = nil
        }
        let cell = vfxBoard.cell
        for (point, lock) in locks {
            let node: SKNode
            if let existing = lockNodes[point], Self.lock(of: existing) == lock { node = existing } else {
                lockNodes[point]?.removeFromParent()
                node = SKNode()
                node.name = "lock-\(point.row)-\(point.column)"
                node.zPosition = 6
                node.userData = NSMutableDictionary()
                node.userData?["kind"] = lock.kind.rawValue
                node.userData?["layers"] = lock.layers
                let texture = RealmArt.texture(lock.kind.artName)
                let sprite = SKSpriteNode(texture: texture)
                sprite.size = fitted(texture, side: cell * 1.0)
                node.addChild(sprite)
                if lock.layers > 1 {
                    // A second layer is a second, slightly turned lock: visibly tougher, no numbers needed.
                    let outer = SKSpriteNode(texture: texture)
                    outer.size = fitted(texture, side: cell * 1.08)
                    outer.zRotation = lock.kind == .ice ? .pi : .pi / 2
                    outer.alpha = 0.75
                    outer.zPosition = -0.1
                    node.addChild(outer)
                }
                addChild(node)
                lockNodes[point] = node
            }
            node.position = centerPoint(for: point, cell: cell)
        }
    }

    /// A lock cracks or bursts at the moment its match reaches it.
    /// Where a group of cells lies between the left (−1) and right (1) edge of the board.
    private func pan<Cells: Collection>(of cells: Cells) -> Float where Cells.Element == GridPoint {
        guard !cells.isEmpty else { return 0 }
        return Float(cells.reduce(0) { $0 + $1.column }) / Float(cells.count) / Float(GameEngine.size - 1) * 2 - 1
    }

    private func strikeLocks(_ changes: [LockChange]) {
        guard !changes.isEmpty else { return }
        let area = vfxBoard
        let opened = changes.contains { $0.remainingLayers == 0 }
        GameAudioManager.shared.play(opened ? .lockOpen : .blockerHit, pan: pan(of: changes.map(\.point)))
        GameHaptics.impact(opened ? .medium : .light)
        for change in changes {
            let position = area.center(change.point)
            vfx.lockHit(at: position, kind: change.kind, opened: change.remainingLayers == 0, board: area)
            guard let node = lockNodes[change.point] else { continue }
            if change.remainingLayers == 0 {
                lockNodes[change.point] = nil
                node.run(.sequence([.group([.scale(to: 1.35, duration: 0.08), .fadeOut(withDuration: 0.10)]), .removeFromParent()]))
                if let jewel = gemNodes.values.first(where: { hypot($0.position.x - position.x, $0.position.y - position.y) < area.cell * 0.3 }),
                   let identity = Self.gemIdentity(from: jewel) { jewels.jolt(identity, squash: 9) }
            } else {
                var locks = lockNodes.compactMapValues(Self.lock(of:))
                locks[change.point] = JewelLock(kind: change.kind, layers: change.remainingLayers)
                layLocks(locks)
                lockNodes[change.point]?.run(.sequence([.rotate(byAngle: 0.14, duration: 0.04), .rotate(byAngle: -0.28, duration: 0.07), .rotate(byAngle: 0.14, duration: 0.05)]))
            }
        }
    }

    private func addTurnFeedback(_ result: TurnResult, cell: CGFloat) {
        guard result.score > 0 else { return }
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        if result.cascades > 1 {
            label.text = "CASCADE x\(result.cascades)  +\(result.score)"
        } else {
            label.text = "+\(result.score)"
        }
        label.fontSize = result.cascades > 1 ? cell * 0.30 : cell * 0.26
        label.fontColor = result.cascades > 1 ? UIColor(red: 1, green: 0.88, blue: 0.38, alpha: 1) : .white
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        label.position = CGPoint(x: boardRect.midX, y: boardRect.maxY - cell * 0.30)
        label.zPosition = 20
        label.alpha = 0
        label.setScale(0.72)
        addChild(label)
        let appear = SKAction.group([
            .fadeIn(withDuration: reduceMotionEnabled ? 0.08 : 0.12),
            .scale(to: 1.0, duration: reduceMotionEnabled ? 0.08 : 0.16),
            .moveBy(x: 0, y: cell * (reduceMotionEnabled ? 0.04 : 0.18),
                    duration: reduceMotionEnabled ? 0.16 : 0.52)
        ])
        appear.timingMode = .easeOut
        label.run(.sequence([
            appear,
            .wait(forDuration: 0.18),
            .fadeOut(withDuration: 0.24),
            .removeFromParent()
        ]))
    }

    private func showMatchCallout(gemCount: Int, cascade: Int, clearOf focus: CGPoint? = nil) {
        let words: (String, UIColor, CGFloat)?
        switch (cascade, gemCount) {
        case (4..., _): words = ("MAGIC CHAIN ×\(cascade)", BoardVFX.rose, 0.46)
        case (3, _): words = ("ENCHANTED!", BoardVFX.gold, 0.46)
        case (2, _): words = ("SWEET CASCADE", BoardVFX.sky, 0.38)
        case (_, 7...): words = ("SPECTACULAR!", BoardVFX.gold, 0.44)
        case (_, 5...): words = ("BRILLIANT!", BoardVFX.gold, 0.40)
        case (_, 4): words = ("LOVELY!", BoardVFX.sky, 0.34)
        default: words = nil
        }
        guard let words else { return }
        vfx.callout(words.0, tint: words.1, board: vfxBoard, size: words.2, clearOf: focus)
    }

    func showHint(_ move: (GridPoint, GridPoint)) {
        hintNodes.forEach { $0.removeFromParent() }
        hintNodes.removeAll()
        let cell = boardRect.width / CGFloat(GameEngine.size)
        for point in [move.0, move.1] {
            let ring = SKShapeNode(circleOfRadius: cell * 0.43)
            ring.position = centerPoint(for: point, cell: cell)
            ring.strokeColor = UIColor(red: 1, green: 0.91, blue: 0.35, alpha: 1)
            ring.fillColor = .clear
            ring.lineWidth = 4
            ring.glowWidth = reduceMotionEnabled ? 3 : 10
            ring.zPosition = 10
            addChild(ring)
            if !reduceMotionEnabled {
                ring.run(.repeatForever(.sequence([
                    .fadeAlpha(to: 0.25, duration: 0.42),
                    .fadeAlpha(to: 1, duration: 0.42)
                ])))
            }
            hintNodes.append(ring)
        }
    }

    private func centerPoint(for point: GridPoint, cell: CGFloat) -> CGPoint {
        CGPoint(x: boardRect.minX + (CGFloat(point.column) + 0.5) * cell,
                y: boardRect.maxY - (CGFloat(point.row) + 0.5) * cell)
    }

    /// Stop transient SpriteKit actions while the app is inactive. GameCore remains
    /// authoritative; no partially animated board is persisted as game state.
    func pauseForInterruption() {
        firstTouch = nil
        removeSelectionFeedback()
        animationGeneration &+= 1
        isAnimatingTurn = false
        abandonWave()
        removeAllActions()
        cancelActionsRecursively(in: self)
        removeTransientEffects()
        isPaused = true
    }

    /// Reconcile the scene with the authoritative engine after foregrounding.
    /// Cancelling queued checkpoint actions prevents stale snapshots from replaying.
    func recoverToAuthoritativeState() {
        firstTouch = nil
        removeSelectionFeedback()
        animationGeneration &+= 1
        isAnimatingTurn = false
        abandonWave()
        removeAllActions()
        cancelActionsRecursively(in: self)
        removeTransientEffects()
        isPaused = false
        view?.isPaused = false
        // Cancelling actions also stopped the looping power-up glows; rebuild them.
        for node in gemIdentityNodes.values where node.userData?["gemPower"] as? String != GemPower.none.rawValue {
            node.userData?["gemPower"] = nil
        }
        vfx.resetAura()
        drawBoard(animateGems: false)
        onTurnAnimationSettled?()
    }

    private func cancelActionsRecursively(in node: SKNode) {
        node.removeAllActions()
        for child in node.children where child !== vfx.layer && child !== vfx.debris.layer { cancelActionsRecursively(in: child) }
    }

    private func removeTransientEffects() { vfx.clear(); bloom.clear(); signature.clear() }

    @discardableResult
    private func beginTurnAnimation() -> UInt64 {
        animationGeneration &+= 1
        isAnimatingTurn = true
        onTurnAnimationStarted?()
        return animationGeneration
    }

    private func finishTurnAnimation(generation: UInt64) {
        guard generation == animationGeneration else { return }
        isPlayingFinale = false
        isCrowning = false
        heartWave = nil
        openingCombo = nil
        openingPlan = nil
        drawBoard()
        isAnimatingTurn = false
        onTurnAnimationSettled?()
    }

    /// Performs VoiceOver swaps through the same authoritative session and animation path as touch input.
    @discardableResult
    func performAccessibleSwap(from first: GridPoint, to second: GridPoint, session: GameSession) -> Bool {
        guard !isAnimatingTurn else { return false }
        // Mark the turn as active before publishing the session mutation. A winning
        // swap can publish .won synchronously; the SwiftUI status observer must see
        // the animation lifecycle already active and defer the result overlay.
        let generation = beginTurnAnimation()
        let result = session.swap(first, second)
        guard result.isValid else {
            finishTurnAnimation(generation: generation)
            return false
        }
        GameAudioManager.shared.play(.swap)
        GameHaptics.impact(result.cascades > 1 ? .heavy : .medium)
        animateSwap(from: first, to: second, returning: false, generation: generation) { [weak self] in
            guard let self, generation == self.animationGeneration else { return }
            self.playResolutionEvents(result.events, generation: generation)
        }
        return true
    }

    /// The first sound of an aimed booster, while it swings, flies or falls.
    private static func opening(of booster: Booster) -> GameAudioEvent {
        switch booster {
        case .hammer: return .hammer
        case .rockets: return .rocket
        case .wand: return .starAward
        case .meteor: return .shuffle
        default: return .cascade
        }
    }

    /// Executes a VoiceOver-targeted booster only when the scene can accept a turn.
    @discardableResult
    func performAccessibleBooster(_ booster: Booster, at point: GridPoint, session: GameSession) -> Bool {
        guard !isAnimatingTurn else { return false }
        let generation = beginTurnAnimation()
        let result = session.use(booster, at: point)
        guard result.isValid else { finishTurnAnimation(generation: generation); return false }
        GameHaptics.impact(.heavy)
        GameAudioManager.shared.play(Self.opening(of: booster), pan: pan(of: [point]))
        let swing = booster == .meteor ? 0 : vfx.wield(booster.artName, at: vfxBoard.center(point), board: vfxBoard, strikes: booster == .hammer)
        if booster == .meteor {
            openingPlan = vfx.meteors(result.impacts, targets: result.events.first { $0.phase == .matchCleared }?.affected ?? [], board: vfxBoard)
            for impact in openingPlan?.landings(of: result.impacts) ?? [] { vfx.after(impact.time) { [weak self] _ in GameAudioManager.shared.play(.bomb, pan: self?.pan(of: [impact.point]) ?? 0) } }
            for impact in openingPlan?.landings(of: result.impacts) ?? [] { bloom.power(at: vfxBoard.center(impact.point), time: impact.time, reach: 5, board: vfxBoard) }
            playResolutionEvents(result.events, generation: generation)
        } else if booster == .hammer {
            openingStrike = (point, swing)
            playResolutionEvents(result.events, generation: generation)
        } else {
            advanceResolutionEvents(result.events, index: 0, generation: generation, after: swing)
        }
        return true
    }

    /// The jewel pops up towards the player on the very touch: larger, above its neighbours,
    /// with its shadow falling further away.
    private func pick(_ node: SKNode, cell: CGFloat) {
        pickedNode = node
        pickedHeight = node.zPosition
        node.zPosition = pickedHeight + 6
        node.removeAction(forKey: "pick")
        let shade = node.childNode(withName: "gem.shade")
        guard !reduceMotionEnabled else { node.setScale(1.12); return }
        node.setScale(1.08)
        let rise = SKAction.scale(to: 1.24, duration: 0.07)
        rise.timingMode = .easeOut
        node.run(.sequence([rise, .scale(to: 1.13, duration: 0.07), .scale(to: 1.17, duration: 0.06)]), withKey: "pick")
        shade?.run(.group([.move(to: CGPoint(x: cell * 0.04, y: -cell * 0.24), duration: 0.09), .scale(to: 1.10, duration: 0.09)]), withKey: "pick")
    }

    private func letGo() {
        guard let node = pickedNode else { return }
        pickedNode = nil
        node.zPosition = pickedHeight
        node.removeAction(forKey: "pick")
        let cell = boardRect.width / CGFloat(GameEngine.size), rest = CGPoint(x: 0, y: -cell * 0.12), shade = node.childNode(withName: "gem.shade")
        shade?.removeAction(forKey: "pick")
        guard !reduceMotionEnabled else { node.setScale(1); return }
        node.run(.sequence([.scale(to: 0.96, duration: 0.08), .scale(to: 1, duration: 0.06)]), withKey: "pick")
        shade?.run(.group([.move(to: rest, duration: 0.10), .scale(to: 1, duration: 0.10)]), withKey: "pick")
    }

    private func showSelectionFeedback(at point: GridPoint) {
        removeSelectionFeedback()
        GameHaptics.impact(.light)
        GameAudioManager.shared.play(.pick, pan: pan(of: [point]))
        if let node = childNode(withName: "gem-\(point.row)-\(point.column)") { pick(node, cell: boardRect.width / CGFloat(GameEngine.size)) }
        // Light from behind the raised jewel, never a ring across its face.
        let cell = boardRect.width / CGFloat(GameEngine.size)
        let halo = SKSpriteNode(texture: RealmArt.texture("FXGlow"))
        halo.size = CGSize(width: cell * 2.0, height: cell * 2.0)
        halo.position = centerPoint(for: point, cell: cell)
        halo.color = UIColor(red: 1, green: 0.86, blue: 0.52, alpha: 1)
        halo.colorBlendFactor = 1
        halo.blendMode = .add
        halo.zPosition = pickedHeight + 5
        halo.name = "selection-feedback"
        addChild(halo)
        selectionNode = halo
        if !reduceMotionEnabled {
            halo.run(.repeatForever(.sequence([.fadeAlpha(to: 0.60, duration: 0.34), .fadeAlpha(to: 1, duration: 0.34)])), withKey: "selection-pulse")
        }
    }

    private func removeSelectionFeedback() {
        letGo()
        selectionNode?.removeAllActions()
        selectionNode?.removeFromParent()
        selectionNode = nil
    }

    func tapDuringTurn() { if isAnimatingTurn, turnAge > Self.celebrationAge { setTempo(Self.briskTempo) } }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        // The finale is a gift, not a wait: a tap goes straight to the result.
        if isAnimatingTurn && isPlayingFinale { recoverToAuthoritativeState(); return }
        // A long celebration plays in full, or faster for those who would rather go on. Nothing is left out.
        tapDuringTurn()
        guard !isAnimatingTurn, let touch = touches.first,
              let point = gridPoint(from: touch.location(in: self)), session?.engine.voids.contains(point) != true else { return }
        if let session, let booster = session.selectedBooster, booster.needsTarget {
            if !performAccessibleBooster(booster, at: point, session: session) { GameAudioManager.shared.play(.invalidMove) }
            return
        }
        firstTouch = point
        showSelectionFeedback(at: point)
    }

    /// Swaps as soon as the direction is clear instead of waiting for the finger to lift.
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isAnimatingTurn, let touch = touches.first, let first = firstTouch, boardRect.width > 0 else { return }
        let cell = boardRect.width / CGFloat(GameEngine.size)
        let origin = centerPoint(for: first, cell: cell)
        let location = touch.location(in: self)
        let dx = location.x - origin.x, dy = location.y - origin.y
        guard max(abs(dx), abs(dy)) > cell * 0.55 else { return }
        let second = abs(dx) > abs(dy)
            ? GridPoint(row: first.row, column: first.column + (dx > 0 ? 1 : -1))
            : GridPoint(row: first.row + (dy > 0 ? -1 : 1), column: first.column)
        firstTouch = nil
        removeSelectionFeedback()
        guard (0..<GameEngine.size).contains(second.row), (0..<GameEngine.size).contains(second.column) else { return }
        performSwap(from: first, to: second)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isAnimatingTurn, let touch = touches.first, let first = firstTouch else { return }
        firstTouch = nil
        removeSelectionFeedback()
        guard let second = gridPoint(from: touch.location(in: self)),
              first != second else { return }

        performSwap(from: first, to: second)
    }

    private func performSwap(from first: GridPoint, to second: GridPoint) {
        guard let session, abs(first.row - second.row) + abs(first.column - second.column) == 1 else { return }
        // Mark the turn active before the session publishes a possible win, so the
        // result overlay waits for the board to settle.
        let generation = beginTurnAnimation()
        let result = session.swap(first, second)
        openingCombo = result.combo.map { ($0, second) }
        GameAudioManager.shared.play(result.isValid ? .swap : .invalidMove)
        GameHaptics.impact(result.isValid ? (result.cascades > 1 ? .medium : .light) : .rigid)
        animateSwap(from: first, to: second, returning: !result.isValid, generation: generation) { [weak self] in
            guard let self, generation == self.animationGeneration else { return }
            if result.isValid { self.playResolutionEvents(result.events, generation: generation) }
            else { self.finishTurnAnimation(generation: generation) }
        }
    }

    /// Prism and Shuffle act on the whole board and need no target.
    /// Puts the power-ups from the level card onto the fresh board, one flight each.
    func performStartHelpers(_ helpers: Set<StartHelper>, session: GameSession) {
        guard !isAnimatingTurn, !helpers.isEmpty else { return }
        let generation = beginTurnAnimation()
        let result = session.plantHelpers(helpers)
        guard result.isValid else { finishTurnAnimation(generation: generation); return }
        GameHaptics.impact(.heavy)
        let opens = vfx.wield("BoosterGift", at: vfxBoard.middle, board: vfxBoard, strikes: false)
        advanceResolutionEvents(result.events, index: 0, generation: generation, after: opens)
    }

    func performBoardBooster(_ booster: Booster, session: GameSession) {
        guard !isAnimatingTurn, !booster.needsTarget else { return }
        let generation = beginTurnAnimation()
        let result = session.use(booster)
        guard result.isValid else { finishTurnAnimation(generation: generation); return }
        GameHaptics.impact(.heavy)
        if booster == .shuffle {
            vfx.callout("SHUFFLE!", tint: BoardVFX.sky, board: vfxBoard, size: 0.44)
            jewels.reset()
            let lasts = stir(generation: generation)
            run(.sequence([.wait(forDuration: lasts), .run { [weak self] in
                self?.finishTurnAnimation(generation: generation)
            }]), withKey: "turn-resolution")
        } else {
            switch booster {
            case .crate:
                let opens = vfx.wield(booster.artName, at: vfxBoard.middle, board: vfxBoard, strikes: false)
                vfx.after(opens) { [weak self] vfx in
                    guard let self else { return }
                    vfx.callout("+\(GameSession.crateMoves) MOVES!", tint: BoardVFX.gold, board: self.vfxBoard, size: 0.50)
                }
                advanceResolutionEvents(result.events, index: 0, generation: generation, after: opens + 0.5)
            case .swarm:
                // The swarm rises from below the frame.
                openingActivations = [SpecialActivation(point: GridPoint(row: GameEngine.size, column: 3), power: .butterfly,
                                                        targets: (result.events.first?.affected ?? []).sorted { ($0.column, $0.row) < ($1.column, $1.row) })]
                playResolutionEvents(result.events, generation: generation)
            case .key:
                let wave = result.events.prefix { $0.phase != .matchCleared }
                openingPlan = vfx.turnKey((wave.flatMap(\.lockChanges).map(\.point) + (result.events.first { $0.phase == .cascadeStarted }?.affected ?? []))
                    .sorted { ($0.row, $0.column) < ($1.row, $1.column) }, board: vfxBoard)
                bloom.confetti(board: vfxBoard, delay: 0.62)
                playResolutionEvents(result.events, generation: generation)
            case .gift, .potion:
                let opens = vfx.wield(booster.artName, at: vfxBoard.middle, board: vfxBoard, strikes: false)
                advanceResolutionEvents(result.events, index: 0, generation: generation, after: opens)
            default:
                openingActivations = [SpecialActivation(point: GridPoint(row: 3, column: 3), power: .prism)]
                playResolutionEvents(result.events, generation: generation)
            }
        }
    }

    /// Shuffle: every jewel is stirred round the middle, vanishes in the whirl, and comes out of it at its new place.
    private func stir(generation: UInt64) -> TimeInterval {
        guard !reduceMotionEnabled else { drawBoard(); return 0.06 }
        let area = vfxBoard, eye = area.middle, goes = 0.46, comes = 0.40
        vfx.stir(board: area, lasts: goes + comes)
        for node in gemIdentityNodes.values {
            let dx = node.position.x - eye.x, dy = node.position.y - eye.y, far = hypot(dx, dy), bearing = atan2(dy, dx), path = CGMutablePath()
            path.move(to: node.position)
            for step in 1...12 { let t = CGFloat(step) / 12, radius = far * (1 - t * t), angle = bearing - t * .pi * 1.2; path.addLine(to: CGPoint(x: eye.x + cos(angle) * radius, y: eye.y + sin(angle) * radius)) }
            let ride = SKAction.follow(path, asOffset: false, orientToPath: false, duration: goes), shrink = SKAction.scale(to: 0.2, duration: goes)
            ride.timingMode = .easeIn
            shrink.timingMode = .easeIn
            node.run(.group([ride, shrink]), withKey: "glide")
        }
        vfx.after(goes + 0.02) { [weak self] _ in
            guard let self, generation == self.animationGeneration else { return }
            for node in self.gemIdentityNodes.values { node.removeAction(forKey: "glide"); node.setScale(1) }
            self.drawBoard(animateGems: false)
            for node in self.gemIdentityNodes.values {
                node.removeAction(forKey: "glide")
                let home = node.position, wait = Double(hypot(home.x - eye.x, home.y - eye.y) / max(1, area.cell)) * 0.018
                node.position = eye
                node.setScale(0.2)
                let fly = SKAction.move(to: home, duration: comes - 0.10), grow = SKAction.sequence([.scale(to: 1.12, duration: comes - 0.10), .scale(to: 1, duration: 0.07)])
                fly.timingMode = .easeOut
                node.run(.sequence([.wait(forDuration: wait), .group([fly, grow])]), withKey: "glide")
            }
        }
        return goes + comes + 0.16
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        firstTouch = nil
        removeSelectionFeedback()
    }


    private func playResolutionEvents(_ events: [TurnEvent], index: Int = 0, generation: UInt64) {
        guard generation == animationGeneration, isAnimatingTurn else { return }
        guard index < events.count else {
            finishTurnAnimation(generation: generation)
            return
        }
        let event = events[index]
        switch event.phase {
        case .swapCommitted:
            openingSwap = event.affected
            let launchArguments = ProcessInfo.processInfo.arguments
            let holdsTurnForUITest = launchArguments.contains("--uitesting-trigger-turn") ||
                launchArguments.contains("--uitesting-win-after-turn")
            // Keep the first committed event observable so UI tests can verify
            // interruption recovery and that terminal overlays wait for settlement.
            advanceResolutionEvents(events, index: index + 1, generation: generation,
                                    after: holdsTurnForUITest ? 3.0 : 0.01)
        case .cascadeStarted:
            if event.cascadeIndex > 1 {
                GameAudioManager.shared.playCascade(event.cascadeIndex)
                GameHaptics.impact(event.cascadeIndex >= 3 ? .heavy : .medium)
            }
            let next = events[(index + 1)...].firstIndex { !Self.wavePhases.contains($0.phase) } ?? events.count
            playWave(events[index..<next], generation: generation) { [weak self] in
                self?.playResolutionEvents(events, index: next, generation: generation)
            }
        case .specialActivated, .blockersDamaged, .matchCleared, .gemsFell, .gemsSpawned:
            // Waves consume these together; one on its own is only a checkpoint.
            advanceResolutionEvents(events, index: index + 1, generation: generation, after: 0)
        case .powersPlanted:
            openingSwap = []   // planted gems all fire together
            playPlanting(event, events: events, index: index, generation: generation)
        case .rareReward:
            guard let reward = event.rareReward else {
                advanceResolutionEvents(events, index: index + 1, generation: generation, after: 0)
                return
            }
            switch reward.kind {
            case .heartlightJewel: GameAudioManager.shared.play(.wrappedJewel)
            case .prismaticSurge: GameAudioManager.shared.playReward(.surge, tier: reward.tier)
            case .heartlightOverdrive: GameAudioManager.shared.playReward(.overdrive, tier: reward.tier)
            }
            GameHaptics.impact(.heavy)
            if reward.kind != .heartlightJewel { bloom.confetti(board: vfxBoard, delay: 0.46) }
            if reward.kind == .prismaticSurge { signature.surge(delay: 0.46, board: vfxBoard) }
            if reward.kind == .heartlightOverdrive { signature.overdrive(delay: 0.46, tier: reward.tier, board: vfxBoard) }
            let hold = vfx.present(reward, board: vfxBoard, multiplier: RareMatchRules.overdriveMultiplier(tier: reward.tier))
            if reward.kind == .prismaticSurge {
                onRareReward?(reward)
                guard !reduceMotionEnabled else {
                    drawBoard(boardSnapshot: event.board, blockerSnapshot: event.blockers, animateGems: false)
                    advanceResolutionEvents(events, index: index + 1, generation: generation, after: hold)
                    return
                }
                rideSurge(reward, board: event.board, blockers: event.blockers, generation: generation) { [weak self] in
                    self?.playResolutionEvents(events, index: index + 1, generation: generation)
                }
                return
            }
            if reward.kind == .heartlightOverdrive {
                vfx.setOverdriveAura(tier: reward.tier, board: vfxBoard)
                // An Overdrive that is only extended has no wave of its own.
                if index + 1 < events.count, events[index + 1].phase == .cascadeStarted {
                    heartWave = reward.tier
                    isCrowning = true
                }
            }
            onRareReward?(reward)
            advanceResolutionEvents(events, index: index + 1, generation: generation, after: hold)
        case .blockersEvolved:
            for change in event.blockerChanges {
                let kind = session?.engine.blockerKinds[change.point] ?? .ice
                let position = vfxBoard.center(change.point)
                let source = kind == .honey ? blockerNodes.filter { $0.value.userData?["kind"] as? String == BlockerKind.honey.rawValue }
                    .map(\.value.position).min { hypot($0.x - position.x, $0.y - position.y) < hypot($1.x - position.x, $1.y - position.y) } : nil
                gemNodes[change.point]?.run(.group([.scale(to: 0.4, duration: 0.2), .fadeOut(withDuration: 0.2)]))
                vfx.blockerGrew(at: position, from: source, kind: kind, board: vfxBoard)
            }
            GameAudioManager.shared.play(.blockerHit)
            drawBoard(boardSnapshot: event.board, blockerSnapshot: event.blockers, animateGems: false)
            for change in event.blockerChanges where !reduceMotionEnabled {
                guard let node = blockerNodes[change.point] else { continue }
                node.setScale(change.previousHitPoints == 0 ? 0.1 : 0.85)
                node.run(.sequence([.scale(to: 1.14, duration: 0.18), .scale(to: 0.95, duration: 0.10), .scale(to: 1, duration: 0.08)]))
            }
            advanceResolutionEvents(events, index: index + 1, generation: generation, after: reduceMotionEnabled ? 0.06 : 0.42)
        case .boardRefilled:
            // Compatibility marker: the preceding fall and spawn events own the visuals.
            advanceResolutionEvents(events, index: index + 1, generation: generation, after: 0)
        case .boardRecovered:
            jewels.reset()
            drawBoard(boardSnapshot: event.board, blockerSnapshot: event.blockers)
            let recoveryDuration = reduceMotionEnabled ? 0.06 : 0.54
            advanceResolutionEvents(events, index: index + 1, generation: generation, after: recoveryDuration)
        case .turnCompleted:
            if session?.status == .won {
                GameAudioManager.shared.play(.victory)
                if session?.victoryMilestoneTitle != nil {
                    GameAudioManager.shared.play(.restoration)
                    if (session?.level ?? 1).isMultiple(of: 10) {
                        GameAudioManager.shared.play(.chapterTransition)
                    } else {
                        GameAudioManager.shared.play(.starAward)
                    }
                }
            } else if session?.status == .lost {
                GameAudioManager.shared.play(.defeat)
            }
            finishTurnAnimation(generation: generation)
        }
    }

    private static let wavePhases: Set<TurnEventPhase> = [.specialActivated, .blockersDamaged, .matchCleared, .gemsFell, .gemsSpawned, .boardRefilled]

    /// Plays one cascade as a single continuous motion. The rules have already decided
    /// everything; this works out when each jewel clears and hands the board to the
    /// simulation, so columns fall while the effect is still travelling.
    private func playWave(_ events: ArraySlice<TurnEvent>, generation: UInt64, completion: @escaping () -> Void) {
        guard let opening = events.first, let cleared = events.first(where: { $0.phase == .matchCleared }),
              let settled = events.last(where: { $0.phase == .gemsSpawned || $0.phase == .boardRefilled }) else { completion(); return }
        let area = vfxBoard, cell = area.cell, targets = cleared.affected, before = cleared.board
        let activations = openingActivations + events.flatMap(\.specialActivations)
        openingActivations = []
        let heart = heartWave, named = openingCombo, prepared = openingPlan, isForced = heart != nil || prepared != nil
        heartWave = nil
        openingCombo = nil
        openingPlan = nil

        guard !reduceMotionEnabled else {
            GameAudioManager.shared.playMatch(gemCount: targets.count, cascade: opening.cascadeIndex)
            for point in targets {
                if let kind = before[point.row][point.column]?.kind { vfx.pop(kind, at: area.center(point), style: .match, crowd: targets.count, energy: 1, board: area) }
                gemNodes[point]?.run(.fadeOut(withDuration: 0.08))
            }
            strike(events.flatMap(\.blockerChanges))
            strikeLocks(events.flatMap(\.lockChanges))
            run(.sequence([.wait(forDuration: 0.12), .run { [weak self] in
                guard let self, generation == self.animationGeneration else { return }
                self.jewels.reset()
                self.drawBoard(boardSnapshot: settled.board, blockerSnapshot: settled.blockers, animateGems: false)
                completion()
            }]), withKey: "turn-resolution")
            return
        }

        // 1. Decide when and how each cell clears.
        var plan = BoardVFX.PowerPlan()
        if let heart {
            // The wave that follows an Overdrive crest is the crest's own.
            GameAudioManager.shared.playPowers(Set(activations.map(\.power.rawValue)).union([GemPower.heartlight.rawValue]))
            GameHaptics.impact(.heavy)
            plan = vfx.heartWave(tier: heart, activations: activations, targets: targets, board: area)
        } else if let prepared {
            if !activations.isEmpty { GameAudioManager.shared.playPowers(Set(activations.map(\.power.rawValue))) }
            plan = activations.isEmpty ? prepared : vfx.activate(activations, targets: targets, board: area, wave: prepared)
            // Anything the key or the rocks set off without touching it goes last.
            let late = prepared.hits.values.map(\.time).max() ?? 0.2
            for point in targets where plan.hits[point] == nil { plan.hit(point, at: late + 0.06, .match) }
        } else if !activations.isEmpty {
            let powers = Set(activations.map(\.power))
            GameAudioManager.shared.playPowers(Set(powers.map(\.rawValue)))
            GameHaptics.impact(activations.count > 1 || powers.contains(.heartlight) ? .heavy : .medium)
            plan = vfx.activate(activations, origins: openingSwap, targets: targets, board: area)
        }
        openingSwap = []
        let births = newPowers(on: settled.board)
        if activations.isEmpty && !isForced {
            let struck = openingStrike
            let merging = births.reduce(into: [GridPoint: CGPoint]()) { found, birth in
                for point in connected(to: birth.key, kind: birth.value.kind, within: targets, board: before) { found[point] = area.center(birth.key) }
            }
            let ordered = targets.sorted { ($0.column, $0.row) < ($1.column, $1.row) }
            for (order, point) in ordered.enumerated() {
                if let struck { plan.hit(point, at: struck.time + (point == struck.point ? 0 : 0.05), .blast(area.center(struck.point))) }
                else if let goal = merging[point] { plan.hit(point, at: 0.20, .merge(goal)) }
                else { plan.hit(point, at: 0.13 + min(0.10, Double(order) * 0.014), .match) }
            }
        }
        // A hammer's dust settles before anything falls, too.
        if let swung = openingStrike { plan.wait(for: swung.time + 0.26) }
        openingStrike = nil
        let energy = min(1.35, 1 + CGFloat(opening.cascadeIndex - 1) * 0.10)

        // 2. Detach the jewels that are leaving, then lay out the finished board.
        for point in targets {
            guard let gem = before[point.row][point.column], let hit = plan.hits[point] else { continue }
            guard let node = gemIdentityNodes.removeValue(forKey: gem.id) else { continue }
            if gemNodes[point] === node { gemNodes.removeValue(forKey: point) }
            node.name = "gem.leaving"
            node.zPosition = 1
            let shownKind = (node.userData?["gemKind"] as? Int).flatMap(GemKind.init(rawValue:)) ?? gem.kind
            dying[gem.id] = DyingJewel(node: node, kind: shownKind, style: hit.style, crowd: targets.count, energy: energy)
            rehearse(node, hit: hit, fuse: plan.fuses[point], cell: cell)
        }
        let openings = Dictionary(events.flatMap(\.blockerChanges).map { change in
            (change.point, (GridPoint.neighbours(of: change.point) + [change.point]).compactMap { plan.hits[$0]?.time }.min() ?? 0.16)
        }, uniquingKeysWith: min)
        let bornIdentities = Set(births.values.map(\.id))
        for row in 0..<GameEngine.size {
            for column in 0..<GameEngine.size {
                guard let gem = settled.board[row][column] else { continue }
                addGem(gem, at: GridPoint(row: row, column: column), cell: cell, simulated: true, keepsPower: bornIdentities.contains(gem.id))
            }
        }
        // A lock opens with the first clear that touches it, and its column waits for that.
        let unlocks = Dictionary(events.flatMap(\.lockChanges).map { change -> (GridPoint, TimeInterval) in
            let near = ([change.point] + GridPoint.neighbours(of: change.point)).compactMap { plan.hits[$0]?.time }
            return (change.point, plan.hits[change.point]?.time ?? near.min() ?? plan.hits.values.map(\.time).max() ?? 0.16)
        }, uniquingKeysWith: min)
        for (point, time) in unlocks { plan.holds[point.column] = max(plan.holds[point.column] ?? 0, time) }
        // Clearing runs over into falling without a stop. While the last light of a power-up is still going out, the columns
        // begin to pour, one after the other from where it went off outwards. After a match its columns follow at once.
        let isGrand = !activations.isEmpty || isForced
        if isGrand {
            let from = activations.first?.point.column ?? targets.first?.column ?? GameEngine.size / 2, last = targets.compactMap { plan.hits[$0]?.time }.max() ?? 0
            let begins = activations.isEmpty ? max(plan.settles - 0.04, last + 0.10) : last + 0.16
            for column in 0..<GameEngine.size {
                let own = targets.filter { $0.column == column }.compactMap { plan.hits[$0]?.time }.max() ?? 0, opened = unlocks.filter { $0.key.column == column }.map(\.value).max() ?? 0
                plan.holds[column] = max(begins + 0.030 * Double(abs(column - from)), own + 0.06, opened)
            }
        } else {
            // After a match the jewels are seen to vanish before the next ones come.
            for (point, hit) in plan.hits where targets.contains(point) { plan.holds[point.column] = max(plan.holds[point.column] ?? 0, hit.time + 0.14) }
        }
        jewels.begin(before: before, after: settled.board, blockers: Set(cleared.blockers.keys).union(cleared.locks.keys).union(session?.engine.voids ?? []),
                     clears: plan.hits.filter { targets.contains($0.key) }.mapValues(\.time),
                     openings: openings.filter { cleared.blockers[$0.key] == nil }, holds: plan.holds)

        // Colour rides on the same timing and changes nothing else.
        bloom.wave(targets.compactMap { point in
            guard let gem = before[point.row][point.column], let hit = plan.hits[point] else { return nil }
            if case .merge = hit.style { return nil }
            return (gem.kind, area.center(point), hit.time)
        }, cascade: opening.cascadeIndex, isPowered: !activations.isEmpty || isForced, board: area)
        signature.tell(targets.compactMap { point in
            guard let gem = before[point.row][point.column], let hit = plan.hits[point] else { return nil }
            if case .merge = hit.style { return nil }
            return .init(at: area.center(point), tint: BoardVFX.tint(gem.kind), hit: hit.time, falls: max(plan.holds[point.column] ?? 0, hit.time) + 0.10)
        }, isPowered: isGrand, board: area)
        if isGrand {
            signature.pour(into: Dictionary(grouping: targets, by: \.column).map { column, cells in
                let low = cells.map { area.center($0).y }.min() ?? area.rect.minY
                return (area.center(cells[0]).x, low, (plan.holds[column] ?? 0) + 0.04)
            }, board: area)
        }
        // The light of what vanished flies up its column, and the new jewels come out of it.
        for point in targets {
            guard let gem = before[point.row][point.column], let hit = plan.hits[point] else { continue }
            if case .merge = hit.style { continue }
            signature.rise(gem.kind, from: area.center(point), at: hit.time, pours: plan.holds[point.column] ?? hit.time, crowd: targets.count, board: area)
        }
        for (order, activation) in activations.enumerated() where activation.point.row < GameEngine.size {
            signature.fire(activation.power, at: area.center(activation.point), start: plan.fuses[activation.point] ?? 0, order: order,
                           goals: activation.targets.compactMap { point in plan.hits[point].map { (area.center(point), $0.time) } }, board: area)
        }
        strikers = activations.filter { $0.point.row < GameEngine.size }.map { area.center($0.point) }
        for activation in activations where activation.point.row < GameEngine.size && activation.power != .butterfly {
            bloom.power(at: area.center(activation.point), time: (plan.fuses[activation.point] ?? 0) + 0.45, reach: activation.power == .heartlight ? 9 : 6, board: area)
        }

        // 3. Everything that happens on the way is timed from the same plan.
        let first = plan.hits.values.map(\.time).min() ?? 0
        let score = targets.reduce(0) { $0 + (before[$1.row][$1.column] == nil ? 0 : 60) } * max(1, opening.cascadeIndex)
        let centres = targets.map(area.center)
        let tint = targets.first.flatMap { before[$0.row][$0.column] }.map { BoardVFX.tint($0.kind) } ?? BoardVFX.gold
        vfx.after(first) { [weak self] vfx in
            guard let self, generation == self.animationGeneration else { return }
            GameAudioManager.shared.playMatch(gemCount: targets.count, cascade: opening.cascadeIndex, pan: self.pan(of: targets))
            vfx.points(score, at: vfx.centroid(centres), tint: tint, board: area)
            var feet: [Int: CGPoint] = [:]
            for point in targets { let spot = area.center(point); if spot.y < feet[point.column]?.y ?? .infinity { feet[point.column] = spot } }
            vfx.celebrate(activations.isEmpty && !isForced ? centres : [], columns: feet, cascade: opening.cascadeIndex, board: area)
        }
        // Words wait until the force of a power-up has passed, so they never cover it.
        vfx.after(activations.isEmpty && !isForced ? first : (plan.hits.values.map(\.time).max() ?? first) + 0.12) { [weak self] _ in
            guard let self, generation == self.animationGeneration, !self.isPlayingFinale else { return }
            if let named { self.bloom.confetti(board: area); let spot = named.combo == .colorStorm ? area.middle : area.center(named.point); vfx.salute(named.combo, at: spot, board: area); self.signature.combine(named.combo, at: spot, board: area); return }
            guard !targets.isEmpty else { return }
            self.showMatchCallout(gemCount: targets.count, cascade: opening.cascadeIndex, clearOf: activations.isEmpty && !isForced ? nil : vfx.centroid(centres))
        }
        for (time, changes) in Dictionary(grouping: events.flatMap(\.blockerChanges), by: { openings[$0.point] ?? first }) {
            vfx.after(time) { [weak self] _ in
                guard let self, generation == self.animationGeneration else { return }
                self.strike(changes)
            }
        }
        for (time, changes) in Dictionary(grouping: events.flatMap(\.lockChanges), by: { unlocks[$0.point] ?? first }) {
            vfx.after(time) { [weak self] _ in
                guard let self, generation == self.animationGeneration else { return }
                self.strikeLocks(changes)
            }
        }
        for (point, gem) in births {
            vfx.after(0.20) { [weak self] vfx in
                guard let self, generation == self.animationGeneration else { return }
                self.birth(gem, near: point, cell: cell)
            }
        }
        let last = max(plan.hits.values.map(\.time).max() ?? 0, plan.holds.values.max() ?? 0)
        wave = Wave(generation: generation, deadline: jewels.clock + last + 5, earliest: jewels.clock + last + 0.10, finish: completion)
    }

    /// Jewels that turned into power-ups in this wave but do not look like it yet.
    private func newPowers(on board: [[Gem?]]) -> [GridPoint: Gem] {
        var found: [GridPoint: Gem] = [:]
        for gem in board.joined().compactMap({ $0 }) where gem.power != .none {
            guard let node = gemIdentityNodes[gem.id], node.userData?["gemPower"] as? String == GemPower.none.rawValue,
                  let row = node.userData?["gridRow"] as? Int, let column = node.userData?["gridColumn"] as? Int else { continue }
            // After a swap the sprite has moved, so its place on screen decides the cell.
            found[gridPoint(from: node.position) ?? GridPoint(row: row, column: column)] = gem
        }
        return found
    }

    private func connected(to start: GridPoint, kind: GemKind, within cells: Set<GridPoint>, board: [[Gem?]]) -> Set<GridPoint> {
        var found = Set<GridPoint>(), queue = [start]
        while let point = queue.popLast() {
            for next in GridPoint.neighbours(of: point) where cells.contains(next) && !found.contains(next) && board[next.row][next.column]?.kind == kind {
                found.insert(next)
                queue.append(next)
            }
        }
        return found
    }

    /// What a jewel does in the moments before it is cleared.
    private func rehearse(_ node: SKNode, hit: BoardVFX.PowerPlan.Hit, fuse: TimeInterval?, cell: CGFloat) {
        node.removeAction(forKey: "glide")
        // The effect draws its own rocket, bomb or orb in place of a firing power-up.
        if let fuse { node.run(.sequence([.wait(forDuration: fuse), .fadeOut(withDuration: 0.05)]), withKey: "leave"); return }
        switch hit.style {
        case .match:
            node.run(.sequence([.wait(forDuration: max(0, hit.time - 0.11)), .scale(to: 1.20, duration: 0.08), .scale(to: 0.86, duration: 0.03)]), withKey: "leave")
        case .merge(let goal):
            let draw = SKAction.move(to: goal, duration: hit.time - 0.05)
            draw.timingMode = .easeIn
            node.run(.sequence([.scale(to: 1.10, duration: 0.05), .group([draw, .scale(to: 0.55, duration: hit.time - 0.05)])]), withKey: "leave")
        case .whirl(let centre, let opens):
            // Lifted, then carried round and down into the whirlpool, faster and smaller all the way.
            let start = node.position, dx = start.x - centre.x, dy = start.y - centre.y, reach = hypot(dx, dy), bearing = atan2(dy, dx)
            let flight = max(0.12, hit.time - opens)
            // The longer the storm carries it, the further round it goes.
            let path = CGMutablePath(), turn = CGFloat.pi * 1.15 * max(1, CGFloat(flight) / 0.55), steps = flight > 0.7 ? 26 : 14
            path.move(to: start)
            for step in 1...steps {
                let share = CGFloat(step) / CGFloat(steps), radius = reach * (1 - share * share), angle = bearing - turn * share
                // The current runs along the wooden frame, never over it.
                path.addLine(to: CGPoint(x: min(boardRect.maxX - cell * 0.4, max(boardRect.minX + cell * 0.4, centre.x + radius * cos(angle))),
                                         y: min(boardRect.maxY - cell * 0.4, max(boardRect.minY + cell * 0.4, centre.y + radius * sin(angle)))))
            }
            let ride = SKAction.follow(path, asOffset: false, orientToPath: false, duration: flight)
            ride.timingMode = .easeIn
            let shrink = SKAction.scale(to: 0.30, duration: flight)
            shrink.timingMode = .easeIn
            node.zPosition = 6
            node.run(.sequence([.wait(forDuration: max(0, opens - 0.10)), .scale(to: 1.14, duration: 0.10), .group([ride, shrink, .rotate(byAngle: -5 * max(1, CGFloat(flight) / 0.55), duration: flight)])]), withKey: "leave")
        case .blast(let origin) where hypot(node.position.x - origin.x, node.position.y - origin.y) < cell * 0.3:
            // Right under the blow: pressed flat.
            node.run(.sequence([.wait(forDuration: max(0, hit.time - 0.02)), .group([.scaleX(to: 1.6, duration: 0.035), .scaleY(to: 0.34, duration: 0.035)])]), withKey: "leave")
        case .sweep, .blast:
            node.run(.sequence([.wait(forDuration: max(0, hit.time - 0.05)), .group([.scale(to: 1.16, duration: 0.05), .rotate(byAngle: 0.25, duration: 0.05)])]), withKey: "leave")
        case .crystal:
            // It beats with the heart, stronger every time, until the heart bursts.
            let beats = min(3, Int(hit.time / 0.20))
            var actions: [SKAction] = [.wait(forDuration: max(0, hit.time - Double(beats) * 0.20 - 0.04))]
            for beat in 0..<beats { actions += [.scale(to: 1.12 + 0.06 * CGFloat(beat), duration: 0.07), .scale(to: 0.95, duration: 0.13)] }
            node.run(.sequence(actions + [.scale(to: 1.25, duration: 0.04)]), withKey: "leave")
        case .zap(let charge):
            let shudder = SKAction.sequence([.moveBy(x: cell * 0.05, y: cell * 0.03, duration: 0.02), .moveBy(x: -cell * 0.10, y: -cell * 0.05, duration: 0.04),
                                             .moveBy(x: cell * 0.05, y: cell * 0.02, duration: 0.02)])
            node.run(.sequence([.wait(forDuration: max(0, hit.time - charge)),
                                .group([.repeat(shudder, count: max(1, Int(charge / 0.08))), .scale(to: 1.22, duration: max(0.05, charge)), .moveBy(x: 0, y: cell * 0.16, duration: max(0.05, charge))])]), withKey: "leave")
        }
    }

    /// The jewel goes the way of the force that took it: along a beam, away from a blast, out with the heart, into the
    /// Color Bomb. Its column is already free; only the picture is still under way, fading.
    private func carry(_ node: SKNode, style: BoardVFX.ClearStyle, striker: CGPoint?, crowd: Int, cell: CGFloat) {
        let here = node.position, lasts = 0.26
        var way = CGVector(dx: 0, dy: 0), turn: CGFloat = 0, grows: CGFloat = 0.5, mode = SKActionTimingMode.easeOut
        switch style {
        case .match, .merge, .whirl: node.removeFromParent(); return
        case .sweep(let along):
            way = CGVector(dx: along.dx * cell * 2.4, dy: along.dy * cell * 2.4)
            turn = (along.dx + along.dy) * -4
        case .blast(let origin), .crystal(let origin):
            let dx = here.x - origin.x, dy = here.y - origin.y, far = max(cell * 0.4, hypot(dx, dy)), push = cell * max(1.2, 3.2 - far / cell * 0.5)
            guard hypot(dx, dy) > cell * 0.3 else { node.run(.sequence([.group([.fadeOut(withDuration: 0.10), .scaleX(to: 2.0, duration: 0.10)]), .removeFromParent()])); return }
            way = CGVector(dx: dx / far * push, dy: dy / far * push)
            turn = dx > 0 ? -5 : 5
            if case .crystal = style { grows = 1.45; turn *= 0.3 }
        case .zap:
            guard let striker else { node.removeFromParent(); return }
            way = CGVector(dx: (striker.x - here.x) * 0.72, dy: (striker.y - here.y) * 0.72)
            grows = 0.22
            turn = 4
            mode = .easeIn
        }
        guard !reduceMotionEnabled, crowd <= 40 || Int(here.x + here.y).isMultiple(of: 2) else { node.removeFromParent(); return }
        let goal = CGPoint(x: min(boardRect.maxX - cell * 0.3, max(boardRect.minX + cell * 0.3, here.x + way.dx)), y: min(boardRect.maxY - cell * 0.3, max(boardRect.minY + cell * 0.3, here.y + way.dy)))
        let fly = SKAction.move(to: goal, duration: lasts)
        fly.timingMode = mode
        node.removeAction(forKey: "leave")
        node.zPosition = 6
        node.run(.sequence([.group([fly, .rotate(byAngle: turn, duration: lasts), .scale(to: grows, duration: lasts), .sequence([.wait(forDuration: lasts * 0.4), .fadeOut(withDuration: lasts * 0.6)])]), .removeFromParent()]))
    }

    /// The power-up appears in place as the last jewel reaches it.
    private func birth(_ gem: Gem, near point: GridPoint, cell: CGFloat) {
        guard let node = gemIdentityNodes[gem.id] else { return }
        node.removeAllChildren()
        configureGemNode(node, gem: gem, cell: cell)
        node.userData?["gemPower"] = gem.power.rawValue
        jewels.jolt(gem.id, squash: 11)
        GameAudioManager.shared.play(.powerBorn, pan: pan(of: [point]))
        vfx.ring(at: node.position, tint: BoardVFX.tint(gem.kind), size: cell * 2.4, duration: 0.32)
        vfx.debris.burst(.star, at: node.position, count: 5, speed: 4...9, size: 0.24...0.38, lift: 5)
        vfx.debris.burst(.spark, at: node.position, count: 12, speed: 8...16, size: 0.35...0.65, tint: BoardVFX.gold)
        vfx.onShove?(node.position, 1.8, 5)
    }

    // MARK: The jewels feel what happens

    /// Something that gathers its power draws the jewels round it, for as long as it does.
    private struct Tug { let node: SKNode?, place: CGPoint, radius: CGFloat, pull: CGFloat, swirl: CGFloat; var starts: TimeInterval, ends: TimeInterval }
    private var tugs: [Tug] = []

    /// Every great effect moves the whole crowd, not only the jewels it clears.
    private func feel(_ request: LightFlow.Request) {
        guard !reduceMotionEnabled else { return }
        let cell = vfxBoard.cell
        switch request {
        case .charm(let node, let side, _, let ends): tugs.append(Tug(node: node, place: node.position, radius: side / cell * 1.9, pull: 210, swirl: 110, starts: 0, ends: ends))
        case .heart(let at, _, let starts, let ends, _, _): tugs.append(Tug(node: nil, place: at, radius: 7.5, pull: 250, swirl: 150, starts: starts, ends: ends))
        case .storm(let eye, let reach, let starts, let ends, let grand): if !grand { tugs.append(Tug(node: nil, place: eye, radius: reach / cell * 1.7, pull: 190, swirl: 260, starts: starts, ends: ends)) }
        case .cross(let at, let starts, _): tugs.append(Tug(node: nil, place: at, radius: 6.5, pull: 260, swirl: 0, starts: 0, ends: starts + 0.16))
        case .love(let at, _, let to, let starts, let ends, _): tugs.append(Tug(node: nil, place: at, radius: to / cell * 1.9, pull: -210, swirl: 90, starts: starts, ends: ends))
        case .surge, .comet: break   // the jewels ride the Surge, and a meteor strikes with a shock wave
        }
    }

    private func advanceTugs(_ elapsed: TimeInterval) {
        guard !tugs.isEmpty else { return }
        guard surge == nil else { tugs.removeAll(); return }
        let area = vfxBoard
        seatJewels()
        for index in tugs.indices {
            tugs[index].starts -= elapsed
            tugs[index].ends -= elapsed
            guard tugs[index].starts <= 0 else { continue }
            let tug = tugs[index], place = tug.node?.position ?? tug.place, breath = CGFloat(1 + 0.45 * sin(tug.ends * 17)), grows = CGFloat(min(1, -tug.starts / 0.25))
            jewels.draw(towards: CGPoint(x: (place.x - area.rect.minX) / area.cell - 0.5, y: (place.y - area.rect.minY) / area.cell - 0.5), radius: tug.radius, pull: tug.pull * breath * grows, swirl: tug.swirl * grows, over: elapsed)
        }
        tugs.removeAll { $0.ends <= 0 }
    }

    /// On a board where nothing has moved yet the simulation is empty; forces would pass through it.
    private func seatJewels() {
        guard surge == nil, wave == nil, jewels.columns.allSatisfy(\.isEmpty) else { return }
        var board = [[Gem?]](repeating: [Gem?](repeating: nil, count: GameEngine.size), count: GameEngine.size)
        for (point, node) in gemNodes { if let identity = Self.gemIdentity(from: node) { board[point.row][point.column] = Gem(kind: .ruby, id: identity) } }
        jewels.seat(board, held: Set(lockNodes.keys).union(blockerNodes.keys).union(session?.engine.voids ?? []))
    }

    // MARK: The jewels in a Prismatic Surge

    private func rideSurge(_ reward: RareReward, board: [[Gem?]], blockers: [GridPoint: Int], generation: UInt64, finish: @escaping () -> Void) {
        let area = vfxBoard, held = Set(lockNodes.keys).union(blockers.keys).union(session?.engine.voids ?? []), top = Double(GameEngine.size)
        var riders: [SurgeRide.Rider] = [], gems: [GemIdentity: Gem] = [:], cells: [(point: GridPoint, gem: Gem)] = []
        for row in 0..<GameEngine.size { for column in 0..<GameEngine.size {
            let point = GridPoint(row: row, column: column)
            guard let gem = board[row][column], !held.contains(point), let node = gemIdentityNodes[gem.id] else { continue }
            // It leaves through the opening it will come back by: the top, or the obstacle above it.
            let lid = (0..<row).last { held.contains(GridPoint(row: $0, column: column)) }.map { top - 1 - Double($0) } ?? top
            node.removeAction(forKey: "glide")
            node.removeAction(forKey: "turn-swap")
            riders.append(.init(id: gem.id, home: [Double(column) + 0.5, top - 0.5 - Double(row)], exit: [Double(column) + 0.5, lid + 0.3], beat: reward.points.firstIndex(of: point)))
            gems[gem.id] = gem
            cells.append((point, gem))
        } }
        jewels.reset()
        let score = SurgeRide.Score(chosen: reward.points.count)
        vfx.after(0.16) { _ in GameAudioManager.shared.play(.shuffle) }
        vfx.after(score.breaks) { _ in GameAudioManager.shared.play(.starBurst) }
        let foot = BoardVFX.surgeFoot(on: area)
        let ride = SurgeRide(riders: riders, foot: [Double((foot.x - area.rect.minX) / area.cell), Double((foot.y - area.rect.minY) / area.cell)], tall: Double(BoardVFX.surgeHeight))
        surge = Surge(ride: ride, gems: gems, board: board, held: held, points: reward.points, generation: generation, finish: finish)
        // The cells light up as they open and stay lit until something falls into them.
        let leaves = Dictionary(ride.riders.map { ($0.id, $0.leaves) }, uniquingKeysWith: min)
        signature.tell(cells.map { .init(at: area.center($0.point), tint: BoardVFX.tint($0.gem.kind), hit: leaves[$0.gem.id] ?? 0.3, falls: ride.score.pour(ofColumn: $0.point.column) + 0.14) }, isPowered: true, board: area)
        for (point, gem) in cells {
            let spot = area.center(point), time = leaves[gem.id] ?? 0.3
            vfx.debris.burst(.dust, at: spot, count: 2, speed: 2...6, size: 0.4...0.7, tint: BoardVFX.tint(gem.kind), delay: time)
            signature.rise(gem.kind, from: spot, at: ride.score.breaks, pours: ride.score.pour(ofColumn: point.column), crowd: cells.count, board: area)
        }
        signature.pour(into: Dictionary(grouping: cells, by: \.point.column).map { column, cells in
            (area.center(cells[0].point).x, cells.map { area.center($0.point).y }.min() ?? area.rect.minY, ride.score.pour(ofColumn: column) + 0.02)
        }, board: area)
    }

    private func advanceSurge(_ elapsed: TimeInterval) {
        guard var current = surge else { return }
        guard current.generation == animationGeneration else { leaveSurge(); return }
        let area = vfxBoard
        for identity in current.ride.advance(elapsed) {
            guard let gem = current.gems[identity], let node = gemIdentityNodes[identity] else { continue }
            node.removeAllChildren()
            configureGemNode(node, gem: gem, cell: area.cell)
            node.userData?["gemPower"] = gem.power.rawValue
            GameAudioManager.shared.play(.powerBorn, pan: pan(of: [GridPoint(row: 4, column: 4)]))
            GameHaptics.impact(.medium)
        }
        for rider in current.ride.riders {
            guard let node = gemIdentityNodes[rider.id] else { continue }
            node.position = CGPoint(x: area.rect.minX + CGFloat(rider.place.x) * area.cell, y: area.rect.minY + CGFloat(rider.place.y) * area.cell)
            node.setScale(CGFloat(rider.size))
            node.zRotation = CGFloat(rider.turn)
            node.alpha = CGFloat(rider.light)
            // Behind the crystal, or in front of it; over the dimmed board either way.
            node.zPosition = current.ride.clock < rider.leaves ? 0 : rider.isNear ? 33 + CGFloat(rider.depth) : 19.2 + CGFloat(1 + rider.depth) * 0.1
        }
        surge = current
        if current.ride.isOver { pourAfterSurge(current) }
    }

    /// Everything is over the edge: the columns pour, with the same physics as after any other clear.
    private func pourAfterSurge(_ current: Surge) {
        let area = vfxBoard, score = current.ride.score
        leaveSurge()
        for row in 0..<GameEngine.size { for column in 0..<GameEngine.size {
            guard let gem = current.board[row][column] else { continue }
            let point = GridPoint(row: row, column: column), node = addGem(gem, at: point, cell: area.cell, simulated: true)
            if !current.held.contains(point) { node.alpha = 0 }
        } }
        var before = current.board
        for row in 0..<GameEngine.size { for column in 0..<GameEngine.size where !current.held.contains(GridPoint(row: row, column: column)) { before[row][column] = nil } }
        jewels.begin(before: before, after: current.board, blockers: current.held, clears: [:],
                     holds: Dictionary(uniqueKeysWithValues: (0..<GameEngine.size).map { ($0, score.pour(ofColumn: $0) - score.pours) }))
        wave = Wave(generation: current.generation, deadline: jewels.clock + 5, earliest: jewels.clock + 0.3, finish: { [weak self] in
            guard let self else { return }
            for (index, point) in current.points.enumerated() {
                let spot = area.center(point)
                self.vfx.ring(at: spot, tint: BoardVFX.spectrum[(index * 2) % BoardVFX.spectrum.count], size: area.cell * 2.4, duration: 0.32)
                self.vfx.debris.burst(.star, at: spot, count: 3, speed: 4...9, size: 0.22...0.36, lift: 5)
                if let gem = current.board[point.row][point.column] { self.jewels.jolt(gem.id, squash: 9) }
            }
            current.finish()
        })
    }

    /// Jewels go back to the board's own layer; where they stand is decided by who called.
    private func leaveSurge() {
        guard let current = surge else { return }
        surge = nil
        for rider in current.ride.riders {
            guard let node = gemIdentityNodes[rider.id] else { continue }
            node.zPosition = 0
            node.setScale(1)
            node.zRotation = 0
            node.alpha = 1
        }
    }

    private func playPlanting(_ event: TurnEvent, events: [TurnEvent], index: Int, generation: UInt64) {
        let source = event.affected.first
        isPlayingFinale = event.cascadeIndex == 0
        if isPlayingFinale { vfx.callout("REALM MAGIC!", tint: BoardVFX.gold, board: vfxBoard, size: 0.50, hold: 0.7, clearOf: CGPoint(x: boardRect.midX, y: boardRect.minY)) }
        GameAudioManager.shared.play(isPlayingFinale ? .starAward : .prism)
        GameHaptics.impact(.heavy)
        if let source { gemNode(for: event.board[source.row][source.column])?.run(.fadeOut(withDuration: 0.05)) }
        let landings = isCrowning && !isPlayingFinale ? vfx.crown(event.specialActivations, board: vfxBoard) : vfx.plant(event.specialActivations, from: source.map(vfxBoard.center), board: vfxBoard)
        let cell = vfxBoard.cell
        for activation in event.specialActivations {
            guard let jewel = gemNode(at: activation.point, in: event.board) else { continue }
            vfx.after(landings[activation.point] ?? 0.1) { [weak self] _ in
                guard let self, generation == self.animationGeneration else { return }
                let gem = Gem(kind: jewel.gem.kind, power: activation.power, id: jewel.gem.id)
                jewel.node.removeAllChildren()
                self.configureGemNode(jewel.node, gem: gem, cell: cell)
                jewel.node.userData?["gemPower"] = activation.power.rawValue
                self.jewels.jolt(gem.id, squash: 9)
                GameHaptics.impact(.light)
            }
        }
        advanceResolutionEvents(events, index: index + 1, generation: generation, after: (landings.values.max() ?? 0) + (reduceMotionEnabled ? 0.04 : 0.24))
    }

    private func gemNode(for gem: Gem?) -> SKNode? { gem.flatMap { gemIdentityNodes[$0.id] } }
    private func gemNode(at point: GridPoint, in board: [[Gem?]]) -> (gem: Gem, node: SKNode)? {
        guard let gem = board[point.row][point.column], let node = gemIdentityNodes[gem.id] else { return nil }
        return (gem, node)
    }

    /// Steps the simulation and copies it onto the sprites.
    private func advanceJewels(_ elapsed: TimeInterval) {
        guard jewels.isActive || wave != nil else { return }
        let area = vfxBoard, wasActive = jewels.isActive
        var landings = 0
        for event in jewels.advance(elapsed) {
            switch event {
            case .cleared(let identity):
                guard let jewel = dying.removeValue(forKey: identity) else { continue }
                vfx.pop(jewel.kind, at: jewel.node.position, style: jewel.style, crowd: jewel.crowd, energy: jewel.energy, board: area)
                if case .merge = jewel.style {} else {
                    let place = jewel.node.position, struck = strikers.min { hypot($0.x - place.x, $0.y - place.y) < hypot($1.x - place.x, $1.y - place.y) }
                    signature.vanish(jewel.kind, at: place, scale: jewel.node.xScale, turn: jewel.node.zRotation, from: struck, crowd: jewel.crowd, board: area)
                }
                let place = jewel.node.position, struck = strikers.min { hypot($0.x - place.x, $0.y - place.y) < hypot($1.x - place.x, $1.y - place.y) }
                carry(jewel.node, style: jewel.style, striker: struck, crowd: jewel.crowd, cell: area.cell)
            case .landed(let column, let height, let speed):
                // Dust belongs to the wooden floor, not to jewels settling on jewels.
                landings += 1
                if landings <= 6 { signature.touch(at: CGPoint(x: area.rect.minX + (CGFloat(column) + 0.5) * area.cell, y: area.rect.minY + (height + 0.5) * area.cell), board: area) }
                guard landings <= 3, height < 0.5 else { continue }
                vfx.land(at: CGPoint(x: area.rect.minX + (CGFloat(column) + 0.5) * area.cell, y: area.rect.minY + (height + 0.08) * area.cell), speed: speed, board: area)
            }
        }
        if wasActive {
            for (column, stack) in jewels.columns.enumerated() {
                for body in stack where body.clearsAt == nil {
                    guard let identity = body.identity, let node = gemIdentityNodes[identity], node !== pickedNode, node.action(forKey: "turn-swap") == nil else { continue }
                    let pose = JewelPhysics.pose(of: body)
                    node.position = CGPoint(x: area.rect.minX + (CGFloat(column) + 0.5 + pose.offset.x) * area.cell,
                                            y: area.rect.minY + (pose.height + 0.5 + pose.offset.y) * area.cell)
                    node.xScale = pose.xScale
                    node.yScale = pose.yScale
                    node.zRotation = pose.rotation
                    node.alpha = pose.alpha
                    if body.speed < -3.2, let kind = (node.userData?["gemKind"] as? Int).flatMap(GemKind.init(rawValue:)) { signature.fall(identity, kind: kind, at: node.position, speed: -body.speed, board: area) }
                }
            }
            signature.settleTails()
        }
        guard let current = wave else { return }
        guard current.generation == animationGeneration else { wave = nil; return }
        if (jewels.hasSettled && jewels.clock >= current.earliest) || jewels.clock >= current.deadline || !jewels.isActive {
            wave = nil
            for jewel in dying.values { jewel.node.removeFromParent() }
            dying.removeAll()
            GameAudioManager.shared.play(.land)
            current.finish()
        }
    }

    private func abandonWave() {
        wave = nil
        leaveSurge()
        tugs.removeAll()
        isPlayingFinale = false
        openingActivations = []
        openingStrike = nil
        lastFrameTime = nil
        for jewel in dying.values { jewel.node.removeFromParent() }
        dying.removeAll()
        jewels.reset()
    }

    /// Obstacles crack or break at the moment the clear next to them reaches them.
    private func strike(_ changes: [BlockerChange]) {
        guard !changes.isEmpty else { return }
        let broken = changes.first { $0.remainingHitPoints == 0 }
        let material = broken.flatMap { blockerNodes[$0.point]?.userData?["kind"] as? String } ?? ""
        GameAudioManager.shared.play(broken == nil ? .blockerHit : SoundDesign.event(forBroken: material), pan: pan(of: changes.map(\.point)))
        GameHaptics.impact(.light)
        animateBlockerDamage(changes)
        let cell = vfxBoard.cell
        for change in changes {
            if change.remainingHitPoints == 0 {
                blockerNodes.removeValue(forKey: change.point)?.removeFromParent()
            } else {
                let rect = CGRect(x: boardRect.minX + CGFloat(change.point.column) * cell + 2, y: boardRect.maxY - CGFloat(change.point.row + 1) * cell + 2,
                                  width: cell - 4, height: cell - 4)
                addBlocker(change.remainingHitPoints, at: change.point, rect: rect)
            }
        }
    }

    private func advanceResolutionEvents(_ events: [TurnEvent], index: Int,
                                         generation: UInt64, after duration: TimeInterval) {
        guard generation == animationGeneration else { return }
        run(.sequence([
            .wait(forDuration: duration),
            .run { [weak self] in
                self?.playResolutionEvents(events, index: index, generation: generation)
            }
        ]), withKey: "turn-resolution")
    }

    private func animateBlockerDamage(_ changes: [BlockerChange]) {
        for change in changes {
            guard let node = blockerNodes[change.point] else { continue }
            let destroyed = change.remainingHitPoints == 0
            let kind = (node.userData?["kind"] as? String).flatMap(BlockerKind.init) ?? .ice
            vfx.blockerHit(at: node.position, kind: kind, destroyed: destroyed, board: vfxBoard)
            if destroyed { continue }
            let hit = SKAction.sequence([
                .scale(to: 0.88, duration: reduceMotionEnabled ? 0.02 : 0.055),
                .scale(to: 1.04, duration: reduceMotionEnabled ? 0.02 : 0.06),
                .scale(to: 1.0, duration: reduceMotionEnabled ? 0.02 : 0.055)
            ])
            node.run(hit, withKey: "blocker-hit")
        }
    }

    private func animateSwap(from first: GridPoint, to second: GridPoint, returning: Bool, generation: UInt64, completion: @escaping () -> Void) {
        guard generation == animationGeneration else { return }
        let cell = boardRect.width / CGFloat(GameEngine.size)
        guard let firstNode = childNode(withName: "gem-\(first.row)-\(first.column)"),
              let secondNode = childNode(withName: "gem-\(second.row)-\(second.column)") else {
            completion()
            return
        }
        // A player can move before the last jewel has stopped ringing.
        if jewels.isActive { jewels.reset(); drawBoardSprites(cell: cell) }
        let firstStart = firstNode.position
        let secondStart = secondNode.position
        let firstEnd = returning ? firstStart : centerPoint(for: second, cell: cell)
        let secondEnd = returning ? secondStart : centerPoint(for: first, cell: cell)
        let swapDuration: TimeInterval = reduceMotionEnabled ? 0.08 : 0.16
        let returnDuration: TimeInterval = reduceMotionEnabled ? 0.07 : 0.12
        let firstMove = SKAction.move(to: firstEnd, duration: returning ? returnDuration : swapDuration)
        let secondMove = SKAction.move(to: secondEnd, duration: returning ? returnDuration : swapDuration)
        firstMove.timingMode = .easeInEaseOut
        secondMove.timingMode = .easeInEaseOut

        if returning {
            let firstOut = SKAction.move(to: centerPoint(for: second, cell: cell), duration: returnDuration * 0.8)
            let secondOut = SKAction.move(to: centerPoint(for: first, cell: cell), duration: returnDuration * 0.8)
            firstOut.timingMode = .easeOut
            secondOut.timingMode = .easeOut
            firstNode.run(.sequence([firstOut, firstMove]), withKey: "turn-swap")
            secondNode.run(.sequence([secondOut, secondMove, .run {
                guard generation == self.animationGeneration else { return }
                completion()
            }]), withKey: "turn-swap")
        } else if reduceMotionEnabled {
            firstNode.run(firstMove, withKey: "turn-swap")
            secondNode.run(.sequence([
                secondMove,
                .run {
                    guard generation == self.animationGeneration else { return }
                    completion()
                }
            ]), withKey: "turn-swap")
        } else {
            firstNode.run(.group([firstMove, .rotate(byAngle: .pi * 0.08, duration: 0.16)]), withKey: "turn-swap")
            secondNode.run(.sequence([
                .group([secondMove, .rotate(byAngle: -.pi * 0.08, duration: 0.16)]),
                .run {
                    guard generation == self.animationGeneration else { return }
                    completion()
                }
            ]), withKey: "turn-swap")
        }
    }

    /// Puts every sprite exactly on its cell.
    private func drawBoardSprites(cell: CGFloat) {
        for (point, node) in gemNodes {
            node.position = centerPoint(for: point, cell: cell)
            node.setScale(1)
            node.zRotation = 0
            node.alpha = 1
        }
    }

    private func gridPoint(from location: CGPoint) -> GridPoint? {
        guard boardRect.contains(location) else { return nil }
        let cell = boardRect.width / CGFloat(GameEngine.size)
        let col = Int((location.x - boardRect.minX) / cell)
        let row = GameEngine.size - 1 - Int((location.y - boardRect.minY) / cell)
        guard (0..<8).contains(row), (0..<8).contains(col) else { return nil }
        return GridPoint(row: row, column: col)
    }
}

extension GridPoint {
    static func neighbours(of point: GridPoint) -> [GridPoint] {
        [(-1, 0), (1, 0), (0, -1), (0, 1)]
            .map { GridPoint(row: point.row + $0.0, column: point.column + $0.1) }
            .filter { (0..<GameEngine.size).contains($0.row) && (0..<GameEngine.size).contains($0.column) }
    }
}

extension LockKind {
    var artName: String {
        switch self {
        case .chain: return "LockChain"
        case .ice: return "LockIce"
        case .honey: return "LockHoney"
        case .vine: return "LockVine"
        }
    }
}

extension BlockerKind {
    var artName: String {
        switch self {
        case .ice: return "IceBlocker"
        case .chain: return "ChainBlocker"
        case .moss: return "MossBlocker"
        case .honey: return "HoneyBlocker"
        case .thorn: return "ThornBlocker"
        case .blossom: return "StoneBlossom"
        case .crate: return "CrystalCrate"
        }
    }
}
