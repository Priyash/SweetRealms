import XCTest

final class GameplaySmokeTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testCampaignHomeRendersCoreHUD() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["SWEET REALMS"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Level")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts["MOVES"].exists)
        XCTAssertTrue(app.buttons["TREASURE SHOP"].exists)
    }

    func testSettingsCanOpenAndDismiss() {
        let app = XCUIApplication()
        app.launch()

        let settingsButton = app.buttons["settings.open"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 10))
        settingsButton.tap()

        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        let doneButton = app.buttons["Done"]
        XCTAssertTrue(doneButton.exists)
        doneButton.tap()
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
        let doneButton = app.buttons["Done"]
        XCTAssertTrue(doneButton.exists)
        doneButton.tap()
        XCTAssertTrue(shopButton.waitForExistence(timeout: 5))
    }
}
