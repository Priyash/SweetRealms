import SpriteKit
import SwiftUI

/// Glowing motes around the flower beds of a page. Each has a velocity and drag. Its bed pulls it back like a
/// spring, turns it slowly, warm air lifts it, a wandering wind stirs it, motes push each other apart, and a burst
/// blows them away until the bed has gathered them again. Lengths are points on the screen, y up.
struct MoteField {
    struct Bed: Equatable { let middle: CGPoint; let reach: CGFloat }
    struct Mote {
        let bed: Int
        let size: CGFloat
        let pace: CGFloat
        let phase: CGFloat
        var position: CGPoint
        var velocity = CGVector(dx: 0, dy: 0)
        /// From dim, 0, to bright, 1.
        func shine(at time: CGFloat) -> CGFloat { let wave = 0.5 + 0.5 * sin(time * pace + phase); return wave * wave }
    }

    let beds: [Bed]
    private(set) var motes: [Mote] = []
    private(set) var time: CGFloat = 0

    init(beds: [Bed], each: Int) {
        self.beds = beds
        for (index, bed) in beds.enumerated() {
            for number in 0..<each {
                let turn = CGFloat(number * 137 % 360) * .pi / 180, share = CGFloat((number * 53 + index * 29) % 97) / 97
                let out: CGFloat = bed.reach * (0.5 + 0.7 * share)
                let spot = CGPoint(x: bed.middle.x + cos(turn) * out, y: bed.middle.y + sin(turn) * out)
                motes.append(Mote(bed: index, size: 0.26 + 0.40 * share, pace: 1.3 + 1.9 * share, phase: turn * 3, position: spot))
            }
        }
    }

    mutating func advance(_ step: CGFloat) {
        guard step > 0, !motes.isEmpty else { return }
        time += step
        let each = motes.count / max(1, beds.count)
        for index in motes.indices {
            let mote = motes[index], bed = beds[mote.bed], reach = bed.reach
            let dx = mote.position.x - bed.middle.x, dy = mote.position.y - bed.middle.y, far = max(0.001, hypot(dx, dy))
            let pull: CGFloat = -2.4 * (far - reach * 0.85), turn: CGFloat = (mote.bed.isMultiple(of: 2) ? 0.5 : -0.5) * reach
            var ax: CGFloat = pull * dx / far - turn * dy / far, ay: CGFloat = pull * dy / far + turn * dx / far + 0.16 * reach
            let across: CGFloat = mote.position.x / reach, up: CGFloat = mote.position.y / reach
            ax += reach * 1.1 * sin(up * 1.7 + time * 0.9 + mote.phase)
            ay += reach * 1.1 * sin(across * 1.9 - time * 0.7 + mote.phase * 1.3)
            for other in (mote.bed * each)..<(mote.bed * each + each) where other != index {
                let ox = mote.position.x - motes[other].position.x, oy = mote.position.y - motes[other].position.y, gap = max(0.001, hypot(ox, oy)), room = reach * 0.30
                guard gap < room else { continue }
                let push: CGFloat = 5 * (room - gap)
                ax += push * ox / gap
                ay += push * oy / gap
            }
            let drag: CGFloat = max(0, 1 - 1.4 * step)
            motes[index].velocity.dx = (mote.velocity.dx + ax * step) * drag
            motes[index].velocity.dy = (mote.velocity.dy + ay * step) * drag
        }
        for index in motes.indices {
            motes[index].position.x += motes[index].velocity.dx * step
            motes[index].position.y += motes[index].velocity.dy * step
        }
    }

    /// A burst is felt most by the motes nearest to it.
    mutating func blow(from point: CGPoint, power: CGFloat) {
        for index in motes.indices {
            let reach = beds[motes[index].bed].reach, dx = motes[index].position.x - point.x, dy = motes[index].position.y - point.y, far = max(reach * 0.3, hypot(dx, dy))
            let speed: CGFloat = min(7 * reach, 22 * reach * reach / far) * power
            motes[index].velocity.dx += dx / far * speed
            motes[index].velocity.dy += dy / far * speed
        }
    }
}

