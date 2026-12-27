import GameCore
import SpriteKit

/// The magic of the board, told in light and cut stones: how a jewel vanishes, how the open cells wait, how new jewels pour
/// in, and what gathers round a power gem before it goes off. The stones are simulated (`JewelSwarm`).
/// It has its own layers and only listens to the plan of the effects that were there before; it changes none of them.
@MainActor
final class PowerBloom {
    /// Cut stones: they fly, bounce on the frame, turn in the light and settle.
    static let jewels: [DebrisField.Material] = (1...7).map { DebrisField.Material(textures: ["FXJewel\($0)"], gravity: -26, drag: 0.6, bounce: 0.55, spin: 11, life: 0.9...1.6, level: 2) }
    /// The colour of a jewel, as a place in the row of cut stones: ruby, orange, gold, green, blue, violet, teal.
    static func hue(of kind: GemKind) -> Int {
        switch kind.artName {
        case let name where name.contains("Ruby"): return 0
        case let name where name.contains("Citrine"): return 2
        case let name where name.contains("Emerald"): return 3
        case let name where name.contains("Sapphire"): return 4
        case let name where name.contains("Amethyst"): return 5
        default: return 6
        }
    }

    private let under = SKNode(), over = SKNode(), swarm = JewelSwarm()
    let flow = LightFlow()
    private var tails: [GemIdentity: SKSpriteNode] = [:], spareTails: [SKSpriteNode] = [], falling = Set<GemIdentity>()
    var isCalm = false

    /// A cell that is about to be cleared.
    struct Cell { let at: CGPoint, tint: UIColor, hit: TimeInterval, falls: TimeInterval }

    func attach(to scene: SKScene) {
        under.zPosition = -0.4
        over.zPosition = 22.6
        swarm.back.zPosition = 19.6
        swarm.front.zPosition = 24.6
        flow.back.zPosition = -0.3
        flow.front.zPosition = 25.2
        for node in [under, over, swarm.back, swarm.front, flow.back, flow.front] where node.parent !== scene {
            node.removeFromParent()
            scene.addChild(node)
        }
    }
    func clear() {
        for node in [under, over] { node.removeAllChildren(); node.removeAllActions() }
        swarm.clear()
        flow.clear()
        tails.removeAll()
        spareTails.removeAll()
        falling.removeAll()
    }
    func setBounds(_ frame: CGRect, cell: CGFloat) { swarm.setBounds(frame, cell: cell); flow.setBounds(frame, cell: cell); flow.isCalm = isCalm }
    func advance(_ elapsed: TimeInterval) { swarm.advance(elapsed); flow.advance(elapsed) }

    private func sprite(_ art: String, _ size: CGSize, tint: UIColor? = nil, adds: Bool = false) -> SKSpriteNode {
        let node = SKSpriteNode(texture: RealmArt.texture(art), size: size)
        if let tint { node.color = tint; node.colorBlendFactor = 1 }
        node.blendMode = adds ? .add : .alpha
        node.alpha = 0
        return node
    }
    private func eased(_ action: SKAction, _ mode: SKActionTimingMode = .easeOut) -> SKAction { action.timingMode = mode; return action }

    // MARK: The board tells what happens

    /// First the cell lights up, then it is hit, then it stays open and lit until something falls into it.
    func tell(_ cells: [Cell], isPowered: Bool, board: BoardVFX.Board) {
        guard !isCalm else { return }
        let warning = isPowered ? 0.26 : 0.10, side = board.cell * 1.04
        for cell in cells {
            let tile = sprite("BloomCell", CGSize(width: side, height: side), tint: cell.tint, adds: true)
            tile.position = cell.at
            tile.setScale(0.70)
            under.addChild(tile)
            let lead = min(warning, max(0.05, cell.hit)), open = max(0.05, cell.falls - cell.hit - 0.10)
            tile.run(.sequence([
                .wait(forDuration: max(0, cell.hit - lead)),
                .group([.fadeAlpha(to: isPowered ? 1 : 0.7, duration: lead * 0.7), eased(.scale(to: 1.0, duration: lead * 0.7))]), .wait(forDuration: lead * 0.3),
                .group([eased(.scale(to: 1.10, duration: 0.05)), .fadeAlpha(to: 1, duration: 0.05)]),
                .group([.scale(to: 0.94, duration: 0.12), .fadeAlpha(to: isPowered ? 0.62 : 0.40, duration: 0.12)]),
                .wait(forDuration: open), .group([.fadeOut(withDuration: 0.24), .scale(to: 0.80, duration: 0.24)]), .removeFromParent()
            ]))
            // The blow itself: white for the blink of an eye.
            guard !isPowered, cells.count <= 12 else { continue }
            let flash = sprite("MagicFlare", CGSize(width: side * 1.5, height: side * 1.5), adds: true)
            flash.position = cell.at
            flash.setScale(0.4)
            over.addChild(flash)
            flash.run(.sequence([.wait(forDuration: max(0, cell.hit - 0.02)), .fadeAlpha(to: 0.9, duration: 0.02), .group([eased(.scale(to: 1.1, duration: 0.18)), .fadeOut(withDuration: 0.18), .rotate(byAngle: 0.6, duration: 0.18)]), .removeFromParent()]))
        }
    }

