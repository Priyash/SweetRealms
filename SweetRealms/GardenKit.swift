import SpriteKit
import SwiftUI

/// Where a garden page can send the player.
enum GardenPlace { case home, atlas, play, events, collection, shop, lives, settings }

/// Measures of a garden page. The owner's painting is 407 units wide. Things at the top hang from the safe area,
/// things at the bottom stand on the menu, and what lies between shares the room that is left.
struct GardenFrame {
    let size: CGSize
    let top: CGFloat
    let bottom: CGFloat
    static let width: CGFloat = 407

    var unit: CGFloat { min(size.width, 560) / Self.width }
    var left: CGFloat { (size.width - Self.width * unit) / 2 }
    var middle: CGFloat { size.width / 2 }
    /// The middle of the menu.
    var menu: CGFloat { size.height - max(bottom * 0.45, 6) - 40 * unit }
    func down(_ y: CGFloat) -> CGFloat { top + y * unit }
    /// The same place for the stage, which counts from the safe area.
    func stage(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: (x - left) / unit, y: (y - top) / unit) }
}

/// Night garden, blossoms and living light, with the counters above and the menu below. Collection,
/// Power Gems and Power-Ups share it. Every layer is a picture of its own, and all words are set by the app.
struct GardenPage<Content: View>: View {
    enum Growth { case crystals, vines }
    let growth: Growth
    var chosen: GardenPlace?
    let closeIdentifier: String
    let stage: PageStageScene
    let onGo: (GardenPlace) -> Void
    @ViewBuilder let content: (GardenFrame) -> Content

    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(PowerSaving.key) private var saving = false
    @State private var sways = false

    private var isCalm: Bool { CalmPreference.isCalm(reduceMotion: reduceMotion, saving: saving) }

