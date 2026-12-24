import CoreGraphics
import SpriteKit
import UIKit

/// Solid matter: jewel fragments, sparks, fire, smoke, honey and leaves.
///
/// Every piece is an opaque sprite with its own mass-like behaviour — gravity, air
/// drag, spin, bounce and friction against the wooden frame. All sprites come from
/// one texture atlas and one fixed pool, so the whole field draws in a few batches
/// and a long chain never allocates.
@MainActor
final class DebrisField {
    static let capacity = 260

    enum Flight { case tumble, streak, puff, flutter, drip, drift }

    struct Material {
        var textures: [String]
        var flight = Flight.tumble
        /// Cells per second squared.
        var gravity: CGFloat = -36
        /// Fraction of speed lost to the air each second.
        var drag: CGFloat = 0.5
        var bounce: CGFloat = 0.46
        var spin: CGFloat = 13
        var life: ClosedRange<Double> = 0.75...1.25
        var level: CGFloat = 3
        /// Opacity at full strength; smoke lets a little of the board through.
        var body: CGFloat = 1
        /// Rendered volumes that burn, billow and tear apart over the piece's life.
        var film: [String] = []

        static func chunk(_ name: String) -> Material { Material(textures: ["Chunk\(name)1", "Chunk\(name)2"]) }
        static let opal = Material(textures: ["ChunkOpal1", "ChunkOpal2"], gravity: -26, drag: 0.9, bounce: 0.55, life: 0.9...1.5)
        static let ice = Material(textures: ["ChunkIce1", "ChunkIce2"], bounce: 0.38, life: 0.7...1.1)
        static let stone = Material(textures: ["ChunkStone1", "ChunkStone2"], gravity: -46, drag: 0.2, bounce: 0.22, spin: 8)
        static let splinter = Material(textures: ["ChunkWood1"], bounce: 0.3, spin: 18, life: 0.6...0.95)
        static let star = Material(textures: ["ChunkStar1"], gravity: -20, drag: 1.3, bounce: 0.5, spin: 9, life: 0.8...1.3, level: 5)
        static let honey = Material(textures: ["ChunkHoney1"], flight: .drip, gravity: -30, drag: 1.2, bounce: 0, spin: 0, life: 0.8...1.2)
        static let leaf = Material(textures: ["FXPetal"], flight: .flutter, gravity: -7, drag: 2.8, bounce: 0, spin: 5, life: 1.0...1.7)
        static let spark = Material(textures: ["SolidSpark"], flight: .streak, gravity: -16, drag: 2.6, bounce: 0.6, spin: 0, life: 0.22...0.50, level: 6)
        static let fire = Material(textures: [], flight: .puff, gravity: 5, drag: 5.5, bounce: 0, spin: 1.6, life: 0.34...0.56, level: 4, film: ["FireA", "FireB"])
        static let smoke = Material(textures: [], flight: .puff, gravity: 5, drag: 4.8, bounce: 0, spin: 1.0, life: 0.42...0.78, level: 2, body: 0.82, film: ["SmokeA", "SmokeB"])
        /// Heartlight plasma: white-hot, then orchid, then violet mist.
        static let magic = Material(textures: [], flight: .puff, gravity: 6, drag: 5, bounce: 0, spin: 1.2, life: 0.40...0.70, level: 4, film: ["MagicA", "MagicB"])
        /// Fairy dust: tiny lights that hang in the air and wander before going out.
        static let dust = Material(textures: ["FXSpark"], flight: .drift, gravity: -1.6, drag: 3.6, bounce: 0, spin: 2, life: 0.9...2.0, level: 7)
    }

    private struct Piece {
        var node: SKSpriteNode
        var material: Material
        var position: CGPoint
        var velocity: CGVector
        var angle: CGFloat, spin: CGFloat
        /// Tumbling pieces turn over in depth, which reads as a solid object.
        var flip: CGFloat, flipSpeed: CGFloat
        var size: CGFloat
        var age: Double, life: Double
        var stuck = false
        var film: [SKTexture] = []
        var shownFrame = -1
        var rest: CGSize
    }

    static let filmLength = 16
    /// Pink, honey, mint, sky and lilac: the colours of plain mist.
    private static let sugar: [UIColor] = [
        UIColor(red: 1, green: 0.62, blue: 0.84, alpha: 1), UIColor(red: 1, green: 0.84, blue: 0.52, alpha: 1), UIColor(red: 0.62, green: 0.98, blue: 0.78, alpha: 1),
        UIColor(red: 0.58, green: 0.86, blue: 1, alpha: 1), UIColor(red: 0.84, green: 0.66, blue: 1, alpha: 1)
    ]
    private var serial = 0
    private static var films: [String: [SKTexture]] = [:]

    private static func film(_ name: String) -> [SKTexture] {
        if let film = films[name] { return film }
        let film = (0..<filmLength).map { RealmArt.texture(name + ($0 < 10 ? "0" : "") + "\($0)") }
        films[name] = film
        return film
    }

