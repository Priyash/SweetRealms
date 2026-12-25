import SpriteKit
import SwiftUI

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
    var treasureCount: Int { treasure.count }

    override func didMove(to view: SKView) { backgroundColor = .clear }

    /// `width` is the page's width in its own units; `shelf` is where fallen things come to rest.
    func fit(_ size: CGSize, unit: CGFloat, width: CGFloat, height: CGFloat, shelf: CGFloat, origin: CGPoint) {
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
            addChild(treasure.layer)
            addChild(debris.layer)
        }
        let left = place(0, 0).x, right = place(width, 0).x, floor = place(0, shelf).y
        debris.setBounds(CGRect(x: left, y: floor, width: right - left, height: size.height * 2), cell: width / 9 * unit)
        treasure.physics.walls = left...right
        treasure.physics.floor = floor
        treasure.physics.gravity = width * 2.9 * unit
        treasure.rests = 2.6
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
        debris.advance(dt)
    }
}

/// The stall of the shop painting as a page of its own: sign, awning, gold posts and garden. Collections,
/// Power Gems and Power-Ups stand in it. Positions are the painting's own, 1848 x 3112. On a taller screen the
/// tent grows and the garden moves down with it; `content` is told by how much.
struct StallPage<Content: View>: View {
    let title: String
    let closeLabel: String
    let closeIdentifier: String
    let stage: PageStageScene
    var glints: [CGPoint] = []
    let onClose: () -> Void
    @ViewBuilder let content: (PageGrid, CGFloat) -> Content

    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(PowerSaving.key) private var saving = false

    private static var art: CGSize { CGSize(width: 1_848, height: 3_112) }
    /// The painting goes on above and below the stall.
    private static var above: CGFloat { 420 }
    private static var whole: CGFloat { 4_312 }

    var body: some View {
        ZStack {
            Color(red: 0.19, green: 0.10, blue: 0.29).ignoresSafeArea()
            GeometryReader { geometry in stall(geometry.size, foot: geometry.safeAreaInsets.bottom) }
        }
        .preferredColorScheme(.dark)
    }

    private func stall(_ size: CGSize, foot: CGFloat) -> some View {
        let unit: CGFloat = min(size.width / Self.art.width, size.height / Self.art.height)
        let width: CGFloat = Self.art.width * unit
        let extra: CGFloat = max(0, (size.height + foot) / unit - Self.art.height)
        let height: CGFloat = (Self.art.height + extra) * unit
        let origin = CGPoint(x: (size.width - width) / 2, y: 0)
        return ZStack(alignment: .topLeading) {
            if origin.x > 1 {   // a screen wider than the painting: its own colours, out of focus
                Image("ShopScene").resizable().frame(width: size.width * 1.2, height: height + Self.above * 2 * unit).blur(radius: 26).offset(x: -size.width * 0.1, y: -Self.above * unit).accessibilityHidden(true)
            }
            scenery(unit: unit, extra: extra).offset(x: origin.x, y: -Self.above * unit)
            shelves(PageGrid(unit: unit), extra: extra).frame(width: width, height: height, alignment: .topLeading).offset(x: origin.x)
            SpriteView(scene: stage, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(saving), options: [.allowsTransparency, .ignoresSiblingOrder])
                .allowsHitTesting(false).accessibilityHidden(true)
        }
        .onAppear { fit(size, unit: unit, origin: origin, extra: extra) }
        .onChange(of: size) { _, next in fit(next, unit: unit, origin: origin, extra: extra) }
    }

    /// The painting in three parts: awning, tent and garden. Only the plain tent and its posts stretch.
    private func scenery(unit: CGFloat, extra: CGFloat) -> some View {
        VStack(spacing: 0) {
            part(from: 0, to: 1_920, height: 1_920, unit: unit)
            part(from: 1_920, to: 2_720, height: 800 + extra, unit: unit)
            part(from: 2_720, to: Self.whole, height: Self.whole - 2_720, unit: unit)
        }
        .accessibilityHidden(true)
    }

