import SpriteKit
import UIKit
import GameCore

private enum GemTextureFactory {
    static let textures: [GemKind: SKTexture] = {
        Dictionary(uniqueKeysWithValues: GemKind.allCases.map { kind in
            let assetName: String
            switch kind {
            case .ruby: assetName = "Ruby"
            case .sapphire: assetName = "Sapphire"
            case .emerald: assetName = "Emerald"
            case .citrine: assetName = "Citrine"
            case .amethyst: assetName = "Amethyst"
            case .pearl: assetName = "Pearl"
            }
            // Production art takes precedence; the vector renderer remains a safe
            // fallback while optional platform-specific exports are being delivered.
            let image = UIImage(named: assetName) ?? renderGem(kind)
            let texture = SKTexture(image: image)
            texture.filteringMode = .linear
            texture.usesMipmaps = true
            return (kind, texture)
        })
    }()

    static let boardTexture: SKTexture = {
        let size = CGSize(width: 768, height: 768)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let image = renderer.image { context in
            let cg = context.cgContext
            let colors = [
                UIColor(red: 0.08, green: 0.06, blue: 0.20, alpha: 1).cgColor,
                UIColor(red: 0.15, green: 0.09, blue: 0.31, alpha: 1).cgColor,
                UIColor(red: 0.06, green: 0.12, blue: 0.26, alpha: 1).cgColor
            ] as CFArray
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.52, 1])!
            cg.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 768, y: 768), options: [])
            for index in 0..<150 {
                let x = CGFloat((index * 137) % 768)
                let y = CGFloat((index * 251) % 768)
                let radius = CGFloat(index.isMultiple(of: 9) ? 3 : 1.3)
                cg.setFillColor(UIColor.white.withAlphaComponent(index.isMultiple(of: 9) ? 0.45 : 0.18).cgColor)
                cg.fillEllipse(in: CGRect(x: x, y: y, width: radius, height: radius))
            }
            for (x, y, radius, color) in [
                (180.0, 190.0, 180.0, UIColor.systemPurple.withAlphaComponent(0.13)),
                (620.0, 610.0, 170.0, UIColor.systemTeal.withAlphaComponent(0.10))
            ] {
                cg.setFillColor(color.cgColor)
                cg.fillEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
            }
        }
        let texture = SKTexture(image: image)
        texture.filteringMode = .linear
        texture.usesMipmaps = true
        return texture
    }()

    private static func renderGem(_ kind: GemKind) -> UIImage {
        let side: CGFloat = 512
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        return renderer.image { context in
            let cg = context.cgContext
            let base: UIColor
            let light: UIColor
            let deep: UIColor
            switch kind {
            case .ruby:
                base = UIColor(red: 0.94, green: 0.12, blue: 0.30, alpha: 1)
                light = UIColor(red: 1, green: 0.60, blue: 0.68, alpha: 1)
                deep = UIColor(red: 0.38, green: 0.015, blue: 0.12, alpha: 1)
            case .sapphire:
                base = UIColor(red: 0.10, green: 0.42, blue: 0.96, alpha: 1)
                light = UIColor(red: 0.62, green: 0.88, blue: 1, alpha: 1)
                deep = UIColor(red: 0.025, green: 0.12, blue: 0.48, alpha: 1)
            case .emerald:
                base = UIColor(red: 0.04, green: 0.70, blue: 0.39, alpha: 1)
                light = UIColor(red: 0.60, green: 1, blue: 0.76, alpha: 1)
                deep = UIColor(red: 0.015, green: 0.25, blue: 0.15, alpha: 1)
            case .citrine:
                base = UIColor(red: 1, green: 0.63, blue: 0.08, alpha: 1)
                light = UIColor(red: 1, green: 0.95, blue: 0.57, alpha: 1)
                deep = UIColor(red: 0.48, green: 0.20, blue: 0.015, alpha: 1)
            case .amethyst:
                base = UIColor(red: 0.55, green: 0.23, blue: 0.90, alpha: 1)
                light = UIColor(red: 0.88, green: 0.68, blue: 1, alpha: 1)
                deep = UIColor(red: 0.20, green: 0.045, blue: 0.46, alpha: 1)
            case .pearl:
                base = UIColor(red: 0.20, green: 0.75, blue: 0.90, alpha: 1)
                light = UIColor(red: 0.92, green: 1, blue: 1, alpha: 1)
                deep = UIColor(red: 0.035, green: 0.28, blue: 0.50, alpha: 1)
            }

            let path = gemShape(kind)
            cg.saveGState()
            cg.setShadow(offset: CGSize(width: 0, height: -12), blur: 30, color: base.withAlphaComponent(0.48).cgColor)
            cg.addPath(path.cgPath)
            cg.setFillColor(base.cgColor)
            cg.fillPath()
            cg.restoreGState()

            cg.saveGState()
            cg.addPath(path.cgPath)
            cg.clip()
            let colors = [light.cgColor, base.cgColor, deep.cgColor] as CFArray
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.48, 1])!
            cg.drawLinearGradient(gradient, start: CGPoint(x: 100, y: 50), end: CGPoint(x: 420, y: 470), options: [])

            let facets: [[CGPoint]] = [
                [CGPoint(x: 256, y: 70), CGPoint(x: 90, y: 185), CGPoint(x: 256, y: 250)],
                [CGPoint(x: 256, y: 70), CGPoint(x: 422, y: 185), CGPoint(x: 256, y: 250)],
                [CGPoint(x: 90, y: 185), CGPoint(x: 256, y: 250), CGPoint(x: 160, y: 420)],
                [CGPoint(x: 422, y: 185), CGPoint(x: 256, y: 250), CGPoint(x: 352, y: 420)],
                [CGPoint(x: 160, y: 420), CGPoint(x: 256, y: 250), CGPoint(x: 352, y: 420)]
            ]
            for (index, triangle) in facets.enumerated() {
                let facet = UIBezierPath()
                facet.move(to: triangle[0]); facet.addLine(to: triangle[1]); facet.addLine(to: triangle[2]); facet.close()
                cg.setFillColor((index.isMultiple(of: 2) ? light : deep).withAlphaComponent(index.isMultiple(of: 2) ? 0.20 : 0.15).cgColor)
                cg.addPath(facet.cgPath); cg.fillPath()
                cg.setStrokeColor(UIColor.white.withAlphaComponent(0.22).cgColor)
                cg.setLineWidth(3)
                cg.addPath(facet.cgPath); cg.strokePath()
            }

            let highlight = UIBezierPath(ovalIn: CGRect(x: 145, y: 105, width: 170, height: 54))
            cg.setFillColor(UIColor.white.withAlphaComponent(0.50).cgColor)
            cg.addPath(highlight.cgPath); cg.fillPath()
            let glint = UIBezierPath()
            glint.move(to: CGPoint(x: 255, y: 48))
            glint.addLine(to: CGPoint(x: 267, y: 82))
            glint.addLine(to: CGPoint(x: 302, y: 94))
            glint.addLine(to: CGPoint(x: 267, y: 106))
            glint.addLine(to: CGPoint(x: 255, y: 140))
            glint.addLine(to: CGPoint(x: 243, y: 106))
            glint.addLine(to: CGPoint(x: 208, y: 94))
            glint.addLine(to: CGPoint(x: 243, y: 82))
            glint.close()
            cg.setFillColor(UIColor.white.withAlphaComponent(0.85).cgColor)
            cg.addPath(glint.cgPath); cg.fillPath()
            cg.restoreGState()

            cg.addPath(path.cgPath)
            cg.setStrokeColor(light.withAlphaComponent(0.9).cgColor)
            cg.setLineWidth(9)
            cg.strokePath()
        }
    }

    private static func gemShape(_ kind: GemKind) -> UIBezierPath {
        let path = UIBezierPath()
        switch kind {
        case .ruby:
            path.move(to: CGPoint(x: 256, y: 430))
            path.addCurve(to: CGPoint(x: 75, y: 205), controlPoint1: CGPoint(x: 45, y: 340), controlPoint2: CGPoint(x: 35, y: 220))
            path.addCurve(to: CGPoint(x: 256, y: 130), controlPoint1: CGPoint(x: 90, y: 70), controlPoint2: CGPoint(x: 205, y: 80))
            path.addCurve(to: CGPoint(x: 437, y: 205), controlPoint1: CGPoint(x: 307, y: 80), controlPoint2: CGPoint(x: 422, y: 70))
            path.addCurve(to: CGPoint(x: 256, y: 430), controlPoint1: CGPoint(x: 477, y: 340), controlPoint2: CGPoint(x: 467, y: 220))
        case .sapphire:
            path.move(to: CGPoint(x: 256, y: 65))
            path.addLine(to: CGPoint(x: 455, y: 185))
            path.addLine(to: CGPoint(x: 256, y: 448))
            path.addLine(to: CGPoint(x: 57, y: 185))
        case .emerald:
            path.move(to: CGPoint(x: 150, y: 70))
            path.addLine(to: CGPoint(x: 362, y: 70))
            path.addLine(to: CGPoint(x: 455, y: 256))
            path.addLine(to: CGPoint(x: 362, y: 442))
            path.addLine(to: CGPoint(x: 150, y: 442))
            path.addLine(to: CGPoint(x: 57, y: 256))
        case .citrine:
            for index in 0..<10 {
                let angle = CGFloat(index) * .pi / 5 - .pi / 2
                let radius: CGFloat = index.isMultiple(of: 2) ? 220 : 100
                let point = CGPoint(x: 256 + cos(angle) * radius, y: 256 + sin(angle) * radius)
                if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
        case .amethyst:
            path.move(to: CGPoint(x: 256, y: 55))
            path.addCurve(to: CGPoint(x: 430, y: 235), controlPoint1: CGPoint(x: 410, y: 95), controlPoint2: CGPoint(x: 455, y: 170))
            path.addCurve(to: CGPoint(x: 256, y: 455), controlPoint1: CGPoint(x: 400, y: 385), controlPoint2: CGPoint(x: 320, y: 455))
            path.addCurve(to: CGPoint(x: 82, y: 235), controlPoint1: CGPoint(x: 192, y: 455), controlPoint2: CGPoint(x: 112, y: 385))
            path.addCurve(to: CGPoint(x: 256, y: 55), controlPoint1: CGPoint(x: 57, y: 170), controlPoint2: CGPoint(x: 102, y: 95))
        case .pearl:
            path.append(UIBezierPath(ovalIn: CGRect(x: 60, y: 60, width: 392, height: 392)))
        }
        path.close()
        return path
    }
}

