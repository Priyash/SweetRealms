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
