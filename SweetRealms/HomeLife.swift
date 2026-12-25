import SpriteKit
import SwiftUI

/// Sparks and drops that obey forces: weight, air and wind. No SpriteKit in here, so it can be tested by itself.
/// The room is fixed when it is made. When it is full, the oldest drop makes way.
struct DropField {
    struct Drop {
        var position = CGPoint.zero
        var velocity = CGVector(dx: 0, dy: 0)
        var age: CGFloat = 1
        var life: CGFloat = 0
        var size: CGFloat = 0
        /// How strongly the drop is pulled down, in points per second squared.
        var weight: CGFloat = 0
        /// How much of its speed the air takes each second.
        var drag: CGFloat = 0
        var tint = 0
        var isAlive: Bool { age < life }
        /// Bright at first, gone at the end.
        var glow: CGFloat { isAlive ? min(1, (1 - age / life) * 1.6) : 0 }
    }

    private(set) var drops: [Drop]
    private var next = 0
    /// Air that moves sideways.
    var wind: CGFloat = 0
    var alive: Int { drops.reduce(0) { $0 + ($1.isAlive ? 1 : 0) } }

    init(room: Int) { drops = Array(repeating: Drop(), count: max(1, room)) }

    mutating func add(_ drop: Drop) {
        drops[next] = drop
        next = (next + 1) % drops.count
    }

    mutating func advance(_ step: CGFloat) {
        guard step > 0 else { return }
        for index in drops.indices where drops[index].isAlive {
            let keep = max(0, 1 - drops[index].drag * step)
            drops[index].velocity.dx = drops[index].velocity.dx * keep + wind * step
            drops[index].velocity.dy = drops[index].velocity.dy * keep - drops[index].weight * step
            drops[index].position.x += drops[index].velocity.dx * step
            drops[index].position.y += drops[index].velocity.dy * step
            drops[index].age += step
        }
    }
}

/// The living picture behind Home. The falls run and the lake glitters in a shader; spray, embers and fireworks are
/// `DropField`; the small island floats, clouds pass and butterflies go about. Places are on the painting, 783 x 1700.
final class HomeLifeScene: SKScene {
    static let art = CGSize(width: 783, height: 1_700)
    var isCalm = false

    private let world = SKNode()
    private let painting = SKSpriteNode(texture: SKTexture(imageNamed: "HomeScene"))
    private let waterClock = SKUniform(name: "u_clock", float: 0)
    private var island: SKNode?
    private var clouds: [(node: SKSpriteNode, pace: CGFloat)] = []
    private var butterflies: [(node: SKNode, home: CGPoint, phase: CGFloat, fright: CGVector)] = []
    private var spray = DropField(room: 72), fire = DropField(room: 84)
    private var sprayNodes: [SKSpriteNode] = [], fireNodes: [SKSpriteNode] = []
    private var elapsed: CGFloat = 0, last: TimeInterval?, nextRocket: CGFloat = 1.6, sprayDue: CGFloat = 0, shots = 0
    private var rocket: (node: SKSpriteNode, velocity: CGVector, fuse: CGFloat, tint: Int)?
    private var isBuilt = false
    private var seed: UInt64 = 0x5EED

    /// Where water meets water: the middle, how wide it lands, and its share of the spray.
    private static let landings: [(x: CGFloat, y: CGFloat, wide: CGFloat, share: CGFloat)] = [(536, 1_036, 74, 0.52), (366, 1_000, 34, 0.24), (468, 876, 32, 0.14), (510, 880, 28, 0.10)]
    private static let towers: [CGPoint] = [CGPoint(x: 434, y: 640), CGPoint(x: 357, y: 656), CGPoint(x: 550, y: 678), CGPoint(x: 300, y: 686)]
    static let tints: [UIColor] = [UIColor(red: 1, green: 0.82, blue: 0.30, alpha: 1), UIColor(red: 1, green: 0.42, blue: 0.80, alpha: 1), UIColor(red: 0.42, green: 0.90, blue: 1, alpha: 1),
                                   UIColor(red: 0.74, green: 0.52, blue: 1, alpha: 1), UIColor(red: 0.62, green: 1, blue: 0.56, alpha: 1)]

