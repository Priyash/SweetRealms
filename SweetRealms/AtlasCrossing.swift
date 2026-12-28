import SpriteKit
import UIKit

/// A chain of points with weight, held at some of them. It hangs, swings, and falls when it is let go.
struct ChainRope {
    private(set) var points: [CGPoint]
    private var before: [CGPoint]
    /// The length of one link.
    let link: CGFloat
    /// Points that something holds in place.
    var held: [Int: CGPoint]

    init(from start: CGPoint, to end: CGPoint, links: Int, slack: CGFloat = 1.06) {
        points = (0...links).map { let t = CGFloat($0) / CGFloat(links); return CGPoint(x: start.x + (end.x - start.x) * t, y: start.y + (end.y - start.y) * t) }
        before = points
        link = hypot(end.x - start.x, end.y - start.y) / CGFloat(links) * slack
        held = [0: start, links: end]
    }

    mutating func push(_ force: CGVector) { for index in points.indices where held[index] == nil { before[index].x -= force.dx; before[index].y -= force.dy } }

    mutating func move(_ step: CGFloat, weight: CGFloat = 620) {
        for index in points.indices {
            let now = points[index]
            points[index] = CGPoint(x: now.x + (now.x - before[index].x) * 0.985, y: now.y + (now.y - before[index].y) * 0.985 - weight * step * step)
            before[index] = now
        }
        // Every link pulls its two ends together, or lets them be; a few rounds are enough for a chain this short.
        for _ in 0..<10 {
            for (index, place) in held where points.indices.contains(index) { points[index] = place }
            for index in 0..<(points.count - 1) {
                let a = points[index], b = points[index + 1], x = b.x - a.x, y = b.y - a.y, far = max(0.001, hypot(x, y)), off = (far - link) / far
                guard off > 0 else { continue }
                let first: CGFloat = held[index] != nil ? 0 : held[index + 1] != nil ? 1 : 0.5
                points[index] = CGPoint(x: a.x + x * off * first, y: a.y + y * off * first)
                points[index + 1] = CGPoint(x: b.x - x * off * (1 - first), y: b.y - y * off * (1 - first))
            }
        }
    }
}

/// The way from one kingdom to the next: where its road runs, what stands beside it and what floats round it. Everything is placed once and
/// stays there, so that levels are easy to read and to tap; only light, water, flags, islands and air move.
struct CrossingPlan {
    struct Thing { let art: String, foot: CGPoint, width: CGFloat }
    let realm: AtlasRealm
    /// From the last level of the kingdom below up to the portal, and from there to the first level above.
    let before: [CGPoint], after: [CGPoint]
    /// The road is laid from this point of `before` on; before it there is only light.
    let bridge: Thing
    let portal: Thing
    let islands: [Thing]
    let lamps: [Thing]
    let flags: [Thing]

    var portalMiddle: CGPoint { CGPoint(x: portal.foot.x, y: portal.foot.y + portal.width * 0.42) }

    /// How high the way over a bridge runs, at both ends and in the middle, as shares of its picture.
    static let deck: [String: (end: CGFloat, middle: CGFloat, shape: CGFloat)] = ["BridgeFlower": (0.42, 0.74, 246.0 / 640), "BridgeIce": (0.44, 0.76, 306.0 / 620), "BridgeCoral": (0.44, 0.72, 297.0 / 640), "BridgeLava": (0.52, 0.80, 295.0 / 620)]

    private static func over(_ bridge: Thing, leftwards: Bool) -> [CGPoint] {
        let deck = Self.deck[bridge.art] ?? (0.42, 0.76, 0.42), high = bridge.width * deck.shape
        let way = [CGPoint(x: bridge.foot.x + bridge.width * 0.36, y: bridge.foot.y + high * deck.end), CGPoint(x: bridge.foot.x, y: bridge.foot.y + high * deck.middle), CGPoint(x: bridge.foot.x - bridge.width * 0.36, y: bridge.foot.y + high * deck.end)]
        return leftwards ? way : way.reversed()
    }

    static func into(_ realm: AtlasRealm) -> CrossingPlan? {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        func thing(_ art: String, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat) -> Thing { Thing(art: art, foot: p(x, y), width: width) }
        switch realm {
        case .emerald: return nil
        case .crystal:
            let bridge = thing("BridgeFlower", 322, 628, 148)
            return CrossingPlan(realm: realm, before: [p(414, 548), p(424, 590), p(406, 632)] + over(bridge, leftwards: true), after: [p(164, 690), p(150, 712)], bridge: bridge, portal: thing("PortalIce", 214, 642, 112),
                                islands: [thing("IsleCloud", 56, 668, 62), thing("IsleFalls", 398, 676, 70)], lamps: [thing("RoadLamp", 424, 648, 20), thing("RoadPost", 262, 664, 17)], flags: [thing("RoadFlag", 326, 706, 34)])
        case .celestial:
            let bridge = thing("BridgeIce", 324, 1_304, 150)
            return CrossingPlan(realm: realm, before: [p(256, 1_110), p(226, 1_146), p(236, 1_186), p(300, 1_208), p(382, 1_226), p(420, 1_266), p(410, 1_306)] + over(bridge, leftwards: true), after: [p(160, 1_384), p(136, 1_402)], bridge: bridge, portal: thing("PortalCloud", 214, 1_324, 124),
                                islands: [thing("IsleCrystal", 330, 1_146, 58), thing("IsleFalls", 128, 1_166, 80), thing("IsleCloud", 40, 1_386, 58)], lamps: [thing("RoadLamp", 268, 1_214, 20), thing("RoadPost", 404, 1_248, 17), thing("RoadCrystalBlue", 206, 1_168, 26)], flags: [thing("RoadBanner", 432, 1_290, 26), thing("RoadFlag", 326, 1_396, 34)])
        case .sapphire:
            let bridge = thing("BridgeCoral", 320, 1_998, 148)
            return CrossingPlan(realm: realm, before: [p(386, 1_884), p(420, 1_920), p(424, 1_966), p(408, 1_998)] + over(bridge, leftwards: true), after: [p(150, 2_052), p(96, 2_068), p(48, 2_096)], bridge: bridge, portal: thing("PortalShell", 208, 2_010, 114),
                                islands: [thing("IsleCloud", 44, 1_996, 66), thing("IsleCrystal", 402, 2_066, 50)], lamps: [thing("RoadLamp", 398, 1_934, 20), thing("RoadPost", 104, 2_080, 17)], flags: [thing("RoadFlag", 322, 2_084, 34)])
        case .ember:
            let bridge = thing("BridgeLava", 196, 2_622, 150)
            return CrossingPlan(realm: realm, before: [p(118, 2_474), p(52, 2_492), p(22, 2_536), p(40, 2_584), p(100, 2_620)] + over(bridge, leftwards: false), after: [p(376, 2_690), p(368, 2_724), p(290, 2_736), p(180, 2_730), p(94, 2_742)], bridge: bridge, portal: thing("PortalLava", 312, 2_622, 116),
                                islands: [thing("IsleCrystal", 404, 2_612, 50), thing("IsleCloud", 62, 2_668, 60)], lamps: [thing("RoadLamp", 74, 2_612, 20), thing("RoadPost", 258, 2_748, 17), thing("RoadLamp", 132, 2_744, 20)], flags: [thing("RoadBanner", 196, 2_704, 26)])
        }
    }

