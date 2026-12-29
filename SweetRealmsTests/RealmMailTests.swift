import GameCore
import XCTest
@testable import SweetRealms

/// Everything that is won or paid for arrives, and arrives once: whatever the clock says, however often somebody taps,
/// and whenever the app is closed.
@MainActor
final class RealmMailTests: XCTestCase {
    private final class Clock { var now = Date(timeIntervalSince1970: 2_000_000_000) }

    private func shelf(_ name: String) -> UserDefaults {
        let defaults = UserDefaults(suiteName: "mail.\(name)")!
        defaults.removePersistentDomain(forName: "mail.\(name)")
        return defaults
    }
    private func open(_ defaults: UserDefaults, _ clock: Clock) -> GameSession { GameSession(defaults: defaults, now: { clock.now }, startsLifeTimer: false) }

    /// Wins quick levels until an event of wins is complete.
    private func win(_ times: Int, in session: GameSession) {
        for _ in 0..<times {
            session.configureReadyToWinForUITesting(levelNumber: 1)
            guard let move = session.engine.legalMoves().first else { return XCTFail("The fixture must have a move") }
            session.swap(move.0, move.1)
        }
    }

    func testAPrizeNobodyCollectedInTimeComesWithALetter() throws {
        let defaults = shelf("late"), clock = Clock(), session = open(defaults, clock)
        win(6, in: session)
        XCTAssertEqual(session.events.first { $0.id == "treasure" }?.isComplete, true)
        clock.now += 8 * 86_400
        let later = open(defaults, clock)
        XCTAssertEqual(later.events.first { $0.id == "treasure" }?.progress, 0, "a new run has begun")
        let letter = try XCTUnwrap(later.mail.prizes.first { $0.id.hasPrefix("event.treasure") }, "the prize waits in the Inbox")
        let coins = later.coins, wands = later.stock(of: .wand)
        XCTAssertTrue(later.openLetter(letter.id))
        XCTAssertFalse(later.openLetter(letter.id), "a second tap finds nothing")
        XCTAssertEqual(later.coins, coins + 5_000)
        XCTAssertEqual(later.stock(of: .wand), wands + 1)
        XCTAssertFalse(open(defaults, clock).mail.prizes.contains { $0.id == letter.id })
    }

    func testAFinishedQuestOfYesterdayIsNotLost() throws {
        let defaults = shelf("quest"), clock = Clock(), session = open(defaults, clock)
        // Wins and jewels: at least one of the three goals of the day is done.
        for _ in 0..<400 where session.claimableChallengeCount == 0 {
            if session.status != .playing { session.configurePlayableTurnForUITesting(levelNumber: 1) }
            guard let move = session.engine.legalMoves().first else { session.configurePlayableTurnForUITesting(levelNumber: 1); continue }
            session.swap(move.0, move.1)
        }
        let won = session.dailyChallenges.filter { $0.isComplete }
        XCTAssertFalse(won.isEmpty)
        clock.now += 86_400
        session.keepTime()
        XCTAssertEqual(session.mail.prizes.filter { $0.id.hasPrefix("challenge.") }.map(\.coins).reduce(0, +), won.map(\.rewardCoins).reduce(0, +))
        XCTAssertFalse(session.dailyChallenges.contains { $0.isComplete })
        let coins = session.coins
        session.collectEverything()
        session.collectEverything()
        XCTAssertEqual(session.waitingRewardCount, 0)
        XCTAssertGreaterThanOrEqual(session.coins, coins + won.map(\.rewardCoins).reduce(0, +))
    }

