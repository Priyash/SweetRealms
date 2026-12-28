import GameCore
import SpriteKit
import UIKit

/// How much the scenery may move and draw. Reduce Motion stands above everything; a saving or hot phone gets a calmer map.
enum SceneryDetail: Int, Comparable {
    case still, light, full

    static func < (left: Self, right: Self) -> Bool { left.rawValue < right.rawValue }

    static func fitting(motion: Bool, saving: Bool, lowPower: Bool, isHot: Bool) -> SceneryDetail {
        guard motion else { return .still }
        return saving || lowPower || isHot ? .light : .full
    }
    static func now(motion: Bool) -> SceneryDetail {
        let device = ProcessInfo.processInfo
        return fitting(motion: motion, saving: PowerSaving.enabled, lowPower: device.isLowPowerModeEnabled, isHot: device.thermalState == .serious || device.thermalState == .critical)
    }

    /// Share of the particles that may fly.
    var share: CGFloat { [0, 0.4, 1][rawValue] }
}

/// What stands above a level's number. It tells what kind of level it is and never how well it was played: that is told by the three stars below.
enum LevelMark: Equatable {
    /// The master of a kingdom waits here: a crown.
    case boss
    /// Something new begins here, or a round ten is reached: a gem.
    case milestone

    static func of(_ level: Int) -> LevelMark? {
        let plan = LevelDesign.config(for: level)
        if plan.role == .boss { return .boss }
        return level > 1 && plan.introduces != nil || level.isMultiple(of: 10) ? .milestone : nil
    }
    var art: String { self == .boss ? "NodeCrown" : "NodeCrest" }
}

/// Animals, houses and gates on the map. All positions are world points; `foot` is where the piece touches the ground.
struct AtlasLandmark {
    enum Habit { case animal, house, plant, lily, gate, shell
        /// How its painting may bend. Stone and timber do not.
        var mesh: MeshBody? {
            switch self {
            case .animal: return .beast
            case .plant: return .bush
            case .lily, .shell: return .lily
            case .house, .gate: return nil
            }
        }
    }
    let art: String
    let realm: AtlasRealm
    let foot: CGPoint
    let width: CGFloat
    let habit: Habit
    var flips = false
    /// Places of lit windows, as shares of the picture from its lower left corner.
    var windows: [CGPoint] = []

