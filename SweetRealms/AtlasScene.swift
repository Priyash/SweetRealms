import SpriteKit
import UIKit

/// What the atlas needs to know about the player. Value type: the scene never
/// reads or mutates game state.
struct AtlasProgress: Equatable {
    var currentLevel = 1
    var highestUnlocked = 1
    var stars: [Int: Int] = [:]
    /// Added to the number on every medallion, for the second and later walks.
    var firstNumber = 1
    /// Animals that are friends already, and the stars that are won and needed for the others.
    var met: Set<CastMember> = Set(CastMember.animals)
    var quests: [CastMember: String] = [:]
}

/// Renders the living world map behind a transparent SwiftUI scroll view.
///
/// Depth layers, back to front, with their share of scroll movement:
/// sky gradient 0.1 · distant clouds and islands 0.3 · castles and waterfalls 0.6 ·
/// land, path and levels 1.0 (locked to the scroll view) · cloud banks 1.10 ·
/// blossoms framing the lens 1.38. `AtlasWorld.Layer` holds the numbers.
@MainActor
final class AtlasScene: SKScene {
    /// How far a layer lags behind the path (positive) or runs ahead of it (negative).
    private enum Plane {
        static let horizon = 1 - AtlasWorld.Layer.horizon
        static let midground = 1 - AtlasWorld.Layer.midground
        static let sea: CGFloat = 0.10
        static let bank = 1 - AtlasWorld.Layer.bank
        static let lens = 1 - AtlasWorld.Layer.lens
    }

    private struct Drifter {
        let node: SKNode
        let home: CGPoint
        let depth: CGFloat
        /// Extra sideways drift driven by time, in world units.
        let drift: CGFloat
        let phase: CGFloat
        let lean: CGFloat
        let halfHeight: CGFloat
        /// Camera height at which the piece sits exactly at `home`.
        let anchor: CGFloat
        /// Furthest the piece may sink below or rise above `home`.
        let limit: CGFloat
        let rise: CGFloat
    }

    /// A finger on a friend who still sleeps in its bubble.
    var onSleeper: ((CastMember) -> Void)?
    /// A finger on a kingdom that is still locked.
    var onSealed: ((AtlasRealm) -> Void)?
    var onMilestone: (() -> Void)?
    /// Fires when the camera settles into another realm, so sound and titles can follow.
    var onRealmEntered: ((AtlasRealm) -> Void)?

    private let world = SKNode()
    private let backdrop = SKSpriteNode(color: .black, size: .zero)
    private var drifters: [Drifter] = []
    private var landNodes: [(node: SKNode, range: ClosedRange<CGFloat>)] = []
    private var skies: [AtlasRealm: SKSpriteNode] = [:]
    private var medallions: [Int: SKNode] = [:]
    private var beads: [SKSpriteNode] = []
    private var beadPoints: [CGPoint] = []
    private var levelBeadIndex: [Int: Int] = [:]
    private let spark = SKNode()
    private let currentBeacon = SKNode()
    private var progress = AtlasProgress()
    private var contentTop: CGFloat = 0
    private var hasScrollPosition = false
    private var lastCamera: CGFloat = 0
    private var velocity: CGFloat = 0
    private var lastUpdate: TimeInterval = 0
    private var isBuilt = false
    private var pendingUnlock: Int?
    /// The level the fox is on its way to. Its station stays shut until she arrives.
    private var waiting: Int?
    /// The ways between the kingdoms, and the chains and mist over those that have not been reached.
    private var bridges: [AtlasRealm: KingdomRoad] = [:]
    private var seals: [AtlasRealm: KingdomSeal] = [:]
    /// The highest level that is open now. While a kingdom is about to open, it is still the last one before it.
    private var reached: Int { (pendingUnlock ?? (holdsShut ? waiting : nil)).map { $0 - 1 } ?? progress.highestUnlocked }
    private var holdsShut = false
    /// The kingdom that is about to open. It is already painted, unseen, behind its clouds; so when the lock breaks nothing has to be drawn
    /// anew and nothing jumps: the clouds part and the kingdom comes out of the mist, from the portal upwards.
    private var arriving: AtlasRealm?
    private var mists: [(node: SKNode, delay: Double)] = []
    /// The clouds over a kingdom have begun to part.
    var onKingdomOpened: ((AtlasRealm) -> Void)?
    private var companions: [CastNode] = []
    /// The crystal bubbles of those who are not free yet.
    private var bubbles: [CastMember: SKNode] = [:]
    /// Where each animal lives, and how tall it stands there.
    static let homes: [(member: CastMember, place: CGPoint, height: CGFloat)] = [(.petal, CGPoint(x: 382, y: 262), 66), (.nova, CGPoint(x: 64, y: 448), 70), (.skye, CGPoint(x: 132, y: 1_012), 66), (.pip, CGPoint(x: 342, y: 1_707), 76), (.hoot, CGPoint(x: 58, y: 1_669), 66)]
    /// The masters of the later kingdoms live beside the road, in the open.
    static let thrones: [(member: CastMember, place: CGPoint, height: CGFloat)] = [(.reef, CGPoint(x: 52, y: 2_336), 104), (.ember, CGPoint(x: 80, y: 3_034), 74)]
    private var delights: [Delight] = []
    private var props: [SKNode] = []
    private let life = AtlasLife()
    /// The veils of northern light over the Aurora Kingdom.
    private var veils: [SKNode] = []
    /// Blossom near the lens, and the veils: each in its own net, in the wind of the map.
    private var foliage: [(mesh: LivingMesh, node: SKNode)] = []
    private var stones: [AtlasMote.Stone] = []
    private var livesWith: TimeInterval = 0
    /// Until when the map draws at full speed.
    private var hurriesUntil: TimeInterval = 0
    private var fetched: Set<AtlasRealm> = []
    private(set) var detail = SceneryDetail.full
    private var watchers: [NSObjectProtocol] = []
    private var culledCamera: CGFloat = -.infinity
    private var propsNeedCulling = true
    private var shownRealm: AtlasRealm?
    private let mood = SKSpriteNode()
    private let light = SKSpriteNode()

    /// A small secret that answers when it is touched.
    private struct Delight {
        enum Kind { case lantern, rune, wisps }
        let node: SKNode
        let kind: Kind
        let realm: AtlasRealm
    }