    /// Setting the clock back must not pay again, and must not lock anybody out either.
    func testTheClockCannotPayTwiceNorKeepHeartsAway() {
        let defaults = shelf("clock"), clock = Clock(), session = open(defaults, clock)
        session.claimDailyReward()
        XCTAssertNotNil(session.spinLuckyWheel(landing: 0))
        win(6, in: session)
        XCTAssertTrue(session.claimEvent("treasure"))
        clock.now += 9 * 86_400
        session.keepTime()
        session.claimDailyReward()
        XCTAssertNotNil(session.spinLuckyWheel(landing: 0))
        let coins = session.coins
        clock.now -= 9 * 86_400
        let back = open(defaults, clock)
        XCTAssertFalse(back.canClaimDailyReward)
        XCTAssertFalse(back.canSpinWheel)
        back.claimDailyReward()
        XCTAssertNil(back.spinLuckyWheel(landing: 0))
        XCTAssertFalse(back.claimEvent("treasure"))
        XCTAssertEqual(back.events.first { $0.id == "treasure" }?.claimed, true)
        XCTAssertEqual(back.coins, coins)
        clock.now += 86_400
        back.keepTime()
        XCTAssertTrue(back.canClaimDailyReward, "an ordinary next day is an ordinary next day")
    }

    func testHeartsComeBackAfterTheClockWasSetBack() {
        let defaults = shelf("hearts"), clock = Clock()
        clock.now += 30 * 86_400
        defaults.set(2, forKey: "sr.lives")
        _ = open(defaults, clock)
        clock.now -= 30 * 86_400
        let session = open(defaults, clock), lives = session.lives
        XCTAssertLessThan(lives, session.maxLives)
        clock.now += 31 * 60
        session.keepTime()
        XCTAssertEqual(session.lives, lives + 1)
    }

    func testAnOpenPageSeesMidnight() {
        let clock = Clock(), session = open(shelf("midnight"), clock)
        session.claimDailyReward()
        XCTAssertNotNil(session.spinLuckyWheel(landing: 1))
        XCTAssertFalse(session.canClaimDailyReward)
        let shown = session.shownDay
        clock.now += 86_400
        session.keepTime()
        XCTAssertTrue(session.canClaimDailyReward)
        XCTAssertTrue(session.canSpinWheel)
        XCTAssertNotEqual(session.shownDay, shown, "the page is drawn again")
    }

    func testWhatWasPaidForFitsInAFullBagAndBringsAReceipt() throws {
        let defaults = shelf("bag"), clock = Clock(), session = open(defaults, clock)
        session.receive(BoosterGift(booster: .hammer, count: 99))
        session.addCoins(50_000)
        XCTAssertFalse(session.buyPack(of: .hammer), "the shop does not sell into a full bag")
        XCTAssertEqual(session.coins, 50_000)
        XCTAssertTrue(session.applyPurchaseGrant(transactionID: "77", coins: 0, lives: 0, diamonds: 750, hammers: 3, endlessHours: 3))
        XCTAssertFalse(session.applyPurchaseGrant(transactionID: "77", coins: 0, lives: 0, diamonds: 750, hammers: 3, endlessHours: 3))
        XCTAssertEqual(session.stock(of: .hammer), 102)
        XCTAssertEqual(session.mail.receipts.map(\.words), ["750 diamonds, 3 Hammers and 3 hours of endless lives arrived."])
        let waiting = session.waitingRewardCount
        XCTAssertEqual(session.inboxCount, waiting + 1)
        session.readLetters()
        XCTAssertEqual(session.inboxCount, waiting)
        let again = open(defaults, clock)
        XCTAssertEqual(again.stock(of: .hammer), 102)
        XCTAssertEqual(again.mail.receipts.first?.isRead, true)
        XCTAssertFalse(again.hasRoom(diamonds: GameSession.mostDiamonds))
        XCTAssertTrue(again.hasRoom(coins: 10_000, diamonds: 1_500))
    }