    /// Mask channels: red = falling water, green = the lake.
    static let waterSource = """
    void main() {
        vec2 uv = v_tex_coord;
        vec4 mask = texture2D(u_mask, uv);
        float t = u_clock;
        vec4 still = texture2D(u_texture, uv);
        float a = fract(t * 0.55);
        float b = fract(t * 0.55 + 0.5);
        float sway = sin(uv.y * 260.0 + t * 5.0) * 0.0011;
        vec4 one = texture2D(u_texture, uv + vec2(sway, (a - 0.5) * 0.030) * mask.r);
        vec4 two = texture2D(u_texture, uv + vec2(-sway, (b - 0.5) * 0.030) * mask.r);
        vec3 falls = mix(one.rgb, two.rgb, abs(1.0 - 2.0 * a));
        float thread = sin(uv.x * 900.0) * 0.5 + sin(uv.x * 383.0) * 0.5;
        float run = sin((uv.y * 34.0 + t * 3.1 + thread * 2.6)) * 0.5 + 0.5;
        falls += vec3(0.62, 0.86, 1.0) * run * run * run * run * run * run * 0.34;
        float wave = sin(uv.y * 330.0 + t * 2.1) + sin(uv.y * 171.0 - t * 1.3);
        vec4 pool = texture2D(u_texture, uv + vec2(wave * 0.0021, sin(uv.x * 95.0 + t * 1.7) * 0.0008) * mask.g);
        vec2 grid = uv * vec2(66.0, 220.0);
        vec2 cell = floor(grid);
        float chance = fract(sin(dot(cell, vec2(41.31, 289.17))) * 43758.5453);
        vec2 off = fract(grid) - vec2(0.3 + 0.4 * chance, 0.3 + 0.4 * fract(chance * 7.7));
        float spark = 1.0 - smoothstep(0.0, 0.34, length(off * vec2(0.55, 1.5)));
        float blink = max(0.0, sin(t * (1.1 + 2.0 * chance) + chance * 40.0));
        float glitter = step(0.58, chance) * spark * blink * blink * blink;
        vec3 lake = pool.rgb + vec3(0.90, 1.0, 1.0) * glitter * 0.85;
        vec3 color = mix(still.rgb, falls, mask.r);
        color = mix(color, lake, mask.g);
        gl_FragColor = vec4(color, 1.0) * v_color_mix.a;
    }
    """

    override func didMove(to view: SKView) { build() }
    override func didChangeSize(_ oldSize: CGSize) { layout() }

    private func build() {
        guard !isBuilt else { return }
        isBuilt = true
        backgroundColor = UIColor(red: 0.10, green: 0.17, blue: 0.40, alpha: 1)
        addChild(world)
        painting.size = Self.art
        painting.anchorPoint = CGPoint(x: 0, y: 1)
        if !isCalm {
            let shader = SKShader(source: Self.waterSource)
            shader.uniforms = [SKUniform(name: "u_mask", texture: RealmArt.texture("HomeWater")), waterClock]
            painting.shader = shader
        }
        world.addChild(painting)
        buildSky()
        buildIsland()
        guard !isCalm else { return layout() }
        buildButterflies()
        sprayNodes = lights(spray.drops.count, over: 5)
        fireNodes = lights(fire.drops.count, over: 7)
        layout()
    }