final class GameScene: SKScene {
    var session: GameSession?
    var onTurnAnimationStarted: (() -> Void)?
    var onTurnAnimationSettled: (() -> Void)?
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
    private var boardFrameNode: SKShapeNode?
    private var tileNodes: [GridPoint: SKShapeNode] = [:]
    private var gemNodes: [GridPoint: SKNode] = [:]
    private var gemIdentityNodes: [GemIdentity: SKNode] = [:]
    private var blockerNodes: [GridPoint: SKNode] = [:]
    private var hintNodes: [SKShapeNode] = []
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
        physicsWorld.gravity = CGVector(dx: 0, dy: -2.8)
        drawBoard()
    }

    override func didChangeSize(_ oldSize: CGSize) {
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
            tileNodes.removeAll()
            gemNodes.removeAll()
            gemIdentityNodes.removeAll()
            blockerNodes.removeAll()
            boardBackgroundNode = nil
            boardFrameNode = nil
            hintNodes.removeAll()
            renderedGeometrySize = .zero
            return
        }
        pendingBoardMotionDuration = 0
        let side = max(0, min(size.width - 12, size.height - 12))
        let cell = side / CGFloat(GameEngine.size)
        boardRect = CGRect(x: (size.width - side) / 2, y: (size.height - side) / 2, width: side, height: side)
        let renderBoard = boardSnapshot ?? session.engine.board
        let renderBlockers = blockerSnapshot ?? session.engine.blockers
        let motionStarts = animateGems ? captureGemMotionStarts(for: renderBoard, blockers: renderBlockers, cell: cell) : [:]

        // Keep static geometry and keyed gem/blocker nodes alive across checkpoints.
        // Only short-lived feedback and hint nodes are replaced.
        hintNodes.forEach { $0.removeFromParent() }
        hintNodes.removeAll(keepingCapacity: true)

        let geometryChanged = renderedGeometrySize != size || boardBackgroundNode == nil || boardFrameNode == nil
        if geometryChanged {
            boardBackgroundNode?.removeFromParent()
            boardFrameNode?.removeFromParent()
            tileNodes.values.forEach { $0.removeFromParent() }
            tileNodes.removeAll(keepingCapacity: true)

            let background = SKSpriteNode(texture: GemTextureFactory.boardTexture, size: boardRect.size)
            background.position = CGPoint(x: boardRect.midX, y: boardRect.midY)
            background.zPosition = -3
            addChild(background)
            boardBackgroundNode = background

            let frame = SKShapeNode(rect: boardRect.insetBy(dx: -7, dy: -7), cornerRadius: 26)
            frame.fillColor = UIColor(red: 0.10, green: 0.065, blue: 0.24, alpha: 0.98)
            frame.strokeColor = UIColor(red: 1.0, green: 0.79, blue: 0.42, alpha: 0.82)
            frame.lineWidth = 2.8
            frame.glowWidth = 13
            frame.zPosition = -2
            let innerRim = SKShapeNode(rect: boardRect.insetBy(dx: -2, dy: -2), cornerRadius: 21)
            innerRim.fillColor = .clear
            innerRim.strokeColor = UIColor(red: 0.49, green: 0.83, blue: 1, alpha: 0.30)
            innerRim.lineWidth = 1.1
            innerRim.glowWidth = 3
            frame.addChild(innerRim)
            addChild(frame)
            boardFrameNode = frame

            for row in 0..<GameEngine.size {
                for col in 0..<GameEngine.size {
                    let point = GridPoint(row: row, column: col)
                    let rect = CGRect(x: boardRect.minX + CGFloat(col) * cell + 2,
                                      y: boardRect.maxY - CGFloat(row + 1) * cell + 2,
                                      width: cell - 4, height: cell - 4)
                    let tile = SKShapeNode(rect: rect, cornerRadius: 8)
                    let isLightTile = (row + col).isMultiple(of: 2)
                    tile.fillColor = UIColor(red: isLightTile ? 0.24 : 0.17,
                                              green: isLightTile ? 0.17 : 0.12,
                                              blue: isLightTile ? 0.40 : 0.31,
                                              alpha: isLightTile ? 0.54 : 0.48)
                    tile.strokeColor = UIColor.white.withAlphaComponent(0.11)
                    tile.lineWidth = 1
                    tile.zPosition = -1
                    addChild(tile)
                    tileNodes[point] = tile
                }
            }
            renderedGeometrySize = size
        }

        if let lastTurn {
            if !reduceMotionEnabled {
                boardFrameNode?.run(.sequence([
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
        if let lastTurn { addClearBurst(for: lastTurn.cleared, cell: cell) }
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
        node.alpha = 1
        node.setScale(1)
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
            let duration = min(0.38, max(0.12, Double(distance / max(1, cell)) * 0.065))
            pendingBoardMotionDuration = max(pendingBoardMotionDuration, duration)
            let fall = SKAction.move(to: center, duration: duration)
            fall.timingMode = .easeIn
            node.run(fall, withKey: "fall")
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
        let aura = SKShapeNode(circleOfRadius: cell * 0.43)
        aura.fillColor = color.withAlphaComponent(0.12)
        aura.strokeColor = .clear
        aura.glowWidth = 9
        aura.zPosition = 0
        node.addChild(aura)

        let sprite = SKSpriteNode(texture: GemTextureFactory.textures[gem.kind])
        sprite.size = CGSize(width: cell * 0.84, height: cell * 0.84)
        sprite.zPosition = 1
        node.addChild(sprite)

        if gem.power != .none {
            let assetName: String
            switch gem.power {
            case .none: assetName = ""
            case .row: assetName = "RocketHorizontal"
            case .column: assetName = "RocketVertical"
            case .prism: assetName = "PrismaticSurge"
            case .bomb: assetName = "HeartlightWrappedJewel"
            }
            if let image = UIImage(named: assetName) {
                let power = SKSpriteNode(texture: SKTexture(image: image))
                power.size = CGSize(width: cell * 0.48, height: cell * 0.48)
                power.position = CGPoint(x: cell * 0.25, y: -cell * 0.25)
                power.zPosition = 4
                node.addChild(power)
            } else {
                let badge = SKShapeNode(circleOfRadius: cell * 0.13)
                badge.position = CGPoint(x: cell * 0.24, y: -cell * 0.25)
                badge.fillColor = UIColor(red: 1, green: 0.88, blue: 0.35, alpha: 1)
                badge.strokeColor = .white
                badge.lineWidth = 1.5
                badge.glowWidth = 5
                badge.zPosition = 3
                node.addChild(badge)
                let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
                label.text = gem.power == .prism ? "✦" : (gem.power == .bomb ? "✹" : "✧")
                label.fontSize = cell * 0.18
                label.fontColor = .white
                label.verticalAlignmentMode = .center
                label.position = badge.position
                label.zPosition = 4
                node.addChild(label)
            }
        }
    }

    private func addBlocker(_ hitPoints: Int, at point: GridPoint, rect: CGRect) {
        // GameCore currently models blockers as shared hit-point obstacles.
        // Give each cell a stable themed material while preserving the same rules.
        let appearances = ["IceBlocker", "ChainLock", "MossStone", "HoneyBlock", "ThornVine"]
        let appearanceIndex = (point.row * 3 + point.column + (session?.level ?? 1) / 3) % appearances.count
        let appearance = appearances[appearanceIndex]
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
            node.userData?["hitPoints"] = hitPoints

            if let image = UIImage(named: appearance) {
                let sprite = SKSpriteNode(texture: SKTexture(image: image))
                sprite.size = CGSize(width: rect.width * 0.96, height: rect.height * 0.96)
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

            if hitPoints <= 1 {
                let crack = SKShapeNode()
                let path = CGMutablePath()
                path.move(to: CGPoint(x: -rect.width / 2 + 8, y: 8))
                path.addLine(to: CGPoint(x: 0, y: -4))
                path.addLine(to: CGPoint(x: rect.width / 2 - 8, y: -rect.height / 2 + 9))
                crack.path = path
                crack.strokeColor = UIColor.white.withAlphaComponent(0.9)
                crack.lineWidth = 2.6
                crack.glowWidth = 2
                crack.zPosition = 6
                node.addChild(crack)
            }

            let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            label.name = "blocker-hit-points"
            label.text = "\(hitPoints)"
            label.fontSize = rect.width * 0.28
            label.fontColor = UIColor(red: 0.08, green: 0.25, blue: 0.45, alpha: 1)
            label.verticalAlignmentMode = .center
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
        label.position = CGPoint(x: boardRect.midX, y: boardRect.maxY + cell * 0.28)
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

    private func addClearBurst(for points: Set<GridPoint>, cell: CGFloat) {
        guard !reduceMotionEnabled else { return }
        let orderedPoints = points.sorted { ($0.row, $0.column) < ($1.row, $1.column) }
        for (pointIndex, point) in orderedPoints.prefix(18).enumerated() {
            let center = centerPoint(for: point, cell: cell)
            if let image = UIImage(named: "MatchBurst") {
                let burst = SKSpriteNode(texture: SKTexture(image: image))
                burst.position = center
                burst.size = CGSize(width: cell * 1.18, height: cell * 1.18)
                burst.alpha = 0.92
                burst.zPosition = 12
                addBoundedEffectNode(burst, name: "fx.match-burst")
                let duration: TimeInterval = 0.30
                burst.run(.sequence([
                    .group([
                        .scale(to: 1.28, duration: duration),
                        .fadeOut(withDuration: duration),
                        .rotate(byAngle: .pi / 7, duration: duration)
                    ]),
                    .removeFromParent()
                ]), withKey: "fx.match-burst")
                continue
            }
            let palette: [UIColor] = [
                UIColor(red: 1, green: 0.96, blue: 0.77, alpha: 1),
                UIColor(red: 1, green: 0.72, blue: 0.24, alpha: 1),
                UIColor(red: 0.28, green: 0.94, blue: 1, alpha: 1),
                UIColor(red: 1, green: 0.35, blue: 0.82, alpha: 1)
            ]
            for index in 0..<4 {
                let radius = max(2.4, cell * (index.isMultiple(of: 2) ? 0.046 : 0.030))
                let path = CGMutablePath()
                path.move(to: CGPoint(x: 0, y: radius * 1.7))
                path.addLine(to: CGPoint(x: radius * 0.30, y: radius * 0.30))
                path.addLine(to: CGPoint(x: radius * 1.7, y: 0))
                path.addLine(to: CGPoint(x: radius * 0.30, y: -radius * 0.30))
                path.addLine(to: CGPoint(x: 0, y: -radius * 1.7))
                path.addLine(to: CGPoint(x: -radius * 0.30, y: -radius * 0.30))
                path.addLine(to: CGPoint(x: -radius * 1.7, y: 0))
                path.addLine(to: CGPoint(x: -radius * 0.30, y: radius * 0.30))
                path.closeSubpath()
                let spark = SKShapeNode(path: path)
                spark.position = center
                spark.fillColor = palette[(index + pointIndex) % palette.count]
                spark.strokeColor = .white.withAlphaComponent(0.82)
                spark.lineWidth = 0.8
                spark.glowWidth = 5
                spark.zPosition = 9
                let angle = CGFloat(index) * (.pi / 2) + CGFloat(pointIndex % 5) * 0.16
                let distance = cell * CGFloat(0.18 + Double(pointIndex % 3) * 0.045)
                let duration: TimeInterval = 0.30
                let burst = SKAction.group([
                    .moveBy(x: cos(angle) * distance, y: sin(angle) * distance, duration: duration),
                    .rotate(byAngle: angle * 0.45, duration: duration),
                    .scale(to: 0.08, duration: duration),
                    .fadeOut(withDuration: duration)
                ])
                addBoundedEffectNode(spark, name: "fx.clear-spark")
                spark.run(.sequence([burst, .removeFromParent()]), withKey: "fx.clear")
            }
        }
    }

    private func showMatchCallout(gemCount: Int, cascade: Int, cell: CGFloat) {
        childNode(withName: "fx.match-callout")?.removeFromParent()
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        if cascade >= 3 { label.text = "MAGIC CHAIN ×\(cascade)" }
        else if cascade == 2 { label.text = "SUPER CASCADE" }
        else if gemCount >= 5 { label.text = "SPECTACULAR MATCH" }
        else if gemCount == 4 { label.text = "GREAT MATCH" }
        else { label.text = "NICE MATCH" }
        label.fontSize = min(22, max(13, cell * 0.27))
        label.fontColor = cascade >= 2
            ? UIColor(red: 1, green: 0.82, blue: 0.36, alpha: 1)
            : UIColor(red: 0.65, green: 0.94, blue: 1, alpha: 1)
        label.horizontalAlignmentMode = .center
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: boardRect.midX, y: boardRect.maxY + cell * 0.28)
        label.zPosition = 21
        label.alpha = 0
        label.setScale(reduceMotionEnabled ? 1 : 0.82)
        addBoundedEffectNode(label, name: "fx.match-callout")
        let duration: TimeInterval = reduceMotionEnabled ? 0.08 : 0.16
        let appear = SKAction.group([
            .fadeIn(withDuration: duration),
            .scale(to: 1, duration: duration),
            .moveBy(x: 0, y: reduceMotionEnabled ? 0 : cell * 0.10, duration: duration)
        ])
        if cascade > 1, let image = UIImage(named: "CascadeBeam") {
            let beam = SKSpriteNode(texture: SKTexture(image: image))
            beam.position = CGPoint(x: boardRect.midX, y: boardRect.midY)
            beam.size = CGSize(width: cell * 2.2, height: boardRect.height * 0.92)
            beam.alpha = 0.58
            beam.zPosition = 8
            addBoundedEffectNode(beam, name: "fx.cascade-beam")
            let duration: TimeInterval = reduceMotionEnabled ? 0.08 : 0.34
            beam.run(.sequence([
                .group([
                    .fadeOut(withDuration: duration),
                    .scale(to: 1.12, duration: duration)
                ]),
                .removeFromParent()
            ]), withKey: "fx.cascade-beam")
        }
        label.run(.sequence([
            appear,
            .wait(forDuration: reduceMotionEnabled ? 0.08 : 0.18),
            .fadeOut(withDuration: reduceMotionEnabled ? 0.08 : 0.20),
            .removeFromParent()
        ]), withKey: "fx.callout")
    }

    private func showCascadeCallout(index: Int) {
        let cell = boardRect.width / CGFloat(GameEngine.size)
        showMatchCallout(gemCount: index >= 3 ? 5 : 4, cascade: index, cell: cell)
    }

    private func addBoundedEffectNode(_ node: SKNode, name: String, limit: Int = 72) {
        let activeEffects = children.filter { $0.name?.hasPrefix("fx.") == true }
        if activeEffects.count >= limit { activeEffects.first?.removeFromParent() }
        node.name = name
        addChild(node)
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
        drawBoard(animateGems: false)
        onTurnAnimationSettled?()
    }

    private func cancelActionsRecursively(in node: SKNode) {
        node.removeAllActions()
        for child in node.children { cancelActionsRecursively(in: child) }
    }

    private func removeTransientEffects() {
        for node in children where node.name?.hasPrefix("fx.") == true {
            node.removeAllActions()
            node.removeFromParent()
        }
    }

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
        let result = session.use(booster, at: point)
        guard result.isValid else { return false }
        let generation = beginTurnAnimation()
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
        firstTouch = point
        showSelectionFeedback(at: point)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isAnimatingTurn, let touch = touches.first, let first = firstTouch else { return }
        firstTouch = nil
        removeSelectionFeedback()
        guard let second = gridPoint(from: touch.location(in: self)), let session,
              first != second else { return }

        let result = session.swap(first, second)
        if result.isValid {
            GameAudioManager.shared.play(.swap)
            let generation = beginTurnAnimation()
            GameHaptics.impact(result.cascades > 1 ? .heavy : .medium)
            animateSwap(from: first, to: second, returning: false, generation: generation) { [weak self] in
                guard let self, generation == self.animationGeneration else { return }
                self.playResolutionEvents(result.events, generation: generation)
            }
        } else {
            GameAudioManager.shared.play(.invalidMove)
            let generation = beginTurnAnimation()
            animateSwap(from: first, to: second, returning: true, generation: generation) { [weak self] in
                guard let self else { return }
                self.finishTurnAnimation(generation: generation)
            }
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
                showCascadeCallout(index: event.cascadeIndex)
            }
            advanceResolutionEvents(events, index: index + 1, generation: generation, after: 0.01)
        case .specialActivated:
            // Reconcile coordinate indexes after the swap before pulsing the
            // identity that actually activated (not the node's old grid slot).
            drawBoard(boardSnapshot: event.board, blockerSnapshot: event.blockers)
            let isOverdrive = event.specialActivations.count >= 2 || event.cascadeIndex >= 3
            if isOverdrive {
                GameAudioManager.shared.play(.overdrive)
            } else if event.specialActivations.contains(where: { $0.power == .bomb }) {
                GameAudioManager.shared.play(.wrappedJewel)
            } else if event.specialActivations.contains(where: { $0.power == .prism }) {
                GameAudioManager.shared.play(.prism)
            } else {
                GameAudioManager.shared.play(.cascade)
            }
            animateSpecialActivations(event.specialActivations, cascadeIndex: event.cascadeIndex)
            advanceResolutionEvents(events, index: index + 1, generation: generation,
                                    after: reduceMotionEnabled ? 0.04 : 0.16)
        case .blockersDamaged:
            GameAudioManager.shared.play(
                event.blockerChanges.contains(where: { $0.remainingHitPoints == 0 }) ? .blockerBreak : .blockerHit
            )
            GameHaptics.impact(.light)
            animateBlockerDamage(event.blockerChanges)
            drawBoard(boardSnapshot: event.board, blockerSnapshot: event.blockers, animateGems: false)
            advanceResolutionEvents(events, index: index + 1, generation: generation,
                                    after: reduceMotionEnabled ? 0.04 : 0.12)
        case .matchCleared:
            GameAudioManager.shared.playMatch(gemCount: event.affected.count, cascade: event.cascadeIndex)
            let cell = boardRect.width / CGFloat(GameEngine.size)
            addClearBurst(for: event.affected, cell: cell)
            showMatchCallout(gemCount: event.affected.count, cascade: event.cascadeIndex, cell: cell)
            let clearDuration: TimeInterval = reduceMotionEnabled ? 0.06 : 0.10
            for point in event.affected {
                childNode(withName: "gem-\(point.row)-\(point.column)")?.run(.group([
                    .scale(to: reduceMotionEnabled ? 0.92 : 0.72, duration: clearDuration),
                    .fadeOut(withDuration: clearDuration)
                ]), withKey: "turn-clear")
            }
            advanceResolutionEvents(events, index: index + 1, generation: generation,
                                    after: reduceMotionEnabled ? 0.08 : 0.12)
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

    private func animateSpecialActivations(_ activations: [SpecialActivation], cascadeIndex: Int) {
        // Overdrive is presentation-only. GameCore remains authoritative for
        // the clear set, blocker damage, score, move consumption and cascade order.
        let isOverdrive = activations.count >= 2 || cascadeIndex >= 3
        if isOverdrive, let image = UIImage(named: "HeartlightOverdriveVortex") {
            let center = CGPoint(x: boardRect.midX, y: boardRect.midY)
            let overdrive = SKSpriteNode(texture: SKTexture(image: image))
            overdrive.position = center
            overdrive.size = CGSize(width: boardRect.width * 0.94, height: boardRect.height * 0.94)
            overdrive.zPosition = 18
            overdrive.alpha = 0.82
            addBoundedEffectNode(overdrive, name: "fx.heartlight-overdrive", limit: 8)
            emitPowerUpParticles(at: center,
                                 color: UIColor(red: 1, green: 0.82, blue: 0.42, alpha: 1),
                                 intensity: 1.35)
            let duration: TimeInterval = reduceMotionEnabled ? 0.12 : 0.58
            overdrive.run(.sequence([
                .group([
                    .scale(to: reduceMotionEnabled ? 1.03 : 1.18, duration: duration),
                    .fadeOut(withDuration: duration),
                    .rotate(byAngle: reduceMotionEnabled ? 0 : .pi * 0.55, duration: duration)
                ]),
                .removeFromParent()
            ]), withKey: "fx.heartlight-overdrive")
            if !reduceMotionEnabled { GameHaptics.impact(.heavy) }
        }

        for activation in activations {
            guard let node = gemNodes[activation.point] else { continue }
            let assetName: String
            let particleColor: UIColor
            switch activation.power {
            case .none:
                assetName = "MatchBurst"
                particleColor = .white
            case .row, .column:
                assetName = "RainbowTrail"
                particleColor = UIColor(red: 0.34, green: 0.82, blue: 1, alpha: 1)
            case .prism:
                assetName = "PrismaticSurgeVortex"
                particleColor = UIColor(red: 0.95, green: 0.52, blue: 1, alpha: 1)
            case .bomb:
                assetName = "HeartlightShockwave"
                particleColor = UIColor(red: 1, green: 0.34, blue: 0.82, alpha: 1)
            }
            emitPowerUpParticles(at: node.position, color: particleColor, intensity: isOverdrive ? 1.2 : 1)
            if let image = UIImage(named: assetName) {
                let effect = SKSpriteNode(texture: SKTexture(image: image))
                effect.position = node.position
                let scale: CGFloat = activation.power == .bomb ? 0.68 : 0.78
                effect.size = CGSize(width: boardRect.width * scale, height: boardRect.height * scale)
                effect.zPosition = node.zPosition + 2
                effect.alpha = 0.88
                addBoundedEffectNode(effect, name: "fx.special-combo")
                let duration: TimeInterval = reduceMotionEnabled ? 0.08 : 0.46
                effect.run(.sequence([
                    .group([
                        .scale(to: reduceMotionEnabled ? 1.04 : (activation.power == .bomb ? 1.38 : 1.25),
                               duration: duration),
                        .fadeOut(withDuration: duration),
                        .rotate(byAngle: reduceMotionEnabled ? 0 : .pi / 4, duration: duration)
                    ]),
                    .removeFromParent()
                ]), withKey: "fx.special-combo")
            }
            let pulse = SKAction.sequence([
                .scale(to: reduceMotionEnabled ? 1.05 : 1.28, duration: reduceMotionEnabled ? 0.02 : 0.07),
                .scale(to: 1.0, duration: reduceMotionEnabled ? 0.02 : 0.09)
            ])
            node.run(pulse, withKey: "special-activation")
        }
    }

    private func emitPowerUpParticles(at position: CGPoint, color: UIColor, intensity: CGFloat) {
        guard !reduceMotionEnabled else { return }
        let emitter = SKEmitterNode()
        emitter.particleTexture = SKTexture(imageNamed: "StarCrystal")
        emitter.particleBirthRate = 110 * intensity
        emitter.numParticlesToEmit = Int(28 * intensity)
        emitter.particleLifetime = 0.58
        emitter.particleLifetimeRange = 0.18
        emitter.particleSpeed = 142 * intensity
        emitter.particleSpeedRange = 84 * intensity
        emitter.emissionAngleRange = .pi * 2
        emitter.particleScale = 0.12
        emitter.particleScaleRange = 0.07
        emitter.particleScaleSpeed = -0.13
        emitter.particleAlpha = 0.92
        emitter.particleAlphaSpeed = -1.55
        emitter.particleColor = color
        emitter.particleColorBlendFactor = 0.82
        emitter.particleBlendMode = .add
        emitter.position = position
        emitter.zPosition = 19
        addBoundedEffectNode(emitter, name: "fx.powerup-particles", limit: 18)
        emitter.run(.sequence([
            .wait(forDuration: 0.92),
            .removeFromParent()
        ]), withKey: "fx.emitter-cleanup")
    }

    private func animateBlockerDamage(_ changes: [BlockerChange]) {
        for change in changes {
            guard let node = blockerNodes[change.point] else { continue }
            if change.remainingHitPoints == 0 {
                emitBlockerBreak(at: node.position)
                continue
            }
            let hit = SKAction.sequence([
                .scale(to: 0.88, duration: reduceMotionEnabled ? 0.02 : 0.055),
                .scale(to: 1.04, duration: reduceMotionEnabled ? 0.02 : 0.06),
                .scale(to: 1.0, duration: reduceMotionEnabled ? 0.02 : 0.055)
            ])
            node.run(hit, withKey: "blocker-hit")
        }
    }

    private func emitBlockerBreak(at position: CGPoint) {
        let cell = boardRect.width / CGFloat(GameEngine.size)
        if let image = UIImage(named: "CrystalBloom") {
            let bloom = SKSpriteNode(texture: SKTexture(image: image))
            bloom.position = position
            bloom.size = CGSize(width: cell * 1.55, height: cell * 1.55)
            bloom.zPosition = 16
            bloom.alpha = 0.92
            addBoundedEffectNode(bloom, name: "fx.crystal-bloom")
            let duration: TimeInterval = reduceMotionEnabled ? 0.08 : 0.34
            bloom.run(.sequence([
                .group([
                    .scale(to: 1.32, duration: duration),
                    .fadeOut(withDuration: duration)
                ]),
                .removeFromParent()
            ]), withKey: "fx.crystal-bloom")
        }
        let distance = reduceMotionEnabled ? cell * 0.12 : cell * 0.42
        let duration: TimeInterval = reduceMotionEnabled ? 0.07 : 0.22
        for index in 0..<6 {
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 0, y: cell * 0.10))
            path.addLine(to: CGPoint(x: -cell * 0.055, y: -cell * 0.045))
            path.addLine(to: CGPoint(x: cell * 0.055, y: -cell * 0.045))
            path.closeSubpath()

            let shard = SKShapeNode(path: path)
            shard.position = position
            shard.fillColor = UIColor(red: 0.72, green: 0.94, blue: 1, alpha: 0.95)
            shard.strokeColor = .white
            shard.lineWidth = 1
            shard.glowWidth = reduceMotionEnabled ? 1 : 4
            shard.zPosition = 14
            addBoundedEffectNode(shard, name: "fx.blocker-shard")

            let angle = CGFloat(index) * (.pi / 3)
            let burst = SKAction.group([
                .moveBy(x: cos(angle) * distance, y: sin(angle) * distance, duration: duration),
                .fadeOut(withDuration: duration),
                .rotate(byAngle: angle, duration: duration)
            ])
            shard.run(.sequence([burst, .removeFromParent()]), withKey: "blocker-shatter")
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
