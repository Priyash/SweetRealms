import SpriteKit
import SwiftUI

/// Every place the menu, a page or a button can lead to.
enum RealmPlace: Equatable { case home, map, play, events, quests, inbox, collection, powers, shop, lives, pass, settings }

/// Measures shared by Home and the framed pages. The width of a phone counts 407 units. Things at the top hang
/// from the safe area, things at the bottom stand on the menu, and what lies between shares the room that is left.
struct GardenFrame {
    let size: CGSize
    let top: CGFloat
    let bottom: CGFloat
    static let width: CGFloat = 407

    var unit: CGFloat { min(size.width, 560) / Self.width }
    var left: CGFloat { (size.width - Self.width * unit) / 2 }
    var middle: CGFloat { size.width / 2 }
    var menuWidth: CGFloat { RealmMenu.width(in: size.width) }
    /// The middle and the upper edge of the menu.
    var menu: CGFloat { size.height - max(bottom * 0.42, 5) - menuWidth * RealmMenu.ratio / 2 }
    var menuTop: CGFloat { menu - menuWidth * RealmMenu.ratio / 2 }
    func down(_ y: CGFloat) -> CGFloat { top + y * unit }
    /// The same place for the stage, which counts from the safe area.
    func stage(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: (x - left) / unit, y: (y - top) / unit) }
}

/// Lays `content` over the whole screen, with the measures of the phone. Shared by Home and the framed pages.
struct FullScreenCanvas<Content: View>: View {
    @ViewBuilder let content: (GardenFrame) -> Content
    var body: some View {
        GeometryReader { geometry in
            let safe = geometry.safeAreaInsets
            let whole = CGSize(width: geometry.size.width + safe.leading + safe.trailing, height: geometry.size.height + safe.top + safe.bottom)
            // The clear sheet covers the screen and the content lies on it, so both share one origin.
            Color.clear
                .overlay { ZStack(alignment: .topLeading) { content(GardenFrame(size: whole, top: safe.top, bottom: safe.bottom)) }.frame(width: whole.width, height: whole.height) }
                .ignoresSafeArea()
        }
        .background(Color(red: 0.10, green: 0.13, blue: 0.32).ignoresSafeArea())
        .preferredColorScheme(.dark)
    }
}

/// A painted frame that any page can use. Positions are on the picture, in its own units. On a taller phone only
/// the straight rails between `stretch` grow; the content is told by how much.
struct PanelSkin {
    let art: String
    let size: CGSize
    let title: CGPoint
    let titleSize: CGFloat
    let titleRise: CGFloat
    let close: CGPoint
    let stretch: ClosedRange<CGFloat>
    let most: CGFloat
    let glints: [CGPoint]
    /// Middle and reach of the flowers, where the light gathers.
    let flowers: [(CGPoint, CGFloat)]

    static let violet = PanelSkin(art: "PanelViolet", size: CGSize(width: 1_132, height: 1_389), title: CGPoint(x: 569, y: 218), titleSize: 92, titleRise: 16, close: CGPoint(x: 1_031, y: 243), stretch: 460...1_000, most: 280,
                                  glints: [CGPoint(x: 566, y: 72), CGPoint(x: 566, y: 284), CGPoint(x: 76, y: 1_150), CGPoint(x: 1_060, y: 1_150)],
                                  flowers: [(CGPoint(x: 230, y: 180), 105), (CGPoint(x: 900, y: 160), 100), (CGPoint(x: 100, y: 1_250), 130), (CGPoint(x: 1_030, y: 1_250), 130)])
    static let parchment = PanelSkin(art: "PanelCollections", size: CGSize(width: 1_024, height: 1_536), title: CGPoint(x: 518, y: 290), titleSize: 104, titleRise: 20, close: CGPoint(x: 915, y: 297), stretch: 540...1_230, most: 240,
                                     glints: [CGPoint(x: 490, y: 118), CGPoint(x: 512, y: 372), CGPoint(x: 512, y: 1_424), CGPoint(x: 42, y: 430)],
                                     flowers: [(CGPoint(x: 170, y: 180), 120), (CGPoint(x: 830, y: 180), 120), (CGPoint(x: 160, y: 1_400), 130), (CGPoint(x: 870, y: 1_400), 130)])
}