    /// The points of the whole way, station to station.
    var points: [CGPoint] { [AtlasWorld.position(of: realm.levels.lowerBound - 1)] + before + [CGPoint(x: portal.foot.x, y: portal.foot.y + portal.width * 0.20)] + after + [AtlasWorld.position(of: realm.levels.lowerBound)] }
}

/// A curve with a length: gives the place and the direction at every share of the way.
struct CrossingPath {
    let points: [CGPoint]
    private let lengths: [CGFloat]
    var length: CGFloat { lengths.last ?? 0 }

    init(_ points: [CGPoint]) {
        self.points = points
        var sum: CGFloat = 0
        lengths = [0] + zip(points, points.dropFirst()).map { a, b in sum += hypot(b.x - a.x, b.y - a.y); return sum }
    }

    func at(_ share: CGFloat) -> (place: CGPoint, along: CGVector) {
        guard points.count > 1, length > 0 else { return (points.first ?? .zero, CGVector(dx: 0, dy: 1)) }
        let want = min(1, max(0, share)) * length
        var low = 1, high = points.count - 1
        while low < high { let middle = (low + high) / 2; if lengths[middle] >= want { high = middle } else { low = middle + 1 } }
        let a = points[low - 1], b = points[low], span = max(0.001, lengths[low] - lengths[low - 1]), t = (want - lengths[low - 1]) / span
        return (CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t), CGVector(dx: (b.x - a.x) / span, dy: (b.y - a.y) / span))
    }
    /// The share of the way nearest to a place.
    func share(near place: CGPoint) -> CGFloat {
        let index = points.indices.min { hypot(points[$0].x - place.x, points[$0].y - place.y) < hypot(points[$1].x - place.x, points[$1].y - place.y) } ?? 0
        return length > 0 ? lengths[index] / length : 0
    }
}

/// The way between two kingdoms as it stands on the map: a paved road, a bridge, a portal, and light that runs towards the next kingdom.
@MainActor
final class KingdomRoad {
    private struct Slab { let top: SKSpriteNode, foot: SKSpriteNode, share: CGFloat; var lit: CGFloat = 0, pop: MeshSpring }
    private struct Isle { let node: SKNode, body: SKSpriteNode, home: CGPoint, seed: CGFloat; var rise = MeshSpring(pace: 2.2, calm: 0.16), aside = MeshSpring(pace: 1.7, calm: 0.2) }
    private struct Lamp { let node: SKSpriteNode, glow: SKSpriteNode, share: CGFloat, seed: CGFloat }
    private struct Runner { let node: SKSpriteNode; var share: CGFloat; let pace: CGFloat, strand: CGFloat, seed: CGFloat }

    let plan: CrossingPlan, path: CrossingPath
    var realm: AtlasRealm { plan.realm }
    let root = SKNode()
    private let portal = SKNode(), inside = SKNode(), light: UIColor
    private var slabs: [Slab] = [], isles: [Isle] = [], lamps: [Lamp] = []
    private var flags: [LivingMesh] = []
    private var ribbons: [(node: SKSpriteNode, width: CGFloat, phase: CGFloat, alpha: CGFloat)] = []
    private var arrows: [Runner] = [], sparks: [Runner] = []
    private var bridge = SKSpriteNode(), gateArt = SKSpriteNode()
    private var swirls: [(node: SKSpriteNode, turn: CGFloat)] = [], pulses: [(node: SKSpriteNode, phase: CGFloat)] = []
    private var halo = SKSpriteNode(), heart = SKSpriteNode()
    private var clock: CGFloat = 0
    /// How far the light has come, from the kingdom below upwards.
    private var built: CGFloat, goal: CGFloat, pace: CGFloat = 0
    private(set) var isOpen: Bool
    private let detail: SceneryDetail, low: CGFloat, high: CGFloat
    /// Where the portal stands on the way.
    let gateShare: CGFloat
    private static let columns = 30
    private static let rest: [SIMD2<Float>] = (0...2).flatMap { row in (0...columns).map { SIMD2(Float($0) / Float(columns), Float(row) / 2) } }
    private static let night = UIColor(red: 0.17, green: 0.12, blue: 0.36, alpha: 1)
    static let gold = UIColor(red: 1, green: 0.78, blue: 0.28, alpha: 1), pink = UIColor(red: 1, green: 0.44, blue: 0.86, alpha: 1)

    init?(into realm: AtlasRealm, isOpen: Bool, light: UIColor, detail: SceneryDetail, on world: SKNode) {
        guard let plan = CrossingPlan.into(realm) else { return nil }
        self.plan = plan
        self.isOpen = isOpen
        self.light = light
        self.detail = detail
        path = CrossingPath(AtlasWorld.smooth(plan.points, segments: 10))
        built = isOpen ? 1 : 0
        goal = built
        low = (path.points.map(\.y).min() ?? 0) - 90
        high = (path.points.map(\.y).max() ?? 0) + 90
        gateShare = path.share(near: CGPoint(x: plan.portal.foot.x, y: plan.portal.foot.y + plan.portal.width * 0.20))
        world.addChild(root)
        pave()
        buildBridge()
        buildPortal(light)
        buildIslands()
        buildDecorations()
        buildLight()
        draw(0, wind: { _ in CGVector(dx: 0, dy: 0) })
    }

    private func sprite(_ art: String, width: CGFloat, foot: CGPoint, z: CGFloat, on parent: SKNode? = nil) -> SKSpriteNode {
        let texture = RealmArt.texture(art), node = SKSpriteNode(texture: texture)
        node.size = CGSize(width: width, height: width * texture.size().height / max(1, texture.size().width))
        node.anchorPoint = CGPoint(x: 0.5, y: 0)
        node.position = foot
        node.zPosition = z
        (parent ?? root).addChild(node)
        return node
    }
    private func shine(_ art: String, size: CGSize, colour: UIColor, alpha: CGFloat, z: CGFloat, on parent: SKNode) -> SKSpriteNode {
        let node = SKSpriteNode(texture: RealmArt.texture(art))
        node.size = size
        node.color = colour
        node.colorBlendFactor = 1
        node.blendMode = .add
        node.alpha = alpha
        node.zPosition = z
        parent.addChild(node)
        return node
    }

