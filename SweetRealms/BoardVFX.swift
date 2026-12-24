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
    static let nodeLimit = 150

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
    /// Everything solid. Light lives in `layer`, matter lives here.
    let debris = DebrisField()
    /// Asks the board to push resting jewels: centre in scene points, reach in cells.
    var onShove: ((_ center: CGPoint, _ radius: CGFloat, _ strength: CGFloat) -> Void)?

    static let gold = UIColor(red: 1, green: 0.82, blue: 0.38, alpha: 1)
    static let rose = UIColor(red: 1, green: 0.36, blue: 0.72, alpha: 1)
    static let sky = UIColor(red: 0.42, green: 0.86, blue: 1, alpha: 1)
    static let spectrum: [UIColor] = [
        UIColor(red: 1, green: 0.30, blue: 0.42, alpha: 1), UIColor(red: 1, green: 0.66, blue: 0.22, alpha: 1),
        UIColor(red: 1, green: 0.94, blue: 0.36, alpha: 1), UIColor(red: 0.36, green: 0.95, blue: 0.52, alpha: 1),
        UIColor(red: 0.34, green: 0.78, blue: 1, alpha: 1), UIColor(red: 0.78, green: 0.46, blue: 1, alpha: 1)
    ]

    /// The same colour as light sugar: bright enough to tint mist without turning it to mud.
    static func candy(_ colour: UIColor) -> UIColor {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        colour.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return UIColor(red: 0.42 + red * 0.58, green: 0.42 + green * 0.58, blue: 0.42 + blue * 0.58, alpha: 1)
    }

    var reduceMotion: Bool { UIAccessibility.isReduceMotionEnabled }
    var activeNodeCount: Int { layer.children.count }

    func attach(to scene: SKScene) {
        self.scene = scene
        layer.name = "vfx.layer"
        layer.zPosition = 20
        auraLayer.name = "vfx.aura"
        auraLayer.zPosition = 14
        debris.layer.name = "vfx.debris"
        DebrisField.prepare()
        debris.layer.zPosition = 24
        for node in [layer, auraLayer, debris.layer] where node.parent !== scene {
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
        debris.clear()
        centerCamera()
    }

    // MARK: Clearing jewels

    /// How one jewel leaves the board. Each power-up destroys jewels its own way.
    enum ClearStyle {
        /// An ordinary match: swell, then burst.
        case match
        /// Drawn into the cell where a power-up is being made.
        case merge(CGPoint)
        /// Carried round and into a whirlpool that opens at the given moment.
        case whirl(CGPoint, TimeInterval)
        /// Torn away along a rocket's path.
        case sweep(CGVector)
        /// Thrown outward from an explosion.
        case blast(CGPoint)
        /// Frozen to opal, then shattered upward.
        case crystal(CGPoint)
        /// Charged by lightning for the given time before it bursts.
        case zap(TimeInterval)
    }

    /// Breaks one jewel into solid pieces of its own colour. `crowd` is how many
    /// jewels clear in the same wave; large clears share one particle budget.
    func pop(_ kind: GemKind, at position: CGPoint, style: ClearStyle, crowd: Int, energy: CGFloat, board: Board) {
        let tint = Self.tint(kind)
        guard !reduceMotion else {
            flash("FXGlow", at: position, tint: tint, size: board.cell * 1.3, duration: 0.16, grow: 1.05)
            return
        }
        let share = crowd > 26 ? 0.45 : crowd > 12 ? 0.7 : 1.0
        func portion(_ count: Int) -> Int { max(1, Int((Double(count) * share).rounded())) }
        let own = DebrisField.Material.chunk(kind.artName)
        switch style {
        case .merge: return
        case .whirl(let centre, _):
            // It breaks at the heart of the whirlpool, not where it started.
            debris.burst(own, at: centre, count: portion(3), speed: 6...15, size: 0.22...0.44, lift: 3, spread: 0.2)
            debris.burst(.spark, at: centre, count: portion(3), speed: 9...18, size: 0.35...0.6, tint: tint)
        case .match, .zap:
            ring(at: position, tint: tint, size: board.cell * 1.7 * energy, duration: 0.26)
            debris.burst(.smoke, at: position, count: 1, speed: 0...0.3, size: 0.95...1.2, tint: Self.pale(kind))
            debris.burst(own, at: position, count: portion(6), speed: 3.5...8.5 * energy, size: 0.28...0.52, lift: 3.4, spread: 0.14)
            debris.burst(.dust, at: position, count: portion(4), speed: 1...4, size: 0.24...0.5, lift: 1, spread: 0.3, tint: tint)
            debris.burst(.spark, at: position, count: portion(5), speed: 7...13, size: 0.34...0.60, tint: tint)
        case .sweep(let direction):
            let aim = atan2(direction.dy, direction.dx)
            debris.burst(own, at: position, count: portion(7), speed: 6...15, size: 0.28...0.56, aim: aim, cone: 1.5, lift: 3, spread: 0.15)
            debris.burst(.spark, at: position, count: portion(5), speed: 12...22, size: 0.4...0.7, aim: aim, cone: 0.9, tint: Self.gold)
            debris.burst(.dust, at: position, count: portion(4), speed: 2...7, size: 0.3...0.6, aim: aim, cone: 1.4, tint: tint)
        case .blast(let origin):
            let aim = atan2(position.y - origin.y, position.x - origin.x)
            let centred = hypot(position.x - origin.x, position.y - origin.y) < board.cell * 0.4
            debris.burst(own, at: position, count: portion(7), speed: 7...16, size: 0.30...0.60, aim: aim, cone: centred ? .pi * 2 : 1.3, lift: 4, spread: 0.15)
            debris.burst(.fire, at: position, count: 1, speed: 1...3, size: 1.5...2.0, aim: aim, cone: 0.8)
        case .crystal(let origin):
            let aim = atan2(position.y - origin.y, position.x - origin.x)
            debris.burst(.magic, at: position, count: 1, speed: 1...4, size: 1.2...1.7, aim: aim, cone: 1)
            debris.burst(.opal, at: position, count: portion(5), speed: 5...13, size: 0.30...0.62, aim: aim * 0.5 + .pi / 4, cone: 2.2, lift: 7, spread: 0.2)
            debris.burst(own, at: position, count: portion(3), speed: 4...10, size: 0.26...0.46, lift: 6, spread: 0.2)
            ring(at: position, tint: Self.rose, size: board.cell * 1.5, duration: 0.24)
        }
    }

    /// What a whole match adds on top of its jewels: chain light and magic.
    func celebrate(_ cells: [CGPoint], columns: [Int: CGPoint], cascade: Int, board: Board) {
        guard !reduceMotion, !cells.isEmpty else { return }
        let focus = centroid(cells)
        if cascade >= 2 {
            for (index, column) in columns.sorted(by: { $0.key < $1.key }).prefix(min(6, cascade + 1)).enumerated() {
                after(Double(index) * 0.045) { $0.pillar(at: column.value, board: board) }
            }
            debris.burst(.star, at: focus, count: min(8, 1 + cascade), speed: 5...10, size: 0.24...0.40, lift: 5, spread: 0.4)
        }
        if cells.count >= 4 || cascade >= 2 {
            for index in 0..<min(4, 1 + cells.count / 4 + cascade / 2) {
                after(0.08 + Double(index) * 0.07) { $0.butterfly(from: focus, index: index, board: board) }
            }
        }
        sparkle(at: focus, tint: Self.gold, count: min(36, cells.count * 4), speed: board.cell * 3, spread: board.cell)
        if cascade >= 3 { shake(board.cell * 0.05 * CGFloat(min(5, cascade))) }
    }

    /// The points a wave earned, in the colour of what was cleared.
    func points(_ value: Int, at position: CGPoint, tint: UIColor, board: Board) {
        guard value > 0 else { return }
        let node = SKNode(), size = board.cell * (value >= 1000 ? 0.62 : value >= 400 ? 0.52 : 0.42)
        node.position = CGPoint(x: min(board.rect.maxX - board.cell, max(board.rect.minX + board.cell, position.x)), y: position.y)
        node.zPosition = 29
        letter("\(value)", size: size, tint: tint, on: node)
        insert(node)
        guard !reduceMotion else { node.run(.sequence([.wait(forDuration: 0.4), .removeFromParent()])); return }
        node.setScale(0.3)
        node.run(.sequence([easeOut(.scale(to: 1.2, duration: 0.12)), .scale(to: 1, duration: 0.08),
                            easeOut(.moveBy(x: 0, y: board.cell * 0.7, duration: 0.42)), .fadeOut(withDuration: 0.16), .removeFromParent()]))
    }

    /// Chips and dust where a heavy jewel lands.
    func land(at position: CGPoint, speed: CGFloat, board: Board) {
        guard !reduceMotion, speed > 9 else { return }
        for side in [CGFloat(0), .pi] {
            debris.burst(.smoke, at: position, count: 1, speed: 2...4, size: 0.40...0.60, aim: side, cone: 0.5, tint: UIColor(red: 1, green: 0.93, blue: 0.80, alpha: 1))
        }
    }

    static func tint(_ kind: GemKind) -> UIColor {
        switch kind {
        case .ruby: return UIColor(red: 1, green: 0.22, blue: 0.38, alpha: 1)
        case .sapphire: return UIColor(red: 0.22, green: 0.58, blue: 1, alpha: 1)
        case .emerald: return UIColor(red: 0.30, green: 0.90, blue: 0.36, alpha: 1)
        case .citrine: return UIColor(red: 1, green: 0.76, blue: 0.16, alpha: 1)
        case .amethyst: return UIColor(red: 0.82, green: 0.34, blue: 1, alpha: 1)
        case .pearl: return UIColor(red: 0.42, green: 0.93, blue: 0.98, alpha: 1)
        }
    }

    private static func pale(_ kind: GemKind) -> UIColor {
        switch kind {
        case .ruby: return UIColor(red: 1, green: 0.80, blue: 0.84, alpha: 1)
        case .sapphire: return UIColor(red: 0.78, green: 0.90, blue: 1, alpha: 1)
        case .emerald: return UIColor(red: 0.84, green: 1, blue: 0.80, alpha: 1)
        case .citrine: return UIColor(red: 1, green: 0.95, blue: 0.72, alpha: 1)
        case .amethyst: return UIColor(red: 0.95, green: 0.82, blue: 1, alpha: 1)
        case .pearl: return UIColor(red: 0.82, green: 1, blue: 1, alpha: 1)
        }
    }

    /// While Overdrive lasts, a jewel turns above each corner of the frame and coloured embers rise.
    func setOverdriveAura(tier: Int, board: Board) {
        guard tier != auraTier || (tier > 0 && auraLayer.children.isEmpty) else { return }
        auraTier = tier
        auraLayer.removeAllChildren()
        guard tier > 0 else { return }
        let reach = board.cell * 0.10
        for (index, corner) in [CGPoint(x: board.rect.minX - reach, y: board.rect.maxY + reach), CGPoint(x: board.rect.maxX + reach, y: board.rect.maxY + reach),
                                CGPoint(x: board.rect.maxX + reach, y: board.rect.minY - reach), CGPoint(x: board.rect.minX - reach, y: board.rect.minY - reach)].enumerated() {
            let colour = Self.spectrum[(index * 2 + tier) % 6], light = SKSpriteNode(texture: RealmArt.texture("FXGlow"))
            light.size = CGSize(width: board.cell * (2.2 + CGFloat(tier) * 0.5), height: board.cell * (2.2 + CGFloat(tier) * 0.5))
            light.position = corner
            light.color = colour
            light.colorBlendFactor = 1
            light.blendMode = .add
            light.alpha = 0.55
            auraLayer.addChild(light)
            let film = "Turn" + TreasureFilm.gems[(index * 2 + tier) % 6].rawValue, jewel = SKSpriteNode(texture: RealmArt.texture(film + "00"))
            jewel.size = CGSize(width: board.cell * 0.86, height: board.cell * 0.86)
            jewel.position = corner
            jewel.zPosition = 1
            auraLayer.addChild(jewel)
            guard !reduceMotion else { continue }
            light.run(.repeatForever(.sequence([.fadeAlpha(to: 0.95, duration: 0.42 + Double(index) * 0.03), .fadeAlpha(to: 0.45, duration: 0.42 + Double(index) * 0.03)])))
            jewel.run(.repeatForever(.customAction(withDuration: 1.25) { node, elapsed in
                let turn = Double(elapsed) / 1.25, shot = min(TreasureFilm.length - 1, Int(turn * Double(TreasureFilm.length)))
                (node as? SKSpriteNode)?.texture = RealmArt.texture(film + (shot < 10 ? "0" : "") + "\(shot)")
                node.position = CGPoint(x: corner.x, y: corner.y + sin(CGFloat(turn) * .pi * 2) * board.cell * 0.07)
            }))
        }
        guard !reduceMotion else { return }
        for (index, colour) in [Self.spectrum[0], Self.spectrum[2], Self.spectrum[4]].enumerated() where index < tier + 1 {
            let embers = SKEmitterNode()
            embers.particleTexture = RealmArt.texture("FXSpark")
            embers.particleBirthRate = 7 * CGFloat(tier)
            embers.particleLifetime = 2.0
            embers.particlePositionRange = CGVector(dx: board.rect.width * 1.06, dy: 4)
            embers.position = CGPoint(x: board.rect.midX, y: board.rect.minY)
            embers.emissionAngle = .pi / 2
            embers.emissionAngleRange = 0.5
            embers.particleSpeed = board.cell * 2.4
            embers.particleSpeedRange = board.cell * 1.6
            embers.particleScale = 0.17
            embers.particleScaleRange = 0.12
            embers.particleAlphaSpeed = -0.48
            embers.particleColor = colour
            embers.particleColorBlendFactor = 1
            embers.particleBlendMode = .add
            auraLayer.addChild(embers)
        }
    }

    /// Forces the next `setOverdriveAura` to rebuild after actions were cancelled.
    func resetAura() {
        auraTier = 0
        auraLayer.removeAllChildren()
    }

    // MARK: Blockers and words

    func blockerHit(at position: CGPoint, kind: BlockerKind, destroyed: Bool, board: Board) {
        let cell = board.cell, tint: UIColor
        switch kind {
        case .ice: tint = UIColor(red: 0.74, green: 0.94, blue: 1, alpha: 1)
        case .chain: tint = Self.gold
        case .moss: tint = UIColor(red: 0.54, green: 0.88, blue: 0.24, alpha: 1)
        case .honey: tint = UIColor(red: 1, green: 0.70, blue: 0.12, alpha: 1)
        case .thorn: tint = UIColor(red: 1, green: 0.46, blue: 0.70, alpha: 1)
        case .blossom: tint = UIColor(red: 1, green: 0.56, blue: 0.80, alpha: 1)
        case .crate: tint = UIColor(red: 0.42, green: 0.78, blue: 1, alpha: 1)
        }
        flash("FXGlow", at: position, tint: tint, size: cell * (destroyed ? 2.0 : 1.3), duration: 0.26, grow: 1.1)
        guard !reduceMotion else { return }
        let many = destroyed ? 1.0 : 0.4
        func some(_ count: Int) -> Int { max(1, Int(Double(count) * many)) }
        switch kind {
        case .ice:
            debris.burst(.ice, at: position, count: some(14), speed: 4...12, size: 0.20...0.55, lift: 4, spread: 0.25)
            debris.burst(.spark, at: position, count: some(8), speed: 8...15, size: 0.3...0.55, tint: tint)
        case .chain:
            debris.burst(.stone, at: position, count: some(9), speed: 5...12, size: 0.18...0.38, lift: 4, spread: 0.25)
            debris.burst(.spark, at: position, count: some(16), speed: 9...18, size: 0.35...0.65, tint: tint)
        case .moss:
            debris.burst(.stone, at: position, count: some(6), speed: 3...9, size: 0.2...0.45, lift: 4, spread: 0.2)
            debris.burst(.leaf, at: position, count: some(12), speed: 3...9, size: 0.26...0.44, lift: 5, spread: 0.3, tint: tint)
        case .blossom:
            debris.burst(.stone, at: position, count: some(12), speed: 4...11, size: 0.2...0.5, lift: 5, spread: 0.25)
            debris.burst(.leaf, at: position, count: some(14), speed: 3...9, size: 0.26...0.46, lift: 6, spread: 0.3, tint: tint)
        case .crate:
            debris.burst(.stone, at: position, count: some(6), speed: 4...10, size: 0.18...0.36, lift: 5, spread: 0.25, tint: Self.gold)
            debris.burst(.ice, at: position, count: some(14), speed: 5...14, size: 0.22...0.55, lift: 6, spread: 0.25, tint: tint)
            debris.burst(.spark, at: position, count: some(12), speed: 9...18, size: 0.35...0.65, tint: tint)
        case .honey:
            debris.burst(.honey, at: position, count: some(12), speed: 3...9, size: 0.22...0.44, lift: 6, spread: 0.2)
        case .thorn:
            debris.burst(.leaf, at: position, count: some(12), speed: 4...10, size: 0.26...0.46, lift: 5, spread: 0.3, tint: tint)
            debris.burst(.splinter, at: position, count: some(8), speed: 5...13, size: 0.3...0.55, lift: 4, spread: 0.2)
        }
        guard destroyed else { return }
        ring(at: position, tint: tint, size: cell * 2.2, duration: 0.30)
        debris.burst(.smoke, at: position, count: 3, speed: 1...3, size: 1.2...1.8, spread: 0.2)
        onShove?(position, 1.9, 5)
        shake(cell * 0.06)
    }

    /// Each lock breaks into what it is made of.
    func lockHit(at position: CGPoint, kind: LockKind, opened: Bool, board: Board) {
        let looks: [LockKind: BlockerKind] = [.chain: .chain, .ice: .ice, .honey: .honey, .vine: .thorn]
        blockerHit(at: position, kind: looks[kind] ?? .ice, destroyed: opened, board: board)
        guard opened, !reduceMotion else { return }
        if kind == .vine {
            debris.burst(.leaf, at: position, count: 8, speed: 3...8, size: 0.26...0.42, lift: 4, spread: 0.3, tint: UIColor(red: 0.42, green: 0.80, blue: 0.20, alpha: 1))
        }
        // The freed jewel shines, so the player sees that it is theirs now.
        debris.burst(.dust, at: position, count: 9, speed: 1...5, size: 0.35...0.7, lift: 1, spread: 0.3, tint: Self.gold)
        debris.burst(.star, at: position, count: 3, speed: 4...8, size: 0.22...0.34, lift: 5)
    }

    /// Moss and honey visibly creep, so the player sees why the board changed.
    func blockerGrew(at position: CGPoint, from source: CGPoint?, kind: BlockerKind, board: Board) {
        let green = UIColor(red: 0.50, green: 0.86, blue: 0.22, alpha: 1)
        flash("FXGlow", at: position, tint: kind == .honey ? Self.gold : green, size: board.cell * 1.8, duration: 0.40, grow: 1.1)
        guard !reduceMotion else { return }
        if kind == .honey {
            let from = source ?? position
            debris.burst(.honey, at: from, count: 7, speed: 4...7, size: 0.22...0.40, aim: atan2(position.y - from.y, position.x - from.x), cone: 0.6, lift: 2)
        } else {
            debris.burst(.leaf, at: position, count: 7, speed: 2...5, size: 0.24...0.38, lift: 3, spread: 0.2, tint: green)
        }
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
        letter(text, size: fontSize, tint: tint, on: banner)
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

    /// Carved lettering: a dark plum rim, a warm lower edge and a bright face.
    private func letter(_ text: String, size: CGFloat, tint: UIColor, on parent: SKNode) {
        func add(_ offset: CGPoint, _ color: UIColor, _ z: CGFloat) {
            let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            label.text = text
            label.fontSize = size
            label.fontColor = color
            label.verticalAlignmentMode = .center
            label.position = offset
            label.zPosition = z
            parent.addChild(label)
        }
        let rim = UIColor(red: 0.23, green: 0.02, blue: 0.30, alpha: 1), width = size * 0.085
        for index in 0..<8 {
            let angle = CGFloat(index) / 8 * .pi * 2
            add(CGPoint(x: cos(angle) * width, y: sin(angle) * width - size * 0.035), rim, 0)
        }
        add(CGPoint(x: 0, y: -size * 0.045), tint, 0.1)
        add(.zero, UIColor(red: 1, green: 0.99, blue: 0.92, alpha: 1), 0.2)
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
            layer.children.first { $0.zPosition < 4 && $0.name != "vfx.veil" }?.removeFromParent()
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

    // MARK: Solid light

    /// A crisp shock ring that races outward and thins at its edge.
    func ring(at position: CGPoint, tint: UIColor, size: CGFloat, duration: TimeInterval, delay: TimeInterval = 0) {
        guard !reduceMotion else { return }
        let node = sprite("SolidRing", at: position, tint: tint, size: size, additive: false)
        node.zPosition = 3
        node.setScale(0.22)
        node.alpha = 0
        let grow = SKAction.scale(to: 1, duration: duration)
        grow.timingFunction = { 1 - pow(1 - $0, 3) }
        node.run(.sequence([.wait(forDuration: delay), .fadeAlpha(to: 0.95, duration: 0.01),
                            .group([grow, .sequence([.wait(forDuration: duration * 0.5), .fadeOut(withDuration: duration * 0.5)])]), .removeFromParent()]))
    }

    /// A solid shaft of energy with a white core. It closes by narrowing, not fading.
    func lance(from start: CGPoint, to end: CGPoint, tint: UIColor, width: CGFloat, delay: TimeInterval, extend: TimeInterval, hold: TimeInterval,
               accelerates: Bool = false) {
        guard !reduceMotion else { return }
        for (index, layerTint) in [tint, UIColor.white].enumerated() {
            let node = sprite("SolidBeam", at: start, tint: layerTint, size: 1, additive: false)
            node.size = CGSize(width: max(1, hypot(end.x - start.x, end.y - start.y)), height: width * (index == 0 ? 1 : 0.46))
            node.anchorPoint = CGPoint(x: 0, y: 0.5)
            node.zRotation = atan2(end.y - start.y, end.x - start.x)
            node.zPosition = 2.4 + CGFloat(index) * 0.2
            node.xScale = 0.001
            node.alpha = 0
            let reach = SKAction.scaleX(to: 1, duration: extend)
            reach.timingMode = accelerates ? .easeIn : .easeOut
            node.run(.sequence([
                .wait(forDuration: delay), .fadeIn(withDuration: 0.01), reach, .wait(forDuration: hold),
                easeIn(.scaleY(to: 0.02, duration: 0.18)), .removeFromParent()
            ]))
        }
    }

    /// A jagged arc that keeps re-striking while it is alive.
    func lightning(from start: CGPoint, to end: CGPoint, tint: UIColor, width: CGFloat, duration: TimeInterval) {
        guard !reduceMotion else { return }
        for (index, layerTint) in [tint, UIColor.white].enumerated() {
            let node = sprite("SolidBolt1", at: start, tint: layerTint, size: 1, additive: false)
            node.size = CGSize(width: max(1, hypot(end.x - start.x, end.y - start.y)), height: width * (index == 0 ? 1 : 0.52))
            node.anchorPoint = CGPoint(x: 0, y: 0.5)
            node.zRotation = atan2(end.y - start.y, end.x - start.x)
            node.zPosition = 2.4 + CGFloat(index) * 0.2
            let beats = max(2, Int(duration / 0.045))
            var steps: [SKAction] = []
            for beat in 0..<beats {
                steps.append(.run { [weak node] in
                    node?.texture = RealmArt.texture("SolidBolt\(1 + beat % 3)")
                    node?.yScale = beat % 4 < 2 ? 1 : -1
                })
                steps.append(.wait(forDuration: 0.045))
            }
            node.run(.sequence(steps + [.scaleY(to: 0, duration: 0.05), .removeFromParent()]))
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
