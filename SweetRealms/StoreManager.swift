import Foundation
import StoreKit
import Combine

@MainActor
final class StoreManager: ObservableObject {
    @Published private(set) var products: [Product] = []
    @Published private(set) var purchasedProductIDs = Set<String>()
    @Published var message: String?
    @Published private(set) var coinGrant = 0
    @Published private(set) var lifeGrant = 0

    static let productIDs: Set<String> = [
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

protocol RewardedAdProviding {
    func isReady() -> Bool
    func showRewardedAd(onReward: @escaping () -> Void)
}

// Connect Google Mobile Ads or another approved SDK here before enabling real ad delivery.
final class RewardedAdAdapter: RewardedAdProviding {
    func isReady() -> Bool { false }
    func showRewardedAd(onReward: @escaping () -> Void) { }
}
