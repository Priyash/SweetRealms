import XCTest

/// The pictures for the App Store, taken from the running game. They are made only in a run started by hand
/// (`STORE_SCREENSHOTS`), on the phone whose size Apple asks for; `Tools/store_screenshots.py` collects them.
final class StoreScreenshots: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = true
        try XCTSkipUnless(ProcessInfo.processInfo.environment["STORE_SCREENSHOTS"] == "1", "Only for a run started by hand.")
    }

    private func launch(_ scenario: String) {
        app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--uitesting-reset-state", "--uitesting-complete-tutorial", scenario]
        app.launch()
    }
    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }
    private func press(_ id: String, line: UInt = #line) {
        let button = app.buttons[id].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 12), "\(id) is missing", line: line)
        for _ in 0..<12 where button.exists && !button.isHittable { Thread.sleep(forTimeInterval: 0.5) }
        if button.exists { button.tap() }
    }
    /// The whole screen as it is at this moment, also in the middle of an explosion.
    private func shoot(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot(), quality: .original)
        picture.name = "store-\(name)"
        picture.lifetime = .keepAlways
        add(picture)
    }
    private func settle(_ seconds: TimeInterval = 2.5) { Thread.sleep(forTimeInterval: seconds) }

    func testHomeCardAndBoard() {
        launch("--uitesting-campaign-progress")
        XCTAssertTrue(any("home.play").waitForExistence(timeout: 20))
        settle(4)
        shoot("1-home")
        press("home.play")
        XCTAssertTrue(any("level.start").waitForExistence(timeout: 12))
        settle()
        shoot("3-level-card")
        press("levelStart.play")
        XCTAssertTrue(any("game.board").waitForExistence(timeout: 12))
        settle(5)
        shoot("2-board")
        // Bought with coins: the first tap asks, the second uses it. Several pictures, because nobody knows which one is the best.
        press("booster.bag")
        press("booster.prism")
        XCTAssertTrue(any("booster.aim").waitForExistence(timeout: 8))
        press("booster.prism")
        for moment in 1...8 { settle(0.15); shoot("2-board-explosion-\(moment)") }
    }

    func testMap() {
        launch("--uitesting-campaign-progress")
        press("home.map")
        XCTAssertTrue(any("campaign.map").waitForExistence(timeout: 12))
        // A friend may be greeted first; then the map rests at the player's own level.
        let own = app.buttons["campaign.level.11"]
        for _ in 0..<40 where !own.isHittable { settle(0.5) }
        settle(3)
        shoot("4-map")
        let road = any("campaign.map.scroll")
        road.swipeDown(velocity: .slow)
        settle(4)
        shoot("4-map-next-kingdom")
        road.swipeUp(velocity: .slow)
        road.swipeUp(velocity: .slow)
        settle(4)
        shoot("4-map-first-kingdom")
    }

    func testVictory() {
        launch("--uitesting-win-milestone")
        XCTAssertTrue(app.staticTexts["REALM RESTORED!"].waitForExistence(timeout: 20))
        settle(4)
        shoot("5-level-complete")
    }

    func testCollectionsAndPowers() {
        launch("--uitesting-campaign-progress")
        press("home.collection")
        XCTAssertTrue(any("collection.family.gems").waitForExistence(timeout: 12))
        settle()
        shoot("6-collections")
        press("collection.close")
        press("home.powerUps")
        XCTAssertTrue(any("powers.tab.board").waitForExistence(timeout: 12))
        settle()
        shoot("7-power-ups")
        press("powers.tab.board")
        settle()
        shoot("7-power-gems")
    }
}
