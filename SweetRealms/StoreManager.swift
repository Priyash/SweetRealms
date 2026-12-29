import Foundation
import StoreKit
import Combine
import GoogleMobileAds
import UserMessagingPlatform
import UIKit

struct PendingPurchaseGrant: Identifiable, Equatable {
    let transactionID: String
    let coins: Int
    let lives: Int
    var diamonds = 0, hammers = 0, endlessHours = 0
    var id: String { transactionID }
}

@MainActor
final class StoreManager: ObservableObject {
    @Published private(set) var products: [Product] = []
    @Published private(set) var purchasedProductIDs = Set<String>()
    @Published var message: String?
    @Published private(set) var pendingGrants: [PendingPurchaseGrant] = []
    /// The product that is being bought right now. Its button waits, and no second order can start.
    @Published private(set) var buying: String?
    var isPurchasing: Bool { buying != nil }
    /// How the App Store answered. The rest of the shop works without it.
    enum Counter { case opening, open, closed }
    @Published private(set) var counter = Counter.opening
    /// "First week free" for passes that begin with a free trial, if Apple says this player may still have it.
    @Published private(set) var introTerms: [String: String] = [:]

    static let productIDs: [String] = [
        "com.priyash.sweetrealms.coins.small",
        "com.priyash.sweetrealms.diamonds.chest",
        "com.priyash.sweetrealms.diamonds.royal",
        "com.priyash.sweetrealms.bundle.value",
        "com.priyash.sweetrealms.lives.pack",
        "com.priyash.sweetrealms.premium.monthly",
        "com.priyash.sweetrealms.premium.yearly"
    ]

    private struct PurchaseGrant: Codable {
        var coins = 0, lives = 0
        var diamonds: Int?, hammers: Int?, endlessHours: Int?
    }

    private struct PurchaseGrantLedger: Codable {
        var grantsByTransaction: [String: PurchaseGrant] = [:]
        var consumedTransactionIDs: Set<String> = []
    }

    private static let grantLedgerKey = "sr.purchaseGrantLedger.v1"
    private var grantLedger: PurchaseGrantLedger
    private var updatesTask: Task<Void, Never>?

    private let defaults: UserDefaults

