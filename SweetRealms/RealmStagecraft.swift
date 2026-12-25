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

/// The page of the approved Collections picture, restored from the painting itself: gold vines,
/// flowers, the book and the ribbon. Only the title, the counters and the content are live.
/// Positions are on the painting's own grid of 984 x 1500.
struct ParchmentPage<Content: View>: View {
    let title: String
    /// Stands in front of the painted book, for pages about something else.
    var emblem: String?
    let closeLabel: String
    let closeIdentifier: String
    let stage: PageStageScene
    let onClose: () -> Void
    @ViewBuilder let content: (PageGrid) -> Content

    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(PowerSaving.key) private var saving = false
    @State private var isOpen = false
    @State private var swinging = false

    static var art: CGSize { CGSize(width: 984, height: 1_500) }
    private static var counterRoom: CGFloat { 48 }
    private var isCalm: Bool { CalmPreference.isCalm(reduceMotion: reduceMotion, saving: saving) }

    var body: some View {
        GeometryReader { geometry in
            let room = geometry.size.height - Self.counterRoom - 8
            let width = min(620, geometry.size.width - 2, room * Self.art.width / Self.art.height)
            let unit = width / Self.art.width, height = Self.art.height * unit
            let origin = CGPoint(x: (geometry.size.width - width) / 2, y: Self.counterRoom + (room - height) / 2)
            ZStack(alignment: .topLeading) {
                page(PageGrid(unit: unit)).frame(width: width, height: height, alignment: .topLeading).modifier(PageArrival()).offset(x: origin.x, y: origin.y)
                balances.frame(width: geometry.size.width, height: 44)
                SpriteView(scene: stage, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(saving), options: [.allowsTransparency, .ignoresSiblingOrder])
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
            .onAppear { fit(geometry.size, unit: unit, origin: origin) }
            .onChange(of: geometry.size) { _, size in fit(size, unit: unit, origin: origin) }
        }
        .onAppear {
            withAnimation(isCalm ? nil : .spring(response: 0.5, dampingFraction: 0.55).delay(0.28)) { isOpen = true }
            guard !isCalm else { return }
            withAnimation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true)) { swinging = true }
        }
    }

    /// What the player owns, in the counters of the shop.
    private var balances: some View {
        HStack(spacing: 14) {
            RealmCounter(art: "CurrencyCoin", count: game.coins).accessibilityLabel("\(game.coins) coins")
            RealmCounter(art: "CurrencyDiamond", count: game.diamonds).accessibilityLabel("\(game.diamonds) diamonds")
        }
    }

    private func fit(_ size: CGSize, unit: CGFloat, origin: CGPoint) {
        stage.scaleMode = .resizeFill
        stage.isCalm = isCalm
        stage.fit(size, unit: unit, width: Self.art.width, height: Self.art.height, shelf: 1_438, origin: origin)
    }

    private func page(_ grid: PageGrid) -> some View {
        let unit = grid.unit, shown = isOpen || isCalm
        let length: CGFloat = CGFloat(title.count) / 11
        let rise: CGFloat = 20 * length * length
        let touch: CGFloat = max(44, 150 * unit), halo: CGFloat = unit * Self.art.width / 1_080
        return ZStack(alignment: .topLeading) {
            PageHalo(lights: [(point: CGPoint(x: 540, y: 130), reach: 320, tint: Color(red: 0.80, green: 0.42, blue: 1))], unit: halo).opacity(0.8)
            Image("FXRays").resizable().frame(width: 900 * unit, height: 900 * unit).blendMode(.plusLighter).opacity(0.45)
                .rotationEffect(.degrees(swinging ? 12 : -12)).position(grid.point(496, 130)).accessibilityHidden(true)
            Image("CollectionPage").resizable().frame(width: Self.art.width * unit, height: Self.art.height * unit).shadow(color: .black.opacity(0.5), radius: 18, y: 12).accessibilityHidden(true)
            content(grid)
            if let emblem {
                Image("FXGlow").resizable().frame(width: 400 * unit, height: 330 * unit).blendMode(.plusLighter).opacity(0.9).position(grid.point(494, 116)).accessibilityHidden(true)
                Image(emblem).resizable().scaledToFit().frame(width: 252 * unit, height: 214 * unit).shadow(color: Color(red: 0.30, green: 0.05, blue: 0.42).opacity(0.9), radius: 9, y: 4)
                    .rotationEffect(.degrees(swinging ? 3.5 : -3.5), anchor: .bottom)
                    .scaleEffect(shown ? 1 : 0.2).position(grid.point(494, 112)).accessibilityHidden(true)
            }
            ArcLettering(text: title, size: 92 * unit, rise: rise * unit, isShown: shown, isCalm: isCalm)
                .accessibilityLabel(title).accessibilityAddTraits(.isHeader).position(grid.point(491, 270))
            // The painted button is the button: only its touch area is laid over it.
            Button(action: onClose) { Circle().fill(Color.white.opacity(0.001)).frame(width: touch, height: touch).contentShape(Circle()) }
                .buttonStyle(StoryPressStyle()).accessibilityLabel(closeLabel).accessibilityIdentifier(closeIdentifier)
                .position(grid.point(869, 278))
        }
    }
}

/// Lettering of the Collections painting: round, dark and firm on the cream cards.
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

/// The painting's green pill with white lettering. Without `isLit` it is the colour of clay.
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
