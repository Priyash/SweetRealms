import GameCore
import SpriteKit
import SwiftUI

/// Everything on the Level Complete card that has weight. Stars are thrown in and slam into
/// their sockets, the chest drops and spills jewels that bounce, knock and pile up around it,
/// and the player can tap the pile to scatter it. Words and buttons stay in SwiftUI.
@MainActor
final class VictoryScene: SKScene {
    /// Where the card's furniture is, in scene points with the origin at the bottom left.
    struct Layout: Equatable {
        var stars: [CGPoint] = []
        var starSides: [CGFloat] = []
        var stage = CGRect.zero
        /// One design unit of the card, in points.
        var unit: CGFloat = 0.25
    }

    private struct Star {
        let node: SKSpriteNode
        let socket: CGPoint
        let side: CGFloat
        let tilt: CGFloat
        var launch: Double
        var start: CGPoint
        var landed = false
        var size = Spring(value: 1, target: 1, stiffness: 260, damping: 11)
        var rock = Spring(value: 0, target: 0, stiffness: 150, damping: 6)
        var push = Spring(value: 0, target: 0, stiffness: 240, damping: 12)
    }

    private static let flight = 0.46
    private static let firstStar = 0.55
    private static let betweenStars = 0.40
    static let treasure = ["Ruby", "Sapphire", "Emerald", "Citrine", "Amethyst", "Pearl"]

    var onStar: ((Int) -> Void)?
    var isCalm = false
    private(set) var physics = TreasurePhysics()
    private let debris = DebrisField()
    private var layout = Layout()
    private var character = CompanionCharacter.spark
    private var earned = 0
    private var coins = 0
    private var stars: [Star] = []
    private var chest: SKSpriteNode?
    private var chestDrop = Spring(value: 0, target: 0, stiffness: 190, damping: 10)
    private var chestSquash = Spring(value: 1, target: 1, stiffness: 320, damping: 11)
    private var companion: CompanionNode?
    private var loot: [SKSpriteNode] = []
    private var toSpill: [(at: Double, art: String, radius: CGFloat)] = []
    private var elapsed = 0.0
    private var lastTime: TimeInterval?
    private var lastKnock = 0.0
    private var hasThudded = false

    var lootCount: Int { loot.count }
    var isSettled: Bool { toSpill.isEmpty && physics.isAtRest && stars.allSatisfy(\.landed) }

    func present(_ character: CompanionCharacter, stars earned: Int, coins: Int, layout: Layout) {
        guard layout != self.layout || character != self.character || earned != self.earned else { return }
        self.character = character
        self.earned = earned
        self.coins = coins
        self.layout = layout
        rebuild()
    }

    override func didMove(to view: SKView) { backgroundColor = .clear }