    /// Loads every fragment and volume before the first effect needs one.
    static func prepare() {
        for name in ["FireA", "FireB", "SmokeA", "SmokeB", "MagicA", "MagicB"] { _ = film(name) }
        SKTexture.preload(films.values.flatMap { $0 }) {}
    }

    let layer = SKNode()
    private var pieces: [Piece] = []
    private var pool: [SKSpriteNode] = []
    private var pending: [(at: Double, fire: () -> Void)] = []
    private var clock = 0.0
    private(set) var frame = CGRect.zero
    private(set) var cell: CGFloat = 1
    var isEmpty: Bool { pieces.isEmpty && pending.isEmpty }
    var count: Int { pieces.count }

    func setBounds(_ rect: CGRect, cell: CGFloat) {
        frame = rect.insetBy(dx: -cell * 0.10, dy: -cell * 0.10)
        self.cell = max(1, cell)
    }

    func clear() {
        for piece in pieces { retire(piece.node) }
        pieces.removeAll(keepingCapacity: true)
        pending.removeAll()
    }

    /// Throws `count` pieces from `origin`. Speeds and sizes are in cells.
    func burst(_ material: Material, at origin: CGPoint, count: Int, speed: ClosedRange<CGFloat>, size: ClosedRange<CGFloat>,
               aim: CGFloat = 0, cone: CGFloat = .pi * 2, lift: CGFloat = 0, spread: CGFloat = 0,
               tint: UIColor? = nil, inherit: CGVector = CGVector(dx: 0, dy: 0), delay: Double = 0) {
        if delay > 0 {
            pending.append((clock + delay, { [weak self] in
                self?.burst(material, at: origin, count: count, speed: speed, size: size, aim: aim, cone: cone,
                            lift: lift, spread: spread, tint: tint, inherit: inherit)
            }))
            return
        }
        // When the field is nearly full, later bursts thin out instead of popping others away.
        let room = Self.capacity - pieces.count, wanted = PowerSaving.enabled ? (count + 1) / 2 : count
        let allowed = min(wanted, room > Self.capacity / 3 ? wanted : max(0, wanted / 2), max(0, room))
        serial &+= 1
        for index in 0..<max(0, allowed) {
            let film = material.film.randomElement().map(Self.film) ?? []
            let texture = film.first ?? RealmArt.texture(material.textures[Int.random(in: 0..<material.textures.count)])
            let node = pool.popLast() ?? SKSpriteNode()
            let even = cone >= .pi * 1.99 ? CGFloat(index) / CGFloat(allowed) * cone : CGFloat.random(in: -0.5...0.5) * cone
            let angle = aim + even + CGFloat.random(in: -0.35...0.35) * min(1, cone)
            let pace = CGFloat.random(in: speed) * cell, side = CGFloat.random(in: size) * cell
            let source = texture.size(), longest = max(source.width, source.height, 1)
            let rest = CGSize(width: side * source.width / longest, height: side * source.height / longest)
            node.texture = texture
            node.size = rest
            // Mist without a colour of its own takes one from the sweet shop, never grey.
            let hue = tint ?? (material.flight == .puff && material.level == 2 ? Self.sugar[(index + serial) % Self.sugar.count] : nil)
            node.color = hue ?? .white
            node.colorBlendFactor = hue == nil ? 0 : 1
            node.blendMode = material.flight == .drift ? .add : .alpha
            node.alpha = 1
            node.zPosition = material.level + CGFloat(index % 5) * 0.05
            let start = CGPoint(x: origin.x + CGFloat.random(in: -1...1) * spread * cell, y: origin.y + CGFloat.random(in: -1...1) * spread * cell)
            let velocity = CGVector(dx: cos(angle) * pace + inherit.dx * cell, dy: sin(angle) * pace + lift * cell + inherit.dy * cell)
            layer.addChild(node)
            var piece = Piece(node: node, material: material, position: start, velocity: velocity,
                              angle: CGFloat.random(in: 0...(.pi * 2)), spin: CGFloat.random(in: -1...1) * material.spin,
                              flip: CGFloat.random(in: 0...(.pi * 2)), flipSpeed: CGFloat.random(in: 5...13) * (material.flight == .tumble ? 1 : 0),
                              size: 1, age: 0, life: Double.random(in: material.life), rest: rest)
            piece.film = film
            if material.flight == .puff { piece.angle = CGFloat.random(in: -0.9...0.9) }
            show(&piece)
            pieces.append(piece)
        }
    }

    func advance(_ elapsed: Double) {
        let dt = min(max(0, elapsed), 1 / 20)
        clock += dt
        if !pending.isEmpty {
            let due = pending.filter { $0.at <= clock }
            if !due.isEmpty { pending.removeAll { $0.at <= clock }; due.forEach { $0.fire() } }
        }
        guard !pieces.isEmpty, dt > 0 else { return }
        var kept = 0
        for index in pieces.indices {
            var piece = pieces[index]
            piece.age += dt
            guard piece.age < piece.life else { retire(piece.node); continue }
            move(&piece, CGFloat(dt))
            show(&piece)
            pieces[kept] = piece
            kept += 1
        }
        pieces.removeLast(pieces.count - kept)
    }

