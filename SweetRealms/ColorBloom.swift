import GameCore
import SpriteKit

/// Colour laid over the board's effects: candy sprinkles, paper curls and soap bubbles in the
/// jewels' own hues, rainbow rings, and confetti for the great moments. It has its own particle
/// field, so everything the board already did stays exactly as it was and never has to make room.
@MainActor
final class ColorBloom {
    /// Hard candy: falls, bounces on the frame, spins and settles.
    static let sprinkle = DebrisField.Material(textures: ["FXSprinkle", "FXSprinkle", "FXCandyDot"], gravity: -30, drag: 0.7, bounce: 0.58, spin: 12, life: 0.9...1.6, level: 2)
    /// Paper: opens like a parachute and rocks from side to side.
    static let curl = DebrisField.Material(textures: ["FXCurl", "FXPetal"], flight: .flutter, gravity: -9, drag: 2.4, bounce: 0, spin: 6, life: 1.4...2.4, level: 3)
    /// Soap: light as air, it wobbles upward until it is gone.
    static let bubble = DebrisField.Material(textures: ["FXBubble"], flight: .drift, gravity: 5, drag: 2.2, bounce: 0, spin: 1, life: 0.9...1.7, level: 4)

    static let rainbow: [UIColor] = [
        UIColor(red: 1.00, green: 0.20, blue: 0.42, alpha: 1), UIColor(red: 1.00, green: 0.55, blue: 0.10, alpha: 1), UIColor(red: 1.00, green: 0.88, blue: 0.15, alpha: 1),
        UIColor(red: 0.30, green: 0.93, blue: 0.35, alpha: 1), UIColor(red: 0.15, green: 0.78, blue: 1.00, alpha: 1), UIColor(red: 0.42, green: 0.42, blue: 1.00, alpha: 1),
        UIColor(red: 0.85, green: 0.32, blue: 1.00, alpha: 1)
    ]

    let field = DebrisField()
    private let layer = SKNode()
    /// Lies over the board's pale dust and stains it in the jewel's colour.
    private let glaze = SKNode()
    var isCalm = false

    func attach(to scene: SKScene) {
        // Under the board's own fragments and words, above the jewels.
        layer.zPosition = 22
        field.layer.zPosition = 23
        glaze.zPosition = 24.5
        for node in [layer, field.layer, glaze] where node.parent !== scene {
            node.removeFromParent()
            scene.addChild(node)
        }
    }

    func clear() {
        layer.removeAllChildren()
        glaze.removeAllChildren()
        layer.removeAllActions()
        field.clear()
    }

    private func after(_ delay: TimeInterval, _ act: @escaping @MainActor (ColorBloom) -> Void) {
        layer.run(.sequence([.wait(forDuration: max(0, delay)), .run { [weak self] in self.map(act) }]))
    }

    /// Neighbouring hues of a jewel, so a burst shimmers instead of being one flat colour.
    private func shades(of kind: GemKind) -> [UIColor] {
        let at: Int
        switch kind.artName {
        case let name where name.contains("Ruby"): at = 0
        case let name where name.contains("Citrine"): at = 1
        case let name where name.contains("Emerald"): at = 3
        case let name where name.contains("Sapphire"): at = 4
        case let name where name.contains("Amethyst"): at = 6
        default: at = 5
        }
        return [Self.rainbow[at], Self.rainbow[(at + 1) % 7], Self.rainbow[(at + 6) % 7], .white]
    }

    /// Colour for one wave of clears. `cells` says when and where each jewel goes.
    func wave(_ cells: [(kind: GemKind, at: CGPoint, time: TimeInterval)], cascade: Int, isPowered: Bool, board: BoardVFX.Board) {
        guard !isCalm, !cells.isEmpty else { return }
        let count = cells.count, share = count > 30 ? 2 : count > 12 ? 3 : 6
        for (index, cell) in cells.enumerated() {
            let hues = shades(of: cell.kind)
            field.burst(Self.sprinkle, at: cell.at, count: share, speed: 4...12, size: 0.17...0.31, lift: 5.5, spread: 0.2, tint: hues[index % 3], delay: cell.time)
            field.burst(Self.sprinkle, at: cell.at, count: 1, speed: 6...14, size: 0.16...0.26, lift: 6, spread: 0.2, tint: Self.rainbow[(index + cascade) % 7], delay: cell.time)
            if index.isMultiple(of: count > 12 ? 3 : 2) {
                field.burst(Self.bubble, at: cell.at, count: 1, speed: 0.5...2.5, size: 0.28...0.62, spread: 0.3, tint: hues[(index / 2) % 4], delay: cell.time + 0.04)
            }
            guard count <= 30 || index.isMultiple(of: 3) else { continue }
            halo(at: cell.at, tint: hues[index % 3], size: board.cell * 1.9, delay: cell.time)
            splash(at: cell.at, tint: hues[index % 2], size: board.cell * (count > 12 ? 1.7 : 2.25), delay: cell.time)
            stain(at: cell.at, tint: hues[index % 2], size: board.cell * 1.75, delay: cell.time + 0.03)
        }
        // Every further cascade adds a band of the rainbow, thrown up from the floor of the frame.
        guard cascade > 1 || isPowered else { return }
        let start = cells.map(\.time).min() ?? 0, bands = min(7, cascade + (isPowered ? 3 : 0))
        for band in 0..<bands {
            let x = board.rect.minX + board.rect.width * (CGFloat(band) + 0.5) / CGFloat(bands)
            field.burst(Self.sprinkle, at: CGPoint(x: x, y: board.rect.minY + board.cell * 0.2), count: 3, speed: 14...22, size: 0.16...0.28,
                        aim: .pi / 2, cone: 0.35, tint: Self.rainbow[(band + cascade) % 7], delay: start + Double(band) * 0.03)
        }
    }