    private func rebuild() {
        removeAllChildren()
        backgroundColor = .clear
        elapsed = 0; lastTime = nil; hasThudded = false
        stars = []; loot = []; toSpill = []
        guard layout.stars.count == 3, layout.stage.width > 0 else { return }
        let unit = layout.unit, stage = layout.stage
        DebrisField.prepare()
        debris.clear()
        debris.setBounds(CGRect(x: stage.minX, y: stage.minY, width: stage.width, height: size.height * 2), cell: 150 * unit)
        debris.layer.removeFromParent()
        debris.layer.zPosition = 30
        addChild(debris.layer)

        for index in 0..<3 {
            let socket = SKSpriteNode(texture: RealmArt.texture("WinStarEmpty")), side = layout.starSides[index]
            socket.size = CGSize(width: side, height: side)
            socket.position = layout.stars[index]
            socket.zRotation = CGFloat(1 - index) * 0.16
            socket.zPosition = 1
            addChild(socket)
            guard index < earned else { continue }
            let node = SKSpriteNode(texture: RealmArt.texture("WinStar"))
            node.size = CGSize(width: side * 1.04, height: side * 1.04)
            node.zPosition = 12 + CGFloat(index)
            node.isHidden = true
            addChild(node)
            // Thrown from alternate sides of the stage, so each one arrives on its own arc.
            let start = CGPoint(x: index == 1 ? stage.midX : (index == 0 ? stage.minX - side : stage.maxX + side), y: stage.minY - side)
            stars.append(Star(node: node, socket: layout.stars[index], side: side, tilt: CGFloat(1 - index) * 0.16,
                              launch: Self.firstStar + Double(index) * Self.betweenStars, start: start))
        }

        let friend = CompanionNode(character, height: 480 * unit)
        friend.canSleep = false
        friend.isAnimated = !isCalm
        friend.position = CGPoint(x: stage.minX + stage.width * 0.25, y: stage.minY)
        friend.zPosition = 6
        addChild(friend)
        companion = friend

        let box = SKSpriteNode(texture: RealmArt.texture("NavRewards")), source = box.texture?.size() ?? CGSize(width: 1, height: 1)
        let width = 540 * unit
        box.size = CGSize(width: width, height: width * source.height / max(1, source.width))
        box.anchorPoint = CGPoint(x: 0.5, y: 0)
        box.zPosition = 8
        addChild(box)
        chest = box
        chestDrop = Spring(value: isCalm ? 0 : 900 * unit, target: 0, stiffness: 190, damping: 17)
        chestSquash = Spring(value: 1, target: 1, stiffness: 320, damping: 10)

        physics = TreasurePhysics()
        physics.walls = (stage.minX + 10 * unit)...(stage.maxX - 10 * unit)
        physics.floor = stage.minY
        physics.gravity = 5_200 * unit
        let x = chestX, reach = width * 0.30
        // The body of the chest is solid; its open mouth is not.
        physics.ledges = [.init(from: CGPoint(x: x - reach, y: stage.minY + box.size.height * 0.16), to: CGPoint(x: x + reach, y: stage.minY + box.size.height * 0.16), thickness: box.size.height * 0.22),
                          .init(from: CGPoint(x: friend.position.x, y: stage.minY + 130 * unit), to: CGPoint(x: friend.position.x, y: stage.minY + 340 * unit), thickness: 150 * unit)]

        // More stars, more treasure. The coins shown are part of the show; the amount paid is written below.
        let count = 9 + earned * 5, opens = chestOpens
        for index in 0..<count {
            let isCoin = index % 3 == 1
            toSpill.append((at: opens + Double(index) * 0.055, art: isCoin ? "CurrencyCoin" : Self.treasure[index % Self.treasure.count],
                            radius: (isCoin ? 38 : 40 + CGFloat(index * 7 % 11)) * unit))
        }
        if isCalm { settleAtOnce() } else { place(0) }
    }

    private var chestX: CGFloat { layout.stage.minX + layout.stage.width * 0.72 }
    private var chestOpens: Double { Self.firstStar + Double(max(1, earned)) * Self.betweenStars + 0.42 }
    private var mouth: CGPoint { CGPoint(x: chestX, y: layout.stage.minY + (chest?.size.height ?? 0) * 0.62) }

    /// With Reduce Motion the finished picture is simply there.
    private func settleAtOnce() {
        for index in stars.indices { stars[index].landed = true }
        while !toSpill.isEmpty { spill(toSpill.removeFirst()) ; physics.advance(0.05) }
        for _ in 0..<160 { physics.advance(0.05) }
        place(0)
        for index in earnedIndices { onStar?(index) }
    }

    private var earnedIndices: Range<Int> { 0..<stars.count }

    override func update(_ currentTime: TimeInterval) {
        defer { lastTime = currentTime }
        guard let lastTime, !isCalm else { return }
        let dt = min(0.05, max(0, currentTime - lastTime))
        elapsed += dt
        companion?.tick(currentTime)
        throwStars()
        dropChest(CGFloat(dt))
        while let next = toSpill.first, next.at <= elapsed { toSpill.removeFirst(); spill(next) }
        physics.advance(CGFloat(dt))
        listenForKnocks()
        debris.advance(dt)
        place(CGFloat(dt))
    }

