import XCTest

final class GameplaySmokeTests: XCTestCase {
    /// GitHub's Macs can need fourteen seconds for one look at the screen. A wait ends as soon as what it waits for is there,
    /// so patience costs nothing when all is well.
    private static let patience: TimeInterval = 60

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp(_ app: XCUIApplication, firstLaunch: Bool = false,
                           voiceOver: Bool = false, scenario: String? = nil,
                           resetState: Bool = true) {
        app.launchArguments = ["--uitesting",
                               firstLaunch ? "--uitesting-first-launch" : "--uitesting-complete-tutorial"]
        if resetState { app.launchArguments.append("--uitesting-reset-state") }
        if voiceOver { app.launchArguments.append("--uitesting-voiceover") }
        if let scenario { app.launchArguments.append(scenario) }
        app.launch()
    }

    /// Says what is on the screen when something cannot be reached, so a failure on a build machine can be understood.
    private func assertReachable(_ element: XCUIElement, _ name: String, in app: XCUIApplication, line: UInt = #line) {
        guard !element.isHittable else { return }
        print("NOT REACHABLE \(name) frame \(element.exists ? "\(element.frame)" : "none")\n\(app.debugDescription)")
        XCTFail("\(name) must be reachable", line: line)
    }

    private func attachVisualPreview(of app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testFirstLaunchGuideCompletesAndStaysDismissedAfterRelaunch() {
        let app = XCUIApplication()
        launchApp(app, firstLaunch: true)

        let continueButton = app.buttons["tutorial.continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 10),
                      "The first-launch guide must expose its primary action.")
        let title = app.staticTexts["tutorial.step.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "Try the glowing swap")

        app.buttons["tutorial.continue"].tap()
        let specialStep = expectation(for: NSPredicate(format: "label == %@", "Create powerful jewels"), evaluatedWith: title)
        wait(for: [specialStep], timeout: 12)

        app.buttons["tutorial.continue"].tap()
        let objectiveStep = expectation(for: NSPredicate(format: "label == %@", "Restore each realm"), evaluatedWith: title)
        wait(for: [objectiveStep], timeout: 12)

        app.buttons["tutorial.continue"].tap()
        XCTAssertFalse(app.buttons["tutorial.continue"].waitForExistence(timeout: 1))
        XCTAssertTrue(app.buttons["game.menu.open"].waitForExistence(timeout: 5))

        app.terminate()
        // Keep only the automation switch on relaunch: preserve the completed
        // tutorial and normal saved state while suppressing external consent UI.
        app.launchArguments = ["--uitesting"]
        app.launch()
        XCTAssertFalse(app.buttons["tutorial.continue"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.descendants(matching: .any)["game.board"].waitForExistence(timeout: 10))
    }

    func testCampaignMapShowsFiftyStagesAndLockedProgression() {
        let app = XCUIApplication()
        launchApp(app, scenario: "--uitesting-home")

        app.buttons["home.map"].tap()
        let atlasTitle = app.staticTexts["campaign.map.title"]
        XCTAssertTrue(atlasTitle.waitForExistence(timeout: 10))
        XCTAssertTrue(atlasTitle.isHittable,
                      "Opening the first levels must preserve the Atlas title and navigation context.")
        XCTAssertTrue(app.staticTexts["Emerald Kingdom"].exists,
                      "The first realm must use the approved enchanted-forest identity.")
        for hidden in ["Aurora Kingdom", "Celestial Kingdom", "Sapphire Reef Kingdom", "Emberpeak Kingdom"] {
            XCTAssertFalse(app.staticTexts[hidden].exists, "\(hidden) keeps its name to itself until it is reached.")
        }
        XCTAssertTrue(app.descendants(matching: .any)["campaign.realm.gate.to.2"].exists,
                      "The portal to the next kingdom must be visible and sealed until level 10 is cleared.")
        XCTAssertFalse(app.descendants(matching: .any)["campaign.realm.gate.to.3"].exists,
                       "Only the next portal can be seen; what lies further ahead is hidden in the clouds.")
        XCTAssertTrue(app.staticTexts["campaign.hidden.chapter.2"].exists, "A hidden kingdom says when it opens.")
        XCTAssertFalse(app.buttons["campaign.level.11"].isEnabled,
                       "The next realm's nodes must remain locked before completing level 10.")
        XCTAssertFalse(app.buttons["campaign.level.21"].isEnabled,
                       "The final realm's nodes must remain locked before completing level 20.")
        attachVisualPreview(of: app, named: "02-campaign-world-map")
        XCTAssertTrue(app.buttons["campaign.level.1"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["campaign.level.50"].exists,
                      "The atlas must contain all fifty authored campaign stages.")
        let levelNodes = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "campaign.level.")
        )
        XCTAssertEqual(levelNodes.count, 50,
                       "Every authored stage must be represented by one map node.")
        XCTAssertTrue(app.buttons["campaign.level.1"].isEnabled)
        XCTAssertFalse(app.buttons["campaign.level.2"].isEnabled,
                       "Stages beyond the unlocked frontier must not be selectable.")

        let nextAdventure = app.buttons["campaign.map.playCurrent"]
        XCTAssertTrue(nextAdventure.exists,
                      "The atlas must give the player one clear, accessible next-adventure action.")
        XCTAssertTrue(nextAdventure.label.localizedCaseInsensitiveContains("level"),
                      "The next-adventure action must identify its level in its accessible label.")
        nextAdventure.tap()
        XCTAssertTrue(app.buttons["levelStart.play"].waitForExistence(timeout: 8),
                      "Selecting a level must show the level card.")
        XCTAssertTrue(app.descendants(matching: .any)["levelStart.goals"].exists)
        for helper in ["rocket", "prism", "star"] {
            XCTAssertTrue(app.buttons["levelStart.helper.\(helper)"].exists)
        }
        attachVisualPreview(of: app, named: "03-level-start-briefing")
        app.buttons["levelStart.play"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["game.board"].waitForExistence(timeout: 8),
                      "The level-start Play action must launch the selected level.")
    }

    func testCampaignAtlasScrollsBetweenFirstAndLastRealm() {
        let app = XCUIApplication()
        launchApp(app, scenario: "--uitesting-home")

        app.buttons["home.map"].tap()
        let atlasScrollView = app.descendants(matching: .any)["campaign.map.scroll"]
        XCTAssertTrue(atlasScrollView.waitForExistence(timeout: 8),
                      "The full three-realm atlas must expose its vertical scroll container.")

        let firstNode = app.buttons["campaign.level.1"]
        let lastNode = app.buttons["campaign.level.30"]
        XCTAssertTrue(firstNode.waitForExistence(timeout: 5))
        XCTAssertTrue(lastNode.exists)
        XCTAssertFalse(lastNode.isEnabled,
                       "Players may preview the final realm by scrolling, but its nodes stay locked.")
        XCTAssertGreaterThan(firstNode.frame.midY, lastNode.frame.midY,
                       "Level 1 starts at the bottom of the continuous map and level 30 ends at the top.")

        // The journey climbs: dragging down reveals the realms above.
        for _ in 0..<8 {
            let nodeCenter = CGPoint(x: lastNode.frame.midX, y: lastNode.frame.midY)
            if atlasScrollView.frame.contains(nodeCenter) { break }
            atlasScrollView.swipeDown()
        }
        XCTAssertTrue(
            atlasScrollView.frame.contains(CGPoint(x: lastNode.frame.midX, y: lastNode.frame.midY)),
            "Players must be able to scroll all the way to the final campaign node."
        )

        for _ in 0..<8 {
            let nodeCenter = CGPoint(x: firstNode.frame.midX, y: firstNode.frame.midY)
            if atlasScrollView.frame.contains(nodeCenter) { break }
            atlasScrollView.swipeUp()
        }
        XCTAssertTrue(
            atlasScrollView.frame.contains(CGPoint(x: firstNode.frame.midX, y: firstNode.frame.midY)),
            "Players must be able to return to the beginning of the atlas."
        )
    }

    func testCampaignAtlasDockUsesIllustratedActionsAndFeedbackPanels() {
        let app = XCUIApplication()
        launchApp(app, scenario: "--uitesting-home")

        app.buttons["home.map"].tap()
        XCTAssertTrue(app.buttons["atlas.dock.shop"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["atlas.dock.powerUps"].exists)
        XCTAssertTrue(app.buttons["atlas.dock.map"].exists)
        XCTAssertTrue(app.buttons["atlas.dock.quests"].exists)
        XCTAssertTrue(app.buttons["atlas.dock.collection"].exists)

        app.buttons["atlas.dock.quests"].tap()
        XCTAssertTrue(app.staticTexts["Quests"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Crystal Grove")).firstMatch.exists)
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH %@", "daily.challenge.")).count, 3,
                       "The quest panel must list today's three challenges.")
        app.buttons["atlas.dock.sheet.close"].tap()

        app.buttons["atlas.dock.powerUps"].tap()
        XCTAssertTrue(app.staticTexts["Power-Ups"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Hammer")).firstMatch.exists)
        app.buttons["powers.tab.board"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Rainbow Gem")).firstMatch.waitForExistence(timeout: 5))
        attachVisualPreview(of: app, named: "09c-power-gems")
        app.buttons["powers.tab.boosters"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Hammer")).firstMatch.waitForExistence(timeout: 5))
        app.buttons["powers.booster.hammer"].tap()
        let close = app.buttons["gallery.spotlight"]
        XCTAssertTrue(close.waitForExistence(timeout: 5), "A tap on a card shows how the booster works.")
        let hammer = app.buttons["powers.buy.hammer"]
        XCTAssertTrue(hammer.waitForExistence(timeout: 5))
        let before = hammer.label
        hammer.tap()
        XCTAssertTrue(app.descendants(matching: .any)["powers.note"].waitForExistence(timeout: 3) || hammer.label != before,
                      "Buying must either fill the bag or say what is missing.")
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
        attachVisualPreview(of: app, named: "09b-boosters")
        app.buttons["atlas.dock.sheet.close"].tap()
    }

    func testCollectionShowsWhatThePlayerHasFound() {
        let app = XCUIApplication()
        launchApp(app, scenario: "--uitesting-home")

        let openCollection = app.buttons["home.collection"]
        XCTAssertTrue(openCollection.waitForExistence(timeout: 10))
        openCollection.tap()

        let gems = app.buttons["collection.family.gems"]
        XCTAssertTrue(gems.waitForExistence(timeout: 8))
        XCTAssertTrue(gems.label.contains(" of ") && gems.label.contains(" found"))
        for family in ["powers", "locks", "obstacles", "artifacts", "companions"] { XCTAssertTrue(app.buttons["collection.family.\(family)"].exists) }
        XCTAssertTrue(app.buttons["menu.collection"].exists, "The menu stays under the page.")
        attachVisualPreview(of: app, named: "05-collections")

        gems.tap()
        let ruby = app.buttons["collection.jewel.ruby"], close = app.buttons["gallery.spotlight"]
        XCTAssertTrue(ruby.waitForExistence(timeout: 5))
        ruby.tap()
        XCTAssertTrue(close.waitForExistence(timeout: 5), "A tap brings the piece close.")
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
        app.buttons["collection.back"].tap()

        XCTAssertTrue(app.buttons["collection.family.artifacts"].waitForExistence(timeout: 5))
        app.buttons["collection.family.artifacts"].tap()
        let castle = app.buttons["collection.artifact.10"]
        XCTAssertTrue(castle.waitForExistence(timeout: 5))
        XCTAssertTrue(castle.value as? String == "Found" || castle.value as? String == "Locked")
        attachVisualPreview(of: app, named: "06-collection-artifacts")

        app.buttons["collection.close"].tap()
        XCTAssertTrue(openCollection.waitForExistence(timeout: 5))
    }

    func testHomeLeadsBackIntoTheLevel() {
        let app = XCUIApplication()
        launchApp(app, scenario: "--uitesting-home")

        let play = app.buttons["home.play"]
        XCTAssertTrue(play.waitForExistence(timeout: 8))
        XCTAssertTrue(play.isHittable)
        for id in ["home.companion", "home.powerUps", "home.quests", "home.shop", "home.collection", "home.map", "home.profile", "home.settings",
                   "home.lives", "currency.coins", "currency.diamonds", "home.events", "home.inbox", "home.pass", "home.achievements"] {
            assertReachable(app.buttons[id], id, in: app)
        }
        attachVisualPreview(of: app, named: "08-home")
        app.buttons["home.events"].tap()
        XCTAssertTrue(app.buttons["events.close"].waitForExistence(timeout: 5))
        for event in ["blossom", "crystals", "treasure"] {
            let plate = app.descendants(matching: .any)["events.\(event)"]
            XCTAssertTrue(plate.exists)
            let prize = app.buttons["events.\(event).claim"]
            if prize.exists { XCTAssertTrue(plate.frame.insetBy(dx: -1, dy: -1).contains(prize.frame), "The prize and its button stay inside the plate.") }
        }
        attachVisualPreview(of: app, named: "10-events")
        app.buttons["events.close"].tap()
        XCTAssertTrue(play.waitForExistence(timeout: 5))
        app.buttons["home.powerUps"].tap()
        XCTAssertTrue(app.buttons["powers.tab.boosters"].waitForExistence(timeout: 5))
        attachVisualPreview(of: app, named: "09-power-ups")
        app.buttons["atlas.dock.sheet.close"].tap()
        XCTAssertTrue(play.waitForExistence(timeout: 5))
        play.tap()
        XCTAssertTrue(app.buttons["levelStart.play"].waitForExistence(timeout: 8), "A level that has not begun opens with its card.")
        app.buttons["levelStart.play"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["game.board"].waitForExistence(timeout: 8))
    }

    func testCampaignHomeRendersCoreHUD() {
        let app = XCUIApplication()
        launchApp(app)

        XCTAssertTrue(app.buttons["game.menu.open"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Level")).firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any)["game.moves"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["game.surge"].exists,
                      "The Prismatic Surge charge must be visible during play.")
        XCTAssertFalse(app.buttons["currency.coins"].exists, "Lives and coins are counted on Home, not during play.")
        attachVisualPreview(of: app, named: "01-home-gameplay")
    }

    /// Every tenth level belongs to the master of its kingdom, who stands under the board and never in the way.
    func testRealmMasterWaitsOnTheLastLevelOfItsKingdom() {
        let app = XCUIApplication()
        launchApp(app, scenario: "--uitesting-master")
        let board = app.descendants(matching: .any)["game.board"].firstMatch, master = app.descendants(matching: .any)["game.master"].firstMatch
        XCTAssertTrue(board.waitForExistence(timeout: 10))
        XCTAssertTrue(master.waitForExistence(timeout: 8))
        XCTAssertEqual(master.label, "Oakheart, Master of the Emerald Kingdom")
        XCTAssertEqual(master.value as? String, "100 percent heart left")
        XCTAssertGreaterThan(master.frame.minY, board.frame.maxY - 14)
        XCTAssertTrue(app.buttons["booster.bag"].isHittable)
        attachVisualPreview(of: app, named: "31-realm-master")
    }

    /// The masters beaten so far leave a gift in the Inbox and stand among the friends.
    func testBeatenMastersGiveAGiftAndJoinTheCompanions() {
        let app = XCUIApplication()
        launchApp(app, scenario: "--uitesting-second-journey")
        let inbox = app.buttons["home.inbox"]
        XCTAssertTrue(inbox.waitForExistence(timeout: 10))
        inbox.tap()
        let gift = app.buttons["inbox.claim.master.10"], list = app.descendants(matching: .any)["inbox.list"].firstMatch
        XCTAssertTrue(list.waitForExistence(timeout: 8))
        // On a busy Mac a swipe can turn into a fling, so look where the gift is and go back when it was passed.
        for _ in 0..<24 where !(gift.exists && gift.isHittable) {
            if gift.exists, gift.frame.midY < list.frame.minY + 20 { list.swipeDown(velocity: .slow) } else { list.swipeUp(velocity: .slow) }
        }
        XCTAssertTrue(gift.isHittable, "gift there: \(gift.exists) at \(gift.exists ? gift.frame : .zero), list \(list.frame), letters \(list.buttons.allElementsBoundByIndex.map { "\($0.identifier) \(Int($0.frame.minY))" })")
        attachVisualPreview(of: app, named: "32-master-gift")
        gift.tap()
        XCTAssertTrue(gift.waitForNonExistence(timeout: 6), "A gift is given once.")
        app.buttons["inbox.close"].tap()
        let collection = app.buttons["home.collection"]
        XCTAssertTrue(collection.waitForExistence(timeout: 6))
        collection.tap()
        let friends = app.buttons["collection.family.companions"]
        XCTAssertTrue(friends.waitForExistence(timeout: 8))
        friends.tap()
        let oakheart = app.buttons["collection.master.oakheart"]
        XCTAssertTrue(oakheart.waitForExistence(timeout: 6))
        XCTAssertEqual(oakheart.value as? String, "Found")
        for friend in ["spark", "petal", "nova", "skye", "wizard"] { XCTAssertTrue(app.buttons["collection.companion.\(friend)"].exists, friend) }
        attachVisualPreview(of: app, named: "33-companions")
    }

    func testWinResultCanAdvanceToNextLevel() {
        let app = XCUIApplication()
        launchApp(app, scenario: "--uitesting-win")

        XCTAssertTrue(app.staticTexts["REALM RESTORED!"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["result.stars"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["result.goals"].exists)
        XCTAssertTrue(app.buttons["result.close"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["result.won"].descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", "coin")).firstMatch.exists, "No coins on the result page.")
        let nextLevel = app.buttons["NEXT LEVEL"]
        XCTAssertTrue(nextLevel.exists)
        nextLevel.tap()

        XCTAssertTrue(app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@", "Level 2")
        ).firstMatch.waitForExistence(timeout: 5))
        app.buttons["levelStart.play"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["game.board"].waitForExistence(timeout: 8))
    }

    func testVictorySummaryWaitsForTurnAnimationToSettle() {
        let app = XCUIApplication()
        launchApp(app, scenario: "--uitesting-win-after-turn")

        let triggerTurn = app.buttons["uitest.triggerTurn"]
        XCTAssertTrue(triggerTurn.waitForExistence(timeout: 10))
        triggerTurn.tap()
        XCTAssertTrue(app.descendants(matching: .any)["uitest.animation.running"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["REALM RESTORED!"].exists,
                       "The result must not cover the board while its turn events are still animating.")
        XCTAssertTrue(app.staticTexts["REALM RESTORED!"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["NEXT LEVEL"].exists)
    }

    func testChapterMilestoneVictoryShowsLandmarkAndBonusReward() {
        let app = XCUIApplication()
        launchApp(app, scenario: "--uitesting-win-milestone")
        XCTAssertTrue(app.staticTexts["REALM RESTORED!"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["result.milestone"].label, "Heart-tree castle awakens")
        XCTAssertTrue(app.descendants(matching: .any)["result.stars"].label.contains("3 out of 3"))
    }

    func testCampaignAtlasShowsEarnedStarsAndRestorationState() {
        let app = XCUIApplication()
        launchApp(app, scenario: "--uitesting-campaign-progress")
        app.buttons["home.map"].tap()
        let firstLevel = app.buttons["campaign.level.1"]
        XCTAssertTrue(firstLevel.waitForExistence(timeout: 10))
        XCTAssertTrue(firstLevel.label.contains("3 stars"))
        XCTAssertEqual(app.staticTexts["campaign.restoration.chapter.1"].label, "4/4 LANDMARKS RESTORED")
        XCTAssertEqual(app.staticTexts["campaign.restoration.chapter.2"].label, "0/4 LANDMARKS RESTORED")
        let map = app.scrollViews["campaign.map.scroll"].firstMatch, play = app.buttons["campaign.map.playCurrent"]
        for _ in 0..<4 { map.swipeUp() }
        XCTAssertLessThan(firstLevel.frame.maxY, play.frame.minY + 6, "Level 1 can stand clear of the Play button.")
        XCTAssertTrue(firstLevel.isHittable)
        let highest = app.buttons["campaign.level.25"]
        app.buttons["atlas.kingdom.3"].tap()
        expectation(for: NSPredicate { _, _ in highest.exists && highest.frame.midY > 120 && highest.frame.midY < app.frame.maxY - 120 }, evaluatedWith: nil)
        waitForExpectations(timeout: Self.patience)
        app.buttons["atlas.kingdom.1"].tap()
        let fifth = app.buttons["campaign.level.5"]
        expectation(for: NSPredicate { _, _ in fifth.isHittable }, evaluatedWith: nil)
        waitForExpectations(timeout: Self.patience)
    }

    func testLossWithNoLivesRoutesToTreasureShop() {
        let app = XCUIApplication()
        launchApp(app, scenario: "--uitesting-loss")

        // A player who can pay is offered five more moves first. Turning that down shows what was missed.
        if app.staticTexts["Out of Moves!"].waitForExistence(timeout: 10) {
            XCTAssertTrue(app.buttons["result.keepPlaying"].exists)
            app.buttons["result.close"].tap()
        }
        XCTAssertTrue(app.staticTexts["Level Failed!"].waitForExistence(timeout: 10))
        let restoreLives = app.buttons["Get lives"]
        XCTAssertTrue(restoreLives.exists)
        XCTAssertTrue(app.staticTexts["result.objective-gap"].exists,
                      "Defeat must show the remaining objective gap for a fair retry.")
        restoreLives.tap()

        XCTAssertTrue(app.descendants(matching: .any)["shop.sheet"].waitForExistence(timeout: 20))
    }

    func testSettingsCanOpenAndDismiss() {
        let app = XCUIApplication()
        launchApp(app)

        let menuButton = app.buttons["game.menu.open"]
        XCTAssertTrue(menuButton.waitForExistence(timeout: 10))
        menuButton.tap()

        let settingsEntry = app.buttons["Sound & Settings"]
        XCTAssertTrue(settingsEntry.waitForExistence(timeout: 5),
                      "The illustrated game menu must expose Settings as a game action.")
        assertReachable(settingsEntry, "Sound & Settings", in: app)
        XCTAssertLessThan(settingsEntry.frame.height, 80,
                          "The Settings hit frame must match the illustrated button.")
        let resumeEntry = app.buttons["Resume"]
        let atlasEntry = app.buttons["Quit to Map"]
        let restartEntry = app.buttons["Restart Level"]
        let goalsEntry = app.buttons["Level Goals"]
        XCTAssertTrue(resumeEntry.exists)
        XCTAssertTrue(atlasEntry.exists)
        XCTAssertTrue(restartEntry.exists)
        XCTAssertTrue(goalsEntry.exists)
        XCTAssertTrue([settingsEntry, resumeEntry, atlasEntry, restartEntry, goalsEntry].allSatisfy { $0.isHittable },
                      "Every illustrated menu action must remain independently reachable.")
        for entry in [settingsEntry, resumeEntry, atlasEntry, restartEntry, goalsEntry] {
            XCTAssertLessThan(entry.frame.height, 80,
                              "Menu hit targets must stay aligned to their authored illustrated button surfaces.")
        }
        attachVisualPreview(of: app, named: "01-game-menu")
        app.buttons["game.menu.goals"].tap()
        XCTAssertTrue(app.buttons["level.goals.done"].waitForExistence(timeout: 5), "Level Goals must open from the menu.")
        app.buttons["level.goals.done"].tap()
        XCTAssertTrue(settingsEntry.waitForExistence(timeout: 5))
        settingsEntry.tap()

        let doneButton = app.buttons["Close settings"]
        XCTAssertTrue(doneButton.waitForExistence(timeout: 5),
                      "The illustrated Settings screen must expose its close medallion.")
        XCTAssertTrue(app.buttons["Vibration"].exists,
                      "Haptic feedback must have an independent accessibility setting.")
        XCTAssertTrue(app.descendants(matching: .any)["settings.audio.music"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["settings.audio.effects"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["settings.audio.ambience"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["settings.audio.haptics"].exists)

        let powerSaving = app.buttons["Power Saving"]
        let powerBefore = powerSaving.value as? String
        powerSaving.tap()
        XCTAssertNotEqual(powerSaving.value as? String, powerBefore, "Power Saving must be a working switch.")
        powerSaving.tap()

        app.buttons["Language"].tap()
        XCTAssertTrue(app.buttons["settings.openSystem"].waitForExistence(timeout: 5))
        app.buttons["Back to settings"].tap()
        app.buttons["Help & Support"].tap()
        XCTAssertTrue(app.buttons["Restore Purchases"].waitForExistence(timeout: 5),
                      "Help must expose StoreKit restore through the illustrated control.")
        app.buttons["Back to settings"].tap()
        app.buttons["Accessibility"].tap()
        XCTAssertTrue(app.staticTexts["VoiceOver"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Reduce Motion"].exists,
                      "Accessibility settings must describe the system motion preference.")
        XCTAssertTrue(app.staticTexts["Gem Recognition"].exists,
                      "Accessibility settings must explain shape-plus-colour gem recognition.")
        XCTAssertTrue(app.descendants(matching: .any)["settings.volume.music"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["settings.volume.effects"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["settings.volume.ambience"].exists)
        app.buttons["Back to settings"].tap()

        attachVisualPreview(of: app, named: "02-settings")
        doneButton.tap()
        XCTAssertTrue(app.buttons["Resume"].waitForExistence(timeout: 5),
                      "Closing Settings should return to the game menu.")
        app.buttons["Resume"].tap()
        XCTAssertTrue(menuButton.waitForExistence(timeout: 5))
    }

    func testAudioSettingsExposeIndependentMusicEffectsAndRealmAmbience() {
        let app = XCUIApplication()
        launchApp(app)

        let menuButton = app.buttons["game.menu.open"]
        XCTAssertTrue(menuButton.waitForExistence(timeout: 10))
        menuButton.tap()
        let settingsEntry = app.buttons["Sound & Settings"]
        XCTAssertTrue(settingsEntry.waitForExistence(timeout: 5))
        settingsEntry.tap()

        XCTAssertTrue(app.descendants(matching: .any)["settings.screen"].waitForExistence(timeout: 5),
                      "Audio preferences must use the illustrated Settings screen.")
        let music = app.buttons["Music"]
        let effects = app.buttons["Sound Effects"]
        let ambience = app.buttons["Realm Ambience"]
        XCTAssertTrue(music.waitForExistence(timeout: 8))
        XCTAssertTrue(effects.exists, "Effects must be independently configurable.")
        XCTAssertTrue(ambience.exists, "Realm ambience must have its own independent setting.")
        for (row, name) in [(music, "Music"), (effects, "Sound Effects"), (ambience, "Realm Ambience")] { assertReachable(row, name, in: app) }

        let initialMusicState = music.value as? String
        let initialEffectsState = effects.value as? String
        let initialAmbienceState = ambience.value as? String

        music.tap()
        let musicChanged = expectation(for: NSPredicate(format: "value != %@", initialMusicState ?? ""), evaluatedWith: music)
        wait(for: [musicChanged], timeout: 40)
        XCTAssertEqual(effects.value as? String, initialEffectsState)
        XCTAssertEqual(ambience.value as? String, initialAmbienceState)
        music.tap()
        let musicRestored = expectation(for: NSPredicate(format: "value == %@", initialMusicState ?? ""), evaluatedWith: music)
        wait(for: [musicRestored], timeout: 40)

        effects.tap()
        let effectsChanged = expectation(for: NSPredicate(format: "value != %@", initialEffectsState ?? ""), evaluatedWith: effects)
        wait(for: [effectsChanged], timeout: 40)
        XCTAssertEqual(music.value as? String, initialMusicState)
        XCTAssertEqual(ambience.value as? String, initialAmbienceState)
        effects.tap()
        let effectsRestored = expectation(for: NSPredicate(format: "value == %@", initialEffectsState ?? ""), evaluatedWith: effects)
        wait(for: [effectsRestored], timeout: 40)

        ambience.tap()
        let ambienceChanged = expectation(for: NSPredicate(format: "value != %@", initialAmbienceState ?? ""), evaluatedWith: ambience)
        wait(for: [ambienceChanged], timeout: 40)
        XCTAssertNotEqual(ambience.value as? String, initialAmbienceState,
                          "Toggling ambience must change only the ambience preference.")
        XCTAssertEqual(music.value as? String, initialMusicState)
        XCTAssertEqual(effects.value as? String, initialEffectsState)
        ambience.tap()
        let ambienceRestored = expectation(for: NSPredicate(format: "value == %@", initialAmbienceState ?? ""), evaluatedWith: ambience)
        wait(for: [ambienceRestored], timeout: 40)
        XCTAssertEqual(ambience.value as? String, initialAmbienceState)
    }

    func testCampaignCanRelaunchAndRestoreHome() {
        let app = XCUIApplication()
        launchApp(app)
        XCTAssertTrue(app.buttons["game.menu.open"].waitForExistence(timeout: 10))

        app.terminate()
        launchApp(app, resetState: false)

        XCTAssertTrue(app.buttons["game.menu.open"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["game.moves"].exists)
    }


    func testVoiceOverBoardExposesAllCellsAndSelectionState() {
        let app = XCUIApplication()
        launchApp(app, voiceOver: true)

        let board = app.descendants(matching: .any)["game.board"]
        XCTAssertTrue(board.waitForExistence(timeout: 10))

        let cells = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "game.cell.")
        )
        XCTAssertEqual(cells.count, 64, "VoiceOver mode must expose all 64 board cells.")

        let firstCell = app.buttons["game.cell.0.0"]
        XCTAssertTrue(firstCell.exists)
        XCTAssertTrue(firstCell.label.contains("gem"),
                      "Gem identity must be announced independently of its colour.")
        firstCell.tap()
        let selectedCell = app.buttons["game.cell.0.0"]
        let selectedState = expectation(
            for: NSPredicate(format: "value == %@", "Selected"),
            evaluatedWith: selectedCell
        )
        wait(for: [selectedState], timeout: 10)
        XCTAssertEqual(selectedCell.value as? String, "Selected")

        let adjacentCell = app.buttons["game.cell.0.1"]
        XCTAssertTrue(adjacentCell.exists)
        adjacentCell.tap()
        let clearedCell = app.buttons["game.cell.0.0"]
        let clearedState = expectation(
            for: NSPredicate(format: "value == %@", "Not selected"),
            evaluatedWith: clearedCell
        )
        wait(for: [clearedState], timeout: 10)
        XCTAssertEqual(app.buttons["game.cell.0.1"].value as? String, "Not selected",
                       "The second cell must also be unselected once the swap gesture is resolved.")
    }

    func testBoardAndBoostersExposeAccessibleControls() {
        let app = XCUIApplication()
        launchApp(app)

        XCTAssertTrue(app.descendants(matching: .any)["game.board"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["booster.rockets"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["booster.rockets"].isHittable, "The horn is always at hand.")
        XCTAssertTrue(app.buttons["booster.blast"].isHittable, "The Star Bomb floats in the orb.")
        app.buttons["booster.bag"].tap()
        XCTAssertTrue(app.buttons["booster.bag.close"].waitForExistence(timeout: 4))
        for booster in ["hammer", "rockets", "blast", "prism", "swarm", "wand", "gift", "crate", "shuffle", "key", "meteor", "potion"] {
            assertReachable(app.buttons["booster.\(booster)"].firstMatch, "\(booster) in the bag", in: app)
        }
        attachVisualPreview(of: app, named: "03b-booster-bag")
        app.buttons["booster.bag.close"].tap()
        XCTAssertTrue(app.buttons["booster.bag"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["game.hint"].exists)
        attachVisualPreview(of: app, named: "03-board-and-boosters")
    }

    func testInterruptionDuringActiveTurnReconcilesFinalBoard() {
        let app = XCUIApplication()
        launchApp(app, scenario: "--uitesting-trigger-turn")

        let board = app.descendants(matching: .any)["game.board"]
        XCTAssertTrue(board.waitForExistence(timeout: 10))
        let triggerTurn = app.buttons["uitest.triggerTurn"]
        XCTAssertTrue(triggerTurn.waitForExistence(timeout: 5))
        triggerTurn.tap()
        XCTAssertTrue(app.descendants(matching: .any)["uitest.animation.running"].waitForExistence(timeout: 10),
                      "The fixture must start a legal turn when the UI test explicitly triggers it.")

        // Interrupt while the ordered event queue is deliberately held at its swap checkpoint.
        XCUIDevice.shared.press(.home)
        app.activate()

        XCTAssertTrue(app.buttons["game.menu.open"].waitForExistence(timeout: 10))
        XCTAssertTrue(board.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["booster.rockets"].exists)
        XCTAssertTrue(app.buttons["game.hint"].exists)
    }

    func testForegroundRecoveryRestoresCampaignAfterInterruption() {
        let app = XCUIApplication()
        launchApp(app)
        XCTAssertTrue(app.buttons["game.menu.open"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["game.board"].exists)

        XCUIDevice.shared.press(.home)
        app.activate()

        XCTAssertTrue(app.buttons["game.menu.open"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["game.moves"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["game.board"].exists)
        XCTAssertTrue(app.buttons["booster.rockets"].exists)
    }

    func testRestartLevelReturnsToPlay() {
        let app = XCUIApplication()
        launchApp(app)

        let menuButton = app.buttons["game.menu.open"]
        XCTAssertTrue(menuButton.waitForExistence(timeout: 10))
        menuButton.tap()
        let restart = app.buttons["game.menu.restart"]
        XCTAssertTrue(restart.waitForExistence(timeout: 5))
        restart.tap()
        XCTAssertTrue(app.descendants(matching: .any)["game.board"].waitForExistence(timeout: 5))
        XCTAssertTrue(restart.waitForNonExistence(timeout: 5),
                      "Restarting before the first move is free, so it must not ask for confirmation.")
    }

    func testTreasureShopCanOpenAndDismiss() {
        let app = XCUIApplication()
        launchApp(app, scenario: "--uitesting-home")

        let shopButton = app.buttons["home.shop"]
        XCTAssertTrue(shopButton.waitForExistence(timeout: 10))
        XCTAssertTrue(shopButton.isHittable,
                      "The Treasure Shop button must be tappable inside its name plate on the dock.")
        XCTAssertLessThan(shopButton.frame.height, 100,
                          "The Treasure Shop button must not inherit the sprite atlas geometry.")
        shopButton.tap()

        let doneButton = app.buttons["shop.done"]
        XCTAssertTrue(doneButton.waitForExistence(timeout: 5),
                      "The Treasure Shop sheet must expose its identified Done action.")
        XCTAssertTrue(doneButton.isHittable,
                      "The Shop close button must be a reachable illustrated control.")
        attachVisualPreview(of: app, named: "04-treasure-shop")
        for tab in ["bundles", "boosters", "lives", "featured"] {
            app.buttons["shop.tab.\(tab)"].tap()
            XCTAssertTrue(app.buttons["shop.tab.\(tab)"].isSelected)
        }
        XCTAssertTrue(app.buttons["shop.value"].exists)
        doneButton.tap()
        XCTAssertTrue(shopButton.waitForExistence(timeout: 5))
    }
}
