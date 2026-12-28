import GameCore
import SpriteKit
import XCTest
@testable import SweetRealms

@MainActor
final class PlayerCareTests: XCTestCase {
    private func fresh(_ name: String = #function) -> UserDefaults {
        let suite = "care.\(name)", defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    func testDaysAndLostHeartsAreCountedForAWeekOnly() {
        var rhythm = PlayRhythm()
        XCTAssertEqual(rhythm.visit(on: 100), 0, "the first day is no return")
        XCTAssertEqual(rhythm.visit(on: 100), 0)
        XCTAssertEqual(rhythm.visit(on: 101), 1)
        XCTAssertEqual(rhythm.visit(on: 105), 4)
        XCTAssertEqual(rhythm.visit(on: 90), 0, "a clock set back earns nothing")
        XCTAssertEqual(rhythm.days, [100, 101, 105])
        XCTAssertEqual(rhythm.daysPlayed(inWeekOf: 105), 3)
        XCTAssertEqual(rhythm.daysPlayed(inWeekOf: 108), 1)
        for hour in 0..<3 { rhythm.ranOut(at: Double(hour) * 3_600) }
        XCTAssertEqual(rhythm.timesOut(inWeekBefore: 4 * 3_600), 3)
        rhythm.ranOut(at: 9 * 86_400)
        XCTAssertEqual(rhythm.heartsOut.count, 1)
    }

    func testTheShopNamesWhatIsFreeOrOwnedBeforeWhatCostsMoney() {
        var facts = ShopAdvice.Facts()
        XCTAssertNil(ShopAdvice.pick(facts), "somebody who needs nothing hears nothing")
        facts.lives = 0
        facts.secondsToHeart = 240
        facts.diamonds = 500
        facts.timesOutThisWeek = 9
        XCTAssertEqual(ShopAdvice.pick(facts)?.goal, .wait, "a free heart in four minutes comes first")
        facts.secondsToHeart = 1_500
        XCTAssertEqual(ShopAdvice.pick(facts)?.goal, .refill, "diamonds that are there come before money")
        facts.diamonds = 10
        XCTAssertEqual(ShopAdvice.pick(facts)?.goal, .pass)
        facts.timesOutThisWeek = 1
        XCTAssertEqual(ShopAdvice.pick(facts)?.goal, .elixir)
        XCTAssertTrue(ShopAdvice.pick(facts)!.text.contains("free one in 25 minutes"), "waiting is always named")
        facts.isEndless = true
        XCTAssertNil(ShopAdvice.pick(facts))
    }

    func testThePassIsMentionedToRegularsOnceAFortnightAndNeverToItsOwners() {
        var facts = ShopAdvice.Facts()
        facts.daysThisWeek = 5
        XCTAssertEqual(ShopAdvice.pick(facts)?.goal, .pass)
        facts.daysSincePass = 3
        XCTAssertNil(ShopAdvice.pick(facts))
        facts.daysSincePass = 14
        XCTAssertEqual(ShopAdvice.pick(facts)?.goal, .pass)
        facts.isPremium = true
        XCTAssertNil(ShopAdvice.pick(facts))
        facts.isPremium = false
        facts.sellsPass = false
        XCTAssertNil(ShopAdvice.pick(facts), "nothing is praised that cannot be bought")
    }

    func testAGiftWaitsAfterSomeDaysAwayAndIsGivenOnce() {
        let defaults = fresh()
        var date = Date(timeIntervalSince1970: 1_800_000_000)
        let first = GameSession(defaults: defaults, now: { date }, startsLifeTimer: false)
        XCTAssertNil(first.welcomeGift)
        date.addTimeInterval(2 * 86_400)
        XCTAssertNil(GameSession(defaults: defaults, now: { date }, startsLifeTimer: false).welcomeGift)
        date.addTimeInterval(4 * 86_400)
        let back = GameSession(defaults: defaults, now: { date }, startsLifeTimer: false), hammers = back.stock(of: .hammer), waiting = back.waitingRewardCount
        XCTAssertEqual(back.welcomeGift, BoosterGift(booster: .hammer, count: 3))
        let again = GameSession(defaults: defaults, now: { date }, startsLifeTimer: false)
        XCTAssertEqual(again.welcomeGift, back.welcomeGift, "it waits until it is taken")
        again.claimWelcomeGift()
        again.claimWelcomeGift()
        XCTAssertEqual(again.stock(of: .hammer), hammers + 3)
        XCTAssertEqual(again.waitingRewardCount, waiting - 1)
        XCTAssertEqual(again.lives, again.maxLives)
        XCTAssertNil(GameSession(defaults: defaults, now: { date }, startsLifeTimer: false).welcomeGift)
    }

    func testMoreMovesAreOfferedHonestly() {
        func outlook(_ gaps: [(Int, Int, String)]) -> ContinueOutlook { .of(gaps: gaps.map { (missing: $0.0, done: $0.1, name: $0.2) }, movesUsed: 20, moreMoves: 5) }
        XCTAssertEqual(outlook([(3, 40, "ruby jewels"), (0, 9_000, "points")]), .close("3 ruby jewels"))
        XCTAssertEqual(outlook([(15, 40, "ruby jewels")]), .open)
        XCTAssertEqual(outlook([(3, 40, "ruby jewels"), (2, 30, "obstacles")]), .open, "two goals are not one step away")
        XCTAssertEqual(outlook([(30, 10, "obstacles")]), .far)
        XCTAssertEqual(outlook([(5, 0, "held jewels")]), .far)
    }

    func testTheLevelCardTellsOfTheWinningStreak() {
        let defaults = fresh()
        XCTAssertNil(GameSession(defaults: defaults, startsLifeTimer: false).streakLine)
        defaults.set(2, forKey: "sr.winStreak.v1")
        XCTAssertEqual(GameSession(defaults: defaults, startsLifeTimer: false).streakLine, "2 wins in a row! Next gift at 3")
        defaults.set(9, forKey: "sr.winStreak.v1")
        XCTAssertEqual(GameSession(defaults: defaults, startsLifeTimer: false).streakLine, "9 wins in a row! Three gifts on every board")
    }

    func testATapHurriesOnlyALongCelebrationAndTheNextTurnIsCalmAgain() {
        XCTAssertGreaterThan(GameScene.briskTempo, 1)
        let session = GameSession(defaults: fresh(), startsLifeTimer: false), scene = GameScene(size: CGSize(width: 390, height: 390))
        scene.session = session
        scene.didMove(to: SKView())
        XCTAssertEqual(scene.tempo, 1)
        guard let move = session.engine.legalMoves().first else { return XCTFail("a new board has a move") }
        XCTAssertTrue(scene.performAccessibleSwap(from: move.0, to: move.1, session: session))
        scene.tapDuringTurn()
        XCTAssertEqual(scene.tempo, 1, "an ordinary turn is not hurried by an impatient finger")
        for frame in 1...180 { scene.update(Double(frame) / 60) }
        if scene.isTurnAnimating { scene.tapDuringTurn(); XCTAssertEqual(scene.tempo, GameScene.briskTempo) }
        scene.recoverToAuthoritativeState()
        XCTAssertEqual(scene.tempo, 1)
    }
}