    private func throwStars() {
        for index in stars.indices where !stars[index].landed && elapsed >= stars[index].launch {
            let share = min(1, (elapsed - stars[index].launch) / Self.flight), star = stars[index]
            star.node.isHidden = false
            if share < 1 {
                if Int(elapsed * 60) % 2 == 0 {
                    debris.burst(.star, at: star.node.position, count: 1, speed: 0.5...2, size: 0.16...0.28)
                    debris.burst(.spark, at: star.node.position, count: 2, speed: 2...6, size: 0.3...0.5, tint: BoardVFX.gold)
                }
                continue
            }
            stars[index].landed = true
            stars[index].size = Spring(value: 1.45, target: 1, speed: -9, stiffness: 300, damping: 11)
            stars[index].rock.speed = index == 1 ? 5 : (index == 0 ? -7 : 7)
            // The blow travels: the stars already hanging swing away from it.
            for other in stars.indices where other != index && stars[other].landed {
                stars[other].rock.speed += (other < index ? 1 : -1) * 4.5
                stars[other].push.speed += (other < index ? -1 : 1) * 130 * layout.unit
            }
            let at = star.socket
            debris.burst(.star, at: at, count: 9, speed: 5...12, size: 0.22...0.42, lift: 4)
            debris.burst(.spark, at: at, count: 26, speed: 9...24, size: 0.4...0.8, tint: BoardVFX.gold)
            debris.burst(.magic, at: at, count: 2, speed: 0...1.5, size: 1.6...2.4)
            debris.burst(.dust, at: at, count: 10, speed: 2...7, size: 0.3...0.6, tint: BoardVFX.gold)
            ripple(at: at, side: star.side * 1.7)
            physics.shove(from: at, reach: layout.stage.width, force: 500 * layout.unit)
            companion?.feel(index == earned - 1 ? .cheer : .surprised, for: 2.4)
            onStar?(index)
        }
    }

    private func ripple(at point: CGPoint, side: CGFloat) {
        let ring = SKSpriteNode(texture: RealmArt.texture("SolidRing"))
        ring.size = CGSize(width: side, height: side)
        ring.position = point
        ring.zPosition = 11
        ring.color = BoardVFX.gold
        ring.colorBlendFactor = 1
        ring.setScale(0.3)
        let grow = SKAction.scale(to: 1, duration: 0.34)
        grow.timingMode = .easeOut
        ring.run(.sequence([.group([grow, .fadeOut(withDuration: 0.34)]), .removeFromParent()]))
        addChild(ring)
    }

    private func dropChest(_ dt: CGFloat) {
        guard elapsed > 0.12 else { return }
        let before = chestDrop.value
        chestDrop.advance(dt)
        if chestDrop.value < 0 { chestDrop.value = 0; chestDrop.speed = abs(chestDrop.speed) * 0.30 }
        if before > 0, chestDrop.value <= 0, !hasThudded {
            hasThudded = true
            chestSquash.speed = -6
            GameHaptics.impact(.medium)
            let foot = CGPoint(x: chestX, y: layout.stage.minY + 20 * layout.unit)
            debris.burst(.smoke, at: foot, count: 7, speed: 2...6, size: 0.8...1.5, aim: .pi / 2, cone: .pi * 1.1, spread: 0.9)
            debris.burst(.spark, at: foot, count: 14, speed: 6...14, size: 0.3...0.6, aim: .pi / 2, cone: .pi, tint: BoardVFX.gold)
        }
        chestSquash.advance(dt)
    }

    /// One piece leaps out of the chest. Alternate pieces go left and right, so the pile is even.
    private func spill(_ piece: (at: Double, art: String, radius: CGFloat)) {
        let unit = layout.unit, index = loot.count, side: CGFloat = index.isMultiple(of: 2) ? -1 : 1
        let scatter = CGFloat(index * 37 % 17) / 17
        let node = SKSpriteNode(texture: RealmArt.texture(piece.art)), source = node.texture?.size() ?? CGSize(width: 1, height: 1)
        let longest = max(source.width, source.height, 1), across = piece.radius * 2.12
        node.size = CGSize(width: across * source.width / longest, height: across * source.height / longest)
        node.zPosition = 14 + CGFloat(index % 9) * 0.1
        addChild(node)
        loot.append(node)
        physics.bodies.append(.init(position: CGPoint(x: mouth.x + side * scatter * 90 * unit, y: mouth.y),
                                    velocity: CGVector(dx: side * (260 + 1_150 * scatter) * unit - 160 * unit, dy: (2_350 + 900 * CGFloat(index * 23 % 11) / 11) * unit),
                                    radius: piece.radius, angle: CGFloat(index), spin: side * (4 + 9 * scatter)))
        guard !isCalm else { return }
        chestSquash.speed -= 1.4
        debris.burst(.spark, at: mouth, count: 4, speed: 7...17, size: 0.3...0.6, aim: .pi / 2, cone: 1.3, tint: BoardVFX.gold)
        if index.isMultiple(of: 4) { debris.burst(.magic, at: mouth, count: 1, speed: 1...3, size: 0.9...1.5, aim: .pi / 2, cone: 0.8) }
        if index.isMultiple(of: 5) { GameHaptics.impact(.light) }
    }