    /// Slabs of road, each bent once along the curve. They never move, so the way stays easy to see. A dark twin below gives them weight.
    private func pave() {
        let first = 14 / max(1, path.length), last = 1 - first, texture = RealmArt.texture("RoadTile"), wide: CGFloat = 45, long = wide * texture.size().width / max(1, texture.size().height)
        let count = max(1, Int(((last - first) * path.length / long).rounded())), columns = 6, rows = 2
        let rest = (0...rows).flatMap { row in (0...columns).map { SIMD2(Float($0) / Float(columns), Float(row) / Float(rows)) } }
        for index in 0..<count {
            let from = first + (last - first) * CGFloat(index) / CGFloat(count), to = first + (last - first) * CGFloat(index + 1) / CGFloat(count), middle = (from + to) / 2, centre = path.at(middle).place
            // The bridge has a way of its own, and in the portal there is only light.
            let deck = plan.bridge.width * 0.35
            if abs(centre.x - plan.bridge.foot.x) < deck, centre.y > plan.bridge.foot.y - 4, centre.y < plan.bridge.foot.y + plan.bridge.width * 0.5 { continue }
            if abs(centre.x - plan.portal.foot.x) < plan.portal.width * 0.24, abs(centre.y - plan.portal.foot.y - 20) < 36 { continue }
            func lay(_ drop: CGFloat, z: CGFloat) -> SKSpriteNode {
                let slab = SKSpriteNode(texture: texture)
                slab.anchorPoint = CGPoint(x: 0.5, y: 0.5)
                slab.size = CGSize(width: 100, height: 100)
                slab.position = CGPoint(x: centre.x, y: centre.y - drop)
                slab.zPosition = z
                slab.net = SKWarpGeometryGrid(columns: columns, rows: rows, sourcePositions: rest, destinationPositions: rest.map { point in
                    let (p, d) = path.at(from + (to - from) * CGFloat(point.x) * 1.012), side = (CGFloat(point.y) - 0.5) * wide
                    return SIMD2(Float((p.x - d.dy * side - centre.x) / 100 + 0.5), Float((p.y + d.dx * side * 0.92 - centre.y) / 100 + 0.5))
                })
                root.addChild(slab)
                return slab
            }
            let depth = -28 - centre.y * 0.001, foot = lay(8, z: depth - 0.5), top = lay(0, z: depth)
            foot.color = UIColor(red: 0.20, green: 0.10, blue: 0.30, alpha: 1)
            foot.colorBlendFactor = 0.86
            slabs.append(Slab(top: top, foot: foot, share: middle, lit: isOpen ? 1 : 0, pop: MeshSpring(pace: 15, calm: 0.3)))
        }
    }

    private func buildBridge() {
        bridge = sprite(plan.bridge.art, width: plan.bridge.width, foot: plan.bridge.foot, z: -27.5)
        if plan.bridge.art == "BridgeLava" { bridge.shader = RealmArt.motionShader(mask: "BridgeLavaMotion", isFarPlane: false, vitality: 1, motion: detail > .still, isLava: true) }
    }

    private func buildPortal(_ light: UIColor) {
        portal.position = plan.portal.foot
        portal.zPosition = -26.5
        root.addChild(portal)
        if isOpen { fillPortal(light) } else { gateArt = sprite("PortalLocked", width: plan.portal.width * 1.18, foot: CGPoint(x: 0, y: -8), z: 0, on: portal) }
    }

    /// The closed gate melts away while the open one grows bright in its place.
    func wakePortal() {
        guard swirls.isEmpty else { return }
        let shut = gateArt
        shut.zPosition = 0.2
        fillPortal(light)
        inside.alpha = 0
        inside.setScale(0.92)
        func ease(_ action: SKAction) -> SKAction { action.timingMode = .easeInEaseOut; return action }
        inside.run(.group([ease(.fadeIn(withDuration: 0.7)), ease(.scale(to: 1, duration: 0.9))]))
        shut.run(.sequence([.wait(forDuration: 0.15), .group([ease(.fadeOut(withDuration: 0.95)), ease(.scale(to: 1.16, duration: 0.95))]), .removeFromParent()]))
    }

    private func fillPortal(_ light: UIColor) {
        let width = plan.portal.width, portal = inside
        if inside.parent == nil { self.portal.addChild(inside) }
        gateArt = sprite(plan.portal.art, width: width, foot: .zero, z: 0, on: inside)
        let middle = CGPoint(x: 0, y: width * 0.36), side = width * 0.52
        heart = shine("FXGlow", size: CGSize(width: width * 1.5, height: width * 1.5), colour: light, alpha: 0.5, z: 0.01, on: portal)
        heart.position = middle
        // The inside turns: two wheels of rays against each other, and a ring of stars.
        for (index, item) in [("FXRays", side, CGFloat(0.55)), ("FXRays", side * 0.8, -0.8), ("RingStars", side * 0.86, 0.45)].enumerated() {
            let wheel = shine(item.0, size: CGSize(width: item.1, height: item.1), colour: index == 1 ? .white : light, alpha: index == 2 ? 0.9 : 0.27, z: 0.02 + CGFloat(index) * 0.01, on: portal)
            wheel.position = middle
            if index == 2 { wheel.colorBlendFactor = 0.25 }
            swirls.append((wheel, item.2))
        }
        // Rings of light grow out of it and fade.
        for index in 0..<2 {
            let ring = shine("FXRing", size: CGSize(width: side, height: side * 1.15), colour: light, alpha: 0, z: 0.05, on: portal)
            ring.position = middle
            pulses.append((ring, CGFloat(index) * 0.5))
        }
        halo = shine("RingGalaxy", size: CGSize(width: width * 1.28, height: width * 0.62), colour: light, alpha: 0.55, z: -0.02, on: portal)
        halo.colorBlendFactor = 0.3
        halo.position = CGPoint(x: 0, y: width * 0.07)
    }