    static let all: [AtlasLandmark] = [
        AtlasLandmark(art: "LifeCottage", realm: .emerald, foot: CGPoint(x: 58, y: 254), width: 112, habit: .house,
                      windows: [CGPoint(x: 0.28, y: 0.47), CGPoint(x: 0.44, y: 0.72), CGPoint(x: 0.88, y: 0.47)]),
        AtlasLandmark(art: "LifeDeer", realm: .emerald, foot: CGPoint(x: 288, y: 198), width: 76, habit: .animal),
        AtlasLandmark(art: "LifeWaterMill", realm: .emerald, foot: CGPoint(x: 402, y: 362), width: 78, habit: .house,
                      windows: [CGPoint(x: 0.20, y: 0.16), CGPoint(x: 0.44, y: 0.14)]),
        AtlasLandmark(art: "LifeLotus", realm: .emerald, foot: CGPoint(x: 316, y: 84), width: 46, habit: .lily),
        AtlasLandmark(art: "LifeLotus", realm: .emerald, foot: CGPoint(x: 366, y: 122), width: 36, habit: .lily, flips: true),
        AtlasLandmark(art: "LifeLotus", realm: .emerald, foot: CGPoint(x: 352, y: 38), width: 54, habit: .lily, flips: true),
        AtlasLandmark(art: "LifeGateLeaf", realm: .crystal, foot: CGPoint(x: 234, y: 664), width: 88, habit: .gate),
        AtlasLandmark(art: "LifeBears", realm: .crystal, foot: CGPoint(x: 120, y: 866), width: 98, habit: .animal),
        AtlasLandmark(art: "LifeStag", realm: .crystal, foot: CGPoint(x: 398, y: 884), width: 78, habit: .animal),
        AtlasLandmark(art: "LifeIgloo", realm: .crystal, foot: CGPoint(x: 48, y: 902), width: 88, habit: .house, windows: [CGPoint(x: 0.48, y: 0.26)]),
        AtlasLandmark(art: "LifePines", realm: .crystal, foot: CGPoint(x: 308, y: 762), width: 50, habit: .plant),
        AtlasLandmark(art: "LifePines", realm: .crystal, foot: CGPoint(x: 22, y: 1_010), width: 60, habit: .plant, flips: true),
        AtlasLandmark(art: "LifePines", realm: .crystal, foot: CGPoint(x: 374, y: 1_066), width: 50, habit: .plant),
        AtlasLandmark(art: "LifeGateStar", realm: .celestial, foot: CGPoint(x: 214, y: 1_352), width: 96, habit: .gate),
        AtlasLandmark(art: "LifeShellGate", realm: .sapphire, foot: CGPoint(x: 206, y: 2_034), width: 104, habit: .gate),
        AtlasLandmark(art: "LifePearl", realm: .sapphire, foot: CGPoint(x: 400, y: 2_114), width: 74, habit: .shell),
        AtlasLandmark(art: "LifeCoral2", realm: .sapphire, foot: CGPoint(x: 30, y: 2_228), width: 66, habit: .plant),
        AtlasLandmark(art: "LifeCoral1", realm: .sapphire, foot: CGPoint(x: 252, y: 2_236), width: 46, habit: .plant),
        AtlasLandmark(art: "LifeShroom", realm: .sapphire, foot: CGPoint(x: 408, y: 2_352), width: 50, habit: .plant),
        AtlasLandmark(art: "LifeLavaGate", realm: .ember, foot: CGPoint(x: 306, y: 2_640), width: 100, habit: .gate),
        AtlasLandmark(art: "LifeForge", realm: .ember, foot: CGPoint(x: 58, y: 2_896), width: 92, habit: .house, windows: [CGPoint(x: 0.30, y: 0.62), CGPoint(x: 0.28, y: 0.22)]),
        AtlasLandmark(art: "LifeCart", realm: .ember, foot: CGPoint(x: 378, y: 2_872), width: 42, habit: .house, windows: [CGPoint(x: 0.5, y: 0.72)])
    ]

    /// A pace of its own for every piece and every kind of movement, so that nothing on the map moves in step.
    static func pace(_ index: Int, _ kind: Int, from low: Double, to high: Double) -> Double {
        let turn = Double(index * 7 + kind * 13 + 3) * 0.618_033_988_75
        return low + (high - low) * (turn - turn.rounded(.down))
    }
}

/// Creatures of light that cross the sky now and then.
struct SkyVoyage {
    let art: String
    let realm: AtlasRealm
    let height: CGFloat
    let width: CGFloat
    /// Seconds for one crossing, and the pause before the next.
    let crossing: Double
    let rest: Double
    let wave: CGFloat
    /// The picture looks to the right.
    let looksRight: Bool
    let hue: UIColor
    var body: MeshBody { art == "LifeManta" ? .ray : art == "LifeWhale" ? .whale : .bird }

    static let all: [SkyVoyage] = [
        SkyVoyage(art: "LifePhoenix", realm: .crystal, height: 1_232, width: 62, crossing: 19, rest: 7, wave: 46, looksRight: false, hue: UIColor(red: 1, green: 0.66, blue: 0.30, alpha: 1)),
        SkyVoyage(art: "LifeUnicorn", realm: .celestial, height: 1_962, width: 78, crossing: 26, rest: 11, wave: 30, looksRight: false, hue: UIColor(red: 1, green: 0.72, blue: 0.94, alpha: 1)),
        SkyVoyage(art: "LifeWhale", realm: .celestial, height: 2_046, width: 116, crossing: 41, rest: 5, wave: 18, looksRight: false, hue: UIColor(red: 0.62, green: 0.84, blue: 1, alpha: 1)),
        SkyVoyage(art: "LifeManta", realm: .sapphire, height: 2_628, width: 128, crossing: 30, rest: 4, wave: 34, looksRight: false, hue: UIColor(red: 0.36, green: 0.80, blue: 1, alpha: 1)),
        SkyVoyage(art: "LifePhoenix", realm: .ember, height: 3_340, width: 74, crossing: 21, rest: 6, wave: 52, looksRight: false, hue: UIColor(red: 1, green: 0.62, blue: 0.24, alpha: 1))
    ]
}