    private func listenForKnocks() {
        for knock in physics.impacts where knock.force > 1_500 * layout.unit && elapsed - lastKnock > 0.05 {
            lastKnock = elapsed
            debris.burst(.spark, at: knock.point, count: 4, speed: 3...9, size: 0.22...0.42, aim: .pi / 2, cone: 2.4, tint: .white)
        }
    }

    /// Puts every node where the physics says it is.
    private func place(_ dt: CGFloat) {
        for index in stars.indices {
            let star = stars[index]
            guard star.landed else {
                let share = CGFloat(min(1, max(0, (elapsed - star.launch) / Self.flight))), eased = share * share * (3 - 2 * share)
                let lift = sin(share * .pi) * layout.stage.width * 0.42
                star.node.position = CGPoint(x: star.start.x + (star.socket.x - star.start.x) * eased, y: star.start.y + (star.socket.y - star.start.y) * eased + lift)
                star.node.zRotation = star.tilt + (1 - share) * (index == 0 ? 9 : -9)
                star.node.setScale(0.55 + 0.90 * share)
                continue
            }
            star.node.isHidden = false
            stars[index].size.advance(dt)
            stars[index].rock.advance(dt)
            stars[index].push.advance(dt)
            star.node.position = CGPoint(x: star.socket.x + stars[index].push.value, y: star.socket.y)
            star.node.zRotation = star.tilt + stars[index].rock.value * 0.5
            star.node.setScale(stars[index].size.value)
        }
        if let chest {
            let tall = min(1.25, max(0.72, chestSquash.value))
            chest.position = CGPoint(x: chestX, y: layout.stage.minY - 14 * layout.unit + max(0, chestDrop.value))
            chest.xScale = 1 + (1 - tall) * 0.7
            chest.yScale = tall
        }
        for (node, body) in zip(loot, physics.bodies) {
            node.position = body.position
            node.zRotation = body.angle
        }
    }

    // MARK: Play with it

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self), !isCalm else { return }
        poke(at: point)
    }

    func poke(at point: CGPoint) {
        let unit = layout.unit
        if let index = stars.firstIndex(where: { $0.landed && hypot($0.socket.x - point.x, $0.socket.y - point.y) < $0.side * 0.5 }) {
            stars[index].rock.speed += point.x < stars[index].socket.x ? 9 : -9
            stars[index].size.speed += 5
            debris.burst(.star, at: point, count: 5, speed: 4...9, size: 0.2...0.34, lift: 3)
        } else {
            physics.shove(from: CGPoint(x: point.x, y: point.y - 60 * unit), reach: 460 * unit, force: 2_300 * unit)
            debris.burst(.spark, at: point, count: 12, speed: 5...14, size: 0.3...0.6, tint: BoardVFX.gold)
            if let companion, abs(companion.position.x - point.x) < 170 * unit { companion.feel(.happy) }
            if abs(chestX - point.x) < 200 * unit { chestSquash.speed -= 5 }
        }
        GameHaptics.impact(.light)
    }
}

/// Gold letters that drop in one at a time and jump again each time a star lands.
struct GoldLettering: View {
    let text: String
    let size: CGFloat
    /// Changes with every star.
    let beat: Int
    var isCalm = false
    @State private var arrived = false
    @State private var jump = false

    private static let face = LinearGradient(colors: [Color(red: 1, green: 0.98, blue: 0.74), Color(red: 1, green: 0.84, blue: 0.30), Color(red: 0.98, green: 0.58, blue: 0.10)],
                                             startPoint: .top, endPoint: .bottom)
    private static let rim = Color(red: 0.34, green: 0.06, blue: 0.16)

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(text.enumerated()), id: \.offset) { index, letter in
                glyph(String(letter), at: index)
            }
        }
        .shadow(color: .black.opacity(0.45), radius: size * 0.08, y: size * 0.07)
        .accessibilityElement(children: .ignore)
        .onAppear { arrived = true }
        .onChange(of: beat) { _, _ in
            guard !isCalm else { return }
            jump = true
            Task { try? await Task.sleep(for: .milliseconds(110)); jump = false }
        }
    }

    private func glyph(_ letter: String, at index: Int) -> some View {
        let isHere = arrived || isCalm, turn: Double = index.isMultiple(of: 2) ? -50 : 50
        let scale: CGFloat = isHere ? (jump ? 1.16 : 1) : 0.1
        let lift: CGFloat = isHere ? (jump ? -size * 0.13 : 0) : -size * 1.6
        let fromMiddle = abs(Double(index) - Double(text.count) / 2)
        let drop = Animation.spring(response: 0.42, dampingFraction: 0.50).delay(Double(index) * 0.028)
        let hop = Animation.spring(response: 0.24, dampingFraction: 0.42).delay(fromMiddle * 0.014)
        return Text(letter)
            .font(StoryFont.title(size))
            .foregroundStyle(Self.face)
            .shadow(color: Self.rim, radius: 0, x: size * 0.035, y: 0)
            .shadow(color: Self.rim, radius: 0, x: -size * 0.035, y: 0)
            .shadow(color: Self.rim, radius: 0, x: 0, y: size * 0.055)
            .scaleEffect(scale)
            .rotationEffect(.degrees(isHere ? 0 : turn))
            .offset(y: lift)
            .opacity(isHere ? 1 : 0)
            .animation(drop, value: arrived)
            .animation(hop, value: jump)
    }
}