    var body: some View {
        GeometryReader { geometry in
            let safe = geometry.safeAreaInsets
            let whole = CGSize(width: geometry.size.width + safe.leading + safe.trailing, height: geometry.size.height + safe.top + safe.bottom)
            // The clear sheet covers the whole screen; the page lies on it, so both share one origin.
            Color.clear
                .overlay { layers(GardenFrame(size: whole, top: safe.top, bottom: safe.bottom)).frame(width: whole.width, height: whole.height) }
                .ignoresSafeArea()
        }
        .background(Color(red: 0.12, green: 0.15, blue: 0.36).ignoresSafeArea())
        .preferredColorScheme(.dark)
        .onAppear {
            guard !isCalm else { return }
            withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true)) { sways = true }
        }
    }

    private func layers(_ frame: GardenFrame) -> some View {
        ZStack(alignment: .topLeading) {
            Image("GardenSky").resizable().scaledToFill().frame(width: frame.size.width, height: frame.size.height).clipped().accessibilityHidden(true)
            GardenBlossoms(frame: frame, sways: sways)
            if growth == .crystals { GardenCrystals(frame: frame, foot: frame.menu + 4 * frame.unit, sways: sways) }
            content(frame)
            if growth == .vines { vines(frame) }
            SpriteView(scene: stage, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(saving), options: [.allowsTransparency, .ignoresSiblingOrder])
                .frame(width: frame.size.width, height: frame.size.height)
                .allowsHitTesting(false).accessibilityHidden(true)
            RealmCounts(onLives: { onGo(.lives) }, onShop: { onGo(.shop) }, onSettings: { onGo(.settings) })
                .frame(width: min(frame.size.width - 24, 536)).position(x: frame.middle, y: frame.down(0) + 22)
            GardenMenu(unit: frame.unit, chosen: chosen, homeIdentifier: closeIdentifier, eventsReady: game.claimableEventCount, onGo: onGo)
                .position(x: frame.middle, y: frame.menu)
        }
        .onAppear { fit(frame) }
        .onChange(of: frame.size) { _, _ in fit(frame) }
    }

    private func vines(_ frame: GardenFrame) -> some View {
        let unit = frame.unit, width: CGFloat = 71 * unit, height: CGFloat = width * 592 / 284, y: CGFloat = frame.menu - 64 * unit
        let turn: Double = sways ? 1.2 : -1.2
        return ZStack(alignment: .topLeading) {
            Image("GardenVineLeft").resizable().frame(width: width, height: height).rotationEffect(.degrees(turn), anchor: .bottomLeading).position(x: 34 * unit, y: y)
            Image("GardenVineLeft").resizable().frame(width: width, height: height).rotationEffect(.degrees(turn), anchor: .bottomLeading).scaleEffect(x: -1).position(x: frame.size.width - 34 * unit, y: y)
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }

    private func fit(_ frame: GardenFrame) {
        let unit = frame.unit, wide = frame.size.width
        stage.scaleMode = .resizeFill
        stage.isCalm = isCalm
        let foot: CGFloat = growth == .crystals ? 46 : 74
        let beds: [(CGFloat, CGFloat, CGFloat)] = [
            (44 * unit, frame.down(28), 34), (40 * unit, frame.down(96), 34), (26 * unit, frame.down(196), 26),
            (wide - 44 * unit, frame.down(30), 34), (wide - 40 * unit, frame.down(104), 34), (wide - 26 * unit, frame.down(200), 26),
            (42 * unit, frame.menu - foot * unit, 38), (wide - 38 * unit, frame.menu - foot * unit, 38)
        ]
        stage.bushes = beds.map { MoteField.Bed(middle: frame.stage($0.0, $0.1), reach: $0.2) }
        stage.glints = [CGPoint(x: 203, y: 62), CGPoint(x: 203, y: 140), CGPoint(x: 96, y: 120), CGPoint(x: 310, y: 120)]
        stage.fit(frame.size, unit: unit, width: GardenFrame.width, height: (frame.size.height - frame.top) / unit, shelf: (frame.menu - frame.top) / unit - 30, origin: CGPoint(x: frame.left, y: frame.top))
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
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                Button(action: onLives) { lives }
                    .buttonStyle(StoryPressStyle())
                    .accessibilityLabel(game.hasEndlessLives ? "Endless lives for \((game.endlessSeconds + 59) / 60) minutes" : game.lives >= game.maxLives ? "\(game.lives) lives, full" : "\(game.lives) lives, next in \((game.nextLifeSeconds + 59) / 60) minutes")
                    .accessibilityIdentifier(isHome ? "home.lives" : "garden.lives")
            }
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

    private var lives: some View {
        let endless = game.hasEndlessLives, full = game.lives >= game.maxLives
        return RealmCounter(art: endless ? "ShopEndlessHeart" : "CurrencyHeart", count: game.lives, note: endless ? game.endlessSeconds.countdown : full ? "Full" : clock(game.nextLifeSeconds), showsCount: !endless)
    }

    private func clock(_ seconds: Int) -> String { "\(seconds / 60):" + (seconds % 60 < 10 ? "0" : "") + "\(seconds % 60)" }
}

/// The menu of the garden pages: five linked stones, Play in the middle, the open page lit.
struct GardenMenu: View {
    let unit: CGFloat
    var chosen: GardenPlace?
    let homeIdentifier: String
    let eventsReady: Int
    let onGo: (GardenPlace) -> Void

    var body: some View {
        let width: CGFloat = 397 * unit, height: CGFloat = width * 0.184
        ZStack(alignment: .topLeading) {
            Image("GardenDock").resizable().frame(width: width, height: height).shadow(color: .black.opacity(0.35), radius: 6, y: 3).accessibilityHidden(true)
            stone("Home", art: "GardenIconHome", at: 0.098, place: .home, id: homeIdentifier)
            stone("Atlas", art: "GardenIconAtlas", at: 0.293, place: .atlas, id: "garden.atlas")
            stone("Play", art: "GardenIconPlay", at: 0.492, place: .play, id: "garden.play")
            stone("Events", art: "GardenIconEvents", at: 0.691, place: .events, id: "garden.events")
            stone("Collection", art: "GardenIconCollection", at: 0.890, place: .collection, id: "garden.collection")
        }
        .frame(width: width, height: height)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("garden.menu")
    }