    private func buildIslands() {
        for (index, item) in plan.islands.enumerated() {
            let node = SKNode(), body = sprite(item.art, width: item.width, foot: .zero, z: 0, on: node), seed = CGFloat(AtlasLandmark.pace(index + realm.rawValue * 5, 93, from: 0, to: 1))
            node.position = item.foot
            node.zPosition = -31 - CGFloat(index) * 0.1
            if item.art == "IsleFalls" { body.shader = RealmArt.motionShader(mask: "IsleFallsMotion", isFarPlane: false, vitality: 1, motion: detail > .still) }
            root.addChild(node)
            isles.append(Isle(node: node, body: body, home: item.foot, seed: seed))
        }
    }

    private func buildDecorations() {
        for (index, item) in plan.lamps.enumerated() {
            let lamp = sprite(item.art, width: item.width, foot: item.foot, z: -26 - item.foot.y * 0.001), isCrystal = item.art.hasPrefix("RoadCrystal"), isPost = item.art == "RoadPost"
            let glow = shine("FXGlow", size: CGSize(width: 74, height: 74), colour: isCrystal ? UIColor(red: 0.40, green: 0.80, blue: 1, alpha: 1) : isPost ? Self.pink : Self.gold, alpha: 0, z: 0.01, on: lamp)
            glow.position = CGPoint(x: 0, y: lamp.size.height * (isPost ? 0.84 : isCrystal ? 0.5 : 0.66))
            lamps.append(Lamp(node: lamp, glow: glow, share: path.share(near: item.foot), seed: CGFloat(AtlasLandmark.pace(index + realm.rawValue * 3, 95, from: 0, to: 1))))
        }
        for (index, item) in plan.flags.enumerated() {
            // It hangs from its upper edge, on a thread of light.
            let flag = sprite(item.art, width: item.width, foot: item.foot, z: -25.5)
            flag.anchorPoint = CGPoint(x: 0.5, y: 1)
            flags.append(LivingMesh(flag, as: .flag, seed: CGFloat(AtlasLandmark.pace(index + realm.rawValue, 97, from: 0, to: 1)), sail: 1.4))
        }
    }

    private func buildLight() {
        for (index, item) in [(Self.gold, CGFloat(24), CGFloat(0.24)), (Self.pink, 17, 0.34), (UIColor.white, 4, 0.30)].enumerated() {
            let ribbon = shine("MagicRibbon", size: CGSize(width: 100, height: 100), colour: item.0, alpha: item.2, z: -24.5 + CGFloat(index) * 0.01, on: root)
            ribbon.anchorPoint = .zero
            ribbons.append((ribbon, item.1, CGFloat(index) * 2.1, item.2))
        }
        guard detail > .still else { return }
        let steps = Int(path.length / (detail == .full ? 58 : 110))
        for index in 0..<steps {
            let arrow = shine("RoadArrow", size: CGSize(width: 24, height: 16), colour: Self.gold, alpha: 0, z: -24.2, on: root)
            arrow.colorBlendFactor = 0.35
            arrows.append(Runner(node: arrow, share: CGFloat(index) / CGFloat(steps), pace: 46, strand: 0, seed: 0))
        }
        for index in 0..<Int(20 * detail.share) {
            let side = CGFloat(AtlasLandmark.pace(index, 83, from: 7, to: 18)), spark = shine("FXSpark", size: CGSize(width: side, height: side), colour: index.isMultiple(of: 3) ? .white : index.isMultiple(of: 2) ? Self.gold : Self.pink, alpha: 0, z: -24, on: root)
            sparks.append(Runner(node: spark, share: CGFloat(index) / 20, pace: CGFloat(AtlasLandmark.pace(index, 85, from: 50, to: 86)), strand: index.isMultiple(of: 2) ? 0 : .pi, seed: CGFloat(AtlasLandmark.pace(index, 87, from: 0, to: 1))))
        }
    }

    /// The light sets out, and slab after slab wakes up on its way.
    func open(in seconds: CGFloat) {
        isOpen = true
        goal = 1
        pace = 1 / max(0.1, seconds)
    }

    /// Somebody passes or taps: lamps flare, islands give way.
    @discardableResult func stir(at place: CGPoint, reach: CGFloat = 70, force: CGFloat = 30) -> Bool {
        var found = false
        for index in isles.indices {
            let x = isles[index].node.position.x - place.x, y = isles[index].node.position.y + isles[index].body.size.height / 2 - place.y, far = hypot(x, y)
            guard far < reach + isles[index].body.size.width / 2 else { continue }
            isles[index].rise.speed -= force
            isles[index].aside.speed += (x < 0 ? -1 : 1) * force * 0.6
            found = true
        }
        for index in slabs.indices where slabs[index].lit > 0.5 && hypot(slabs[index].top.position.x - place.x, slabs[index].top.position.y - place.y) < reach * 0.8 { slabs[index].pop.speed += 1.6; found = true }
        for flag in flags where hypot(flag.sprite.position.x - place.x, flag.sprite.position.y - place.y) < reach + 20 { flag.push(1.4); found = true }
        return found
    }

    func show(_ visible: ClosedRange<CGFloat>) {
        let shown = high > visible.lowerBound && low < visible.upperBound
        if root.isHidden == shown { root.isHidden = !shown; root.isPaused = !shown }
    }

    func live(_ step: CGFloat, wind: (CGPoint) -> CGVector) {
        guard !root.isHidden, step > 0 else { return }
        clock += step
        if built < goal { built = min(goal, built + pace * step) }
        for index in slabs.indices {
            let wants: CGFloat = isOpen && built >= slabs[index].share ? 1 : 0
            if wants > 0, slabs[index].lit == 0 { slabs[index].pop.speed += 3.4 }
            slabs[index].lit += (wants - slabs[index].lit) * min(1, step * 7)
            slabs[index].pop.move(step, towards: 0)
        }
        for index in isles.indices {
            let seed = isles[index].seed, air = wind(isles[index].home)
            isles[index].rise.move(step, towards: 6.5 * sin(clock * 0.62 + seed * 6.283) + air.dy * 0.12)
            isles[index].aside.move(step, towards: 5 * sin(clock * 0.37 + seed * 11) + air.dx * 0.16)
        }
        for flag in flags { flag.live(step, wind: wind(flag.sprite.position)) }
        draw(step, wind: wind)
    }