    /// Light that turns behind the towers, and clouds that pass above them.
    private func buildSky() {
        let rays = SKSpriteNode(texture: RealmArt.texture("FXRays"))
        rays.size = CGSize(width: 900, height: 900)
        rays.position = spot(434, 690)
        rays.color = UIColor(red: 1, green: 0.90, blue: 0.66, alpha: 1)
        rays.colorBlendFactor = 0.6
        rays.blendMode = .add
        rays.alpha = 0.15
        rays.zPosition = 1
        world.addChild(rays)
        for (index, place) in [(x: 90, y: 330, wide: 420, pace: 7), (x: 520, y: 455, wide: 330, pace: 11), (x: 700, y: 250, wide: 470, pace: 5)].enumerated() {
            let cloud = SKSpriteNode(texture: RealmArt.texture("WorldCloud\(index + 1)"))
            let ratio = cloud.size.width > 0 ? cloud.size.height / cloud.size.width : 0.35
            cloud.size = CGSize(width: CGFloat(place.wide), height: CGFloat(place.wide) * ratio)
            cloud.position = spot(CGFloat(place.x), CGFloat(place.y))
            cloud.alpha = 0.24
            cloud.zPosition = 2
            world.addChild(cloud)
            clouds.append((cloud, CGFloat(place.pace)))
        }
        guard !isCalm else { return }
        rays.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: 90)))
    }

    private func buildIsland() {
        let node = SKNode()
        node.position = spot(188, 686)
        node.zPosition = 3
        let glow = SKSpriteNode(texture: RealmArt.texture("FXGlow"))
        glow.size = CGSize(width: 230, height: 190)
        glow.color = UIColor(red: 0.78, green: 0.62, blue: 1, alpha: 1)
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.alpha = 0.30
        node.addChild(glow)
        let rock = SKSpriteNode(texture: SKTexture(imageNamed: "HomeIsland"))
        rock.size = CGSize(width: 140.4, height: 134)
        node.addChild(rock)
        world.addChild(node)
        island = node
    }

    private func buildButterflies() {
        for (index, home) in [CGPoint(x: 420, y: 985), CGPoint(x: 330, y: 1_030), CGPoint(x: 640, y: 830), CGPoint(x: 250, y: 780)].enumerated() {
            let node = RealmArt.butterfly(tint: Self.tints[(index + 1) % Self.tints.count], loop: CGSize(width: 1, height: 1), duration: 9, motion: true)
            node.setScale(1.5)
            node.zPosition = 6
            world.addChild(node)
            butterflies.append((node, spot(home.x, home.y), CGFloat(index) * 1.9, CGVector(dx: 0, dy: 0)))
        }
    }

    private func lights(_ count: Int, over level: CGFloat) -> [SKSpriteNode] {
        let glow = RealmArt.texture("FXGlow")
        return (0..<count).map { _ in
            let node = SKSpriteNode(texture: glow)
            node.colorBlendFactor = 0.75
            node.blendMode = .add
            node.zPosition = level
            node.isHidden = true
            world.addChild(node)
            return node
        }
    }

    private func spot(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: -y) }

    /// The painting fills the screen, as `scaledToFill` would lay it.
    private func layout() {
        let scale = max(size.width / Self.art.width, size.height / Self.art.height)
        guard scale > 0, scale.isFinite else { return }
        world.setScale(scale)
        world.position = CGPoint(x: (size.width - Self.art.width * scale) / 2, y: size.height - (size.height - Self.art.height * scale) / 2)
    }

    private func roll() -> CGFloat {
        seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return CGFloat((seed >> 33) % 10_000) / 10_000
    }

    private func span(_ low: CGFloat, _ high: CGFloat) -> CGFloat { low + (high - low) * roll() }
    private func spread(_ wide: CGFloat) -> CGFloat { (roll() - 0.5) * wide }
    private func drop(_ place: CGPoint, _ velocity: CGVector, life: CGFloat, size: CGFloat, weight: CGFloat, drag: CGFloat, tint: Int) -> DropField.Drop {
        var new = DropField.Drop()
        new.position = place
        new.velocity = velocity
        new.age = 0
        new.life = life
        new.size = size
        new.weight = weight
        new.drag = drag
        new.tint = tint
        return new
    }

    // MARK: Time

    override func update(_ currentTime: TimeInterval) {
        defer { last = currentTime }
        guard let last, !isCalm, isBuilt else { return }
        advance(CGFloat(min(0.05, max(0, currentTime - last))))
    }

    func advance(_ step: CGFloat) {
        guard step > 0 else { return }
        elapsed += step
        waterClock.floatValue = Float(elapsed)
        island?.position = CGPoint(x: 188 + 5 * sin(elapsed * 0.41), y: -686 + 9 * sin(elapsed * 0.83))
        island?.zRotation = 0.035 * sin(elapsed * 0.57)
        for index in clouds.indices {
            let node = clouds[index].node
            node.position.x += clouds[index].pace * step
            if node.position.x - node.size.width / 2 > Self.art.width { node.position.x = -node.size.width / 2 }
        }
        flutter(step)
        spill(step)
        launch(step)
        spray.advance(step)
        fire.wind = 12 * sin(elapsed * 0.3)
        fire.advance(step)
        show(spray, on: sprayNodes, tints: [UIColor.white, UIColor(red: 0.70, green: 0.94, blue: 1, alpha: 1)])
        show(fire, on: fireNodes, tints: Self.tints)
    }

    private func show(_ field: DropField, on nodes: [SKSpriteNode], tints: [UIColor]) {
        for (node, drop) in zip(nodes, field.drops) {
            guard drop.isAlive else {
                if !node.isHidden { node.isHidden = true }
                continue
            }
            node.isHidden = false
            node.position = drop.position
            node.alpha = drop.glow
            node.size = CGSize(width: drop.size, height: drop.size)
            node.color = tints[drop.tint % tints.count]
        }
    }

    /// Drops leap where the falls land and come down again. Every few of them hang as mist.
    private func spill(_ step: CGFloat) {
        sprayDue += step * (PowerSaving.enabled ? 18 : 46)
        while sprayDue >= 1 {
            sprayDue -= 1
            var pick = roll(), place = Self.landings[0]
            for landing in Self.landings {
                place = landing
                if pick < landing.share { break }
                pick -= landing.share
            }
            let isMist: Bool = roll() < 0.24, across: CGFloat = place.x + spread(place.wide)
            let from: CGPoint = spot(across, place.y - 4 * roll())
            if isMist {
                let rise = CGVector(dx: spread(22), dy: span(10, 26))
                spray.add(drop(from, rise, life: span(1.5, 2.5), size: span(30, 56), weight: -4, drag: 0.5, tint: 1))
            } else {
                let leap = CGVector(dx: spread(96), dy: span(44, 118))
                spray.add(drop(from, leap, life: span(0.55, 1.0), size: span(5, 11), weight: 230, drag: 0.4, tint: 0))
            }
        }
    }

    /// Now and then a light climbs from a tower and bursts over the castle.
    private func launch(_ step: CGFloat) {
        if var flying = rocket {
            flying.velocity.dy -= 70 * step
            flying.node.position.x += flying.velocity.dx * step
            flying.node.position.y += flying.velocity.dy * step
            flying.fuse -= step
            let tail = CGVector(dx: spread(16), dy: span(-20, 0))
            fire.add(drop(flying.node.position, tail, life: 0.45, size: 7, weight: 40, drag: 1, tint: flying.tint))
            rocket = flying
            if flying.fuse <= 0 {
                flying.node.removeFromParent()
                rocket = nil
                burst(at: flying.node.position, tint: flying.tint, count: 34, speed: 150)
                nextRocket = elapsed + span(2.8, 5.2)
            }
        } else if elapsed > nextRocket, !PowerSaving.enabled {
            let tower = Self.towers[shots % Self.towers.count], node = SKSpriteNode(texture: RealmArt.texture("FXGlow"))
            node.size = CGSize(width: 16, height: 16)
            node.blendMode = .add
            node.zPosition = 7
            node.position = spot(tower.x, tower.y)
            world.addChild(node)
            let climb = CGVector(dx: spread(60), dy: span(190, 230))
            rocket = (node, climb, span(0.95, 1.2), shots % Self.tints.count)
            shots += 1
        }
    }

    private func burst(at place: CGPoint, tint: Int, count: Int, speed: CGFloat) {
        for index in 0..<count {
            let turn: CGFloat = CGFloat(index) / CGFloat(count) * 2 * CGFloat.pi
            let angle: CGFloat = turn + span(0, 0.2), pace: CGFloat = speed * span(0.45, 1)
            let away = CGVector(dx: cos(angle) * pace, dy: sin(angle) * pace)
            fire.add(drop(place, away, life: span(0.9, 1.6), size: span(8, 15), weight: 78, drag: 1.5, tint: index % 4 == 0 ? tint + 1 : tint))
        }
    }

    private func flutter(_ step: CGFloat) {
        for index in butterflies.indices {
            let phase: CGFloat = butterflies[index].phase, home: CGPoint = butterflies[index].home
            butterflies[index].fright.dx *= max(0, 1 - 0.7 * step)
            butterflies[index].fright.dy *= max(0, 1 - 0.7 * step)
            let fright = butterflies[index].fright
            let across: CGFloat = 46 * sin(elapsed * 0.62 + phase) + 16 * sin(elapsed * 1.7 + phase * 2)
            let up: CGFloat = 26 * sin(elapsed * 0.91 + phase * 1.3) + 7 * sin(elapsed * 3.1)
            butterflies[index].node.position = CGPoint(x: home.x + across + fright.dx, y: home.y + up + fright.dy)
            butterflies[index].node.zRotation = 0.35 * cos(elapsed * 0.62 + phase)
        }
    }

    /// A tap on the scenery. Water splashes, everything else answers with a small firework; butterflies fly off.
    func wake(at point: CGPoint) {
        guard !isCalm, isBuilt, world.xScale > 0 else { return }
        let scale: CGFloat = world.xScale, down: CGFloat = size.height - point.y
        let place = CGPoint(x: (point.x - world.position.x) / scale, y: (down - world.position.y) / scale)
        if place.y < -1_050, place.y > -1_230, place.x > 380 {
            for _ in 0..<26 {
                let leap = CGVector(dx: spread(170), dy: span(70, 200))
                spray.add(drop(place, leap, life: span(0.8, 1.2), size: span(6, 14), weight: 300, drag: 0.4, tint: 0))
            }
        } else {
            burst(at: place, tint: shots, count: 26, speed: 120)
            shots += 1
        }
        for index in butterflies.indices {
            let away = CGVector(dx: butterflies[index].node.position.x - place.x, dy: butterflies[index].node.position.y - place.y), far = max(30, hypot(away.dx, away.dy))
            guard far < 260 else { continue }
            butterflies[index].fright = CGVector(dx: away.dx / far * 130, dy: away.dy / far * 90 + 40)
        }
    }

    /// For tests.
    var sprayCount: Int { spray.alive }
    var fireCount: Int { fire.alive }
}