    private func stone(_ title: String, art: String, at share: CGFloat, place: GardenPlace, id: String) -> some View {
        let isOn = chosen == place, isPlay = place == .play, tall: CGFloat = 397 * unit * 0.184
        let letters: CGFloat = (isPlay ? 16 : 13.2) * unit
        return Button { GameHaptics.impact(.light); onGo(place) } label: {
            ZStack {
                if isOn { Image("GardenDockLit").resizable().frame(width: 77 * unit, height: 75 * unit) }
                Image(isOn && place == .collection ? "GardenChest" : art).resizable().scaledToFit().frame(width: 40 * unit, height: 33 * unit)
                    .shadow(color: .black.opacity(0.4), radius: 2, y: 2).offset(y: -10.5 * unit)
                    .overlay(alignment: .topTrailing) {
                        if place == .events && eventsReady > 0 { CountBadge(text: "\(eventsReady)", width: 24 * unit).offset(x: 6 * unit, y: -14 * unit) }
                    }
                word(title, isOn: isOn, size: letters).frame(width: 64 * unit).offset(y: (isPlay ? 22 : 19) * unit)
            }
            .frame(width: 72 * unit, height: tall)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(id)
        .position(x: 397 * unit * share, y: tall / 2)
    }

    @ViewBuilder private func word(_ title: String, isOn: Bool, size: CGFloat) -> some View {
        if isOn { Text(title).font(StoryFont.price(size)).foregroundStyle(Color(red: 0.35, green: 0.07, blue: 0.19)).lineLimit(1).minimumScaleFactor(0.7) } else { StallWords(text: title, points: size, rim: Color(red: 0.14, green: 0.06, blue: 0.25)) }
    }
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

/// The great green button in its gold frame.
struct GardenButton: View {
    let title: String
    var subtitle: String?
    let width: CGFloat
    let identifier: String
    var label: String?
    let action: () -> Void

    var body: some View {
        let height: CGFloat = width * 276 / 1_073, rim = Color(red: 0.05, green: 0.28, blue: 0.04)
        Button(action: action) {
            VStack(spacing: -height * 0.05) {
                Text(title).pageTitle(height * (subtitle == nil ? 0.44 : 0.36), rim: rim).lineLimit(1).minimumScaleFactor(0.55)
                if let subtitle { StallWords(text: subtitle, points: height * 0.195, rim: rim) }
            }
            .frame(width: width * 0.68, height: height * 0.7)
            .frame(width: width, height: height)
            .background { Image("GardenButtonPlay").resizable().accessibilityHidden(true) }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .shadow(color: .black.opacity(0.4), radius: 5, y: 4)
        .accessibilityLabel(label ?? title)
        .accessibilityIdentifier(identifier)
    }
}

/// A tab with a picture, lit in violet and gold when it is chosen.
struct GardenTab: View {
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

/// One line of welcome under the title.
struct GardenBanner: View {
    let text: String
    let unit: CGFloat
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 13 * unit, style: .continuous)
        let fill = LinearGradient(colors: [Color(red: 0.35, green: 0.14, blue: 0.56), Color(red: 0.24, green: 0.07, blue: 0.44), Color(red: 0.29, green: 0.10, blue: 0.50)], startPoint: .top, endPoint: .bottom)
        StallWords(text: text, points: 17.5 * unit, rim: Color(red: 0.16, green: 0.04, blue: 0.29))
            .padding(.horizontal, 12 * unit)
            .frame(width: 296 * unit, height: 35 * unit)
            .background {
                shape.fill(fill)
                    .overlay(shape.inset(by: 2.4 * unit).strokeBorder(Color(red: 1, green: 0.91, blue: 0.72).opacity(0.35), lineWidth: unit))
                    .overlay(shape.strokeBorder(Color(red: 0.94, green: 0.72, blue: 0.42), lineWidth: 2.4 * unit))
                    .shadow(color: .black.opacity(0.4), radius: 4, y: 3)
            }
    }
}

/// The painted title plate with live lettering.
struct GardenTitle: View {
    let text: String
    let plate: String
    /// Width in page units, and the picture's height for its width.
    let width: CGFloat
    let ratio: CGFloat
    let drop: CGFloat
    let unit: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDown = false

    var body: some View {
        let still = reduceMotion || ProcessInfo.processInfo.arguments.contains("--uitesting") || isDown
        Image(plate).resizable().frame(width: width * unit, height: width * ratio * unit).accessibilityHidden(true)
            .overlay {
                Text(text).pageTitle(35 * unit, rim: Color(red: 0.29, green: 0.02, blue: 0.38)).lineLimit(1).minimumScaleFactor(0.6).frame(width: width * 0.68 * unit).offset(y: drop * unit)
                    .accessibilityAddTraits([.isHeader, .isStaticText])
            }
            .shadow(color: .black.opacity(0.42), radius: 6, y: 5)
            .scaleEffect(still ? 1 : 0.6).offset(y: still ? 0 : -60 * unit).opacity(still ? 1 : 0)
            .onAppear { withAnimation(.spring(response: 0.55, dampingFraction: 0.58)) { isDown = true } }
    }
}

/// A gold bar that fills with green, and says how far it is.
struct GardenProgress: View {
    let value: Int
    let total: Int
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let share: CGFloat = total == 0 ? 0 : min(1, CGFloat(value) / CGFloat(total)), rim: CGFloat = height * 0.085, inside: CGFloat = width - rim * 3
        let shape = RoundedRectangle(cornerRadius: height * 0.42, style: .continuous)
        let green = LinearGradient(colors: [Color(red: 0.50, green: 0.90, blue: 0.32), Color(red: 0.14, green: 0.64, blue: 0.10), Color(red: 0.06, green: 0.46, blue: 0.06)], startPoint: .top, endPoint: .bottom)
        ZStack(alignment: .leading) {
            shape.fill(LinearGradient(colors: [Color(red: 0.13, green: 0.09, blue: 0.24), Color(red: 0.24, green: 0.17, blue: 0.36)], startPoint: .top, endPoint: .bottom))
            RoundedRectangle(cornerRadius: height * 0.32, style: .continuous).fill(green)
                .overlay(alignment: .top) { Capsule().fill(Color.white.opacity(0.38)).frame(height: height * 0.14).padding(.horizontal, height * 0.2).padding(.top, height * 0.08) }
                .frame(width: max(share > 0 ? height * 0.7 : 0, inside * share), height: height - rim * 3).offset(x: rim * 1.5)
                .clipShape(shape)
            shape.strokeBorder(Color(red: 0.89, green: 0.65, blue: 0.29), lineWidth: rim)
            StallWords(text: "\(value) / \(total)", points: height * 0.60, rim: Color(red: 0.08, green: 0.22, blue: 0.06)).frame(width: width)
        }
        .frame(width: width, height: height)
        .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
    }
}

struct GardenDots: View {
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

/// Six to a page, turned with a swipe or with the gold arrows.
struct GardenShelf<Item: Identifiable, Cell: View>: View {
    let items: [Item]
    let width: CGFloat
    /// From one row to the next.
    let pitch: CGFloat
    let column: CGFloat
    @Binding var page: Int?
    @ViewBuilder let cell: (Item, Int) -> Cell