    private func draw(_ step: CGFloat, wind: (CGPoint) -> CGVector) {
        for slab in slabs {
            // By night the road is only a promise; behind a closed portal nothing of it is seen.
            let isBeyond = slab.share > gateShare, night = 1 - slab.lit, flash = max(0, slab.pop.place) * 2.4
            for (node, isTop) in [(slab.top, true), (slab.foot, false)] {
                node.alpha = isBeyond ? slab.lit : 1
                if isTop { node.color = flash > 0.02 ? .white : Self.night; node.colorBlendFactor = flash > 0.02 ? min(0.7, flash) : 0.13 + night * 0.40 }
                node.setScale(1 + slab.pop.place * 0.5)
            }
        }
        let dim = isOpen || built > 0 ? 1 - min(1, built * 2.5) : 1
        if bridge.shader == nil { bridge.color = Self.night; bridge.colorBlendFactor = isOpen ? dim * 0.6 : 0.6 } else { bridge.alpha = 1 }
        for (index, ribbon) in ribbons.enumerated() {
            let reach = isOpen ? max(0.02, built) : gateShare, half = ribbon.width / 2
            var to: [SIMD2<Float>] = []
            to.reserveCapacity((Self.columns + 1) * 3)
            for row in 0...2 {
                for column in 0...Self.columns {
                    let share = CGFloat(column) / CGFloat(Self.columns) * reach, (p, d) = path.at(share), along = share * path.length
                    let wave = (5 * sin(along / 31 - clock * 2.1 + ribbon.phase) + 2.4 * sin(along / 15 + clock * 2.9 + ribbon.phase * 1.7)) * (index == 2 ? 0.5 : 1)
                    let side = (CGFloat(row) - 1) * half * (1 + 0.26 * sin(along / 24 - clock * 2.6 + ribbon.phase)) + wave
                    to.append(SIMD2(Float((p.x - d.dy * side) / 100), Float((p.y + d.dx * side) / 100)))
                }
            }
            ribbon.node.net = SKWarpGeometryGrid(columns: Self.columns, rows: 2, sourcePositions: Self.rest, destinationPositions: to)
            ribbon.node.alpha = ribbon.alpha * (isOpen ? 1 : 0.14) * (0.84 + 0.16 * sin(clock * 1.9 + ribbon.phase))
        }
        for index in arrows.indices {
            arrows[index].share += arrows[index].pace * step / max(1, path.length)
            if arrows[index].share > 1 { arrows[index].share -= 1 }
            let share = arrows[index].share, (p, d) = path.at(share), node = arrows[index].node
            node.position = p
            node.zRotation = atan2(d.dy, d.dx)
            node.color = share < 0.5 ? Self.gold : Self.pink
            node.alpha = isOpen && share <= built ? 0.85 * min(1, share * 12) * min(1, (1 - share) * 12) * min(1, abs(share - gateShare) * 26) : 0
        }
        for index in sparks.indices {
            sparks[index].share += sparks[index].pace * step / max(1, path.length)
            if sparks[index].share > 1 { sparks[index].share -= 1 }
            let spark = sparks[index], (p, d) = path.at(spark.share), turn = spark.share * path.length / 26 + spark.strand + clock * 0.8, side = 17 * sin(turn) + 3 * sin(clock * 3 + spark.seed * 20)
            // Two strands wind round each other: what is behind is smaller and darker.
            let near = 0.62 + 0.38 * cos(turn)
            spark.node.position = CGPoint(x: p.x - d.dy * side, y: p.y + d.dx * side + 6)
            spark.node.setScale(near)
            spark.node.zRotation = clock * 1.3 + spark.seed * 6
            spark.node.alpha = isOpen && spark.share <= built ? near * min(1, spark.share * 9) * min(1, (1 - spark.share) * 9) : 0
        }
        for isle in isles {
            isle.node.position = CGPoint(x: isle.home.x + isle.aside.place, y: isle.home.y + isle.rise.place)
            isle.node.zRotation = isle.aside.speed * 0.003 + (detail == .still ? 0 : 0.018 * sin(clock * 0.5 + isle.seed * 8))
        }
        for lamp in lamps {
            let isOn: CGFloat = isOpen && built >= lamp.share - 0.02 ? 1 : 0, breath = 0.5 + 0.5 * sin(clock * (1.6 + lamp.seed) + lamp.seed * 6.283)
            lamp.glow.alpha += ((0.42 + 0.34 * breath) * isOn - lamp.glow.alpha) * (step > 0 ? min(1, step * 6) : 1)
            lamp.glow.setScale(0.9 + 0.2 * breath)
            lamp.node.zRotation = wind(lamp.node.position).dx * 0.0011 + (detail == .still ? 0 : 0.012 * sin(clock * 0.8 + lamp.seed * 7))
            lamp.node.color = Self.night
            lamp.node.colorBlendFactor = isOn > 0 ? 0 : 0.55
        }
        for swirl in swirls { swirl.node.zRotation = clock * swirl.turn }
        for pulse in pulses {
            let t = (clock * 0.38 + pulse.phase).truncatingRemainder(dividingBy: 1)
            pulse.node.setScale(0.5 + t * 1.5)
            pulse.node.alpha = detail == .still ? 0 : 0.75 * (1 - t) * min(1, t * 6)
        }
        heart.alpha = 0.22 + 0.10 * sin(clock * 1.4)
        halo.alpha = 0.46 + 0.18 * sin(clock * 1.1 + 1)
        halo.setScale(1 + 0.04 * sin(clock * 0.8))
    }
}

/// A kingdom that has not been reached. Three depths of drifting cloud lie over it, a strange castle glows behind them, now and then
/// something large passes, and chains hold the portal shut. What waits there keeps its name until the way is open.
@MainActor
final class KingdomSeal {
    private struct Cloud { let node: SKSpriteNode, mesh: LivingMesh?, home: CGPoint, seed: CGFloat, depth: CGFloat, alpha: CGFloat, drift: CGFloat, speed: CGFloat, delay: CGFloat }
    private struct Crystal { let node: SKSpriteNode, home: CGPoint, seed: CGFloat; var rise = MeshSpring(pace: 1.9, calm: 0.2) }

    let realm: AtlasRealm
    let root = SKNode()
    private let locks = SKNode(), padlock = SKSpriteNode(texture: RealmArt.texture("GateLock"))
    private var ropes: [ChainRope] = []
    private var links: [[SKSpriteNode]] = []
    private var clouds: [Cloud] = [], crystals: [Crystal] = []
    private let castle = SKSpriteNode(texture: RealmArt.texture("CloudCastle")), door = SKSpriteNode(texture: RealmArt.texture("FXGlow")), riddle = SKNode()
    private let flash = SKSpriteNode(texture: RealmArt.texture("FXGlow")), bolt = SKSpriteNode(texture: RealmArt.texture("FXBolt"))
    private var shadow: (node: SKSpriteNode, mesh: LivingMesh)?
    private var nextShadow: CGFloat = 3, shadowAge: CGFloat = -1, nextFlash: CGFloat = 4, flashAge: CGFloat = 9
    private var clock: CGFloat = 0, dice: CastDice
    private var hang: CGPoint, going = CGVector(dx: 0, dy: 0), turn = MeshSpring(pace: 9, calm: 0.12)
    private var parted: CGFloat = 0
    private(set) var isBroken = false
    private let detail: SceneryDetail
    let gate: CGPoint, low: CGFloat, high: CGFloat, isNext: Bool
    var isGone: Bool { isBroken && parted >= 3.7 }