    /// `isListening` is off in tests, which ask for every step themselves.
    init(defaults: UserDefaults = .standard, isListening: Bool = true) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.grantLedgerKey),
           let ledger = try? JSONDecoder().decode(PurchaseGrantLedger.self, from: data) {
            grantLedger = ledger
        } else {
            grantLedger = PurchaseGrantLedger()
        }
        refreshPendingGrants()
        guard isListening else { return }
        updatesTask = Task { await observeTransactions() }
        Task {
            await deliverUnfinishedTransactions()
            await refreshEntitlements()
            await loadProducts()
        }
    }

    deinit { updatesTask?.cancel() }

    func loadProducts() async {
        // What is known stays on the shelves while it is asked for again.
        if products.isEmpty { counter = .opening }
        guard let found = try? await Product.products(for: Self.productIDs), !found.isEmpty else {
            counter = products.isEmpty ? .closed : .open
            return
        }
        products = found.sorted { $0.price < $1.price }
        counter = .open
        var terms: [String: String] = [:]
        for product in products {
            guard let pass = product.subscription, let intro = pass.introductoryOffer, intro.paymentMode == .freeTrial, await pass.isEligibleForIntroOffer else { continue }
            terms[product.id] = Self.trialText(count: intro.period.value * intro.periodCount, unit: intro.period.unit)
        }
        introTerms = terms
    }

    static func trialText(count: Int, unit: Product.SubscriptionPeriod.Unit) -> String {
        let name: String
        switch unit {
        case .day: name = "day"
        case .week: name = "week"
        case .month: name = "month"
        case .year: name = "year"
        @unknown default: return "Free at first"
        }
        return count == 1 ? "First \(name) free" : "First \(count) \(name)s free"
    }

    /// Back in the game after a while: a pass may have ended, been renewed or been bought on another iPhone.
    func refresh() async {
        await deliverUnfinishedTransactions()
        await refreshEntitlements()
        if products.isEmpty { await loadProducts() }
    }

    /// True when the goods are in the player's hands.
    @discardableResult
    func purchase(_ product: Product) async -> Bool {
        guard !isPurchasing else { return false }
        guard AppStore.canMakePayments else { message = "Purchases are switched off on this iPhone. Screen Time in iOS Settings can allow them."; return false }
        buying = product.id
        defer { buying = nil }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try verified(verification)
                process(transaction)
                await transaction.finish()
                await refreshEntitlements()
                message = product.subscription == nil ? "It is in your bag already, and the receipt is in your Inbox. Thank you!" : "Your Royal Pass is active. Thank you!"
                return true
            case .pending: message = "Waiting for approval. As soon as it comes, everything arrives by itself, with a letter in your Inbox."
            case .userCancelled: break
            @unknown default: message = "The purchase could not be completed."
            }
        } catch { message = Self.words(for: error) }
        return false
    }

    /// What went wrong, and what helps. Nobody should wonder whether he has paid.
    static func words(for error: Error) -> String {
        switch error {
        case StoreKitError.networkError: return "There is no connection to the App Store. If you were charged, your things arrive by themselves as soon as it is back."
        case StoreKitError.notAvailableInStorefront, Product.PurchaseError.productUnavailable: return "This is not sold in your country's App Store."
        case Product.PurchaseError.purchaseNotAllowed: return "Purchases are switched off on this iPhone. Screen Time in iOS Settings can allow them."
        case StoreError.failedVerification: return "Apple could not confirm this purchase, so nothing was handed out. Restore purchases tries again."
        default: return "The App Store did not finish this purchase. If you were charged, your things arrive by themselves."
        }
    }

    func restore() async {
        do {
            try await AppStore.sync()
            await deliverUnfinishedTransactions()
            await refreshEntitlements()
            message = isPremium
                ? "Your Royal Pass is active."
                : "No active Royal Pass was found for this Apple Account. Coins, diamonds and lives are delivered when you buy them, so there is nothing to restore."
        } catch StoreKitError.userCancelled {
        } catch { message = "We couldn't restore purchases right now." }
    }

    var isPremium: Bool {
        purchasedProductIDs.contains("com.priyash.sweetrealms.premium.monthly")
        || purchasedProductIDs.contains("com.priyash.sweetrealms.premium.yearly")
    }

    /// Mark one transaction delivered only after GameSession has atomically
    /// persisted its wallet balances and transaction receipt.
    func consumeGrant(transactionID: String) {
        guard grantLedger.grantsByTransaction[transactionID] != nil else { return }
        grantLedger.consumedTransactionIDs.insert(transactionID)
        persistGrantLedger()
        refreshPendingGrants()
    }

    /// Persist transaction identity and its unclaimed grant together so a relaunch
    /// can replay a verified purchase that has not yet been delivered to the game session.
    private func process(_ transaction: Transaction) {
        let key = String(transaction.id)
        guard transaction.revocationDate == nil else { withdraw(key); return }
        guard grantLedger.grantsByTransaction[key] == nil else { return }

        let grant: PurchaseGrant
        switch transaction.productID {
        case "com.priyash.sweetrealms.coins.small": grant = PurchaseGrant(coins: 10_000)
        case "com.priyash.sweetrealms.diamonds.chest": grant = PurchaseGrant(diamonds: 500)
        case "com.priyash.sweetrealms.diamonds.royal": grant = PurchaseGrant(diamonds: 1_500)
        case "com.priyash.sweetrealms.bundle.value": grant = PurchaseGrant(diamonds: ValueBundle.diamonds, hammers: ValueBundle.hammers, endlessHours: ValueBundle.endlessHours)
        case "com.priyash.sweetrealms.lives.pack": grant = PurchaseGrant(lives: 5)
        default: grant = PurchaseGrant()
        }

        grantLedger.grantsByTransaction[key] = grant
        persistGrantLedger()
        refreshPendingGrants()
    }

    /// Apple refunded this purchase. Anything not handed over yet is cancelled; what the player
    /// has already received stays, because spent coins cannot be taken back fairly on a device.
    private func withdraw(_ key: String) {
        guard !grantLedger.consumedTransactionIDs.contains(key) else { return }
        grantLedger.grantsByTransaction[key] = PurchaseGrant()
        grantLedger.consumedTransactionIDs.insert(key)
        persistGrantLedger()
        refreshPendingGrants()
    }

    /// Purchases that were paid for but interrupted before they were finished, for example by a crash.
    private func deliverUnfinishedTransactions() async {
        for await result in Transaction.unfinished {
            guard let transaction = try? verified(result) else { continue }
            process(transaction)
            await transaction.finish()
        }
    }

    private func refreshPendingGrants() {
        pendingGrants = grantLedger.grantsByTransaction
            .filter { !grantLedger.consumedTransactionIDs.contains($0.key) }
            .map { PendingPurchaseGrant(transactionID: $0.key, coins: $0.value.coins, lives: $0.value.lives, diamonds: $0.value.diamonds ?? 0,
                                        hammers: $0.value.hammers ?? 0, endlessHours: $0.value.endlessHours ?? 0) }
            .filter { $0.coins > 0 || $0.lives > 0 || $0.diamonds > 0 || $0.hammers > 0 || $0.endlessHours > 0 }
            .sorted { $0.transactionID < $1.transactionID }
    }

    private func persistGrantLedger() {
        guard let data = try? JSONEncoder().encode(grantLedger) else {
            assertionFailure("Unable to encode verified purchase grant ledger")
            return
        }
        defaults.set(data, forKey: Self.grantLedgerKey)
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
    private var hasStartedMobileAds = false
    private static let testAdUnitID = "ca-app-pub-3940256099942544/1712485313"
    private static var isRunningUITests: Bool {
        ProcessInfo.processInfo.arguments.contains("--uitesting")
    }

    private static var configuredAdUnitID: String? {
        #if DEBUG
        return testAdUnitID
        #else
        guard let unitID = Bundle.main.object(
            forInfoDictionaryKey: "SweetRealmsRewardedAdUnitID"
        ) as? String, !unitID.isEmpty else {
            return nil
        }
        return unitID
        #endif
    }

    override init() {
        super.init()
        // Consent must be gathered by ConsentManager before the SDK is started.
    }

    func isReady() -> Bool { isLoaded }

    /// False when this build has no ad unit of its own, so no offer is shown that could never be kept.
    static var isConfigured: Bool { configuredAdUnitID != nil }

    func startIfConsentAllowsAds() async {
        guard !Self.isRunningUITests,
              Self.configuredAdUnitID != nil,
              ConsentInformation.shared.canRequestAds else { return }
        if !hasStartedMobileAds {
            hasStartedMobileAds = true
            _ = await MobileAds.shared.start()
        }
        await loadAd()
    }

    func loadAd() async {
        guard !Self.isRunningUITests,
              let adUnitID = Self.configuredAdUnitID,
              ConsentInformation.shared.canRequestAds else {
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
        guard ConsentInformation.shared.canRequestAds,
              let ad = rewardedAd,
              let presenter = topViewController() else { return }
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
