import Foundation
import StoreKit
import Combine
import GoogleMobileAds
import UIKit

@MainActor
final class StoreManager: ObservableObject {
    @Published private(set) var products: [Product] = []
    @Published private(set) var purchasedProductIDs = Set<String>()
    @Published var message: String?
    @Published private(set) var coinGrant = 0
    @Published private(set) var lifeGrant = 0

    static let productIDs: [String] = [
        "com.priyash.sweetrealms.coins.small",
        "com.priyash.sweetrealms.coins.medium",
        "com.priyash.sweetrealms.coins.large",
        "com.priyash.sweetrealms.lives.pack",
        "com.priyash.sweetrealms.premium.monthly",
        "com.priyash.sweetrealms.premium.yearly"
    ]

    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task { await observeTransactions() }
        Task { await refreshEntitlements(); await loadProducts() }
    }

    deinit { updatesTask?.cancel() }

    func loadProducts() async {
        do { products = try await Product.products(for: Self.productIDs).sorted { $0.price < $1.price } }
        catch { message = "The shop is taking a little nap. Please try again." }
    }

    func purchase(_ product: Product) async {
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try verified(verification)
                process(transaction)
                await transaction.finish()
                await refreshEntitlements()
                message = "Purchase complete. Thank you for supporting Sweet Realms!"
            case .pending: message = "Your purchase is pending approval."
            case .userCancelled: break
            @unknown default: message = "Purchase could not be completed."
            }
        } catch { message = "Purchase failed. Please try again." }
    }

    func restore() async {
        do { try await AppStore.sync(); await refreshEntitlements(); message = "Your purchases have been restored." }
        catch { message = "We couldn't restore purchases right now." }
    }

    var isPremium: Bool {
        purchasedProductIDs.contains("com.priyash.sweetrealms.premium.monthly")
        || purchasedProductIDs.contains("com.priyash.sweetrealms.premium.yearly")
    }

    func consumeCoinGrant() { coinGrant = 0 }
    func consumeLifeGrant() { lifeGrant = 0 }

    private func process(_ transaction: Transaction) {
        let key = "sr.processed.transaction.\(transaction.id)"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        let amount: Int
        switch transaction.productID {
        case "com.priyash.sweetrealms.coins.small": amount = 500
        case "com.priyash.sweetrealms.coins.medium": amount = 1400
        case "com.priyash.sweetrealms.coins.large": amount = 3500
        case "com.priyash.sweetrealms.lives.pack": lifeGrant += 5; amount = 0
        default: amount = 0
        }
        if amount > 0 { coinGrant += amount }
        UserDefaults.standard.set(true, forKey: key)
    }

    private func refreshEntitlements() async {
        var active = Set<String>()
        for await result in Transaction.currentEntitlements {
            if let transaction = try? verified(result), Self.productIDs.contains(transaction.productID) {
                active.insert(transaction.productID)
            }
        }
        purchasedProductIDs = active
    }

    private func observeTransactions() async {
        for await update in Transaction.updates {
            guard let transaction = try? verified(update) else { continue }
            process(transaction)
            await transaction.finish()
            await refreshEntitlements()
        }
    }

    private func verified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let safe): return safe
        case .unverified: throw StoreError.failedVerification
        }
    }

    private enum StoreError: Error { case failedVerification }
}

@MainActor
protocol RewardedAdProviding {
    func isReady() -> Bool
    func showRewardedAd(onReward: @escaping () -> Void)
}

@MainActor
final class RewardedAdAdapter: NSObject, ObservableObject, RewardedAdProviding, FullScreenContentDelegate {
    @Published private(set) var isLoaded = false
    private var rewardedAd: RewardedAd?
    private var rewardHandler: (() -> Void)?
    private static let testAdUnitID = "ca-app-pub-3940256099942544/1712485313"

    override init() {
        super.init()
        Task { _ = await MobileAds.shared.start(); await loadAd() }
    }

    func isReady() -> Bool { isLoaded }

    func loadAd() async {
        do {
            let ad = try await RewardedAd.load(with: Self.testAdUnitID, request: Request())
            ad.fullScreenContentDelegate = self
            rewardedAd = ad
            isLoaded = true
        } catch {
            rewardedAd = nil
            isLoaded = false
        }
    }

    func showRewardedAd(onReward: @escaping () -> Void) {
        guard let ad = rewardedAd, let presenter = topViewController() else { return }
        rewardHandler = onReward
        isLoaded = false
        ad.present(from: presenter) { [weak self] in
            self?.rewardHandler?()
            self?.rewardHandler = nil
        }
    }

    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        rewardedAd = nil
        rewardHandler = nil
        Task { await loadAd() }
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        rewardedAd = nil
        rewardHandler = nil
        Task { await loadAd() }
    }

    private func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        var controller = scene?.windows.first(where: \.isKeyWindow)?.rootViewController
        while let presented = controller?.presentedViewController { controller = presented }
        return controller
    }
}