/// A jellyfish that really swims: every closing of the bell pushes it up, and between them it sinks and drifts with the water.
struct Swimmer {
    let art: String
    let home: CGPoint
    let width: CGFloat
    /// It turns back when it is further from home than this.
    let roam: CGFloat
    var place: CGPoint, speed = CGVector(dx: 0, dy: 0)

    init(art: String, home: CGPoint, width: CGFloat, roam: CGFloat) {
        self.art = art
        self.home = home
        self.width = width
        self.roam = roam
        place = home
    }

    static let all = [Swimmer(art: "LifeJelly", home: CGPoint(x: 62, y: 2_604), width: 66, roam: 34), Swimmer(art: "LifeJellySmall", home: CGPoint(x: 250, y: 2_640), width: 34, roam: 40),
                      Swimmer(art: "LifeJellySmall", home: CGPoint(x: 112, y: 2_420), width: 28, roam: 26), Swimmer(art: "LifeJelly", home: CGPoint(x: 420, y: 2_412), width: 40, roam: 30)]

    /// `shut` is how closed the bell is now and was a step ago.
    mutating func move(_ step: CGFloat, shut: CGFloat, before: CGFloat, wind: CGVector) {
        let thrust = max(0, shut - before) / max(step, 0.001), away = CGVector(dx: home.x - place.x, dy: home.y - place.y), far = hypot(away.dx, away.dy)
        speed.dy += (thrust * 34 - 17) * step
        // Water holds it, and beyond its range it turns for home.
        let pull = max(0, far - roam * 0.4) / roam * 1.5
        speed.dx += (away.dx * pull * 0.5 + wind.dx * 0.35 - speed.dx) * 1.1 * step
        speed.dy += (away.dy * pull * 0.9 - speed.dy) * 1.1 * step
        place.x += speed.dx * step
        place.y += speed.dy * step
    }
}

/// The living pieces of the map. The scene tells it when to build, what is on screen and when something happens nearby.
@MainActor
final class AtlasLife {
    private struct Resident {
        let mark: AtlasLandmark
        let node: SKNode
        let body: SKSpriteNode
        var lights: [SKSpriteNode] = []
        let isAwake: Bool
        var mesh: LivingMesh?
        /// Off the ground, and how fast: a hop is a throw, and weight brings it back.
        var lift: CGFloat = 0, climb: CGFloat = 0
    }
    @MainActor private final class Drifter {
        var swimmer: Swimmer
        let node: SKNode, mesh: LivingMesh, glow: SKSpriteNode
        var shut: CGFloat = 0
        init(_ swimmer: Swimmer, node: SKNode, mesh: LivingMesh, glow: SKSpriteNode) { self.swimmer = swimmer; self.node = node; self.mesh = mesh; self.glow = glow }
    }

    private var residents: [Resident] = []
    private var voyagers: [(node: SKNode, mesh: LivingMesh)] = []
    private var swimmers: [Drifter] = []
    /// The air they all share.
    let air = AtlasAir()
    private(set) var detail = SceneryDetail.full

    var count: Int { residents.count + voyagers.count + swimmers.count }

    /// Everything stands on `world`. Kingdoms that are still closed sleep: they are there, but dark and still.
    func build(on world: SKNode, reached: Int, detail: SceneryDetail) {
        self.detail = detail
        residents.removeAll()
        voyagers.removeAll()
        swimmers.removeAll()
        air.build(on: world, detail: detail)
        for (index, mark) in AtlasLandmark.all.enumerated() {
            let isAwake = reached >= mark.realm.levels.lowerBound || (mark.habit == .gate && reached >= mark.realm.levels.lowerBound - 1)
            let texture = RealmArt.texture(mark.art), body = SKSpriteNode(texture: texture), node = SKNode()
            let height = mark.width * texture.size().height / max(1, texture.size().width)
            body.size = CGSize(width: mark.width, height: height)
            body.anchorPoint = CGPoint(x: 0.5, y: 0)
            node.xScale = mark.flips ? -1 : 1
            node.position = mark.foot
            // Behind the lights of the road and every level, in front of the painted ground.
            node.zPosition = -30 - mark.foot.y * 0.002
            if !isAwake {
                body.color = UIColor(red: 0.16, green: 0.18, blue: 0.40, alpha: 1)
                body.colorBlendFactor = 0.62
            }
            node.addChild(body)
            var resident = Resident(mark: mark, node: node, body: body, isAwake: isAwake)
            if isAwake { dress(&resident, height: height, index: index) }
            world.addChild(node)
            if detail > .still, isAwake { liven(&resident, index: index) }
            residents.append(resident)
        }
        guard detail > .still else { return }
        for (index, voyage) in SkyVoyage.all.enumerated() where reached >= voyage.realm.levels.lowerBound && (detail == .full || index.isMultiple(of: 2)) {
            send(voyage, index: index, across: world)
        }
        for (index, swimmer) in Swimmer.all.enumerated() where reached >= AtlasRealm.sapphire.levels.lowerBound && (detail == .full || index < 2) { release(swimmer, index: index, into: world) }
    }