/// A band of light that crosses a picture every few seconds and stays inside its outline.
struct Gleam: ViewModifier {
    var rest = 3.4
    var delay = 0.0
    let isOn: Bool
    @State private var passes = false

    func body(content: Content) -> some View {
        content.overlay {
            if isOn {
                GeometryReader { geometry in
                    let wide = geometry.size.width
                    LinearGradient(colors: [.clear, .white.opacity(0.20), .white.opacity(0.78), .white.opacity(0.20), .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: wide * 0.34, height: geometry.size.height * 2)
                        .rotationEffect(.degrees(20))
                        .position(x: passes ? wide * 1.35 : -wide * 0.35, y: geometry.size.height / 2)
                }
                .mask { content }
                .blendMode(.plusLighter)
                .allowsHitTesting(false).accessibilityHidden(true)
                .onAppear { withAnimation(.easeInOut(duration: 1.1).delay(rest).repeatForever(autoreverses: false).delay(delay)) { passes = true } }
            }
        }
    }
}

/// Rises and falls a little for ever, each in its own time, so that a row of things never moves as one.
struct Bob: ViewModifier {
    let lift: CGFloat
    var tilt = 0.0
    let pace: Double
    let isOn: Bool
    @State private var isUp = false

    func body(content: Content) -> some View {
        content
            .rotationEffect(.degrees(isOn ? (isUp ? tilt : -tilt) : 0))
            .offset(y: isOn ? (isUp ? -lift : lift) : 0)
            .onAppear {
                guard isOn else { return }
                withAnimation(.easeInOut(duration: pace).repeatForever(autoreverses: true)) { isUp = true }
            }
    }
}