    func testTheMailboxKeepsPrizesAndTidiesReceipts() {
        var box = RealmMailbox()
        let start = Date(timeIntervalSince1970: 2_000_000_000)
        box.deliver(RealmLetter(id: "prize", kind: .prize, title: "", words: "", art: "", coins: 5, date: start))
        for order in 0..<30 { box.deliver(.receipt(order: "\(order)", coins: 1, diamonds: 0, lives: 0, hammers: 0, endlessHours: 0, date: start.addingTimeInterval(Double(order)))) }
        box.deliver(.receipt(order: "29", coins: 1, diamonds: 0, lives: 0, hammers: 0, endlessHours: 0, date: start))
        XCTAssertEqual(box.receipts.count, RealmMailbox.mostReceipts)
        XCTAssertEqual(box.receipts.first?.id, "order.29", "newest first")
        box.tidy(at: start.addingTimeInterval(400 * 86_400))
        XCTAssertEqual(box.letters.map(\.id), ["prize"], "a prize never runs out")
        XCTAssertNil(box.take("order.1"))
        XCTAssertEqual(box.receipts.count, 0)
        XCTAssertEqual(RealmLetter(id: "", kind: .prize, title: "", words: "", art: "", date: start).age(at: start.addingTimeInterval(5 * 86_400)), "5 days ago")
    }

    func testANewPhoneDoesNotOpenTheSameChestsAgain() {
        let clock = Clock(), old = open(shelf("old"), clock), new = open(shelf("new"), clock)
        old.absorb(PlayerBackup(highestLevel: 31, stars: Dictionary(uniqueKeysWithValues: (1...30).map { ($0, 3) })))
        XCTAssertEqual(old.starChestsWaiting, 4)
        while old.starChestsWaiting > 1 { old.openStarChest() }
        old.claimDailyReward()
        new.absorb(old.backup)
        XCTAssertEqual(new.starChestsWaiting, 1, "only the chest that is still shut")
        XCTAssertEqual(new.dailyTreasureDay, 2)
        XCTAssertEqual(new.coins, old.coins)
        // A copy from before chests were counted is still read.
        XCTAssertNil(try? JSONDecoder().decode(PlayerBackup.self, from: JSONEncoder().encode(PlayerBackup())).chests)
    }

    func testDiamondsPayForPowerGemsWhenCoinsRunShort() {
        let session = open(shelf("helpers"), Clock())
        XCTAssertFalse(session.plantHelpers([.star]).isValid)
        session.addDiamonds(100)
        XCTAssertTrue(session.plantHelpers([.star, .rocket]).isValid)
        XCTAssertEqual(session.diamonds, 100 - 54, "3,200 coins are 54 diamonds")
        XCTAssertFalse(session.plantHelpers([.star]).isValid, "once a level")
        XCTAssertEqual(session.diamonds, 46)
        for helper in StartHelper.allCases { XCTAssertTrue(PowerEntry.made.contains { $0.id == helper.entry && $0.title.hasPrefix(helper == .rocket ? "Column" : helper.title.prefix(4)) }) }
    }

    /// An event always says how it can be brought forward from where the player stands.
    func testEveryEventCanBeReachedFromEveryLevel() throws {
        let session = open(shelf("detour"), Clock())
        session.absorb(PlayerBackup(highestLevel: 150, stars: Dictionary(uniqueKeysWithValues: (1...149).map { ($0, 1) })))
        let blossom = RealmEvent(kind: .blossom, run: 1), crystals = RealmEvent(kind: .crystals, run: 1)
        var detours = 0
        for level in 1...150 {
            session.selectLevel(level)
            let kinds = Set(session.engine.board.flatMap { $0 }.compactMap { $0?.kind }), hasWork = !session.engine.blockers.isEmpty || !session.engine.locks.isEmpty
            XCTAssertEqual(session.detour(for: blossom) == nil, kinds.contains(.amethyst), "level \(level)")
            XCTAssertEqual(session.detour(for: crystals) == nil, hasWork, "level \(level)")
            if !kinds.contains(.amethyst) { detours += 1 }
        }
        XCTAssertGreaterThan(detours, 0)
        XCTAssertNil(session.detour(for: RealmEvent(kind: .treasure, run: 1)))
    }