    /// Light runs down a column ahead of the new jewels, as far as the lowest open cell.
    func pour(into columns: [(x: CGFloat, low: CGFloat, time: TimeInterval)], board: BoardVFX.Board) {
        guard !isCalm else { return }
        for column in columns {
            let top = board.rect.maxY, long = max(board.cell * 2, (top - column.low) * 0.75), way = 0.24 + 0.02 * Double((top - column.low) / board.cell)
            let trail = sprite("BloomFall", CGSize(width: board.cell * 0.95, height: long), tint: UIColor(red: 1, green: 0.90, blue: 0.62, alpha: 1), adds: true)
            trail.anchorPoint = CGPoint(x: 0.5, y: 0)
            trail.position = CGPoint(x: column.x, y: top - board.cell * 0.4)
            trail.zPosition = -1
            trail.yScale = 0.2
            over.addChild(trail)
            trail.run(.sequence([.wait(forDuration: column.time), .group([.fadeAlpha(to: 0.75, duration: 0.06), eased(.move(to: CGPoint(x: column.x, y: column.low - board.cell * 0.4), duration: way), .easeIn), .scaleY(to: 1, duration: way * 0.7)]),
                                 .group([.fadeOut(withDuration: 0.20), .scaleX(to: 0.4, duration: 0.20)]), .removeFromParent()]))
        }
    }
    /// A jewel has come to rest.
    func touch(at place: CGPoint, board: BoardVFX.Board) {
        guard !isCalm, over.children.count < 110 else { return }
        swarm.shove(at: place, push: 5, reach: 1.1)
        let glint = sprite("MagicFlare", CGSize(width: board.cell, height: board.cell), adds: true)
        glint.position = place
        glint.setScale(0.2)
        over.addChild(glint)
        glint.run(.sequence([.group([.fadeAlpha(to: 0.8, duration: 0.05), eased(.scale(to: 0.75, duration: 0.10))]), .group([.fadeOut(withDuration: 0.16), .rotate(byAngle: 0.8, duration: 0.16)]), .removeFromParent()]))
    }

    // MARK: A jewel vanishes

    /// The jewel fills with light, a glowing copy of its own shape springs open, and it comes apart into motes that spiral
    /// away and small cut stones that fall. `from` is what struck it.
    func vanish(_ kind: GemKind, at place: CGPoint, scale: CGFloat, turn: CGFloat, from source: CGPoint?, crowd: Int, board: BoardVFX.Board) {
        guard !isCalm else { return }
        let hue = Self.hue(of: kind), side = board.cell * 0.90 * max(0.5, scale), isRare = crowd <= 9
        for index in 0..<(crowd > 24 ? 1 : 2) {
            // First the bright body, then its echo, wider and softer.
            let ghost = sprite(kind.artName, CGSize(width: side, height: side), adds: true)
            ghost.position = place
            ghost.zRotation = turn
            ghost.zPosition = 1
            over.addChild(ghost)
            let opens = index == 0 ? 1.42 : 1.95, lasts = index == 0 ? 0.24 : 0.36
            ghost.run(.sequence([.group([.fadeAlpha(to: (index == 0 ? 0.9 : 0.5) * (crowd > 9 ? 0.6 : 1), duration: 0.02), eased(.scale(to: opens, duration: lasts)), .sequence([.wait(forDuration: lasts * 0.35), .fadeOut(withDuration: lasts * 0.65)])]), .removeFromParent()]))
        }
        // A pop of pure colour behind it, and a cross of light.
        let bloom = sprite("FXGlow", CGSize(width: board.cell * 2.3, height: board.cell * 2.3), tint: JewelSwarm.hues[hue], adds: true)
        bloom.position = place
        bloom.setScale(0.35)
        over.addChild(bloom)
        bloom.run(.sequence([.group([.fadeAlpha(to: isRare ? 0.95 : 0.6, duration: 0.03), eased(.scale(to: 1, duration: 0.16))]), .group([.fadeOut(withDuration: 0.24), .scale(to: 0.7, duration: 0.24)]), .removeFromParent()]))
        if isRare {
            let star = sprite("MagicFlare", CGSize(width: board.cell * 1.9, height: board.cell * 1.9), adds: true)
            star.position = place
            star.setScale(0.3)
            star.zRotation = .random(in: -0.4...0.4)
            over.addChild(star)
            star.run(.sequence([.group([.fadeAlpha(to: 0.95, duration: 0.03), eased(.scale(to: 1, duration: 0.10))]), .group([.fadeOut(withDuration: 0.20), .rotate(byAngle: 0.7, duration: 0.20), .scale(to: 0.5, duration: 0.20)]), .removeFromParent()]))
        }
        swarm.shed(hue: hue, at: place, from: source, stones: crowd > 24 ? 1 : crowd > 10 ? 2 : 3, lights: crowd > 24 ? 2 : crowd > 10 ? 4 : 7, embers: crowd > 24 ? 0 : 2)
    }