/// Level Complete, laid out like the approved card: name plate, three stars, gold words,
/// the realm's friend beside the open chest, what was won, and what to do next.
struct VictoryPage: View {
    @ObservedObject var game: GameSession
    let onContinue: () -> Void
    let onReplay: () -> Void
    let onMap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scene = VictoryScene(size: CGSize(width: 390, height: 844))
    @State private var starsShown = 0
    @State private var countedScore = 0

    static let card = LevelCardFrame.art
    /// The card is stretched downwards to hold the stage; its corners keep their shape.
    static let height: CGFloat = 2_060

    private var isCalm: Bool { reduceMotion || ProcessInfo.processInfo.arguments.contains("--uitesting") }
    private var realm: AtlasRealm { .containing(level: game.level) }

    var body: some View {
        ZStack {
            StoryPalette.night.opacity(0.72).ignoresSafeArea()
            GeometryReader { geometry in content(Frame(geometry.size)) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("result.won")
    }

    /// Where the card sits on this screen.
    private struct Frame: Equatable {
        let size: CGSize, unit: CGFloat, left: CGFloat, top: CGFloat
        var width: CGFloat { VictoryPage.card.width * unit }
        var height: CGFloat { VictoryPage.height * unit }

        init(_ size: CGSize) {
            self.size = size
            let across = (size.width - 4) / VictoryPage.card.width, down = (size.height - 20) / (VictoryPage.height + 60)
            unit = max(0.05, min(560 / VictoryPage.card.width, across, down))
            left = (size.width - VictoryPage.card.width * unit) / 2
            top = max(6, (size.height - VictoryPage.height * unit) / 2)
        }
    }

    private func content(_ frame: Frame) -> some View {
        let glow = [(point: CGPoint(x: 540, y: 330), reach: CGFloat(380), tint: Color(red: 1, green: 0.72, blue: 0.30))]
        return ZStack(alignment: .topLeading) {
            PageHalo(lights: glow, unit: frame.width / 1_080).frame(width: frame.width, height: frame.height).offset(x: frame.left, y: frame.top)
            LevelCardFrame(unit: frame.unit, height: Self.height).modifier(PageArrival()).offset(x: frame.left, y: frame.top)
            SpriteView(scene: scene, preferredFramesPerSecond: 60, options: [.allowsTransparency, .ignoresSiblingOrder]).accessibilityHidden(true)
            words(PageGrid(unit: frame.unit)).frame(width: frame.width, height: frame.height, alignment: .topLeading).offset(x: frame.left, y: frame.top)
        }
        .onAppear { stage(frame) }
        .onChange(of: frame) { _, next in stage(next) }
    }

    /// Tells the scene where the painted card is, in its own upside-down coordinates.
    private func stage(_ frame: Frame) {
        let size = frame.size, unit = frame.unit, left = frame.left, top = frame.top
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: left + x * unit, y: size.height - top - y * unit) }
        scene.scaleMode = .resizeFill
        scene.size = size
        scene.isCalm = isCalm
        scene.onStar = { index in
            starsShown = max(starsShown, index + 1)
            let share = Double(index + 1) / Double(max(1, game.lastVictoryStars))
            withAnimation(isCalm ? nil : .easeOut(duration: 0.36)) { countedScore = Int(Double(game.score) * share) }
            guard !isCalm else { return }
            GameAudioManager.shared.play(.starAward)
            GameHaptics.impact(.heavy)
        }
        let floor = point(0, 1_500)
        scene.present(.forRealm(realm), stars: game.lastVictoryStars, coins: game.victoryRewardCoins,
                      layout: .init(stars: [point(390, 392), point(710, 356), point(1_030, 392)], starSides: [330 * unit, 420 * unit, 330 * unit],
                                    stage: CGRect(x: left + 110 * unit, y: floor.y, width: 1_200 * unit, height: 700 * unit), unit: unit))
    }