    /// Who may be seen as a shadow behind the clouds, and how it moves.
    static func passer(of realm: AtlasRealm) -> (art: String, body: MeshBody, width: CGFloat) {
        switch realm {
        case .emerald, .crystal: return ("LifePhoenix", .bird, 120)
        case .celestial: return ("LifeUnicorn", .bird, 128)
        case .sapphire: return ("LifeManta", .ray, 170)
        case .ember: return ("LifeDragon", .bird, 180)
        }
    }

    /// `isNext`: its portal can be seen from the kingdom below. What lies behind it is one ocean of cloud.
    init?(of realm: AtlasRealm, isNext: Bool, detail: SceneryDetail, on world: SKNode) {
        guard let plan = CrossingPlan.into(realm), let land = AtlasWorld.realms[realm] else { return nil }
        self.realm = realm
        self.detail = detail
        gate = CGPoint(x: plan.portal.foot.x, y: plan.portal.foot.y + plan.portal.width * 0.44)
        hang = CGPoint(x: gate.x, y: gate.y - 2)
        low = isNext ? plan.portal.foot.y + 74 : land.base - 70
        self.isNext = isNext
        high = realm == .ember ? AtlasWorld.height + 40 : land.landTop + 20
        dice = CastDice(UInt64(realm.rawValue) * 7_919)
        world.addChild(root)
        buildCastle(land)
        buildClouds()
        buildShadow()
        if isNext { buildLock(plan.portal.width) } else { locks.isHidden = true }
        draw()
    }

    private func buildCastle(_ land: AtlasRealmGeometry) {
        let place = CGPoint(x: AtlasWorld.width * 0.5, y: min(high - 210, (low + high) / 2 + 60))
        castle.size = CGSize(width: 372, height: 372 * castle.texture!.size().height / max(1, castle.texture!.size().width))
        castle.position = place
        castle.zPosition = -61.6
        root.addChild(castle)
        door.size = CGSize(width: 90, height: 120)
        door.color = UIColor(red: 1, green: 0.80, blue: 0.38, alpha: 1)
        door.colorBlendFactor = 1
        door.blendMode = .add
        door.position = CGPoint(x: place.x - 12, y: place.y - 34)
        door.zPosition = -61.5
        root.addChild(door)
        // The question everybody asks.
        for (offset, colour, size, z) in [(CGPoint(x: 0, y: -3), UIColor(red: 0.30, green: 0.05, blue: 0.40, alpha: 1), CGFloat(78), CGFloat(0)), (.zero, UIColor(red: 1, green: 0.93, blue: 0.70, alpha: 1), 78, 0.01)] {
            let label = SKLabelNode(fontNamed: "BreeSerif-Regular")
            label.text = "?"
            label.fontSize = size
            label.fontColor = colour
            label.verticalAlignmentMode = .center
            label.horizontalAlignmentMode = .center
            label.position = offset
            label.zPosition = z
            riddle.addChild(label)
        }
        let light = SKSpriteNode(texture: RealmArt.texture("FXGlow"))
        light.size = CGSize(width: 170, height: 170)
        light.color = UIColor(red: 1, green: 0.62, blue: 0.95, alpha: 1)
        light.colorBlendFactor = 1
        light.blendMode = .add
        light.alpha = 0.55
        light.zPosition = -0.01
        riddle.addChild(light)
        riddle.position = CGPoint(x: place.x, y: place.y + 112)
        riddle.zPosition = 27.8
        root.addChild(riddle)
    }

    private func buildClouds() {
        func cloud(_ art: String, _ place: CGPoint, _ width: CGFloat, z: CGFloat, depth: CGFloat, alpha: CGFloat, drift: CGFloat, speed: CGFloat = 0, bends: Bool, flips: Bool = false) {
            let texture = RealmArt.texture(art), node = SKSpriteNode(texture: texture), seed = CGFloat(AtlasLandmark.pace(clouds.count + realm.rawValue * 11, 99, from: 0, to: 1))
            node.size = CGSize(width: width, height: width * texture.size().height / max(1, texture.size().width))
            if flips { node.xScale = -1 }
            node.position = place
            node.zPosition = z
            node.alpha = alpha
            root.addChild(node)
            let mesh = bends && detail == .full ? LivingMesh(node, as: .cloud, seed: seed, sail: 0.4) : nil
            clouds.append(Cloud(node: node, mesh: mesh, home: place, seed: seed, depth: depth, alpha: alpha, drift: drift, speed: speed, delay: min(1.1, abs(place.y - gate.y) / 620)))
        }
        // Far: a still, dark ocean of cloud that closes the whole kingdom off, open only round the castle.
        var row = 0, y = low + 20
        while y < high + 30 {
            // Round the castle the ocean opens.
            let above = y - castle.position.y, nearCastle = above > -44 && above < 120
            cloud("CloudBank\(row % 5 + 1)", CGPoint(x: row.isMultiple(of: 2) ? 150 : 292, y: y), 560, z: (nearCastle ? -63 : -61.4) + CGFloat(row) * -0.004, depth: 0.16, alpha: nearCastle ? 0.7 : 0.96, drift: 13, bends: false, flips: row % 4 > 1)
            row += 1
            y += 62
        }
        // Middle: rolling clouds at both sides, and one great whirl.
        cloud("CloudVortex", CGPoint(x: 226, y: low + (castle.position.y - low) * 0.42), 300, z: -12, depth: 0.04, alpha: 0.95, drift: 9, bends: true)
        row = 0
        y = low + 34
        while y < high {
            let isLeft = row.isMultiple(of: 2), art = ["CloudPuff1", "CloudCurl1", "CloudPuff2", "CloudCurl2"][row % 4], isOpenSky = abs(y - castle.position.y) < 100
            cloud(art, CGPoint(x: isLeft ? (isOpenSky ? 22 : 74) : (isOpenSky ? 420 : 368), y: y), 168 + CGFloat(row * 29 % 60), z: 3 + CGFloat(row) * 0.02, depth: -0.05, alpha: 0.97, drift: 17, bends: true, flips: !isLeft)
            row += 1
            y += 74
        }
        // Near: quick wisps across the whole width.
        for index in 0..<(detail == .full ? 5 : 2) {
            let share = (CGFloat(index) + 0.5) / (detail == .full ? 5 : 2)
            cloud("CloudWisp\(index % 2 + 1)", CGPoint(x: CGFloat(index) * 170, y: low + (high - low) * share), 190 + CGFloat(index * 23 % 60), z: 27.5, depth: -0.22, alpha: 0.72, drift: 0, speed: detail == .still ? 0 : (index.isMultiple(of: 2) ? 1 : -1) * CGFloat(AtlasLandmark.pace(index, 101, from: 13, to: 31)), bends: false, flips: !index.isMultiple(of: 2))
        }
        for index in 0..<2 {
            let isle = SKSpriteNode(texture: RealmArt.texture("CloudIsle")), place = CGPoint(x: index == 0 ? 96 : 356, y: castle.position.y - 118 - CGFloat(index) * 44)
            isle.size = CGSize(width: 86, height: 86 * isle.texture!.size().height / max(1, isle.texture!.size().width))
            isle.position = place
            isle.zPosition = 4.5
            root.addChild(isle)
            crystals.append(Crystal(node: isle, home: place, seed: CGFloat(index) * 0.4 + 0.1))
        }
        for index in 0..<(detail == .still ? 2 : 5) {
            let stone = SKSpriteNode(texture: RealmArt.texture("MistCrystal")), side = CGFloat(AtlasLandmark.pace(index, 103, from: 13, to: 25)), place = CGPoint(x: CGFloat(AtlasLandmark.pace(index, 105, from: 40, to: 400)), y: low + (high - low) * (CGFloat(index) + 0.5) / 5)
            stone.size = CGSize(width: side, height: side * 1.55)
            stone.position = place
            stone.zPosition = 5
            root.addChild(stone)
            crystals.append(Crystal(node: stone, home: place, seed: CGFloat(AtlasLandmark.pace(index, 107, from: 0, to: 1))))
        }
        flash.size = CGSize(width: 260, height: 200)
        flash.color = UIColor(red: 0.86, green: 0.66, blue: 1, alpha: 1)
        flash.colorBlendFactor = 1
        flash.blendMode = .add
        flash.alpha = 0
        flash.zPosition = 3.9
        root.addChild(flash)
        let shape = bolt.texture!.size()
        bolt.size = CGSize(width: 74 * shape.width / max(1, shape.height), height: 74)
        bolt.color = UIColor(red: 1, green: 0.86, blue: 1, alpha: 1)
        bolt.colorBlendFactor = 1
        bolt.blendMode = .add
        bolt.alpha = 0
        bolt.zPosition = 3.95
        root.addChild(bolt)
    }

