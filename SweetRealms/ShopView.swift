import SpriteKit
import StoreKit
import SwiftUI

/// The market stall from the approved shop picture. Every card is a real App Store product or a
/// real in-game trade; money prices always come from StoreKit. Positions are measured on the
/// 1848 × 3100 stall.
struct ShopView: View {
    enum Tab: String, CaseIterable, Identifiable {
        case featured, lives, boosters, bundles
        var id: String { rawValue }
        var title: String { rawValue.capitalized }
        var art: String {
            switch self {
            case .featured: return "HomeStar"
            case .lives: return "CurrencyHeart"
            case .boosters: return "ShopTabRockets"
            case .bundles: return "ShopTabGift"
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
    @State private var note: String?
    @State private var breathing = false
    @State private var hop = false
    @State private var knownCoins: Int?

    static let art = CGSize(width: 1_848, height: 3_100)
    private var isCalm: Bool { CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) }

    init(opensAt tab: Tab = .featured) { _tab = State(initialValue: tab) }

    var body: some View {
        ZStack {
            ShopGrove()
            VStack(spacing: 0) {
                GeometryReader { geometry in stall(geometry.size) }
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
                .font(StoryFont.label(17)).foregroundStyle(.white).frame(minHeight: 40)
                Text(tab == .bundles
                     ? "The Royal Pass is a subscription. It renews at the same price and length until you cancel, which you can do any time in your Apple Account up to 24 hours before it renews."
                     : "Purchases are processed securely by Apple. Prices and availability are supplied by the App Store.")
                    .font(.caption2).foregroundStyle(.white.opacity(0.85)).multilineTextAlignment(.center)
                    .padding(.horizontal, 24).padding(.bottom, 6)
            }
        }
        .task { await store.loadProducts() }
        .task(id: refusals) {
            guard refusals > 0 else { return }
            try? await Task.sleep(for: .seconds(2.2))
            withAnimation { note = nil }
        }
        .task { await invite() }
        .onChange(of: game.coins, initial: true) { _, coins in
            // Coins that arrive while the stall is open are poured in.
            if let knownCoins, coins >= knownCoins + 300 { stage.shower(width: Self.art.width, coins: 26); GameHaptics.impact(.heavy); GameAudioManager.shared.play(.reward) }
            knownCoins = coins
        }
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

    /// A page that opens in the browser. Nothing is shown for one that has not been published.
    @ViewBuilder private func page(_ title: String, _ link: URL?) -> some View {
        if let link { Button(title) { openURL(link) }.accessibilityIdentifier("shop.page.\(title.lowercased())") }
    }

    /// The chest hops and spills a few gems now and then, so the offer feels alive.
    private func invite() async {
        guard !isCalm else { return }
        try? await Task.sleep(for: .seconds(1.1))
        while !Task.isCancelled {
            if tab == .featured {
                withAnimation(.spring(response: 0.20, dampingFraction: 0.45)) { hop = true }
                stage.burst(x: 500, y: 1_270, gems: 6, coins: 2, scale: 52, power: 0.74, film: .amethyst)
                try? await Task.sleep(for: .milliseconds(170))
                withAnimation(.spring(response: 0.42, dampingFraction: 0.36)) { hop = false }
            }
            try? await Task.sleep(for: .seconds(4.6))
        }
    }

    private func stall(_ size: CGSize) -> some View {
        let width = min(640, size.width + 14, (size.height - 4) * Self.art.width / Self.art.height), unit = width / Self.art.width, height = Self.art.height * unit
        let origin = CGPoint(x: (size.width - width) / 2, y: max(0, (size.height - height) / 2))
        return ZStack(alignment: .topLeading) {
            shelves(PageGrid(unit: unit)).frame(width: width, height: height, alignment: .topLeading).modifier(PageArrival()).offset(x: origin.x, y: origin.y)
            SpriteView(scene: stage, preferredFramesPerSecond: 60, options: [.allowsTransparency, .ignoresSiblingOrder]).allowsHitTesting(false).accessibilityHidden(true)
        }
        .onAppear { fit(size, unit: unit, origin: origin) }
        .onChange(of: size) { _, next in fit(next, unit: unit, origin: origin) }
    }

    private func fit(_ size: CGSize, unit: CGFloat, origin: CGPoint) {
        stage.scaleMode = .resizeFill
        stage.isCalm = isCalm
        stage.glints = [CGPoint(x: 330, y: 180), CGPoint(x: 452, y: 130), CGPoint(x: 420, y: 1_270), CGPoint(x: 620, y: 1_310), CGPoint(x: 330, y: 1_990), CGPoint(x: 270, y: 2_470), CGPoint(x: 1_130, y: 2_460)]
        stage.fit(size, unit: unit, width: Self.art.width, height: Self.art.height, shelf: 2_990, origin: origin)
    }

    @ViewBuilder private func shelves(_ grid: PageGrid) -> some View {
        let unit = grid.unit
        ZStack(alignment: .topLeading) {
            Image("ShopStall").resizable().frame(width: Self.art.width * unit, height: Self.art.height * unit).shadow(color: .black.opacity(0.45), radius: 16, y: 10).accessibilityHidden(true)
            Image("ShopBanner").resizable().scaledToFit().frame(width: 1_130 * unit).shadow(color: .black.opacity(0.4), radius: 6, y: 5).position(grid.point(924, 420)).accessibilityHidden(true)
            ArcLettering(text: "Shop", size: 186 * unit, rise: 12 * unit, isCalm: isCalm).slanted(186 * unit).accessibilityLabel("Shop").accessibilityAddTraits(.isHeader).position(grid.point(924, 408))
            StoryCurrencyPill(icon: "CurrencyHeart", value: "\(game.lives)").scaleEffect(1.08).position(grid.point(864, 116))
                .accessibilityLabel("\(game.lives) lives").accessibilityIdentifier("shop.lives")
            StoryCurrencyPill(icon: "CurrencyCoin", value: game.coins.formatted()).scaleEffect(1.08).position(grid.point(1_262, 116))
                .accessibilityLabel("\(game.coins) coins").accessibilityIdentifier("shop.balance")
            AssetCloseButton(label: "Done", identifier: "shop.done", action: { dismiss() }).position(grid.point(1_652, 124))
            ForEach(Array(Tab.allCases.enumerated()), id: \.element) { index, item in
                tabButton(item, unit: unit).position(grid.point(306 + CGFloat(index) * 412, 800))
            }
            switch tab {
            case .featured: featured(grid)
            case .lives: lifeOffers(grid)
            case .boosters: boosters(grid)
            case .bundles: passes(grid)
            }
        }
    }

    /// Balances aside, a refusal always says exactly what is missing.
    private func refuse(_ cost: Int) {
        GameHaptics.impact(.light)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { note = game.coins < cost ? "You need \(cost - game.coins) more coins" : "Your bag is full" }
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
                Image(item.art).resizable().scaledToFit().frame(width: 158 * unit, height: 150 * unit).shadow(color: .black.opacity(0.4), radius: 4, y: 3)
                    .scaleEffect(isOn ? (breathing ? 1.16 : 1.06) : 0.94).offset(y: -30 * unit)
                Text(item.title).storyLettering(66 * unit).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 20 * unit).offset(y: 84 * unit)
            }
            .frame(width: 396 * unit, height: 280 * unit)
            .scaleEffect(isOn ? 1.03 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("shop.tab.\(item.rawValue)")
    }

    // MARK: Parts

    /// The cream card. It is drawn rather than stretched, so its edge is equally fine at every size.
    private func cream(_ width: CGFloat, _ height: CGFloat, unit: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: 84 * unit, style: .continuous)
        let paper = LinearGradient(colors: [Color(red: 1, green: 0.97, blue: 0.89), Color(red: 1, green: 0.90, blue: 0.78), Color(red: 0.98, green: 0.79, blue: 0.64)], startPoint: .top, endPoint: .bottom)
        return shape.fill(paper)
            .overlay(shape.strokeBorder(Color(red: 0.86, green: 0.62, blue: 0.44).opacity(0.8), lineWidth: 3 * unit))
            .overlay(shape.inset(by: 5 * unit).strokeBorder(LinearGradient(colors: [.white, .white.opacity(0.55)], startPoint: .top, endPoint: .bottom), lineWidth: 10 * unit))
            .frame(width: width * unit, height: height * unit)
            .shadow(color: .black.opacity(0.4), radius: 6, y: 5)
    }