    private static func gateLight(_ realm: AtlasRealm) -> UIColor {
        switch realm {
        case .crystal: return UIColor(red: 0.36, green: 1, blue: 0.86, alpha: 1)
        case .ember: return UIColor(red: 1, green: 0.55, blue: 0.16, alpha: 1)
        case .sapphire: return UIColor(red: 1, green: 0.84, blue: 0.46, alpha: 1)
        default: return UIColor(red: 0.90, green: 0.52, blue: 1, alpha: 1)
        }
    }

    /// Warm windows, and the light that lives in a gate.
    private func dress(_ resident: inout Resident, height: CGFloat, index: Int) {
        func lamp(_ place: CGPoint, _ side: CGFloat, _ colour: UIColor, _ alpha: CGFloat) -> SKSpriteNode {
            let light = SKSpriteNode(texture: RealmArt.texture("FXGlow"))
            light.size = CGSize(width: side, height: side)
            light.position = CGPoint(x: (place.x - 0.5) * resident.mark.width, y: place.y * height)
            light.color = colour
            light.colorBlendFactor = 1
            light.blendMode = .add
            light.alpha = alpha
            light.zPosition = 0.01
            resident.node.addChild(light)
            return light
        }
        let warm = UIColor(red: 1, green: 0.72, blue: 0.28, alpha: 1)
        for window in resident.mark.windows { resident.lights.append(lamp(window, resident.mark.width * 0.42, warm, 0.45)) }
        guard resident.mark.habit == .gate else { return }
        let glow = Self.gateLight(resident.mark.realm)
        resident.lights.append(lamp(CGPoint(x: 0.5, y: 0.40), resident.mark.width * 1.25, glow, 0.5))
        guard detail > .still else { return }
        for turn in 0..<2 {
            let ring = SKSpriteNode(texture: RealmArt.texture("FXRays"))
            ring.size = CGSize(width: resident.mark.width * 0.56, height: resident.mark.width * 0.56)
            ring.position = CGPoint(x: 0, y: height * 0.40)
            ring.color = glow
            ring.colorBlendFactor = 1
            ring.blendMode = .add
            ring.alpha = 0.34
            ring.zPosition = 0.02
            ring.run(.repeatForever(.rotate(byAngle: (turn == 0 ? 1 : -1) * .pi * 2, duration: AtlasLandmark.pace(index, 20 + turn, from: 9, to: 17))))
            resident.node.addChild(ring)
        }
        let motes = SKEmitterNode()
        motes.particleTexture = RealmArt.texture("FXSpark")
        motes.particleBirthRate = 9 * detail.share
        motes.particleLifetime = 1.9
        motes.particleLifetimeRange = 0.7
        motes.particlePositionRange = CGVector(dx: resident.mark.width * 0.46, dy: height * 0.36)
        motes.particleSpeed = 15
        motes.particleSpeedRange = 9
        motes.emissionAngle = .pi / 2
        motes.emissionAngleRange = 0.9
        motes.particleScale = 0.11
        motes.particleScaleRange = 0.08
        motes.particleAlphaSpeed = -0.5
        motes.particleColor = glow
        motes.particleColorBlendFactor = 0.8
        motes.particleBlendMode = .add
        motes.position = CGPoint(x: 0, y: height * 0.36)
        motes.zPosition = 0.03
        resident.node.addChild(motes)
    }