/// Living air in front of a page: petals that drift down and settle on the lower rail, glints,
/// and solid treasure whenever something is won, bought or tapped. Touches pass through it.
/// Points are given on the page's own grid, with y pointing down.
@MainActor
final class PageStageScene: SKScene {
    private let treasure = TreasureField()
    private let debris = DebrisField()
    private var unit: CGFloat = 0.3
    private var origin = CGPoint.zero
    private var shelf: CGFloat = 1_800
    private var isBuilt = false
    private var elapsed = 0.0, nextPetal = 0.4, nextGlint = 0.8
    private var lastTime: TimeInterval?
    /// Places that catch the light now and then.
    var glints: [CGPoint] = []
    var petals: [UIColor] = [UIColor(red: 0.98, green: 0.50, blue: 0.74, alpha: 1), UIColor(red: 0.80, green: 0.55, blue: 1, alpha: 1), UIColor(red: 1, green: 0.84, blue: 0.50, alpha: 1)]
    var isCalm = false
    /// Flower beds of the page. Glowing motes live around them and obey MoteField.
    var bushes: [MoteField.Bed] = []
    private let garden = SKNode()
    private var motes = MoteField(beds: [], each: 0)
    private var lights: [SKSpriteNode] = []
    var moteCount: Int { lights.count }
    var treasureCount: Int { treasure.count }

    override func didMove(to view: SKView) { backgroundColor = .clear; view.stayDecoration() }

    /// `width` is the page's width in its own units; `shelf` is where fallen things come to rest.
    func fit(_ size: CGSize, unit: CGFloat, width: CGFloat, height: CGFloat, shelf: CGFloat, origin: CGPoint) {
        // While a page opens it can be measured as nothing, or less. There is no stage to set then; the next measure sets it.
        guard size.width > 0, size.height > 0, unit > 0, width > 0, unit.isFinite, size.width.isFinite, size.height.isFinite else { return }
        self.size = size
        self.unit = unit
        self.shelf = shelf
        self.origin = CGPoint(x: origin.x, y: size.height - origin.y)
        backgroundColor = .clear
        if !isBuilt {
            isBuilt = true
            DebrisField.prepare()
            treasure.prepare()
            debris.layer.zPosition = 4
            treasure.layer.zPosition = 3
            garden.zPosition = 2
            addChild(garden)
            addChild(treasure.layer)
            addChild(debris.layer)
        }
        let left = place(0, 0).x, right = place(width, 0).x, floor = place(0, shelf).y
        debris.setBounds(CGRect(x: left, y: floor, width: right - left, height: size.height * 2), cell: width / 9 * unit)
        treasure.physics.walls = left...right
        treasure.physics.floor = floor
        treasure.physics.gravity = width * 2.9 * unit
        treasure.rests = 2.6
        plant()
    }

    // MARK: Living light around the flowers

    private static let tints: [UIColor] = [
        UIColor(red: 1, green: 0.86, blue: 0.42, alpha: 1), UIColor(red: 1, green: 0.62, blue: 0.92, alpha: 1),
        UIColor(red: 0.86, green: 0.96, blue: 0.50, alpha: 1), UIColor(red: 0.82, green: 0.70, blue: 1, alpha: 1)
    ]

    private static let halos: [UIColor] = [
        UIColor(red: 1, green: 0.62, blue: 0.08, alpha: 1), UIColor(red: 0.98, green: 0.28, blue: 0.72, alpha: 1),
        UIColor(red: 1, green: 0.74, blue: 0.12, alpha: 1), UIColor(red: 0.66, green: 0.36, blue: 1, alpha: 1)
    ]

    /// Every bed gets a breathing pool of light and its own motes.
    private func plant() {
        let beds = bushes.map { MoteField.Bed(middle: place($0.middle.x, $0.middle.y), reach: $0.reach * unit) }
        guard beds != motes.beds else { return }
        garden.removeAllChildren()
        lights = []
        motes = MoteField(beds: beds, each: isCalm ? 0 : PowerSaving.enabled ? 5 : 12)
        guard !isCalm else { return }
        let glow = SKTexture(imageNamed: "FXGlow")
        for (index, bed) in beds.enumerated() {
            let pool = light(glow, side: bed.reach * 3, tint: Self.tints[index % 2])
            pool.position = bed.middle
            pool.alpha = 0.14
            let lift = SKAction.fadeAlpha(to: 0.24, duration: 1.7), dim = SKAction.fadeAlpha(to: 0.10, duration: 1.9 + Double(index) * 0.13)
            lift.timingMode = .easeInEaseOut
            dim.timingMode = .easeInEaseOut
            pool.run(.repeatForever(.sequence([lift, dim])))
            garden.addChild(pool)
        }
        for (index, mote) in motes.motes.enumerated() {
            let side: CGFloat = max(8, mote.size * beds[mote.bed].reach)
            // An amber halo that shows on the pale paper, and a bright heart that shows on the dark.
            let node = light(glow, side: side * 1.25, tint: Self.halos[(index + mote.bed) % Self.halos.count])
            node.blendMode = .alpha
            node.addChild(light(glow, side: side * 0.62, tint: Self.tints[(index + mote.bed) % Self.tints.count]))
            garden.addChild(node)
            lights.append(node)
        }
        showMotes()
    }

