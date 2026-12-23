import StoreKit
import SwiftUI

/// The market stall from the approved painting. Every card is a real App Store
/// product or a real in-game trade; money prices always come from StoreKit.
struct ShopView: View {
    enum Tab: String, CaseIterable, Identifiable {
        case pass, coins, boosters, lives
        var id: String { rawValue }
        var title: String { self == .pass ? "Pass" : rawValue.capitalized }
        var art: String {
            switch self {
            case .pass: return "ShopRoyalChest"
            case .coins: return "ShopCoinPile"
            case .boosters: return "BoosterBlast"
            case .lives: return "CurrencyHeart"
            }
        }
    }

    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var game: GameSession
    @EnvironmentObject private var consentManager: ConsentManager
    @Environment(\.dismiss) private var dismiss
    @StateObject private var rewardedAds = RewardedAdAdapter()
    @State private var tab: Tab
    @State private var bagged: Booster?

    init(opensAt tab: Tab = .coins) { _tab = State(initialValue: tab) }

    var body: some View {
        ZStack {
            PageBackdrop(level: game.level, dim: 0.46)
            VStack(spacing: 2) {
                HStack(spacing: 12) {
                    StoryCurrencyPill(icon: "CurrencyCoin", value: "\(game.coins)").accessibilityLabel("\(game.coins) coins")
                        .accessibilityIdentifier("shop.balance")
                    StoryCurrencyPill(icon: "CurrencyHeart", value: "\(game.lives)").accessibilityLabel("\(game.lives) lives")
                }
                .padding(.top, 12)
                PaintedPage(painting: .shop, title: "Shop", closeLabel: "Done", closeIdentifier: "shop.done", onClose: { dismiss() }) { grid in
                    ForEach(Array(Tab.allCases.enumerated()), id: \.element) { index, item in
                        tabButton(item, unit: grid.unit).position(grid.point(323 + CGFloat(index) * 345, 772))
                    }
                    Group {
                        switch tab {
                        case .pass: passes(grid)
                        case .coins: coinPacks(grid)
                        case .boosters: boosters(grid)
                        case .lives: lifeOffers(grid)
                        }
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
    }

    private func tabButton(_ item: Tab, unit: CGFloat) -> some View {
        let isOn = tab == item
        return Button { withAnimation(.spring(response: 0.32, dampingFraction: 0.7)) { tab = item } } label: {
            ZStack {
                Image(isOn ? "ShopTabOn" : "ShopTabOff").resizable()
                if isOn { Text(item.title).pageLabel(66 * unit).offset(y: 24 * unit) } else { Text(item.title).pageTitle(60 * unit).offset(y: 24 * unit) }
                Image(item.art).resizable().scaledToFit().frame(width: 142 * unit, height: 142 * unit)
                    .shadow(color: .black.opacity(0.4), radius: 5 * unit, y: 5 * unit)
                    .scaleEffect(isOn ? 1.14 : 1)
                    .offset(y: -84 * unit)
            }
            .frame(width: 332 * unit, height: 180 * unit)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("shop.tab.\(item.rawValue)")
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
        .position(grid.point(850, 1_196))
        perk("CurrencyHeart", "8 lives", "instead of 5", unit: unit).position(grid.point(492, 1_650))
        perk("CurrencyCoin", "100 coins", "daily, instead of 50", unit: unit).position(grid.point(1_208, 1_650))
        if !store.isPremium {
            if plans.isEmpty {
                PriceButton(price: nil, label: "Buy Royal Pass", unit: unit) {}.frame(width: 760 * unit).position(grid.point(850, 1_990))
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
                .position(grid.point(850, 1_980))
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
        .frame(width: 690 * unit, height: 270 * unit)
        .background { Image("ShopCardWide").resizable() }
        .accessibilityElement(children: .combine)
    }

    // MARK: Coins

    @ViewBuilder private func coinPacks(_ grid: PageGrid) -> some View {
        let unit = grid.unit
        coinCard("Pocket of Stardust", id: "coins.small", coins: 500, art: "ShopCardCoins", unit: unit).position(grid.point(496, 1_238))
        coinCard("Chest of Crystals", id: "coins.medium", coins: 1_400, art: "ShopCardChest", unit: unit).position(grid.point(1_204, 1_238))
        let vault = product("coins.large")
        HStack(spacing: 30 * unit) {
            Image("ShopRoyalChest").resizable().scaledToFit().frame(width: 370 * unit, height: 330 * unit)
            VStack(spacing: 14 * unit) {
                Text("Royal Treasure Vault").pageLabel(70 * unit).minimumScaleFactor(0.7)
                amount(3_500, unit: unit)
                PriceButton(price: vault?.displayPrice, label: "Buy Royal Treasure Vault, 3500 coins", unit: unit) { if let vault { buy(vault) } }
                    .frame(width: 560 * unit)
            }
        }
        .padding(.horizontal, 40 * unit)
        .frame(width: 1_402 * unit, height: 470 * unit)
        .background { Image("ShopCardWide").resizable() }
        .position(grid.point(850, 1_850))
    }

    private func coinCard(_ name: String, id: String, coins: Int, art: String, unit: CGFloat) -> some View {
        let item = product(id)
        return VStack(spacing: 12 * unit) {
            Spacer(minLength: 270 * unit)
            Text(name).pageLabel(62 * unit).minimumScaleFactor(0.7)
            amount(coins, unit: unit)
            PriceButton(price: item?.displayPrice, label: "Buy \(name), \(coins) coins", unit: unit) { if let item { buy(item) } }
                .frame(width: 520 * unit)
        }
        .padding(.bottom, 40 * unit)
        .padding(.horizontal, 30 * unit)
        .frame(width: 690 * unit, height: 716 * unit)
        .background { Image(art).resizable() }
    }

    private func amount(_ coins: Int, unit: CGFloat) -> some View {
        HStack(spacing: 12 * unit) {
            Image("CurrencyCoin").resizable().scaledToFit().frame(width: 84 * unit, height: 84 * unit)
            Text(coins.formatted()).pageLabel(90 * unit)
        }
    }

    // MARK: Boosters

    private func boosters(_ grid: PageGrid) -> some View {
        ForEach(Array(Booster.allCases.enumerated()), id: \.element) { index, booster in
            boosterCard(booster, unit: grid.unit)
                .position(grid.point(index.isMultiple(of: 2) ? 496 : 1_204, 1_046 + CGFloat(index / 2) * 314))
        }
    }

    private func boosterCard(_ booster: Booster, unit: CGFloat) -> some View {
        let owned = game.stock(of: booster), affordable = game.coins >= booster.packCost
        return Button {
            guard game.buyPack(of: booster) else { return }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.45)) { bagged = booster }
            Task { try? await Task.sleep(for: .milliseconds(420)); withAnimation { bagged = nil } }
        } label: {
            HStack(spacing: 14 * unit) {
                Image(booster.artName).resizable().scaledToFit().frame(width: 212 * unit, height: 212 * unit)
                    .shadow(color: Color(red: 0.30, green: 0.02, blue: 0.40).opacity(0.5), radius: 8 * unit, y: 8 * unit)
                    .scaleEffect(bagged == booster ? 1.22 : 1)
                    .overlay(alignment: .bottomTrailing) { Text("×\(Booster.packSize)").storyLettering(70 * unit, color: StoryPalette.gold) }
                VStack(spacing: 8 * unit) {
                    Text(booster.title).pageLabel(56 * unit).minimumScaleFactor(0.6)
                    Text(owned > 0 ? "You have \(owned)" : "None in your bag").pageLabel(42 * unit).minimumScaleFactor(0.7)
                    HStack(spacing: 10 * unit) {
                        Image("CurrencyCoin").resizable().scaledToFit().frame(width: 66 * unit, height: 66 * unit)
                        Text("\(booster.packCost)").storyLettering(62 * unit, rim: Color(red: 0.10, green: 0.34, blue: 0.05))
                    }
                    .frame(width: 360 * unit, height: 112 * unit)
                    .background { PaintedPill(art: "MenuPillGreen") }
                    .saturation(affordable ? 1 : 0.2)
                }
            }
            .padding(.horizontal, 26 * unit)
            .frame(width: 690 * unit, height: 296 * unit)
            .background { Image("ShopCardWide").resizable() }
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .disabled(!affordable)
        .accessibilityLabel("\(Booster.packSize) \(booster.title) for \(booster.packCost) coins. \(booster.detail)")
        .accessibilityValue("You have \(owned)")
        .accessibilityIdentifier("shop.booster.\(booster.rawValue)")
    }

    // MARK: Lives

    @ViewBuilder private func lifeOffers(_ grid: PageGrid) -> some View {
        let unit = grid.unit, elixir = product("lives.pack")
        VStack(spacing: 10 * unit) {
            HStack(spacing: 14 * unit) {
                ForEach(0..<game.maxLives, id: \.self) { index in
                    Image("CurrencyHeart").resizable().scaledToFit().frame(width: 128 * unit)
                        .saturation(index < game.lives ? 1 : 0).opacity(index < game.lives ? 1 : 0.35)
                }
            }
            Text(game.lives >= game.maxLives ? "All your lives are full" : "Next life in \((game.nextLifeSeconds + 59) / 60) min").pageTitle(66 * unit)
        }
        .frame(width: 1_402 * unit, height: 270 * unit)
        .position(grid.point(850, 1_050))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(game.lives) of \(game.maxLives) lives")
        offer(art: "CurrencyHeart", title: "Life Elixir", detail: "Fills up to five lives", unit: unit) {
            PriceButton(price: elixir?.displayPrice, label: "Buy Life Elixir", unit: unit) { if let elixir { buy(elixir) } }
        }
        .position(grid.point(850, 1_420))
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
        .position(grid.point(850, 1_830))
        #if DEBUG
        Text("Development uses Google test ads. Replace test IDs before release.")
            .font(.system(size: 9)).foregroundStyle(.white.opacity(0.7)).position(grid.point(850, 2_080))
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
        .frame(width: 1_402 * unit, height: 370 * unit)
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
