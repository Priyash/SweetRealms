import GameCore
import SpriteKit
import SwiftUI

/// The moving part of Level Complete. Stars are thrown in and slam home, the ribbon snaps open,
/// the realm's friend leaps up behind the score, crystals shoot out of the ground, and gems and
/// coins erupt, tumble and bounce. The coins then fly into the counter one by one.
/// Everything is placed on the picture's own grid, 920 units wide with y pointing down.
@MainActor
final class VictoryScene: SKScene {
    struct Layout: Equatable {
        /// Screen position of the grid's top left corner, with y up.
        var origin = CGPoint.zero
        var unit: CGFloat = 0.42

        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: origin.x + x * unit, y: origin.y - y * unit) }
    }

    private struct Star {
        let node: SKSpriteNode
        let halo: SKSpriteNode
        let socket: CGPoint
        let side: CGFloat
        let tilt: CGFloat
        let launch: Double
        let start: CGPoint
        var landed = false
        var size = Spring(value: 1, target: 1, stiffness: 260, damping: 11)
        var rock = Spring(value: 0, target: 0, stiffness: 150, damping: 6)
        var push = Spring(value: 0, target: 0, stiffness: 240, damping: 12)
        var glint: Double
    }

    /// A crystal cluster on one side of the plaque.
    private struct Cluster { let node: SKSpriteNode; let glow: SKSpriteNode; let foot: CGPoint; let side: CGFloat; var height = Spring(value: 0, target: 0, stiffness: 210, damping: 10); var sway = Spring(value: 0, target: 0, stiffness: 120, damping: 5) }
    private struct Ember { let node: SKSpriteNode; var position: CGPoint; let rise: CGFloat; let sway: CGFloat; let phase: CGFloat; let side: CGFloat }

    enum Beat { static let plaque = 0.10, friend = 0.30, firstStar = 0.62, betweenStars = 0.40, flight = 0.46 }
    static let coinCount = 14

    /// One star has landed; the ribbon has opened; one more coin is in the counter.
    var onStar: ((Int) -> Void)?
    var onRibbon: (() -> Void)?
    var onCoin: ((Int) -> Void)?
    var isCalm = false
    let treasure = TreasureField()
    private let debris = DebrisField()
    private var layout = Layout()
    private var character: CompanionCharacter?
    private var earned = 0
    private var stars: [Star] = []
    private var clusters: [Cluster] = []
    private var embers: [Ember] = []
    private var plaque: SKSpriteNode?
    private var plaqueRise = Spring(value: 0, target: 0, stiffness: 170, damping: 13)
    private var plaqueDip = Spring(value: 0, target: 0, stiffness: 260, damping: 10)
    private var companion: CompanionNode?
    private var leap = Spring(value: 0, target: 0, stiffness: 130, damping: 9)
    private var band: SKSpriteNode?
    private var tails: [SKSpriteNode] = []
    private var unfurl = Spring(value: 0, target: 0, stiffness: 190, damping: 13)
    private var tailSwing = [Spring(value: 0, target: 0, stiffness: 90, damping: 4.5), Spring(value: 0, target: 0, stiffness: 90, damping: 4.5)]
    private var aura: SKSpriteNode?
    private var pending: [(at: Double, act: () -> Void)] = []
    private var elapsed = 0.0
    private var lastTime: TimeInterval?
    private var lastKnock = 0.0
    private var nextPetal = 0.6
    private var coinsHome = 0

    var starsLanded: Int { stars.filter(\.landed).count }
    var isSettled: Bool { pending.isEmpty && stars.allSatisfy(\.landed) && treasure.physics.isAtRest && coinsHome == (isCalm ? 0 : Self.coinCount) }

    func present(_ character: CompanionCharacter, stars earned: Int, layout: Layout) {
        guard layout != self.layout || character != self.character || earned != self.earned else { return }
        self.character = character
        self.earned = earned
        self.layout = layout
        rebuild()
    }

    override func didMove(to view: SKView) { backgroundColor = .clear }

    private var ribbonOpens: Double { Beat.firstStar + Double(max(1, earned) - 1) * Beat.betweenStars + Beat.flight + 0.12 }
    private var bursts: Double { ribbonOpens + 0.42 }

    // MARK: Building

    private func sprite(_ art: String, width: CGFloat, at point: CGPoint, z: CGFloat, anchor: CGPoint = CGPoint(x: 0.5, y: 0.5)) -> SKSpriteNode {
        let node = SKSpriteNode(texture: RealmArt.texture(art)), source = node.texture?.size() ?? CGSize(width: 1, height: 1)
        node.size = CGSize(width: width, height: width * source.height / max(1, source.width))
        node.anchorPoint = anchor
        node.position = point
        node.zPosition = z
        addChild(node)
        return node
    }

    private func rebuild() {
        removeAllChildren()
        backgroundColor = .clear
        elapsed = 0; lastTime = nil; coinsHome = 0; nextPetal = 0.6
        stars = []; clusters = []; embers = []; tails = []; pending = []
        guard let character, size.width > 0 else { return }
        let unit = layout.unit
        DebrisField.prepare()
        debris.clear()
        debris.setBounds(CGRect(x: -size.width, y: -size.height, width: size.width * 3, height: size.height * 4), cell: 105 * unit)
        debris.layer.removeFromParent()
        debris.layer.zPosition = 30
        addChild(debris.layer)

        let warm = sprite("FXGlow", width: 1_150 * unit, at: layout.point(466, 760), z: 0)
        warm.color = UIColor(red: 0.74, green: 0.34, blue: 1, alpha: 1)
        warm.colorBlendFactor = 1
        warm.blendMode = .add
        warm.alpha = 0
        aura = warm

        buildEmbers()
        buildStars(unit)
        buildRibbon(unit)

        let friend = CompanionNode(character, height: (character == .pair ? 400 : 430) * unit)
        friend.canSleep = false
        friend.isAnimated = !isCalm
        friend.position = layout.point(466, 960)
        friend.zPosition = 6
        addChild(friend)
        companion = friend
        leap = Spring(value: isCalm ? 0 : -470 * unit, target: isCalm ? 0 : -470 * unit, stiffness: 130, damping: 9)

        for side in [CGFloat(-1), 1] {
            let foot = layout.point(side < 0 ? 148 : 786, 1_062)
            let glow = sprite("FXGlow", width: 430 * unit, at: CGPoint(x: foot.x, y: foot.y + 60 * unit), z: 6.8)
            glow.color = UIColor(red: 0.80, green: 0.42, blue: 1, alpha: 1)
            glow.colorBlendFactor = 1
            glow.blendMode = .add
            glow.alpha = isCalm ? 0.7 : 0
            let node = sprite("WinCrystals", width: 300 * unit, at: foot, z: 7, anchor: CGPoint(x: 0.5, y: 0.06))
            clusters.append(Cluster(node: node, glow: glow, foot: foot, side: side, height: Spring(value: isCalm ? 1 : 0, target: isCalm ? 1 : 0, stiffness: 210, damping: 10)))
        }

        plaque = sprite("ScorePlaque", width: 640 * unit, at: layout.point(472, 1_062), z: 10)
        plaqueRise = Spring(value: isCalm ? 1 : 0, target: isCalm ? 1 : 0, stiffness: 170, damping: 13)
        plaqueDip = Spring(value: 0, target: 0, stiffness: 260, damping: 10)

        treasure.clear()
        treasure.prepare()
        treasure.layer.removeFromParent()
        treasure.layer.zPosition = 34
        addChild(treasure.layer)
        treasure.physics.gravity = 2_900 * unit
        treasure.physics.walls = (-240 * unit)...(size.width + 240 * unit)
        treasure.physics.floor = -100_000
        treasure.bottom = -120 * unit
        // Treasure bounces on the plaque's shoulders and on the two buttons, then falls out of the picture.
        treasure.physics.ledges = [.init(from: layout.point(250, 1_052), to: layout.point(694, 1_052), thickness: 84 * unit),
                                   .init(from: layout.point(410, 1_398), to: layout.point(770, 1_398), thickness: 98 * unit),
                                   .init(from: layout.point(176, 1_398), to: layout.point(178, 1_398), thickness: 104 * unit)]
        treasure.home = layout.point(410, 1_236)
        treasure.onArrival = { [weak self] point in self?.collect(at: point) }
        treasure.onTrail = { [weak self] point, velocity in
            guard let self else { return }
            self.debris.burst(.spark, at: point, count: 1, speed: 0.5...2, size: 0.26...0.42, aim: atan2(-velocity.dy, -velocity.dx), cone: 0.7, tint: BoardVFX.gold)
            self.debris.burst(.dust, at: point, count: 1, speed: 0...0.6, size: 0.24...0.4, tint: BoardVFX.gold)
        }
        if isCalm { showFinished() } else { schedule(); place(0) }
    }

    private func buildEmbers() {
        for index in 0..<34 {
            let share = CGFloat(index * 53 % 34) / 34, side = (index % 5 == 0 ? 46 : 15 + CGFloat(index * 7 % 13)) * layout.unit
            let node = sprite("FXSpark", width: side, at: .zero, z: index % 5 == 0 ? 26 : 1)
            node.blendMode = .add
            node.color = index % 3 == 0 ? BoardVFX.gold : (index % 3 == 1 ? UIColor(red: 1, green: 0.62, blue: 0.94, alpha: 1) : UIColor(red: 0.72, green: 0.66, blue: 1, alpha: 1))
            node.colorBlendFactor = 1
            embers.append(Ember(node: node, position: CGPoint(x: share * size.width, y: CGFloat(index * 29 % 34) / 34 * size.height), rise: (22 + CGFloat(index * 11 % 34)) * layout.unit,
                                sway: (18 + CGFloat(index % 7) * 6) * layout.unit, phase: CGFloat(index) * 1.7, side: side))
        }
    }

    private func buildStars(_ unit: CGFloat) {
        let sockets: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [(222, 284, 236, 0.17), (470, 214, 300, 0), (718, 284, 236, -0.17)]
        for (index, slot) in sockets.enumerated() {
            let at = layout.point(slot.0, slot.1), side = slot.2 * unit
            let socket = sprite("WinStarEmpty", width: side * 0.96, at: at, z: 2)
            socket.zRotation = slot.3
            guard index < earned else { continue }
            let halo = sprite("WinStarHalo", width: side * 1.706, at: at, z: 3)
            halo.zRotation = slot.3
            halo.alpha = isCalm ? 1 : 0
            let node = sprite("WinStar", width: side, at: at, z: 12 + CGFloat(index))
            node.isHidden = !isCalm
            node.zRotation = slot.3
            let start = CGPoint(x: index == 1 ? size.width / 2 : (index == 0 ? -side : size.width + side), y: layout.point(0, 1_300).y)
            stars.append(Star(node: node, halo: halo, socket: at, side: side, tilt: slot.3, launch: Beat.firstStar + Double(index) * Beat.betweenStars, start: start, glint: 3 + Double(index) * 1.3))
        }
    }

    private func buildRibbon(_ unit: CGFloat) {
        for side in [CGFloat(-1), 1] {
            // Each tail hangs from the end of the band and swings there.
            let tail = sprite("RibbonTail", width: 236 * unit, at: layout.point(side < 0 ? 206 : 734, 506), z: 15, anchor: CGPoint(x: 0.90, y: 0.66))
            tail.xScale = side < 0 ? 1 : -1
            tails.append(tail)
        }
        band = sprite("RibbonBand", width: 756 * unit, at: layout.point(470, 474), z: 16)
        unfurl = Spring(value: isCalm ? 1 : 0, target: isCalm ? 1 : 0, stiffness: 190, damping: 13)
        for node in tails + [band].compactMap({ $0 }) { node.isHidden = !isCalm }
    }

    // MARK: Running order

    private func schedule() {
        func at(_ time: Double, _ act: @escaping () -> Void) { pending.append((time, act)) }
        at(Beat.plaque) { [weak self] in self?.plaqueRise.target = 1 }
        at(Beat.friend) { [weak self] in
            guard let self else { return }
            self.leap.target = 0
            self.companion?.feel(.cheer, for: 3)
            self.debris.burst(.smoke, at: self.layout.point(466, 930), count: 5, speed: 2...6, size: 1.0...1.8, aim: .pi / 2, cone: .pi, spread: 1.6)
        }
        at(ribbonOpens) { [weak self] in self?.openRibbon() }
        for (index, side) in [0, 1].enumerated() { at(ribbonOpens + 0.16 + Double(index) * 0.10) { [weak self] in self?.grow(side) } }
        // Three volleys, each from a new place, then a last shower.
        at(bursts) { [weak self] in self?.erupt(from: [148, 786], gems: 6, coins: 2, power: 1) }
        at(bursts + 0.26) { [weak self] in self?.erupt(from: [466], gems: 8, coins: 4, power: 1.12); self?.hurlAtCamera() }
        at(bursts + 0.62) { [weak self] in self?.erupt(from: [148, 786], gems: 4, coins: 3, power: 0.92) }
        pending.sort { $0.at < $1.at }
    }

    /// With Reduce Motion the finished picture is simply there.
    private func showFinished() {
        for index in stars.indices { stars[index].landed = true; onStar?(index) }
        aura?.alpha = 0.8
        onRibbon?()
        onCoin?(Self.coinCount)
        place(0)
    }

    private func openRibbon() {
        unfurl.target = 1
        for node in tails + [band].compactMap({ $0 }) { node.isHidden = false }
        tailSwing[0].speed = -16
        tailSwing[1].speed = 16
        onRibbon?()
        GameHaptics.impact(.medium)
        let middle = layout.point(470, 474)
        for aim in [CGFloat(0), .pi] {
            debris.burst(.spark, at: middle, count: 22, speed: 12...30, size: 0.5...1.0, aim: aim, cone: 0.7, spread: 0.6, tint: BoardVFX.gold)
            debris.burst(.star, at: middle, count: 6, speed: 7...15, size: 0.26...0.46, aim: aim, cone: 1.0, lift: 4)
        }
        kick(from: middle, force: 1)
    }

    private func grow(_ index: Int) {
        guard clusters.indices.contains(index) else { return }
        clusters[index].height.target = 1
        clusters[index].height.speed = 5
        clusters[index].sway.speed = clusters[index].side * 4
        let foot = clusters[index].foot
        GameHaptics.impact(.medium)
        debris.burst(.opal, at: foot, count: 12, speed: 7...17, size: 0.26...0.56, aim: .pi / 2, cone: 1.5, lift: 3, spread: 0.7)
        debris.burst(.magic, at: CGPoint(x: foot.x, y: foot.y + 70 * layout.unit), count: 1, speed: 1...3, size: 1.4...2.0)
        debris.burst(.spark, at: foot, count: 22, speed: 10...24, size: 0.4...0.9, aim: .pi / 2, cone: 1.6, tint: UIColor(red: 0.90, green: 0.64, blue: 1, alpha: 1))
        ripple(at: CGPoint(x: foot.x, y: foot.y + 50 * layout.unit), side: 420 * layout.unit, tint: UIColor(red: 0.86, green: 0.52, blue: 1, alpha: 1))
    }

    /// A fountain of solid stones. Neighbours leave at different speeds, so the plume opens like a flower.
    private func erupt(from mouths: [CGFloat], gems: Int, coins: Int, power: CGFloat) {
        let unit = layout.unit
        GameAudioManager.shared.play(.reward)
        GameHaptics.impact(.heavy)
        for (order, mouth) in mouths.enumerated() {
            let at = layout.point(mouth, 930), lean: CGFloat = mouth < 300 ? 0.34 : (mouth > 600 ? -0.34 : 0), total = gems + coins
            let slots = Set((0..<coins).map { ($0 * 2 + 1) * total / (coins * 2) })
            for index in 0..<total {
                let isCoin = slots.contains(index)
                let share = total == 1 ? 0 : CGFloat(index) / CGFloat(total - 1) - 0.5, wild = CGFloat((index * 37 + order * 11) % 17) / 17
                let angle = .pi / 2 - share * 1.15 - lean * (0.5 + wild), pace = (1_750 + 620 * wild) * power * unit
                let film: TreasureFilm = isCoin ? .coin : TreasureFilm.gems[(index + order * 2) % TreasureFilm.gems.count]
                treasure.toss(film, from: CGPoint(x: at.x + share * 120 * unit, y: at.y + wild * 30 * unit), velocity: CGVector(dx: cos(angle) * pace, dy: sin(angle) * pace),
                              radius: (isCoin ? 42 : 47 + 17 * wild) * unit, spin: (share > 0 ? 1 : -1) * (1.6 + 2.6 * wild), collectedAfter: isCoin ? 0.78 + 0.055 * Double(index) + 0.05 * Double(order) : nil)
            }
            debris.burst(.magic, at: CGPoint(x: at.x, y: at.y - 40 * unit), count: 2, speed: 1...4, size: 1.3...2.0, aim: .pi / 2, cone: 1.8)
            debris.burst(.spark, at: at, count: 30, speed: 14...34, size: 0.5...1.1, aim: .pi / 2, cone: 1.3, tint: BoardVFX.gold)
            debris.burst(.star, at: at, count: 6, speed: 10...20, size: 0.28...0.5, aim: .pi / 2, cone: 1.4, lift: 3)
            ripple(at: at, side: 560 * unit, tint: BoardVFX.gold)
            kick(from: at, force: 0.8)
        }
        leap.speed += 420 * unit
        companion?.feel(.cheer, for: 2.6)
    }

    private func hurlAtCamera() {
        let from = layout.point(466, 900), unit = layout.unit
        for (index, aim) in [CGFloat(2.45), 0.72, 1.85, 1.22].enumerated() {
            treasure.hurl(TreasureFilm.gems[(index * 2 + 1) % 6], from: from, velocity: CGVector(dx: cos(aim) * 1_050 * unit, dy: sin(aim) * 1_500 * unit), size: 104 * unit)
        }
    }

    private func collect(at point: CGPoint) {
        coinsHome += 1
        onCoin?(coinsHome)
        plaqueDip.speed -= 22 * layout.unit
        debris.burst(.spark, at: point, count: 9, speed: 5...14, size: 0.3...0.6, tint: BoardVFX.gold)
        ripple(at: point, side: 150 * layout.unit, tint: BoardVFX.gold)
    }

    /// Everything hanging or standing feels a blow.
    private func kick(from point: CGPoint, force: CGFloat) {
        for index in stars.indices where stars[index].landed { stars[index].rock.speed += (stars[index].socket.x < point.x ? 1 : -1) * 2.4 * force; stars[index].size.speed += 1.6 * force }
        for index in tailSwing.indices { tailSwing[index].speed += (index == 0 ? -4 : 4) * force }
        for index in clusters.indices { clusters[index].sway.speed += clusters[index].side * 1.8 * force }
        plaqueDip.speed -= 60 * force * layout.unit
    }

    private func ripple(at point: CGPoint, side: CGFloat, tint: UIColor) {
        let ring = SKSpriteNode(texture: RealmArt.texture("SolidRing"))
        ring.size = CGSize(width: side, height: side)
        ring.position = point
        ring.zPosition = 11
        ring.color = tint
        ring.colorBlendFactor = 1
        ring.setScale(0.3)
        let grow = SKAction.scale(to: 1, duration: 0.36)
        grow.timingMode = .easeOut
        ring.run(.sequence([.group([grow, .fadeOut(withDuration: 0.36)]), .removeFromParent()]))
        addChild(ring)
    }

    // MARK: Every frame

    override func update(_ currentTime: TimeInterval) {
        defer { lastTime = currentTime }
        guard let lastTime, !isCalm else { return }
        let dt = min(0.05, max(0, currentTime - lastTime)), step = CGFloat(dt)
        elapsed += dt
        while let next = pending.first, next.at <= elapsed { pending.removeFirst(); next.act() }
        companion?.tick(currentTime)
        throwStars()
        treasure.advance(step)
        knock()
        petals()
        debris.advance(dt)
        place(step)
    }

    private func throwStars() {
        for index in stars.indices where !stars[index].landed && elapsed >= stars[index].launch {
            let star = stars[index]
            star.node.isHidden = false
            if elapsed - star.launch < Beat.flight {
                if Int(elapsed * 60) % 2 == 0 {
                    debris.burst(.star, at: star.node.position, count: 1, speed: 0.5...2, size: 0.2...0.34)
                    debris.burst(.spark, at: star.node.position, count: 2, speed: 2...7, size: 0.4...0.7, tint: BoardVFX.gold)
                }
                continue
            }
            stars[index].landed = true
            stars[index].size = Spring(value: 1.5, target: 1, speed: -9, stiffness: 300, damping: 11)
            stars[index].rock.speed = index == 1 ? 5 : (index == 0 ? -7 : 7)
            for other in stars.indices where other != index && stars[other].landed {
                stars[other].rock.speed += (other < index ? 1 : -1) * 4.5
                stars[other].push.speed += (other < index ? -1 : 1) * 200 * layout.unit
            }
            let at = star.socket
            debris.burst(.star, at: at, count: 11, speed: 6...15, size: 0.26...0.52, lift: 4)
            debris.burst(.spark, at: at, count: 34, speed: 12...32, size: 0.5...1.1, tint: BoardVFX.gold)
            debris.burst(.dust, at: at, count: 12, speed: 2...9, size: 0.35...0.7, tint: BoardVFX.gold)
            ripple(at: at, side: star.side * 2.1, tint: BoardVFX.gold)
            leap.speed -= 160 * layout.unit
            companion?.feel(index == earned - 1 ? .cheer : .happy, for: 2.4)
            onStar?(index)
        }
    }

    private func knock() {
        for knock in treasure.physics.impacts where knock.force > 900 * layout.unit && elapsed - lastKnock > 0.045 {
            lastKnock = elapsed
            debris.burst(.spark, at: knock.point, count: 5, speed: 4...11, size: 0.26...0.5, aim: .pi / 2, cone: 2.4, tint: .white)
            if hypot(knock.point.x - layout.point(472, 0).x, 0) < 330 * layout.unit, abs(knock.point.y - layout.point(0, 960).y) < 60 * layout.unit { plaqueDip.speed -= 40 * layout.unit }
        }
    }

    /// Petals drift down for as long as the page is open.
    private func petals() {
        guard elapsed >= nextPetal else { return }
        nextPetal = elapsed + 0.55
        let share = CGFloat(Int(elapsed * 100) % 97) / 97
        let pink = UIColor(red: 0.98, green: 0.52, blue: 0.90, alpha: 1), violet = UIColor(red: 0.74, green: 0.52, blue: 1, alpha: 1)
        debris.burst(.leaf, at: CGPoint(x: share * size.width, y: size.height + 20), count: 1, speed: 0.4...1.4, size: 0.34...0.62, aim: -.pi / 2, cone: 0.8, tint: share > 0.5 ? pink : violet)
    }

    /// Puts every node where its physics says it is.
    private func place(_ dt: CGFloat) {
        let unit = layout.unit
        placeStars(dt)
        plaqueRise.advance(dt)
        plaqueDip.advance(dt)
        if let plaque {
            let share = plaqueRise.value
            plaque.position = CGPoint(x: layout.point(472, 0).x, y: layout.point(0, 1_062).y - (1 - share) * 620 * unit + plaqueDip.value)
            plaque.alpha = min(1, max(0, share * 2))
        }
        leap.advance(dt)
        companion?.position = CGPoint(x: layout.point(466, 0).x, y: layout.point(0, 960).y + leap.value + plaqueDip.value * 0.5)
        companion?.isHidden = leap.value < -440 * unit
        for index in clusters.indices {
            clusters[index].height.advance(dt)
            clusters[index].sway.advance(dt)
            let tall = max(0.001, clusters[index].height.value), breath = 0.62 + 0.16 * sin(CGFloat(elapsed) * 2.2 + clusters[index].side)
            clusters[index].node.xScale = (clusters[index].side < 0 ? 1 : -1) * (0.55 + 0.45 * min(1.1, tall))
            clusters[index].node.yScale = tall
            clusters[index].node.zRotation = -clusters[index].side * 0.10 + clusters[index].sway.value * 0.10
            clusters[index].node.isHidden = tall < 0.01
            clusters[index].glow.alpha = min(1, tall) * breath
        }
        placeRibbon(dt)
        aura?.alpha = min(0.85, CGFloat(elapsed) * 0.8) * (0.86 + 0.14 * sin(CGFloat(elapsed) * 1.7))
        for index in embers.indices {
            embers[index].position.y += embers[index].rise * dt
            if embers[index].position.y > size.height + 30 { embers[index].position.y = -30 }
            let ember = embers[index], time = CGFloat(elapsed), twinkle = 0.55 + 0.45 * sin(time * 3.1 + ember.phase * 5)
            ember.node.position = CGPoint(x: ember.position.x + sin(time * 0.7 + ember.phase) * ember.sway, y: ember.position.y)
            ember.node.alpha = twinkle * (ember.side > 40 * unit ? 0.75 : 0.95)
            ember.node.setScale(0.7 + 0.5 * twinkle)
        }
    }

    private func placeRibbon(_ dt: CGFloat) {
        unfurl.advance(dt)
        let open = unfurl.value, wave = sin(CGFloat(elapsed) * 1.9) * 0.02
        band?.xScale = max(0.02, open)
        band?.yScale = 1 + (1 - min(1, open)) * 0.5
        for index in tails.indices {
            tailSwing[index].advance(dt)
            let side: CGFloat = index == 0 ? -1 : 1, shown = min(1, max(0, (open - 0.35) / 0.55))
            tails[index].position = CGPoint(x: layout.point(470, 0).x + side * 264 * layout.unit * open, y: layout.point(0, 506).y)
            tails[index].xScale = -side * max(0.02, shown)
            tails[index].yScale = 0.6 + 0.4 * shown
            tails[index].zRotation = tailSwing[index].value * 0.07 + side * wave
        }
    }

    private func placeStars(_ dt: CGFloat) {
        for index in stars.indices {
            let star = stars[index]
            guard star.landed else {
                let share = CGFloat(min(1, max(0, (elapsed - star.launch) / Beat.flight))), eased = share * share * (3 - 2 * share)
                let lift = sin(share * .pi) * 250 * layout.unit
                star.node.position = CGPoint(x: star.start.x + (star.socket.x - star.start.x) * eased, y: star.start.y + (star.socket.y - star.start.y) * eased + lift)
                star.node.zRotation = star.tilt + (1 - share) * (index == 0 ? 9 : -9)
                star.node.setScale(0.45 + 1.05 * share)
                continue
            }
            stars[index].size.advance(dt)
            stars[index].rock.advance(dt)
            stars[index].push.advance(dt)
            let at = CGPoint(x: star.socket.x + stars[index].push.value, y: star.socket.y + sin(CGFloat(elapsed) * 1.6 + CGFloat(index)) * 3 * layout.unit)
            star.node.isHidden = false
            star.node.position = at
            star.node.zRotation = star.tilt + stars[index].rock.value * 0.5
            star.node.setScale(stars[index].size.value)
            star.halo.position = at
            star.halo.zRotation = star.node.zRotation
            star.halo.setScale(stars[index].size.value * (1 + 0.03 * sin(CGFloat(elapsed) * 3 + CGFloat(index) * 2)))
            star.halo.alpha = min(1, star.halo.alpha + dt * 6)
            if elapsed > star.glint, !isCalm {
                stars[index].glint = elapsed + 3.9
                debris.burst(.dust, at: CGPoint(x: at.x - star.side * 0.18, y: at.y + star.side * 0.20), count: 2, speed: 0...0.4, size: 0.9...1.4, tint: .white)
            }
        }
    }

    // MARK: Play with it

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self), !isCalm else { return }
        poke(at: point)
    }

    func poke(at point: CGPoint) {
        let unit = layout.unit
        GameHaptics.impact(.light)
        if let index = stars.firstIndex(where: { $0.landed && hypot($0.socket.x - point.x, $0.socket.y - point.y) < $0.side * 0.5 }) {
            stars[index].rock.speed += point.x < stars[index].socket.x ? 9 : -9
            stars[index].size.speed += 5
            debris.burst(.star, at: point, count: 6, speed: 5...11, size: 0.24...0.42, lift: 3)
            return
        }
        if let companion, hypot(companion.position.x - point.x, companion.position.y + 200 * unit - point.y) < 210 * unit { companion.feel(.happy); leap.speed += 700 * unit }
        for index in clusters.indices where hypot(clusters[index].foot.x - point.x, clusters[index].foot.y + 80 * unit - point.y) < 150 * unit { clusters[index].sway.speed += 9; clusters[index].height.speed += 3 }
        // Every tap throws up a few more stones.
        for index in 0..<4 where treasure.count < 40 {
            let aim = .pi / 2 + (CGFloat(index) - 1.5) * 0.34
            treasure.toss(TreasureFilm.gems[(index + Int(elapsed * 10)) % 6], from: point, velocity: CGVector(dx: cos(aim) * 1_050 * unit, dy: sin(aim) * 1_250 * unit), radius: 46 * unit, spin: CGFloat(index) - 1.5)
        }
        treasure.physics.shove(from: point, reach: 340 * unit, force: 1_500 * unit)
        debris.burst(.spark, at: point, count: 14, speed: 6...16, size: 0.3...0.7, tint: BoardVFX.gold)
    }
}

