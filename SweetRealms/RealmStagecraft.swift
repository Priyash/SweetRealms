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

/// The owner's Collections painting as a page: gold vines, flowers, books and ribbon. Collections, Power Gems
/// and Power-Ups share it. Positions are on a view of the painting 1000 wide and 1531 high; where the phone is
/// taller, only the plain paper and its rails stretch, and `content` is told by how much.
struct GalleryPage<Content: View>: View {
    let title: String
    /// Sits on the cover of the painted book.
    let emblem: String
    let closeLabel: String
    let closeIdentifier: String
    let stage: PageStageScene
    let onClose: () -> Void
    @ViewBuilder let content: (PageGrid, CGFloat) -> Content

    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(PowerSaving.key) private var saving = false
    @State private var isOpen = false
    @State private var swinging = false

    private static var art: CGSize { CGSize(width: 1_000, height: 1_531) }
    private static var counters: CGFloat { 50 }
    private var isCalm: Bool { CalmPreference.isCalm(reduceMotion: reduceMotion, saving: saving) }

    var body: some View {
        ZStack {
            PageBackdrop(level: game.level)
            GeometryReader { geometry in laidOut(geometry.size) }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(isCalm ? nil : .spring(response: 0.5, dampingFraction: 0.55).delay(0.28)) { isOpen = true }
            guard !isCalm else { return }
            withAnimation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true)) { swinging = true }
        }
    }

    private func laidOut(_ size: CGSize) -> some View {
        let room: CGFloat = size.height - Self.counters - 6
        let unit: CGFloat = min(640, size.width, room * Self.art.width / Self.art.height) / Self.art.width
        let extra: CGFloat = min(230, max(0, room / unit - Self.art.height))
        let width: CGFloat = Self.art.width * unit, height: CGFloat = (Self.art.height + extra) * unit
        let origin = CGPoint(x: (size.width - width) / 2, y: Self.counters + (room - height) / 2)
        return ZStack(alignment: .topLeading) {
            page(PageGrid(unit: unit), extra: extra).frame(width: width, height: height, alignment: .topLeading).modifier(PageArrival()).offset(x: origin.x, y: origin.y)
            balances.frame(width: size.width, height: 44)
            SpriteView(scene: stage, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(saving), options: [.allowsTransparency, .ignoresSiblingOrder])
                .allowsHitTesting(false).accessibilityHidden(true)
        }
        .onAppear { fit(size, unit: unit, origin: origin, extra: extra) }
        .onChange(of: size) { _, next in fit(next, unit: unit, origin: origin, extra: extra) }
    }

    /// What the player owns, in the counters of the shop.
    private var balances: some View {
        HStack(spacing: 14) {
            RealmCounter(art: "CurrencyCoin", count: game.coins).accessibilityLabel("\(game.coins) coins")
            RealmCounter(art: "CurrencyDiamond", count: game.diamonds).accessibilityLabel("\(game.diamonds) diamonds")
        }
    }

    private func fit(_ size: CGSize, unit: CGFloat, origin: CGPoint, extra: CGFloat) {
        stage.scaleMode = .resizeFill
        stage.isCalm = isCalm
        stage.glints = [CGPoint(x: 250, y: 224), CGPoint(x: 748, y: 232), CGPoint(x: 48, y: 440), CGPoint(x: 960, y: 440), CGPoint(x: 512, y: 1_462 + extra), CGPoint(x: 588, y: 120)]
        stage.fit(size, unit: unit, width: Self.art.width, height: Self.art.height + extra, shelf: 1_480 + extra, origin: origin)
    }

    private func page(_ grid: PageGrid, extra: CGFloat) -> some View {
        let unit = grid.unit, shown = isOpen || isCalm
        let length: CGFloat = CGFloat(title.count) / 11, rise: CGFloat = 17 * length * length * unit
        let touch: CGFloat = max(44, 150 * unit), turn: Double = swinging ? 4 : -4
        return ZStack(alignment: .topLeading) {
            PageHalo(lights: [(point: CGPoint(x: 556, y: 140), reach: 330, tint: Color(red: 0.86, green: 0.50, blue: 1))], unit: unit * 0.926).opacity(0.85).accessibilityHidden(true)
            painting(unit: unit, extra: extra).shadow(color: .black.opacity(0.5), radius: 16, y: 10)
            content(grid, extra)
            Image(emblem).resizable().scaledToFit().frame(width: 112 * unit, height: 108 * unit).shadow(color: Color(red: 0.24, green: 0, blue: 0.34).opacity(0.9), radius: 4, y: 3)
                .rotationEffect(.degrees(turn)).scaleEffect(shown ? 1 : 0.2).position(grid.point(492, 146)).accessibilityHidden(true)
            ArcLettering(text: title, size: 90 * unit, rise: rise, isShown: shown, isCalm: isCalm, font: StoryFont.price(90 * unit))
                .accessibilityLabel(title).accessibilityAddTraits([.isHeader, .isStaticText]).position(grid.point(505, 286))
            // The painted button is the button: only its touch area lies over it.
            Button(action: onClose) { Circle().fill(Color.white.opacity(0.001)).frame(width: touch, height: touch).contentShape(Circle()) }
                .buttonStyle(StoryPressStyle()).accessibilityLabel(closeLabel).accessibilityIdentifier(closeIdentifier).position(grid.point(892, 292))
        }
    }

    private func painting(unit: CGFloat, extra: CGFloat) -> some View {
        VStack(spacing: 0) {
            part(from: 0, to: 560, height: 560, unit: unit)
            part(from: 560, to: 1_200, height: 640 + extra, unit: unit)
            part(from: 1_200, to: Self.art.height, height: Self.art.height - 1_200, unit: unit)
        }
        .accessibilityHidden(true)
    }

    private func part(from top: CGFloat, to bottom: CGFloat, height: CGFloat, unit: CGFloat) -> some View {
        let stretch: CGFloat = height / (bottom - top)
        let tall: CGFloat = Self.art.height * stretch * unit, shift: CGFloat = -top * stretch * unit
        return Color.clear.frame(width: Self.art.width * unit, height: height * unit)
            .overlay(alignment: .topLeading) { Image("GalleryPage").resizable().frame(width: Self.art.width * unit, height: tall).offset(y: shift) }
            .clipped()
    }
}