    /// Four thousand hasty taps on everything that pays or costs, with double taps, restarts and a jumping clock.
    func testNothingIsPaidTwiceOrLostInALongMess() {
        struct Dice: RandomNumberGenerator { var state: UInt64; mutating func next() -> UInt64 { state &+= 0x9E3779B97F4A7C15; var z = state; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) } }
        var dice = Dice(state: 29)
        let defaults = shelf("mess"), clock = Clock()
        var session = open(defaults, clock), orders = 0, bought: [String: Int] = [:], daily: Set<String> = []
        session.absorb(PlayerBackup(highestLevel: 12, stars: Dictionary(uniqueKeysWithValues: (1...11).map { ($0, 3) })))
        for _ in 0..<4_000 {
            let coins = session.coins, diamonds = session.diamonds, booster = Booster.allCases.randomElement(using: &dice)!, had = session.stock(of: booster)
            switch Int.random(in: 0..<14, using: &dice) {
            case 0:
                let could = session.canClaimDailyReward, day = "\(Int((clock.now.timeIntervalSince1970 + Double(TimeZone.current.secondsFromGMT(for: clock.now))) / 86_400))"
                session.claimDailyReward()
                if could { XCTAssertTrue(daily.insert(day).inserted, "one treasure a day"); XCTAssertGreaterThan(session.coins, coins) } else { XCTAssertEqual(session.coins, coins) }
                XCTAssertFalse(session.canClaimDailyReward)
            case 1: _ = session.spinLuckyWheel(); XCTAssertNil(session.spinLuckyWheel())
            case 2:
                let price = session.price(booster.packCost), done = session.buyPack(of: booster)
                XCTAssertEqual(session.stock(of: booster), had + (done ? Booster.packSize : 0))
                if done, case .coins(let cost) = price { XCTAssertEqual(session.coins, coins - cost) } else if done { XCTAssertEqual(session.diamonds, diamonds - price.amount) } else { XCTAssertEqual(session.coins, coins); XCTAssertEqual(session.diamonds, diamonds) }
            case 3: session.buyBoosterTrio()
            case 4: session.refillLives()
            case 5: session.buyEndlessLives()
            case 6:
                orders += 1
                XCTAssertTrue(session.applyPurchaseGrant(transactionID: "\(orders)", coins: 0, lives: 0, diamonds: 50))
                bought["\(orders)", default: 0] += 1
                XCTAssertFalse(session.applyPurchaseGrant(transactionID: "\(Int.random(in: 1...orders, using: &dice))", coins: 9, lives: 9, diamonds: 9))
                XCTAssertEqual(session.diamonds, diamonds + 50)
            case 7: session.collectEverything(); let calm = session.coins; session.collectEverything(); XCTAssertEqual(session.coins, calm)
            case 8: clock.now += Double(Int.random(in: 1...40, using: &dice)) * 3_600; session.keepTime()
            case 9: clock.now -= Double(Int.random(in: 1...30, using: &dice)) * 3_600; session.keepTime()
            case 10:
                let before = (session.coins, session.diamonds, session.lives, session.boosterStock, session.dailyChallenges, session.waitingRewardCount)
                session = open(defaults, clock)
                XCTAssertEqual(session.coins, before.0); XCTAssertEqual(session.diamonds, before.1); XCTAssertGreaterThanOrEqual(session.lives, before.2)
                XCTAssertEqual(session.boosterStock, before.3); XCTAssertEqual(session.dailyChallenges, before.4); XCTAssertGreaterThanOrEqual(session.waitingRewardCount, before.5)
            default:
                if session.status != .playing { session.configurePlayableTurnForUITesting(levelNumber: Int.random(in: 1...12, using: &dice)) }
                if let move = session.engine.legalMoves().randomElement(using: &dice) { session.swap(move.0, move.1) }
            }
            XCTAssertGreaterThanOrEqual(session.coins, 0); XCTAssertGreaterThanOrEqual(session.diamonds, 0); XCTAssertGreaterThanOrEqual(session.lives, 0)
            XCTAssertTrue(session.boosterStock.values.allSatisfy { $0 >= 0 })
        }
        XCTAssertGreaterThan(daily.count, 20)
    }
}