/// Letters set along the curve of a ribbon. They pop in from the middle, and hop on every beat.
struct ArcLettering: View {
    let text: String
    let size: CGFloat
    /// How far the middle stands above the ends.
    var rise: CGFloat = 0
    var beat = 0
    var isShown = true
    var isCalm = false
    var rim = Color(red: 0.24, green: 0.03, blue: 0.30)
    var font: Font?
    @State private var arrived = false
    @State private var jump = false

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(text.enumerated()), id: \.offset) { index, letter in glyph(String(letter), at: index) }
        }
        .fixedSize()
        .shadow(color: .black.opacity(0.45), radius: size * 0.05, y: size * 0.06)
        .accessibilityElement(children: .ignore)
        .onAppear { arrived = isShown }
        .onChange(of: isShown) { _, shown in arrived = shown }
        .onChange(of: beat) { _, _ in
            guard !isCalm else { return }
            jump = true
            Task { try? await Task.sleep(for: .milliseconds(110)); jump = false }
        }
    }

    private func glyph(_ letter: String, at index: Int) -> some View {
        let isHere = arrived || isCalm, last = CGFloat(max(1, text.count - 1)), across = CGFloat(index) / last * 2 - 1
        let scale: CGFloat = isHere ? (jump ? 1.14 : 1) : 0.1
        let curve = across * across * rise, lift: CGFloat = isHere ? (jump ? -size * 0.10 : 0) : size * 0.5
        let lean = Double(across) * Double(rise / max(1, size)) * 26
        let pop = Animation.spring(response: 0.40, dampingFraction: 0.48).delay(Double(abs(across)) * 0.20)
        let hop = Animation.spring(response: 0.24, dampingFraction: 0.42).delay(Double(abs(across)) * 0.10)
        let face: Font = font ?? StoryFont.title(size)
        return Text(letter)
            .font(face)
            .foregroundStyle(Color(red: 1, green: 0.99, blue: 0.97))
            .shadow(color: rim, radius: 0, x: size * 0.028, y: 0)
            .shadow(color: rim, radius: 0, x: -size * 0.028, y: 0)
            .shadow(color: rim, radius: 0, x: 0, y: size * 0.050)
            .scaleEffect(scale)
            .rotationEffect(.degrees(lean))
            .offset(y: curve + lift)
            .opacity(isHere ? 1 : 0)
            .animation(pop, value: arrived)
            .animation(hop, value: jump)
    }
}