    /// A power gem goes off: an iridescent ring and a fan of all seven colours.
    func power(at position: CGPoint, time: TimeInterval, reach: CGFloat, board: BoardVFX.Board) {
        guard !isCalm else { return }
        ring(at: position, size: board.cell * reach, delay: time)
        for (index, tint) in Self.rainbow.enumerated() {
            field.burst(Self.sprinkle, at: position, count: 2, speed: 9...18, size: 0.17...0.30, aim: CGFloat(index) / 7 * .pi * 2, cone: 0.8, lift: 5, tint: tint, delay: time)
        }
        field.burst(Self.bubble, at: position, count: 5, speed: 2...7, size: 0.30...0.75, spread: 0.4, tint: Self.rainbow[4], delay: time + 0.06)
    }

    /// Confetti from both upper corners, for the rare rewards and the named pairs.
    func confetti(board: BoardVFX.Board, delay: TimeInterval = 0) {
        guard !isCalm else { return }
        for side in [CGFloat(0), 1] {
            let corner = CGPoint(x: side == 0 ? board.rect.minX : board.rect.maxX, y: board.rect.maxY - board.cell * 0.3)
            for (index, tint) in Self.rainbow.enumerated() {
                field.burst(Self.curl, at: corner, count: 2, speed: 9...20, size: 0.24...0.42, aim: side == 0 ? -0.25 : .pi + 0.25, cone: 0.9, lift: 4, tint: tint, delay: delay + Double(index) * 0.035)
                field.burst(Self.sprinkle, at: corner, count: 1, speed: 10...20, size: 0.16...0.26, aim: side == 0 ? 0 : .pi, cone: 0.8, lift: 5, tint: tint, delay: delay + Double(index) * 0.035)
            }
        }
        ring(at: board.middle, size: board.rect.width * 1.25, delay: delay + 0.05)
    }

    /// Wet candy in the jewel's colour: it leaps out, hangs for a moment and draws itself back in.
    private func splash(at position: CGPoint, tint: UIColor, size: CGFloat, delay: TimeInterval) {
        after(delay) { bloom in
            let node = SKSpriteNode(texture: RealmArt.texture(Bool.random() ? "VFXCandySplash1" : "VFXCandySplash2"), size: CGSize(width: size, height: size))
            node.position = position
            node.color = tint
            node.colorBlendFactor = 0.90
            node.zRotation = CGFloat.random(in: 0...(.pi * 2))
            node.setScale(0.25)
            bloom.layer.addChild(node)
            let leap = SKAction.scale(to: 1.08, duration: 0.11), back = SKAction.scale(to: 0.05, duration: 0.20)
            leap.timingMode = .easeOut
            back.timingMode = .easeIn
            node.run(.sequence([leap, .scale(to: 0.98, duration: 0.05), back, .removeFromParent()]))
            node.run(.rotate(byAngle: 0.35, duration: 0.36))
        }
    }

    private func stain(at position: CGPoint, tint: UIColor, size: CGFloat, delay: TimeInterval) {
        after(delay) { bloom in
            let node = SKSpriteNode(texture: RealmArt.texture("FXGlow"), size: CGSize(width: size, height: size))
            node.position = position
            node.color = tint
            node.colorBlendFactor = 1
            node.alpha = 0
            bloom.glaze.addChild(node)
            node.run(.sequence([.fadeAlpha(to: 0.85, duration: 0.06), .wait(forDuration: 0.16), .fadeOut(withDuration: 0.36), .removeFromParent()]))
            node.run(.sequence([.scale(to: 1.25, duration: 0.5), .moveBy(x: 0, y: size * 0.15, duration: 0.1)]))
        }
    }

    private func halo(at position: CGPoint, tint: UIColor, size: CGFloat, delay: TimeInterval) {
        after(delay) { bloom in
            let node = SKSpriteNode(texture: RealmArt.texture("FXGlow"), size: CGSize(width: size, height: size))
            node.position = position
            node.color = tint
            node.colorBlendFactor = 1
            node.blendMode = .add
            node.alpha = 0.75
            node.setScale(0.4)
            bloom.layer.addChild(node)
            node.run(.sequence([.group([.scale(to: 1.25, duration: 0.30), .sequence([.wait(forDuration: 0.08), .fadeOut(withDuration: 0.22)])]), .removeFromParent()]))
        }
    }

    private func ring(at position: CGPoint, size: CGFloat, delay: TimeInterval) {
        after(delay) { bloom in
            let node = SKSpriteNode(texture: RealmArt.texture("VFXRainbowRing"), size: CGSize(width: size, height: size))
            node.position = position
            node.blendMode = .add
            node.alpha = 0.95
            node.setScale(0.12)
            bloom.layer.addChild(node)
            let open = SKAction.scale(to: 1, duration: 0.52)
            open.timingMode = .easeOut
            node.run(.sequence([.group([open, .rotate(byAngle: 0.9, duration: 0.52), .sequence([.wait(forDuration: 0.20), .fadeOut(withDuration: 0.32)])]), .removeFromParent()]))
        }
    }
}
