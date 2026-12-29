import SpriteKit
import StoreKit
import SwiftUI

/// The owner's shop painting with live words, prices and buttons on it. Every card is a real App
/// Store product or a real trade inside the game; money prices always come from StoreKit.
/// Positions are the painting's own, 1848 x 3112. See Tools/Assets/shop_picture.
struct ShopView: View {
    enum Tab: String, CaseIterable, Identifiable {
        case featured, lives, boosters, bundles
        var id: String { rawValue }
        var title: String { rawValue.capitalized }
        var art: String {
            switch self {
            case .featured: return "ShopTabStar"
            case .lives: return "ShopTabHeart"
            case .boosters: return "BoosterRockets"
            case .bundles: return "ShopTabGift"
            }
        }
        /// Middle and width of the tab in the painting.
        var place: (x: CGFloat, width: CGFloat) {
            switch self {
            case .featured: return (374, 397)
            case .lives: return (761, 347)
            case .boosters: return (1_138, 346)
            case .bundles: return (1_520, 348)
            }
        }
    }

    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var game: GameSession
    @EnvironmentObject private var consentManager: ConsentManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var rewardedAds = RewardedAdAdapter()
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 760))
    @State private var tab: Tab
    @State private var bagged: Booster?
    @State private var refusals = 0
    /// How far the boosters are pulled up, in points.
    @State private var scrolled: CGFloat = 0
    @State private var note: String?
    @State private var breathing = false
    /// The card a plus button points at.
    @State private var pointedAt: String?
    /// The one thing that fits this player now, with its reason. Decided when the shop opens and quiet once it was read.
    @State private var advice: ShopAdvice?
    @State private var known: (coins: Int, diamonds: Int)?

    static let art = CGSize(width: 1_848, height: 3_112)
    /// The painting goes on above and below the part that holds the shop.
    private static let above: CGFloat = 420, below: CGFloat = 780
    private var isCalm: Bool { CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) }

    init(opensAt tab: Tab = .featured) { _tab = State(initialValue: tab) }

    var body: some View {
        ZStack {
            Color(red: 0.19, green: 0.10, blue: 0.29).ignoresSafeArea()
            VStack(spacing: 0) {
                GeometryReader { geometry in stall(geometry.size) }
                    .zIndex(-1)
                    .overlay(alignment: .bottom) { if note == nil { if store.counter == .closed, tab != .boosters { closedStrip } else if let advice { hintStrip(advice) } } }
                    .overlay(alignment: .bottom) {
                        if let note {
                            Text(note).storyLettering(16, color: StoryPalette.gold).padding(.horizontal, 20).frame(height: 40)
                                .background { Image("DockPlate").resizable() }
                                .transition(AnyTransition.move(edge: .bottom).combined(with: .opacity))
                                .accessibilityIdentifier("shop.note")
                        }
                    }
                HStack(spacing: 22) {
                    Button("Restore purchases") { Task { await store.restore() } }.accessibilityIdentifier("shop.restore")
                    page("Terms", LegalLinks.terms)
                    page("Privacy", LegalLinks.privacy)
                }
                .font(StoryFont.label(16)).foregroundStyle(.white).shadow(color: .black.opacity(0.7), radius: 2, y: 1).frame(minHeight: 36)
                Text(tab == .bundles
                     ? "The Royal Pass is a subscription. It renews at the same price and length until you cancel, which you can do any time in your Apple Account up to 24 hours before it renews."
                     : "Purchases are processed securely by Apple. Prices and availability are supplied by the App Store.")
                    .font(.caption2).foregroundStyle(.white.opacity(0.9)).shadow(color: .black.opacity(0.7), radius: 2, y: 1).multilineTextAlignment(.center)
                    .padding(.horizontal, 24).padding(.bottom, 4)
            }
        }
        .task {
            await store.loadProducts()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { advice = game.shopAdvice(sellsPass: store.products.contains { $0.id.contains("premium") }, sellsElixir: product("lives.pack") != nil) }
        }
        .onChange(of: game.lives) { _, _ in withAnimation { advice = nil } }
        .onChange(of: store.isPremium) { _, _ in withAnimation { advice = nil } }
        .task(id: refusals) {
            guard refusals > 0 else { return }
            try? await Task.sleep(for: .seconds(2.2))
            withAnimation { note = nil }
        }
        .task { await sparkle() }
        .onChange(of: game.coins, initial: true) { _, _ in welcome() }
        .onChange(of: game.diamonds) { _, _ in welcome() }
        .onChange(of: consentManager.canRequestAds, initial: true) { _, canRequestAds in
            guard canRequestAds else { return }
            Task { await rewardedAds.startIfConsentAllowsAds() }
        }
        .alert("Shop", isPresented: Binding(get: { store.message != nil }, set: { if !$0 { store.message = nil } })) {
            Button("OK") { store.message = nil }
        } message: { Text(store.message ?? "") }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("shop.sheet")
        .preferredColorScheme(.dark)
        .onAppear {
            guard !isCalm else { return }
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { breathing = true }
        }
    }

    /// Treasure that arrives while the shop is open is poured in.
    private func welcome() {
        defer { known = (game.coins, game.diamonds) }
        guard let known, game.coins >= known.coins + 6_000 || game.diamonds >= known.diamonds + 100 else { return }
        stage.shower(width: Self.art.width, coins: 26)
        GameHaptics.impact(.heavy)
        GameAudioManager.shared.play(.reward)
    }

    /// A page that opens in the browser. Nothing is shown for one that has not been published.
    @ViewBuilder private func page(_ title: String, _ link: URL?) -> some View {
        if let link { Button(title) { openURL(link) }.accessibilityIdentifier("shop.page.\(title.lowercased())") }
    }

    /// The open chest breathes out a few gems now and then.
    private func sparkle() async {
        guard !isCalm else { return }
        try? await Task.sleep(for: .seconds(1.2))
        while !Task.isCancelled {
            if tab == .featured { stage.burst(x: 610, y: 1_290, gems: 5, coins: 0, scale: 44, power: 0.62, film: .amethyst) }
            try? await Task.sleep(for: .seconds(5.2))
        }
    }

    private func stall(_ size: CGSize) -> some View {
        let unit = min(size.width / Self.art.width, size.height / Self.art.height), width = Self.art.width * unit, height = Self.art.height * unit
        let origin = CGPoint(x: (size.width - width) / 2, y: max(0, (size.height - height) / 2))
        return ZStack(alignment: .topLeading) {
            if origin.x > 1 {   // a screen wider than the painting: its own colours, out of focus
                Image("ShopScene").resizable().frame(width: size.width * 1.2, height: (Self.art.height + Self.above + Self.below) * unit)
                    .blur(radius: 26).offset(x: -size.width * 0.1, y: origin.y - Self.above * unit).accessibilityHidden(true)
            }
            Image("ShopScene").resizable().frame(width: width, height: (Self.art.height + Self.above + Self.below) * unit)
                .offset(x: origin.x, y: origin.y - Self.above * unit).accessibilityHidden(true)
            shelves(PageGrid(unit: unit)).frame(width: width, height: height, alignment: .topLeading).offset(x: origin.x, y: origin.y)
            SpriteView(scene: stage, preferredFramesPerSecond: 60, options: [.allowsTransparency, .ignoresSiblingOrder]).allowsHitTesting(false).accessibilityHidden(true)
        }
        .onAppear { fit(size, unit: unit, origin: origin) }
        .onChange(of: size) { _, next in fit(next, unit: unit, origin: origin) }
    }

    private func fit(_ size: CGSize, unit: CGFloat, origin: CGPoint) {
        stage.scaleMode = .resizeFill
        stage.isCalm = isCalm
        stage.glints = [CGPoint(x: 428, y: 260), CGPoint(x: 520, y: 220), CGPoint(x: 640, y: 250), CGPoint(x: 1_330, y: 150), CGPoint(x: 470, y: 1_250), CGPoint(x: 620, y: 1_330), CGPoint(x: 230, y: 1_570), CGPoint(x: 350, y: 2_120), CGPoint(x: 935, y: 2_090), CGPoint(x: 1_500, y: 2_080)]
        stage.fit(size, unit: unit, width: Self.art.width, height: Self.art.height, shelf: 2_990, origin: origin)
    }

    @ViewBuilder private func shelves(_ grid: PageGrid) -> some View {
        let unit = grid.unit
        ZStack(alignment: .topLeading) {
            AssetCloseButton(label: "Done", identifier: "shop.done", action: { dismiss() }).position(grid.point(130, 150))
            counter(game.coins, art: "CurrencyCoin", from: 706, to: 1_261, jewel: 158, id: "shop.balance", name: "coins", unit: unit) { point(at: "coins.small") }.position(grid.point(983, 192))
            counter(game.diamonds, art: "CurrencyDiamond", from: 1_283, to: 1_818, jewel: 182, id: "shop.diamonds", name: "diamonds", unit: unit) { point(at: "diamonds.chest") }.position(grid.point(1_550, 192))
            headline("Shop", 176, rim: Color(red: 0.27, green: 0.04, blue: 0.32), unit: unit).rotationEffect(.degrees(1.5)).accessibilityAddTraits(.isHeader).position(grid.point(934, 460))
            ForEach(Tab.allCases) { item in tabButton(item, unit: unit).position(grid.point(item.place.x, 786)) }
            switch tab {
            case .featured: featured(grid)
            case .lives: lifeOffers(grid)
            case .boosters: boosters(grid)
            case .bundles: passes(grid)
            }
        }
    }

    /// A balance with a plus that leads to the pack which fills it.
    private func counter(_ amount: Int, art: String, from: CGFloat, to: CGFloat, jewel: CGFloat, id: String, name: String, unit: CGFloat, more: @escaping () -> Void) -> some View {
        let width: CGFloat = to - from, middle: CGFloat = 92 * unit
        let bar = CGSize(width: (width - jewel * 0.5) * unit, height: 144 * unit), barX: CGFloat = (width + jewel * 0.5) / 2 * unit
        let textWidth: CGFloat = (width - jewel - 160) * unit, textX: CGFloat = (jewel + (width - jewel - 150) / 2) * unit
        let jewelSide: CGFloat = jewel * unit, plusX: CGFloat = (width - 74) * unit
        return ZStack(alignment: .topLeading) {
            counterBar(unit).frame(width: bar.width, height: bar.height).position(x: barX, y: middle)
            Text(amount.brief).font(StoryFont.price(86 * unit)).foregroundStyle(.white).monospacedDigit().lineLimit(1).minimumScaleFactor(0.55)
                .shadow(color: .black.opacity(0.5), radius: 1, y: 1).contentTransition(.numericText(countsDown: false)).animation(.easeOut(duration: 0.4), value: amount)
                .frame(width: textWidth).position(x: textX, y: middle)
                .accessibilityLabel("\(amount) \(name)").accessibilityIdentifier(id)
            Image(art).resizable().scaledToFit().frame(width: jewelSide, height: jewelSide).shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                .scaleEffect(breathing ? 1.04 : 0.98).position(x: jewelSide / 2, y: middle).accessibilityHidden(true)
            Button(action: more) {
                Image("ShopPlus").resizable().scaledToFit().frame(width: 128 * unit, height: 128 * unit).frame(width: 190 * unit, height: 200 * unit).contentShape(Rectangle())
            }
            .buttonStyle(StoryPressStyle()).accessibilityLabel("Get more \(name)").accessibilityIdentifier("\(id).more").position(x: plusX, y: middle)
        }
        .frame(width: width * unit, height: 184 * unit)
    }

    private func counterBar(_ unit: CGFloat) -> some View {
        let gold = LinearGradient(colors: [Color(red: 1, green: 0.90, blue: 0.62), Color(red: 0.96, green: 0.70, blue: 0.34)], startPoint: .top, endPoint: .bottom)
        let plum = LinearGradient(colors: [Color(red: 0.36, green: 0.09, blue: 0.38), Color(red: 0.25, green: 0.05, blue: 0.29)], startPoint: .top, endPoint: .bottom)
        return Capsule().fill(gold).overlay { Capsule().inset(by: 11 * unit).fill(plum) }.shadow(color: .black.opacity(0.4), radius: 3, y: 2)
    }

    /// One friendly line at the foot of the shop. A tap leads to the card it speaks of; nothing covers the shop and nothing counts down.
    private func hintStrip(_ advice: ShopAdvice) -> some View {
        Button {
            GameHaptics.impact(.light)
            switch advice.goal {
            case .wait: withAnimation { self.advice = nil }
            case .refill: lead(to: .lives, card: "Full Hearts")
            case .elixir: lead(to: .lives, card: "Life Elixir")
            case .pass: lead(to: .bundles, card: "Royal Pass")
            }
        } label: {
            HStack(spacing: 8) {
                Image(advice.goal == .pass ? "RoyalCrown" : "CurrencyHeart").resizable().scaledToFit().frame(width: 26, height: 26)
                Text(advice.text).font(StoryFont.label(15)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.75).multilineTextAlignment(.leading)
                if advice.goal != .wait { Image(systemName: "chevron.right").font(.system(size: 12, weight: .heavy)).foregroundStyle(StoryPalette.gold) }
            }
            .padding(.horizontal, 22).frame(maxWidth: 380).frame(height: GameTheme.target)
            .background { Image("DockPlate").resizable() }
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .transition(AnyTransition.move(edge: .bottom).combined(with: .opacity))
        .accessibilityIdentifier("shop.advice")
    }

    /// Without the App Store only the money prices are missing. Everything for coins and diamonds still works.
    private var closedStrip: some View {
        Button {
            GameHaptics.impact(.light)
            Task { await store.loadProducts() }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "wifi.slash").font(.system(size: 17, weight: .heavy)).foregroundStyle(StoryPalette.gold)
                Text("The App Store can't be reached. Coins and diamonds still work. Try again").font(StoryFont.label(15)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.75).multilineTextAlignment(.leading)
                Image(systemName: "arrow.clockwise").font(.system(size: 13, weight: .heavy)).foregroundStyle(StoryPalette.gold)
            }
            .padding(.horizontal, 22).frame(maxWidth: 380).frame(height: GameTheme.target)
            .background { Image("DockPlate").resizable() }
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .transition(AnyTransition.move(edge: .bottom).combined(with: .opacity))
        .accessibilityLabel("The App Store can't be reached. Try again")
        .accessibilityIdentifier("shop.retry")
    }

    private func lead(to place: Tab, card: String) {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.7)) { tab = place; advice = nil }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.42).delay(0.12)) { pointedAt = card }
        Task { try? await Task.sleep(for: .milliseconds(700)); withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { pointedAt = nil } }
    }

    private func point(at pack: String) {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.7)) { tab = .featured }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.42).delay(0.12)) { pointedAt = pack }
        Task { try? await Task.sleep(for: .milliseconds(620)); withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { pointedAt = nil } }
    }

    /// Balances aside, a refusal always says exactly what is missing.
    private func refuse(_ cost: Int, diamonds: Bool = false) {
        GameHaptics.impact(.light)
        let short = cost - (diamonds ? game.diamonds : game.coins)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { note = short > 0 ? "You need \(short.formatted()) more \(diamonds ? "diamonds" : "coins")" : "Your bag is full" }
        refusals += 1
    }

    private func tabButton(_ item: Tab, unit: CGFloat) -> some View {
        let isOn = tab == item
        return Button {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.7)) { tab = item }
            GameHaptics.impact(.light)
        } label: {
            ZStack {
                Image(isOn ? "ShopTabCellOn" : "ShopTabCell").resizable()
                Image(item.art).resizable().scaledToFit().frame(width: 164 * unit, height: 166 * unit)
                    .scaleEffect(isOn ? (breathing ? 1.10 : 1.02) : 1).offset(y: -36 * unit)
                words(item.title, 66, unit: unit).offset(y: 72 * unit)
            }
            .frame(width: item.place.width * unit, height: 271 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("shop.tab.\(item.rawValue)")
    }

    // MARK: Parts

    private static let ink = Color(red: 0.24, green: 0.05, blue: 0.12), plum = Color(red: 0.27, green: 0.06, blue: 0.27), leaf = Color(red: 0.07, green: 0.29, blue: 0.04)

    /// White lettering with a dark edge, as on the painting's tabs and buttons.
    private func words(_ text: String, _ size: CGFloat, rim: Color = Color(red: 0.20, green: 0.03, blue: 0.27), unit: CGFloat) -> some View {
        let points: CGFloat = size * unit
        let edge: CGFloat = points * 0.045, near: CGFloat = points * 0.05, far: CGFloat = points * 0.10, drop: CGFloat = points * 0.06
        let firm: Color = rim.opacity(0.85), soft: Color = rim.opacity(0.6)
        let label: some View = Text(text).font(StoryFont.price(points)).foregroundStyle(Color.white).lineLimit(1).minimumScaleFactor(0.6)
        return label
            .shadow(color: rim, radius: 0, y: edge)
            .shadow(color: firm, radius: near)
            .shadow(color: soft, radius: far, y: drop)
    }
    private func headline(_ text: String, _ size: CGFloat, rim: Color, unit: CGFloat) -> some View { PaintedHeadline(text: text, points: size * unit, rim: rim) }
    private func inked(_ text: String, _ size: CGFloat, color: Color = ink, unit: CGFloat) -> some View {
        Text(text).font(StoryFont.price(size * unit)).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.6).shadow(color: .white.opacity(0.5), radius: 2 * unit)
    }

    private func cream(_ width: CGFloat, _ height: CGFloat, unit: CGFloat) -> some View { CreamCard(width: width, height: height, unit: unit) }

    private func pill<Label: View>(_ width: CGFloat, _ height: CGFloat, unit: CGFloat, @ViewBuilder label: () -> Label) -> some View {
        label().frame(width: width * unit, height: height * unit).background { Image(width > 600 ? "ShopPillWide" : "ShopPill").resizable().shadow(color: .black.opacity(0.35), radius: 3, y: 2) }
    }

    private func price(_ price: GameSession.Price, size: CGFloat, unit: CGFloat) -> some View {
        HStack(spacing: 12 * unit) {
            Image(price.art).resizable().scaledToFit().frame(width: size * 1.05 * unit, height: size * 1.05 * unit)
            words(price.amount.formatted(), size, rim: Self.leaf, unit: unit)
        }
    }

    /// Apple's own price, or the truth about where it is.
    private func money(_ item: Product?, term: String = "", size: CGFloat, unit: CGFloat) -> some View {
        let isBusy = item.map { store.buying == $0.id } ?? (store.counter == .opening), price = item.map { term.isEmpty ? $0.displayPrice : "\($0.displayPrice)/\(term)" }
        return words(isBusy ? "Wait" : price ?? (store.counter == .closed ? "Offline" : "Soon"), isBusy || price == nil ? size * 0.9 : size, rim: Self.leaf, unit: unit).padding(.horizontal, 26 * unit)
    }

    // MARK: Featured

    @ViewBuilder private func featured(_ grid: PageGrid) -> some View {
        valueBundle(grid.unit).position(grid.point(934, 1_459))
        ForEach(Self.packs, id: \.id) { pack in goods(pack, unit: grid.unit).position(grid.point(pack.x, 2_424)) }
    }

    /// One real App Store product: its picture, what it gives, and StoreKit's own price.
    private struct Pack { let id: String, name: String, amount: Int, unitArt: String, unitName: String, art: String, artSize: CGSize, x: CGFloat, width: CGFloat }
    private static let packs = [
        Pack(id: "coins.small", name: "Pile of Coins", amount: 10_000, unitArt: "CurrencyCoin", unitName: "coins", art: "ShopCoinHeap", artSize: CGSize(width: 427, height: 314), x: 358, width: 568),
        Pack(id: "diamonds.chest", name: "Gem Chest", amount: 500, unitArt: "CurrencyDiamond", unitName: "diamonds", art: "ShopGemBox", artSize: CGSize(width: 406, height: 322), x: 930, width: 560),
        Pack(id: "diamonds.royal", name: "Royal Bundle", amount: 1_500, unitArt: "CurrencyDiamond", unitName: "diamonds", art: "ShopCrownChest", artSize: CGSize(width: 399, height: 357), x: 1_501, width: 562)
    ]

    /// The painted offer: endless lives, diamonds and hammers for one App Store price.
    private func valueBundle(_ unit: CGFloat) -> some View {
        let item = product("bundle.value")
        return Button {
            GameHaptics.impact(.medium)
            if let item { buy(item, diamonds: ValueBundle.diamonds) { stage.burst(x: 600, y: 1_300, gems: 18, coins: 6, scale: 52, power: 1.1) } }
        } label: {
            ZStack(alignment: .topLeading) {
                Image("ShopOffer").resizable().shadow(color: Color(red: 1, green: 0.72, blue: 0.35).opacity(breathing ? 0.75 : 0.30), radius: breathing ? 13 : 5)
                headline("Value Bundle", 134, rim: Color(red: 0.32, green: 0.07, blue: 0.50), unit: unit).position(x: 1_217 * unit, y: 166 * unit)
                Image("ShopDealRibbon").resizable().scaledToFit().frame(width: 725 * unit).shadow(color: .black.opacity(0.3), radius: 3, y: 3).position(x: 1_228 * unit, y: 332 * unit)
                headline("Best Deal!", 94, rim: Color(red: 0.66, green: 0.16, blue: 0.16), unit: unit).position(x: 1_236 * unit, y: 316 * unit)
                gift("ShopEndlessHeart", 191, at: CGPoint(x: 954, y: 546), "\(ValueBundle.endlessHours)h", CGPoint(x: 998, y: 640), order: 0, unit: unit)
                gift("CurrencyDiamond", 196, at: CGPoint(x: 1_219, y: 540), "×\(ValueBundle.diamonds)", CGPoint(x: 1_232, y: 640), order: 1, unit: unit)
                gift("BoosterMallet", 209, at: CGPoint(x: 1_476, y: 552), "×\(ValueBundle.hammers)", CGPoint(x: 1_540, y: 640), order: 2, unit: unit)
                pill(752, 208, unit: unit) { money(item, size: 116, unit: unit) }.saturation(item == nil ? 0.3 : 1).scaleEffect(breathing ? 1.03 : 1).position(x: 1_018 * unit, y: 830 * unit)
            }
            .frame(width: 1_744 * unit, height: 1_002 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .disabled(item == nil || store.isPurchasing)
        .accessibilityLabel("Buy Value Bundle: \(ValueBundle.endlessHours) hours of endless lives, \(ValueBundle.diamonds) diamonds and \(ValueBundle.hammers) Hammers, \(item?.displayPrice ?? "Unavailable")")
        .accessibilityIdentifier("shop.value")
    }

    private func gift(_ art: String, _ width: CGFloat, at spot: CGPoint, _ count: String, _ countSpot: CGPoint, order: Int, unit: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Image(art).resizable().scaledToFit().frame(width: width * unit).shadow(color: Color(red: 0.25, green: 0.12, blue: 0.62).opacity(0.55), radius: 4, x: 2, y: 3)
                .offset(y: (breathing == order.isMultiple(of: 2) ? -7 : 7) * unit).position(x: spot.x * unit, y: spot.y * unit)
            headline(count, 96, rim: Color(red: 0.31, green: 0.10, blue: 0.56), unit: unit).position(x: countSpot.x * unit, y: countSpot.y * unit)
        }
        .frame(width: 1_744 * unit, height: 1_002 * unit, alignment: .topLeading)
    }

    /// One of the three cream cards. The whole card is the button.
    private func goods(_ pack: Pack, unit: CGFloat) -> some View {
        let item = product(pack.id), isCoins = pack.unitArt == "CurrencyCoin"
        return Button {
            GameHaptics.impact(.medium)
            if let item {
                buy(item, coins: isCoins ? pack.amount : 0, diamonds: isCoins ? 0 : pack.amount) {
                    stage.burst(x: pack.x, y: 2_180, gems: isCoins ? 0 : 7, coins: isCoins ? 8 : 0, scale: 42, power: 0.8, film: isCoins ? nil : .amethyst)
                }
            }
        } label: {
            ZStack(alignment: .topLeading) {
                Image("ShopCard").resizable().shadow(color: Color(red: 0.12, green: 0, blue: 0.20).opacity(0.5), radius: 4, y: 3)
                Image(pack.art).resizable().frame(width: pack.artSize.width * unit, height: pack.artSize.height * unit)
                    .offset(y: (breathing == isCoins ? -5 : 5) * unit).position(x: pack.width / 2 * unit, y: 200 * unit)
                inked(pack.name, 82, unit: unit).frame(width: (pack.width - 50) * unit).position(x: pack.width / 2 * unit, y: 420 * unit)
                HStack(spacing: 18 * unit) {
                    Image(pack.unitArt).resizable().scaledToFit().frame(width: 116 * unit, height: 116 * unit)
                    inked(pack.amount.formatted(), 92, color: Self.plum, unit: unit)
                }
                .position(x: pack.width / 2 * unit, y: 556 * unit)
                pill(486, 174, unit: unit) { money(item, size: 86, unit: unit) }.saturation(item == nil ? 0.3 : 1).position(x: pack.width / 2 * unit, y: 729 * unit)
            }
            .frame(width: pack.width * unit, height: 876 * unit)
            .scaleEffect(pointedAt == pack.id ? 1.07 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .disabled(item == nil || store.isPurchasing)
        .accessibilityLabel("Buy \(pack.name), \(pack.amount) \(pack.unitName), \(item?.displayPrice ?? "Unavailable")")
        .accessibilityIdentifier("shop.\(pack.id)")
    }

    // MARK: Boosters

    /// The shelves hold nine at a time; the rest is a pull or a tap on the golden arrow away.
    private static let boosterWindow = CGRect(x: 40, y: 952, width: 1_768, height: 1_912)

    private func boosters(_ grid: PageGrid) -> some View {
        let unit = grid.unit, window = Self.boosterWindow, rows = (Booster.allCases.count + 2) / 3
        let length: CGFloat = 1_270 + CGFloat(rows - 1) * 624 + 340 - window.minY, isDown = scrolled > (length - window.height) * unit * 0.5
        return ScrollViewReader { shelf in
            ScrollView(.vertical) {
                ZStack(alignment: .topLeading) {
                    ForEach(Array(Booster.allCases.enumerated()), id: \.element) { index, booster in
                        boosterCard(booster, index: index, unit: unit).modifier(DealtIn(order: index))
                            .position(x: (362 + CGFloat(index % 3) * 571 - window.minX) * unit, y: (1_270 + CGFloat(index / 3) * 624 - window.minY) * unit)
                    }
                    VStack(spacing: 0) {
                        Color.clear.frame(height: 1).id("top")
                        Spacer(minLength: 0)
                        Color.clear.frame(height: 1).id("bottom")
                    }
                    .allowsHitTesting(false)
                }
                .frame(width: window.width * unit, height: length * unit)
            }
            .scrollIndicators(.hidden)
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, now in scrolled = now }
            .mask {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.black.opacity(isDown ? 0.1 : 1), .black], startPoint: .top, endPoint: .bottom).frame(height: 16)
                    Color.black
                    LinearGradient(colors: [.black, .black.opacity(isDown ? 1 : 0.1)], startPoint: .top, endPoint: .bottom).frame(height: 16)
                }
            }
            .overlay(alignment: .bottom) {
                Button {
                    GameHaptics.impact(.light)
                    withAnimation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.86)) { shelf.scrollTo(isDown ? "top" : "bottom", anchor: isDown ? .top : .bottom) }
                } label: {
                    Image("GardenPageArrow").resizable().scaledToFit().frame(width: 150 * unit, height: 150 * unit).rotationEffect(.degrees(isDown ? -90 : 90))
                        .shadow(color: .black.opacity(0.5), radius: 3, y: 2).offset(y: (breathing ? 10 : -6) * unit)
                        .frame(width: GameTheme.target, height: GameTheme.target).contentShape(Rectangle())
                }
                .buttonStyle(StoryPressStyle())
                .offset(y: 100 * unit)
                .accessibilityLabel(isDown ? "Back to the first boosters" : "More boosters")
                .accessibilityIdentifier("shop.boosters.more")
            }
            .frame(width: window.width * unit, height: window.height * unit)
        }
        .position(grid.point(window.midX, window.midY))
        .onDisappear { scrolled = 0 }
    }

    private func boosterCard(_ booster: Booster, index: Int, unit: CGFloat) -> some View {
        let cost = game.price(booster.packCost), affordable = game.canAfford(cost)
        return Button {
            guard game.buyPack(of: booster) else { refuse(booster.packCost); return }
            stage.burst(x: 362 + CGFloat(index % 3) * 571, y: 1_160 + CGFloat(index / 3) * 626 - scrolled / unit, gems: 8, coins: 0, scale: 44, power: 0.9)
            GameHaptics.impact(.medium)
            withAnimation(.spring(response: 0.3, dampingFraction: 0.45)) { bagged = booster }
            Task { try? await Task.sleep(for: .milliseconds(420)); withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { bagged = nil } }
        } label: {
            ZStack(alignment: .topLeading) {
                cream(530, 600, unit: unit)
                Image(booster.artName).resizable().scaledToFit().frame(width: 270 * unit, height: 254 * unit)
                    .shadow(color: Color(red: 0.30, green: 0.02, blue: 0.40).opacity(0.5), radius: 8 * unit, y: 8 * unit)
                    .overlay(alignment: .bottomTrailing) { words("×\(Booster.packSize)", 90, unit: unit) }
                    .scaleEffect(bagged == booster ? 1.25 : 1).rotationEffect(.degrees(bagged == booster ? 8 : 0))
                    .position(x: 265 * unit, y: 166 * unit)
                inked(booster.title, 72, unit: unit).frame(width: 490 * unit).position(x: 265 * unit, y: 344 * unit)
                pill(456, 160, unit: unit) { price(cost, size: 82, unit: unit) }.saturation(affordable ? 1 : 0.35).position(x: 265 * unit, y: 484 * unit)
            }
            .frame(width: 530 * unit, height: 600 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("\(Booster.packSize) \(booster.title) for \(cost.amount) \(cost.name). \(booster.detail)")
        .accessibilityIdentifier("shop.booster.\(booster.rawValue)")
    }

    // MARK: Lives

    @ViewBuilder private func lifeOffers(_ grid: PageGrid) -> some View {
        let unit = grid.unit, elixir = product("lives.pack"), showsAds = RewardedAdAdapter.isConfigured
        offer(art: "CurrencyHeart", title: "Life Elixir", detail: "Five more lives", unit: unit) {
            Button { if let elixir { buy(elixir) { stage.burst(x: 1_480, y: 1_160, gems: 12, coins: 0, scale: 40, power: 0.9, film: .ruby) } } } label: { pill(486, 174, unit: unit) { money(elixir, size: 84, unit: unit) }.contentShape(Capsule()) }
                .buttonStyle(StoryPressStyle()).disabled(elixir == nil || store.isPurchasing).saturation(elixir == nil ? 0.3 : 1)
                .accessibilityLabel("Buy Life Elixir, \(elixir?.displayPrice ?? "Unavailable")")
        }
        .modifier(DealtIn(order: 0)).position(grid.point(934, 1_160))
        offer(art: "ShopTabHeart", title: "Full Hearts", detail: game.lives >= game.maxLives ? "Your hearts are full" : "Back to \(game.maxLives) lives now", unit: unit) {
            trade(GameSession.refillDiamonds, isOpen: game.lives < game.maxLives, name: "Fill your hearts", id: "refill", unit: unit) { game.refillLives() }
        }
        .modifier(DealtIn(order: 1)).position(grid.point(934, 1_566))
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            offer(art: "ShopEndlessHeart", title: "Endless Lives", detail: game.hasEndlessLives ? "\(game.endlessSeconds.countdown) left" : "\(GameSession.endlessHours) hours without losing one", unit: unit) {
                trade(GameSession.endlessDiamonds, isOpen: true, name: "\(GameSession.endlessHours) hours of endless lives", id: "endless", unit: unit) { game.buyEndlessLives() }
            }
        }
        .modifier(DealtIn(order: 2)).position(grid.point(934, 1_972))
        if showsAds { freeLife(unit).modifier(DealtIn(order: 3)).position(grid.point(934, 2_378)) } else {
            CastView([.init(member: .spark, x: 0.33, tall: 0.92), .init(member: .nova, x: 0.72, tall: 0.80, turned: true)], arrives: true, plenty: 14).frame(width: 760 * unit, height: 440 * unit).position(grid.point(934, 2_450)).accessibilityHidden(true)
        }
        words("Lives come back by themselves, too.", 68, unit: unit).position(grid.point(934, 2_790))
    }

    /// A trade for diamonds. When there are too few, it says how many are missing.
    private func trade(_ cost: Int, isOpen: Bool, name: String, id: String, unit: CGFloat, action: @escaping () -> Bool) -> some View {
        Button {
            if action() { stage.burst(x: 1_480, y: 1_600, gems: 10, coins: 0, scale: 40, power: 0.9, film: .amethyst); GameHaptics.impact(.medium) } else { refuse(cost, diamonds: true) }
        } label: { pill(486, 174, unit: unit) { price(.diamonds(cost), size: 86, unit: unit) }.contentShape(Capsule()) }
            .buttonStyle(StoryPressStyle()).disabled(!isOpen).saturation(isOpen ? 1 : 0.25)
            .accessibilityLabel("\(name) for \(cost) diamonds").accessibilityIdentifier("shop.\(id)")
    }

    private func freeLife(_ unit: CGFloat) -> some View {
        offer(art: "ShopTabGift", title: "One free life", detail: rewardedAds.isReady() ? "Watch a short ad" : "No ad to show just now", unit: unit) {
            Button { rewardedAds.showRewardedAd { Task { @MainActor in game.grantRewardedLife() } } } label: {
                pill(486, 174, unit: unit) { words("Watch", 84, rim: Self.leaf, unit: unit) }.contentShape(Capsule())
            }
            .buttonStyle(StoryPressStyle())
            .disabled(!rewardedAds.isReady() || game.lives >= game.maxLives)
            .saturation(rewardedAds.isReady() && game.lives < game.maxLives ? 1 : 0.25)
            .accessibilityLabel("Watch an ad for 1 life")
            .accessibilityIdentifier("shop.rewardedLife")
        }
    }

    private func offer<Trade: View>(art: String, title: String, detail: String, unit: CGFloat, @ViewBuilder trade: () -> Trade) -> some View {
        HStack(spacing: 34 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 240 * unit, height: 240 * unit).shadow(color: .black.opacity(0.3), radius: 5, y: 5).scaleEffect(breathing ? 1.06 : 0.97)
            VStack(alignment: .leading, spacing: 4 * unit) {
                inked(title, 98, unit: unit)
                inked(detail, 62, color: Self.plum, unit: unit)
            }
            Spacer(minLength: 0)
            trade()
        }
        .padding(.horizontal, 60 * unit)
        .frame(width: 1_690 * unit, height: 380 * unit)
        .background { cream(1_690, 380, unit: unit) }
        .scaleEffect(pointedAt == title ? 1.05 : 1)
    }

    // MARK: Bundles

    @ViewBuilder private func passes(_ grid: PageGrid) -> some View {
        let unit = grid.unit, plans = store.products.filter { $0.id.contains("premium") }
        ZStack(alignment: .topLeading) {
            Image("ShopOfferPlain").resizable().shadow(color: Color(red: 1, green: 0.72, blue: 0.35).opacity(breathing ? 0.75 : 0.30), radius: breathing ? 13 : 5)
            Image("FXRays").resizable().frame(width: 880 * unit, height: 880 * unit).blendMode(.plusLighter).opacity(0.5).rotationEffect(.degrees(breathing ? 12 : -12)).position(x: 480 * unit, y: 490 * unit)
            Image("RoyalCrown").resizable().scaledToFit().frame(width: 660 * unit).shadow(color: .black.opacity(0.4), radius: 9, y: 7).offset(y: (breathing ? -9 : 9) * unit).position(x: 480 * unit, y: 500 * unit)
            VStack(spacing: 22 * unit) {
                headline("Royal Pass", 150, rim: Color(red: 0.32, green: 0.07, blue: 0.50), unit: unit)
                if store.isPremium {
                    Label("Active", systemImage: "checkmark.seal.fill").font(StoryFont.title(84 * unit)).foregroundStyle(StoryPalette.gold)
                } else {
                    Text("Play longer, earn more, every single day.").storyLettering(66 * unit).lineLimit(2).multilineTextAlignment(.center)
                }
            }
            .frame(width: 800 * unit).position(x: 1_226 * unit, y: 500 * unit)
        }
        .frame(width: 1_744 * unit, height: 1_002 * unit).scaleEffect(pointedAt == "Royal Pass" ? 1.04 : 1).position(grid.point(934, 1_459))
        perk("CurrencyHeart", "8 lives", "instead of 5", unit: unit).modifier(DealtIn(order: 1)).position(grid.point(512, 2_076))
        perk("CurrencyCoin", "Double coins", "in every daily treasure", unit: unit).modifier(DealtIn(order: 2)).position(grid.point(1_356, 2_076))
        if store.isPremium, let link = LegalLinks.manageSubscription {
            Button { openURL(link) } label: {
                pill(900, 190, unit: unit) { words("Manage", 92, rim: Self.leaf, unit: unit) }.contentShape(Capsule())
            }
            .buttonStyle(StoryPressStyle()).accessibilityIdentifier("shop.pass.manage").position(grid.point(934, 2_320))
        }
        if !store.isPremium {
            HStack(alignment: .bottom, spacing: 40 * unit) {
                if plans.isEmpty {
                    plan(nil, name: "Royal Pass", term: "", unit: unit)
                } else {
                    ForEach(plans) { product in plan(product, name: store.introTerms[product.id] ?? product.displayName, term: product.id.hasSuffix("yearly") ? "year" : "month", unit: unit) }
                }
            }
            .position(grid.point(934, 2_320))
        }
        boosterTrio(unit).modifier(DealtIn(order: 3)).position(grid.point(934, 2_654))
    }

    /// Three packs of boosters for less than they cost apart, paid with coins.
    private func boosterTrio(_ unit: CGFloat) -> some View {
        Button {
            guard game.buyBoosterTrio() else { refuse(Booster.bundleCost); return }
            GameHaptics.impact(.heavy)
            stage.burst(x: 520, y: 2_600, gems: 14, coins: 8, scale: 46, power: 1.0)
        } label: {
            HStack(spacing: 6 * unit) {
                ForEach(Booster.bundle) { booster in
                    Image(booster.artName).resizable().scaledToFit().frame(width: 214 * unit, height: 214 * unit).shadow(color: .black.opacity(0.35), radius: 4, y: 4)
                        .overlay(alignment: .bottomTrailing) { words("×\(Booster.packSize)", 78, unit: unit) }
                }
                Spacer(minLength: 0)
                VStack(spacing: 10 * unit) {
                    inked("Booster Trio", 88, unit: unit)
                    pill(560, 172, unit: unit) { price(game.price(Booster.bundleCost), size: 88, unit: unit) }
                }
                .frame(width: 760 * unit)
            }
            .padding(.leading, 60 * unit)
            .frame(width: 1_690 * unit, height: 368 * unit)
            .background { cream(1_690, 368, unit: unit) }
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Booster Trio: three each of Hammer, Bomb and Line Blaster for \(game.price(Booster.bundleCost).amount) \(game.price(Booster.bundleCost).name)")
        .accessibilityIdentifier("shop.bundle")
    }

    private func plan(_ item: Product?, name: String, term: String, unit: CGFloat) -> some View {
        let price = item?.displayPrice
        return VStack(spacing: 2 * unit) {
            words(name, 74, unit: unit)
            Button { if let item { buy(item) } } label: { pill(760, 172, unit: unit) { money(item, term: term, size: 84, unit: unit) }.contentShape(Capsule()) }
                .buttonStyle(StoryPressStyle()).disabled(price == nil || store.isPurchasing).saturation(price == nil ? 0.3 : 1)
                .accessibilityLabel("Subscribe to \(name), \(price.map { "\($0) a \(term)" } ?? "Unavailable")")
        }
    }

    private func perk(_ art: String, _ title: String, _ detail: String, unit: CGFloat) -> some View {
        HStack(spacing: 28 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 160 * unit, height: 160 * unit).scaleEffect(breathing ? 1.05 : 0.97)
            VStack(alignment: .leading, spacing: 0) {
                inked(title, 88, unit: unit)
                inked(detail, 60, color: Self.plum, unit: unit)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 48 * unit)
        .frame(width: 810 * unit, height: 214 * unit)
        .background { cream(810, 214, unit: unit) }
        .accessibilityElement(children: .combine)
    }

    private func product(_ suffix: String) -> Product? { store.products.first { $0.id.hasSuffix(suffix) } }
    /// The treasure flies when it has arrived, not when it was asked for.
    private func buy(_ product: Product, coins: Int = 0, diamonds: Int = 0, then celebrate: @escaping () -> Void = {}) {
        guard game.hasRoom(coins: coins, diamonds: diamonds) else {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { note = "Your purse is full. Spend some first." }
            refusals += 1
            return
        }
        Task { if await store.purchase(product) { celebrate() } }
    }
}
