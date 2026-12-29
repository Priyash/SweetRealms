import StoreKit
import StoreKitTest
import XCTest
@testable import SweetRealms

/// Buys everything in Apple's own test shop on the simulator. No account and no money is involved.
@MainActor
final class PurchaseTests: XCTestCase {
    private var shop: SKTestSession!
    private var defaults: UserDefaults!
    private static let prefix = "com.priyash.sweetrealms."

    override func setUp() async throws {
        let file = try XCTUnwrap(Bundle(for: PurchaseTests.self).url(forResource: "SweetRealms", withExtension: "storekit"), "the test shop is part of the tests")
        shop = try SKTestSession(contentsOf: file)
        shop.resetToDefaultState()
        shop.disableDialogs = true
        shop.clearTransactions()
        defaults = UserDefaults(suiteName: "purchase.tests")
        defaults.removePersistentDomain(forName: "purchase.tests")
    }

    override func tearDown() async throws {
        shop.clearTransactions()
        shop = nil
    }

    private func till() async throws -> StoreManager {
        let store = StoreManager(defaults: defaults, isListening: false)
        for _ in 0..<10 where store.products.count < StoreManager.productIDs.count {
            await store.loadProducts()
            if store.products.isEmpty { try await Task.sleep(for: .milliseconds(500)) }
        }
        // On iOS 26.3 to 26.5 and on iOS 27 Apple's test shop stays empty when the tests are started from the command line (FB22237318).
        // There they are skipped, which is not a pass: CI runs them on iOS 26.2, where an empty shop is a failure.
        try XCTSkipIf(store.products.isEmpty && ProcessInfo.processInfo.environment["TEST_SHOP_MUST_OPEN"] != "1", "Apple's test shop is empty on this version of iOS")
        XCTAssertEqual(Set(store.products.map(\.id)), Set(StoreManager.productIDs), "everything the shop shows can be bought")
        return store
    }

    private func product(_ name: String, in store: StoreManager) throws -> Product { try XCTUnwrap(store.products.first { $0.id == Self.prefix + name }) }

    /// Apple's test shop answers a moment later.
    private func eventually(_ store: StoreManager, _ isTrue: () -> Bool) async throws -> Bool {
        for _ in 0..<40 {
            await store.refresh()
            if isTrue() { return true }
            try await Task.sleep(for: .milliseconds(250))
        }
        return false
    }

    func testCoinsAndDiamondsArePaidOutOnce() async throws {
        let store = try await till(), game = GameSession(defaults: defaults, startsLifeTimer: false), coins = game.coins, diamonds = game.diamonds
        await store.purchase(try product("coins.small", in: store))
        await store.purchase(try product("diamonds.chest", in: store))
        XCTAssertEqual(store.pendingGrants.count, 2)
        XCTAssertEqual(store.counter, .open)
        XCTAssertFalse(store.isPurchasing)
        defer { XCTAssertEqual(Set(game.mail.receipts.map(\.words)), ["10,000 coins arrived.", "500 diamonds arrived."]) }
        for _ in 0..<2 {
            for grant in store.pendingGrants { game.applyPurchaseGrant(transactionID: grant.transactionID, coins: grant.coins, lives: grant.lives, diamonds: grant.diamonds, hammers: grant.hammers, endlessHours: grant.endlessHours) }
        }
        XCTAssertEqual(game.coins, coins + 10_000)
        XCTAssertEqual(game.diamonds, diamonds + 500)
        store.pendingGrants.forEach { store.consumeGrant(transactionID: $0.transactionID) }
        let later = StoreManager(defaults: defaults, isListening: false)
        await later.refresh()
        XCTAssertTrue(later.pendingGrants.isEmpty, "a purchase is delivered once")
    }

    func testAPurchaseSurvivesAClosedApp() async throws {
        let store = try await till()
        await store.purchase(try product("bundle.value", in: store))
        // The app is closed before anything was handed over.
        let reopened = StoreManager(defaults: defaults, isListening: false)
        let grant = try XCTUnwrap(reopened.pendingGrants.first)
        XCTAssertEqual(grant.diamonds, ValueBundle.diamonds)
        XCTAssertEqual(grant.hammers, ValueBundle.hammers)
        XCTAssertEqual(grant.endlessHours, ValueBundle.endlessHours)
    }

    func testThePassBeginsAndEnds() async throws {
        let store = try await till()
        XCTAssertFalse(store.isPremium)
        await store.purchase(try product("premium.monthly", in: store))
        XCTAssertTrue(store.isPremium)
        try shop.expireSubscription(productIdentifier: Self.prefix + "premium.monthly")
        let hasEnded = try await eventually(store) { !store.isPremium }
        XCTAssertTrue(hasEnded, "a pass that has run out is no longer active")
    }

    func testARefundedPassEnds() async throws {
        let store = try await till()
        await store.purchase(try product("premium.yearly", in: store))
        XCTAssertTrue(store.isPremium)
        let bought = try XCTUnwrap(shop.allTransactions().first { $0.productIdentifier == Self.prefix + "premium.yearly" })
        try shop.refundTransaction(identifier: bought.identifier)
        let hasEnded = try await eventually(store) { !store.isPremium }
        XCTAssertTrue(hasEnded)
    }

    func testAskingAParentWaitsAndPaysAfterTheYes() async throws {
        shop.askToBuyEnabled = true
        let store = try await till()
        await store.purchase(try product("lives.pack", in: store))
        XCTAssertTrue(store.pendingGrants.isEmpty, "nothing is given before the parent agrees")
        XCTAssertTrue(store.message?.hasPrefix("Waiting for approval") == true)
        let asked = try XCTUnwrap(shop.allTransactions().first)
        try shop.approveAskToBuyTransaction(identifier: asked.identifier)
        let hasArrived = try await eventually(store) { store.pendingGrants.first?.lives == 5 }
        XCTAssertTrue(hasArrived)
    }

    /// When Apple's shop fails, the player reads what happened, nothing is handed out and the next try works.
    func testAFailedPurchaseSaysWhyAndCanBeTriedAgain() async throws {
        let store = try await till(), pack = try product("coins.small", in: store)
        try await shop.setSimulatedError(.generic(.networkError(URLError(.notConnectedToInternet))), forAPI: .purchase)
        let failed = await store.purchase(pack)
        XCTAssertFalse(failed)
        XCTAssertNotNil(store.message)
        XCTAssertTrue(store.pendingGrants.isEmpty)
        XCTAssertFalse(store.isPurchasing, "the buttons are free again")
        // Apple's test shop goes on failing after the error is taken back; only a reset ends it.
        try await shop.setSimulatedError(nil, forAPI: .purchase)
        shop.resetToDefaultState()
        shop.disableDialogs = true
        store.message = nil
        var bought = await store.purchase(pack)
        for _ in 0..<5 where !bought {
            try await Task.sleep(for: .seconds(1))
            bought = await store.purchase(pack)
        }
        XCTAssertTrue(bought, store.message ?? "no message")
        XCTAssertEqual(store.pendingGrants.first?.coins, 10_000)
    }

    func testFreeTrialsAreSpokenOfPlainly() {
        XCTAssertEqual(StoreManager.trialText(count: 1, unit: .week), "First week free")
        XCTAssertEqual(StoreManager.trialText(count: 3, unit: .day), "First 3 days free")
    }
}