    // MARK: Jewels fall

    /// Light of a jewel that vanished goes up its column and arrives as the column begins to pour: the old becomes the new.
    func rise(_ kind: GemKind, from place: CGPoint, at time: TimeInterval, pours: TimeInterval, crowd: Int, board: BoardVFX.Board) {
        guard !isCalm else { return }
        let top = CGPoint(x: place.x, y: board.rect.maxY - board.cell * 0.10), way = Double((top.y - place.y) / board.cell)
        swarm.send(hue: Self.hue(of: kind), from: place, to: top, start: time + 0.04, arrives: max(pours + 0.08, time + 0.22 + way * 0.022), count: crowd > 24 ? 1 : crowd > 10 ? 2 : 3)
    }

    /// Every falling jewel pulls a tail of light in its own colour. Called once a frame for each one that moves.
    func fall(_ identity: GemIdentity, kind: GemKind, at place: CGPoint, speed: CGFloat, board: BoardVFX.Board) {
        guard !isCalm, speed > 3.2 else { return }
        falling.insert(identity)
        let tail: SKSpriteNode
        if let known = tails[identity] { tail = known } else {
            tail = spareTails.popLast() ?? { let made = SKSpriteNode(texture: RealmArt.texture("BloomFall")); made.blendMode = .add; made.colorBlendFactor = 1; made.anchorPoint = CGPoint(x: 0.5, y: 0); under.addChild(made); return made }()
            tail.color = JewelSwarm.hues[Self.hue(of: kind)]
            tail.alpha = 0
            tail.isHidden = false
            tails[identity] = tail
        }
        let long = min(2.3, speed * 0.13) * board.cell
        tail.size = CGSize(width: board.cell * 0.82, height: min(long, max(board.cell * 0.2, board.rect.maxY - place.y)))
        tail.position = place
        tail.alpha += (min(0.62, (speed - 3.2) * 0.07) - tail.alpha) * 0.35
    }
    /// Jewels that stopped lose their tail.
    func settleTails() {
        guard !tails.isEmpty else { return }
        for (identity, tail) in tails where !falling.contains(identity) {
            tail.alpha -= 0.09
            tail.size.width *= 0.90
            if tail.alpha <= 0.02 { tail.isHidden = true; tails[identity] = nil; spareTails.append(tail) }
        }
        falling.removeAll(keepingCapacity: true)
    }

    // MARK: Power gems

    /// How long a power gem gathers before it goes off, after the effects that were there before.
    private static func gathers(_ power: GemPower) -> TimeInterval {
        switch power {
        case .none: return 0
        case .row, .column: return 0.30
        case .bomb: return 0.46
        case .star, .swirl, .prism: return 0.42
        case .butterfly: return 0.14
        case .heartlight: return 1.08
        }
    }