/// Level Complete, laid out like the approved picture: three glowing stars, the ribbon, the
/// realm's friend between crystals, the score on its plaque, and the two joined buttons.
struct VictoryPage: View {
    @ObservedObject var game: GameSession
    let onContinue: () -> Void
    let onReplay: () -> Void
    let onMap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scene = VictoryScene(size: CGSize(width: 393, height: 852))
    @State private var starsShown = 0
    @State private var ribbonOpen = false
    @State private var coinsIn = 0
    @State private var countedScore = 0
    @State private var turning = false
    @State private var inviting = false

    static let art = CGSize(width: 920, height: 1_560)

    private var isCalm: Bool { reduceMotion || ProcessInfo.processInfo.arguments.contains("--uitesting") }
    private var realm: AtlasRealm { .containing(level: game.level) }
    private var coinsShown: Int { game.victoryRewardCoins * coinsIn / VictoryScene.coinCount }

    /// Where the picture sits on this screen.
    private struct Frame: Equatable {
        let size: CGSize, unit: CGFloat, left: CGFloat, top: CGFloat

        init(_ size: CGSize) {
            self.size = size
            unit = max(0.05, min(620 / VictoryPage.art.width, size.width / VictoryPage.art.width, size.height / VictoryPage.art.height))
            left = (size.width - VictoryPage.art.width * unit) / 2
            top = max(0, (size.height - VictoryPage.art.height * unit) / 2)
        }
    }