    private func part(from top: CGFloat, to bottom: CGFloat, height: CGFloat, unit: CGFloat) -> some View {
        let stretch: CGFloat = height / (bottom - top)
        let tall: CGFloat = Self.whole * stretch * unit, shift: CGFloat = -top * stretch * unit
        return Color.clear.frame(width: Self.art.width * unit, height: height * unit)
            .overlay(alignment: .topLeading) { Image("ShopScene").resizable().frame(width: Self.art.width * unit, height: tall).offset(y: shift) }
            .clipped()
    }

    private func shelves(_ grid: PageGrid, extra: CGFloat) -> some View {
        let letters: CGFloat = min(156, 1_330 / CGFloat(max(1, title.count)))
        return ZStack(alignment: .topLeading) {
            content(grid, extra)
            AssetCloseButton(label: closeLabel, identifier: closeIdentifier, action: onClose).position(grid.point(130, 150))
            RealmCounter(art: "CurrencyCoin", count: game.coins).accessibilityLabel("\(game.coins) coins").position(grid.point(1_010, 192))
            RealmCounter(art: "CurrencyDiamond", count: game.diamonds).accessibilityLabel("\(game.diamonds) diamonds").position(grid.point(1_540, 192))
            PaintedHeadline(text: title, points: letters * grid.unit, rim: Color(red: 0.27, green: 0.04, blue: 0.32))
                .rotationEffect(.degrees(1.5)).accessibilityElement(children: .ignore).accessibilityLabel(title).accessibilityAddTraits([.isHeader, .isStaticText]).position(grid.point(938, 468))
        }
    }

    private func fit(_ size: CGSize, unit: CGFloat, origin: CGPoint, extra: CGFloat) {
        stage.scaleMode = .resizeFill
        stage.isCalm = CalmPreference.isCalm(reduceMotion: reduceMotion, saving: saving)
        stage.glints = [CGPoint(x: 428, y: 260), CGPoint(x: 520, y: 220), CGPoint(x: 640, y: 250), CGPoint(x: 1_330, y: 150)] + glints
        stage.fit(size, unit: unit, width: Self.art.width, height: Self.art.height + extra, shelf: 2_990 + extra, origin: origin)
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

/// Lets a scrolling list fade out at both ends instead of being cut off.
struct ScrollFade: View {
    let edge: CGFloat
    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: edge)
            Color.black
            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: edge)
        }
    }
}

/// The shop's green pill with white lettering. Without `isLit` it is the colour of clay.
struct CardPill: View {
    let text: String
    let size: CGSize
    var lettering: CGFloat
    var isWhole = false
    var isLit = true

    var body: some View {
        let rim: Color = isLit ? Color(red: 0.07, green: 0.29, blue: 0.04) : Color(red: 0.33, green: 0.17, blue: 0.14)
        let clay: Color = isLit ? Color.white : Color(red: 1, green: 0.76, blue: 0.62)
        let edge: CGFloat = lettering * 0.05, blur: CGFloat = lettering * 0.08, tick: CGFloat = lettering * 0.72, gap: CGFloat = lettering * 0.18
        let plate = size.width > size.height * 3.3 ? "ShopPillWide" : "ShopPill"
        return HStack(spacing: gap) {
            Text(text).font(StoryFont.price(lettering)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
            if isWhole { Image(systemName: "checkmark").font(.system(size: tick, weight: .black)) }
        }
        .foregroundStyle(Color.white)
        .shadow(color: rim, radius: 0, y: edge)
        .shadow(color: rim, radius: blur)
        .frame(width: size.width, height: size.height)
        .background { Image(plate).resizable().saturation(isLit ? 1 : 0).colorMultiply(clay).shadow(color: .black.opacity(0.3), radius: 2, y: 2) }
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