    static func pages(_ count: Int) -> Int { max(1, (count + 5) / 6) }

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 0) {
                ForEach(0..<Self.pages(items.count), id: \.self) { number in sheet(number).frame(width: width, height: pitch * 2) }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $page)
        .scrollIndicators(.hidden)
        .frame(width: width, height: pitch * 2)
    }

    private func sheet(_ number: Int) -> some View {
        let first = number * 6, last = min(items.count, first + 6)
        return ZStack {
            ForEach(Array(items[first..<last].enumerated()), id: \.element.id) { index, item in
                cell(item, index).modifier(DealtIn(order: index))
                    .position(x: width / 2 + (CGFloat(index % 3) - 1) * column, y: last - first <= 3 ? pitch : pitch * (CGFloat(index / 3) + 0.5))
            }
        }
    }
}

struct GardenArrow: View {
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

/// One piece brought close: large, with a picture of what it does or one line on where it comes from.
struct GardenSpotlight<Foot: View>: View {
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
                if isKnown { Image(art).resizable().scaledToFit().shadow(color: Color(red: 0.36, green: 0.10, blue: 0.14).opacity(0.6), radius: 6, y: 7) } else {
                    Image(art).renderingMode(.template).resizable().scaledToFit().foregroundStyle(Color(red: 0.45, green: 0.24, blue: 0.14).opacity(0.42))
                }
            }
        }
    }
}
