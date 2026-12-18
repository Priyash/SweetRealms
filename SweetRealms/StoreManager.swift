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

    private struct PurchaseGrant: Codable {
        let coins: Int
        let lives: Int
    }

    private struct PurchaseGrantLedger: Codable {
        var grantsByTransaction: [String: PurchaseGrant] = [:]
        var consumedTransactionIDs: Set<String> = []
    }

    private static let grantLedgerKey = "sr.purchaseGrantLedger.v1"
    private var grantLedger: PurchaseGrantLedger
    private var updatesTask: Task<Void, Never>?

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.grantLedgerKey),
           let ledger = try? JSONDecoder().decode(PurchaseGrantLedger.self, from: data) {
            grantLedger = ledger
        } else {
            grantLedger = PurchaseGrantLedger()
        }
        let pending = grantLedger.grantsByTransaction.filter { !grantLedger.consumedTransactionIDs.contains($0.key) }
        coinGrant = pending.values.reduce(0) { $0 + $1.coins }
        lifeGrant = pending.values.reduce(0) { $0 + $1.lives }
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

    func consumeCoinGrant() {
        markPendingGrantsConsumed(where: { $0.coins > 0 })
        coinGrant = 0
    }

    func consumeLifeGrant() {
        markPendingGrantsConsumed(where: { $0.lives > 0 })
        lifeGrant = 0
    }

    /// Persist transaction identity and its unclaimed grant together so a relaunch
    /// can replay a verified purchase that has not yet been delivered to the game session.
    private func process(_ transaction: Transaction) {
        let key = String(transaction.id)
        guard grantLedger.grantsByTransaction[key] == nil else { return }

        let grant: PurchaseGrant
        switch transaction.productID {
        case "com.priyash.sweetrealms.coins.small": grant = PurchaseGrant(coins: 500, lives: 0)
        case "com.priyash.sweetrealms.coins.medium": grant = PurchaseGrant(coins: 1400, lives: 0)
        case "com.priyash.sweetrealms.coins.large": grant = PurchaseGrant(coins: 3500, lives: 0)
        case "com.priyash.sweetrealms.lives.pack": grant = PurchaseGrant(coins: 0, lives: 5)
        default: grant = PurchaseGrant(coins: 0, lives: 0)
        }

        grantLedger.grantsByTransaction[key] = grant
        persistGrantLedger()
        refreshPendingGrants()
    }

    private func markPendingGrantsConsumed(where predicate: (PurchaseGrant) -> Bool) {
        for (transactionID, grant) in grantLedger.grantsByTransaction
        where !grantLedger.consumedTransactionIDs.contains(transactionID) && predicate(grant) {
            grantLedger.consumedTransactionIDs.insert(transactionID)
        }
        persistGrantLedger()
    }

    private func refreshPendingGrants() {
        let pending = grantLedger.grantsByTransaction.filter {
            !grantLedger.consumedTransactionIDs.contains($0.key)
        }
        coinGrant = pending.values.reduce(0) { $0 + $1.coins }
        lifeGrant = pending.values.reduce(0) { $0 + $1.lives }
    }

    private func persistGrantLedger() {
        guard let data = try? JSONEncoder().encode(grantLedger) else {
            assertionFailure("Unable to encode verified purchase grant ledger")
            return
        }
        UserDefaults.standard.set(data, forKey: Self.grantLedgerKey)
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

    private static let testApplicationID = "ca-app-pub-3940256099942544~1458002511"

    private static var configuredAdUnitID: String? {
        #if DEBUG
        return testAdUnitID
        #else
        guard let applicationID = Bundle.main.object(forInfoDictionaryKey: "GADApplicationIdentifier") as? String,
              !applicationID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              applicationID != testApplicationID,
              let configured = Bundle.main.object(forInfoDictionaryKey: "SweetRealmsRewardedAdUnitID") as? String,
              !configured.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              configured != testAdUnitID else {
            return nil
        }
        return configured
        #endif
    }

    override init() {
        super.init()
        // Do not initialize the ads SDK in Release unless a real publisher
        // rewarded-unit ID has been supplied. Debug continues to use Google's
        // official test unit; missing production configuration fails closed.
        guard Self.configuredAdUnitID != nil else { return }
        Task { _ = await MobileAds.shared.start(); await loadAd() }
    }

    func isReady() -> Bool { isLoaded }

    func loadAd() async {
        guard let adUnitID = Self.configuredAdUnitID else {
            rewardedAd = nil
            isLoaded = false
            return
        }
        do {
            let ad = try await RewardedAd.load(with: adUnitID, request: Request())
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