    private func move(_ piece: inout Piece, _ dt: CGFloat) {
        guard !piece.stuck else { return }
        let material = piece.material
        piece.velocity.dy += material.gravity * cell * dt
        let keep = exp(-material.drag * dt)
        piece.velocity.dx *= keep
        piece.velocity.dy *= keep
        if material.flight == .drift {
            piece.velocity.dx += sin(CGFloat(piece.age) * 3.1 + piece.flip * 5) * cell * 5 * dt
            piece.velocity.dy += cos(CGFloat(piece.age) * 2.3 + piece.flip * 3) * cell * 4 * dt
        }
        if material.flight == .flutter {
            // Leaves slide from side to side as they come down.
            piece.velocity.dx += sin(CGFloat(piece.age) * 7 + piece.flip) * cell * 16 * dt
        }
        piece.position.x += piece.velocity.dx * dt
        piece.position.y += piece.velocity.dy * dt
        piece.angle += piece.spin * dt
        piece.flip += piece.flipSpeed * dt
        guard material.flight != .puff, material.flight != .drift, frame.width > 0 else { return }
        let radius = piece.rest.height * 0.32
        if piece.position.x < frame.minX + radius, piece.velocity.dx < 0 { piece.position.x = frame.minX + radius; rebound(&piece, sideways: true) }
        if piece.position.x > frame.maxX - radius, piece.velocity.dx > 0 { piece.position.x = frame.maxX - radius; rebound(&piece, sideways: true) }
        if piece.position.y < frame.minY + radius, piece.velocity.dy < 0 {
            piece.position.y = frame.minY + radius
            if material.flight == .drip || material.flight == .flutter { piece.stuck = true } else { rebound(&piece, sideways: false) }
        }
    }

    private func rebound(_ piece: inout Piece, sideways: Bool) {
        let bounce = piece.material.bounce
        if sideways {
            piece.velocity.dx *= -bounce
            piece.velocity.dy *= 0.86
        } else {
            piece.velocity.dy *= -bounce
            piece.velocity.dx *= 0.78
            if abs(piece.velocity.dy) < cell * 1.4 { piece.velocity.dy = 0; piece.flipSpeed *= 0.4 }
        }
        // Grazing the wood trades sliding speed for spin.
        piece.spin = piece.spin * 0.6 - piece.velocity.dx / cell * 0.7
        piece.flipSpeed *= 0.75
    }

    private func show(_ piece: inout Piece) {
        let node = piece.node, progress = CGFloat(piece.age / piece.life)
        node.position = piece.position
        // Solid things do not fade like light: they shrink away at the very end.
        let leaving = progress > 0.72 ? max(0, 1 - (progress - 0.72) / 0.28) : 1
        switch piece.material.flight {
        case .tumble:
            let arriving = min(1, CGFloat(piece.age) / 0.05)
            let scale = (0.4 + 0.6 * arriving) * leaving
            node.xScale = scale * (0.42 + 0.58 * abs(cos(piece.flip)))
            node.yScale = scale
            node.zRotation = piece.angle
        case .streak:
            let pace = hypot(piece.velocity.dx, piece.velocity.dy) / cell
            node.zRotation = atan2(piece.velocity.dy, piece.velocity.dx)
            node.xScale = max(0.25, min(2.2, pace / 7)) * leaving
            node.yScale = leaving
        case .puff:
            let shown = min(Self.filmLength - 1, Int(progress * CGFloat(Self.filmLength)))
            if shown != piece.shownFrame, !piece.film.isEmpty { piece.shownFrame = shown; node.texture = piece.film[shown] }
            node.setScale(0.80 + 0.40 * sqrt(progress))
            node.zRotation = piece.angle
            node.alpha = (progress > 0.7 ? (1 - progress) / 0.3 : 1) * piece.material.body
        case .drift:
            let twinkle = 0.55 + 0.45 * sin(CGFloat(piece.age) * 17 + piece.flip * 9)
            node.setScale(max(0.001, twinkle * min(1, CGFloat(piece.age) / 0.12) * leaving))
            node.zRotation = piece.angle
        case .flutter:
            node.xScale = (0.35 + 0.65 * abs(cos(CGFloat(piece.age) * 6 + piece.flip))) * leaving
            node.yScale = leaving
            node.zRotation = piece.angle
        case .drip:
            if piece.stuck {
                node.xScale = 1.35 * leaving
                node.yScale = 0.5 * leaving
                node.zRotation = 0
            } else {
                node.zRotation = atan2(piece.velocity.dy, piece.velocity.dx) + .pi / 2
                node.yScale = min(1.5, 0.8 + hypot(piece.velocity.dx, piece.velocity.dy) / cell * 0.05)
                node.xScale = 2 - node.yScale
            }
        }
    }

    private func retire(_ node: SKSpriteNode) {
        node.removeFromParent()
        if pool.count < Self.capacity { pool.append(node) }
    }
}