/// Where a panel lies on the phone, and how far it was stretched.
struct PanelGrid {
    let skin: PanelSkin
    let unit: CGFloat
    let extra: CGFloat
    let origin: CGPoint

    init(_ skin: PanelSkin, in frame: GardenFrame, top: CGFloat, foot: CGFloat) {
        let room: CGFloat = max(200, foot - top)
        let unit: CGFloat = min(min(frame.size.width - 4, 600) / skin.size.width, room / skin.size.height)
        let extra: CGFloat = min(skin.most, max(0, room / unit - skin.size.height))
        let tall: CGFloat = (skin.size.height + extra) * unit
        self.skin = skin
        self.unit = unit
        self.extra = extra
        origin = CGPoint(x: (frame.size.width - skin.size.width * unit) / 2, y: top + (room - tall) / 2)
    }
    var size: CGSize { CGSize(width: skin.size.width * unit, height: (skin.size.height + extra) * unit) }
    /// Below the rails everything moves down by the stretch.
    func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: origin.x + x * unit, y: origin.y + y * unit) }
}

/// Night garden, a painted panel, the counters above and the menu below. Collection, Power Gems, Power-Ups and
/// Achievements are this one page with a different skin and content. All words are set by the app.
struct PanelPage<Content: View, Footer: View>: View {
    let skin: PanelSkin
    let title: String
    var chosen: RealmPlace?
    /// Room kept between the panel and the menu for `footer`, in page units.
    var footerRoom: CGFloat = 0
    let closeIdentifier: String
    let stage: PageStageScene
    let onGo: (RealmPlace) -> Void
    @ViewBuilder let content: (PanelGrid) -> Content
    @ViewBuilder let footer: (GardenFrame, CGFloat) -> Footer

    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(PowerSaving.key) private var saving = false
    @State private var sways = false
    @State private var isOpen = false

    private var isCalm: Bool { CalmPreference.isCalm(reduceMotion: reduceMotion, saving: saving) }

