import XCTest

final class GameplaySmokeTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func attachVisualPreview(of app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testCampaignHomeRendersCoreHUD() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["SWEET REALMS"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Level")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts["MOVES"].exists)
        XCTAssertTrue(app.buttons["TREASURE SHOP"].exists)
        attachVisualPreview(of: app, named: "01-home-gameplay")

        // The campaign map lands through the gameplay milestone PR. Capture it automatically
        // once that screen is present on main, without blocking this CI change beforehand.
        let campaignMapButton = app.buttons["campaign.map.open"]
        if campaignMapButton.waitForExistence(timeout: 2) {
            campaignMapButton.tap()
            let campaignMapTitle = app.staticTexts["campaign.map.title"]
            if campaignMapTitle.waitForExistence(timeout: 5) {
                attachVisualPreview(of: app, named: "02-campaign-world-map")
            }
            let closeMapButton = app.buttons["campaign.map.close"]
            if closeMapButton.exists {
                closeMapButton.tap()
            }
        }
    }

    func testSettingsCanOpenAndDismiss() {
        let app = XCUIApplication()
        app.launch()

        let settingsButton = app.buttons["settings.open"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 10))
        settingsButton.tap()

        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Done"].exists)
        attachVisualPreview(of: app, named: "02-settings")
        app.buttons["Done"].tap()
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 5))
    }

    func testCampaignCanRelaunchAndRestoreHome() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["SWEET REALMS"].waitForExistence(timeout: 10))

        app.terminate()
        app.launch()

        XCTAssertTrue(app.staticTexts["SWEET REALMS"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["MOVES"].exists)
        XCTAssertTrue(app.buttons["TREASURE SHOP"].exists)
    }

    func testBoardAndBoostersExposeAccessibleControls() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.descendants(matching: .any)["game.board"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["booster.hammer"].exists)
        XCTAssertTrue(app.buttons["booster.prism"].exists)
        XCTAssertTrue(app.buttons["booster.shuffle"].exists)
        XCTAssertTrue(app.buttons["game.hint"].exists)
        attachVisualPreview(of: app, named: "03-board-and-boosters")
    }

    func testForegroundRecoveryRestoresCampaignAfterInterruption() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["SWEET REALMS"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["game.board"].exists)

        XCUIDevice.shared.press(.home)
        app.activate()

        XCTAssertTrue(app.staticTexts["SWEET REALMS"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["MOVES"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["game.board"].exists)
        XCTAssertTrue(app.buttons["booster.hammer"].exists)
    }

    func testTreasureShopCanOpenAndDismiss() {
        let app = XCUIApplication()
        app.launch()

        let shopButton = app.buttons["TREASURE SHOP"]
        XCTAssertTrue(shopButton.waitForExistence(timeout: 10))
        shopButton.tap()

        XCTAssertTrue(app.navigationBars["Treasure Shop"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Done"].exists)
        attachVisualPreview(of: app, named: "04-treasure-shop")
        app.buttons["Done"].tap()
        XCTAssertTrue(shopButton.waitForExistence(timeout: 5))
    }
}
