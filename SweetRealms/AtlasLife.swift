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
    enum Habit { case animal, house, plant, lily, gate }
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
        AtlasLandmark(art: "LifeGateStar", realm: .celestial, foot: CGPoint(x: 214, y: 1_352), width: 96, habit: .gate)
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

    static let all: [SkyVoyage] = [
        SkyVoyage(art: "LifePhoenix", realm: .crystal, height: 1_232, width: 62, crossing: 19, rest: 7, wave: 46, looksRight: false, hue: UIColor(red: 1, green: 0.66, blue: 0.30, alpha: 1)),
        SkyVoyage(art: "LifeUnicorn", realm: .celestial, height: 1_962, width: 78, crossing: 26, rest: 11, wave: 30, looksRight: false, hue: UIColor(red: 1, green: 0.72, blue: 0.94, alpha: 1)),
        SkyVoyage(art: "LifeWhale", realm: .celestial, height: 2_046, width: 116, crossing: 41, rest: 5, wave: 18, looksRight: false, hue: UIColor(red: 0.62, green: 0.84, blue: 1, alpha: 1))
    ]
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
    }

    private var residents: [Resident] = []
    private var voyagers: [SKNode] = []
    private(set) var detail = SceneryDetail.full

    var count: Int { residents.count + voyagers.count }

    /// Everything stands on `world`. Kingdoms that are still closed sleep: they are there, but dark and still.
    func build(on world: SKNode, reached: Int, detail: SceneryDetail) {
        self.detail = detail
        residents.removeAll()
        voyagers.removeAll()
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
            residents.append(resident)
            if detail > .still, isAwake { liven(resident, index: index) }
        }
        guard detail > .still else { return }
        for (index, voyage) in SkyVoyage.all.enumerated() where reached >= voyage.realm.levels.lowerBound && (detail == .full || index == 1) {
            send(voyage, index: index, across: world)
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
        let glow = resident.mark.realm == .crystal ? UIColor(red: 0.36, green: 1, blue: 0.86, alpha: 1) : UIColor(red: 0.90, green: 0.52, blue: 1, alpha: 1)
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

    /// Each piece breathes, sways or floats at its own pace.
    private func liven(_ resident: Resident, index: Int) {
        func ease(_ action: SKAction) -> SKAction { action.timingMode = .easeInEaseOut; return action }
        func pace(_ kind: Int, _ low: Double, _ high: Double) -> Double { AtlasLandmark.pace(index, kind, from: low, to: high) }
        let body = resident.body
        switch resident.mark.habit {
        case .animal:
            body.run(.repeatForever(.sequence([ease(.scaleY(to: 1.022, duration: pace(1, 1.1, 1.7))), ease(.scaleY(to: 1, duration: pace(2, 1.2, 1.9)))])))
            // Now and then it looks around, shifting its weight.
            body.run(.repeatForever(.sequence([.wait(forDuration: pace(3, 2.6, 6.4)), ease(.rotate(toAngle: 0.030, duration: 0.7)), .wait(forDuration: pace(4, 0.8, 1.9)),
                                               ease(.rotate(toAngle: -0.022, duration: 0.9)), .wait(forDuration: 0.6), ease(.rotate(toAngle: 0, duration: 0.6))])))
        case .plant:
            body.run(.repeatForever(.sequence([ease(.rotate(toAngle: 0.022, duration: pace(1, 1.7, 2.8))), ease(.rotate(toAngle: -0.016, duration: pace(2, 1.9, 3.1)))])))
        case .lily:
            resident.node.run(.repeatForever(.sequence([ease(.moveBy(x: 2.2, y: 1.8, duration: pace(1, 1.8, 2.9))), ease(.moveBy(x: -2.2, y: -1.8, duration: pace(1, 1.8, 2.9)))])))
            body.run(.repeatForever(.sequence([ease(.rotate(toAngle: 0.035, duration: pace(3, 2.0, 3.0))), ease(.rotate(toAngle: -0.035, duration: pace(4, 2.1, 3.3)))])))
            ripple(under: resident, every: pace(5, 3.4, 6.2))
        case .house, .gate: break
        }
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
        voyagers.append(node)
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
        let beat = voyage.art == "LifePhoenix" ? 0.42 : voyage.art == "LifeUnicorn" ? 0.62 : 1.9, depth: CGFloat = voyage.art == "LifePhoenix" ? 0.86 : voyage.art == "LifeUnicorn" ? 0.93 : 0.97
        let down = SKAction.scaleY(to: depth, duration: beat), up = SKAction.scaleY(to: 1, duration: beat * 1.15)
        down.timingMode = .easeInEaseOut
        up.timingMode = .easeInEaseOut
        body.run(.repeatForever(.sequence([down, up])))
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
        for voyager in voyagers { voyager.isHidden = voyager.position.y + 120 < visible.lowerBound || voyager.position.y - 120 > visible.upperBound }
    }

    /// Something happened at `place`: neighbours look up, windows flare, trees shake off their snow. The nearest answers first.
    func stir(at place: CGPoint, reach: CGFloat, on world: SKNode) {
        guard detail > .still else { return }
        for resident in residents where resident.isAwake {
            let middle = CGPoint(x: resident.mark.foot.x, y: resident.mark.foot.y + resident.body.size.height / 2), far = hypot(middle.x - place.x, middle.y - place.y)
            guard far < reach else { continue }
            resident.node.run(.sequence([.wait(forDuration: Double(far / 620)), .run { [weak self] in self?.answer(resident, on: world) }]))
        }
    }

    /// The piece under a finger, if there is one.
    func touch(_ place: CGPoint, on world: SKNode) -> CGPoint? {
        let found = residents.filter { $0.isAwake && !$0.node.isHidden }.min { distance($0, place) < distance($1, place) }
        guard let found, distance(found, place) < max(34, found.mark.width * 0.5) else { return nil }
        if detail > .still { answer(found, on: world) }
        return CGPoint(x: found.mark.foot.x, y: found.mark.foot.y + found.body.size.height * 0.6)
    }
    private func distance(_ resident: Resident, _ place: CGPoint) -> CGFloat { hypot(resident.mark.foot.x - place.x, resident.mark.foot.y + resident.body.size.height / 2 - place.y) }

    private func answer(_ resident: Resident, on world: SKNode) {
        func out(_ action: SKAction) -> SKAction { action.timingMode = .easeOut; return action }
        func into(_ action: SKAction) -> SKAction { action.timingMode = .easeIn; return action }
        let body = resident.body
        switch resident.mark.habit {
        case .animal:
            // A small hop: crouch, leap, land, settle.
            body.run(.sequence([out(.scaleX(to: 1.06, duration: 0.10)), out(.scaleX(to: 0.96, duration: 0.16)), into(.scaleX(to: 1.07, duration: 0.16)), .scaleX(to: 1, duration: 0.14)]))
            resident.node.run(.sequence([.wait(forDuration: 0.10), out(.moveBy(x: 0, y: 13, duration: 0.17)), into(.moveBy(x: 0, y: -13, duration: 0.16))]))
        case .plant:
            body.run(.sequence([.rotate(byAngle: 0.07, duration: 0.09), .rotate(byAngle: -0.13, duration: 0.13), .rotate(byAngle: 0.09, duration: 0.12), .rotate(byAngle: -0.03, duration: 0.12)]))
        case .lily:
            body.run(.sequence([out(.scale(to: 1.22, duration: 0.18)), .scale(to: 1, duration: 0.4)]))
        case .house, .gate:
            body.run(.sequence([out(.scale(to: 1.045, duration: 0.14)), .scale(to: 1, duration: 0.3)]))
        }
        for light in resident.lights { light.run(.sequence([out(.scale(to: 1.7, duration: 0.18)), .scale(to: 1, duration: 0.9)])) }
        flurry(at: CGPoint(x: resident.mark.foot.x, y: resident.mark.foot.y + body.size.height * 0.7), realm: resident.mark.realm, count: 9, on: world)
    }

    /// A gust of the kingdom's own matter: leaves and blossom, snow, or stars.
    func flurry(at place: CGPoint, realm: AtlasRealm, count: Int, on world: SKNode) {
        guard detail > .still else { return }
        let wind = SKEmitterNode(), isLeaf = realm == .emerald, isSnow = realm == .crystal
        let texture = RealmArt.texture(isLeaf ? "FXPetal" : isSnow ? "MagicFlake1" : "FXSpark")
        let fit = (isLeaf ? 15 : isSnow ? 13 : 24) / max(1, texture.size().height)
        wind.particleTexture = texture
        wind.particleBirthRate = CGFloat(count) * 9
        wind.numParticlesToEmit = max(3, Int(CGFloat(count) * detail.share))
        wind.particleLifetime = 2.1
        wind.particleLifetimeRange = 0.8
        wind.particlePositionRange = CGVector(dx: 40, dy: 24)
        wind.emissionAngle = .pi / 2
        wind.emissionAngleRange = 2.0
        wind.particleSpeed = 74
        wind.particleSpeedRange = 40
        wind.xAcceleration = isLeaf ? 26 : 0
        wind.yAcceleration = realm == .celestial ? -20 : -62
        wind.particleScale = fit
        wind.particleScaleRange = fit * 0.6
        wind.particleRotationRange = .pi * 2
        wind.particleRotationSpeed = isLeaf ? 3 : 1.4
        wind.particleAlphaSpeed = -0.45
        wind.particleBlendMode = realm == .celestial ? .add : .alpha
        if realm == .celestial {
            wind.particleColor = UIColor(red: 1, green: 0.84, blue: 0.50, alpha: 1)
            wind.particleColorBlendFactor = 1
        }
        wind.position = place
        wind.zPosition = 29
        world.addChild(wind)
        wind.run(.sequence([.wait(forDuration: 3.2), .removeFromParent()]))
    }
}
