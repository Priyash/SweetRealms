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
                guard childNode(withName: "gem-\(row)-\(column)") != nil else { return false }
            }
        }
        return true
    }
    private var firstTouch: GridPoint?
    private var selectionNode: SKShapeNode?
    private var isAnimatingTurn = false
    private var reduceMotionEnabled: Bool { UIAccessibility.isReduceMotionEnabled }
    private var animationGeneration: UInt64 = 0
    private var pendingBoardMotionDuration: TimeInterval = 0
    private var boardRect = CGRect.zero
    private var renderedGeometrySize = CGSize.zero
    private var boardBackgroundNode: SKSpriteNode?
    private var gemNodes: [GridPoint: SKNode] = [:]
    /// Cells whose jewel a power-up has already burst during the current wave.
    private var burstPoints = Set<GridPoint>()
    private var gemIdentityNodes: [GemIdentity: SKNode] = [:]
    private var blockerNodes: [GridPoint: SKNode] = [:]
    private var hintNodes: [SKShapeNode] = []
    private let vfx = BoardVFX()
    private var idleSparkleClock: TimeInterval = 0
    private var vfxBoard: BoardVFX.Board { BoardVFX.Board(rect: boardRect, cell: boardRect.width / CGFloat(GameEngine.size)) }
    private let palette: [GemKind: UIColor] = [
        .ruby: UIColor(red: 1, green: 0.22, blue: 0.38, alpha: 1),
        .sapphire: UIColor(red: 0.20, green: 0.56, blue: 1, alpha: 1),
        .emerald: UIColor(red: 0.15, green: 0.86, blue: 0.57, alpha: 1),
        .citrine: UIColor(red: 1, green: 0.72, blue: 0.18, alpha: 1),
        .amethyst: UIColor(red: 0.68, green: 0.39, blue: 1, alpha: 1),
        .pearl: UIColor(red: 0.52, green: 0.91, blue: 0.96, alpha: 1)
    ]

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        scaleMode = .resizeFill
        physicsWorld.gravity = CGVector(dx: 0, dy: -7.5)
        vfx.attach(to: self)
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
            boardBackgroundNode = nil
            hintNodes.removeAll()
            renderedGeometrySize = .zero
            return
        }
        pendingBoardMotionDuration = 0
        // The painted frame extends 3.5% beyond the playable grid on every side.
        let side = max(0, min(size.width, size.height) / 1.12)
        let cell = side / CGFloat(GameEngine.size)
        boardRect = CGRect(x: (size.width - side) / 2, y: (size.height - side) / 2, width: side, height: side)
        let renderBoard = boardSnapshot ?? session.engine.board
        let renderBlockers = blockerSnapshot ?? session.engine.blockers
        let motionStarts = animateGems ? captureGemMotionStarts(for: renderBoard, blockers: renderBlockers, cell: cell) : [:]

        // Keep static geometry and keyed gem/blocker nodes alive across checkpoints.
        // Only short-lived feedback and hint nodes are replaced.
        hintNodes.forEach { $0.removeFromParent() }
        hintNodes.removeAll(keepingCapacity: true)

        let geometryChanged = renderedGeometrySize != size || boardBackgroundNode == nil
        if geometryChanged {
            boardBackgroundNode?.removeFromParent()

            let surface = SKSpriteNode(texture: RealmArt.texture("BoardSurface"))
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
                    addGem(gem, at: point, cell: cell, startPosition: motionStarts[gem.id])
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
        vfx.attach(to: self)
        // Mid-turn snapshots must not reveal a reward before its own event plays.
        if boardSnapshot == nil { vfx.setOverdriveAura(tier: session.engine.overdriveTier, board: vfxBoard) }
    }

    private static func gemIdentity(from node: SKNode) -> GemIdentity? {
        guard let namespace = (node.userData?["gemIDNamespace"] as? NSNumber)?.uint64Value,
              let sequence = (node.userData?["gemIDSequence"] as? NSNumber)?.uint64Value else { return nil }
        return GemIdentity(namespace: namespace, sequence: sequence)
    }

    /// Resolve animation origins by immutable gem identity, never by matching
    /// equal colours/powers. This preserves the correct sprite through duplicate
    /// gems, swaps, segmented gravity and cascaded refill checkpoints.
    private func captureGemMotionStarts(for board: [[Gem?]], blockers: [GridPoint: Int], cell: CGFloat) -> [GemIdentity: CGPoint] {
        guard !gemIdentityNodes.isEmpty else { return [:] }
        let previousPositions = gemIdentityNodes.mapValues { $0.position }
        var starts: [GemIdentity: CGPoint] = [:]
        for column in 0..<GameEngine.size {
            var segmentStart = 0
            for row in 0...GameEngine.size {
                let boundary = row == GameEngine.size ||
                    blockers[GridPoint(row: row, column: column)] != nil
                guard boundary else { continue }
                for destinationRow in segmentStart..<row {
                    guard let gem = board[destinationRow][column] else { continue }
                    if let previous = previousPositions[gem.id] {
                        starts[gem.id] = previous
                    } else {
                        let top = centerPoint(for: GridPoint(row: segmentStart, column: column), cell: cell)
                        starts[gem.id] = CGPoint(x: top.x, y: top.y + cell * 0.95)
                    }
                }
                segmentStart = row + 1
            }
        }
        return starts
    }

    private func addGem(_ gem: Gem, at point: GridPoint, cell: CGFloat, startPosition: CGPoint? = nil) {
        let center = centerPoint(for: point, cell: cell)
        let isNew = gemIdentityNodes[gem.id] == nil
        let node: SKNode
        if let occupant = gemNodes[point],
           Self.gemIdentity(from: occupant) != gem.id {
            // The occupant may be a survivor that will be re-keyed at a later
            // destination in this same board diff. Detach only the coordinate
            // mapping; the identity index remains authoritative.
            gemNodes.removeValue(forKey: point)
        }

        if let existing = gemIdentityNodes[gem.id] {
            node = existing
            if let oldPoint = gemNodes.first(where: { $0.value === existing })?.key,
               oldPoint != point {
                gemNodes.removeValue(forKey: oldPoint)
            }
            let oldKind = node.userData?["gemKind"] as? Int
            let oldPower = node.userData?["gemPower"] as? String
            if oldKind != gem.kind.rawValue || oldPower != gem.power.rawValue {
                node.removeAllChildren()
                configureGemNode(node, gem: gem, cell: cell)
            }
        } else {
            node = SKNode()
            node.userData = NSMutableDictionary()
            configureGemNode(node, gem: gem, cell: cell)
            addChild(node)
            gemIdentityNodes[gem.id] = node
        }

        node.name = "gem-\(point.row)-\(point.column)"
        node.removeAction(forKey: "turn-clear")
        // A burst jewel stays gone until its own clear event removes it.
        node.alpha = burstPoints.contains(point) ? 0 : 1
        node.setScale(1)
        node.zRotation = 0
        node.userData?["gemIDNamespace"] = NSNumber(value: gem.id.namespace)
        node.userData?["gemIDSequence"] = NSNumber(value: gem.id.sequence)
        node.userData?["gemKind"] = gem.kind.rawValue
        node.userData?["gemPower"] = gem.power.rawValue
        node.userData?["gridRow"] = point.row
        node.userData?["gridColumn"] = point.column
        node.removeAction(forKey: "fall")
        gemNodes[point] = node

        if let startPosition, startPosition != center, !reduceMotionEnabled {
            node.position = startPosition
            let distance = abs(startPosition.y - center.y)
            // Constant gravity: time grows with the square root of the drop, so a
            // long fall is visibly faster at the bottom than a short one.
            let cells = Double(distance / max(1, cell))
            let duration = min(0.56, max(0.15, 0.165 * cells.squareRoot() + 0.02))
            let stagger = 0.014 * Double(point.column) + 0.018 * Double(GameEngine.size - 1 - point.row)
            pendingBoardMotionDuration = max(pendingBoardMotionDuration, duration + stagger)
            let fall = SKAction.move(to: center, duration: duration)
            fall.timingFunction = { $0 * $0 }
            // Heavier drops squash more, rebound higher and settle like a spring.
            let weight = min(1, distance / (cell * 4))
            let hop = cell * 0.13 * weight
            let up = SKAction.moveBy(x: 0, y: hop, duration: 0.07 + 0.03 * Double(weight))
            up.timingMode = .easeOut
            let down = SKAction.moveBy(x: 0, y: -hop, duration: 0.07 + 0.02 * Double(weight))
            down.timingMode = .easeIn
            node.run(.sequence([
                .wait(forDuration: stagger), fall,
                .run { [weak self] in
                    guard let self, weight > 0.35 else { return }
                    self.vfx.land(at: CGPoint(x: center.x, y: center.y - cell * 0.42), weight: weight, board: self.vfxBoard)
                },
                .group([.scaleX(to: 1 + 0.18 * weight, duration: 0.05), .scaleY(to: 1 - 0.22 * weight, duration: 0.05)]),
                .group([up, .scaleX(to: 1 - 0.08 * weight, duration: 0.08), .scaleY(to: 1 + 0.11 * weight, duration: 0.08)]),
                .group([down, .scaleX(to: 1 + 0.05 * weight, duration: 0.07), .scaleY(to: 1 - 0.06 * weight, duration: 0.07)]),
                .group([.scale(to: 1, duration: 0.09), .move(to: center, duration: 0.09)])
            ]), withKey: "fall")
        } else {
            node.position = center
            if isNew && !reduceMotionEnabled {
                pendingBoardMotionDuration = max(pendingBoardMotionDuration, 0.20)
                node.setScale(0.82)
                node.run(.sequence([.scale(to: 1.06, duration: 0.12), .scale(to: 1.0, duration: 0.08)]), withKey: "entrance")
            }
        }
    }

    private func configureGemNode(_ node: SKNode, gem: Gem, cell: CGFloat) {
        let color = palette[gem.kind] ?? .white
        let texture = RealmArt.texture(gem.kind.artName)
        let sprite = SKSpriteNode(texture: texture)
        sprite.size = fitted(texture, side: cell * 0.86)
        sprite.zPosition = 1
        sprite.name = "gem.face"
        node.addChild(sprite)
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
            addBadge(gem.power == .row ? "RocketHorizontal" : "RocketVertical", to: node, side: cell * 0.66, at: .zero, sway: 0)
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

    /// Now and then a resting jewel catches the light, so the board never looks frozen.
    override func update(_ currentTime: TimeInterval) {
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

    private func showMatchCallout(gemCount: Int, cascade: Int) {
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
        vfx.callout(words.0, tint: words.1, board: vfxBoard, size: words.2)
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
        burstPoints.removeAll()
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
        for child in node.children where child !== vfx.layer { cancelActionsRecursively(in: child) }
    }

    private func removeTransientEffects() { vfx.clear() }

    @discardableResult
    private func beginTurnAnimation() -> UInt64 {
        animationGeneration &+= 1
        isAnimatingTurn = true
        onTurnAnimationStarted?()
        return animationGeneration
    }

    private func finishTurnAnimation(generation: UInt64) {
        guard generation == animationGeneration else { return }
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

    /// Executes a VoiceOver-targeted booster only when the scene can accept a turn.
    @discardableResult
    func performAccessibleBooster(_ booster: Booster, at point: GridPoint, session: GameSession) -> Bool {
        guard !isAnimatingTurn else { return false }
        let generation = beginTurnAnimation()
        let result = session.use(booster, at: point)
        guard result.isValid else { finishTurnAnimation(generation: generation); return false }
        GameHaptics.impact(.heavy)
        GameAudioManager.shared.play(.hammer)
        playResolutionEvents(result.events, generation: generation)
        return true
    }

    private func showSelectionFeedback(at point: GridPoint) {
        removeSelectionFeedback()
        let cell = boardRect.width / CGFloat(GameEngine.size)
        let ring = SKShapeNode(circleOfRadius: cell * 0.43)
        ring.position = centerPoint(for: point, cell: cell)
        ring.strokeColor = UIColor.systemCyan
        ring.fillColor = .clear
        ring.lineWidth = max(3, cell * 0.055)
        ring.glowWidth = reduceMotionEnabled ? 2 : 7
        ring.zPosition = 12
        ring.name = "selection-feedback"
        addChild(ring)
        selectionNode = ring
        if !reduceMotionEnabled {
            ring.run(.repeatForever(.sequence([
                .scale(to: 1.08, duration: 0.28),
                .scale(to: 1.0, duration: 0.28)
            ])), withKey: "selection-pulse")
        }
    }

    private func removeSelectionFeedback() {
        selectionNode?.removeAllActions()
        selectionNode?.removeFromParent()
        selectionNode = nil
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isAnimatingTurn, let touch = touches.first,
              let point = gridPoint(from: touch.location(in: self)) else { return }
        if let session, session.selectedBooster == .hammer {
            if !performAccessibleBooster(.hammer, at: point, session: session) { GameAudioManager.shared.play(.invalidMove) }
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
        GameAudioManager.shared.play(result.isValid ? .swap : .invalidMove)
        GameHaptics.impact(result.isValid ? (result.cascades > 1 ? .medium : .light) : .rigid)
        animateSwap(from: first, to: second, returning: !result.isValid, generation: generation) { [weak self] in
            guard let self, generation == self.animationGeneration else { return }
            if result.isValid { self.playResolutionEvents(result.events, generation: generation) }
            else { self.finishTurnAnimation(generation: generation) }
        }
    }

    /// Prism and Shuffle act on the whole board and need no target.
    func performBoardBooster(_ booster: Booster, session: GameSession) {
        guard !isAnimatingTurn, booster != .hammer else { return }
        let generation = beginTurnAnimation()
        let result = session.use(booster)
        guard result.isValid else { finishTurnAnimation(generation: generation); return }
        GameHaptics.impact(.heavy)
        if booster == .shuffle {
            vfx.callout("SHUFFLE!", tint: BoardVFX.sky, board: vfxBoard, size: 0.44)
            drawBoard()
            run(.sequence([.wait(forDuration: reduceMotionEnabled ? 0.06 : 0.42), .run { [weak self] in
                self?.finishTurnAnimation(generation: generation)
            }]), withKey: "turn-resolution")
        } else {
            let cleared = result.events.first { $0.phase == .matchCleared }?.affected ?? []
            let source = GridPoint(row: 3, column: 3)
            let plan = vfx.activate([SpecialActivation(point: source, power: .prism)], targets: cleared, board: vfxBoard)
            burstGems(plan.pops, board: result.events.first?.board)
            advanceResolutionEvents(result.events, index: 0, generation: generation, after: plan.hold)
        }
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
            let launchArguments = ProcessInfo.processInfo.arguments
            let holdsTurnForUITest = launchArguments.contains("--uitesting-trigger-turn") ||
                launchArguments.contains("--uitesting-win-after-turn")
            // Keep the first committed event observable so UI tests can verify
            // interruption recovery and that terminal overlays wait for settlement.
            advanceResolutionEvents(events, index: index + 1, generation: generation,
                                    after: holdsTurnForUITest ? 3.0 : 0.01)
        case .cascadeStarted:
            if event.cascadeIndex > 1 {
                GameAudioManager.shared.play(.cascade)
                GameHaptics.impact(event.cascadeIndex >= 3 ? .heavy : .medium)
            }
            advanceResolutionEvents(events, index: index + 1, generation: generation, after: 0.01)
        case .specialActivated:
            // Reconcile coordinate indexes after the swap before pulsing the
            // identity that actually activated (not the node's old grid slot).
            drawBoard(boardSnapshot: event.board, blockerSnapshot: event.blockers)
            let powers = Set(event.specialActivations.map(\.power))
            if powers.contains(.heartlight) { GameAudioManager.shared.play(.wrappedJewel) }
            else if powers.contains(.prism) { GameAudioManager.shared.play(.prism) }
            else { GameAudioManager.shared.play(powers.contains(.bomb) ? .hammer : .cascade) }
            GameHaptics.impact(event.specialActivations.count > 1 || powers.contains(.heartlight) ? .heavy : .medium)
            // The engine lists exactly which cells this wave will clear.
            let targets = events[index...].first { $0.phase == .matchCleared }?.affected ?? []
            let plan = vfx.activate(event.specialActivations, targets: targets, board: vfxBoard)
            for activation in event.specialActivations { gemNodes[activation.point]?.alpha = 0 }
            burstGems(plan.pops, board: event.board)
            advanceResolutionEvents(events, index: index + 1, generation: generation, after: plan.hold)
        case .rareReward:
            guard let reward = event.rareReward else {
                advanceResolutionEvents(events, index: index + 1, generation: generation, after: 0)
                return
            }
            switch reward.kind {
            case .heartlightJewel: GameAudioManager.shared.play(.wrappedJewel)
            case .prismaticSurge: GameAudioManager.shared.play(.surge)
            case .heartlightOverdrive: GameAudioManager.shared.play(.overdrive)
            }
            GameHaptics.impact(.heavy)
            let hold = vfx.present(reward, board: vfxBoard, multiplier: RareMatchRules.overdriveMultiplier(tier: reward.tier))
            if reward.kind == .prismaticSurge {
                // Reveal the planted power-ups as their comets land.
                run(.sequence([.wait(forDuration: hold * 0.72), .run { [weak self] in
                    guard let self, generation == self.animationGeneration else { return }
                    self.drawBoard(boardSnapshot: event.board, blockerSnapshot: event.blockers, animateGems: false)
                }]), withKey: "surge-reveal")
            }
            if reward.kind == .heartlightOverdrive { vfx.setOverdriveAura(tier: reward.tier, board: vfxBoard) }
            onRareReward?(reward)
            advanceResolutionEvents(events, index: index + 1, generation: generation, after: hold)
        case .blockersDamaged:
            GameAudioManager.shared.play(
                event.blockerChanges.contains(where: { $0.remainingHitPoints == 0 }) ? .blockerBreak : .blockerHit
            )
            GameHaptics.impact(.light)
            animateBlockerDamage(event.blockerChanges)
            drawBoard(boardSnapshot: event.board, blockerSnapshot: event.blockers, animateGems: false)
            advanceResolutionEvents(events, index: index + 1, generation: generation,
                                    after: reduceMotionEnabled ? 0.04 : 0.18)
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
        case .matchCleared:
            GameAudioManager.shared.playMatch(gemCount: event.affected.count, cascade: event.cascadeIndex)
            let cleared = event.affected.sorted { ($0.row, $0.column) < ($1.row, $1.column) }.compactMap { point in
                event.board[point.row][point.column].map { (point: point, color: palette[$0.kind] ?? .white) }
            }
            // Jewels a power-up already burst have had their moment.
            vfx.match(cleared.filter { !burstPoints.contains($0.point) }, cascade: event.cascadeIndex, board: vfxBoard)
            burstPoints.removeAll()
            showMatchCallout(gemCount: cleared.count, cascade: event.cascadeIndex)
            let clearDuration: TimeInterval = reduceMotionEnabled ? 0.06 : 0.20
            for point in event.affected {
                childNode(withName: "gem-\(point.row)-\(point.column)")?.run(.group([
                    reduceMotionEnabled ? .scale(to: 0.92, duration: clearDuration)
                        : .sequence([.scale(to: 1.18, duration: clearDuration * 0.35), .scale(to: 0.3, duration: clearDuration * 0.65)]),
                    .fadeOut(withDuration: clearDuration)
                ]), withKey: "turn-clear")
            }
            advanceResolutionEvents(events, index: index + 1, generation: generation,
                                    after: reduceMotionEnabled ? 0.08 : 0.24)
        case .gemsFell:
            drawBoard(boardSnapshot: event.board, blockerSnapshot: event.blockers)
            let settleDuration = reduceMotionEnabled
                ? 0.06
                : max(0.18, pendingBoardMotionDuration + 0.04)
            advanceResolutionEvents(events, index: index + 1, generation: generation, after: settleDuration)
        case .gemsSpawned:
            drawBoard(boardSnapshot: event.board, blockerSnapshot: event.blockers)
            let spawnDuration = reduceMotionEnabled
                ? 0.06
                : max(0.18, pendingBoardMotionDuration + 0.04)
            advanceResolutionEvents(events, index: index + 1, generation: generation, after: spawnDuration)
        case .boardRefilled:
            // Compatibility marker: the preceding fall and spawn events own the visuals.
            advanceResolutionEvents(events, index: index + 1, generation: generation, after: 0)
        case .boardRecovered:
            drawBoard(boardSnapshot: event.board, blockerSnapshot: event.blockers)
            let recoveryDuration = reduceMotionEnabled ? 0.06 : max(0.18, pendingBoardMotionDuration + 0.04)
            advanceResolutionEvents(events, index: index + 1, generation: generation, after: recoveryDuration)
        case .turnCompleted:
            if session?.status == .won {
                GameAudioManager.shared.play(.victory)
                if session?.victoryMilestoneTitle != nil {
                    GameAudioManager.shared.play(.restoration)
                    if [10, 20, 30].contains(session?.level ?? 0) {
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

    /// Jewels burst one by one as a power-up's light reaches them.
    private func burstGems(_ pops: [GridPoint: TimeInterval], board: [[Gem?]]?) {
        guard !reduceMotionEnabled else { return }
        let area = vfxBoard
        for (point, delay) in pops {
            guard let node = gemNodes[point], node.alpha > 0 else { burstPoints.insert(point); continue }
            burstPoints.insert(point)
            let tint = (board?[point.row][point.column]).flatMap { palette[$0.kind] } ?? .white
            node.run(.sequence([
                .wait(forDuration: max(0, delay - 0.05)), .scale(to: 1.24, duration: 0.05),
                .run { [weak self] in self?.vfx.pop(at: area.center(point), tint: tint, board: area) },
                .group([.scale(to: 0.1, duration: 0.12), .fadeOut(withDuration: 0.12), .rotate(byAngle: 0.8, duration: 0.12)])
            ]), withKey: "turn-clear")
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

    private func gridPoint(from location: CGPoint) -> GridPoint? {
        guard boardRect.contains(location) else { return nil }
        let cell = boardRect.width / CGFloat(GameEngine.size)
        let col = Int((location.x - boardRect.minX) / cell)
        let row = GameEngine.size - 1 - Int((location.y - boardRect.minY) / cell)
        guard (0..<8).contains(row), (0..<8).contains(col) else { return nil }
        return GridPoint(row: row, column: col)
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
        }
    }
}