    /// Cut stones and light run round the gem on three tilted rings, closer and faster, until it lets them go. What they
    /// draw then is its own: a beam, a round blast, a star, a whirl, wings or a heart. `goals` are the jewels it chose.
    func fire(_ power: GemPower, at place: CGPoint, start: TimeInterval, order: Int, goals: [(at: CGPoint, time: TimeInterval)], board: BoardVFX.Board) {
        guard !isCalm, power != .none else { return }
        let cell = board.cell, wait = Self.gathers(power), bang = start + wait, begin = bang - min(0.46, max(0.14, wait)), many = order == 0 ? 1.0 : order < 4 ? 0.6 : 0.3
        func crowd(_ shape: SwarmShape, _ hues: [Int], _ stones: Double, _ lights: Double, embers: Double = 0, hang: Double = 0.20, goals: [(at: CGPoint, time: TimeInterval)] = []) {
            swarm.gather(at: place, start: begin, bang: bang, shape: shape, hues: hues, stones: Int(stones * many), lights: Int(lights * many), embers: Int(embers * many), hang: hang, goals: goals)
        }
        let left = Double((place.x - board.rect.minX) / cell), right = Double((board.rect.maxX - place.x) / cell), down = Double((place.y - board.rect.minY) / cell), up = Double((board.rect.maxY - place.y) / cell)
        switch power {
        case .none: break
        case .row: crowd(.beam(left: left, right: right, isUpright: false), [5, 2, 0, 2], 26, 44)
        case .column: crowd(.beam(left: down, right: up, isUpright: true), [4, 2, 6, 2], 26, 44)
        case .bomb: crowd(.ring(2.5), [0, 1, 2], 30, 36, embers: 16)
        case .star: crowd(.star(3.3), [0, 1, 2, 3, 6, 4, 5], 40, 50, hang: 0.30)
        case .swirl: crowd(.spiral(3.6), [0, 1, 2, 3, 6, 4, 5], 42, 54, hang: 0.26)
        case .prism: crowd(.ring(2.7), [0, 1, 2, 3, 6, 4, 5], 34, 44, goals: goals)
        case .butterfly: crowd(.wings(1.9), [6, 5, 2], 8, 22, embers: 10)
        case .heartlight: crowd(.heart(2.9), [0, 5, 0, 2], 40, 50, embers: 24, hang: 0.42)
        }
        guard order < 4 else { return }
        // The white heart of it.
        let core = sprite("MagicFlare", CGSize(width: cell * 4.2, height: cell * 4.2), adds: true)
        core.position = place
        core.setScale(0.3)
        over.addChild(core)
        core.run(.sequence([.wait(forDuration: bang), .group([.fadeAlpha(to: 0.8, duration: 0.03), eased(.scale(to: 1, duration: 0.10))]), .group([.fadeOut(withDuration: 0.16), .scale(to: 0.6, duration: 0.26)]), .removeFromParent()]))
    }

    /// Two power gems swapped together: their stones circle the emblem, then draw what the pair does.
    func combine(_ combo: PowerCombo, at place: CGPoint, board: BoardVFX.Board) {
        guard !isCalm else { return }
        if combo == .colorStorm {
            swarm.gather(at: place, start: 0, bang: 0.66, shape: .spiral(4.4), hues: [0, 1, 2, 3, 6, 4, 5], stones: 46, lights: 74, wide: 4.6, tight: 2.6, isFlat: true, hang: 0.30)
        } else {
            swarm.gather(at: place, start: 0, bang: 0.62, shape: .cross(4.2), hues: [2, 0, 2, 5], stones: 44, lights: 60, wide: 2.9, tight: 2.0, hang: 0.24)
        }
    }

    /// Prismatic Surge: crystals shoot up in a fountain, again and again, and rain down.
    func surge(delay: TimeInterval, board: BoardVFX.Board) {
        guard !isCalm else { return }
        let foot = CGPoint(x: board.middle.x, y: board.middle.y - board.cell * 1.9)
        for spout in 0..<4 {
            let bang = delay + 0.20 + Double(spout) * 0.20
            swarm.gather(at: foot, start: bang - 0.22, bang: bang, shape: .fountain(5.4), hues: [5, 0, 1, 2, 3, 6, 4], stones: 15, lights: 20, embers: 6, wide: 1.9, tight: 1.1, hang: 0.10)
        }
    }
    /// Heartlight Overdrive: a great heart of stones and flame that beats three times.
    func overdrive(delay: TimeInterval, tier: Int, board: BoardVFX.Board) {
        guard !isCalm else { return }
        swarm.gather(at: board.middle, start: max(0, delay - 0.40), bang: delay, shape: .heart(3.5), hues: [0, 5, 0, 2], stones: 48, lights: 60, embers: 40, wide: 3.4, tight: 1.3, hang: 0.50)
        for beat in [0.42, 0.70] { swarm.shove(at: board.middle, push: 14, reach: 4.5, after: delay + beat) }
    }
}