    /// Each piece breathes, sways or floats in its own net and at its own pace.
    private func liven(_ resident: inout Resident, index: Int) {
        func ease(_ action: SKAction) -> SKAction { action.timingMode = .easeInEaseOut; return action }
        func pace(_ kind: Int, _ low: Double, _ high: Double) -> Double { AtlasLandmark.pace(index, kind, from: low, to: high) }
        if let body = resident.mark.habit.mesh { resident.mesh = LivingMesh(resident.body, as: body, seed: CGFloat(pace(1, 0, 1)), sail: resident.mark.habit == .animal ? 0.12 : 1) }
        if resident.mark.habit == .lily { ripple(under: resident, every: pace(5, 3.4, 6.2)) }
        for (place, light) in resident.lights.enumerated() {
            let low = light.alpha * 0.62, high = min(1, light.alpha * 1.35)
            light.run(.repeatForever(.sequence([ease(.fadeAlpha(to: high, duration: pace(6 + place, 0.7, 1.7))), ease(.fadeAlpha(to: low, duration: pace(9 + place, 0.8, 1.9)))])))
        }
    }

    private func ripple(under resident: Resident, every pause: Double) {
        let ring = SKSpriteNode(texture: RealmArt.texture("FXRing"))
        ring.size = CGSize(width: resident.mark.width * 1.1, height: resident.mark.width * 0.40)
        ring.position = CGPoint(x: 0, y: resident.mark.width * 0.14)
        ring.blendMode = .add
        ring.alpha = 0
        ring.zPosition = -0.01
        resident.node.addChild(ring)
        ring.run(.repeatForever(.sequence([.wait(forDuration: pause), .group([.scale(to: 0.7, duration: 0), .fadeAlpha(to: 0.55, duration: 0)]),
                                           .group([.scale(to: 1.7, duration: 1.8), .fadeOut(withDuration: 1.8)])])))
    }

    private func send(_ voyage: SkyVoyage, index: Int, across world: SKNode) {
        let texture = RealmArt.texture(voyage.art), body = SKSpriteNode(texture: texture), glow = SKSpriteNode(texture: RealmArt.texture("FXGlow")), node = SKNode()
        body.size = CGSize(width: voyage.width, height: voyage.width * texture.size().height / max(1, texture.size().width))
        glow.size = CGSize(width: voyage.width * 1.7, height: voyage.width * 1.3)
        glow.color = voyage.hue
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.alpha = 0.34
        glow.zPosition = -0.01
        node.addChild(glow)
        node.addChild(body)
        node.zPosition = -70
        let margin = voyage.width, left = -margin, right = AtlasWorld.width + margin
        node.position = CGPoint(x: voyage.looksRight ? left : right, y: voyage.height)
        world.addChild(node)
        voyagers.append((node, LivingMesh(body, as: voyage.body, seed: CGFloat(AtlasLandmark.pace(index, 71, from: 0, to: 1)), sail: 0.6)))
        // Over and back again, always looking ahead, on a wave of its own.
        func trip(_ from: CGFloat, _ to: CGFloat, up: CGFloat) -> SKAction {
            let path = CGMutablePath(), span = to - from
            path.move(to: CGPoint(x: from, y: voyage.height))
            path.addCurve(to: CGPoint(x: from + span / 2, y: voyage.height), control1: CGPoint(x: from + span * 0.17, y: voyage.height + voyage.wave * up), control2: CGPoint(x: from + span * 0.33, y: voyage.height + voyage.wave * up))
            path.addCurve(to: CGPoint(x: to, y: voyage.height), control1: CGPoint(x: from + span * 0.67, y: voyage.height - voyage.wave * up), control2: CGPoint(x: from + span * 0.83, y: voyage.height - voyage.wave * up))
            return .follow(path, asOffset: false, orientToPath: false, duration: voyage.crossing)
        }
        let there = voyage.looksRight ? (left, right) : (right, left)
        node.run(.sequence([.wait(forDuration: Double(index) * 2.3), .repeatForever(.sequence([
            .scaleX(to: 1, duration: 0), trip(there.0, there.1, up: 1), .wait(forDuration: voyage.rest),
            .scaleX(to: -1, duration: 0), trip(there.1, there.0, up: -1), .wait(forDuration: voyage.rest * 1.4)
        ]))]))
        let trail = SKEmitterNode()
        trail.particleTexture = RealmArt.texture("FXSpark")
        trail.particleBirthRate = 14 * detail.share
        trail.particleLifetime = 1.8
        trail.particleLifetimeRange = 0.8
        trail.particlePositionRange = CGVector(dx: voyage.width * 0.5, dy: voyage.width * 0.2)
        trail.particleSpeed = 6
        trail.emissionAngleRange = .pi * 2
        trail.yAcceleration = -7
        trail.particleScale = 0.13
        trail.particleScaleRange = 0.09
        trail.particleAlphaSpeed = -0.55
        trail.particleColor = voyage.hue
        trail.particleColorBlendFactor = 0.85
        trail.particleBlendMode = .add
        trail.targetNode = world
        trail.zPosition = -0.02
        node.addChild(trail)
    }

