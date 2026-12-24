import StoreKit
import SwiftUI

/// The market stall from the approved painting. Every card is a real App Store
/// product or a real in-game trade; money prices always come from StoreKit.
struct ShopView: View {
    enum Tab: String, CaseIterable, Identifiable {
        case featured, lives, boosters, pass
        var id: String { rawValue }
        var title: String { rawValue.capitalized }
    }

    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var game: GameSession
    @EnvironmentObject private var consentManager: ConsentManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var rewardedAds = RewardedAdAdapter()
    @State private var tab: Tab
    @State private var bagged: Booster?
    @State private var bundleBagged = false
    @State private var refusals = 0
    @State private var note: String?
    @State private var glinting = false

    init(opensAt tab: Tab = .featured) { _tab = State(initialValue: tab) }

    /// Lives and coins are counted on Home. The stall only sells.
    var body: some View {
        ZStack {
            PageBackdrop(level: game.level, dim: 0.46)
            VStack(spacing: 0) {
                PaintedPage(painting: .stall, title: "Shop", closeLabel: "Done", closeIdentifier: "shop.done", onClose: { dismiss() }) { grid in
                    ForEach(Array(Tab.allCases.enumerated()), id: \.element) { index, item in
                        tabButton(item, unit: grid.unit).position(grid.point(296 + CGFloat(index) * 419, 556))
                    }
                    Group {
                        switch tab {
                        case .featured: featured(grid)
                        case .lives: lifeOffers(grid)
                        case .boosters: boosters(grid)
                        case .pass: passes(grid)
                        }
                    }
                }
                .overlay(alignment: .bottom) {
                    if let note {
                        Text(note).storyLettering(16, color: StoryPalette.gold).padding(.horizontal, 20).frame(height: 40)
                            .background { Image("DockPlate").resizable() }
                            .transition(AnyTransition.move(edge: .bottom).combined(with: .opacity))
                            .accessibilityIdentifier("shop.note")
                    }
                }
                Button("Restore purchases") { Task { await store.restore() } }
                    .font(StoryFont.label(17))
                    .foregroundStyle(.white)
                    .frame(minHeight: 44)
                Text("Purchases are processed securely by Apple. Prices and availability are supplied by the App Store.")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.78))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 8)
            }
        }
        .task { await store.loadProducts() }
        .task(id: refusals) {
            guard refusals > 0 else { return }
            try? await Task.sleep(for: .seconds(2.2))
            withAnimation { note = nil }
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
            guard !CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) else { return }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) { glinting = true }
        }
    }

    /// Balances are not on show here, so a refusal has to say what is missing.
    private func refuse(_ cost: Int) {
        GameHaptics.impact(.light)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { note = game.coins < cost ? "You need \(cost - game.coins) more coins" : "Your bag is full" }
        refusals += 1
    }

    private func tabButton(_ item: Tab, unit: CGFloat) -> some View {
        let isOn = tab == item
        return Button { withAnimation(.spring(response: 0.32, dampingFraction: 0.7)) { tab = item } } label: {
            ZStack {
                Image(isOn ? "ShopTabOn" : "ShopTabOff").resizable()
                if isOn { Text(item.title).pageLabel(82 * unit) } else { Text(item.title).pageTitle(76 * unit) }
            }
            .frame(width: 408 * unit, height: 158 * unit)
            .scaleEffect(isOn ? 1.05 : 1)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("shop.tab.\(item.rawValue)")
    }

    // MARK: Featured

    @ViewBuilder private func featured(_ grid: PageGrid) -> some View {
        let unit = grid.unit
        Button {
            guard game.buyValueBundle() else { refuse(Booster.bundleCost); return }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.45)) { bundleBagged = true }
            Task { try? await Task.sleep(for: .milliseconds(480)); withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { bundleBagged = false } }
        } label: {
            ZStack(alignment: .topLeading) {
                Image("StallHero").resizable().shadow(color: Color.pink.opacity(glinting ? 0.6 : 0.25), radius: glinting ? 14 : 6)
                Image("FXSpark").resizable().frame(width: 190 * unit, height: 190 * unit).blendMode(.plusLighter)
                    .scaleEffect(glinting ? 1 : 0.2).rotationEffect(.degrees(glinting ? 60 : 0)).position(x: 520 * unit, y: 330 * unit)
                Text("Value Bundle").pageTitle(124 * unit).position(x: 1_230 * unit, y: 144 * unit)
                Text("Best Deal!").storyLettering(84 * unit, rim: Color(red: 0.55, green: 0.03, blue: 0.10)).position(x: 1_228 * unit, y: 312 * unit)
                HStack(spacing: 24 * unit) {
                    ForEach(Booster.bundle) { booster in
                        Image(booster.artName).resizable().scaledToFit().frame(width: 220 * unit, height: 220 * unit)
                            .shadow(color: .black.opacity(0.35), radius: 4, y: 3)
                            .overlay(alignment: .bottomTrailing) { Text("×\(Booster.packSize)").storyLettering(84 * unit, color: StoryPalette.gold) }
                            .scaleEffect(bundleBagged ? 1.3 : 1)
                    }
                }
                .position(x: 1_252 * unit, y: 540 * unit)
                price(Booster.bundleCost, size: 96, unit: unit).position(x: 1_014 * unit, y: 812 * unit)
            }
            .frame(width: 1_736 * unit, height: 992 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Value Bundle: three each of Hammer, Blast Bomb and Twin Rockets for \(Booster.bundleCost) coins")
        .accessibilityIdentifier("shop.bundle")
        .position(grid.point(932, 1_208))
        coinCard("Pocket of Stardust", id: "coins.small", coins: 500, art: "StallCoins", unit: unit).position(grid.point(356, 2_165))
        coinCard("Chest of Crystals", id: "coins.medium", coins: 1_400, art: "StallGems", unit: unit).position(grid.point(928, 2_165))
        coinCard("Royal Vault", id: "coins.large", coins: 3_500, art: "StallRoyal", unit: unit).position(grid.point(1_499, 2_165))
    }

    private func price(_ coins: Int, size: CGFloat, unit: CGFloat) -> some View {
        HStack(spacing: 12 * unit) {
            Image("CurrencyCoin").resizable().scaledToFit().frame(width: size * 1.05 * unit, height: size * 1.05 * unit)
            Text("\(coins)").storyLettering(size * unit, rim: Color(red: 0.10, green: 0.34, blue: 0.05)).lineLimit(1)
        }
    }

    /// One real App Store coin pack. The whole card is the button; its price comes from StoreKit.
    private func coinCard(_ name: String, id: String, coins: Int, art: String, unit: CGFloat) -> some View {
        let item = product(id)
        return Button { if let item { buy(item) } } label: {
            ZStack(alignment: .topLeading) {
                Image(art).resizable().shadow(color: .black.opacity(0.35), radius: 5, y: 3)
                Text(name).pageLabel(62 * unit).minimumScaleFactor(0.6).frame(width: 480 * unit).position(x: 280 * unit, y: 430 * unit)
                HStack(spacing: 10 * unit) {
                    Image("CurrencyCoin").resizable().scaledToFit().frame(width: 92 * unit, height: 92 * unit)
                    Text(coins.formatted()).pageLabel(104 * unit)
                }
                .position(x: 280 * unit, y: 546 * unit)
                Text(item?.displayPrice ?? "Unavailable")
                    .storyLettering((item == nil ? 58 : 80) * unit, rim: Color(red: 0.10, green: 0.34, blue: 0.05)).lineLimit(1).minimumScaleFactor(0.6)
                    .frame(width: 400 * unit).position(x: 282 * unit, y: 722 * unit)
            }
            .frame(width: 560 * unit, height: 866 * unit)
            .saturation(item == nil ? 0.55 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .disabled(item == nil)
        .accessibilityLabel("Buy \(name), \(coins) coins, \(item?.displayPrice ?? "Unavailable")")
        .accessibilityIdentifier("shop.\(id)")
    }

    // MARK: Royal Pass

    @ViewBuilder private func passes(_ grid: PageGrid) -> some View {
        let unit = grid.unit
        let plans = store.products.filter { $0.id.contains("premium") }
        ZStack {
            Image("ShopHero").resizable()
            VStack(spacing: 16 * unit) {
                Text("Royal Pass").pageTitle(104 * unit)
                if store.isPremium {
                    Label("Active", systemImage: "checkmark.seal.fill").font(StoryFont.title(70 * unit)).foregroundStyle(StoryPalette.gold)
                } else {
                    Text("Play longer, earn more, every single day.").pageLabel(56 * unit).lineLimit(2).multilineTextAlignment(.center)
                }
            }
            .frame(width: 720 * unit)
            .position(x: 1_000 * unit, y: 288 * unit)
        }
        .frame(width: 1_402 * unit, height: 577 * unit)
        .scaleEffect(1.13)
        .position(grid.point(924, 1_056))
        perk("CurrencyHeart", "8 lives", "instead of 5", unit: unit).position(grid.point(536, 1_590))
        perk("CurrencyCoin", "100 coins", "daily, instead of 50", unit: unit).position(grid.point(1_312, 1_590))
        if !store.isPremium {
            if plans.isEmpty {
                PriceButton(price: nil, label: "Buy Royal Pass", unit: unit) {}.frame(width: 760 * unit).position(grid.point(924, 2_090))
            } else {
                HStack(alignment: .bottom, spacing: 40 * unit) {
                    ForEach(plans) { product in
                        VStack(spacing: 10 * unit) {
                            Text(product.displayName).pageTitle(54 * unit).minimumScaleFactor(0.6)
                            PriceButton(price: product.displayPrice, label: "Buy \(product.displayName)", unit: unit) { buy(product) }
                        }
                    }
                }
                .frame(width: 1_340 * unit)
                .position(grid.point(924, 2_070))
            }
        }
    }

    private func perk(_ art: String, _ title: String, _ detail: String, unit: CGFloat) -> some View {
        HStack(spacing: 24 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 150 * unit, height: 150 * unit)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).pageLabel(76 * unit)
                Text(detail).pageLabel(50 * unit).minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 44 * unit)
        .frame(width: 750 * unit, height: 290 * unit)
        .background { Image("ShopCardWide").resizable() }
        .accessibilityElement(children: .combine)
    }

    // MARK: Boosters

    private func boosters(_ grid: PageGrid) -> some View {
        ForEach(Array(Booster.allCases.enumerated()), id: \.element) { index, booster in
            boosterCard(booster, unit: grid.unit)
                .position(grid.point(370 + CGFloat(index % 3) * 554, 1_000 + CGFloat(index / 3) * 626))
        }
    }

    private func boosterCard(_ booster: Booster, unit: CGFloat) -> some View {
        let affordable = game.coins >= booster.packCost
        return Button {
            guard game.buyPack(of: booster) else { refuse(booster.packCost); return }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.45)) { bagged = booster }
            Task { try? await Task.sleep(for: .milliseconds(420)); withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { bagged = nil } }
        } label: {
            ZStack(alignment: .topLeading) {
                Image("StallCardBlank").resizable().shadow(color: .black.opacity(0.35), radius: 5, y: 3)
                Image(booster.artName).resizable().scaledToFit().frame(width: 270 * unit, height: 262 * unit)
                    .shadow(color: Color(red: 0.30, green: 0.02, blue: 0.40).opacity(0.5), radius: 8 * unit, y: 8 * unit)
                    .overlay(alignment: .bottomTrailing) { Text("×\(Booster.packSize)").storyLettering(88 * unit, color: StoryPalette.gold) }
                    .scaleEffect(bagged == booster ? 1.25 : 1).rotationEffect(.degrees(bagged == booster ? 8 : 0))
                    .position(x: 270 * unit, y: 176 * unit)
                Text(booster.title).pageLabel(66 * unit).minimumScaleFactor(0.6).frame(width: 470 * unit).position(x: 270 * unit, y: 356 * unit)
                price(booster.packCost, size: 80, unit: unit).position(x: 272 * unit, y: 478 * unit)
            }
            .frame(width: 540 * unit, height: 602 * unit)
            .saturation(affordable ? 1 : 0.6)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("\(Booster.packSize) \(booster.title) for \(booster.packCost) coins. \(booster.detail)")
        .accessibilityIdentifier("shop.booster.\(booster.rawValue)")
    }

    // MARK: Lives

    @ViewBuilder private func lifeOffers(_ grid: PageGrid) -> some View {
        let unit = grid.unit, elixir = product("lives.pack")
        offer(art: "CurrencyHeart", title: "Life Elixir", detail: "Fills up to five lives", unit: unit) {
            PriceButton(price: elixir?.displayPrice, label: "Buy Life Elixir", unit: unit) { if let elixir { buy(elixir) } }
        }
        .position(grid.point(924, 920))
        offer(art: "BoosterGift", title: "One free life", detail: "Watch a short ad", unit: unit) {
            Button { rewardedAds.showRewardedAd { Task { @MainActor in game.grantRewardedLife() } } } label: {
                Text("Watch").storyLettering(70 * unit, rim: Color(red: 0.10, green: 0.34, blue: 0.05))
                    .frame(maxWidth: .infinity).frame(height: 150 * unit)
                    .background { PaintedPill(art: "MenuPillGreen") }
                    .frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(StoryPressStyle())
            .disabled(!rewardedAds.isReady() || game.lives >= game.maxLives)
            .saturation(rewardedAds.isReady() && game.lives < game.maxLives ? 1 : 0.25)
            .accessibilityLabel("Watch an ad for 1 life")
            .accessibilityIdentifier("shop.rewardedLife")
        }
        .position(grid.point(924, 1_360))
        Image("NavFriends").resizable().scaledToFit().frame(width: 760 * unit).shadow(color: Color.purple.opacity(0.6), radius: 14, y: 6).position(grid.point(924, 1_990)).accessibilityHidden(true)
        Text("Lives come back by themselves, too.").font(StoryFont.label(64 * unit)).foregroundStyle(.white).position(grid.point(924, 2_430))
        #if DEBUG
        Text("Development uses Google test ads. Replace test IDs before release.")
            .font(.system(size: 9)).foregroundStyle(.white.opacity(0.7)).position(grid.point(924, 2_520))
        #endif
    }

    private func offer<Trade: View>(art: String, title: String, detail: String, unit: CGFloat, @ViewBuilder trade: () -> Trade) -> some View {
        HStack(spacing: 30 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 230 * unit, height: 230 * unit)
            VStack(alignment: .leading, spacing: 4 * unit) {
                Text(title).pageLabel(84 * unit).minimumScaleFactor(0.7)
                Text(detail).pageLabel(54 * unit).minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
            trade().frame(width: 440 * unit)
        }
        .padding(.horizontal, 52 * unit)
        .frame(width: 1_590 * unit, height: 390 * unit)
        .background { Image("ShopCardWide").resizable() }
    }

    private func product(_ suffix: String) -> Product? { store.products.first { $0.id.hasSuffix(suffix) } }

    private func buy(_ product: Product) {
        Task { await store.purchase(product) }
    }
}

private struct PriceButton: View {
    let price: String?
    let label: String
    let unit: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(price ?? "Unavailable")
                .storyLettering((price == nil ? 56 : 78) * unit, rim: Color(red: 0.10, green: 0.34, blue: 0.05))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 40 * unit)
                .frame(maxWidth: .infinity)
                .frame(height: 150 * unit)
                .background { PaintedPill(art: "MenuPillGreen") }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .disabled(price == nil)
        .saturation(price == nil ? 0.25 : 1)
        .accessibilityLabel("\(label), \(price ?? "Unavailable")")
    }
}