    var body: some View {
        FullScreenCanvas { frame in
            let unit = frame.unit, foot: CGFloat = frame.menuTop - (footerRoom + 2) * unit
            layers(frame, PanelGrid(skin, in: frame, top: frame.top + 48, foot: foot))
        }
        .onAppear {
            withAnimation(isCalm ? nil : .spring(response: 0.5, dampingFraction: 0.6).delay(0.12)) { isOpen = true }
            guard !isCalm else { return }
            withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true)) { sways = true }
        }
    }

    private func layers(_ frame: GardenFrame, _ grid: PanelGrid) -> some View {
        ZStack(alignment: .topLeading) {
            Image("GardenSky").resizable().scaledToFill().frame(width: frame.size.width, height: frame.size.height).clipped().accessibilityHidden(true)
            GardenBlossoms(frame: frame, sways: sways)
            GardenCrystals(frame: frame, foot: frame.menuTop + 12 * frame.unit, sways: sways)
            panel(grid).scaleEffect(isOpen || isCalm ? 1 : 0.9).opacity(isOpen || isCalm ? 1 : 0)
            GardenGuests(turn: title.count, frame: frame, tall: footerRoom > 0 ? 72 : 82, isHigh: footerRoom > 0)
            if footerRoom > 0 { footer(frame, frame.menuTop - footerRoom * frame.unit / 2 - 2) }
            SpriteView(scene: stage, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(saving), options: [.allowsTransparency, .ignoresSiblingOrder])
                .frame(width: frame.size.width, height: frame.size.height)
                .allowsHitTesting(false).accessibilityHidden(true)
            RealmCounts(onLives: { onGo(.lives) }, onShop: { onGo(.shop) }, onSettings: { onGo(.settings) })
                .frame(width: min(frame.size.width - 24, 536)).position(x: frame.middle, y: frame.top + 22)
            RealmMenu(prefix: "menu", chosen: chosen, questsReady: game.questsReady, onGo: onGo)
                .frame(width: frame.menuWidth).position(x: frame.middle, y: frame.menu)
        }
        .onAppear { fit(frame, grid) }
        .onChange(of: frame.size) { _, _ in fit(frame, grid) }
    }

    private func panel(_ grid: PanelGrid) -> some View {
        let unit = grid.unit, touch: CGFloat = max(44, 130 * unit), length: CGFloat = min(1, CGFloat(title.count) / 11), letters: CGFloat = skin.titleSize * (title.count > 11 ? 0.80 : 1) * unit, middle = grid.point(skin.size.width / 2, 0).x
        return ZStack(alignment: .topLeading) {
            StretchedPanel(grid: grid).shadow(color: .black.opacity(0.5), radius: 14, y: 8).position(x: middle, y: grid.origin.y + grid.size.height / 2)
            ArcLettering(text: title, size: letters, rise: skin.titleRise * length * length * unit, isShown: isOpen || isCalm, isCalm: isCalm, font: StoryFont.title(letters))
                .accessibilityLabel(title).accessibilityAddTraits([.isHeader, .isStaticText]).position(grid.point(skin.title.x, skin.title.y))
            content(grid)
            // The painted button is the button: only its touch area lies over it.
            Button { onGo(.home) } label: { Circle().fill(Color.white.opacity(0.001)).frame(width: touch, height: touch).contentShape(Circle()) }
                .buttonStyle(StoryPressStyle()).accessibilityLabel("Close").accessibilityIdentifier(closeIdentifier).position(grid.point(skin.close.x, skin.close.y))
        }
    }

    private func fit(_ frame: GardenFrame, _ grid: PanelGrid) {
        let unit = frame.unit
        func onStage(_ spot: CGPoint) -> CGPoint {
            let at = grid.point(spot.x, spot.y + (spot.y > skin.stretch.upperBound ? grid.extra : 0))
            return frame.stage(at.x, at.y)
        }
        stage.scaleMode = .resizeFill
        stage.isCalm = isCalm
        stage.bushes = skin.flowers.map { MoteField.Bed(middle: onStage($0.0), reach: $0.1 * grid.unit / unit) }
        stage.glints = skin.glints.map(onStage)
        stage.fit(frame.size, unit: unit, width: GardenFrame.width, height: (frame.size.height - frame.top) / unit, shelf: (frame.menuTop - frame.top) / unit, origin: CGPoint(x: frame.left, y: frame.top))
    }
}

extension PanelPage where Footer == EmptyView {
    init(skin: PanelSkin, title: String, chosen: RealmPlace? = nil, closeIdentifier: String, stage: PageStageScene, onGo: @escaping (RealmPlace) -> Void, @ViewBuilder content: @escaping (PanelGrid) -> Content) {
        self.init(skin: skin, title: title, chosen: chosen, footerRoom: 0, closeIdentifier: closeIdentifier, stage: stage, onGo: onGo, content: content) { _, _ in EmptyView() }
    }
}

/// The picture of a panel in three parts, so that only its straight rails grow.
private struct StretchedPanel: View {
    let grid: PanelGrid
    var body: some View {
        let skin = grid.skin, from = skin.stretch.lowerBound, to = skin.stretch.upperBound
        VStack(spacing: 0) {
            part(from: 0, to: from, height: from)
            part(from: from, to: to, height: to - from + grid.extra)
            part(from: to, to: skin.size.height, height: skin.size.height - to)
        }
        .accessibilityHidden(true)
    }

    private func part(from top: CGFloat, to bottom: CGFloat, height: CGFloat) -> some View {
        let unit = grid.unit, width: CGFloat = grid.size.width, scale: CGFloat = height / (bottom - top)
        let tall: CGFloat = grid.skin.size.height * scale * unit, shift: CGFloat = -top * scale * unit
        return Color.clear.frame(width: width, height: height * unit)
            .overlay(alignment: .topLeading) { Image(grid.skin.art).resizable().frame(width: width, height: tall).offset(y: shift) }
            .clipped()
    }
}