    private func pill<Label: View>(_ width: CGFloat, _ height: CGFloat, unit: CGFloat, @ViewBuilder label: () -> Label) -> some View {
        label().frame(width: width * unit, height: height * unit).background { Image("WinNext").resizable().shadow(color: .black.opacity(0.35), radius: 4, y: 3) }
    }

    private func price(_ coins: Int, size: CGFloat, unit: CGFloat) -> some View {
        HStack(spacing: 12 * unit) {
            Image("CurrencyCoin").resizable().scaledToFit().frame(width: size * 1.05 * unit, height: size * 1.05 * unit)
            Text("\(coins)").storyLettering(size * unit, rim: Self.leaf).lineLimit(1)
        }
    }

    private static let leaf = Color(red: 0.10, green: 0.34, blue: 0.05)

    private func money(_ price: String?, size: CGFloat, unit: CGFloat) -> some View {
        Text(price ?? "Unavailable").storyLettering((price == nil ? size * 0.74 : size) * unit, rim: Self.leaf).lineLimit(1).minimumScaleFactor(0.55).padding(.horizontal, 30 * unit)
    }

    // MARK: Featured

    /// The bundle on top, one wide card for the gem chest, then coins and lives side by side.
    @ViewBuilder private func featured(_ grid: PageGrid) -> some View {
        valueBundle(grid.unit).modifier(DealtIn(order: 0)).position(grid.point(924, 1_380))
        packCard(Self.gemChest, size: CGSize(width: 1_700, height: 440), at: CGPoint(x: 924, y: 2_052), unit: grid.unit).modifier(DealtIn(order: 1)).position(grid.point(924, 2_052))
        packCard(Self.coinPile, size: CGSize(width: 838, height: 500), at: CGPoint(x: 493, y: 2_550), unit: grid.unit).modifier(DealtIn(order: 2)).position(grid.point(493, 2_550))
        packCard(Self.elixir, size: CGSize(width: 838, height: 500), at: CGPoint(x: 1_355, y: 2_550), unit: grid.unit).modifier(DealtIn(order: 3)).position(grid.point(1_355, 2_550))
    }

