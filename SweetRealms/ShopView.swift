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
            case .featured: return "WinStar"
            case .lives: return "CurrencyHeart"
            case .boosters: return "BoosterRockets"
            case .bundles: return "PageGift"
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
            PageBackdrop(level: game.level, dim: 0.30)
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
                stage.burst(x: 500, y: 1_330, gems: 6, coins: 2, scale: 52, power: 0.74, film: .amethyst)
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
        stage.glints = [CGPoint(x: 330, y: 230), CGPoint(x: 430, y: 200), CGPoint(x: 420, y: 1_290), CGPoint(x: 620, y: 1_350), CGPoint(x: 360, y: 2_190), CGPoint(x: 930, y: 2_170), CGPoint(x: 1_480, y: 2_180)]
        stage.fit(size, unit: unit, width: Self.art.width, height: Self.art.height, shelf: 2_990, origin: origin)
    }

    @ViewBuilder private func shelves(_ grid: PageGrid) -> some View {
        let unit = grid.unit
        ZStack(alignment: .topLeading) {
            Image("ShopStall").resizable().frame(width: Self.art.width * unit, height: Self.art.height * unit).shadow(color: .black.opacity(0.45), radius: 16, y: 10).accessibilityHidden(true)
            Image("ShopBanner").resizable().scaledToFit().frame(width: 1_110 * unit).shadow(color: .black.opacity(0.4), radius: 6, y: 5).position(grid.point(924, 432)).accessibilityHidden(true)
            ArcLettering(text: "Shop", size: 180 * unit, rise: 12 * unit, isCalm: isCalm).accessibilityLabel("Shop").accessibilityAddTraits(.isHeader).position(grid.point(924, 408))
            StoryCurrencyPill(icon: "CurrencyCoin", value: game.coins.formatted()).scaleEffect(1.08).position(grid.point(1_240, 116))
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
        let shape = RoundedRectangle(cornerRadius: 62 * unit, style: .continuous)
        let paper = LinearGradient(colors: [Color(red: 1, green: 0.985, blue: 0.90), Color(red: 1, green: 0.94, blue: 0.82), Color(red: 1, green: 0.84, blue: 0.69)], startPoint: .top, endPoint: .bottom)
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

    @ViewBuilder private func featured(_ grid: PageGrid) -> some View {
        valueBundle(grid.unit).modifier(DealtIn(order: 0)).position(grid.point(924, 1_452))
        ForEach(Array(Self.packs.enumerated()), id: \.element.id) { index, pack in
            coinCard(pack, column: index, unit: grid.unit).modifier(DealtIn(order: index + 1)).position(grid.point(370 + CGFloat(index) * 554, 2_412))
        }
    }

    private struct Pack: Identifiable { let id: String; let name: String; let coins: Int; let art: String }
    private static let packs = [Pack(id: "coins.small", name: "Pile of Coins", coins: 500, art: "ShopCoins"), Pack(id: "coins.medium", name: "Gem Chest", coins: 1_400, art: "ShopGems"),
                                Pack(id: "coins.large", name: "Royal Chest", coins: 3_500, art: "ShopRoyal")]

    private func valueBundle(_ unit: CGFloat) -> some View {
        Button {
            guard game.buyValueBundle() else { refuse(Booster.bundleCost); return }
            GameHaptics.impact(.heavy)
            stage.burst(x: 520, y: 1_330, gems: 18, coins: 8, scale: 54, power: 1.12)
            withAnimation(.spring(response: 0.18, dampingFraction: 0.4)) { hop = true }
            Task { try? await Task.sleep(for: .milliseconds(200)); withAnimation(.spring(response: 0.5, dampingFraction: 0.35)) { hop = false } }
        } label: {
            ZStack(alignment: .topLeading) {
                Image("ShopHeroCard").resizable().shadow(color: Color.pink.opacity(breathing ? 0.65 : 0.25), radius: breathing ? 15 : 6)
                Image("FXRays").resizable().frame(width: 940 * unit, height: 940 * unit).blendMode(.plusLighter).opacity(0.7).rotationEffect(.degrees(breathing ? 12 : -12)).position(x: 470 * unit, y: 470 * unit)
                Image("ShopBigChest").resizable().scaledToFit().frame(width: 830 * unit).shadow(color: Color(red: 0.16, green: 0.02, blue: 0.30).opacity(0.6), radius: 9, y: 7)
                    .scaleEffect(x: hop ? 0.95 : 1, y: hop ? 1.09 : 1, anchor: .bottom).offset(y: hop ? -34 * unit : 0).position(x: 446 * unit, y: 506 * unit)
                bundleWords(unit)
            }
            .frame(width: 1_704 * unit, height: 988 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Value Bundle: three each of Hammer, Blast Bomb and Twin Rockets for \(Booster.bundleCost) coins")
        .accessibilityIdentifier("shop.bundle")
    }

    private func bundleWords(_ unit: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Text("Value Bundle").pageTitle(128 * unit).position(x: 1_214 * unit, y: 156 * unit)
            Image("ShopDealRibbon").resizable().scaledToFit().frame(width: 700 * unit).shadow(color: .black.opacity(0.35), radius: 4, y: 3).position(x: 1_214 * unit, y: 318 * unit)
            Text("Best Deal!").storyLettering(82 * unit, rim: Color(red: 0.48, green: 0.02, blue: 0.08)).position(x: 1_214 * unit, y: 300 * unit)
            HStack(spacing: 26 * unit) {
                ForEach(Array(Booster.bundle.enumerated()), id: \.element) { index, booster in
                    Image(booster.artName).resizable().scaledToFit().frame(width: 216 * unit, height: 216 * unit).shadow(color: .black.opacity(0.4), radius: 5, y: 4)
                        .overlay(alignment: .bottomTrailing) { Text("×\(Booster.packSize)").storyLettering(90 * unit) }
                        .offset(y: (breathing == index.isMultiple(of: 2) ? -9 : 9) * unit)
                }
            }
            .position(x: 1_232 * unit, y: 546 * unit)
            pill(760, 214, unit: unit) { price(Booster.bundleCost, size: 116, unit: unit) }.scaleEffect(breathing ? 1.035 : 1).position(x: 1_196 * unit, y: 818 * unit)
        }
    }

    /// One real App Store coin pack. The whole card is the button; its price comes from StoreKit.
    private func coinCard(_ pack: Pack, column: Int, unit: CGFloat) -> some View {
        let item = product(pack.id)
        return Button {
            stage.burst(x: 370 + CGFloat(column) * 554, y: 2_200, gems: column == 0 ? 0 : 5, coins: column == 1 ? 3 : 7, scale: 44, power: 0.8, film: column == 1 ? .amethyst : nil)
            if let item { buy(item) }
        } label: {
            ZStack(alignment: .topLeading) {
                cream(530, 822, unit: unit)
                Image(pack.art).resizable().scaledToFit().frame(width: 460 * unit, height: 370 * unit).shadow(color: Color(red: 0.40, green: 0.16, blue: 0.05).opacity(0.5), radius: 6, y: 6)
                    .offset(y: (breathing == column.isMultiple(of: 2) ? -7 : 7) * unit).position(x: 265 * unit, y: 214 * unit)
                Text(pack.name).pageLabel(74 * unit).minimumScaleFactor(0.6).frame(width: 480 * unit).position(x: 265 * unit, y: 458 * unit)
                HStack(spacing: 12 * unit) {
                    Image("CurrencyCoin").resizable().scaledToFit().frame(width: 96 * unit, height: 96 * unit)
                    Text(pack.coins.formatted()).pageLabel(104 * unit)
                }
                .position(x: 265 * unit, y: 566 * unit)
                pill(448, 156, unit: unit) { money(item?.displayPrice, size: 80, unit: unit) }.position(x: 265 * unit, y: 704 * unit)
            }
            .frame(width: 530 * unit, height: 822 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .disabled(item == nil)
        .accessibilityLabel("Buy \(pack.name), \(pack.coins) coins, \(item?.displayPrice ?? "Unavailable")")
        .accessibilityIdentifier("shop.\(pack.id)")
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
        Image("NavFriends").resizable().scaledToFit().frame(width: 740 * unit).shadow(color: Color.purple.opacity(0.7), radius: 16, y: 6).offset(y: (breathing ? -8 : 8) * unit).position(grid.point(924, 2_270)).accessibilityHidden(true)
        Text("Lives come back by themselves, too.").font(StoryFont.label(68 * unit)).foregroundStyle(.white).position(grid.point(924, 2_690))
        #if DEBUG
        Text("Development uses Google test ads. Replace test IDs before release.")
            .font(.system(size: 9)).foregroundStyle(.white.opacity(0.7)).position(grid.point(924, 2_780))
        #endif
    }

    private func freeLife(_ unit: CGFloat) -> some View {
        offer(art: "PageGift", title: "One free life", detail: rewardedAds.isReady() ? "Watch a short ad" : "No ad to show just now", unit: unit) {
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
            Image("FXRays").resizable().frame(width: 860 * unit, height: 860 * unit).blendMode(.plusLighter).opacity(0.7).rotationEffect(.degrees(breathing ? 12 : -12)).position(x: 440 * unit, y: 480 * unit)
            Image("ShopRoyal").resizable().scaledToFit().frame(width: 700 * unit).shadow(color: .black.opacity(0.4), radius: 9, y: 7).offset(y: (breathing ? -9 : 9) * unit).position(x: 440 * unit, y: 490 * unit)
            VStack(spacing: 22 * unit) {
                Text("Royal Pass").pageTitle(142 * unit)
                if store.isPremium {
                    Label("Active", systemImage: "checkmark.seal.fill").font(StoryFont.title(84 * unit)).foregroundStyle(StoryPalette.gold)
                } else {
                    Text("Play longer, earn more, every single day.").storyLettering(66 * unit).lineLimit(2).multilineTextAlignment(.center)
                }
            }
            .frame(width: 800 * unit).position(x: 1_206 * unit, y: 480 * unit)
        }
        .frame(width: 1_704 * unit, height: 988 * unit).modifier(DealtIn(order: 0)).position(grid.point(924, 1_452))
        perk("CurrencyHeart", "8 lives", "instead of 5", unit: unit).modifier(DealtIn(order: 1)).position(grid.point(504, 2_130))
        perk("CurrencyCoin", "Double coins", "in every daily treasure", unit: unit).modifier(DealtIn(order: 2)).position(grid.point(1_344, 2_130))
        if store.isPremium, let link = LegalLinks.manageSubscription {
            Button { openURL(link) } label: {
                pill(900, 210, unit: unit) { Text("Manage Pass").storyLettering(92 * unit, rim: Self.leaf) }.contentShape(Capsule())
            }
            .buttonStyle(StoryPressStyle()).accessibilityIdentifier("shop.pass.manage").position(grid.point(924, 2_560))
        }
        if !store.isPremium {
            HStack(alignment: .bottom, spacing: 40 * unit) {
                if plans.isEmpty {
                    plan(nil, name: "Royal Pass", term: "", unit: unit) {}
                } else {
                    ForEach(plans) { product in plan(product.displayPrice, name: product.displayName, term: product.id.hasSuffix("yearly") ? "a year" : "a month", unit: unit) { buy(product) } }
                }
            }
            .position(grid.point(924, 2_560))
        }
    }

    private func plan(_ price: String?, name: String, term: String, unit: CGFloat, action: @escaping () -> Void) -> some View {
        VStack(spacing: 10 * unit) {
            Text(name).pageTitle(70 * unit).minimumScaleFactor(0.6)
            Button(action: action) { pill(760, 210, unit: unit) { money(price.map { "\($0) \(term)" }, size: 92, unit: unit) }.contentShape(Capsule()) }
                .buttonStyle(StoryPressStyle()).disabled(price == nil).saturation(price == nil ? 0.3 : 1)
                .accessibilityLabel("Subscribe to \(name), \(price.map { "\($0) \(term)" } ?? "Unavailable")")
        }
    }

    private func perk(_ art: String, _ title: String, _ detail: String, unit: CGFloat) -> some View {
        HStack(spacing: 28 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 180 * unit, height: 180 * unit).scaleEffect(breathing ? 1.05 : 0.97)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).pageLabel(90 * unit)
                Text(detail).pageLabel(56 * unit).minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 48 * unit)
        .frame(width: 800 * unit, height: 300 * unit)
        .background { cream(800, 300, unit: unit) }
        .accessibilityElement(children: .combine)
    }

    private func product(_ suffix: String) -> Product? { store.products.first { $0.id.hasSuffix(suffix) } }
    private func buy(_ product: Product) { Task { await store.purchase(product) } }
}
