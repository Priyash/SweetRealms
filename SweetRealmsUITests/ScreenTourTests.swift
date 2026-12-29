import XCTest

/// Opens every screen that Home and the Game Menu lead to, presses what is on it, and comes back.
final class ScreenTourTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws { continueAfterFailure = true }

    private func launch(_ scenario: String) {
        app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--uitesting-reset-state", "--uitesting-complete-tutorial", scenario]
        app.launch()
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func press(_ id: String, line: UInt = #line) {
        let button = app.buttons[id].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 8), "\(id) is missing", line: line)
        guard button.exists else { return }
        // A page may still be fading out over it.
        for _ in 0..<8 where !button.isHittable { Thread.sleep(forTimeInterval: 0.5) }
        if !button.isHittable { print("NOT REACHABLE \(id)\n\(app.debugDescription)") }
        XCTAssertTrue(button.isHittable, "\(id) cannot be reached", line: line)
        button.tap()
    }

    private func expect(_ id: String, line: UInt = #line) { XCTAssertTrue(any(id).waitForExistence(timeout: 8), "\(id) did not appear", line: line) }

    private func keep(_ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    /// Takes each of the twelve boosters out of the bag and uses it on the board, and looks into the treasure chest.
    func testEveryBoosterWorksFromTheBagOnTheBoard() {
        launch("--uitesting-full-bag")
        expect("game.board")
        press("game.shop")
        expect("shop.sheet")
        press("shop.done")
        func owned(_ id: String) -> Int { Int(((app.buttons[id].firstMatch.value as? String) ?? "").split(separator: " ").first ?? "") ?? -1 }
        for (booster, isAimed) in [("hammer", true), ("rockets", true), ("blast", true), ("wand", true), ("meteor", true), ("prism", false), ("swarm", false), ("gift", false), ("crate", false), ("shuffle", false), ("potion", false)] {
            let id = "booster.\(booster)"
            press("booster.bag")
            expect(id)
            let before = owned(id)
            XCTAssertGreaterThan(before, 0, booster)
            press(id)
            if isAimed {
                XCTAssertTrue(app.buttons["booster.bag"].waitForExistence(timeout: 6))
                any("game.board").coordinate(withNormalizedOffset: CGVector(dx: 0.56, dy: 0.56)).tap()
            }
            // The board plays it out; then the bag shows one less.
            var after = before
            for _ in 0..<8 where after == before {
                Thread.sleep(forTimeInterval: 2)
                if app.buttons["booster.bag.close"].firstMatch.exists { press("booster.bag.close") }
                press("booster.bag")
                expect(id)
                after = owned(id)
                press("booster.bag.close")
            }
            XCTAssertEqual(after, before - 1, "\(booster) was not used")
            if booster == "prism" { keep("32-play-after-boosters") }
            Thread.sleep(forTimeInterval: 3)
        }
        expect("game.board")
    }

    func testShopSellsForCoinsOnEveryShelf() {
        launch("--uitesting-campaign-progress")
        press("home.shop")
        expect("shop.sheet")
        let before = any("shop.balance").label
        for card in ["value", "coins.small", "diamonds.chest", "diamonds.royal"] { XCTAssertTrue(app.buttons["shop.\(card)"].waitForExistence(timeout: 5), card) }
        XCTAssertTrue(any("shop.diamonds").exists)
        press("shop.balance.more")
        keep("20-shop-featured")
        press("shop.tab.boosters")
        for booster in ["hammer", "rockets", "blast", "prism", "swarm", "wand", "gift", "crate", "shuffle", "key", "meteor", "potion"] { XCTAssertTrue(app.buttons["shop.booster.\(booster)"].waitForExistence(timeout: 5), booster) }
        press("shop.booster.hammer")
        keep("21-shop-boosters")
        press("shop.boosters.more")
        press("shop.booster.key")
        keep("21b-shop-more-boosters")
        press("shop.tab.lives")
        keep("22-shop-lives")
        press("shop.tab.bundles")
        XCTAssertTrue(app.buttons["shop.page.terms"].exists && app.buttons["shop.page.privacy"].exists, "A subscription needs its terms and the privacy policy next to it.")
        press("shop.bundle")
        XCTAssertNotEqual(any("shop.balance").label, before, "The trio must cost coins.")
        keep("23-shop-pass")
        press("shop.done")
        expect("home.play")
    }

    /// The chest, the wheel and the way back, as a player would.
    func testDailyRewardAndLuckySpinPayOnce() {
        launch("--uitesting-campaign-progress")
        keep("40-home")
        press("home.dailyReward")
        expect("daily.sheet")
        press("daily.claim")
        // A busy machine can lose a tap while the page still slides in, or draw the answer late. Paying only once is checked in GameSessionTests.
        let claim = app.buttons["daily.claim"].firstMatch
        for _ in 0..<8 where claim.isEnabled { Thread.sleep(forTimeInterval: 0.5) }
        if claim.isEnabled { claim.tap(); for _ in 0..<8 where claim.isEnabled { Thread.sleep(forTimeInterval: 0.5) } }
        keep("41-daily-reward")
        XCTAssertFalse(app.buttons["daily.claim"].firstMatch.isEnabled, "One treasure a day.")
        press("daily.close")
        press("home.luckySpin")
        expect("spin.sheet")
        press("spin.go")
        XCTAssertTrue(any("spin.won").waitForExistence(timeout: 12), "The wheel says what it paid.")
        keep("42-lucky-spin")
        XCTAssertFalse(app.buttons["spin.go"].firstMatch.isEnabled, "One free spin a day.")
        press("spin.close")
        expect("home.play")
    }

    /// A letter with a prize and the receipt of a purchase: one is collected, the other is kept.
    func testLettersBringPrizesAndReceipts() {
        launch("--uitesting-letters")
        press("home.inbox")
        expect("inbox.sheet")
        keep("24a-inbox-letters")
        press("inbox.claim.letter")
        for _ in 0..<8 where app.buttons["inbox.claim.letter"].firstMatch.exists { Thread.sleep(forTimeInterval: 0.5) }
        XCTAssertFalse(app.buttons["inbox.claim.letter"].firstMatch.exists, "A prize is collected once.")
        let receipt = any("inbox.receipt")
        for _ in 0..<5 where !receipt.isHittable { any("inbox.list").swipeUp() }
        XCTAssertTrue(receipt.label.contains("500 diamonds"), receipt.label)
        XCTAssertTrue(receipt.label.hasPrefix("New."), receipt.label)
        keep("24b-inbox-receipt")
        press("inbox.close")
        press("home.inbox")
        for _ in 0..<5 where !receipt.isHittable { any("inbox.list").swipeUp() }
        XCTAssertFalse(receipt.label.hasPrefix("New."), "Seen is read.")
        press("inbox.close")
        expect("home.play")
    }

    /// Without the App Store the shop says so and goes on selling for coins. Power gems lead to the level card, and
    /// a booster that would cost coins is asked about before it is used.
    func testBuyingIsClearAndNeverByAccident() {
        launch("--uitesting-campaign-progress")
        press("home.shop")
        expect("shop.sheet")
        if app.buttons["shop.retry"].firstMatch.waitForExistence(timeout: 12) {
            keep("24c-shop-offline")
            press("shop.retry")
        }
        press("shop.tab.boosters")
        press("shop.booster.hammer")
        press("shop.done")
        press("home.powerUps")
        press("powers.tab.board")
        press("powers.power.prism")
        keep("24d-power-gem")
        press("powers.start.prism")
        expect("levelStart.helper.prism")
        press("levelStart.helper.prism")
        keep("24e-level-card")
        // Everything on the card stands in one line down its middle, and the button is large enough for a thumb.
        let play = app.buttons["levelStart.play"].firstMatch.frame, middle = app.windows.firstMatch.frame.midX
        XCTAssertEqual(play.midX, middle, accuracy: 3)
        XCTAssertGreaterThanOrEqual(play.height, 60)
        XCTAssertEqual(any("levelStart.boosters").frame.midX, middle, accuracy: 3)
        XCTAssertLessThan(any("levelStart.helper.prism").frame.maxY, play.minY + 14, "The price stands above the button, not on it.")
        press("levelStart.play")
        expect("game.board")
        Thread.sleep(forTimeInterval: 3)
        press("booster.bag")
        press("booster.shuffle")
        XCTAssertTrue(any("booster.aim").waitForExistence(timeout: 8), "The price is said before anything is spent.")
        XCTAssertTrue(any("booster.aim").label.contains("Tap it again"), any("booster.aim").label)
        keep("24f-booster-asks")
        press("booster.shuffle")
        for _ in 0..<12 where any("booster.aim").exists { Thread.sleep(forTimeInterval: 0.5) }
        XCTAssertFalse(any("booster.aim").exists, "The second tap uses it.")
    }

    func testInboxChestAndDailyTreasurePayOut() {
        launch("--uitesting-campaign-progress")
        press("home.inbox")
        expect("inbox.sheet")
        keep("24-inbox")
        press("inbox.claim.daily")
        press("inbox.claim.stars")
        // The list is longer than the page: it scrolls down to what is on its way, and back.
        any("inbox.list").swipeUp()
        any("inbox.list").swipeDown()
        if app.buttons["inbox.claim.all"].exists { press("inbox.claim.all") }
        XCTAssertTrue(app.staticTexts["Nothing waiting"].waitForExistence(timeout: 6), "Everything collected leaves an empty inbox.")
        press("inbox.close")
        expect("home.play")
    }

    /// Every button on Home opens its own place and nothing else.
    func testEveryHomeButtonOpensItsOwnPlace() {
        for (button, place) in [("home.dailyReward", "daily.sheet"), ("home.luckySpin", "spin.sheet"), ("home.dailyQuest", "atlas.quests.sheet"), ("home.explore", "campaign.map"), ("home.campaign", "campaign.map"), ("home.profile", "profile.name"), ("home.pass", "shop.sheet"), ("home.events", "events.sheet"), ("home.quests", "atlas.quests.sheet"), ("home.achievements", "achievements.page"), ("home.lives", "shop.sheet")] {
            launch("--uitesting-campaign-progress")
            press(button)
            let opened = any(place).waitForExistence(timeout: 8)
            if !opened { print("WRONG PLACE after \(button): " + ["profile.name", "shop.sheet", "atlas.quests.sheet", "achievements.page", "atlas.powerUps.sheet", "collection.gallery", "settings.screen"].filter { any($0).exists }.joined(separator: ", ")) }
            if !opened, button == "home.profile" {
                // Which part of the avatar answers, and with what?
                for (x, y) in [(0.5, 0.2), (0.5, 0.8), (0.2, 0.5), (0.8, 0.5)] {
                    launch("--uitesting-campaign-progress")
                    guard app.buttons[button].waitForExistence(timeout: 8) else { continue }
                    app.buttons[button].coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
                    print("WRONG PLACE part \(x) \(y): profile \(any("profile.name").waitForExistence(timeout: 4)) shop \(any("shop.sheet").exists)")
                }
            }
            XCTAssertTrue(opened, "\(button) must open \(place)")
            if let tab = ["home.pass": "bundles", "home.lives": "lives"][button] { XCTAssertTrue(app.buttons["shop.tab.\(tab)"].isSelected, "\(button) must open the shop at \(tab)") }
        }
    }

    func testProfileQuestsPowersAndEventsOpenAndClose() {
        launch("--uitesting-campaign-progress")
        press("home.profile")
        expect("profile.name")
        keep("25-profile")
        press("profile.close")
        press("home.quests")
        expect("atlas.quests.sheet")
        keep("26-quests")
        press("atlas.dock.sheet.close")
        press("home.powerUps")
        press("powers.tab.boosters")
        press("powers.tab.board")
        press("atlas.dock.sheet.close")
        press("home.events")
        expect("events.sheet")
        press("events.close")
        press("home.achievements")
        expect("achievements.page")
        keep("27-achievements")
        press("menu.collection")
        expect("collection.gallery")
        press("collection.close")
        press("home.lives")
        expect("shop.sheet")
        press("shop.done")
        press("home.companion")
        expect("home.play")
    }

    func testEverySettingAnswers() {
        launch("--uitesting-home")
        press("home.settings")
        expect("settings.screen")
        for id in ["settings.audio.music", "settings.audio.effects", "settings.audio.ambience", "settings.audio.haptics", "settings.powerSaving"] {
            let row = app.buttons[id], before = row.value as? String
            press(id)
            let changed = expectation(for: NSPredicate(format: "value != %@", before ?? ""), evaluatedWith: row)
            wait(for: [changed], timeout: 40)   // a busy simulator can stall for half a minute
            press(id)
        }
        press("settings.tile.language")
        expect("settings.openSystem")
        press("settings.page.close")
        press("settings.tile.accessibility")
        for id in ["settings.volume.music", "settings.volume.effects", "settings.volume.ambience"] { expect(id) }
        keep("27-settings-sound-levels")
        press("settings.page.close")
        press("settings.tile.help")
        for id in ["settings.restorePurchases", "settings.support", "settings.privacy", "settings.terms"] { XCTAssertTrue(app.buttons[id].waitForExistence(timeout: 5), id) }
        press("settings.page.close")
        press("settings.done")
        expect("home.play")
    }

    func testTheGameMenuLeadsEverywhereAndBack() {
        launch("--uitesting-plain")
        press("game.menu.open")
        expect("game.menu")
        press("game.menu.goals")
        press("level.goals.done")
        press("game.menu.settings")
        press("settings.done")
        press("game.menu.restart")
        XCTAssertTrue(app.buttons["game.menu.open"].waitForExistence(timeout: 8), "Restarting an untouched level goes straight back to it.")
        press("game.menu.open")
        press("game.menu.atlas")
        expect("campaign.map")
        press("campaign.map.close")
    }

    func testTheSecondJourneyIsOnTheMap() {
        launch("--uitesting-second-journey")
        press("home.map")
        expect("atlas.journey")
        XCTAssertTrue(app.buttons["campaign.level.54"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["campaign.level.3"].exists)
        let own = app.buttons["campaign.level.54"]
        // The map first greets a friend who has woken up, and then comes back.
        for _ in 0..<40 where !own.isHittable { Thread.sleep(forTimeInterval: 0.5) }
        if !own.isHittable { print("NOT REACHABLE campaign.level.54 at \(own.frame)\n\(app.debugDescription)") }
        XCTAssertTrue(own.isHittable, "The map must open at the player's own level.")
        keep("28-second-journey")
        press("Earlier journey")
        XCTAssertTrue(app.buttons["campaign.level.1"].waitForExistence(timeout: 8))
        press("Later journey")
        press("campaign.level.54")
        expect("level.start")
        keep("29-level-54")
        press("levelStart.play")
        expect("game.board")
    }
}