/// The blossoming branches in both upper corners.
struct GardenBlossoms: View {
    let frame: GardenFrame
    let sways: Bool
    var body: some View {
        let unit = frame.unit, width: CGFloat = 110 * unit, height: CGFloat = width * 1_440 / 440
        let y: CGFloat = frame.top * 0.62 + 128 * unit, turn: Double = sways ? 0.9 : -0.9
        ZStack(alignment: .topLeading) {
            Image("GardenLeft").resizable().frame(width: width, height: height).rotationEffect(.degrees(turn), anchor: .leading).position(x: width / 2 - 1, y: y)
            Image("GardenRight").resizable().frame(width: width, height: height).rotationEffect(.degrees(-turn), anchor: .trailing).position(x: frame.size.width - width / 2 + 1, y: y)
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// Glowing crystals in both lower corners. `foot` is the line they stand on.
struct GardenCrystals: View {
    let frame: GardenFrame
    let foot: CGFloat
    let sways: Bool
    var left = "GardenCrystalsLeft"
    var body: some View {
        let unit = frame.unit, petals = left == "GardenPetalsLeft"
        let width: CGFloat = 83 * unit, height: CGFloat = width * (petals ? 720.0 / 316 : 472.0 / 332)
        let other: CGFloat = 70 * unit, tall: CGFloat = other * 360 / 280
        let glow = Color(red: 0.86, green: 0.42, blue: 1).opacity(sways ? 0.85 : 0.35)
        ZStack(alignment: .topLeading) {
            Image(left).resizable().frame(width: width, height: height).shadow(color: glow, radius: 9).position(x: width / 2, y: foot - height / 2 + (petals ? 44 * unit : 0))
            Image("GardenCrystalsRight").resizable().frame(width: other, height: tall).shadow(color: glow, radius: 9).position(x: frame.size.width - other / 2, y: foot - tall / 2)
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// Lives with the time to the next one, coins, diamonds and settings, in the counters of the shop.
struct RealmCounts: View {
    @EnvironmentObject private var game: GameSession
    /// Only Home names its counters for tests; the other pages repeat them.
    var isHome = false
    let onLives: () -> Void
    let onShop: () -> Void
    let onSettings: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row(roomy: true)
            row(roomy: false)
        }
    }

    private func row(roomy: Bool) -> some View {
        HStack(spacing: 3) {
            // The clock ticks inside the button, so that only the counter itself takes touches.
            Button(action: onLives) { TimelineView(.periodic(from: .now, by: 1)) { _ in lives(showsPlus: roomy) }.fixedSize().contentShape(Rectangle()) }
                .buttonStyle(StoryPressStyle())
                .accessibilityLabel(game.hasEndlessLives ? "Endless lives for \((game.endlessSeconds + 59) / 60) minutes" : game.lives >= game.maxLives ? "\(game.lives) lives, full" : "\(game.lives) lives, next in \((game.nextLifeSeconds + 59) / 60) minutes")
                .accessibilityIdentifier(isHome ? "home.lives" : "garden.lives")
            Spacer(minLength: 0)
            Button(action: onShop) { RealmCounter(art: "CurrencyCoin", count: game.coins, showsPlus: true) }
                .buttonStyle(StoryPressStyle())
                .accessibilityLabel("Coins, \(game.coins)")
                .accessibilityIdentifier(isHome ? "currency.coins" : "garden.coins")
            Spacer(minLength: 0)
            Button(action: onShop) { RealmCounter(art: "CurrencyDiamond", count: game.diamonds, showsPlus: roomy) }
                .buttonStyle(StoryPressStyle())
                .accessibilityLabel("Diamonds, \(game.diamonds)")
                .accessibilityIdentifier(isHome ? "currency.diamonds" : "garden.diamonds")
            Button(action: onSettings) { Image("ButtonGear").resizable().scaledToFit().frame(width: 42, height: 42).frame(width: 44, height: 44).contentShape(Rectangle()) }
                .buttonStyle(StoryPressStyle())
                .accessibilityLabel("Settings")
                .accessibilityIdentifier(isHome ? "home.settings" : "garden.settings")
        }
    }

    private func lives(showsPlus: Bool) -> some View {
        let endless = game.hasEndlessLives, full = game.lives >= game.maxLives
        return RealmCounter(art: endless ? "ShopEndlessHeart" : "CurrencyHeart", count: game.lives, note: endless ? game.endlessSeconds.countdown : full ? "Full" : clock(game.nextLifeSeconds), showsPlus: showsPlus, showsCount: !endless, isInside: true)
    }

    private func clock(_ seconds: Int) -> String { "\(seconds / 60):" + (seconds % 60 < 10 ? "0" : "") + "\(seconds % 60)" }
}

/// A number on a red stone with a gold rim.
struct CountBadge: View {
    let text: String
    let width: CGFloat
    var body: some View {
        let height: CGFloat = width * 0.603
        return StallWords(text: text, points: width * 0.345, rim: Color(red: 0.29, green: 0, blue: 0.03))
            .frame(width: width * 0.76, height: height)
            .offset(y: -height * 0.03)
            .background { Image("GardenCountBadge").resizable().frame(width: width, height: height) }
            .frame(width: width, height: height)
    }
}

/// The great green button in its gold frame, for the one thing a page is for.
struct RealmButton: View {
    let title: String
    var subtitle: String?
    /// A picture or a white sign before the title: a price's coin, or the arrows of Retry.
    var art: String?
    var symbol: String?
    let width: CGFloat
    let identifier: String
    var label: String?
    let action: () -> Void

    var body: some View {
        let height: CGFloat = width * 443 / 1_481, rim = Color(red: 0.05, green: 0.28, blue: 0.04)
        Button(action: action) {
            VStack(spacing: -height * 0.03) {
                ButtonWords(title: title, points: height * (subtitle == nil ? 0.38 : 0.275), symbol: symbol, art: art)
                if let subtitle { StallWords(text: subtitle, points: height * 0.165, rim: rim) }
            }
            .frame(width: width * 0.70, height: height * 0.62)
            // The green face lies a little under the middle of the picture, because of the jewel on its rim.
            .offset(y: height * 0.076)
            .frame(width: width, height: height)
            .background { Image("PanelButton").resizable().accessibilityHidden(true) }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .shadow(color: .black.opacity(0.4), radius: 5, y: 4)
        .accessibilityLabel(label ?? title)
        .accessibilityIdentifier(identifier)
    }
}

/// White words for a green button, with a coin or a sign before them. Letters sit lower in a line than its middle, so
/// they are lifted by exactly that much: capitals end up as far from the upper edge as from the lower one.
struct ButtonWords: View {
    let title: String
    let points: CGFloat
    var symbol: String?
    var art: String?

    /// How far the middle of Bree Serif's capitals lies under the middle of its line, as a share of the size.
    static let drop: CGFloat = (1.077 - 0.281) / 2 - 0.665 / 2

    var body: some View {
        let rim = Color(red: 0.05, green: 0.28, blue: 0.04)
        HStack(spacing: points * 0.24) {
            if let art { Image(art).resizable().scaledToFit().frame(width: points * 1.16, height: points * 1.16).shadow(color: .black.opacity(0.35), radius: 2, y: 2) }
            if let symbol { Image(systemName: symbol).font(.system(size: points * 0.71, weight: .black)).foregroundStyle(.white).shadow(color: rim, radius: 1, y: 2) }
            Text(title).pageTitle(points, rim: rim).lineLimit(1).minimumScaleFactor(0.5).offset(y: -points * Self.drop)
        }
    }
}

/// A tab with a picture, lit in violet and gold when it is chosen.
struct PanelTab: View {
    let title: String
    let art: String
    let isOn: Bool
    let width: CGFloat
    let unit: CGFloat
    let identifier: String
    let action: () -> Void

    var body: some View {
        let height: CGFloat = 33 * unit, shape = RoundedRectangle(cornerRadius: 14 * unit, style: .continuous)
        let on = LinearGradient(colors: [Color(red: 0.54, green: 0.21, blue: 0.85), Color(red: 0.35, green: 0.07, blue: 0.66)], startPoint: .top, endPoint: .bottom)
        let off = LinearGradient(colors: [Color(red: 0.36, green: 0.26, blue: 0.56), Color(red: 0.23, green: 0.15, blue: 0.41)], startPoint: .top, endPoint: .bottom)
        let rim = isOn ? Color(red: 1, green: 0.78, blue: 0.38) : Color(red: 0.56, green: 0.47, blue: 0.77)
        Button { GameHaptics.impact(.light); action() } label: {
            HStack(spacing: 3 * unit) {
                Image(art).resizable().scaledToFit().frame(width: 26 * unit, height: 26 * unit).shadow(color: .black.opacity(0.4), radius: 1, y: 1).scaleEffect(isOn ? 1.1 : 0.95)
                StallWords(text: title, points: 14.5 * unit)
            }
            .padding(.horizontal, 5 * unit)
            .frame(width: width, height: height)
            .background {
                shape.fill(isOn ? on : off)
                    .overlay(alignment: .top) { Capsule().fill(Color.white.opacity(0.20)).frame(height: 5 * unit).padding(.horizontal, 10 * unit).padding(.top, 3 * unit) }
                    .overlay(shape.strokeBorder(rim, lineWidth: 2 * unit))
                    .shadow(color: isOn ? Color(red: 1, green: 0.72, blue: 0.30).opacity(0.7) : .black.opacity(0.35), radius: isOn ? 6 : 2, y: isOn ? 0 : 2)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }
}

struct PanelDots: View {
    let count: Int
    let current: Int
    let unit: CGFloat
    var body: some View {
        HStack(spacing: 8 * unit) {
            ForEach(0..<count, id: \.self) { index in
                Circle().fill(index == current ? Color(red: 1, green: 0.80, blue: 0.18) : Color(red: 0.32, green: 0.20, blue: 0.42))
                    .overlay(Circle().strokeBorder(index == current ? Color(red: 1, green: 0.95, blue: 0.70) : Color(red: 0.72, green: 0.60, blue: 0.86), lineWidth: 1.6 * unit))
                    .frame(width: 12 * unit, height: 12 * unit).scaleEffect(index == current ? 1.15 : 1)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: current)
        .accessibilityHidden(true)
    }
}

/// Six to a page, turned with a swipe or with the gold arrows. `place` gives the middle of each cell inside a page.
struct PanelShelf<Item: Identifiable, Cell: View>: View {
    let items: [Item]
    let size: CGSize
    let place: (Int) -> CGPoint
    @Binding var page: Int?
    @ViewBuilder let cell: (Item, Int) -> Cell

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 0) {
                ForEach(0..<Paging.pages(items.count), id: \.self) { number in sheet(number).frame(width: size.width, height: size.height) }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $page)
        .scrollIndicators(.hidden)
        .frame(width: size.width, height: size.height)
    }

    private func sheet(_ number: Int) -> some View {
        let first = number * Paging.perPage, last = min(items.count, first + Paging.perPage)
        return ZStack {
            ForEach(Array(items[first..<last].enumerated()), id: \.element.id) { index, item in
                cell(item, index).modifier(DealtIn(order: index)).position(spot(index, of: last - first))
            }
        }
    }

    /// A short last row stands in the middle of its panel.
    private func spot(_ index: Int, of count: Int) -> CGPoint {
        let point = place(index)
        return CGPoint(x: point.x + Paging.indent(index, of: count) * (place(1).x - place(0).x), y: point.y)
    }
}

enum Paging {
    static let perPage = 6
    static let across = 3
    static func pages(_ count: Int) -> Int { max(1, (count + perPage - 1) / perPage) }
    /// How many cards' width a card moves to the right so that a row of one or two is centred.
    static func indent(_ index: Int, of count: Int) -> CGFloat { CGFloat(across - min(across, count - index / across * across)) / 2 }
}

struct PanelArrow: View {
    let isForward: Bool
    let unit: CGFloat
    let action: () -> Void
    var body: some View {
        Button { GameHaptics.impact(.light); action() } label: {
            Image("GardenPageArrow").resizable().frame(width: 25 * unit, height: 44 * unit).scaleEffect(x: isForward ? 1 : -1).shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                .frame(width: 44, height: max(44, 60 * unit)).contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(isForward ? "Next page" : "Previous page")
    }
}

/// The cream card of the Collections panel: a picture, a name and a green pill. Families, pieces and badges use it.
struct PanelCard: View {
    let art: String
    let title: String
    let pill: String
    var isDone = false
    var isKnown = true
    var isScene = false
    /// Several pieces in one picture: the last stands in front.
    var cover: [String] = []
    var isFloating = false
    /// One unit of the panel's picture.
    let unit: CGFloat

    static let size = CGSize(width: 292, height: 420)

    var body: some View {
        ZStack {
            Image("PanelCard").resizable().shadow(color: Color(red: 0.42, green: 0.18, blue: 0.10).opacity(0.45), radius: 5 * unit, y: 5 * unit)
            picture.offset(y: -72 * unit)
            Text(title).font(StoryFont.price(45 * unit)).foregroundStyle(Color(red: 0.36, green: 0.05, blue: 0.27)).lineLimit(1).minimumScaleFactor(0.55).frame(width: 250 * unit).offset(y: 84 * unit)
            HStack(spacing: 8 * unit) {
                if isKnown {
                    if !pill.isEmpty { StallWords(text: pill, points: 41 * unit, rim: Color(red: 0.05, green: 0.27, blue: 0.03)).fixedSize() }
                    if isDone { Image(systemName: "checkmark").font(.system(size: 29 * unit, weight: .black)).foregroundStyle(Color.white).shadow(color: Color(red: 0.05, green: 0.27, blue: 0.03), radius: 1, y: 1) }
                } else {
                    Image("NodeLock").resizable().scaledToFit().frame(width: 46 * unit, height: 50 * unit)
                }
            }
            .frame(width: 222 * unit, height: 66 * unit)
            .background { Image("PanelPill").resizable().saturation(isKnown ? 1 : 0).brightness(isKnown ? 0 : 0.10) }
            .offset(y: 154 * unit)
        }
        .frame(width: Self.size.width * unit, height: Self.size.height * unit)
        .contentShape(Rectangle())
    }

    @ViewBuilder private var picture: some View {
        let box = CGSize(width: 236 * unit, height: 224 * unit), corner = RoundedRectangle(cornerRadius: 26 * unit, style: .continuous)
        if isScene {
            Image(art).resizable().scaledToFill().frame(width: box.width, height: box.height).saturation(isKnown ? 1 : 0).brightness(isKnown ? 0 : -0.25).clipShape(corner)
                .overlay(corner.strokeBorder(Color(red: 0.90, green: 0.64, blue: 0.22), lineWidth: 6 * unit)).shadow(color: .black.opacity(0.3), radius: 4 * unit, y: 4 * unit)
        } else if cover.count == 3 {
            ZStack {
                ForEach(0..<3, id: \.self) { index in
                    Image(cover[index]).resizable().scaledToFit().frame(width: (index == 2 ? 158 : 124) * unit, height: (index == 2 ? 158 : 124) * unit)
                        .offset(x: CGFloat([-58, 58, 0][index]) * unit, y: CGFloat([-46, -46, 32][index] + (isFloating == (index == 2) ? -5 : 4)) * unit)
                }
            }
            .frame(width: box.width, height: box.height)
            .shadow(color: Color(red: 0.45, green: 0.18, blue: 0.20).opacity(0.5), radius: 7 * unit, y: 9 * unit)
        } else if isKnown {
            Image(art).resizable().scaledToFit().frame(width: box.width, height: box.height)
                .shadow(color: Color(red: 0.45, green: 0.18, blue: 0.20).opacity(0.5), radius: 7 * unit, y: 9 * unit).offset(y: (isFloating ? -5 : 4) * unit)
        } else {
            Image(art).renderingMode(.template).resizable().scaledToFit().frame(width: box.width, height: box.height).foregroundStyle(Color(red: 0.45, green: 0.24, blue: 0.14).opacity(0.34))
        }
    }
}

/// One piece brought close: large, with a picture of what it does or one line on where it comes from.
struct PanelSpotlight<Foot: View>: View {
    let art: String
    let title: String
    let detail: String
    var rule: String?
    var isKnown = true
    var isScene = false
    let unit: CGFloat
    let onClose: () -> Void
    @ViewBuilder let foot: () -> Foot
    @State private var turning = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 28 * unit, style: .continuous)
        let paper = LinearGradient(colors: [Color(red: 1, green: 0.95, blue: 0.84), Color(red: 0.98, green: 0.85, blue: 0.70), Color(red: 0.95, green: 0.74, blue: 0.58)], startPoint: .top, endPoint: .bottom)
        let gold = LinearGradient(colors: [Color(red: 1, green: 0.90, blue: 0.56), Color(red: 0.93, green: 0.62, blue: 0.18), Color(red: 0.70, green: 0.38, blue: 0.08)], startPoint: .top, endPoint: .bottom)
        VStack(spacing: 7 * unit) {
            Button(action: onClose) {
                VStack(spacing: 6 * unit) {
                    picture.frame(width: 190 * unit, height: (rule == nil ? 168 : 124) * unit)
                    Text(title).cardLabel(29 * unit).frame(width: 290 * unit)
                    if let rule { RulePicture(name: rule, width: 250 * unit) } else { words }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(StoryPressStyle())
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel("\(title). \(detail)")
            .accessibilityHint("Closes this card.")
            .accessibilityIdentifier("gallery.spotlight")
            foot()
        }
        .padding(.vertical, 16 * unit)
        .frame(width: 344 * unit)
        .background {
            shape.fill(paper).overlay(shape.inset(by: 6 * unit).strokeBorder(Color.white.opacity(0.6), lineWidth: 1.6 * unit)).overlay(shape.strokeBorder(gold, lineWidth: 6 * unit))
                .shadow(color: .black.opacity(0.55), radius: 16, y: 10)
        }
        .transition(.scale(scale: 0.6).combined(with: .opacity))
        .onAppear { withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { turning = true } }
    }

    private var words: some View {
        Text(detail).font(StoryFont.price(19 * unit)).foregroundStyle(Color(red: 0.42, green: 0.18, blue: 0.20)).multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.7).frame(width: 286 * unit)
    }

    @ViewBuilder private var picture: some View {
        if isScene {
            Image(art).resizable().scaledToFill().frame(width: 176 * unit, height: 160 * unit).clipShape(RoundedRectangle(cornerRadius: 24 * unit, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 24 * unit, style: .continuous).strokeBorder(Color(red: 0.93, green: 0.62, blue: 0.18), lineWidth: 4 * unit))
                .saturation(isKnown ? 1 : 0).brightness(isKnown ? 0 : -0.35)
                .overlay { if !isKnown { Image("NodeLock").resizable().scaledToFit().frame(width: 58 * unit) } }
        } else {
            ZStack {
                Image("FXRays").resizable().frame(width: 230 * unit, height: 230 * unit).blendMode(.plusLighter).opacity(0.8).rotationEffect(.degrees(turning ? 24 : -24))
                if isKnown, let member = CastMember.living(in: art) { CastView(member, tall: 0.98, arrives: true) } else if isKnown { Image(art).resizable().scaledToFit().shadow(color: Color(red: 0.36, green: 0.10, blue: 0.14).opacity(0.6), radius: 6, y: 7) } else {
                    Image(art).renderingMode(.template).resizable().scaledToFit().foregroundStyle(Color(red: 0.45, green: 0.24, blue: 0.14).opacity(0.42))
                }
            }
        }
    }
}