    private func buildShadow() {
        guard detail > .still else { return }
        let who = Self.passer(of: realm), texture = RealmArt.texture(who.art), node = SKSpriteNode(texture: texture)
        node.size = CGSize(width: who.width, height: who.width * texture.size().height / max(1, texture.size().width))
        node.color = UIColor(red: 0.17, green: 0.09, blue: 0.34, alpha: 1)
        node.colorBlendFactor = 0.96
        node.alpha = 0
        node.zPosition = -61.2
        root.addChild(node)
        shadow = (node, LivingMesh(node, as: who.body, seed: 0.3, sail: 0))
    }

    private func buildLock(_ width: CGFloat) {
        locks.zPosition = 28.5
        root.addChild(locks)
        // Four chains, from the corners of the portal to the padlock in the middle.
        let wide = width * 0.44, up = width * 0.36
        for corner in [CGPoint(x: -wide, y: up), CGPoint(x: wide, y: up), CGPoint(x: -wide * 0.96, y: -up * 0.72), CGPoint(x: wide * 0.96, y: -up * 0.72)] {
            let rope = ChainRope(from: CGPoint(x: gate.x + corner.x, y: gate.y + corner.y), to: CGPoint(x: hang.x + (corner.x < 0 ? -9 : 9), y: hang.y + (corner.y > 0 ? 14 : -6)), links: 6)
            var chain: [SKSpriteNode] = []
            for index in 0..<6 {
                let isFront = index.isMultiple(of: 2), sprite = SKSpriteNode(texture: RealmArt.texture(isFront ? "ChainLinkFront" : "ChainLinkSide"))
                sprite.size = CGSize(width: isFront ? 9.5 : 4.5, height: rope.link * 1.42)
                sprite.zPosition = isFront ? 0 : 0.01
                locks.addChild(sprite)
                chain.append(sprite)
            }
            ropes.append(rope)
            links.append(chain)
        }
        padlock.size = CGSize(width: 38, height: 44)
        padlock.zPosition = 0.1
        locks.addChild(padlock)
    }

    /// A finger on the lock: it rattles and holds.
    func rattle() {
        guard !isBroken else { return }
        going.dx += dice.roll(0...1) < 0.5 ? 90 : -90
        going.dy += 50
        turn.speed += 5
        nextFlash = 0
        for index in ropes.indices { ropes[index].push(CGVector(dx: dice.roll(-2...2), dy: 1.6)) }
        if detail == .still { padlock.run(.sequence([.scale(to: 1.12, duration: 0.1), .scale(to: 1, duration: 0.15)])) }
    }

    /// The lock springs open. Chains and padlock fall by their own weight, and the clouds draw apart, first at the portal, then higher and higher.
    func shatter() {
        guard !isBroken else { return }
        isBroken = true
        going = CGVector(dx: 34, dy: 190)
        turn.speed += 9
        for index in ropes.indices {
            ropes[index].held.removeAll()
            ropes[index].push(CGVector(dx: (index.isMultiple(of: 2) ? -1 : 1) * dice.roll(1...2.6), dy: dice.roll(1.2...3.2)))
        }
        if detail == .still { parted = 9; root.isHidden = true }
    }

    /// The map was drawn anew while the clouds still draw apart.
    func stand(on world: SKNode) { root.removeFromParent(); world.addChild(root) }
    func leave() { root.removeFromParent() }

    func covers(_ place: CGPoint) -> Bool { !isBroken && (isNext && hypot(place.x - gate.x, place.y - gate.y) < 62 || place.y > low - 6 && place.y < high) }

    func show(_ visible: ClosedRange<CGFloat>) {
        let shown = high + 160 > visible.lowerBound && gate.y - 120 < visible.upperBound
        if root.isHidden == shown { root.isHidden = !shown }
        guard shown else { return }
        for cloud in clouds { let near = cloud.home.y + 190 > visible.lowerBound && cloud.home.y - 190 < visible.upperBound; if cloud.node.isHidden == near { cloud.node.isHidden = !near } }
        guard isNext else { return }
        let near = gate.y + 90 > visible.lowerBound && gate.y - 90 < visible.upperBound || isBroken
        if locks.isHidden == near { locks.isHidden = !near }
    }

