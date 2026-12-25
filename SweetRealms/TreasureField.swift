import SpriteKit
import UIKit

/// Gems and coins filmed in Blender as they turn. Every frame is a lit photograph of a solid
/// stone, so facets flash as it tumbles. Both faces are alike: half a turn is a seamless loop.
enum TreasureFilm: String, CaseIterable {
    case ruby = "Ruby", sapphire = "Sapphire", emerald = "Emerald", citrine = "Citrine", amethyst = "Amethyst", pearl = "Pearl", coin = "Coin"

    static let length = 20
    static let gems: [TreasureFilm] = [.ruby, .sapphire, .emerald, .citrine, .amethyst, .pearl]
    @MainActor var frames: [SKTexture] { (0..<Self.length).map { SKTexture(imageNamed: "Turn\(rawValue)" + ($0 < 10 ? "0" : "") + "\($0)") } }
}

/// Solid treasure in the air: thrown, tumbling, bouncing on ledges and on each other, flying
/// past the camera, or drawn home to a counter. It owns its nodes and frees them when they leave.
@MainActor
final class TreasureField {
    private struct Piece {
        let node: SKSpriteNode
        let film: TreasureFilm
        let id: Int
        var phase: CGFloat
        var turning: CGFloat
        var shown = -1
        var age = 0.0
        /// Seconds after which it is drawn to `home`; nil for treasure that simply falls away.
        var leavesAt: Double?
        var trail: CGFloat = 0
        /// A soft shrink at the end of a life on the ground.
        var fades = 1.0
    }
    private struct Flyer { let node: SKSpriteNode; let film: TreasureFilm; var position: CGPoint; var velocity: CGVector; var depth: CGFloat; let approach: CGFloat; var phase: CGFloat; let size: CGFloat }

    static let capacity = 70
    let layer = SKNode()
    var physics = TreasurePhysics()
    /// Where collected coins go, and what happens when one arrives.
    var home: CGPoint?
    var onArrival: ((CGPoint) -> Void)?
    var onTrail: ((CGPoint, CGVector) -> Void)?
    /// How long treasure may lie still before it goes. Nil keeps it.
    var rests: Double?
    /// Below this it is gone.
    var bottom: CGFloat = -80
    private var pieces: [Piece] = []
    private var flyers: [Flyer] = []
    private var films: [TreasureFilm: [SKTexture]] = [:]
    private var serial = 0

    var count: Int { pieces.count + flyers.count }
    var isEmpty: Bool { pieces.isEmpty && flyers.isEmpty }

    func prepare() {
        guard films.isEmpty else { return }
        for film in TreasureFilm.allCases { films[film] = film.frames }
        SKTexture.preload(films.values.flatMap { $0 }) {}
    }

    func clear() {
        pieces.forEach { $0.node.removeFromParent() }
        flyers.forEach { $0.node.removeFromParent() }
        pieces = []; flyers = []
        physics.bodies = []
    }

    /// Throws one piece. `spin` is in half turns a second.
    func toss(_ film: TreasureFilm, from point: CGPoint, velocity: CGVector, radius: CGFloat, spin: CGFloat, collectedAfter: Double? = nil) {
        guard count < Self.capacity, let texture = films[film]?.first else { return }
        let node = SKSpriteNode(texture: texture)
        node.size = CGSize(width: radius * 2.36, height: radius * 2.36)
        node.position = point
        node.zPosition = CGFloat(serial % 20) * 0.1
        layer.addChild(node)
        serial += 1
        pieces.append(Piece(node: node, film: film, id: serial, phase: CGFloat(serial * 7 % 20), turning: spin, leavesAt: collectedAfter))
        physics.bodies.append(.init(position: point, velocity: velocity, radius: radius, angle: CGFloat(serial % 13) - 6, spin: spin * 1.4))
    }

    /// One stone thrown at the viewer. It grows as it nears and leaves past the edge of the screen.
    func hurl(_ film: TreasureFilm, from point: CGPoint, velocity: CGVector, size: CGFloat) {
        guard count < Self.capacity, let texture = films[film]?.first else { return }
        let node = SKSpriteNode(texture: texture)
        node.zPosition = 60
        layer.addChild(node)
        serial += 1
        flyers.append(Flyer(node: node, film: film, position: point, velocity: velocity, depth: 0, approach: 0.85, phase: CGFloat(serial % 20), size: size))
        show(flyer: flyers.count - 1)
    }