    private func light(_ glow: SKTexture, side: CGFloat, tint: UIColor) -> SKSpriteNode {
        let node = SKSpriteNode(texture: glow)
        node.size = CGSize(width: side, height: side)
        node.color = tint
        node.colorBlendFactor = 0.8
        node.blendMode = .add
        return node
    }

    private func showMotes() {
        for (node, mote) in zip(lights, motes.motes) {
            let shine = mote.shine(at: motes.time)
            node.position = mote.position
            node.alpha = 0.18 + 0.82 * shine
            node.setScale(0.70 + 0.45 * shine)
        }
    }

    private func place(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: origin.x + x * unit, y: origin.y - y * unit) }

    /// Treasure leaps from a point of the page. `scale` is a stone's radius in page units.
    func burst(x: CGFloat, y: CGFloat, gems: Int, coins: Int, scale: CGFloat = 46, power: CGFloat = 1, film: TreasureFilm? = nil) {
        guard !isCalm, isBuilt else { return }
        let at = place(x, y), total = gems + coins, pace = treasure.physics.gravity * 0.62 * power
        let slots = coins == 0 ? [] : Set((0..<coins).map { ($0 * 2 + 1) * total / (coins * 2) })
        for index in 0..<total {
            let share = total == 1 ? 0 : CGFloat(index) / CGFloat(total - 1) - 0.5, wild = CGFloat(index * 37 % 17) / 17, angle = .pi / 2 - share * 1.5
            let kind = slots.contains(index) ? TreasureFilm.coin : (film ?? TreasureFilm.gems[(index + Int(elapsed * 7)) % 6])
            treasure.toss(kind, from: at, velocity: CGVector(dx: cos(angle) * pace * (0.5 + 0.5 * wild), dy: sin(angle) * pace * (0.72 + 0.4 * wild)), radius: scale * (0.8 + 0.4 * wild) * unit, spin: (share > 0 ? 1 : -1) * (1.4 + 2.4 * wild))
        }
        motes.blow(from: at, power: power)
        debris.burst(.spark, at: at, count: 26, speed: 10...26, size: 0.4...0.9, aim: .pi / 2, cone: 2.6, tint: BoardVFX.gold)
        debris.burst(.star, at: at, count: 6, speed: 7...15, size: 0.24...0.44, lift: 4)
        debris.burst(.magic, at: at, count: 1, speed: 0.5...2, size: 0.7...1.0)
    }

    /// A small flourish without treasure, for taps and arrivals.
    func sparkle(x: CGFloat, y: CGFloat, count: Int = 12, tint colour: UIColor? = nil) {
        guard !isCalm, isBuilt else { return }
        let tint = colour ?? BoardVFX.gold
        debris.burst(.spark, at: place(x, y), count: count, speed: 5...15, size: 0.3...0.7, tint: tint)
        debris.burst(.dust, at: place(x, y), count: count / 2, speed: 1...5, size: 0.3...0.6, spread: 0.5, tint: tint)
    }

    /// Coins pour from above the page: a purchase went through.
    func shower(width: CGFloat, coins: Int) {
        guard !isCalm, isBuilt else { return }
        for index in 0..<coins {
            let share = CGFloat(index * 29 % max(1, coins)) / CGFloat(max(1, coins))
            treasure.toss(index % 4 == 3 ? TreasureFilm.gems[index % 6] : .coin, from: CGPoint(x: place(width * (0.12 + 0.76 * share), 0).x, y: size.height + CGFloat(30 + index * 26)), velocity: CGVector(dx: (0.5 - share) * 220 * unit, dy: 0),
                          radius: width * 0.032 * unit, spin: 1.5 + CGFloat(index % 5) * 0.6)
        }
    }

    override func update(_ currentTime: TimeInterval) {
        defer { lastTime = currentTime }
        guard let lastTime, !isCalm, isBuilt else { return }
        let dt = min(0.05, max(0, currentTime - lastTime))
        elapsed += dt
        if elapsed > nextPetal {
            nextPetal = elapsed + 0.62
            let share = CGFloat(Int(elapsed * 100) % 89) / 89
            debris.burst(.leaf, at: CGPoint(x: origin.x + share * max(1, size.width - origin.x * 2), y: size.height + 12), count: 1, speed: 0.3...1.2, size: 0.26...0.50, aim: -.pi / 2, cone: 0.9, tint: petals[Int(elapsed * 3) % petals.count])
        }
        if elapsed > nextGlint, !glints.isEmpty {
            nextGlint = elapsed + 0.46
            let spot = glints[Int(elapsed * 10) * 7 % glints.count]
            debris.burst(.dust, at: place(spot.x, spot.y), count: 2, speed: 0...0.5, size: 0.7...1.3, spread: 0.3, tint: .white)
        }
        for knock in treasure.physics.impacts where knock.force > treasure.physics.gravity * 0.30 { debris.burst(.spark, at: knock.point, count: 3, speed: 3...8, size: 0.22...0.4, aim: .pi / 2, cone: 2.4, tint: .white) }
        treasure.advance(CGFloat(dt))
        motes.advance(CGFloat(dt))
        showMotes()
        debris.advance(dt)
    }
}