    private func words(_ grid: PageGrid) -> some View {
        ZStack(alignment: .topLeading) {
            headline(grid).allowsHitTesting(false)
            winnings(grid)
            actions(grid)
        }
    }

    private func headline(_ grid: PageGrid) -> some View {
        let unit = grid.unit
        return ZStack(alignment: .topLeading) {
            Text("Level \(game.level)").pageTitle(92 * unit).position(grid.point(710, 130))
            Color.clear.frame(width: 1_000 * unit, height: 300 * unit).contentShape(Rectangle()).position(grid.point(710, 380))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(game.lastVictoryStars) out of 3 stars earned")
                .accessibilityIdentifier("result.stars")
            GoldLettering(text: "Level Complete!", size: 158 * unit, beat: starsShown, isCalm: isCalm)
                .accessibilityLabel("REALM RESTORED!")
                .accessibilityAddTraits(.isHeader)
                .position(grid.point(710, 622))
            Text(game.victoryMilestoneTitle ?? "\(realm.title.capitalized) shines a little brighter")
                .font(StoryFont.label(56 * unit)).foregroundStyle(.white.opacity(0.92)).lineLimit(1).minimumScaleFactor(0.6)
                .frame(width: 1_080 * unit)
                .accessibilityIdentifier("result.milestone")
                .position(grid.point(710, 780))
            HStack(spacing: 26 * unit) {
                Text("Score").storyLettering(66 * unit, color: Color(red: 0.90, green: 0.78, blue: 1))
                Text(countedScore.formatted()).pageTitle(104 * unit).monospacedDigit().contentTransition(.numericText())
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Score \(game.score)")
            .position(grid.point(710, 882))
        }
    }

    private func winnings(_ grid: PageGrid) -> some View {
        let unit = grid.unit
        return HStack(spacing: 60 * unit) {
            reward("CurrencyCoin", "+\(game.victoryRewardCoins)", unit: unit)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("+\(game.victoryRewardCoins) COINS")
                .accessibilityIdentifier("result.reward")
            reward("NodeStar", "+\(game.lastVictoryStars)", unit: unit)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(game.lastVictoryStars) stars")
        }
        .allowsHitTesting(false)
        .position(grid.point(710, 1_650))
    }

    private func actions(_ grid: PageGrid) -> some View {
        let unit = grid.unit
        return ZStack(alignment: .topLeading) {
            LeafButton(title: "Next Level", width: 800 * unit, identifier: "result.continue", label: "NEXT LEVEL", action: onContinue)
                .position(grid.point(600, 1_900))
            roundButton("ReplayButton", label: "Replay level", id: "result.replay", side: 216 * unit, action: onReplay)
                .position(grid.point(1_132, 1_900))
            Button(action: onMap) {
                Image("NavMap").resizable().scaledToFit().frame(width: 150 * unit).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(StoryPressStyle())
            .accessibilityLabel("Map")
            .accessibilityIdentifier("result.map")
            .position(grid.point(214, 1_650))
            ShareLink(item: "I restored \(game.levelTitle) in Sweet Realms and earned \(game.lastVictoryStars) stars!") {
                Image(systemName: "square.and.arrow.up").font(.system(size: 62 * unit, weight: .bold)).foregroundStyle(StoryPalette.gold)
                    .frame(width: max(44, 130 * unit), height: max(44, 130 * unit)).contentShape(Rectangle())
            }
            .accessibilityLabel("Share victory")
            .position(grid.point(1_206, 1_650))
        }
    }

    private func reward(_ art: String, _ amount: String, unit: CGFloat) -> some View {
        HStack(spacing: 14 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 116 * unit, height: 116 * unit)
            Text(amount).storyLettering(88 * unit, color: StoryPalette.gold)
        }
    }

    private func roundButton(_ art: String, label: String, id: String, side: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(art).resizable().scaledToFit().frame(width: side, height: side).frame(minWidth: 44, minHeight: 44).contentShape(Circle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}