    private var motionEnabled: Bool {
        !UIAccessibility.isReduceMotionEnabled && !ProcessInfo.processInfo.arguments.contains("--uitesting")
    }
    private var worldScale: CGFloat { max(0.01, size.width / AtlasWorld.width) }

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.10, green: 0.08, blue: 0.28, alpha: 1)
        scaleMode = .resizeFill
        anchorPoint = .zero
        buildIfNeeded()
        layoutWorld()
        watchTheDevice()
    }

    /// Low Power Mode, a hot phone or the player's own setting make the map calmer at once, and lively again afterwards.
    private func watchTheDevice() {
        guard watchers.isEmpty else { return }
        for name in [Notification.Name.NSProcessInfoPowerStateDidChange, ProcessInfo.thermalStateDidChangeNotification, UserDefaults.didChangeNotification, UIAccessibility.reduceMotionStatusDidChangeNotification] {
            watchers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.fitTheDevice() }
            })
        }
    }

    private func fitTheDevice() {
        guard isBuilt, SceneryDetail.now(motion: motionEnabled) != detail, pendingUnlock == nil, waiting == nil, spark.action(forKey: "flight") == nil else { return }
        rebuild()
    }

    override func willMove(from view: SKView) {
        watchers.forEach(NotificationCenter.default.removeObserver)
        watchers.removeAll()
    }

    override func didChangeSize(_ oldSize: CGSize) { layoutWorld() }

    /// Updates medallions and lighting. When `celebrating` is a level, the route
    /// lights up to it, Spark flies there and the medallion bursts open.
    func configure(_ newProgress: AtlasProgress, celebrating level: Int? = nil) {
        guard newProgress != progress || !isBuilt || level != nil else { return }
        progress = newProgress
        pendingUnlock = level
        waiting = nil
        holdsShut = false
        world.removeAction(forKey: "opening")
        guard isBuilt else { return }
        rebuild()
    }

    /// `contentTop` is the scroll content's top edge in view coordinates (y down).
    func scroll(contentTop: CGFloat) {
        self.contentTop = contentTop
        if !hasScrollPosition {
            hasScrollPosition = true
            layoutWorld()
            lastCamera = cameraY
        }
        placeWorld()
        applyParallax(time: lastUpdate)
        hurriesUntil = lastUpdate + 0.6
        pace()
    }

    /// Signs and level buttons scroll as fast as the display can; the painting under them has to keep up, or they seem to slide on it.
    /// A map that rests needs only 60 frames a second, and stays cool.
    private func pace() {
        let isBusy = lastUpdate < hurriesUntil || waiting != nil
        let rate = isBusy ? PowerSaving.boardFrameRate(PowerSaving.enabled) : PowerSaving.sceneryFrameRate(PowerSaving.enabled)
        if let view, view.preferredFramesPerSecond != rate { view.preferredFramesPerSecond = rate }
    }

    /// Pictures that are needed next are fetched in the background: the kingdom in view and its two neighbours, with every pose of those
    /// who live there. Otherwise the first scroll to a kingdom, or the first leap, would have to wait for them.
    private func fetchAhead(around realm: AtlasRealm) {
        guard motionEnabled else { return }
        for near in AtlasRealm.allCases where abs(near.rawValue - realm.rawValue) <= 1 && isOpen(near) && fetched.insert(near).inserted {
            let name = "World" + near.artName
            SKTexture.preload(["Sky" + near.artName, name + "Land", name + "Far", name + "LandMotion", name + "FarMotion"].map(RealmArt.texture)) {}
            var warm: Set<CastMember> = []
            for friend in companions where self.realm(at: friend.parent?.position.y ?? 0) == near && warm.insert(friend.member).inserted { friend.warmUp() }
        }
    }

    /// Immediate feedback under the finger while SwiftUI prepares the level sheet.
    func acknowledgeSelection(of level: Int) {
        guard let node = medallions[level] else { return }
        node.run(.sequence([.scale(to: 0.86, duration: 0.06), .scale(to: 1.16, duration: 0.12), .scale(to: 1, duration: 0.16)]))
        burst(at: node.position, tint: UIColor(red: 1, green: 0.86, blue: 0.46, alpha: 1), size: 150, shards: 10)
        life.stir(at: node.position, reach: 130, on: world)
    }

    // MARK: Construction

    private func buildIfNeeded() {
        guard !isBuilt else { return }
        isBuilt = true
        backdrop.zPosition = -200
        backdrop.anchorPoint = .zero
        addChild(backdrop)
        // Layer 0: one gradient per realm, cross-faded through the transition zones.
        for realm in AtlasRealm.allCases {
            let sky = SKSpriteNode(texture: RealmArt.texture("Sky" + realm.artName))
            sky.zPosition = -190 + CGFloat(realm.rawValue)
            addChild(sky)
            skies[realm] = sky
        }
        addChild(world)
        // Each realm has its own light: colour in the air, and a beam from its own side of the sky.
        mood.texture = RealmArt.texture("FXGlow")
        mood.zPosition = 60
        mood.blendMode = .add
        mood.colorBlendFactor = 1
        mood.alpha = 0
        addChild(mood)
        light.texture = RealmArt.texture("FXRays")
        light.blendMode = .add
        light.colorBlendFactor = 1
        light.zPosition = 61
        light.alpha = 0
        addChild(light)
        if motionEnabled { light.run(.repeatForever(.sequence([ease(.rotate(byAngle: 0.22, duration: 9)), ease(.rotate(byAngle: -0.22, duration: 9))]))) }
        rebuild()
    }

    private func rebuild() {
        world.removeAllChildren()
        mists.removeAll()
        fetched.removeAll()
        arriving = motionEnabled ? pendingUnlock.flatMap { level in AtlasRealm.allCases.dropFirst().first { $0.levels.lowerBound == level } } : nil
        drifters.removeAll()
        landNodes.removeAll()
        medallions.removeAll()
        beads.removeAll()
        companions.removeAll()
        bubbles.removeAll()
        delights.removeAll()
        props.removeAll()
        propsNeedCulling = true
        veils.removeAll()
        foliage.removeAll()
        stones = (1...Journey.length).filter { isOpen(.containing(level: $0)) }.map { AtlasMote.Stone(place: AtlasWorld.position(of: $0), reach: AtlasWorld.nodeSize(of: $0) * 0.66) }
        detail = .now(motion: motionEnabled)
        spark.removeAllChildren()
        spark.removeAllActions()
        currentBeacon.removeAllChildren()
        buildHorizon()
        // A hidden kingdom is not drawn at all: clouds, and a castle nobody knows, stand in its place.
        for (realm, sky) in skies { sky.texture = RealmArt.texture(isOpen(realm) && realm != arriving ? "Sky" + realm.artName : "SkyHidden") }
        for realm in AtlasRealm.allCases where isOpen(realm) { buildRealm(realm) }
        // Deep water below level 1, revealed only while the scroll view rubber-bands.
        let depths = SKSpriteNode(color: UIColor(red: 0.02, green: 0.15, blue: 0.19, alpha: 1), size: CGSize(width: AtlasWorld.width * 1.1, height: 420))
        depths.anchorPoint = CGPoint(x: 0.5, y: 1)
        depths.position = CGPoint(x: AtlasWorld.width / 2, y: 2)
        depths.zPosition = -49
        world.addChild(depths)
        buildNorthernLights()
        buildCloudBanks()
        buildLensFrame()
        life.build(on: world, reached: max(reached, arriving?.levels.lowerBound ?? 0), detail: detail)
        buildRoute()
        buildCrossings()
        for level in 1...Journey.length where isOpen(.containing(level: level)) { buildMedallion(level) }
        buildDelights()
        buildSpark()
        if let arriving { wrapInMist(arriving) }
        layoutWorld()
        if let shownRealm { fetchAhead(around: shownRealm) }
        if let level = pendingUnlock {
            pendingUnlock = nil
            celebrateUnlock(of: level)
        }
    }

    private func isOpen(_ realm: AtlasRealm) -> Bool { reached >= realm.levels.lowerBound || realm == arriving }
    /// Its portal can be seen, because the kingdom below it is open.
    private func isNext(_ realm: AtlasRealm) -> Bool { AtlasRealm(rawValue: realm.rawValue - 1).map(isOpen) ?? true }

    /// Everything of a kingdom that is about to open goes into a few sheets, one above the other, which can fade in one after the other.
    private func wrapInMist(_ realm: AtlasRealm) {
        guard let seal = seals[realm], let geometry = AtlasWorld.realms[realm] else { return }
        let ground = SKNode(), sheets = (0..<7).map { _ in SKNode() }
        let above = AtlasRealm(rawValue: realm.rawValue + 1).flatMap { bridges[$0]?.root }, kept = seals.values.map(\.root) + bridges.values.map(\.root) + [spark, currentBeacon]
        for node in world.children {
            if node === above { node.removeFromParent(); sheets[6].addChild(node); continue }
            guard !kept.contains(where: { $0 === node }) else { continue }
            let isGround = landNodes.contains { $0.node === node && $0.range.lowerBound == geometry.landBottom } || node.zPosition <= -100 && node.position.y > seal.low && node.zPosition == -100 - CGFloat(realm.rawValue)
            let y = node.position == .zero ? node.calculateAccumulatedFrame().midY : node.position.y
            guard isGround || y > seal.gate.y + 40 else { continue }
            node.removeFromParent()
            (isGround ? ground : sheets[min(6, max(0, Int((y - seal.gate.y) / 110)))]).addChild(node)
        }
        mists = [(ground, 0.10)] + sheets.enumerated().map { ($1, 0.30 + Double($0) * 0.16) }
        for mist in mists { mist.node.alpha = 0; mist.node.isHidden = true; world.addChild(mist.node) }
    }

    /// The kingdom comes out of the mist, and its own sky takes the place of the clouded one.
    private func liftTheMist(from realm: AtlasRealm) {
        arriving = nil
        for mist in mists {
            mist.node.isHidden = false
            mist.node.run(.sequence([.wait(forDuration: mist.delay), ease(.fadeIn(withDuration: 1.5))]))
        }
        mists.removeAll()
        guard let sky = skies[realm] else { return }
        let veiled = SKSpriteNode(texture: sky.texture, size: sky.size)
        veiled.position = sky.position
        veiled.zPosition = sky.zPosition + 0.5
        veiled.alpha = sky.alpha
        veiled.isHidden = sky.isHidden
        addChild(veiled)
        veiled.run(.sequence([ease(.fadeOut(withDuration: 2.0)), .removeFromParent()]))
        sky.texture = RealmArt.texture("Sky" + realm.artName)
    }
    private func isOpen(at y: CGFloat) -> Bool { isOpen(realm(at: y)) }

    private func vitality(of realm: AtlasRealm) -> Float {
        let cleared = min(10, max(0, reached - realm.levels.lowerBound))
        guard isOpen(realm) else { return 0.10 }
        return 0.80 + 0.20 * Float(cleared) / 10
    }

    private func buildRealm(_ realm: AtlasRealm) {
        guard let geometry = AtlasWorld.realms[realm] else { return }
        let planes = RealmPlanes(realm: realm, vitality: vitality(of: realm), motion: motionEnabled)
        let farHeight = geometry.farTop - geometry.farBottom
        planes.far.size = CGSize(width: AtlasWorld.width * 1.04, height: farHeight * 1.04)
        planes.far.zPosition = -100 - CGFloat(realm.rawValue)
        let farHome = CGPoint(x: AtlasWorld.width / 2, y: (geometry.farTop + geometry.farBottom) / 2)
        planes.far.position = farHome
        world.addChild(planes.far)
        // The castle stands in its painted place when the gap above the land is centred.
        drifters.append(Drifter(node: planes.far, home: farHome, depth: Plane.midground, drift: 0, phase: 0, lean: 0,
                                halfHeight: farHeight / 2 + 10, anchor: geometry.landTop - 90, limit: 190, rise: 80))

        let landHeight = geometry.landTop - geometry.landBottom
        planes.land.size = CGSize(width: AtlasWorld.width, height: landHeight)
        planes.land.anchorPoint = CGPoint(x: 0.5, y: 0)
        planes.land.position = CGPoint(x: AtlasWorld.width / 2, y: geometry.landBottom)
        planes.land.zPosition = -50 + CGFloat(realm.rawValue)
        world.addChild(planes.land)
        landNodes.append((planes.land, geometry.landBottom...geometry.landTop))
        if realm == .emerald {
            // Below the first level the land stands mirrored in dark water, where the menu lies over it.
            let mirror = SKSpriteNode(texture: planes.land.texture)
            mirror.size = planes.land.size
            mirror.anchorPoint = planes.land.anchorPoint
            mirror.yScale = -1
            mirror.position = CGPoint(x: AtlasWorld.width / 2, y: geometry.landBottom + 3)
            mirror.zPosition = planes.land.zPosition + 0.7
            mirror.color = UIColor(red: 0.05, green: 0.20, blue: 0.24, alpha: 1)
            mirror.colorBlendFactor = 0.35
            world.addChild(mirror)
        }

        guard motionEnabled, isOpen(realm) else { return }
        let tints: [AtlasRealm: UIColor] = [
            .emerald: UIColor(red: 1, green: 0.80, blue: 0.36, alpha: 1),
            .crystal: UIColor(red: 0.56, green: 0.88, blue: 1, alpha: 1),
            .celestial: UIColor(red: 1, green: 0.74, blue: 0.86, alpha: 1)
        ]
        // Nothing with thin wings lives under water or in the fire.
        guard tints[realm] != nil else { return }
        for index in 0..<(detail == .full ? 4 : 1) {
            let fraction = (CGFloat(index) + 0.5) / 4
            let butterfly = RealmArt.butterfly(tint: tints[realm] ?? .white,
                                               loop: CGSize(width: index.isMultiple(of: 2) ? 78 : -66, height: 40),
                                               duration: AtlasLandmark.pace(index + realm.rawValue * 4, 40, from: 6.4, to: 12.6), motion: true)
            butterfly.position = CGPoint(x: index.isMultiple(of: 2) ? 70 : 370, y: geometry.landBottom + landHeight * fraction)
            butterfly.zPosition = 26
            world.addChild(butterfly)
            props.append(butterfly)
        }
    }

    /// Curtains of light hang between the far castle and the sky. Each moves, breathes and leans in its own time.
    private func buildNorthernLights() {
        guard isOpen(.crystal) else { return }
        let curtains: [(x: CGFloat, y: CGFloat, width: CGFloat, art: Int, alpha: CGFloat, flips: Bool)] = [
            (120, 1_250, 420, 1, 0.66, false), (330, 1_296, 380, 2, 0.58, false), (210, 1_190, 500, 2, 0.30, true)
        ]
        for (index, item) in curtains.enumerated() where detail == .full || index == 0 {
            let texture = RealmArt.texture("AuroraVeil\(item.art)"), veil = SKSpriteNode(texture: texture), holder = SKNode()
            veil.size = CGSize(width: item.width, height: item.width * texture.size().height / max(1, texture.size().width))
            veil.blendMode = .add
            veil.alpha = item.alpha
            holder.xScale = item.flips ? -1 : 1
            holder.zPosition = -96 + CGFloat(index) * 0.1
            holder.addChild(veil)
            add(holder, home: CGPoint(x: item.x, y: item.y), depth: 0.22, drift: 16 + CGFloat(index) * 7, phase: CGFloat(index) * 2.3, halfHeight: veil.size.height / 2, limit: 160)
            veils.append(veil)
            guard motionEnabled else { continue }
            func pace(_ kind: Int, _ low: Double, _ high: Double) -> Double { AtlasLandmark.pace(index, 50 + kind, from: low, to: high) }
            veil.run(.repeatForever(.sequence([ease(.fadeAlpha(to: item.alpha * 0.48, duration: pace(1, 3.1, 5.9))), ease(.fadeAlpha(to: item.alpha, duration: pace(2, 2.7, 5.2)))])))
            foliage.append((LivingMesh(veil, as: .curtain, seed: CGFloat(pace(3, 0, 1)), sail: 0), holder))
        }
    }

    /// Layer 1: islands and cloud banks so distant that they barely move.
    private func buildHorizon() {
        let travel = AtlasWorld.height * AtlasWorld.Layer.horizon
        let pieces = Int(AtlasWorld.height / 165)
        for index in 0..<pieces {
            let share = CGFloat(index) / CGFloat(pieces - 1), realm = realm(at: share * AtlasWorld.height)
            let tint = Self.mood(of: realm).light, isIsland = realm != .emerald && realm != .sapphire && index.isMultiple(of: 3)
            let texture = RealmArt.texture(isIsland ? (realm == .crystal ? "FXCrystalA" : "WorldCloud2") : "WorldCloud\(index % 3 + 1)")
            let piece = SKSpriteNode(texture: texture)
            let width: CGFloat = isIsland && realm == .crystal ? 34 : 210 + CGFloat((index * 37) % 5) * 26
            piece.size = CGSize(width: width, height: width * texture.size().height / max(1, texture.size().width))
            // The Aurora Kingdom keeps a dark, clear night for its lights.
            let isNight = realm == .crystal || realm == .sapphire || realm == .ember || !isOpen(realm)
            piece.color = realm == .ember && isOpen(realm) ? UIColor(red: 0.52, green: 0.20, blue: 0.42, alpha: 1) : isNight ? UIColor(red: 0.30, green: 0.42, blue: 0.86, alpha: 1) : tint
            piece.colorBlendFactor = isNight ? 0.72 : 0.42
            piece.alpha = isNight ? 0.26 : isIsland ? 0.42 : 0.52
            piece.zPosition = -150 - CGFloat(index % 3)
            add(piece, home: CGPoint(x: [CGFloat(60), 330, 190, 400, 110][index % 5], y: -330 + (travel + 760) * share), depth: Plane.horizon,
                drift: 9 + CGFloat(index % 4) * 3, phase: CGFloat(index) * 1.1, halfHeight: 80, anchor: 0, limit: .infinity)
        }
    }

    /// Clouds hide every join, so the journey reads as one place.
    private func buildCloudBanks() {
        for (realm, seam) in AtlasRealm.allCases.dropFirst().filter(isNext).map({ ($0, AtlasWorld.border(below: $0)) }) {
            // A deep fog bank fills the whole transition zone.
            for index in 0..<8 {
                let share = CGFloat(index) / 7 - 0.5
                let fog = SKSpriteNode(texture: RealmArt.texture("WorldCloud\(index % 3 + 1)"))
                fog.size = CGSize(width: 420, height: 146)
                fog.color = Self.mood(of: realm).light
                fog.colorBlendFactor = 0.28
                fog.alpha = 0.50 * (1 - abs(share) * 1.3)
                fog.zPosition = index.isMultiple(of: 2) ? -41.5 : -36
                add(fog, home: CGPoint(x: index.isMultiple(of: 2) ? 130 : 330, y: seam + share * AtlasWorld.transitionZone * 0.8),
                    depth: index.isMultiple(of: 2) ? 0.05 : Plane.bank, drift: 22, phase: CGFloat(index) * 0.8, halfHeight: 110)
            }
            // The lower realm hangs down into the border and the upper one grows out of it.
            let hanging: [(asset: String, right: Bool, y: CGFloat, width: CGFloat, flips: Bool)] = !isOpen(realm) ? [] : realm == .ember ? [("LensCrystals", true, 60, 84, false)] : realm == .sapphire ? [("LensBlossomLeft", false, -64, 96, false), ("LensBlossomRight", true, -26, 92, false)] : realm == .crystal
                ? [("LensBlossomLeft", false, 96, 104, true), ("LensBlossomRight", true, 74, 98, true), ("LensCrystals", true, -58, 86, false)]
                : [("LensCrystals", false, 88, 92, true), ("LensBlossomRight", true, 80, 96, true), ("LensCrystals", false, -66, 80, false)]
            for (index, item) in hanging.enumerated() {
                let texture = RealmArt.texture(item.asset), sprite = SKSpriteNode(texture: texture)
                sprite.size = CGSize(width: item.width, height: item.width * texture.size().height / max(1, texture.size().width))
                let drawnOnRight = item.asset.hasSuffix("Right")
                sprite.anchorPoint = CGPoint(x: drawnOnRight ? 1 : 0, y: 0.4)
                if drawnOnRight != item.right { sprite.xScale = -1 }
                if item.flips { sprite.yScale = -1 }
                sprite.zPosition = 38
                add(sprite, home: CGPoint(x: item.right ? AtlasWorld.width + 6 : -6, y: seam + item.y), depth: -0.20, drift: 2,
                    phase: CGFloat(index) * 2.1, lean: item.right ? -1 : 1, halfHeight: 120)
                sway(sprite, drawnOnRight: drawnOnRight, isStone: item.asset == "LensCrystals", seed: index + realm.rawValue * 5)
            }
        }
        for realm in AtlasRealm.allCases.dropFirst() where isNext(realm) {
            let seam = AtlasWorld.border(below: realm)
            let banks: [(x: CGFloat, y: CGFloat, width: CGFloat, z: CGFloat, depth: CGFloat, alpha: CGFloat)] = [
                (70, 6, 330, -60, Plane.sea, 0.92), (360, 26, 360, -61, Plane.sea, 0.90), (215, 58, 300, -62, Plane.sea, 0.72),
                (40, -6, 290, -40, Plane.bank, 0.96), (404, 4, 310, -39, Plane.bank, 0.96), (222, -30, 330, -38, Plane.bank, 0.88)
            ]
            for (index, bank) in banks.enumerated() {
                let cloud = SKSpriteNode(texture: RealmArt.texture("WorldCloud\(index % 3 + 1)"))
                cloud.size = CGSize(width: bank.width, height: bank.width * 300 / 860)
                cloud.zPosition = bank.z
                cloud.alpha = bank.alpha
                if realm == .ember, isOpen(realm) {
                    // Smoke, lit from below.
                    cloud.color = UIColor(red: 0.86, green: 0.48, blue: 0.62, alpha: 1)
                    cloud.colorBlendFactor = 0.55
                }
                add(cloud, home: CGPoint(x: bank.x, y: seam + bank.y), depth: bank.depth,
                    drift: 16 + CGFloat(index) * 3, phase: CGFloat(index) * 1.3)
            }
        }
        for (index, y) in stride(from: CGFloat(330), to: AtlasWorld.height - 60, by: 285).enumerated() where isOpen(at: y) {
            let wisp = SKSpriteNode(texture: RealmArt.texture("WorldCloud\(index % 3 + 1)"))
            wisp.size = CGSize(width: 210, height: 73)
            wisp.alpha = 0.26
            wisp.zPosition = 34
            add(wisp, home: CGPoint(x: index.isMultiple(of: 2) ? -14 : 452, y: y), depth: -0.22,
                drift: 34, phase: CGFloat(index) * 0.9)
        }
    }

    /// Flowers and leaves close to the lens travel fastest and lean with the scroll.
    private func buildLensFrame() {
        let frame: [(asset: String, onRight: Bool, y: CGFloat, width: CGFloat, tint: UIColor?)] = [
            // Each piece sits where the route is on the opposite side.
            ("LensFlowersLeft", false, 84, 138, nil), ("LensMushroomsRight", true, 70, 120, nil),
            ("LensBlossomRight", true, 214, 96, nil), ("LensBlossomLeft", false, 408, 98, nil),
            ("LensCrystals", false, 812, 108, nil), ("LensCrystals", true, 1_040, 92, nil),
            ("LensBlossomRight", true, 1_190, 92, UIColor(red: 0.72, green: 0.52, blue: 1, alpha: 1)),
            ("LensBlossomLeft", false, 1_500, 92, nil),
            ("LensBlossomRight", true, 1_672, 92, UIColor(red: 1, green: 0.80, blue: 0.72, alpha: 1)),
            ("LensBlossomLeft", false, 1_862, 90, UIColor(red: 1, green: 0.86, blue: 0.70, alpha: 1)),
            ("LensBlossomRight", true, 2_446, 88, UIColor(red: 0.74, green: 0.56, blue: 1, alpha: 1)),
            ("LensCrystals", false, 2_954, 74, UIColor(red: 1, green: 0.46, blue: 0.20, alpha: 1)),
            ("LensCrystals", true, 3_116, 78, UIColor(red: 1, green: 0.40, blue: 0.22, alpha: 1))
        ]
        for (index, item) in frame.enumerated() where isOpen(at: item.y) {
            let texture = RealmArt.texture(item.asset)
            let sprite = SKSpriteNode(texture: texture)
            let ratio = texture.size().height / max(1, texture.size().width)
            sprite.size = CGSize(width: item.width, height: item.width * ratio)
            let drawnOnRight = item.asset.hasSuffix("Right")
            sprite.anchorPoint = CGPoint(x: drawnOnRight ? 1 : 0, y: 0.4)
            if drawnOnRight != item.onRight { sprite.xScale = -1 }
            if let tint = item.tint {
                sprite.color = tint
                sprite.colorBlendFactor = 0.45
            }
            sprite.zPosition = 40
            add(sprite, home: CGPoint(x: item.onRight ? AtlasWorld.width + 8 : -8, y: item.y), depth: Plane.lens,
                drift: 2.5, phase: CGFloat(index) * 1.7, lean: item.onRight ? -1 : 1, halfHeight: 130)
            sway(sprite, drawnOnRight: drawnOnRight, isStone: item.asset == "LensCrystals", seed: index)
        }
    }

    /// Branches bend in their nets; crystals are stone and only lean.
    private func sway(_ sprite: SKSpriteNode, drawnOnRight: Bool, isStone: Bool, seed: Int) {
        guard motionEnabled, !isStone else { return }
        foliage.append((LivingMesh(sprite, as: .branch(fromRight: drawnOnRight), seed: CGFloat(AtlasLandmark.pace(seed, 77, from: 0, to: 1)), sail: 0.9), sprite))
    }

    private func add(_ node: SKNode, home: CGPoint, depth: CGFloat, drift: CGFloat, phase: CGFloat,
                     lean: CGFloat = 0, halfHeight: CGFloat = 90, anchor: CGFloat? = nil, limit: CGFloat = 120) {
        node.position = home
        world.addChild(node)
        drifters.append(Drifter(node: node, home: home, depth: depth, drift: drift, phase: phase, lean: lean, halfHeight: halfHeight,
                                anchor: anchor ?? home.y, limit: limit, rise: limit))
    }

    // MARK: Route

    private func buildRoute() {
        if beadPoints.isEmpty {
            beadPoints = AtlasWorld.samples(every: 12)
            for level in 1...Journey.length {
                let target = AtlasWorld.position(of: level)
                levelBeadIndex[level] = beadPoints.indices.min { left, right in
                    distance(beadPoints[left], target) < distance(beadPoints[right], target)
                }
            }
        }
        let reached = levelBeadIndex[(pendingUnlock ?? waiting).map { max(1, $0 - 1) } ?? min(Journey.length, progress.highestUnlocked)] ?? 0
        for (index, point) in beadPoints.enumerated() {
            let bead = SKSpriteNode(texture: RealmArt.texture("FXGlow"))
            bead.size = CGSize(width: 15, height: 15)
            bead.position = point
            bead.zPosition = -20
            bead.blendMode = .add
            bead.colorBlendFactor = 1
            style(bead, lit: index <= reached)
            world.addChild(bead)
            beads.append(bead)
        }
        guard motionEnabled, reached > 12 else { return }
        let path = CGMutablePath()
        path.addLines(between: Array(beadPoints[0...reached]))
        let travel = Double(reached) * 12 / 95
        for index in 0..<min(6, 1 + reached / 26) {
            let comet = SKSpriteNode(texture: RealmArt.texture("FXSpark"))
            comet.size = CGSize(width: 34, height: 34)
            comet.color = UIColor(red: 1, green: 0.95, blue: 0.72, alpha: 1)
            comet.colorBlendFactor = 1
            comet.blendMode = .add
            comet.zPosition = -19
            comet.alpha = 0
            comet.position = beadPoints[0]
            world.addChild(comet)
            let run = SKAction.sequence([
                .fadeIn(withDuration: 0.3),
                .group([.follow(path, asOffset: false, orientToPath: false, duration: travel),
                        .repeat(.rotate(byAngle: .pi, duration: 1.2), count: max(1, Int(travel / 1.2)))]),
                .fadeOut(withDuration: 0.3)
            ])
            comet.run(.sequence([.wait(forDuration: Double(index) * travel / 6), .repeatForever(run)]))
        }
    }

    /// A bridge of light into every kingdom, and a seal on each that is still closed.
    private func buildCrossings() {
        bridges.removeAll()
        // A seal that is just breaking goes on falling while the kingdom behind it wakes up.
        seals = seals.filter { $0.value.isBroken && !$0.value.isGone }
        seals.values.forEach { $0.stand(on: world) }
        for realm in AtlasRealm.allCases.dropFirst() {
            let isOpen = isOpen(realm), isNext = isNext(realm)
            if !isOpen || realm == arriving, seals[realm] == nil { seals[realm] = KingdomSeal(of: realm, isNext: isNext, detail: detail, on: world) }
            // The road ends in the clouds at the first closed portal.
            guard isNext else { continue }
            guard let bridge = KingdomRoad(into: realm, isOpen: isOpen && realm != arriving, light: Self.mood(of: realm).light, detail: detail, on: world) else { continue }
            bridges[realm] = bridge
            // The dots of the old road make way for it, and in a hidden kingdom there are none.
            let first = levelBeadIndex[realm.levels.lowerBound - 1] ?? 0, last = isOpen ? levelBeadIndex[realm.levels.lowerBound] ?? first : beads.count - 1
            for index in first...max(first, last) { beads[index].texture = nil; beads[index].size = .zero }
        }
    }

    /// Every piece of land and whether it can be seen, for tests.
    var lands: [(piece: ObjectIdentifier, isSeen: Bool)] { landNodes.map { (ObjectIdentifier($0.node), !($0.node.parent?.isHidden ?? true)) } }
    /// Which kingdoms are locked, for tests.
    var sealed: Set<AtlasRealm> { Set(seals.filter { !$0.value.isBroken }.keys) }
    func isBridgeOpen(into realm: AtlasRealm) -> Bool { bridges[realm]?.isOpen ?? false }

    private func style(_ bead: SKSpriteNode, lit: Bool) {
        bead.color = lit ? UIColor(red: 1, green: 0.80, blue: 0.36, alpha: 1) : UIColor(red: 0.80, green: 0.84, blue: 1, alpha: 1)
        bead.alpha = lit ? 0.85 : 0.26
        bead.setScale(lit ? 1 : 0.62)
    }

    // MARK: Medallions

    private func buildMedallion(_ level: Int) {
        let unlocked = level <= progress.highestUnlocked && level != pendingUnlock && level != waiting
        let isCurrent = level == progress.currentLevel && unlocked
        let node = SKNode()
        node.position = AtlasWorld.position(of: level)
        // Nearer (lower) medallions overlap farther ones.
        node.zPosition = CGFloat(Journey.length + 1 - level) * 0.06
        populate(node, level: level, unlocked: unlocked, isCurrent: isCurrent)
        world.addChild(node)
        medallions[level] = node
    }

    private func populate(_ node: SKNode, level: Int, unlocked: Bool, isCurrent: Bool) {
        node.removeAllChildren()
        let width = AtlasWorld.nodeSize(of: level) * (isCurrent ? 1.22 : 1)
        if isCurrent { addBeacon(to: node, width: width) }
        // One frame for every level. Inside stands the number; the three stars below are the player's best result and nothing else.
        // What stands above the frame tells the kind of level: a gem for a milestone, a crown for a boss.
        let mark = LevelMark.of(level + progress.firstNumber - 1)
        let texture = RealmArt.texture(unlocked ? "NodeFrame" : "NodeFrameLocked")
        let coin = SKSpriteNode(texture: texture)
        let coinWidth = width * 1.24
        let coinHeight = coinWidth * texture.size().height / max(1, texture.size().width)
        coin.size = CGSize(width: coinWidth, height: coinHeight)
        coin.zPosition = 0.01
        node.addChild(coin)
        if let mark {
            let art = RealmArt.texture(mark.art), crest = SKSpriteNode(texture: art), across = coinWidth * (mark == .boss ? 0.46 : 0.50)
            crest.name = "mark"
            crest.size = CGSize(width: across, height: across * art.size().height / max(1, art.size().width))
            crest.anchorPoint = CGPoint(x: 0.5, y: 0)
            crest.position = CGPoint(x: 0, y: coinHeight * (mark == .boss ? 0.315 : 0.335))
            crest.zPosition = 0.045
            if !unlocked {
                crest.color = UIColor(red: 0.62, green: 0.63, blue: 0.70, alpha: 1)
                crest.colorBlendFactor = 0.86
            }
            node.addChild(crest)
            if unlocked, motionEnabled {
                // A glint runs over the gem, at another moment on every level.
                let glint = SKSpriteNode(texture: RealmArt.texture("FXSpark"))
                glint.size = CGSize(width: across * 0.7, height: across * 0.7)
                glint.position = CGPoint(x: 0, y: crest.size.height * 0.52)
                glint.blendMode = .add
                glint.alpha = 0
                glint.zPosition = 0.01
                crest.addChild(glint)
                glint.run(.repeatForever(.sequence([.wait(forDuration: AtlasLandmark.pace(level, 31, from: 2.6, to: 7.4)), .group([.fadeAlpha(to: 0.95, duration: 0.22), .rotate(byAngle: 0.7, duration: 0.5)]), .fadeOut(withDuration: 0.4)])))
            }
        }

        let face = CGPoint(x: 0, y: coinHeight * 0.085)
        if unlocked {
            let rim = UIColor(red: 0.22, green: 0.02, blue: 0.27, alpha: 0.95), words = "\(level + progress.firstNumber - 1)"
            for (offset, color, z) in [(CGPoint(x: 0, y: -1.7), rim, CGFloat(0.02)), (CGPoint(x: 1, y: -0.4), rim, 0.021),
                                       (CGPoint(x: -1, y: -0.4), rim, 0.022), (.zero, UIColor(red: 1, green: 0.98, blue: 0.95, alpha: 1), 0.03)] {
                let label = SKLabelNode(fontNamed: "BreeSerif-Regular")
                label.text = words
                label.fontSize = coinHeight * (words.count > 2 ? 0.35 : 0.43)
                label.fontColor = color
                label.verticalAlignmentMode = .center
                label.horizontalAlignmentMode = .center
                label.position = CGPoint(x: face.x + offset.x, y: face.y + offset.y)
                label.zPosition = z
                node.addChild(label)
            }
            // The frame has three empty places. Only stars that were won fill them, from the left.
            for index in 0..<min(3, progress.stars[level] ?? 0) {
                let star = SKSpriteNode(texture: RealmArt.texture("NodeStar")), side = coinWidth * 0.186
                star.name = "star"
                star.size = CGSize(width: side, height: side)
                star.position = CGPoint(x: CGFloat(index - 1) * coinWidth * 0.201, y: -coinHeight * (index == 1 ? 0.262 : 0.250))
                star.zPosition = 0.04 + CGFloat(index) * 0.001
                node.addChild(star)
            }
        } else {
            let lock = SKSpriteNode(texture: RealmArt.texture("NodeLock"))
            lock.size = CGSize(width: coinHeight * 0.42, height: coinHeight * 0.42)
            lock.position = CGPoint(x: 0, y: face.y + coinHeight * 0.01)
            lock.zPosition = 0.02
            node.addChild(lock)
        }
        if mark == .boss {
            let chest = SKSpriteNode(texture: RealmArt.texture("NavRewards"))
            chest.size = CGSize(width: width * 0.56, height: width * 0.56)
            chest.position = CGPoint(x: coinWidth * (node.position.x > AtlasWorld.width * 0.7 ? -0.52 : 0.52), y: coinHeight * 0.40)
            chest.zPosition = 0.05
            chest.alpha = unlocked ? 1 : 0.7
            node.addChild(chest)
            if motionEnabled {
                chest.run(.repeatForever(.sequence([
                    .wait(forDuration: 2.4), .rotate(toAngle: 0.14, duration: 0.07), .rotate(toAngle: -0.14, duration: 0.1),
                    .rotate(toAngle: 0.08, duration: 0.08), .rotate(toAngle: 0, duration: 0.08)
                ])))
            }
        }
        // A Realm Master stands behind the last level of its kingdom, and smiles once it has been won.
        if let master = RealmMaster.guarding(level + progress.firstNumber - 1), !Self.thrones.contains(where: { $0.member == master.member }) {
            let texture = RealmArt.texture(master.art((progress.stars[level] ?? 0) > 0 ? .friend : .proud)), tall = AtlasWorld.nodeSize(of: level) * 1.36
            let figure = SKSpriteNode(texture: texture)
            figure.size = CGSize(width: tall * texture.size().width / max(1, texture.size().height), height: tall)
            figure.anchorPoint = CGPoint(x: 0.5, y: 0)
            figure.position = CGPoint(x: coinWidth * (node.position.x > AtlasWorld.width * 0.7 ? 0.10 : -0.10), y: coinHeight * 0.36)
            figure.zPosition = 0.005
            node.addChild(figure)
            if motionEnabled {
                figure.run(.repeatForever(.sequence([ease(.scaleY(to: 1.035, duration: 1.1)), ease(.scaleY(to: 1, duration: 1.1))])))
            }
        }
        if isCurrent && motionEnabled {
            coin.run(.repeatForever(.sequence([
                ease(.scale(to: 1.05, duration: 0.8)), ease(.scale(to: 1, duration: 0.8))
            ])))
        }
    }

    private func addBeacon(to node: SKNode, width: CGFloat) {
        currentBeacon.removeFromParent()
        currentBeacon.removeAllChildren()
        currentBeacon.zPosition = -0.02
        let rays = SKSpriteNode(texture: RealmArt.texture("FXRays"))
        rays.size = CGSize(width: width * 3.6, height: width * 3.6)
        rays.color = UIColor(red: 1, green: 0.84, blue: 0.42, alpha: 1)
        rays.colorBlendFactor = 1
        rays.blendMode = .add
        rays.alpha = 0.7
        currentBeacon.addChild(rays)
        for index in 0..<2 {
            let ring = SKSpriteNode(texture: RealmArt.texture("FXRing"))
            ring.size = CGSize(width: width * 1.5, height: width * 1.15)
            ring.color = UIColor(red: 1, green: 0.90, blue: 0.56, alpha: 1)
            ring.colorBlendFactor = 1
            ring.blendMode = .add
            currentBeacon.addChild(ring)
            guard motionEnabled else { ring.alpha = 0.6; continue }
            ring.alpha = 0
            ring.run(.sequence([.wait(forDuration: Double(index) * 1.1), .repeatForever(.sequence([
                .group([.scale(to: 0.8, duration: 0), .fadeAlpha(to: 0.9, duration: 0)]),
                .group([.scale(to: 1.75, duration: 2.2), .fadeOut(withDuration: 2.2)])
            ]))]))
        }
        if motionEnabled { rays.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: 26))) }
        node.addChild(currentBeacon)
    }

    // MARK: Small discoveries

    private func buildDelights() {
        // Friends who live in the later realms wait beside their own path.
        for (character, place, height) in Self.homes where isOpen(at: place.y) {
            let isFree = progress.met.contains(character)
            let friend = CastNode(character, height: height)
            friend.plenty = 7
            friend.room = 0.6
            if !isFree { friend.base = .sleep; friend.hasWhims = false } else if character == .skye { friend.base = .leap }  // on the wing before the waterfall
            friend.xScale = place.x > AtlasWorld.width / 2 ? -1 : 1
            friend.isAnimated = motionEnabled
            friend.position = CGPoint(x: 0, y: -height / 2)
            let perch = SKNode()
            perch.addChild(friend)
            perch.position = place
            perch.zPosition = 21
            world.addChild(perch)
            companions.append(friend)
            if !isFree { enclose(friend, on: perch, height: height) }
            guard motionEnabled else { continue }
            perch.run(.repeatForever(.sequence([ease(.moveBy(x: 0, y: 6, duration: 1.6)), ease(.moveBy(x: 0, y: -6, duration: 1.6))])))
            if character == .skye, isFree { perch.run(.repeatForever(.sequence([ease(.moveBy(x: -30, y: 14, duration: 2.7)), ease(.moveBy(x: 30, y: -14, duration: 3.1))]))) }
        }
        for (index, (character, place, height)) in Self.thrones.enumerated() where isOpen(character.realm ?? .emerald) {
            let isAwake = isOpen(character.realm ?? .emerald), lord = CastNode(character, height: height), perch = SKNode()
            lord.plenty = 12
            lord.room = 0.3
            lord.isAnimated = motionEnabled
            if !isAwake { lord.base = .sleep; lord.hasWhims = false; lord.alpha = 0.55 }
            lord.position = CGPoint(x: 0, y: -height / 2)
            perch.addChild(lord)
            perch.position = CGPoint(x: place.x, y: place.y + height / 2)
            // Over the painted ground, under the lights of the road and the levels.
            perch.zPosition = -29
            world.addChild(perch)
            companions.append(lord)
            guard motionEnabled, character == .reef else { continue }
            let up = ease(.moveBy(x: 0, y: 11, duration: 2.3 + Double(index) * 0.4)), aside = ease(.moveBy(x: 9, y: 0, duration: 3.7))
            perch.run(.repeatForever(.sequence([up, ease(up.reversed())])))
            perch.run(.repeatForever(.sequence([aside, ease(aside.reversed())])))
        }
        let lanterns: [(CGFloat, CGFloat, AtlasRealm)] = [(402, 324, .emerald), (106, 468, .emerald), (402, 636, .emerald), (106, 974, .crystal), (402, 1224, .crystal), (106, 1606, .celestial), (34, 1774, .celestial), (106, 1976, .celestial), (402, 2_188, .sapphire), (404, 2_900, .ember), (34, 3_140, .ember)]
        for (index, place) in lanterns.enumerated() where isOpen(place.2) {
            let lantern = SKNode(), art = SKSpriteNode(texture: RealmArt.texture("AtlasLantern")), glow = SKSpriteNode(texture: RealmArt.texture("FXGlow"))
            art.size = CGSize(width: 26, height: 40)
            glow.size = CGSize(width: 92, height: 92)
            glow.color = Self.mood(of: place.2).light
            glow.colorBlendFactor = 1
            glow.blendMode = .add
            glow.alpha = 0.5
            glow.zPosition = -0.1
            lantern.addChild(glow)
            lantern.addChild(art)
            lantern.zPosition = 26
            add(lantern, home: CGPoint(x: place.0, y: place.1), depth: -0.16, drift: 9, phase: CGFloat(index) * 1.3, lean: 0.8, halfHeight: 60)
            delights.append(Delight(node: lantern, kind: .lantern, realm: place.2))
            guard motionEnabled else { continue }
            glow.run(.repeatForever(.sequence([ease(.fadeAlpha(to: 0.78, duration: 1.1 + Double(index % 3) * 0.2)), ease(.fadeAlpha(to: 0.38, duration: 1.3))])))
        }
        let runes: [(CGFloat, CGFloat, AtlasRealm)] = [(330, 236, .emerald), (152, 560, .emerald), (336, 868, .crystal), (120, 960, .crystal), (330, 1_640, .celestial), (92, 1_730, .celestial), (314, 2_140, .sapphire), (120, 2_268, .sapphire), (336, 2_800, .ember), (246, 2_980, .ember)]
        for (index, place) in runes.enumerated() where isOpen(place.2) {
            let rune = SKSpriteNode(texture: RealmArt.texture("AtlasRune\(index % 3 + 1)"))
            rune.size = CGSize(width: 34, height: 34)
            rune.position = CGPoint(x: place.0, y: place.1)
            rune.color = Self.mood(of: place.2).light
            rune.colorBlendFactor = 1
            rune.blendMode = .add
            rune.alpha = 0.22
            rune.zPosition = 4
            world.addChild(rune)
            delights.append(Delight(node: rune, kind: .rune, realm: place.2))
            guard motionEnabled else { continue }
            rune.run(.repeatForever(.sequence([.wait(forDuration: 2 + Double(index)), ease(.fadeAlpha(to: 0.62, duration: 1.2)), ease(.fadeAlpha(to: 0.18, duration: 1.6))])))
        }
        guard motionEnabled else { return }
        // Shy wisps wander in small groups and scatter when touched.
        for (index, place) in [(CGFloat(232), CGFloat(392), AtlasRealm.emerald), (200, 1_120, .crystal), (240, 1_800, .celestial), (330, 2_420, .sapphire), (150, 2_960, .ember)].enumerated() where isOpen(place.2) {
            let group = SKNode()
            group.position = CGPoint(x: place.0, y: place.1)
            group.zPosition = 24
            for bit in 0..<5 {
                let wisp = SKSpriteNode(texture: RealmArt.texture("FXGlow"))
                wisp.size = CGSize(width: 15, height: 15)
                wisp.color = Self.mood(of: place.2).light
                wisp.colorBlendFactor = 1
                wisp.blendMode = .add
                let path = CGMutablePath(), radius = CGFloat(26 + bit * 9)
                path.addEllipse(in: CGRect(x: -radius, y: -radius * 0.6, width: radius * 2, height: radius * 1.2))
                wisp.run(.repeatForever(.follow(path, asOffset: false, orientToPath: false, duration: 5 + Double(bit + index) * 0.9)))
                group.addChild(wisp)
            }
            world.addChild(group)
            delights.append(Delight(node: group, kind: .wisps, realm: place.2))
        }
    }

    /// A bubble of thin crystal holds a friend until the stars of its kingdom are won. Under it stands how many there are.
    private func enclose(_ friend: CastNode, on perch: SKNode, height: CGFloat) {
        let bubble = SKNode(), glow = SKSpriteNode(texture: RealmArt.texture("FXGlow")), skin = SKSpriteNode(texture: SKTexture(imageNamed: "FriendBubble")), side = height * 1.62
        glow.size = CGSize(width: side * 1.7, height: side * 1.7)
        glow.color = Self.mood(of: friend.member.realm ?? .emerald).light
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.alpha = 0.55
        glow.zPosition = -1
        skin.size = CGSize(width: side, height: side)
        skin.zPosition = 3
        bubble.addChild(glow)
        bubble.addChild(skin)
        if let words = progress.quests[friend.member] {
            let plate = SKSpriteNode(texture: RealmArt.texture("PanelLabel")), star = SKSpriteNode(texture: RealmArt.texture("NodeStar"))
            plate.size = CGSize(width: 74, height: 25)
            plate.color = UIColor(red: 0.36, green: 0.10, blue: 0.46, alpha: 1)
            plate.colorBlendFactor = 0.92
            plate.position = CGPoint(x: 0, y: -side * 0.52)
            plate.zPosition = 4
            star.size = CGSize(width: 19, height: 19)
            star.position = CGPoint(x: -23, y: 0)
            star.zPosition = 0.1
            plate.addChild(star)
            for (offset, colour) in [(CGFloat(-1), UIColor(red: 0.20, green: 0.03, blue: 0.27, alpha: 1)), (0, .white)] {
                let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
                label.text = words
                label.fontSize = 14
                label.fontColor = colour
                label.verticalAlignmentMode = .center
                label.horizontalAlignmentMode = .center
                label.position = CGPoint(x: 9, y: offset)
                label.zPosition = 0.2 + offset * 0.05
                plate.addChild(label)
            }
            bubble.addChild(plate)
        }
        perch.addChild(bubble)
        bubbles[friend.member] = bubble
        guard motionEnabled else { return }
        glow.run(.repeatForever(.sequence([ease(.fadeAlpha(to: 0.85, duration: 1.3)), ease(.fadeAlpha(to: 0.40, duration: 1.3))])))
        skin.run(.repeatForever(.sequence([ease(.scale(to: 1.035, duration: 1.1)), ease(.scale(to: 0.97, duration: 1.1))])))
    }

    /// How many stars a level's station shows, for tests.
    func starsShown(on level: Int) -> Int { medallions[level]?.children.filter { $0.name == "star" }.count ?? 0 }

    func hasStation(for level: Int) -> Bool { medallions[level] != nil }

    /// Who still sleeps, for tests.
    var sleepers: Set<CastMember> { Set(bubbles.keys) }

    /// The quest is done: the bubble trembles, cracks into light and shards, and the friend is awake.
    func free(_ member: CastMember) {
        guard let bubble = bubbles.removeValue(forKey: member), let friend = companions.first(where: { $0.member == member }), let perch = bubble.parent else { return }
        let light = Self.mood(of: member.realm ?? .emerald).light
        func wake() {
            life.stir(at: perch.position, reach: 260, on: world)
            burst(at: perch.position, tint: light, size: 260, shards: 34)
            burst(at: CGPoint(x: perch.position.x, y: perch.position.y + 8), tint: .white, size: 170, shards: 16)
            shatter(at: perch.position, tint: light)
            bubble.removeFromParent()
            friend.base = member == .skye ? .leap : .idle
            friend.hasWhims = true
            friend.perform([(.surprised, 0.9), (.cheer, 2.4), (.magic, 2.2), (.laugh, 1.6)])
            GameAudioManager.shared.play(.restoration)
            GameHaptics.impact(.heavy)
        }
        guard motionEnabled else { return wake() }
        var shake: [SKAction] = []
        for turn in 0..<10 { shake.append(.rotate(toAngle: (turn.isMultiple(of: 2) ? 1 : -1) * 0.02 * CGFloat(turn + 1), duration: 0.07)) }
        bubble.run(.sequence([.group([.sequence(shake), .scale(to: 1.16, duration: 0.7)]), .run { wake() }]))
        GameAudioManager.shared.play(.lockOpen)
    }

    /// Thin pieces of the bubble: thrown out, turned over, and pulled down.
    private func shatter(at place: CGPoint, tint: UIColor) {
        guard motionEnabled else { return }
        let pieces = SKEmitterNode(), glass = RealmArt.texture("FXCrystalA"), fit = 20 / max(1, glass.size().height)
        pieces.particleTexture = glass
        pieces.particleBirthRate = 1_400
        pieces.numParticlesToEmit = 26
        pieces.particleLifetime = 1.5
        pieces.particleLifetimeRange = 0.5
        pieces.particlePositionRange = CGVector(dx: 70, dy: 70)
        pieces.particleSpeed = 190
        pieces.particleSpeedRange = 130
        pieces.emissionAngleRange = .pi * 2
        pieces.yAcceleration = -330
        pieces.particleScale = fit
        pieces.particleScaleRange = fit * 0.7
        pieces.particleRotationRange = .pi * 2
        pieces.particleRotationSpeed = 6
        pieces.particleAlphaSpeed = -0.65
        pieces.particleColor = tint
        pieces.particleColorBlendFactor = 0.4
        pieces.position = place
        pieces.zPosition = 32
        world.addChild(pieces)
        pieces.run(.sequence([.wait(forDuration: 2.4), .removeFromParent()]))
    }

    /// A tap anywhere on the scenery. Level buttons sit above this and keep priority.
    func touch(atViewPoint point: CGPoint) {
        guard isBuilt else { return }
        let place = CGPoint(x: point.x / worldScale, y: (size.height - point.y - world.position.y) / worldScale)
        let realm = shownRealm ?? .emerald, tint = Self.mood(of: realm).light
        // A locked kingdom only rattles its chains and says what opens it.
        if let seal = seals.values.first(where: { $0.covers(place) }) {
            seal.rattle()
            onSealed?(seal.realm)
            GameHaptics.impact(.light)
            GameAudioManager.shared.play(.lockOpen)
            return
        }
        for friend in companions {
            guard let holder = friend.parent, distance(holder.position, place) < 62 else { continue }
            if let bubble = bubbles[friend.member] {
                // Still asleep: the bubble only wobbles.
                bubble.run(.sequence([.scale(to: 1.12, duration: 0.10), .scale(to: 0.94, duration: 0.12), .scale(to: 1, duration: 0.16)]))
                onSleeper?(friend.member)
                GameHaptics.impact(.light)
                return
            }
            friend.greet()
            GameHaptics.impact(.light)
            return
        }
        if let head = life.touch(place, on: world) {
            GameHaptics.impact(.light)
            GameAudioManager.shared.play(.starAward)
            life.stir(at: head, reach: 90, on: world)
            return
        }
        if bridges.values.contains(where: { $0.isOpen && $0.stir(at: place) }) { life.air.puff(at: place, reach: 90, force: 120) }
        guard motionEnabled else { return }
        let ring = SKSpriteNode(texture: RealmArt.texture("FXRing"))
        ring.size = CGSize(width: 58, height: 58)
        ring.position = place
        ring.color = tint
        ring.colorBlendFactor = 1
        ring.blendMode = .add
        ring.zPosition = 30
        ring.setScale(0.2)
        world.addChild(ring)
        ring.run(.sequence([.group([easeOut(.scale(to: 1.5, duration: 0.5)), .fadeOut(withDuration: 0.5)]), .removeFromParent()]))

        if let found = delights.filter({ distance($0.node.position, place) < 54 }).min(by: { distance($0.node.position, place) < distance($1.node.position, place) }) {
            answer(found, tint: Self.mood(of: found.realm).light)
        } else {
            scatter(at: place, realm: realm, tint: tint, count: 3)
        }
    }

    private func answer(_ delight: Delight, tint: UIColor) {
        GameAudioManager.shared.play(.starAward)
        GameHaptics.impact(.light)
        switch delight.kind {
        case .lantern:
            delight.node.children.forEach { child in
                child.run(.sequence([easeOut(.moveBy(x: 0, y: 26, duration: 0.5)), ease(.moveBy(x: 0, y: -26, duration: 1.2))]))
                child.run(.sequence([.scale(to: 1.35, duration: 0.2), .scale(to: 1, duration: 0.6)]))
            }
            burst(at: delight.node.position, tint: tint, size: 120, shards: 6)
        case .rune:
            delight.node.run(.sequence([.group([.fadeAlpha(to: 1, duration: 0.12), .scale(to: 1.5, duration: 0.3)]), .group([.scale(to: 1, duration: 0.5), .fadeAlpha(to: 0.3, duration: 1.4)])]))
            // A lit rune wakes every other rune nearby.
            for other in delights where other.kind == .rune && other.node !== delight.node && other.realm == delight.realm {
                other.node.run(.sequence([.wait(forDuration: 0.35), .fadeAlpha(to: 1, duration: 0.2), .fadeAlpha(to: 0.3, duration: 1.4)]))
            }
            burst(at: delight.node.position, tint: tint, size: 150, shards: 8)
        case .wisps:
            for wisp in delight.node.children {
                let angle = CGFloat.random(in: 0...(.pi * 2))
                wisp.run(.sequence([.scale(to: 2, duration: 0.15), .scale(to: 1, duration: 0.6)]))
                wisp.run(.sequence([easeOut(.moveBy(x: cos(angle) * 60, y: sin(angle) * 60, duration: 0.4)), ease(.moveBy(x: -cos(angle) * 60, y: -sin(angle) * 60, duration: 1.4))]))
            }
        }
        scatter(at: delight.node.position, realm: delight.realm, tint: tint, count: 6)
    }

    /// The scenery answers in its own language: butterflies, crystal splinters or stars.
    private func scatter(at place: CGPoint, realm: AtlasRealm, tint: UIColor, count: Int) {
        for index in 0..<count {
            let angle = CGFloat(index) / CGFloat(count) * .pi * 2 + CGFloat.random(in: -0.4...0.4), reach = CGFloat.random(in: 46...100)
            let bit: SKNode
            if realm == .emerald {
                bit = RealmArt.butterfly(tint: tint, loop: CGSize(width: 14, height: 8), duration: 1.2, motion: true)
                bit.setScale(0.7)
            } else {
                let sprite = SKSpriteNode(texture: RealmArt.texture(realm == .crystal ? "FXCrystalA" : realm == .sapphire ? "FXBubble" : "FXSpark"))
                sprite.size = realm == .crystal ? CGSize(width: 12, height: 22) : CGSize(width: 22, height: 22)
                if realm == .celestial || realm == .ember { sprite.color = tint; sprite.colorBlendFactor = 1; sprite.blendMode = .add }
                bit = sprite
            }
            bit.position = place
            bit.zPosition = 31
            world.addChild(bit)
            bit.run(.sequence([.group([easeOut(.moveBy(x: cos(angle) * reach, y: sin(angle) * reach + 30, duration: 1.1)), .rotate(byAngle: realm == .emerald ? 0 : 2.4, duration: 1.1),
                                       .sequence([.wait(forDuration: 0.6), .fadeOut(withDuration: 0.5)])]), .removeFromParent()]))
        }
    }

    // MARK: Crossing between realms

    private static func mood(of realm: AtlasRealm) -> (air: UIColor, light: UIColor, side: CGFloat) {
        switch realm {
        case .emerald: return (UIColor(red: 1, green: 0.80, blue: 0.34, alpha: 1), UIColor(red: 1, green: 0.86, blue: 0.48, alpha: 1), 0.14)
        case .crystal: return (UIColor(red: 0.30, green: 0.46, blue: 1, alpha: 1), UIColor(red: 0.56, green: 0.84, blue: 1, alpha: 1), 0.86)
        case .celestial: return (UIColor(red: 1, green: 0.56, blue: 0.48, alpha: 1), UIColor(red: 1, green: 0.74, blue: 0.58, alpha: 1), 0.5)
        case .sapphire: return (UIColor(red: 0.16, green: 0.56, blue: 1, alpha: 1), UIColor(red: 0.50, green: 0.90, blue: 1, alpha: 1), 0.30)
        case .ember: return (UIColor(red: 1, green: 0.34, blue: 0.16, alpha: 1), UIColor(red: 1, green: 0.62, blue: 0.30, alpha: 1), 0.62)
        }
    }

    private func realm(at y: CGFloat) -> AtlasRealm {
        AtlasRealm.allCases.last { (AtlasWorld.realms[$0]?.base ?? 0) <= y } ?? .emerald
    }

    private func updateMood() {
        guard isBuilt, hasScrollPosition else { return }
        // Halfway through a transition zone the next realm takes over.
        let here = realm(at: cameraY)
        guard here != shownRealm else { return }
        let isFirst = shownRealm == nil, climbing = (shownRealm?.rawValue ?? 0) < here.rawValue
        shownRealm = here
        fetchAhead(around: here)
        // A hidden kingdom shares its light with nobody.
        let look = isOpen(here) ? Self.mood(of: here) : (air: UIColor(red: 0.46, green: 0.30, blue: 0.92, alpha: 1), light: UIColor(red: 0.80, green: 0.62, blue: 1, alpha: 1), side: 0.5)
        mood.size = CGSize(width: size.width * 2.6, height: size.height * 1.7)
        mood.position = CGPoint(x: size.width * look.side, y: size.height * 0.72)
        light.size = CGSize(width: size.width * 1.9, height: size.width * 1.9)
        light.position = CGPoint(x: size.width * look.side, y: size.height * 0.96)
        mood.removeAction(forKey: "realm")
        light.removeAction(forKey: "realm")
        mood.run(.sequence([.fadeOut(withDuration: isFirst ? 0 : 0.35), .colorize(with: look.air, colorBlendFactor: 1, duration: 0), .fadeAlpha(to: 0.20, duration: isFirst ? 0 : 0.9)]), withKey: "realm")
        light.run(.sequence([.fadeOut(withDuration: isFirst ? 0 : 0.25), .colorize(with: look.light, colorBlendFactor: 1, duration: 0), .fadeAlpha(to: 0.17, duration: isFirst ? 0 : 1.0)]), withKey: "realm")
        onRealmEntered?(here)
        guard !isFirst, motionEnabled, isOpen(here) else { return }
        // A curtain of the new realm's own matter sweeps past the lens.
        let curtain = SKEmitterNode()
        curtain.particleTexture = RealmArt.texture(here == .emerald ? "FXPetal" : (here == .crystal ? "FXBolt" : here == .sapphire ? "FXBubble" : "FXSpark"))
        curtain.particleBirthRate = 150
        curtain.numParticlesToEmit = 90
        curtain.particleLifetime = 1.7
        curtain.particleLifetimeRange = 0.6
        curtain.particlePositionRange = CGVector(dx: size.width * 1.2, dy: 40)
        curtain.position = CGPoint(x: size.width / 2, y: climbing ? size.height + 30 : -30)
        curtain.emissionAngle = climbing ? -.pi / 2 : .pi / 2
        curtain.emissionAngleRange = 0.7
        curtain.particleSpeed = size.height * 0.62
        curtain.particleSpeedRange = size.height * 0.3
        curtain.particleScale = here == .sapphire ? 14 / max(1, RealmArt.texture("FXBubble").size().height) : here == .celestial || here == .ember ? 0.34 : (here == .crystal ? 0.05 : 0.12)
        curtain.particleScaleRange = here == .sapphire ? 10 / max(1, RealmArt.texture("FXBubble").size().height) : here == .crystal ? 0.03 : 0.12
        curtain.particleRotationRange = .pi
        curtain.particleRotationSpeed = 2
        curtain.particleAlphaSpeed = -0.5
        curtain.particleColor = look.light
        curtain.particleColorBlendFactor = here == .emerald ? 0.3 : 1
        curtain.particleBlendMode = here == .emerald || here == .sapphire ? .alpha : .add
        curtain.zPosition = 62
        addChild(curtain)
        curtain.run(.sequence([.wait(forDuration: 3), .removeFromParent()]))
        for friend in companions where (friend.member.realm == nil || friend.member.realm == here) && bubbles[friend.member] == nil { friend.feel(.cheer, for: 2.4) }
    }

    // MARK: Spark

    private func buildSpark() {
        let sprite = CastNode(.spark, height: 74)
        sprite.plenty = 10
        sprite.name = "spark.body"
        sprite.isAnimated = motionEnabled
        sprite.position = CGPoint(x: 0, y: -34)
        companions.append(sprite)
        let glow = SKSpriteNode(texture: RealmArt.texture("FXGlow"))
        glow.size = CGSize(width: 118, height: 118)
        glow.color = UIColor(red: 1, green: 0.74, blue: 0.96, alpha: 1)
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.alpha = 0.45
        glow.zPosition = -0.1
        spark.addChild(glow)
        // She never sits on nothing: a small cloud of her own carries her from level to level.
        let seat = SKSpriteNode(texture: RealmArt.texture("CloudPuff1")), wide: CGFloat = 78
        seat.size = CGSize(width: wide, height: wide * seat.texture!.size().height / max(1, seat.texture!.size().width))
        seat.position = CGPoint(x: 0, y: -38)
        seat.zPosition = -0.05
        spark.addChild(seat)
        if motionEnabled { seat.run(.repeatForever(.sequence([.group([ease(.scaleX(to: 1.05, duration: 1.3)), ease(.scaleY(to: 0.94, duration: 1.3))]), .group([ease(.scaleX(to: 0.97, duration: 1.5)), ease(.scaleY(to: 1.04, duration: 1.5))])]))) }
        spark.addChild(sprite)
        spark.zPosition = 22
        spark.removeFromParent()
        world.addChild(spark)
        let anchor = (pendingUnlock ?? waiting).map { max(1, $0 - 1) } ?? progress.currentLevel
        spark.position = perch(for: anchor)
        faceSpark(toward: AtlasWorld.position(of: anchor))
        guard motionEnabled else { return }
        spark.run(.repeatForever(.sequence([
            ease(.moveBy(x: 3, y: 9, duration: 1.1)), ease(.moveBy(x: -3, y: -9, duration: 1.1))
        ])), withKey: "hover")
        let dust = SKEmitterNode()
        dust.particleTexture = RealmArt.texture("FXSpark")
        dust.particleBirthRate = 12
        dust.particleLifetime = 1.3
        dust.particlePositionRange = CGVector(dx: 34, dy: 30)
        dust.particleSpeed = 14
        dust.emissionAngle = -.pi / 2
        dust.emissionAngleRange = 0.8
        dust.particleScale = 0.12
        dust.particleScaleRange = 0.08
        dust.particleAlphaSpeed = -0.75
        dust.particleColor = UIColor(red: 1, green: 0.88, blue: 0.56, alpha: 1)
        dust.particleColorBlendFactor = 1
        dust.particleBlendMode = .add
        dust.targetNode = world
        dust.zPosition = -0.2
        spark.addChild(dust)
    }

    private func perch(for level: Int) -> CGPoint {
        let node = AtlasWorld.position(of: level)
        let side: CGFloat = node.x > AtlasWorld.width / 2 ? -1 : 1
        return CGPoint(x: node.x + side * (AtlasWorld.nodeSize(of: level) * 0.62 + 44), y: node.y + 30)
    }

    /// The artwork points to its own right.
    private func faceSpark(toward target: CGPoint) {
        spark.childNode(withName: "spark.body")?.xScale = target.x >= spark.position.x ? 1 : -1
    }

    // MARK: Unlock celebration

    private func celebrateUnlock(of level: Int) {
        let realm = AtlasRealm.containing(level: level)
        if level == realm.levels.lowerBound, let seal = seals[realm], !seal.isBroken { return openKingdom(realm, at: level, seal: seal) }
        let won = pourStars(into: level - 1)
        fly(to: level, after: 0.6 + Double(won) * 0.20)
    }

    /// First the stars of the level just won drop into their places, one after another.
    private func pourStars(into level: Int) -> Int {
        guard motionEnabled else { return 0 }
        let won = medallions[max(1, level)]?.children.filter { $0.name == "star" } ?? []
        for (index, star) in won.enumerated() {
            star.setScale(0.01)
            star.run(.sequence([.wait(forDuration: 0.25 + Double(index) * 0.20), .run { GameAudioManager.shared.play(.starAward) }, easeOut(.scale(to: 1.7, duration: 0.13)), ease(.scale(to: 1, duration: 0.18))]))
        }
        return won.count
    }

    /// The lock breaks. Nothing is drawn anew: what was painted unseen behind the clouds fades in.
    func partTheClouds(over realm: AtlasRealm) {
        guard let seal = seals[realm], !seal.isBroken else { return }
        holdsShut = false
        seal.shatter()
        burst(at: seal.gate, tint: Self.mood(of: realm).light, size: 210, shards: 34)
        GameAudioManager.shared.play(.restoration)
        GameHaptics.impact(.heavy)
        bridges[realm]?.wakePortal()
        liftTheMist(from: realm)
        onKingdomOpened?(realm)
        life.air.puff(at: seal.gate, reach: 300, force: 320)
        life.flurry(at: seal.gate, realm: realm, count: 26, on: world)
    }

    /// The bridge rises stone by stone, the lock springs, the mist draws apart, the kingdom wakes, and the fox flies over.
    private func openKingdom(_ realm: AtlasRealm, at level: Int, seal: KingdomSeal) {
        waiting = level
        guard motionEnabled else {
            waiting = nil
            seal.shatter()
            seals[realm] = nil
            rebuild()
            onKingdomOpened?(realm)
            return
        }
        let won = pourStars(into: level - 1), start = 0.5 + Double(won) * 0.20
        // The chains still hold while the way to them grows.
        holdsShut = true
        world.run(.sequence([
            .wait(forDuration: start), .run { [weak self] in self?.bridges[realm]?.open(in: 1.3); GameAudioManager.shared.play(.chapterTransition) },
            .wait(forDuration: 1.25), .run { seal.rattle(); GameAudioManager.shared.play(.lockOpen); GameHaptics.impact(.medium) },
            .wait(forDuration: 0.28), .run { seal.rattle(); GameHaptics.impact(.medium) },
            .wait(forDuration: 0.34), .run { [weak self] in self?.partTheClouds(over: realm) },
            .wait(forDuration: 1.5), .run { [weak self] in self?.fly(to: level, after: 0) }
        ]), withKey: "opening")
    }

    private func fly(to level: Int, after pause: Double) {
        let start = levelBeadIndex[max(1, level - 1)] ?? 0
        let end = levelBeadIndex[level] ?? start
        guard motionEnabled, end > start else {
            for bead in beads.prefix(end + 1) { style(bead, lit: true) }
            if let node = medallions[level] { populate(node, level: level, unlocked: true, isCurrent: level == progress.currentLevel) }
            return
        }
        let step = min(0.05, 1.5 / Double(end - start))
        for index in start...end {
            beads[index].run(.sequence([
                .wait(forDuration: pause + 0.1 + Double(index - start) * step),
                .run { [weak self] in self.map { $0.style($0.beads[index], lit: true) } },
                .scale(to: 2.4, duration: 0.10), .scale(to: 1, duration: 0.24)
            ]))
        }
        let flight = Double(end - start) * step
        let path = CGMutablePath()
        path.move(to: spark.position)
        for point in beadPoints[start...end] { path.addLine(to: CGPoint(x: point.x, y: point.y + 40)) }
        path.addLine(to: perch(for: level))
        spark.removeAction(forKey: "hover")
        // The stones of a bridge give way a little under her.
        if let bridge = bridges[.containing(level: level)], level == bridge.realm.levels.lowerBound {
            spark.run(.sequence([.wait(forDuration: pause), .repeat(.sequence([.run { [weak self] in _ = self.map { bridge.stir(at: CGPoint(x: $0.spark.position.x, y: $0.spark.position.y - 40), reach: 34, force: 9) } }, .wait(forDuration: 0.07)]), count: max(1, Int(flight / 0.07)))]))
        }
        spark.run(.sequence([
            .wait(forDuration: pause), ease(.follow(path, asOffset: false, orientToPath: false, duration: flight + 0.3)),
            .run { [weak self] in self?.finishUnlock(of: level) }
        ]), withKey: "flight")
    }

    private func finishUnlock(of level: Int) {
        waiting = nil
        guard let node = medallions[level] else { return }
        faceSpark(toward: node.position)
        populate(node, level: level, unlocked: true, isCurrent: level == progress.currentLevel)
        node.setScale(0.2)
        node.run(.sequence([ease(.scale(to: 1.28, duration: 0.20)), ease(.scale(to: 0.94, duration: 0.12)), ease(.scale(to: 1, duration: 0.12))]))
        burst(at: node.position, tint: UIColor(red: 1, green: 0.82, blue: 0.40, alpha: 1), size: 300, shards: 26)
        spark.run(.repeatForever(.sequence([
            ease(.moveBy(x: 3, y: 9, duration: 1.1)), ease(.moveBy(x: -3, y: -9, duration: 1.1))
        ])), withKey: "hover")
        wakeTheNeighbours(of: level)
        onMilestone?()
    }

    /// A new level opens and everything near it answers: animals hop, windows and lanterns flare, the wind picks up leaves, snow or stars.
    private func wakeTheNeighbours(of level: Int) {
        guard motionEnabled, let node = medallions[level] else { return }
        let place = node.position, realm = AtlasRealm.containing(level: level)
        life.stir(at: place, reach: 330, on: world)
        for (index, side) in [CGFloat(-1), 1, 0].enumerated() {
            node.run(.sequence([.wait(forDuration: Double(index) * 0.16), .run { [weak self] in
                guard let self else { return }
                life.flurry(at: CGPoint(x: place.x + side * 58, y: place.y + 26), realm: realm, count: 14, on: world)
            }]))
        }
        for delight in delights {
            let far = distance(delight.node.position, place)
            guard far < 330 else { continue }
            delight.node.run(.sequence([.wait(forDuration: Double(far / 520)), .scale(to: 1.3, duration: 0.16), .scale(to: 1, duration: 0.5)]))
        }
        for near in max(1, level - 3)..<level { medallions[near]?.run(.sequence([.wait(forDuration: Double(level - near) * 0.09), .scale(to: 1.10, duration: 0.12), .scale(to: 1, duration: 0.22)])) }
        guard realm == .crystal else { return }
        for veil in veils { veil.run(.sequence([.fadeAlpha(to: 1, duration: 0.3), .wait(forDuration: 0.8)])) }
    }

    private func burst(at position: CGPoint, tint: UIColor, size: CGFloat, shards: Int) {
        guard motionEnabled else { return }
        for (asset, scale, duration) in [("FXRing", CGFloat(1), 0.55), ("FXRays", 1.2, 0.7), ("FXGlow", 0.9, 0.4)] {
            let sprite = SKSpriteNode(texture: RealmArt.texture(asset))
            sprite.size = CGSize(width: size * scale, height: size * scale)
            sprite.position = position
            sprite.color = tint
            sprite.colorBlendFactor = asset == "FXGlow" ? 0.3 : 1
            sprite.blendMode = .add
            sprite.zPosition = 24
            sprite.setScale(0.15)
            world.addChild(sprite)
            sprite.run(.sequence([
                .group([easeOut(.scale(to: 1, duration: duration)), .fadeOut(withDuration: duration), .rotate(byAngle: 0.6, duration: duration)]),
                .removeFromParent()
            ]))
        }
        let emitter = SKEmitterNode()
        emitter.particleTexture = RealmArt.texture("FXSpark")
        emitter.particleBirthRate = 900
        emitter.numParticlesToEmit = shards * 2
        emitter.particleLifetime = 0.9
        emitter.particleLifetimeRange = 0.4
        emitter.particleSpeed = size * 0.75
        emitter.particleSpeedRange = size * 0.5
        emitter.emissionAngleRange = .pi * 2
        emitter.yAcceleration = -size * 0.9
        emitter.particleScale = 0.22
        emitter.particleScaleRange = 0.14
        emitter.particleScaleSpeed = -0.16
        emitter.particleAlphaSpeed = -1
        emitter.particleColor = tint
        emitter.particleColorBlendFactor = 0.7
        emitter.particleBlendMode = .add
        emitter.position = position
        emitter.zPosition = 25
        world.addChild(emitter)
        emitter.run(.sequence([.wait(forDuration: 1.4), .removeFromParent()]))
    }

    // MARK: Camera

    private var cameraY: CGFloat { (size.height / 2 - world.position.y) / worldScale }

    private func layoutWorld() {
        guard size.width > 0, size.height > 0 else { return }
        backdrop.size = size
        // Tall enough for the whole journey at a tenth of its speed, bounce included.
        for sky in skies.values { sky.size = CGSize(width: size.width * 1.02, height: size.height * 1.12 + AtlasWorld.height * worldScale * AtlasWorld.Layer.sky) }
        world.setScale(worldScale)
        placeWorld()
        applyParallax(time: lastUpdate)
    }

    private func placeWorld() {
        world.position = CGPoint(x: 0, y: size.height - contentTop - AtlasWorld.height * worldScale)
        backdrop.color = skyColor(at: cameraY)
    }

    private func skyColor(at y: CGFloat) -> UIColor {
        let stops: [(CGFloat, (CGFloat, CGFloat, CGFloat))] = [
            (0, (0.05, 0.20, 0.24)), (520, (0.34, 0.62, 0.80)), (900, (0.24, 0.18, 0.52)),
            (1_500, (0.36, 0.30, 0.66)), (2_060, (0.22, 0.24, 0.62)), (2_400, (0.06, 0.24, 0.58)), (2_760, (0.34, 0.14, 0.42)), (AtlasWorld.height, (0.20, 0.07, 0.28))
        ]
        let clamped = min(AtlasWorld.height, max(0, y))
        guard let upper = stops.firstIndex(where: { $0.0 >= clamped }), upper > 0 else {
            return UIColor(red: stops[0].1.0, green: stops[0].1.1, blue: stops[0].1.2, alpha: 1)
        }
        let a = stops[upper - 1], b = stops[upper]
        let t = (clamped - a.0) / (b.0 - a.0)
        return UIColor(red: a.1.0 + (b.1.0 - a.1.0) * t, green: a.1.1 + (b.1.1 - a.1.1) * t,
                       blue: a.1.2 + (b.1.2 - a.1.2) * t, alpha: 1)
    }

    override func update(_ currentTime: TimeInterval) {
        let delta = lastUpdate == 0 ? 1.0 / 60 : min(0.1, currentTime - lastUpdate)
        lastUpdate = currentTime
        let camera = cameraY
        let measured = delta > 0 ? (camera - lastCamera) / CGFloat(delta) : 0
        velocity += (measured - velocity) * min(1, CGFloat(delta) * 7)
        lastCamera = camera
        pace()
        applyParallax(time: currentTime)
        updateMood()
        let reach = size.height / max(0.1, worldScale) / 2 + 130
        // Meshes and everything in the air, at most sixty times a second.
        livesWith += delta
        if livesWith >= 1.0 / 61 {
            let step = CGFloat(min(0.05, livesWith)), half = size.height / max(0.1, worldScale) / 2
            livesWith = 0
            let seen = (camera - half)...(camera + half), reached = reached
            life.live(step, over: seen, travel: motionEnabled ? velocity : 0, stones: stones.filter { $0.place.y > camera - half - 60 && $0.place.y < camera + half + 60 }, realm: realm(at:), isAwake: { reached >= $0.levels.lowerBound })
            for bridge in bridges.values { bridge.live(step, wind: life.air.wind.at) }
            for (realm, seal) in seals {
                seal.live(step, camera: camera, wind: life.air.wind.at)
                if seal.isGone { seal.leave(); seals[realm] = nil }
            }
            for (mesh, node) in foliage where !node.isHidden { mesh.live(step, wind: life.air.wind.at(node.position)) }
        }
        for friend in companions where abs((friend.parent?.position.y ?? 0) - camera) < reach { friend.tick(currentTime) }
    }

    private func applyParallax(time: TimeInterval) {
        guard isBuilt, size.height > 0 else { return }
        let camera = cameraY
        for (realm, sky) in skies {
            let presence = AtlasWorld.presence(of: realm, at: camera)
            sky.alpha = presence
            sky.isHidden = presence <= 0.001 || AtlasRealm(rawValue: realm.rawValue + 1).map { AtlasWorld.presence(of: $0, at: camera) >= 0.999 } == true
            sky.position = CGPoint(x: size.width / 2, y: size.height / 2 - (camera - AtlasWorld.height / 2) * worldScale * AtlasWorld.Layer.sky)
        }
        let half = size.height / worldScale / 2 + 40
        let visible = (camera - half)...(camera + half)
        let moving = motionEnabled
        let clock = CGFloat(time.truncatingRemainder(dividingBy: 6_283))
        for item in drifters {
            let depth = moving ? item.depth : 0
            let y = item.home.y + min(item.rise, max(-item.limit, (camera - item.anchor) * depth))
            let shown = y + item.halfHeight > visible.lowerBound && y - item.halfHeight < visible.upperBound
            if item.node.isHidden == shown { item.node.isHidden = !shown }
            guard shown else { continue }
            let sway = moving ? sin(clock * 0.32 + item.phase) * item.drift : 0
            item.node.position = CGPoint(x: item.home.x + sway, y: y)
            if item.lean != 0 && moving {
                let gust = min(0.16, max(-0.16, velocity * 0.00016))
                item.node.zRotation = item.lean * (gust + 0.022 * sin(clock * 0.9 + item.phase))
            }
        }
        for land in landNodes {
            let shown = land.range.upperBound > visible.lowerBound && land.range.lowerBound < visible.upperBound
            if land.node.isHidden == shown {
                land.node.isHidden = !shown
                // Off-screen particles stop as well as disappear.
                land.node.isPaused = !shown
            }
        }
        cullProps(visible, camera: camera)
    }

    /// Levels, path lights and butterflies outside the viewport neither draw nor animate.
    private func cullProps(_ visible: ClosedRange<CGFloat>, camera: CGFloat) {
        guard abs(camera - culledCamera) > 12 || propsNeedCulling else { return }
        culledCamera = camera
        propsNeedCulling = false
        let range = (visible.lowerBound - 60)...(visible.upperBound + 60)
        func show(_ node: SKNode) {
            let shown = range.contains(node.position.y)
            guard node.isHidden == shown else { return }
            node.isHidden = !shown
            node.isPaused = !shown
        }
        medallions.values.forEach(show)
        beads.forEach(show)
        props.forEach(show)
        life.show(visible)
        bridges.values.forEach { $0.show(visible) }
        seals.values.forEach { $0.show(visible) }
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }

    private func ease(_ action: SKAction) -> SKAction { action.timingMode = .easeInEaseOut; return action }
    private func easeOut(_ action: SKAction) -> SKAction { action.timingMode = .easeOut; return action }
}