/// Leaning white lettering inside a firm dark outline that drops a little, like the painted headlines.
struct PaintedHeadline: View {
    let text: String
    let points: CGFloat
    let rim: Color

    var body: some View {
        let edges: [CGSize] = Self.outline(width: max(1, points * 0.045), drop: points * 0.03)
        let blur: CGFloat = points * 0.05
        let line: some View = Text(text).font(StoryFont.headline(points)).lineLimit(1).fixedSize()
        return line
            .foregroundStyle(Color.white)
            .background {
                ZStack {
                    ForEach(edges.indices, id: \.self) { step in line.foregroundStyle(rim).offset(x: edges[step].width, y: edges[step].height) }
                }
                .shadow(color: rim.opacity(0.55), radius: blur, y: blur)
                .accessibilityHidden(true)
            }
    }

    /// Twelve steps around a letter; together they draw its outline.
    private static func outline(width: CGFloat, drop: CGFloat) -> [CGSize] {
        (0..<12).map { step -> CGSize in
            let angle: Double = Double(step) * Double.pi / 6
            let across: CGFloat = width * CGFloat(cos(angle))
            let down: CGFloat = width * CGFloat(sin(angle)) + drop
            return CGSize(width: across, height: down)
        }
    }
}

/// A cream card of any size, in the colours of the three painted ones.
struct CreamCard: View {
    let width: CGFloat
    let height: CGFloat
    let unit: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 88 * unit, style: .continuous)
        let paper = LinearGradient(colors: [Color(red: 0.98, green: 0.88, blue: 0.78), Color(red: 0.96, green: 0.83, blue: 0.72), Color(red: 0.95, green: 0.77, blue: 0.66)], startPoint: .top, endPoint: .bottom)
        let edge = LinearGradient(colors: [Color(red: 1, green: 0.96, blue: 0.89), Color(red: 1, green: 0.90, blue: 0.80).opacity(0.5)], startPoint: .top, endPoint: .bottom)
        return shape.fill(paper)
            .overlay(shape.inset(by: 4 * unit).strokeBorder(edge, lineWidth: 9 * unit))
            .frame(width: width * unit, height: height * unit)
            .shadow(color: Color(red: 0.12, green: 0, blue: 0.20).opacity(0.6), radius: 5, y: 4)
    }
}

/// Lettering of the cream cards: round, dark and firm.
extension Text {
    func cardLabel(_ size: CGFloat, lines: Int = 1) -> some View {
        font(StoryFont.price(size)).foregroundStyle(Color(red: 0.17, green: 0.06, blue: 0.10)).lineLimit(lines).minimumScaleFactor(0.6).shadow(color: .white.opacity(0.45), radius: 1)
    }
}

/// Cards that are dealt onto the page, one after another, each with its own small turn.
struct DealtIn: ViewModifier {
    let order: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDown = false

    func body(content: Content) -> some View {
        let still = reduceMotion || ProcessInfo.processInfo.arguments.contains("--uitesting") || isDown
        content
            .rotation3DEffect(.degrees(still ? 0 : 58), axis: (x: 1, y: 0.25, z: 0), anchor: .bottom)
            .rotationEffect(.degrees(still ? 0 : (order.isMultiple(of: 2) ? -14 : 14)))
            .scaleEffect(still ? 1 : 0.5)
            .offset(y: still ? 0 : -130)
            .opacity(still ? 1 : 0)
            .onAppear { withAnimation(.spring(response: 0.50, dampingFraction: 0.62).delay(0.22 + Double(order) * 0.06)) { isDown = true } }
    }
}