    func advance(_ dt: CGFloat) {
        guard dt > 0 else { return }
        physics.advance(dt)
        for index in pieces.indices { step(index, dt) }
        for index in flyers.indices {
            flyers[index].depth += flyers[index].approach * dt
            flyers[index].velocity.dy -= physics.gravity * 0.42 * dt
            flyers[index].position.x += flyers[index].velocity.dx * dt
            flyers[index].position.y += flyers[index].velocity.dy * dt
            flyers[index].phase += dt * 26
            show(flyer: index)
        }
        reap()
    }

    private func step(_ index: Int, _ dt: CGFloat) {
        pieces[index].age += Double(dt)
        if let leaves = pieces[index].leavesAt, pieces[index].age >= leaves, let home {
            // A strong, steady pull with the sideways motion bled off: a clean arc into the counter.
            let body = physics.bodies[index], dx = home.x - body.position.x, dy = home.y - body.position.y, distance = max(1, hypot(dx, dy))
            let since = CGFloat(pieces[index].age - leaves), pull = min(1, since / 0.34), pace = (900 + 5_200 * since) * physics.gravity / 1_500 * 0.42
            let keep = exp(-9 * dt * pull)
            physics.bodies[index].velocity.dx = body.velocity.dx * keep + dx / distance * pace * (1 - keep)
            physics.bodies[index].velocity.dy = body.velocity.dy * keep + dy / distance * pace * (1 - keep) + physics.gravity * dt * pull
            physics.bodies[index].stillness = 0
            physics.bodies[index].isFree = true
            pieces[index].turning = 5
            pieces[index].trail += dt
            if pieces[index].trail > 0.028 { pieces[index].trail = 0; onTrail?(body.position, body.velocity) }
        }
        let body = physics.bodies[index]
        // On the ground a stone turns only while it still rolls.
        let resting = min(1, hypot(body.velocity.dx, body.velocity.dy) / 60)
        pieces[index].turning *= exp(-(body.isAsleep ? 30 : (1 - resting) * 6) * dt)
        pieces[index].phase += pieces[index].turning * CGFloat(TreasureFilm.length) * dt
        if body.isAsleep, let rests, pieces[index].age > rests { pieces[index].fades = max(0, pieces[index].fades - Double(dt) * 3) }
        let node = pieces[index].node, frame = Self.frame(pieces[index].phase)
        if frame != pieces[index].shown, let film = films[pieces[index].film] { pieces[index].shown = frame; node.texture = film[frame] }
        node.position = body.position
        node.zRotation = body.angle * 0.35
        node.setScale(CGFloat(pieces[index].fades) * min(1, 0.35 + CGFloat(pieces[index].age) * 6))
    }

    private static func frame(_ phase: CGFloat) -> Int {
        let length = TreasureFilm.length, index = Int(phase.rounded(.down)) % length
        return index < 0 ? index + length : index
    }

    private func show(flyer index: Int) {
        let flyer = flyers[index], near = 1 / max(0.16, 1 - flyer.depth), side = flyer.size * near
        flyer.node.texture = films[flyer.film]?[Self.frame(flyer.phase)]
        flyer.node.size = CGSize(width: side, height: side)
        flyer.node.position = flyer.position
        flyer.node.zRotation = flyer.phase * 0.05
        flyer.node.alpha = flyer.depth > 0.52 ? max(0, (0.68 - flyer.depth) / 0.16) : 1
    }

    private func reap() {
        for index in pieces.indices.reversed() {
            let body = physics.bodies[index]
            // Treasure on its way to the counter is never lost, wherever it fell.
            var gone = (body.position.y < bottom && pieces[index].leavesAt == nil) || pieces[index].fades <= 0
            if pieces[index].leavesAt != nil, let home, pieces[index].trail > 0 || pieces[index].age > 6, hypot(body.position.x - home.x, body.position.y - home.y) < body.radius + 14 {
                gone = true
                onArrival?(body.position)
            }
            guard gone else { continue }
            pieces[index].node.removeFromParent()
            pieces.remove(at: index)
            physics.bodies.remove(at: index)
        }
        for index in flyers.indices.reversed() where flyers[index].depth > 0.68 || flyers[index].position.y < bottom * 3 {
            flyers[index].node.removeFromParent()
            flyers.remove(at: index)
        }
    }
}