    /// One real App Store product: its picture, what it gives, and StoreKit's own price.
    private struct Pack { let id: String, name: String, amount: String, unitArt: String, spoken: String, art: String }
    private static let gemChest = Pack(id: "coins.medium", name: "Gem Chest", amount: 1_400.formatted(), unitArt: "CurrencyCoin", spoken: "1400 coins", art: "ShopGemBox")
    private static let coinPile = Pack(id: "coins.small", name: "Pile of Coins", amount: 500.formatted(), unitArt: "CurrencyCoin", spoken: "500 coins", art: "ShopCoinHeap")
    private static let elixir = Pack(id: "lives.pack", name: "Life Elixir", amount: "+5", unitArt: "CurrencyHeart", spoken: "5 lives", art: "CurrencyHeart")
    private static let royalChest = Pack(id: "coins.large", name: "Royal Chest", amount: 3_500.formatted(), unitArt: "CurrencyCoin", spoken: "3500 coins", art: "ShopCrownChest")

    private func valueBundle(_ unit: CGFloat) -> some View {
        Button {
            guard game.buyValueBundle() else { refuse(Booster.bundleCost); return }
            GameHaptics.impact(.heavy)
            stage.burst(x: 520, y: 1_270, gems: 18, coins: 8, scale: 54, power: 1.12)
            withAnimation(.spring(response: 0.18, dampingFraction: 0.4)) { hop = true }
            Task { try? await Task.sleep(for: .milliseconds(200)); withAnimation(.spring(response: 0.5, dampingFraction: 0.35)) { hop = false } }
        } label: {
            ZStack(alignment: .topLeading) {
                Image("ShopHeroCard").resizable().shadow(color: Color.pink.opacity(breathing ? 0.65 : 0.25), radius: breathing ? 15 : 6)
                Image("FXRays").resizable().frame(width: 820 * unit, height: 820 * unit).blendMode(.plusLighter).opacity(0.45).rotationEffect(.degrees(breathing ? 12 : -12)).position(x: 470 * unit, y: 400 * unit)
                Image("ShopHeroChest").resizable().scaledToFit().frame(width: 860 * unit).shadow(color: Color(red: 0.16, green: 0.02, blue: 0.30).opacity(0.6), radius: 9, y: 7)
                    .scaleEffect(x: hop ? 0.95 : 1, y: hop ? 1.09 : 1, anchor: .bottom).offset(y: hop ? -34 * unit : 0).position(x: 458 * unit, y: 424 * unit)
                bundleWords(unit)
            }
            .frame(width: 1_704 * unit, height: 850 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Value Bundle: three each of Hammer, Blast Bomb and Twin Rockets for \(Booster.bundleCost) coins")
        .accessibilityIdentifier("shop.bundle")
    }

    private func bundleWords(_ unit: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Text("Value Bundle").pageTitle(124 * unit).slanted(124 * unit).position(x: 1_230 * unit, y: 136 * unit)
            Image("ShopDealRibbon").resizable().scaledToFit().frame(width: 700 * unit).shadow(color: .black.opacity(0.35), radius: 4, y: 3).position(x: 1_230 * unit, y: 280 * unit)
            Text("Best Deal!").storyLettering(80 * unit, rim: Color(red: 0.48, green: 0.02, blue: 0.08)).slanted(80 * unit).position(x: 1_230 * unit, y: 263 * unit)
            HStack(spacing: 26 * unit) {
                ForEach(Array(Booster.bundle.enumerated()), id: \.element) { index, booster in
                    Image(booster.artName).resizable().scaledToFit().frame(width: 200 * unit, height: 200 * unit).shadow(color: .black.opacity(0.4), radius: 5, y: 4)
                        .overlay(alignment: .bottomTrailing) { Text("×\(Booster.packSize)").storyLettering(90 * unit) }
                        .offset(y: (breathing == index.isMultiple(of: 2) ? -9 : 9) * unit)
                }
            }
            .position(x: 1_240 * unit, y: 478 * unit)
            pill(700, 184, unit: unit) { price(Booster.bundleCost, size: 104, unit: unit) }.scaleEffect(breathing ? 1.035 : 1).position(x: 1_224 * unit, y: 704 * unit)
        }
    }

    /// Picture on the left, words and price on the right. The whole card is the button.
    private func packCard(_ pack: Pack, size: CGSize, at center: CGPoint, unit: CGFloat) -> some View {
        let item = product(pack.id), isWide = size.width > 1_200, isCoins = pack.unitArt == "CurrencyCoin"
        let picture = CGSize(width: isWide ? 520 : 330, height: size.height * (isWide ? 1.0 : 0.80))
        return Button {
            stage.burst(x: center.x - size.width * 0.30, y: center.y - 40, gems: pack.id == "coins.small" ? 0 : 6, coins: isCoins ? 6 : 0, scale: 44, power: 0.8, film: pack.id == "coins.medium" ? .amethyst : nil)
            if let item { buy(item) }
        } label: {
            ZStack(alignment: .topLeading) {
                cream(size.width, size.height, unit: unit)
                Image(pack.art).resizable().scaledToFit().frame(width: picture.width * unit, height: picture.height * unit)
                    .shadow(color: Color(red: 0.40, green: 0.16, blue: 0.05).opacity(0.5), radius: 6, y: 6)
                    .scaleEffect(breathing ? 1.03 : 0.98)
                    .position(x: (isWide ? 330 : 196) * unit, y: size.height * (isWide ? 0.47 : 0.48) * unit)
                if isWide {
                    VStack(spacing: 6 * unit) {
                        Text(pack.name).pageLabel(104 * unit)
                        amount(pack, size: 108, unit: unit)
                    }
                    .frame(width: 520 * unit).position(x: 838 * unit, y: size.height * 0.49 * unit)
                    pill(500, 178, unit: unit) { money(item?.displayPrice, size: 96, unit: unit) }.position(x: 1_400 * unit, y: size.height * 0.5 * unit)
                } else {
                    VStack(spacing: 4 * unit) {
                        Text(pack.name).pageLabel(76 * unit).minimumScaleFactor(0.6)
                        amount(pack, size: 104, unit: unit)
                        pill(420, 156, unit: unit) { money(item?.displayPrice, size: 82, unit: unit) }.padding(.top, 8 * unit)
                    }
                    .frame(width: 440 * unit).position(x: 588 * unit, y: size.height * 0.5 * unit)
                }
            }
            .frame(width: size.width * unit, height: size.height * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .disabled(item == nil)
        .accessibilityLabel("Buy \(pack.name), \(pack.spoken), \(item?.displayPrice ?? "Unavailable")")
        .accessibilityIdentifier("shop.\(pack.id)")
    }

    private func amount(_ pack: Pack, size: CGFloat, unit: CGFloat) -> some View {
        HStack(spacing: 12 * unit) {
            Image(pack.unitArt).resizable().scaledToFit().frame(width: size * 1.02 * unit, height: size * 1.02 * unit)
            Text(pack.amount).pageLabel(size * unit)
        }
    }

    // MARK: Boosters

    private func boosters(_ grid: PageGrid) -> some View {
        ForEach(Array(Booster.allCases.enumerated()), id: \.element) { index, booster in
            boosterCard(booster, index: index, unit: grid.unit).modifier(DealtIn(order: index))
                .position(grid.point(370 + CGFloat(index % 3) * 554, 1_276 + CGFloat(index / 3) * 626))
        }
    }

    private func boosterCard(_ booster: Booster, index: Int, unit: CGFloat) -> some View {
        let affordable = game.coins >= booster.packCost
        return Button {
            guard game.buyPack(of: booster) else { refuse(booster.packCost); return }
            stage.burst(x: 370 + CGFloat(index % 3) * 554, y: 1_160 + CGFloat(index / 3) * 626, gems: 8, coins: 0, scale: 44, power: 0.9)
            GameHaptics.impact(.medium)
            withAnimation(.spring(response: 0.3, dampingFraction: 0.45)) { bagged = booster }
            Task { try? await Task.sleep(for: .milliseconds(420)); withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { bagged = nil } }
        } label: {
            ZStack(alignment: .topLeading) {
                cream(530, 600, unit: unit)
                Image(booster.artName).resizable().scaledToFit().frame(width: 270 * unit, height: 254 * unit)
                    .shadow(color: Color(red: 0.30, green: 0.02, blue: 0.40).opacity(0.5), radius: 8 * unit, y: 8 * unit)
                    .overlay(alignment: .bottomTrailing) { Text("×\(Booster.packSize)").storyLettering(90 * unit) }
                    .scaleEffect(bagged == booster ? 1.25 : 1).rotationEffect(.degrees(bagged == booster ? 8 : 0))
                    .position(x: 265 * unit, y: 166 * unit)
                Text(booster.title).pageLabel(68 * unit).minimumScaleFactor(0.6).frame(width: 480 * unit).position(x: 265 * unit, y: 344 * unit)
                pill(430, 150, unit: unit) { price(booster.packCost, size: 82, unit: unit) }.saturation(affordable ? 1 : 0.35).position(x: 265 * unit, y: 484 * unit)
            }
            .frame(width: 530 * unit, height: 600 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("\(Booster.packSize) \(booster.title) for \(booster.packCost) coins. \(booster.detail)")
        .accessibilityIdentifier("shop.booster.\(booster.rawValue)")
    }

    // MARK: Lives

    @ViewBuilder private func lifeOffers(_ grid: PageGrid) -> some View {
        let unit = grid.unit, elixir = product("lives.pack")
        offer(art: "CurrencyHeart", title: "Life Elixir", detail: "Five more lives", unit: unit) {
            Button { if let elixir { buy(elixir) } } label: { pill(480, 170, unit: unit) { money(elixir?.displayPrice, size: 84, unit: unit) }.contentShape(Capsule()) }
                .buttonStyle(StoryPressStyle()).disabled(elixir == nil).saturation(elixir == nil ? 0.3 : 1)
                .accessibilityLabel("Buy Life Elixir, \(elixir?.displayPrice ?? "Unavailable")")
        }
        .modifier(DealtIn(order: 0)).position(grid.point(924, 1_190))
        if RewardedAdAdapter.isConfigured { freeLife(unit).modifier(DealtIn(order: 1)).position(grid.point(924, 1_650)) }
        Image("NavFriends").resizable().scaledToFit().frame(width: 900 * unit).shadow(color: Color.purple.opacity(0.7), radius: 16, y: 6).offset(y: (breathing ? -8 : 8) * unit).position(grid.point(924, RewardedAdAdapter.isConfigured ? 2_310 : 2_010)).accessibilityHidden(true)
        Text("Lives come back by themselves, too.").font(StoryFont.label(68 * unit)).foregroundStyle(.white).position(grid.point(924, RewardedAdAdapter.isConfigured ? 2_770 : 2_500))
        #if DEBUG
        Text("Development uses Google test ads. Replace test IDs before release.")
            .font(.system(size: 9)).foregroundStyle(.white.opacity(0.7)).position(grid.point(924, 2_850))
        #endif
    }

    private func freeLife(_ unit: CGFloat) -> some View {
        offer(art: "ShopTabGift", title: "One free life", detail: rewardedAds.isReady() ? "Watch a short ad" : "No ad to show just now", unit: unit) {
            Button { rewardedAds.showRewardedAd { Task { @MainActor in game.grantRewardedLife() } } } label: {
                pill(480, 170, unit: unit) { Text("Watch").storyLettering(84 * unit, rim: Self.leaf) }.contentShape(Capsule())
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
            Image(art).resizable().scaledToFit().frame(width: 270 * unit, height: 270 * unit).shadow(color: .black.opacity(0.3), radius: 5, y: 5).scaleEffect(breathing ? 1.06 : 0.97)
            VStack(alignment: .leading, spacing: 4 * unit) {
                Text(title).pageLabel(96 * unit).minimumScaleFactor(0.7)
                Text(detail).pageLabel(62 * unit).minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
            trade()
        }
        .padding(.horizontal, 60 * unit)
        .frame(width: 1_640 * unit, height: 420 * unit)
        .background { cream(1_640, 420, unit: unit) }
    }

    // MARK: Bundles

    @ViewBuilder private func passes(_ grid: PageGrid) -> some View {
        let unit = grid.unit, plans = store.products.filter { $0.id.contains("premium") }
        ZStack(alignment: .topLeading) {
            Image("ShopHeroCard").resizable().shadow(color: Color.pink.opacity(breathing ? 0.6 : 0.25), radius: breathing ? 14 : 6)
            Image("FXRays").resizable().frame(width: 800 * unit, height: 800 * unit).blendMode(.plusLighter).opacity(0.45).rotationEffect(.degrees(breathing ? 12 : -12)).position(x: 440 * unit, y: 410 * unit)
            Image("RoyalCrown").resizable().scaledToFit().frame(width: 640 * unit).shadow(color: .black.opacity(0.4), radius: 9, y: 7).offset(y: (breathing ? -9 : 9) * unit).position(x: 452 * unit, y: 420 * unit)
            VStack(spacing: 22 * unit) {
                Text("Royal Pass").pageTitle(142 * unit).slanted(142 * unit)
                if store.isPremium {
                    Label("Active", systemImage: "checkmark.seal.fill").font(StoryFont.title(84 * unit)).foregroundStyle(StoryPalette.gold)
                } else {
                    Text("Play longer, earn more, every single day.").storyLettering(66 * unit).lineLimit(2).multilineTextAlignment(.center)
                }
            }
            .frame(width: 800 * unit).position(x: 1_206 * unit, y: 415 * unit)
        }
        .frame(width: 1_704 * unit, height: 850 * unit).modifier(DealtIn(order: 0)).position(grid.point(924, 1_380))
        perk("CurrencyHeart", "8 lives", "instead of 5", unit: unit).modifier(DealtIn(order: 1)).position(grid.point(504, 1_945))
        perk("CurrencyCoin", "Double coins", "in every daily treasure", unit: unit).modifier(DealtIn(order: 2)).position(grid.point(1_344, 1_945))
        if store.isPremium, let link = LegalLinks.manageSubscription {
            Button { openURL(link) } label: {
                pill(900, 190, unit: unit) { Text("Manage Pass").storyLettering(92 * unit, rim: Self.leaf) }.contentShape(Capsule())
            }
            .buttonStyle(StoryPressStyle()).accessibilityIdentifier("shop.pass.manage").position(grid.point(924, 2_215))
        }
        if !store.isPremium {
            HStack(alignment: .bottom, spacing: 40 * unit) {
                if plans.isEmpty {
                    plan(nil, name: "Royal Pass", term: "", unit: unit) {}
                } else {
                    ForEach(plans) { product in plan(product.displayPrice, name: product.displayName, term: product.id.hasSuffix("yearly") ? "a year" : "a month", unit: unit) { buy(product) } }
                }
            }
            .position(grid.point(924, 2_215))
        }
        packCard(Self.royalChest, size: CGSize(width: 1_700, height: 420), at: CGPoint(x: 924, y: 2_590), unit: unit).modifier(DealtIn(order: 3)).position(grid.point(924, 2_590))
    }

    private func plan(_ price: String?, name: String, term: String, unit: CGFloat, action: @escaping () -> Void) -> some View {
        VStack(spacing: 2 * unit) {
            Text(name).pageTitle(70 * unit).minimumScaleFactor(0.6)
            Button(action: action) { pill(760, 172, unit: unit) { money(price.map { "\($0) \(term)" }, size: 84, unit: unit) }.contentShape(Capsule()) }
                .buttonStyle(StoryPressStyle()).disabled(price == nil).saturation(price == nil ? 0.3 : 1)
                .accessibilityLabel("Subscribe to \(name), \(price.map { "\($0) \(term)" } ?? "Unavailable")")
        }
    }

    private func perk(_ art: String, _ title: String, _ detail: String, unit: CGFloat) -> some View {
        HStack(spacing: 28 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 160 * unit, height: 160 * unit).scaleEffect(breathing ? 1.05 : 0.97)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).pageLabel(84 * unit)
                Text(detail).pageLabel(56 * unit).minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 48 * unit)
        .frame(width: 810 * unit, height: 214 * unit)
        .background { cream(810, 214, unit: unit) }
        .accessibilityElement(children: .combine)
    }

    private func product(_ suffix: String) -> Product? { store.products.first { $0.id.hasSuffix(suffix) } }
    private func buy(_ product: Product) { Task { await store.purchase(product) } }
}

/// The evening grove the stall stands in, with fireflies drifting through it.
private struct ShopGrove: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color(red: 0.35, green: 0.22, blue: 0.42)
            GeometryReader { geometry in
                Image("ShopGrove").resizable().scaledToFill().frame(width: geometry.size.width, height: geometry.size.height).clipped()
            }
            LinearGradient(colors: [.clear, StoryPalette.night.opacity(0.55)], startPoint: UnitPoint(x: 0.5, y: 0.82), endPoint: .bottom)
            AtlasAmbientParticleField(tint: Color(red: 1, green: 0.80, blue: 0.46), realmNumber: 4,
                                      reducedMotion: reduceMotion || ProcessInfo.processInfo.arguments.contains("--uitesting"))
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

private extension View {
    /// Leans the letters like a painted sign. `size` is the height of the lettering.
    func slanted(_ size: CGFloat) -> some View { transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.16, d: 1, tx: size * 0.10, ty: 0)) }
}
