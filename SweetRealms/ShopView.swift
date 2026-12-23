import StoreKit
import SwiftUI

/// The market stall. Every card is a real App Store product or a real in-game
/// action; prices always come from StoreKit.
struct ShopView: View {
    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var game: GameSession
    @EnvironmentObject private var consentManager: ConsentManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var rewardedAds = RewardedAdAdapter()
    @State private var glowing = false

    private struct CoinPack: Identifiable {
        let name: String
        let id: String
        let coins: Int
        let art: String
    }

    private let coinPacks = [
        CoinPack(name: "Pocket of Stardust", id: "coins.small", coins: 500, art: "ShopCoinPile"),
        CoinPack(name: "Chest of Crystals", id: "coins.medium", coins: 1_400, art: "ShopGemChest"),
        CoinPack(name: "Royal Treasure Vault", id: "coins.large", coins: 3_500, art: "ShopRoyalChest")
    ]

    private var isUITesting: Bool { ProcessInfo.processInfo.arguments.contains("--uitesting") }

    var body: some View {
        ZStack {
            FantasyBackdrop(realm: "World" + AtlasRealm.containing(level: game.level).artName)
            StoryPalette.night.opacity(0.42).ignoresSafeArea()
            AtlasAmbientParticleField(tint: Color(red: 1, green: 0.80, blue: 0.46), realmNumber: 4,
                                      reducedMotion: reduceMotion || isUITesting)
                .ignoresSafeArea()
            VStack(spacing: 10) {
                header
                ScrollView {
                    VStack(spacing: 14) {
                        royalPass
                        HStack(alignment: .top, spacing: 9) {
                            ForEach(coinPacks) { pack in coinCard(pack) }
                        }
                        lifeElixir
                        rewardedLife
                        Button("Restore purchases") { Task { await store.restore() } }
                            .font(.system(.footnote, design: .rounded).bold())
                            .foregroundStyle(.white)
                            .frame(minHeight: 44)
                        Text("Purchases are processed securely by Apple. Prices and availability are supplied by the App Store.")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.72))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: 520)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 22)
                }
                .scrollIndicators(.hidden)
            }
            .padding(.top, 12)
        }
        .task { await store.loadProducts() }
        .onAppear {
            guard !reduceMotion, !isUITesting else { return }
            withAnimation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true)) { glowing = true }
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
    }

    private var header: some View {
        HStack(spacing: 8) {
            StoryCurrencyPill(icon: "CurrencyCoin", value: "\(game.coins)")
                .accessibilityLabel("\(game.coins) coins")
            Spacer(minLength: 0)
            Text("Shop")
                .storyLettering(25)
                .padding(.horizontal, 26)
                .frame(height: 46)
                .background { Image("StoryButtonPurple").resizable().accessibilityHidden(true) }
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            StoryCurrencyPill(icon: "CurrencyHeart", value: "\(game.lives)")
                .accessibilityLabel("\(game.lives) lives")
            AssetCloseButton(label: "Done", identifier: "shop.done") { dismiss() }
        }
        .padding(.horizontal, 14)
    }

    private var royalPass: some View {
        let passes = store.products.filter { $0.id.contains("premium") }
        return HStack(spacing: 6) {
            Image("ShopHeroChest")
                .resizable()
                .scaledToFit()
                .frame(width: 142)
                .scaleEffect(glowing ? 1.03 : 1)
                .shadow(color: Color(red: 1, green: 0.62, blue: 0.95).opacity(glowing ? 0.85 : 0.35), radius: glowing ? 20 : 8)
                .accessibilityHidden(true)
            VStack(spacing: 7) {
                Text("Royal Pass").storyLettering(23).lineLimit(1).minimumScaleFactor(0.7)
                Text("A higher life cap and daily treasure bonuses.")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                if store.isPremium {
                    Label("Active", systemImage: "checkmark.seal.fill")
                        .font(.system(.headline, design: .rounded))
                        .foregroundStyle(StoryPalette.gold)
                } else if passes.isEmpty {
                    PriceButton(price: nil, label: "Buy Royal Pass") {}
                } else {
                    ForEach(passes) { product in
                        VStack(spacing: 2) {
                            if passes.count > 1 {
                                Text(product.displayName)
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                            }
                            PriceButton(price: product.displayPrice, label: "Buy \(product.displayName)") { buy(product) }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(12)
        .background {
            RoundedRectangle(cornerRadius: 24)
                .fill(RadialGradient(colors: [Color(red: 0.93, green: 0.58, blue: 1), Color(red: 0.52, green: 0.24, blue: 0.86)],
                                     center: .leading, startRadius: 20, endRadius: 330))
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(StoryPalette.gold, lineWidth: 4))
                .shadow(color: .black.opacity(0.35), radius: 9, y: 6)
        }
    }

    private func coinCard(_ pack: CoinPack) -> some View {
        let product = store.products.first { $0.id.hasSuffix(pack.id) }
        return VStack(spacing: 6) {
            Image(pack.art).resizable().scaledToFit().frame(height: 68).accessibilityHidden(true)
            Text(pack.name)
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundStyle(StoryPalette.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2, reservesSpace: true)
                .minimumScaleFactor(0.8)
            HStack(spacing: 3) {
                Image("CurrencyCoin").resizable().scaledToFit().frame(width: 19, height: 19)
                Text(pack.coins.formatted())
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundStyle(StoryPalette.ink)
            }
            PriceButton(price: product?.displayPrice, label: "Buy \(pack.name), \(pack.coins) coins") {
                if let product { buy(product) }
            }
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity)
        .background(StoryRowSurface())
    }

    private var lifeElixir: some View {
        let product = store.products.first { $0.id.hasSuffix("lives.pack") }
        return HStack(spacing: 11) {
            Image("CurrencyHeart").resizable().scaledToFit().frame(width: 46, height: 46).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Life Elixir").font(.system(size: 17, weight: .heavy, design: .rounded))
                Text("Restore up to five lives").font(.system(size: 13, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(StoryPalette.ink)
            Spacer(minLength: 4)
            PriceButton(price: product?.displayPrice, label: "Buy Life Elixir") {
                if let product { buy(product) }
            }
            .frame(width: 118)
        }
        .padding(11)
        .background(StoryRowSurface())
    }

    private var rewardedLife: some View {
        VStack(spacing: 5) {
            StoryButton(title: "Watch an ad for 1 life", icon: "RewardChest", identifier: "shop.rewardedLife") {
                rewardedAds.showRewardedAd { Task { @MainActor in game.grantRewardedLife() } }
            }
            .disabled(!rewardedAds.isReady())
            .opacity(rewardedAds.isReady() ? 1 : 0.55)
            #if DEBUG
            Text("Development uses Google test ads. Replace test IDs before release.")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.7))
            #endif
        }
    }

    private func buy(_ product: Product) {
        Task { await store.purchase(product) }
    }
}

private struct PriceButton: View {
    let price: String?
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(price ?? "Unavailable")
                .storyLettering(14, rim: Color(red: 0.10, green: 0.34, blue: 0.05))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background { Image("StoryButtonGreen").resizable().accessibilityHidden(true) }
                .contentShape(Capsule())
        }
        .buttonStyle(StoryPressStyle())
        .disabled(price == nil)
        .saturation(price == nil ? 0.25 : 1)
        .accessibilityLabel("\(label), \(price ?? "Unavailable")")
    }
}