    private func release(_ swimmer: Swimmer, index: Int, into world: SKNode) {
        let texture = RealmArt.texture(swimmer.art), body = SKSpriteNode(texture: texture), glow = SKSpriteNode(texture: RealmArt.texture("FXGlow")), node = SKNode()
        body.size = CGSize(width: swimmer.width, height: swimmer.width * texture.size().height / max(1, texture.size().width))
        glow.size = CGSize(width: swimmer.width * 2.1, height: swimmer.width * 2.1)
        glow.position = CGPoint(x: 0, y: body.size.height * 0.22)
        glow.color = UIColor(red: 0.86, green: 0.50, blue: 1, alpha: 1)
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.alpha = 0.3
        glow.zPosition = -0.01
        node.addChild(glow)
        node.addChild(body)
        node.position = swimmer.home
        node.zPosition = -70 - CGFloat(index) * 0.1
        world.addChild(node)
        swimmers.append(Drifter(swimmer, node: node, mesh: LivingMesh(body, as: .jelly, seed: CGFloat(AtlasLandmark.pace(index, 73, from: 0, to: 1)), sail: 1), glow: glow))
    }

    /// One step of time for everything that lives on the map.
    func live(_ step: CGFloat, over visible: ClosedRange<CGFloat>, travel: CGFloat, stones: [AtlasMote.Stone], realm: (CGFloat) -> AtlasRealm, isAwake: (AtlasRealm) -> Bool) {
        guard detail > .still, step > 0 else { return }
        air.live(step, over: visible, travel: travel, stones: stones, realm: realm, isAwake: isAwake)
        for index in residents.indices where !residents[index].node.isHidden {
            guard let mesh = residents[index].mesh else { continue }
            mesh.live(step, wind: air.wind.at(residents[index].mark.foot))
            guard residents[index].lift > 0 || residents[index].climb > 0 else { continue }
            residents[index].climb -= 620 * step
            residents[index].lift += residents[index].climb * step
            if residents[index].lift <= 0 {
                // It lands with its weight, and gives in the knees.
                mesh.push(0, down: min(3.2, -residents[index].climb * 0.018))
                residents[index].lift = 0
                residents[index].climb = 0
            }
            residents[index].body.position.y = residents[index].lift
        }
        for (node, mesh) in voyagers where !node.isHidden { mesh.live(step, wind: air.wind.at(node.position)) }
        for item in swimmers {
            let next = MeshPose.pulse(item.mesh.pose.clock + step, item.mesh.pose.seed)
            item.swimmer.move(step, shut: next, before: item.shut, wind: air.wind.at(item.swimmer.place))
            item.shut = next
            item.node.position = item.swimmer.place
            item.node.zRotation = -item.swimmer.speed.dx * 0.010
            item.glow.alpha = 0.22 + 0.30 * next
            if !item.node.isHidden { item.mesh.live(step, wind: CGVector(dx: item.swimmer.speed.dx * 4, dy: 0)) }
        }
    }