    var body: some View {
        ZStack {
            backdrop
            GeometryReader { geometry in content(Frame(geometry.size)) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("result.won")
        .onAppear {
            guard !isCalm else { return }
            withAnimation(.linear(duration: 60).repeatForever(autoreverses: false)) { turning = true }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true).delay(3.6)) { inviting = true }
        }
    }

    private var backdrop: some View {
        GeometryReader { geometry in
            let width = geometry.size.width, height = geometry.size.height
            ZStack {
                Image("WinBackdrop\(realm.artName)").resizable().scaledToFill().frame(width: width, height: height).clipped()
                Image("FXRays").resizable().frame(width: width * 2.1, height: width * 2.1).blendMode(.plusLighter).opacity(0.34)
                    .rotationEffect(.degrees(turning ? 360 : 0)).position(x: width / 2, y: height * 0.17)
                Image("FXRays").resizable().frame(width: width * 1.5, height: width * 1.5).blendMode(.plusLighter).opacity(0.22)
                    .rotationEffect(.degrees(turning ? -360 : 0)).position(x: width / 2, y: height * 0.47)
                Image("WinGarden").resizable().scaledToFit().frame(width: width * 0.46).position(x: width * 0.17, y: height - width * 0.14)
                Image("WinGarden").resizable().scaledToFit().frame(width: width * 0.52).scaleEffect(x: -1, y: 1).position(x: width * 0.83, y: height - width * 0.16)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func content(_ frame: Frame) -> some View {
        let grid = PageGrid(unit: frame.unit)
        return ZStack(alignment: .topLeading) {
            SpriteView(scene: scene, preferredFramesPerSecond: 60, options: [.allowsTransparency, .ignoresSiblingOrder]).accessibilityHidden(true)
            ZStack(alignment: .topLeading) {
                words(grid).allowsHitTesting(false)
                actions(grid)
            }
            .frame(width: Self.art.width * frame.unit, height: Self.art.height * frame.unit, alignment: .topLeading)
            .offset(x: frame.left, y: frame.top)
        }
        .onAppear { stage(frame) }
        .onChange(of: frame) { _, next in stage(next) }
    }

    private func stage(_ frame: Frame) {
        scene.scaleMode = .resizeFill
        scene.size = frame.size
        scene.isCalm = isCalm
        scene.onStar = { index in
            starsShown = max(starsShown, index + 1)
            let share = Double(index + 1) / Double(max(1, game.lastVictoryStars))
            withAnimation(isCalm ? nil : .easeOut(duration: 0.36)) { countedScore = Int(Double(game.score) * share) }
            guard !isCalm else { return }
            GameAudioManager.shared.play(.starAward)
            GameHaptics.impact(.heavy)
        }
        scene.onRibbon = { ribbonOpen = true }
        scene.onCoin = { count in
            withAnimation(isCalm ? nil : .spring(response: 0.22, dampingFraction: 0.5)) { coinsIn = count }
            if !isCalm { GameAudioManager.shared.play(.coin) }
            if !isCalm, count % 2 == 0 { GameHaptics.impact(.light) }
        }
        scene.present(.forRealm(realm), stars: game.lastVictoryStars,
                      layout: .init(origin: CGPoint(x: frame.left, y: frame.size.height - frame.top), unit: frame.unit))
    }

    private func words(_ grid: PageGrid) -> some View {
        let unit = grid.unit, ink = Color(red: 0.34, green: 0.07, blue: 0.13)
        return ZStack(alignment: .topLeading) {
            Color.clear.frame(width: 760 * unit, height: 300 * unit).contentShape(Rectangle()).position(grid.point(470, 250))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(game.lastVictoryStars) out of 3 stars earned")
                .accessibilityIdentifier("result.stars")
            ArcLettering(text: "Level Complete!", size: 98 * unit, rise: 48 * unit, beat: starsShown + (coinsIn == VictoryScene.coinCount ? 1 : 0), isShown: ribbonOpen, isCalm: isCalm)
                .accessibilityLabel("REALM RESTORED!")
                .accessibilityAddTraits(.isHeader)
                .position(grid.point(470, 442))
            if let milestone = game.victoryMilestoneTitle {
                Text(milestone).storyLettering(40 * unit, color: StoryPalette.gold).lineLimit(1).minimumScaleFactor(0.6).frame(width: 560 * unit)
                    .accessibilityIdentifier("result.milestone").position(grid.point(470, 602))
            }
            else if let note = game.victoryNote, isCalm || starsShown >= game.lastVictoryStars {
                Text(note).storyLettering(38 * unit, color: StoryPalette.gold).lineLimit(1).minimumScaleFactor(0.6).frame(width: 600 * unit)
                    .transition(.opacity).accessibilityIdentifier("result.note").position(grid.point(470, 602))
            }
            VStack(spacing: -10 * unit) {
                Text(game.victoryMilestoneTitle == nil ? "Level \(game.level) Score" : "Score").font(StoryFont.title(46 * unit)).foregroundStyle(ink)
                Text(countedScore.formatted()).font(StoryFont.title(98 * unit)).foregroundStyle(ink).monospacedDigit().contentTransition(.numericText())
                    .lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: 470 * unit)
            }
            .shadow(color: .white.opacity(0.55), radius: 0, y: 1)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Score \(game.score)")
            .position(grid.point(472, 1_056))
            .opacity(isCalm || starsShown > 0 ? 1 : 0)
            .animation(.easeOut(duration: 0.25), value: starsShown)
            HStack(spacing: 12 * unit) {
                Image("CurrencyCoin").resizable().scaledToFit().frame(width: 76 * unit, height: 76 * unit).scaleEffect(coinsIn % 2 == 1 ? 1.18 : 1)
                Text("+\(coinsShown.formatted())").storyLettering(62 * unit, color: StoryPalette.gold).monospacedDigit().contentTransition(.numericText())
                    .frame(width: 190 * unit, alignment: .leading)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("+\(game.victoryRewardCoins) COINS")
            .accessibilityAddTraits(.isStaticText)
            .accessibilityIdentifier("result.reward")
            .position(grid.point(512, 1_236))
        }
    }

    private func actions(_ grid: PageGrid) -> some View {
        let unit = grid.unit
        return ZStack(alignment: .topLeading) {
            Image("WinMoon").resizable().scaledToFit().frame(width: 216 * unit).rotationEffect(.degrees(inviting ? 3 : -3), anchor: .bottomLeading)
                .position(grid.point(166, 1_262)).accessibilityHidden(true).allowsHitTesting(false)
            Image("WinBar").resizable().scaledToFit().frame(width: 838 * unit).shadow(color: .black.opacity(0.5), radius: 8, y: 6)
                .position(grid.point(468, 1_398)).accessibilityHidden(true).allowsHitTesting(false)
            Button(action: onReplay) { Image("WinReplay").resizable().scaledToFit().frame(width: 216 * unit).frame(minWidth: 44, minHeight: 44).contentShape(Circle()) }
                .buttonStyle(StoryPressStyle())
                .accessibilityLabel("Replay level").accessibilityIdentifier("result.replay")
                .position(grid.point(180, 1_398))
            Button(action: onContinue) {
                Text("Next Level").pageTitle(88 * unit, rim: Color(red: 0.03, green: 0.26, blue: 0.05)).lineLimit(1).minimumScaleFactor(0.6)
                    .frame(width: 560 * unit, height: 190 * unit)
                    .background { Image("WinNext").resizable().accessibilityHidden(true) }
                    .shadow(color: Color(red: 0.5, green: 1, blue: 0.3).opacity(inviting ? 0.75 : 0), radius: inviting ? 14 : 2)
                    .scaleEffect(inviting ? 1.025 : 1)
                    .frame(minHeight: 44).contentShape(Capsule())
            }
            .buttonStyle(StoryPressStyle())
            .accessibilityLabel("NEXT LEVEL").accessibilityIdentifier("result.continue")
            .position(grid.point(592, 1_398))
            corner("NavMap", label: "Map", id: "result.map", unit: unit, action: onMap).position(grid.point(74, 70))
            ShareLink(item: "I restored \(game.levelTitle) in Sweet Realms and earned \(game.lastVictoryStars) stars!") {
                Image(systemName: "square.and.arrow.up").font(.system(size: 42 * unit, weight: .bold)).foregroundStyle(StoryPalette.gold)
                    .frame(width: max(44, 100 * unit), height: max(44, 100 * unit)).background { Image("BoosterRing").resizable() }.contentShape(Circle())
            }
            .accessibilityLabel("Share victory")
            .position(grid.point(846, 70))
        }
    }

    private func corner(_ art: String, label: String, id: String, unit: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(art).resizable().scaledToFit().padding(18 * unit).frame(width: max(44, 100 * unit), height: max(44, 100 * unit)).background { Image("BoosterRing").resizable() }.contentShape(Circle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}