/// Where the painting has its six cards, and what they become on a taller page.
struct GalleryShelf {
    static let perPage = 6
    let card: CGSize
    /// The strip under the cards for page gems and tabs.
    let foot: CGFloat

    init(extra: CGFloat) {
        let more: CGFloat = min(120, extra)
        card = CGSize(width: 268, height: 410 + more / 2)
        foot = 1_336 + more + (100 + extra - more) / 2
    }
    var middle: CGFloat { 474 + card.height + 19 }
    /// Lower edge of the second row.
    var end: CGFloat { 474 + card.height * 2 + 38 }
    func place(_ index: Int) -> CGPoint {
        CGPoint(x: 226 + CGFloat(index % 3) * 283, y: 474 + card.height / 2 + CGFloat(index / 3) * (card.height + 38))
    }
}

/// The raised card with its gold inlay, and what stands on it: a piece, its name, and one button or picture.
struct GalleryCard<Foot: View>: View {
    let art: String
    let title: String
    let size: CGSize
    let unit: CGFloat
    var isKnown = true
    var isFloating = false
    /// How much of the card's foot belongs to `foot`: a button, or a taller picture.
    var footing: CGFloat = 104
    @ViewBuilder let foot: () -> Foot

    var body: some View {
        let width: CGFloat = size.width * unit, height: CGFloat = size.height * unit
        let room: CGFloat = size.height - footing - 60, side: CGFloat = min(216, room - 30) * unit, middle: CGFloat = (room / 2 + 12) * unit
        let isLong = title.count > 16, letters: CGFloat = (isLong ? 34 : 41) * unit, nameY: CGFloat = height - (footing + (isLong ? 34 : 24)) * unit
        let drift: CGFloat = (isFloating ? -5 : 5) * unit, turn: Double = isFloating ? 14 : -14
        return ZStack(alignment: .topLeading) {
            Image("GalleryCard").resizable().frame(width: width * 1.061, height: height * 1.041).position(x: width / 2, y: height / 2).saturation(isKnown ? 1 : 0.75)
                .shadow(color: Color(red: 0.42, green: 0.16, blue: 0.08).opacity(0.5), radius: 4, y: 4)
            if isKnown {
                Image("FXRays").resizable().frame(width: 270 * unit, height: 270 * unit).blendMode(.plusLighter).opacity(0.6).rotationEffect(.degrees(turn)).position(x: width / 2, y: middle)
                Image(art).resizable().scaledToFit().frame(width: side, height: side).shadow(color: Color(red: 0.36, green: 0.10, blue: 0.14).opacity(0.55), radius: 4, y: 5).offset(y: drift).position(x: width / 2, y: middle)
            } else {
                Image(art).renderingMode(.template).resizable().scaledToFit().frame(width: side * 0.86, height: side * 0.86).foregroundStyle(Color(red: 0.45, green: 0.24, blue: 0.14).opacity(0.42)).position(x: width / 2, y: middle)
            }
            Text(title).cardLabel(letters, lines: isLong ? 2 : 1).multilineTextAlignment(.center).frame(width: 218 * unit, height: 78 * unit).position(x: width / 2, y: nameY)
            foot().position(x: width / 2, y: height - (footing / 2 + 10) * unit)
        }
        .frame(width: width, height: height)
        .contentShape(Rectangle())
    }
}