    /// Pieces off screen neither draw nor move.
    func show(_ visible: ClosedRange<CGFloat>) {
        func set(_ node: SKNode, _ below: CGFloat, _ above: CGFloat) {
            let shown = node.position.y + above > visible.lowerBound && node.position.y - below < visible.upperBound
            guard node.isHidden == shown else { return }
            node.isHidden = !shown
            node.isPaused = !shown
        }
        for resident in residents { set(resident.node, 30, resident.body.size.height + 40) }
        // Travellers go on with their journey behind the edge, so that they do not wait there in a row.
        for (node, _) in voyagers { node.isHidden = node.position.y + 120 < visible.lowerBound || node.position.y - 120 > visible.upperBound }
        for swimmer in swimmers { swimmer.node.isHidden = swimmer.node.position.y + 80 < visible.lowerBound || swimmer.node.position.y - 80 > visible.upperBound }
    }

    /// Something happened at `place`: neighbours look up, windows flare, trees shake off their snow. The nearest answers first.
    func stir(at place: CGPoint, reach: CGFloat, on world: SKNode) {
        guard detail > .still else { return }
        air.puff(at: place, reach: reach, force: 210)
        for resident in residents where resident.isAwake {
            let middle = CGPoint(x: resident.mark.foot.x, y: resident.mark.foot.y + resident.body.size.height / 2), far = hypot(middle.x - place.x, middle.y - place.y)
            guard far < reach else { continue }
            resident.node.run(.sequence([.wait(forDuration: Double(far / 620)), .run { [weak self] in self?.answer(resident.node, on: world) }]))
        }
    }

    /// The piece under a finger, if there is one.
    func touch(_ place: CGPoint, on world: SKNode) -> CGPoint? {
        let found = residents.filter { $0.isAwake && !$0.node.isHidden }.min { distance($0, place) < distance($1, place) }
        if let near = swimmers.filter({ !$0.node.isHidden }).min(by: { hypot($0.swimmer.place.x - place.x, $0.swimmer.place.y - place.y) < hypot($1.swimmer.place.x - place.x, $1.swimmer.place.y - place.y) }), hypot(near.swimmer.place.x - place.x, near.swimmer.place.y - place.y) < 40 {
            // It darts away from the finger.
            let x = near.swimmer.place.x - place.x, y = near.swimmer.place.y - place.y, far = max(6, hypot(x, y))
            near.swimmer.speed = CGVector(dx: x / far * 70, dy: abs(y / far) * 40 + 60)
            near.mesh.push(0, down: 1.6)
            air.toss(.sapphire, at: near.swimmer.place, count: 8)
            return near.swimmer.place
        }
        guard let found, distance(found, place) < max(34, found.mark.width * 0.5) else { return nil }
        if detail > .still { answer(found.node, on: world) }
        return CGPoint(x: found.mark.foot.x, y: found.mark.foot.y + found.body.size.height * 0.6)
    }
    private func distance(_ resident: Resident, _ place: CGPoint) -> CGFloat { hypot(resident.mark.foot.x - place.x, resident.mark.foot.y + resident.body.size.height / 2 - place.y) }

    private func answer(_ node: SKNode, on world: SKNode) {
        guard let index = residents.firstIndex(where: { $0.node === node }) else { return }
        let resident = residents[index], body = resident.body
        func out(_ action: SKAction) -> SKAction { action.timingMode = .easeOut; return action }
        switch resident.mark.habit {
        case .animal:
            // Crouch, leap, land, settle: the spring and the weight do it.
            if resident.lift == 0 { resident.mesh?.push(0, down: 1.5); residents[index].climb = 142 }
            resident.mesh?.startle()
        case .plant: resident.mesh?.push(resident.mark.flips ? -1.5 : 1.5, down: 0.5)
        case .lily, .shell:
            resident.mesh?.startle()
            resident.mesh?.push(0.4, down: 1.1)
        case .house, .gate:
            body.run(.sequence([out(.scale(to: 1.045, duration: 0.14)), .scale(to: 1, duration: 0.3)]))
        }
        for light in resident.lights { light.run(.sequence([out(.scale(to: 1.7, duration: 0.18)), .scale(to: 1, duration: 0.9)])) }
        flurry(at: CGPoint(x: resident.mark.foot.x, y: resident.mark.foot.y + body.size.height * 0.7), realm: resident.mark.realm, count: 9, on: world)
    }

    /// A gust of the kingdom's own matter: leaves and blossom, snow, stars, bubbles or sparks.
    func flurry(at place: CGPoint, realm: AtlasRealm, count: Int, on world: SKNode) { air.toss(realm, at: place, count: count) }
}