    func live(_ step: CGFloat, camera: CGFloat, wind: (CGPoint) -> CGVector) {
        guard step > 0, !isGone, !root.isHidden else { return }
        clock += step
        if isBroken { parted += step }
        for cloud in clouds where !cloud.node.isHidden {
            // Each depth lags behind the scroll by its own share.
            let u = min(1, max(0, (parted - cloud.delay) / 2.3)), gone = u * u * (3 - 2 * u), side: CGFloat = cloud.home.x < AtlasWorld.width / 2 ? -1 : 1, air = wind(cloud.home)
            var x = cloud.home.x + cloud.drift * sin(clock * (0.16 + cloud.seed * 0.12) + cloud.seed * 9) + air.dx * (cloud.speed == 0 ? 0.22 : 0)
            if cloud.speed != 0 { let span = AtlasWorld.width + 340, way = (cloud.home.x + clock * cloud.speed).truncatingRemainder(dividingBy: span); x = (way < 0 ? way + span : way) - 170 }
            let lag = min(60, max(-60, (camera - cloud.home.y) * cloud.depth))
            cloud.node.position = CGPoint(x: x + side * gone * 420, y: cloud.home.y + lag + 5 * sin(clock * 0.31 + cloud.seed * 5) + gone * 60)
            cloud.node.alpha = cloud.alpha * (1 - gone)
            cloud.mesh?.live(step, wind: air)
        }
        let veil = 1 - min(1, max(0, parted / 1.6))
        castle.alpha = (0.86 + 0.10 * sin(clock * 0.5)) * veil
        door.alpha = (0.42 + 0.26 * sin(clock * 1.3) * sin(clock * 0.47)) * veil
        riddle.alpha = (0.80 + 0.20 * sin(clock * 1.1)) * max(0, 1 - parted * 2.2)
        riddle.setScale(1 + 0.05 * sin(clock * 1.1) + min(1.4, parted * 1.8))
        for index in crystals.indices {
            let seed = crystals[index].seed, air = wind(crystals[index].home), node = crystals[index].node
            crystals[index].rise.move(step, towards: 9 * sin(clock * (0.5 + seed * 0.3) + seed * 6.283) + air.dy * 0.2)
            node.position = CGPoint(x: crystals[index].home.x + 8 * sin(clock * 0.33 + seed * 12) + air.dx * 0.3, y: crystals[index].home.y + crystals[index].rise.place)
            node.zRotation = index < 2 ? 0.03 * sin(clock * 0.6 + seed * 4) : 0.35 * sin(clock * 0.45 + seed * 9)
            node.alpha = max(0, 1 - parted * 0.9)
        }
        passBy(step)
        glimmer(step)
        swing(step, wind: wind)
    }

    /// Now and then something large flies past behind the clouds. One sees only its shadow.
    private func passBy(_ step: CGFloat) {
        guard let shadow else { return }
        if shadowAge < 0 {
            nextShadow -= step
            guard nextShadow <= 0, !isBroken else { return }
            shadowAge = 0
            nextShadow = dice.roll(7...15)
            shadow.node.xScale = dice.roll(0...1) < 0.5 ? 1 : -1
        }
        shadowAge += step
        let t = shadowAge / 7.5, leads: CGFloat = shadow.node.xScale
        shadow.node.position = CGPoint(x: AtlasWorld.width / 2 - leads * (t - 0.5) * (AtlasWorld.width + 240), y: castle.position.y + 26 + 34 * sin(t * 3.4) * leads)
        shadow.node.alpha = 0.72 * min(1, t * 5) * min(1, (1 - t) * 5) * max(0, 1 - parted)
        shadow.mesh.live(step, wind: CGVector(dx: 0, dy: 0))
        if t >= 1 { shadowAge = -1; shadow.node.alpha = 0 }
    }

    /// Far lightning without thunder: the cloud lights up from inside, twice, and is dark again.
    private func glimmer(_ step: CGFloat) {
        guard detail > .still else { return }
        nextFlash -= step
        if nextFlash <= 0 {
            nextFlash = dice.roll(4...9.5)
            flashAge = 0
            let place = CGPoint(x: dice.roll(90...350), y: dice.roll((low + 60)...max(low + 61, castle.position.y - 40)))
            flash.position = place
            bolt.position = CGPoint(x: place.x + dice.roll(-20...20), y: place.y)
            bolt.zRotation = dice.roll(-0.5...0.5)
        }
        flashAge += step
        let light = flashAge < 0.09 ? flashAge / 0.09 : flashAge < 0.20 ? 1 - (flashAge - 0.09) / 0.14 : flashAge < 0.28 ? 0.2 + (flashAge - 0.20) * 9 : max(0, 0.92 - (flashAge - 0.28) * 1.9)
        flash.alpha = light * 0.75
        bolt.alpha = flashAge < 0.36 ? light * 0.9 : 0
    }

    private func swing(_ step: CGFloat, wind: (CGPoint) -> CGVector) {
        guard isNext, !locks.isHidden else { return }
        let h = min(step, 1 / 30)
        if isBroken {
            going.dy -= 720 * h
        } else {
            // The chains carry it: it hangs on a spring, moved a little by the wind.
            let air = wind(gate)
            going.dx += ((gate.x - hang.x) * 130 - going.dx * 3.4 + air.dx * 1.6) * h
            going.dy += ((gate.y - 2 - hang.y) * 130 - going.dy * 3.4) * h
        }
        hang.x += going.dx * h
        hang.y += going.dy * h
        turn.move(h, towards: isBroken ? turn.place + 0.2 : -going.dx * 0.004)
        for index in ropes.indices {
            if !isBroken { ropes[index].held[6] = CGPoint(x: hang.x + (index.isMultiple(of: 2) ? -9 : 9), y: hang.y + (index < 2 ? 14 : -6)) }
            ropes[index].move(h)
        }
        if isBroken { locks.alpha = max(0, min(1, 1.6 - parted)) }
        draw()
    }

    private func draw() {
        padlock.position = hang
        padlock.zRotation = turn.place
        for (rope, chain) in zip(ropes, links) {
            for (index, sprite) in chain.enumerated() {
                let a = rope.points[index], b = rope.points[index + 1]
                sprite.position = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
                sprite.zRotation = atan2(b.y - a.y, b.x - a.x) - .pi / 2
            }
        }
    }
}