/// A gel button in a gold rim: green when it is live, clay when it is not.
struct GalleryPill<Label: View>: View {
    let unit: CGFloat
    var isLit = true
    @ViewBuilder let label: () -> Label

    var body: some View {
        HStack(spacing: 7 * unit) { label() }
            .frame(width: 176 * unit, height: 66 * unit)
            .background { Image(isLit ? "GalleryPill" : "GalleryPillOff").resizable().frame(width: 216 * unit, height: 82 * unit).shadow(color: .black.opacity(0.3), radius: 2, y: 2) }
    }
}

/// The gems that show which page of cards is open.
struct GalleryDots: View {
    let count: Int
    let current: Int
    let unit: CGFloat

    var body: some View {
        HStack(spacing: 14 * unit) {
            ForEach(0..<count, id: \.self) { index in
                Image("CurrencyDiamond").resizable().scaledToFit().frame(width: 44 * unit, height: 44 * unit)
                    .saturation(index == current ? 1 : 0.1).opacity(index == current ? 1 : 0.55).scaleEffect(index == current ? 1.2 : 0.85)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: current)
        .accessibilityHidden(true)
    }
}

/// Cards in pages of six that turn with a swipe.
struct GalleryPages<Item: Identifiable, Card: View>: View {
    let items: [Item]
    let grid: PageGrid
    let shelf: GalleryShelf
    @Binding var page: Int?
    @ViewBuilder let card: (Item, Int) -> Card

    var body: some View {
        let unit = grid.unit, count = (items.count + GalleryShelf.perPage - 1) / GalleryShelf.perPage
        let width: CGFloat = 884 * unit, height: CGFloat = (shelf.card.height * 2 + 38 + 56) * unit
        return ScrollView(.horizontal) {
            HStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { number in
                    sheet(number).frame(width: width, height: height, alignment: .topLeading)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $page)
        .scrollIndicators(.hidden)
        .frame(width: width, height: height)
        .position(grid.point(509, shelf.middle))
    }

    private func sheet(_ number: Int) -> some View {
        let first = number * GalleryShelf.perPage, last = min(items.count, first + GalleryShelf.perPage)
        return ZStack(alignment: .topLeading) {
            ForEach(Array(items[first..<last].enumerated()), id: \.element.id) { index, item in
                let place = shelf.place(index), top: CGFloat = shelf.middle - shelf.card.height - 47
                card(item, index).modifier(DealtIn(order: index)).position(grid.point(place.x - 67, place.y - top))
            }
        }
    }
}

/// One piece brought close: large, with a picture of what it does or one line on where it comes from.
struct GallerySpotlight: View {
    let art: String
    let title: String
    let detail: String
    var rule: String?
    var isKnown = true
    let unit: CGFloat
    let onClose: () -> Void
    @State private var turning = false

    var body: some View {
        Button(action: onClose) {
            ZStack {
                RoundedRectangle(cornerRadius: 70 * unit).fill(Color(red: 0.17, green: 0.03, blue: 0.25).opacity(0.62)).frame(width: 890 * unit, height: 1_010 * unit).blur(radius: 14 * unit)
                Image("GalleryPlate").resizable().frame(width: 846 * unit, height: 778 * unit).shadow(color: .black.opacity(0.45), radius: 10, y: 8)
                VStack(spacing: 14 * unit) {
                    ZStack {
                        Image("FXRays").resizable().frame(width: 480 * unit, height: 480 * unit).blendMode(.plusLighter).opacity(0.8).rotationEffect(.degrees(turning ? 24 : -24))
                        if isKnown {
                            Image(art).resizable().scaledToFit().shadow(color: Color(red: 0.36, green: 0.10, blue: 0.14).opacity(0.6), radius: 6, y: 7)
                        } else {
                            Image(art).renderingMode(.template).resizable().scaledToFit().foregroundStyle(Color(red: 0.45, green: 0.24, blue: 0.14).opacity(0.42))
                        }
                    }
                    .frame(width: 300 * unit, height: (rule == nil ? 360 : 240) * unit)
                    Text(title).cardLabel(66 * unit).frame(width: 700 * unit)
                    if let rule { RulePicture(name: rule, width: 660 * unit) } else { Text(detail).font(StoryFont.price(44 * unit)).foregroundStyle(Color(red: 0.42, green: 0.18, blue: 0.20)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7).frame(width: 680 * unit) }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(title). \(detail)")
        .accessibilityHint("Closes this card.")
        .accessibilityIdentifier("gallery.spotlight")
        .transition(.scale(scale: 0.6).combined(with: .opacity))
        .onAppear { withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { turning = true } }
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
