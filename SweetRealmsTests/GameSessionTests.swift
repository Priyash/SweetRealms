import SpriteKit
import XCTest
import GameCore
@testable import SweetRealms

@MainActor
final class GameSessionTests: XCTestCase {
    private func isolatedDefaults() -> UserDefaults {
        let name = "SweetRealmsTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private func makeSession(
        defaults: UserDefaults,
        now: Date = Date(timeIntervalSince1970: 2_000_000_000)
    ) -> GameSession {
        GameSession(defaults: defaults, now: { now }, startsLifeTimer: false)
    }

    private func overwriteActiveSave(
        defaults: UserDefaults,
        fields: [String: Any]
    ) throws {
        let data = try XCTUnwrap(defaults.data(forKey: "sr.activeLevel.v1"))
        var save = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        fields.forEach { save[$0.key] = $0.value }
        defaults.set(try JSONSerialization.data(withJSONObject: save), forKey: "sr.activeLevel.v1")
    }

    func testMotesStayWithTheirFlowersAndComeBackAfterABurst() {
        let beds = [MoteField.Bed(middle: CGPoint(x: 80, y: 700), reach: 36), MoteField.Bed(middle: CGPoint(x: 300, y: 120), reach: 30)]
        var field = MoteField(beds: beds, each: 11)
        XCTAssertEqual(field.motes.count, 22)
        func farthest() -> CGFloat { field.motes.map { hypot($0.position.x - beds[$0.bed].middle.x, $0.position.y - beds[$0.bed].middle.y) / beds[$0.bed].reach }.max() ?? 0 }
        for _ in 0..<3_600 { field.advance(1.0 / 60) }
        XCTAssertLessThan(farthest(), 2.2, "After a minute every mote is still around its flowers.")
        XCTAssertGreaterThan(field.motes.map { hypot($0.velocity.dx, $0.velocity.dy) }.max() ?? 0, 3, "They keep moving.")
        field.blow(from: CGPoint(x: 80, y: 690), power: 1)
        for _ in 0..<20 { field.advance(1.0 / 60) }
        XCTAssertGreaterThan(farthest(), 1.6, "A burst scatters them.")
        for _ in 0..<480 { field.advance(1.0 / 60) }
        XCTAssertLessThan(farthest(), 2.2, "And the bed gathers them again.")
        var empty = MoteField(beds: [], each: 11)
        empty.advance(1)
        XCTAssertTrue(empty.motes.isEmpty)
    }

    func testNarrowCountersShortenNumbersAndNeverRoundUp() {
        XCTAssertEqual(750.short, "750")
        XCTAssertEqual(12_490.short, "12.4K")
        XCTAssertEqual(124_999.short, "124K")
        XCTAssertEqual(999_999.short, "999K")
        XCTAssertEqual(1_250_000.short, "1.2M")
    }

    func testVictoryAwardsMoveBasedStarsAndPersistsThem() throws {
        for (remainingMoves, expectedStars) in [(10, 3), (5, 2), (3, 1)] {
            let defaults = isolatedDefaults()
            let initial = makeSession(defaults: defaults)
            try overwriteActiveSave(defaults: defaults, fields: [
                "score": initial.targetScore, "moves": remainingMoves + 1, "movesUsed": initial.definition.moves - remainingMoves - 1
            ])
            let session = makeSession(defaults: defaults)
            let move = try XCTUnwrap(session.engine.hint())
            XCTAssertTrue(session.swap(move.0, move.1).isValid)
            XCTAssertEqual(session.status, .won)
            XCTAssertEqual(session.lastVictoryStars, expectedStars)
            XCTAssertEqual(session.stars(for: 1), expectedStars)
            XCTAssertEqual(makeSession(defaults: defaults).stars(for: 1), expectedStars)
        }
    }

    func testReplayingALevelKeepsTheBestStarRating() throws {
        let defaults = isolatedDefaults()
        let initial = makeSession(defaults: defaults)
        try overwriteActiveSave(defaults: defaults, fields: ["score": initial.targetScore, "moves": 11, "movesUsed": initial.definition.moves - 11])
        let firstRun = makeSession(defaults: defaults)
        let firstMove = try XCTUnwrap(firstRun.engine.hint())
        XCTAssertTrue(firstRun.swap(firstMove.0, firstMove.1).isValid)
        XCTAssertEqual(firstRun.stars(for: 1), 3)

        firstRun.selectLevel(1)
        try overwriteActiveSave(defaults: defaults, fields: ["score": firstRun.targetScore, "moves": 4, "movesUsed": firstRun.definition.moves - 4])
        let replay = makeSession(defaults: defaults)
        let replayMove = try XCTUnwrap(replay.engine.hint())
        XCTAssertTrue(replay.swap(replayMove.0, replayMove.1).isValid)
        XCTAssertEqual(replay.lastVictoryStars, 1)
        XCTAssertEqual(replay.stars(for: 1), 3)
    }

    /// Wins level 1 on the next swap, with so many of its own moves left and so many points.
    private func win(_ defaults: UserDefaults, movesLeft: Int, extra: Int = 0, score: Int? = nil) throws -> GameSession {
        let before = makeSession(defaults: defaults)
        if before.status != .playing || before.level != 1 { before.selectLevel(1) }
        try overwriteActiveSave(defaults: defaults, fields: ["score": score ?? before.targetScore, "moves": movesLeft + extra + 1, "movesUsed": before.definition.moves - movesLeft - 1])
        let session = makeSession(defaults: defaults), move = try XCTUnwrap(session.engine.hint())
        XCTAssertTrue(session.swap(move.0, move.1).isValid)
        XCTAssertEqual(session.status, .won)
        return session
    }

    func testABeautifulWinEarnsStarsWithoutSparingMoves() throws {
        let rule = LevelDesign.definition(for: 1).config.starRule
        XCTAssertEqual(try win(isolatedDefaults(), movesLeft: 0, score: try XCTUnwrap(rule.threeScore)).lastVictoryStars, 3)
        XCTAssertEqual(try win(isolatedDefaults(), movesLeft: 0, score: try XCTUnwrap(rule.twoScore)).lastVictoryStars, 2)
    }

    func testExtraMovesWinTheLevelButNoStars() throws {
        let session = try win(isolatedDefaults(), movesLeft: -4, extra: 9)
        XCTAssertEqual(session.lastVictoryStars, 1)
        XCTAssertEqual(session.victoryNote, "Win within \(session.definition.moves) moves for more stars")
    }

    func testEveryNewStarPaysOnceAndReplaysPayLittle() throws {
        let defaults = isolatedDefaults(), first = try win(defaults, movesLeft: 0)
        XCTAssertEqual(first.lastVictoryStars, 1)
        XCTAssertEqual(first.victoryRewardCoins, 1_900)
        XCTAssertNotNil(first.victoryNote)
        let better = try win(defaults, movesLeft: 20)
        XCTAssertEqual(better.victoryRewardCoins, 200 + 600)
        let again = try win(defaults, movesLeft: 20)
        XCTAssertEqual(again.victoryRewardCoins, 200)
        XCTAssertEqual(again.coins, 1_900 + 800 + 200)
    }

    func testBestScoreOfALevelIsKept() throws {
        let defaults = isolatedDefaults(), high = try win(defaults, movesLeft: 0, score: 60_000), best = try XCTUnwrap(high.best(for: 1))
        XCTAssertGreaterThanOrEqual(best, 60_000)
        let low = try win(defaults, movesLeft: 0)
        XCTAssertEqual(low.best(for: 1), best)
        XCTAssertEqual(low.totalBestScore, best)
    }

    func testStarsFillChestsThatCanBeOpenedOnce() {
        let session = makeSession(defaults: isolatedDefaults())
        session.absorb(PlayerBackup(highestLevel: 9, stars: Dictionary(uniqueKeysWithValues: (1...8).map { ($0, 3) })))
        XCTAssertEqual(session.starChestsWaiting, 1)
        let coins = session.coins, chest = session.nextStarChest
        session.openStarChest()
        session.openStarChest()
        XCTAssertEqual(session.coins, coins + chest.coins)
        XCTAssertEqual(session.stock(of: chest.booster), Booster.packSize)
        XCTAssertEqual(session.starChestsWaiting, 0)
    }

    func testAWinningStreakLeavesGiftsAndALossCostsOnlyOneStep() {
        XCTAssertEqual(WinStreak.gifts(for: 2), [])
        XCTAssertEqual(WinStreak.gifts(for: 3), [.rocket])
        XCTAssertEqual(WinStreak.gifts(for: 9).count, 3)
        XCTAssertEqual(WinStreak.afterLoss(9), 6)
        XCTAssertEqual(WinStreak.afterLoss(30), 6)
        XCTAssertEqual(WinStreak.afterLoss(1), 0)

        let defaults = isolatedDefaults()
        defaults.set(3, forKey: "sr.winStreak.v1")
        defaults.set(5, forKey: "sr.highestUnlockedLevel")
        let session = makeSession(defaults: defaults)
        session.selectLevel(5)
        XCTAssertEqual(session.streakGifts, [.rocket])
        XCTAssertTrue(session.engine.board.joined().contains { $0?.power == .column })
        XCTAssertTrue(session.canPlantHelpers, "A gift does not use up the player's own choice.")
    }

    func testTheDailyTreasureGrowsAndWaitsForAMissedDay() {
        let defaults = isolatedDefaults(), day: TimeInterval = 24 * 60 * 60, start = 2_000_000_000.0
        var expected = 0
        // Collected on every third day only.
        for (index, coins) in DailyTreasure.coins.enumerated() {
            let session = makeSession(defaults: defaults, now: Date(timeIntervalSince1970: start + Double(index) * day * 3))
            XCTAssertEqual(session.dailyTreasureDay, index + 1)
            session.claimDailyReward()
            session.claimDailyReward()
            expected += coins
            XCTAssertEqual(session.coins, expected)
        }
        let after = makeSession(defaults: defaults, now: Date(timeIntervalSince1970: start + 40 * day))
        XCTAssertEqual(after.dailyTreasureDay, 1)
        XCTAssertEqual(after.boosterStock.values.reduce(0, +), Booster.packSize, "The seventh day adds a pack.")
    }

    func testEveryJourneyCoversItsFiftyLevels() {
        XCTAssertEqual(Journey(level: 50).index, 0)
        XCTAssertEqual(Journey(level: 51).index, 1)
        XCTAssertEqual(Journey(level: 51).levels, 51...100)
        XCTAssertEqual(Journey.place(of: 100), 50)
        XCTAssertEqual(Journey(level: 51).reached(by: 50), 0)
        XCTAssertEqual(Journey(level: 51).reached(by: 62), 12)
        XCTAssertEqual(Journey(level: 1).reached(by: 62), 50)
        XCTAssertEqual(Journey(level: 51).stars(in: [50: 3, 51: 2, 100: 1, 101: 3]), [1: 2, 50: 1])
        XCTAssertEqual([31, 41, 61, 150].map(AtlasRealm.containing(level:)), [.sapphire, .ember, .crystal, .ember])
    }

    private final class PretendCloud: BackupStore {
        var kept: [String: Data] = [:]
        func data(forKey key: String) -> Data? { kept[key] }
        func set(_ data: Data?, forKey key: String) { kept[key] = data }
        func synchronize() -> Bool { true }
    }

    func testANewPhoneReceivesProgressAndCoinsExactlyOnce() throws {
        let cloud = PretendCloud(), old = try win(isolatedDefaults(), movesLeft: 20)
        old.addCoins(400)
        let coins = old.coins
        CloudSave(store: cloud, isAvailable: true).save(old)

        let defaults = isolatedDefaults(), new = makeSession(defaults: defaults)
        CloudSave(store: cloud, isAvailable: true).start(with: new)
        XCTAssertEqual(new.level, 2)
        XCTAssertEqual(new.stars(for: 1), 3)
        XCTAssertEqual(new.coins, coins)

        let relaunched = makeSession(defaults: defaults)
        CloudSave(store: cloud, isAvailable: true).start(with: relaunched)
        XCTAssertEqual(relaunched.coins, coins, "The same coins must not arrive twice.")
        CloudSave(store: cloud, isAvailable: true).start(with: old)
        XCTAssertEqual(old.coins, coins, "The first phone must not be paid with its own coins.")
    }

    func testAnUntouchedPhoneNeverOverwritesTheBackup() throws {
        let cloud = PretendCloud()
        CloudSave(store: cloud, isAvailable: true).save(makeSession(defaults: isolatedDefaults()))
        XCTAssertTrue(cloud.kept.isEmpty)
    }

    func testChapterFinalesExposeRestorationCelebrationAndBonus() {
        let defaults = isolatedDefaults()
        defaults.set(10, forKey: "sr.level")
        let session = makeSession(defaults: defaults)
        session.configureTerminalStateForUITesting(.won, levelNumber: 10)
        XCTAssertEqual(session.victoryMilestoneTitle, "Heart-tree castle awakens")
        XCTAssertEqual(session.victoryRewardCoins, 6_500, "First win, three new stars and the realm bonus.")
        XCTAssertEqual(session.lastVictoryStars, 3)
    }

    func testChapterFinaleActuallyGrantsTheRestorationBonusExactlyOnce() throws {
        let defaults = isolatedDefaults()
        defaults.set(10, forKey: "sr.level")
        let session = makeSession(defaults: defaults)
        let startingCoins = session.coins
        session.configureReadyToWinForUITesting(levelNumber: 10)
        let move = try XCTUnwrap(session.engine.hint())
        XCTAssertTrue(session.swap(move.0, move.1).isValid)

        XCTAssertEqual(session.status, .won)
        XCTAssertEqual(session.victoryMilestoneTitle, "Heart-tree castle awakens")
        XCTAssertEqual(session.coins, startingCoins + 6_500)

        let restored = makeSession(defaults: defaults)
        XCTAssertEqual(restored.coins, startingCoins + 6_500,
                       "Relaunching a completed chapter finale must not grant the bonus twice.")
    }

    func testRealmLandmarkRestorationFollowsCompletedCampaignProgress() {
        let defaults = isolatedDefaults()
        defaults.set(11, forKey: "sr.highestUnlockedLevel")
        let session = makeSession(defaults: defaults)
        XCTAssertEqual(session.completedCampaignLevels, 10)
        XCTAssertEqual(session.restoredLandmarkCount(in: 1), 4)
        XCTAssertEqual(session.restoredLandmarkCount(in: 2), 0)
        XCTAssertEqual(session.restoredLandmarkCount(in: 3), 0)
    }

    /// Stars and levels of the second and third journey count as well as those of the first.
    func testProgressCountsEveryJourney() {
        let defaults = isolatedDefaults()
        defaults.set(46, forKey: "sr.highestUnlockedLevel")
        defaults.set(["1": 3, "30": 2, "31": 3, "45": 1], forKey: "sr.levelStars.v1")
        let session = makeSession(defaults: defaults)
        XCTAssertEqual(GameSession.campaignLength, 150)
        XCTAssertEqual(session.completedCampaignLevels, 45)
        XCTAssertEqual(session.totalCampaignStars, 9)
        XCTAssertEqual(session.totalStars, 9)
    }

    func testActiveLevelRoundTripsBoardCountersAndGemIdentities() throws {
        let defaults = isolatedDefaults()
        let session = makeSession(defaults: defaults)
        let move = try XCTUnwrap(session.engine.hint())
        let result = session.swap(move.0, move.1)
        XCTAssertTrue(result.isValid)

        let restored = makeSession(defaults: defaults)
        XCTAssertEqual(restored.level, session.level)
        XCTAssertEqual(restored.score, session.score)
        XCTAssertEqual(restored.moves, session.moves)
        XCTAssertEqual(restored.collectedCount, session.collectedCount)
        XCTAssertEqual(restored.status, session.status)
        XCTAssertEqual(restored.engine.board, session.engine.board)
        XCTAssertEqual(restored.engine.blockers, session.engine.blockers)
        XCTAssertEqual(
            restored.engine.board.flatMap { $0 }.compactMap { $0?.id },
            session.engine.board.flatMap { $0 }.compactMap { $0?.id }
        )
    }

    func testCorruptActiveSaveFallsBackToPlayableCurrentLevel() {
        let defaults = isolatedDefaults()
        defaults.set(6, forKey: "sr.level")
        defaults.set(Data([0xFF, 0x00, 0xA5]), forKey: "sr.activeLevel.v1")

        let session = makeSession(defaults: defaults)

        XCTAssertEqual(session.level, 6)
        XCTAssertEqual(session.status, .playing)
        XCTAssertGreaterThan(session.moves, 0)
        XCTAssertTrue(session.engine.isPlayable)
        XCTAssertTrue(session.engine.matches(in: session.engine.board).isEmpty)
    }

    func testCampaignUnlockFrontierAndWorldMapSelectionPersist() throws {
        let defaults = isolatedDefaults()
        defaults.set(3, forKey: "sr.level")
        defaults.set(5, forKey: "sr.highestUnlockedLevel")
        let session = makeSession(defaults: defaults)

        XCTAssertEqual(session.level, 3)
        XCTAssertEqual(session.highestUnlockedLevel, 5)

        let currentBoard = session.engine.board
        let currentMoves = session.moves
        session.selectLevel(3)
        XCTAssertEqual(session.engine.board, currentBoard,
                       "Selecting the active level must resume rather than discard the current board.")
        XCTAssertEqual(session.moves, currentMoves)

        session.selectLevel(5)
        XCTAssertEqual(session.level, 5)
        XCTAssertEqual(session.status, .playing)
        XCTAssertEqual(session.moves, LevelDesign.definition(for: 5).moves)
        XCTAssertEqual(defaults.integer(forKey: "sr.level"), 5)
        XCTAssertEqual(session.highestUnlockedLevel, 5)
        XCTAssertTrue(session.engine.isPlayable)

        session.selectLevel(6)
        XCTAssertEqual(session.level, 5,
                       "A locked stage must not change the current level.")
        XCTAssertEqual(session.highestUnlockedLevel, 5)
        XCTAssertEqual(session.toast, "That realm path is still locked")
    }

    func testRetryRestoresFreshLevelWithoutChangingLifeCount() throws {
        let defaults = isolatedDefaults()
        defaults.set(3, forKey: "sr.lives")
        let session = makeSession(defaults: defaults)
        let startingMoves = session.moves
        let startingLives = session.lives
        let move = try XCTUnwrap(session.engine.hint())
        XCTAssertTrue(session.swap(move.0, move.1).isValid)
        XCTAssertLessThan(session.moves, startingMoves)

        session.retry()

        XCTAssertEqual(session.status, .playing)
        XCTAssertEqual(session.moves, startingMoves)
        XCTAssertEqual(session.score, 0)
        XCTAssertEqual(session.lives, startingLives)
        XCTAssertTrue(session.engine.isPlayable)
    }

    func testNextLevelPersistsProgressAndStartsFreshBoard() {
        let defaults = isolatedDefaults()
        let session = makeSession(defaults: defaults)
        let nextLevel = session.level + 1

        session.nextLevel()

        XCTAssertEqual(session.level, nextLevel)
        XCTAssertEqual(defaults.integer(forKey: "sr.level"), nextLevel)
        XCTAssertEqual(session.score, 0)
        XCTAssertEqual(session.status, .playing)
        XCTAssertTrue(session.engine.isPlayable)

        let restored = makeSession(defaults: defaults)
        XCTAssertEqual(restored.level, nextLevel)
        XCTAssertEqual(restored.moves, session.moves)
    }

    func testLifeRegenerationUsesInjectedClockAndPersistsRemainder() {
        let defaults = isolatedDefaults()
        let now = Date(timeIntervalSince1970: 2_000_000_000)
        defaults.set(2, forKey: "sr.lives")
        defaults.set(now.addingTimeInterval(-3_600).timeIntervalSince1970, forKey: "sr.life.last")

        let session = makeSession(defaults: defaults, now: now)

        XCTAssertEqual(session.lives, 4)
        XCTAssertEqual(defaults.integer(forKey: "sr.lives"), 4)
        XCTAssertEqual(session.nextLifeSeconds, 1_800)
    }

    func testCurrencyLoadsClampedAndCoinUpdatesPersist() {
        let defaults = isolatedDefaults()
        defaults.set(-50, forKey: "sr.coins")
        let session = makeSession(defaults: defaults)
        XCTAssertEqual(session.coins, 0)

        session.addCoins(125)

        XCTAssertEqual(session.coins, 125)
        XCTAssertEqual(defaults.integer(forKey: "sr.coins"), 125)
    }

    func testVictoryRewardIsClampedAndNotGrantedAgainAfterRelaunch() throws {
        let defaults = isolatedDefaults()
        defaults.set(GameSession.mostCoins - 50, forKey: "sr.coins")
        let initial = makeSession(defaults: defaults)
        try overwriteActiveSave(defaults: defaults, fields: ["score": initial.targetScore])

        let session = makeSession(defaults: defaults)
        let move = try XCTUnwrap(session.engine.hint())
        XCTAssertTrue(session.swap(move.0, move.1).isValid)

        XCTAssertEqual(session.status, .won)
        XCTAssertEqual(session.coins, GameSession.mostCoins)
        XCTAssertEqual(session.highestUnlockedLevel, 2)
        XCTAssertEqual(defaults.integer(forKey: "sr.highestUnlockedLevel"), 2)

        let restored = makeSession(defaults: defaults)
        XCTAssertEqual(restored.status, .won)
        XCTAssertEqual(restored.coins, GameSession.mostCoins,
                       "Restoring a terminal save must not grant the victory reward twice")
    }

    func testLossPersistsNonNegativeMovesAndTerminalStateAcrossRelaunch() throws {
        let defaults = isolatedDefaults()
        defaults.set(30, forKey: "sr.level")
        defaults.set(3, forKey: "sr.lives")
        let initial = makeSession(defaults: defaults)
        try overwriteActiveSave(defaults: defaults, fields: [
            "moves": 0,
            "score": 0,
            "collectedCount": 0,
            "status": "playing"
        ])

        let session = makeSession(defaults: defaults)
        let move = try XCTUnwrap(session.engine.hint())
        XCTAssertTrue(session.swap(move.0, move.1).isValid)

        XCTAssertEqual(session.status, .lost)
        XCTAssertEqual(session.moves, 0)
        XCTAssertEqual(session.lives, 2)

        let restored = makeSession(defaults: defaults)
        XCTAssertEqual(restored.status, .lost)
        XCTAssertEqual(restored.moves, 0)
        XCTAssertEqual(restored.lives, 2)
        XCTAssertEqual(restored.level, initial.level)
    }

    func testInvalidHammerDoesNotSpendCoinsAndValidHammerChargesOnce() throws {
        let defaults = isolatedDefaults()
        defaults.set(4_000, forKey: "sr.coins")
        defaults.set(6, forKey: "sr.level")
        let session = makeSession(defaults: defaults)
        // Obstacles can be hammered; a cell outside the board cannot.
        let nowhere = GridPoint(row: GameEngine.size, column: 0)
        let originalBoard = session.engine.board
        let originalMoves = session.moves

        let invalid = session.use(.hammer, at: nowhere)
        XCTAssertFalse(invalid.isValid)
        XCTAssertEqual(session.coins, 4_000)
        XCTAssertEqual(session.engine.board, originalBoard)

        var target: GridPoint?
        for row in 0..<GameEngine.size {
            for column in 0..<GameEngine.size where session.engine.board[row][column] != nil {
                target = GridPoint(row: row, column: column)
                break
            }
            if target != nil { break }
        }
        let valid = session.use(.hammer, at: try XCTUnwrap(target))

        XCTAssertTrue(valid.isValid)
        XCTAssertEqual(session.coins, 2_200)
        XCTAssertEqual(defaults.integer(forKey: "sr.coins"), 2_200)
        XCTAssertEqual(session.moves, originalMoves,
                       "A booster activation does not consume a normal swap move")
    }

    func testDailyRewardCanOnlyBeClaimedOncePerInjectedCalendarDay() {
        let defaults = isolatedDefaults()
        let fixedDate = Date(timeIntervalSince1970: 2_000_000_000)
        let session = makeSession(defaults: defaults, now: fixedDate)
        let startingCoins = session.coins

        XCTAssertTrue(session.canClaimDailyReward)
        session.claimDailyReward()
        XCTAssertFalse(session.canClaimDailyReward)
        XCTAssertEqual(session.coins, startingCoins + 1_000)

        session.claimDailyReward()
        XCTAssertEqual(session.coins, startingCoins + 1_000)
    }

    func testInvalidSwapDoesNotConsumeMoveOrMutateBoard() throws {
        let defaults = isolatedDefaults()
        let session = makeSession(defaults: defaults)
        let originalBoard = session.engine.board
        let originalMoves = session.moves
        let originalScore = session.score
        var invalidPair: (GridPoint, GridPoint)?
        for row in 0..<GameEngine.size {
            for column in 0..<GameEngine.size {
                let first = GridPoint(row: row, column: column)
                for second in [GridPoint(row: row + 1, column: column),
                               GridPoint(row: row, column: column + 1)]
                where second.row < GameEngine.size && second.column < GameEngine.size {
                    var candidate = session.engine
                    let result = candidate.swap(first, second)
                    if !result.isValid {
                        invalidPair = (first, second)
                        break
                    }
                }
                if invalidPair != nil { break }
            }
            if invalidPair != nil { break }
        }
        let pair = try XCTUnwrap(invalidPair, "Fixture must contain at least one non-matching adjacent swap")
        let result = session.swap(pair.0, pair.1)

        XCTAssertFalse(result.isValid)
        XCTAssertEqual(session.moves, originalMoves)
        XCTAssertEqual(session.score, originalScore)
        XCTAssertEqual(session.engine.board, originalBoard)
        XCTAssertEqual(session.status, .playing)
    }

    func testPrismAndShuffleBoostersChargeExactlyOnceWithoutSpendingMoves() {
        let defaults = isolatedDefaults()
        defaults.set(10_000, forKey: "sr.coins")
        // Keep Prism from completing Level 1 and granting the victory coin bonus.
        defaults.set(11, forKey: "sr.level")
        let session = makeSession(defaults: defaults)
        let originalMoves = session.moves

        let prism = session.use(.prism)
        XCTAssertTrue(prism.isValid)
        XCTAssertEqual(session.coins, 6_800)
        XCTAssertEqual(session.moves, originalMoves)

        let shuffle = session.use(.shuffle)
        XCTAssertTrue(shuffle.isValid)
        XCTAssertEqual(session.coins, 5_600)
        XCTAssertEqual(defaults.integer(forKey: "sr.coins"), 5_600)
        XCTAssertEqual(session.moves, originalMoves)
        XCTAssertTrue(session.engine.isPlayable)
    }

    func testPurchaseGrantIsIdempotentAcrossReplayAndRelaunch() {
        let defaults = isolatedDefaults()
        let session = makeSession(defaults: defaults)

        XCTAssertTrue(session.applyPurchaseGrant(transactionID: "storekit-transaction-1001", coins: 500, lives: 0))
        XCTAssertFalse(session.applyPurchaseGrant(transactionID: "storekit-transaction-1001", coins: 500, lives: 0))
        XCTAssertEqual(session.coins, 500)

        let restored = makeSession(defaults: defaults)
        XCTAssertFalse(restored.applyPurchaseGrant(transactionID: "storekit-transaction-1001", coins: 500, lives: 0))
        XCTAssertEqual(restored.coins, 500,
                       "A pending StoreManager replay after a crash must not duplicate wallet credit.")

        XCTAssertTrue(restored.applyPurchaseGrant(transactionID: "storekit-transaction-1002", coins: 0, lives: 5))
        XCTAssertEqual(restored.lives, 10, "Lives that were paid for arrive even when the hearts are already full.")
        let afterLifeGrant = makeSession(defaults: defaults)
        XCTAssertFalse(afterLifeGrant.applyPurchaseGrant(transactionID: "storekit-transaction-1002", coins: 0, lives: 5))
        XCTAssertEqual(afterLifeGrant.lives, 10)
    }

    func testPassHeartsSurviveTheMomentBeforeTheStoreAnswers() {
        let defaults = isolatedDefaults()
        let session = makeSession(defaults: defaults)
        session.setPremium(true)
        session.addLives(3)
        XCTAssertEqual(session.lives, 8)

        // On every launch the pass is unknown until StoreKit replies.
        let relaunched = makeSession(defaults: defaults)
        relaunched.setPremium(false)
        XCTAssertEqual(relaunched.lives, 8)
        relaunched.setPremium(true)
        XCTAssertEqual(relaunched.lives, 8)
    }

    func testLosingAgainDoesNotRestartTheHeartCountdown() {
        let defaults = isolatedDefaults()
        var clock = Date(timeIntervalSince1970: 1_800_000_000)
        defaults.set(3, forKey: "sr.lives")
        defaults.set(clock.timeIntervalSince1970, forKey: "sr.life.last")
        let session = GameSession(defaults: defaults, now: { clock }, startsLifeTimer: false)
        session.addLives(1)
        clock.addTimeInterval(25 * 60)
        XCTAssertEqual(session.nextLifeSeconds, 5 * 60)
    }

    func testWalletStateMigratesLegacyBalancesIntoAtomicWalletSnapshot() {
        let defaults = isolatedDefaults()
        defaults.set(275, forKey: "sr.coins")
        defaults.set(3, forKey: "sr.lives")

        let session = makeSession(defaults: defaults)
        XCTAssertEqual(session.coins, 275)
        XCTAssertEqual(session.lives, 3)

        XCTAssertTrue(session.applyPurchaseGrant(transactionID: "storekit-transaction-migration", coins: 100, lives: 1))
        let restored = makeSession(defaults: defaults)
        XCTAssertEqual(restored.coins, 375)
        XCTAssertEqual(restored.lives, 4)
    }


    // MARK: Booster bag, keep playing and the Collection

    func testBoostersFromTheBagAreUsedBeforeCoinsAndSurviveRelaunch() {
        let defaults = isolatedDefaults(), session = makeSession(defaults: defaults)
        session.addCoins(20_000)
        XCTAssertTrue(session.buyPack(of: .hammer))
        XCTAssertEqual(session.coins, 20_000 - Booster.hammer.packCost)
        XCTAssertLessThan(Booster.hammer.packCost, Booster.hammer.cost * Booster.packSize)
        let coins = session.coins
        XCTAssertTrue(session.use(.hammer, at: GridPoint(row: 4, column: 4)).isValid)
        XCTAssertEqual(session.coins, coins)
        XCTAssertEqual(session.stock(of: .hammer), 2)
        XCTAssertEqual(makeSession(defaults: defaults).stock(of: .hammer), 2)
    }

    func testDiamondsPayWhenCoinsRunShort() {
        let session = makeSession(defaults: isolatedDefaults())
        session.addDiamonds(100)
        XCTAssertEqual(session.price(Booster.hammer.packCost), .diamonds(75))
        XCTAssertTrue(session.buyPack(of: .hammer))
        XCTAssertEqual(session.diamonds, 25)
        XCTAssertEqual(session.stock(of: .hammer), Booster.packSize)
        XCTAssertFalse(session.buyPack(of: .hammer), "Twenty-five diamonds are not enough for another pack.")
        XCTAssertEqual(session.diamonds, 25)
        session.addCoins(Booster.hammer.packCost)
        XCTAssertEqual(session.price(Booster.hammer.packCost), .coins(Booster.hammer.packCost), "Coins always pay first.")
    }

    func testTheValueBundleArrivesOnceAndEndlessLivesCostNothingToLose() {
        let defaults = isolatedDefaults()
        var date = Date(timeIntervalSince1970: 1_800_000_000)
        let session = makeSession(defaults: defaults, now: date)
        let lives = session.lives
        XCTAssertTrue(session.applyPurchaseGrant(transactionID: "value", coins: 0, lives: 0, diamonds: ValueBundle.diamonds, hammers: ValueBundle.hammers, endlessHours: ValueBundle.endlessHours))
        XCTAssertFalse(session.applyPurchaseGrant(transactionID: "value", coins: 0, lives: 0, diamonds: ValueBundle.diamonds, hammers: ValueBundle.hammers, endlessHours: ValueBundle.endlessHours))
        XCTAssertEqual(session.diamonds, 750)
        XCTAssertEqual(session.stock(of: .hammer), 3)
        XCTAssertEqual(session.endlessSeconds, 3 * 3_600)
        XCTAssertTrue(session.buyEndlessLives())
        XCTAssertEqual(session.endlessSeconds, 6 * 3_600, "Bought time is added to time that is still running.")
        XCTAssertEqual(session.diamonds, 500)
        XCTAssertEqual(session.lives, lives)
        XCTAssertFalse(session.refillLives(), "Full hearts are never sold.")
        date.addTimeInterval(5 * 3_600)
        let later = makeSession(defaults: defaults, now: date)
        XCTAssertEqual(later.endlessSeconds, 3_600)
        XCTAssertEqual(later.diamonds, 500)
        date.addTimeInterval(3_601)
        XCTAssertFalse(makeSession(defaults: defaults, now: date).hasEndlessLives)
    }

    func testRestartingWithEndlessLivesKeepsEveryHeart() throws {
        let defaults = isolatedDefaults()
        defaults.set(2, forKey: "sr.lives")
        let session = makeSession(defaults: defaults)
        session.addDiamonds(GameSession.endlessDiamonds)
        XCTAssertTrue(session.buyEndlessLives())
        let swap = try XCTUnwrap(session.engine.hint())
        XCTAssertTrue(session.swap(swap.0, swap.1).isValid)
        session.restartLevel()
        XCTAssertEqual(session.lives, 2)
        XCTAssertFalse(session.restartCostsLife, "The board has begun again.")
    }

    func testAPackIsNeverSoldWithoutTheCoins() {
        let session = makeSession(defaults: isolatedDefaults())
        XCTAssertFalse(session.buyPack(of: .wand))
        XCTAssertEqual(session.stock(of: .wand), 0)
        XCTAssertEqual(session.coins, 0)
    }

    func testContinuingAddsMovesReturnsTheLifeAndCostsMoreEachTime() {
        let defaults = isolatedDefaults(), session = makeSession(defaults: defaults)
        session.addCoins(6_000)
        session.configureTerminalStateForUITesting(.lost, levelNumber: 1)
        XCTAssertFalse(session.canContinue, "More moves are paid in diamonds, not coins.")
        session.addDiamonds(100)
        XCTAssertEqual(session.continuePrice, .diamonds(40))
        XCTAssertTrue(session.continueLevel())
        XCTAssertEqual(session.status, .playing)
        XCTAssertEqual(session.moves, GameSession.continueMoves)
        XCTAssertEqual(session.lives, 1)
        XCTAssertEqual(session.diamonds, 60)
        XCTAssertEqual(session.coins, 6_000)
        XCTAssertEqual(makeSession(defaults: defaults).continuesUsed, 1, "Relaunching must not reset the price.")
        XCTAssertFalse(session.continueLevel(), "Only a lost level can be continued.")
        session.configureTerminalStateForUITesting(.lost, levelNumber: 1)
        XCTAssertEqual(session.continuePrice, .diamonds(80))
        XCTAssertFalse(session.continueLevel())
        XCTAssertEqual(session.diamonds, 60)
    }

    func testEveryTryIsRepeatableAndTheFirstIsTheDesignedBoard() {
        let first = makeSession(defaults: isolatedDefaults()), second = makeSession(defaults: isolatedDefaults())
        XCTAssertEqual(first.engine.board, second.engine.board, "Two new players see the same first board")
        XCTAssertEqual(first.engine.board, LevelDesign.definition(for: 1).makeEngine().board)
    }

    func testAShapedLevelSurvivesSavingWithItsGoals() throws {
        let defaults = isolatedDefaults()
        defaults.set(10, forKey: "sr.level")
        let session = makeSession(defaults: defaults)
        XCTAssertEqual(session.engine.voids, BoardShape.butterfly.voids)
        let move = try XCTUnwrap(session.engine.hint())
        XCTAssertTrue(session.swap(move.0, move.1).isValid)
        let again = makeSession(defaults: defaults)
        XCTAssertEqual(again.engine.board, session.engine.board)
        XCTAssertEqual(again.engine.voids, session.engine.voids)
        XCTAssertEqual(again.definition.config, session.definition.config)
    }

    /// Two defeats at a wall light up a booster. The board must not know about it.
    func testBoosterHintAppearsOnlyAtWallsAndLeavesTheBoardAlone() {
        let defaults = isolatedDefaults()
        defaults.set(15, forKey: "sr.level")
        defaults.set(15, forKey: "sr.highestUnlockedLevel")
        let calm = makeSession(defaults: defaults)
        XCTAssertNil(calm.suggestedBooster)
        defaults.set([15, 2], forKey: "sr.lossStreak.v1")
        let board = calm.engine.board
        XCTAssertNotNil(calm.suggestedBooster)
        XCTAssertTrue(calm.definition.config.boosterHints.contains(calm.suggestedBooster?.rawValue ?? ""))
        XCTAssertEqual(calm.engine.board, board)
        let easy = isolatedDefaults()
        easy.set(5, forKey: "sr.level")
        easy.set([5, 4], forKey: "sr.lossStreak.v1")
        XCTAssertNil(makeSession(defaults: easy).suggestedBooster, "Only walls")
    }

    func testCollectionRecordsOnlyWhatThePlayerHasMet() {
        let defaults = isolatedDefaults(), fresh = makeSession(defaults: defaults)
        XCTAssertFalse(fresh.hasDiscovered("lock.chain"))
        XCTAssertFalse(fresh.hasDiscovered("power.heartlight"))
        defaults.set(24, forKey: "sr.highestUnlockedLevel")
        let returning = makeSession(defaults: defaults)
        XCTAssertTrue(returning.hasDiscovered("jewel.ruby"))
        XCTAssertTrue(returning.discoveries.contains { $0.hasPrefix("lock.") }, "Levels already beaten must count.")
    }

    // MARK: Fair recovery, daily challenges and coaching

    func testRepeatedDefeatsBringExtraMovesAndAWinResetsThem() {
        let defaults = isolatedDefaults()
        let session = makeSession(defaults: defaults)
        let normal = session.moves
        defaults.set([1, 2], forKey: "sr.lossStreak.v1")
        session.configureTerminalStateForUITesting(.lost, levelNumber: 1)
        session.addLives(3)
        session.retry()
        XCTAssertEqual(session.moves, normal + FairPlay.bonusMoves(afterLosses: 2))
        XCTAssertFalse(session.restartCostsLife, "Unused extra moves must not look like a spent move.")
    }

    func testLossStreakBelongsToOneLevel() {
        let defaults = isolatedDefaults()
        defaults.set([4, 5], forKey: "sr.lossStreak.v1")
        let session = makeSession(defaults: defaults)
        session.configureTerminalStateForUITesting(.lost, levelNumber: 1)
        session.addLives(3)
        session.retry()
        XCTAssertEqual(session.assistMoves, 0)
    }

    func testDailyChallengesPersistPayOnceAndRefreshNextDay() {
        let defaults = isolatedDefaults()
        let today = Date(timeIntervalSince1970: 2_000_000_000)
        let session = makeSession(defaults: defaults, now: today)
        XCTAssertEqual(session.dailyChallenges.count, 3)
        let first = session.dailyChallenges[0]
        session.claimChallenge(first.id)
        XCTAssertFalse(session.dailyChallenges[0].claimed, "An unfinished challenge cannot be claimed.")
        while !(session.dailyChallenges.first?.isComplete ?? true) {
            guard let move = session.engine.legalMoves().first else { break }
            if session.status != .playing { session.configurePlayableTurnForUITesting(levelNumber: 1); continue }
            session.swap(move.0, move.1)
        }
        let before = session.coins
        session.claimChallenge(first.id)
        session.claimChallenge(first.id)
        XCTAssertEqual(session.coins, before + first.rewardCoins)
        XCTAssertTrue(makeSession(defaults: defaults, now: today).dailyChallenges[0].claimed)
        XCTAssertFalse(makeSession(defaults: defaults, now: today.addingTimeInterval(86_400)).dailyChallenges.contains { $0.claimed })
    }

    func testACoachTipAppearsOnlyOnce() {
        let session = makeSession(defaults: isolatedDefaults())
        session.coachLevelStart()
        XCTAssertEqual(session.coachTip?.id, "swap")
        session.dismissCoachTip()
        session.coachLevelStart()
        XCTAssertNil(session.coachTip)
    }

    func testStartHelpersArePlantedOncePaidOnceAndNeverWithoutTheCoins() {
        let session = makeSession(defaults: isolatedDefaults())
        session.addCoins(20_000 - session.coins)
        let before = session.coins
        XCTAssertTrue(session.canPlantHelpers)
        XCTAssertTrue(session.plantHelpers([.rocket, .star]).isValid)
        XCTAssertEqual(session.coins, before - StartHelper.rocket.cost - StartHelper.star.cost)
        let powers = session.engine.board.flatMap { $0 }.compactMap { $0?.power }
        XCTAssertEqual(powers.filter { $0 == .column }.count, 1)
        XCTAssertEqual(powers.filter { $0 == .star }.count, 1)
        XCTAssertFalse(session.canPlantHelpers, "One choice for each board.")
        XCTAssertFalse(session.plantHelpers([.prism]).isValid)
        XCTAssertEqual(session.coins, before - 3_200)
        let poor = makeSession(defaults: isolatedDefaults())
        poor.addCoins(-poor.coins)
        XCTAssertFalse(poor.plantHelpers([.prism]).isValid)
        XCTAssertTrue(poor.engine.board.flatMap { $0 }.allSatisfy { $0?.power == GemPower.none })
    }

    func testMovesCrateAddsMovesWithoutTouchingTheBoard() {
        let session = makeSession(defaults: isolatedDefaults())
        session.addCoins(10_000)
        let board = session.engine.board, moves = session.moves, coins = session.coins
        XCTAssertTrue(session.use(.crate).isValid)
        XCTAssertEqual(session.moves, moves + GameSession.crateMoves)
        XCTAssertEqual(session.coins, coins - Booster.crate.cost)
        XCTAssertEqual(session.engine.board, board)
    }

    func testValueBundleFillsTheBagForLessThanThePacks() {
        let session = makeSession(defaults: isolatedDefaults())
        session.addCoins(-session.coins)
        XCTAssertFalse(session.buyBoosterTrio())
        session.addCoins(20_000)
        XCTAssertTrue(session.buyBoosterTrio())
        XCTAssertEqual(session.coins, 20_000 - Booster.bundleCost)
        XCTAssertLessThan(Booster.bundleCost, Booster.bundle.reduce(0) { $0 + $1.packCost })
        for booster in Booster.bundle { XCTAssertEqual(session.stock(of: booster), Booster.packSize) }
    }

    func testStartingFreshCostsOneLifeOnlyAfterTheFirstMove() throws {
        let session = makeSession(defaults: isolatedDefaults())
        let lives = session.lives, moves = session.moves
        session.restartLevel()
        XCTAssertEqual(session.lives, lives, "Nothing was played, so nothing is owed.")
        let move = try XCTUnwrap(session.engine.legalMoves().first)
        session.swap(move.0, move.1)
        XCTAssertTrue(session.hasLevelInProgress)
        session.restartLevel()
        XCTAssertEqual(session.lives, lives - 1)
        XCTAssertEqual(session.moves, moves)
        XCTAssertEqual(session.score, 0)
        XCTAssertFalse(session.hasLevelInProgress)
    }

    func testAFinishedEventPaysOnceAndKeepsItsProgressAcrossRelaunch() {
        let defaults = isolatedDefaults(), date = Date(timeIntervalSince1970: 2_000_000_000)
        let session = makeSession(defaults: defaults, now: date)
        XCTAssertEqual(session.events.count, 3)
        XCTAssertFalse(session.claimEvent("treasure"), "Nothing to collect yet.")
        for _ in 0..<6 {
            session.configureReadyToWinForUITesting(levelNumber: 1)
            guard let move = session.engine.legalMoves().first else { return XCTFail("The fixture must have a move") }
            session.swap(move.0, move.1)
        }
        XCTAssertEqual(session.events.first { $0.id == "treasure" }?.progress, 6)
        let again = makeSession(defaults: defaults, now: date), coins = again.coins, wands = again.stock(of: .wand)
        XCTAssertTrue(again.claimEvent("treasure"))
        XCTAssertFalse(again.claimEvent("treasure"))
        XCTAssertEqual(again.coins, coins + 5_000)
        XCTAssertEqual(again.stock(of: .wand), wands + 1)
    }

    /// Drops fall, slow down in the air, end, and never need more room than they were given.
    func testDropsObeyWeightAirAndTheirRoom() {
        let tick: CGFloat = 0.0167
        var field = DropField(room: 8)
        for index in 0..<20 {
            var drop = DropField.Drop()
            drop.velocity = CGVector(dx: 100, dy: 60)
            drop.age = 0
            drop.life = 1 + CGFloat(index) * 0.01
            drop.weight = 200
            drop.drag = 1
            field.add(drop)
        }
        XCTAssertEqual(field.drops.count, 8, "A full field reuses its oldest drops.")
        XCTAssertEqual(field.alive, 8)
        var top: CGFloat = 0
        for _ in 0..<30 { field.advance(tick); top = max(top, field.drops[0].position.y) }
        XCTAssertGreaterThan(top, field.drops[0].position.y, "It has passed its highest point and comes down.")
        XCTAssertLessThan(field.drops[0].velocity.dx, 70, "The air slows it.")
        for _ in 0..<60 { field.advance(tick) }
        XCTAssertEqual(field.alive, 0)
    }

    /// Home's living picture works with a fixed number of lights, answers taps, and stays still when motion is reduced.
    func testHomeIsAliveAndKeepsToItsRoom() {
        let tick: CGFloat = 0.0167
        let scene = HomeLifeScene(size: CGSize(width: 393, height: 852))
        scene.didMove(to: SKView())
        for _ in 0..<180 { scene.advance(tick) }
        @MainActor func count(_ node: SKNode) -> Int { 1 + node.children.reduce(0) { $0 + count($1) } }
        let nodes = count(scene)
        XCTAssertGreaterThan(scene.sprayCount, 10, "The falls throw spray.")
        for step in 0..<1_200 {
            if step % 40 == 0 { scene.wake(at: CGPoint(x: 300, y: step % 80 == 0 ? 460 : 250)) }
            scene.advance(tick)
        }
        XCTAssertGreaterThan(scene.fireCount, 0)
        XCTAssertLessThanOrEqual(count(scene), nodes + 1, "Only one rocket may be in the air; everything else is reused.")
        let calm = HomeLifeScene(size: CGSize(width: 393, height: 852))
        calm.isCalm = true
        calm.didMove(to: SKView())
        calm.wake(at: CGPoint(x: 200, y: 300))
        XCTAssertEqual(calm.sprayCount + calm.fireCount, 0)
    }

    /// SpriteKit turns this source into Metal, where these words are taken. A shader that uses one fails silently and the water stands still.
    func testShadersKeepClearOfMetalsOwnWords() {
        let taken = ["thread", "threadgroup", "device", "constant", "kernel", "vertex", "fragment", "sampler", "texture", "half", "using", "namespace", "template", "class", "stage_in", "buffer", "constexpr"]
        for source in [HomeLifeScene.waterSource, RealmArt.motionSource] {
            let words = Set(source.split { !($0.isLetter || $0.isNumber || $0 == "_") }.map(String.init))
            XCTAssertTrue(words.isDisjoint(with: taken), "\(words.intersection(taken))")
        }
    }

    func testPageTreasureIsCappedAndClearsItself() {
        let stage = PageStageScene(size: CGSize(width: 390, height: 760))
        stage.fit(CGSize(width: 390, height: 760), unit: 0.31, width: 1_240, height: 1_900, shelf: 1_822, origin: CGPoint(x: 0, y: 80))
        for _ in 0..<20 { stage.burst(x: 620, y: 900, gems: 10, coins: 6) }
        XCTAssertLessThanOrEqual(stage.treasureCount, TreasureField.capacity)
        for frame in 0..<(60 * 14) { stage.update(1 + Double(frame) / 60) }
        XCTAssertEqual(stage.treasureCount, 0)
    }

    func testAPageThatIsStillOpeningCannotStopTheGame() {
        // A page can be measured as nothing, or less, for a moment. That once closed the app.
        let stage = PageStageScene(size: CGSize(width: 390, height: 760))
        for wide in [CGFloat(-8), 0, .nan, .infinity] {
            stage.fit(CGSize(width: wide, height: wide * 1.5), unit: wide / 1_080, width: 1_080, height: 1_620, shelf: 1_560, origin: .zero)
            stage.burst(x: 620, y: 900, gems: 3, coins: 2)
            stage.update(1)
        }
        stage.fit(CGSize(width: 385, height: 580), unit: 0.35, width: 1_080, height: 1_620, shelf: 1_560, origin: .zero)
        stage.burst(x: 620, y: 900, gems: 3, coins: 2)
        XCTAssertGreaterThan(stage.treasureCount, 0)
        for frame in 0..<(60 * 14) { stage.update(2 + Double(frame) / 60) }
        XCTAssertEqual(stage.treasureCount, 0)
    }

    func testCollectionCountsOnlyRealDiscoveries() {
        XCTAssertEqual(CollectionFamily.allCases.map(\.title), ["Bloom", "Crystals", "Elixirs", "Artifacts", "Companions", "Relics"])
        XCTAssertEqual(Set(PowerEntry.bought.compactMap(\.booster)), Set(Booster.allCases), "Every booster has its stone.")
        XCTAssertEqual(Set(Landmark.all.map(\.level)), Set(GameSession.restorationMilestones.keys), "Every restored landmark has its picture, and none is invented.")
    }

    func testPowerGemsAreCountedOncePerGemMade() {
        let defaults = UserDefaults(suiteName: "made.counts")!
        defaults.removePersistentDomain(forName: "made.counts")
        let session = GameSession(defaults: defaults)
        XCTAssertEqual(session.timesMade("power.prism"), 0)
        var copy = PlayerBackup(highestLevel: 4, discoveries: ["power.bomb"])
        copy.made = ["power.prism": 7]
        session.absorb(copy)
        XCTAssertEqual(session.timesMade("power.prism"), 7)
        XCTAssertEqual(session.timesMade("power.bomb"), 1, "Found before the counter existed: at least one was made.")
        XCTAssertEqual(GameSession(defaults: defaults).timesMade("power.prism"), 7, "The count survives a restart.")
        XCTAssertEqual(copy.merged(with: PlayerBackup()).made, ["power.prism": 7])
    }

    func testPanelsFitBetweenTheCountersAndTheMenuOnEveryPhone() {
        for (width, height, top, bottom) in [(375.0, 667.0, 20.0, 0.0), (375, 812, 50, 34), (393, 852, 59, 34), (402, 874, 62, 34), (440, 956, 62, 34), (820, 1_180, 24, 20)] {
            let frame = GardenFrame(size: CGSize(width: width, height: height), top: top, bottom: bottom)
            XCTAssertLessThanOrEqual(frame.menu + frame.menuWidth * RealmMenu.ratio / 2, height, "The menu stays on the screen at \(width) × \(height).")
            for skin in [PanelSkin.violet, .parchment, ResultFrame.won.skin, ResultFrame.tray.skin, ResultFrame.open.skin, ResultFrame.rows.skin] {
                let grid = PanelGrid(skin, in: frame, top: top + 48, foot: frame.menuTop)
                XCTAssertGreaterThanOrEqual(grid.origin.x, 0)
                XCTAssertGreaterThanOrEqual(grid.origin.y, top + 47)
                XCTAssertLessThanOrEqual(grid.origin.y + grid.size.height, frame.menuTop + 1)
                XCTAssertGreaterThan(grid.size.width, width * 0.60, "The panel stays large at \(width) × \(height).")
            }
        }
    }

    func testAchievementCardsAgreeWithGameCenter() {
        let cards = AchievementsPage.cards(levels: 12, stars: 40), known = Standing(stars: 40, score: 0, levels: 12).achievements
        XCTAssertEqual(cards.count, known.count)
        XCTAssertEqual(cards.filter(\.isFound).count, known.values.filter { $0 >= 100 }.count)
        XCTAssertEqual(cards.first { $0.id == "badge.crystal" }?.progress, "12/20")
    }

    func testEveryPowerGemHasItsOwnCardAndCount() {
        let defaults = UserDefaults(suiteName: "made.lightning")!
        defaults.removePersistentDomain(forName: "made.lightning")
        let session = GameSession(defaults: defaults)
        var copy = PlayerBackup(highestLevel: 2)
        copy.made = ["power.row": 2, "power.column": 3]
        session.absorb(copy)
        XCTAssertEqual(session.timesMade(PowerEntry.made.first { $0.id == "power.row" }!), 2)
        XCTAssertEqual(session.timesMade(PowerEntry.made.first { $0.id == "power.column" }!), 3)
        XCTAssertEqual(Set(PowerEntry.made.map(\.title)).count, PowerEntry.made.count)
        XCTAssertEqual(Set(PowerEntry.made.map(\.art)).count, PowerEntry.made.count, "No two power gems share a picture.")
    }

    // MARK: The living result panels

    func testTheMeshFoxNeverTearsAndHisFootStandsStill() {
        for rig in FoxRig.all {
            let net = FoxMesh.net(rig.size), across = FoxMesh.columns + 1
            for frame in 0..<240 {
                let pose = FoxPose(rig.mood, at: CGFloat(frame) / 20), bent = net.map { FoxMesh.bend($0, rig, pose) }
                for (index, point) in net.enumerated() {
                    XCTAssertLessThan(hypot(bent[index].x - point.x, bent[index].y - point.y), 24, "\(rig.art) moves gently.")
                    if point.y >= rig.base { XCTAssertEqual(bent[index], point, "\(rig.art) leans on the panel.") }
                    if index % across > 0 { XCTAssertGreaterThan(bent[index].x, bent[index - 1].x, "\(rig.art) must not fold sideways.") }
                    if index >= across { XCTAssertLessThan(bent[index].y, bent[index - across].y, "\(rig.art) must not fold over.") }
                }
            }
        }
    }

    func testEveryStarLandsInItsSocketWithoutAJump() {
        for (index, slot) in StarSlot.all.enumerated() {
            let landed = StarFlight(slot, index: index, at: StarFlight.time)
            XCTAssertEqual(landed.x, slot.place.x, accuracy: 0.01)
            XCTAssertEqual(landed.y, slot.place.y, accuracy: 0.01)
            XCTAssertEqual(landed.scale, 1, accuracy: 0.01)
            XCTAssertEqual(landed.flip, 1, accuracy: 0.01)
            var last = StarFlight(slot, index: index, at: 0)
            for tick in 1...600 {
                let now = StarFlight(slot, index: index, at: CGFloat(tick) / 120)
                XCTAssertLessThan(hypot(now.x - last.x, now.y - last.y), 26, "The flight is smooth.")
                if CGFloat(tick) / 120 > StarFlight.time { XCTAssertLessThan(hypot(now.x - slot.place.x, now.y - slot.place.y), 2.1, "A landed star stays over its socket.") }
                last = now
            }
        }
    }

    // MARK: Quests of the Collection

    private func freshSession(_ name: String) -> GameSession {
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return GameSession(defaults: defaults)
    }

    func testEveryPieceOfTheCollectionBelongsToAQuest() {
        let session = freshSession("quests.pieces")
        XCTAssertEqual(session.artifactQuests.map(\.target), Landmark.all.map(\.level))
        XCTAssertEqual(session.familyQuests.count, CollectionFamily.allCases.count)
        for (family, quest) in zip(CollectionFamily.allCases, session.familyQuests) { XCTAssertEqual(quest.target, family.entries(in: session).count) }
        XCTAssertEqual(session.artifactOfLevel?.name, nil, "Level 1 restores nothing.")
    }

    func testAnArtifactPaysOnceAndOnOnePhoneOnly() {
        let session = freshSession("quests.once")
        XCTAssertFalse(session.claimQuest("artifact.3"), "Nothing is paid before the landmark stands.")
        session.absorb(PlayerBackup(highestLevel: 6))
        XCTAssertEqual(session.readyQuests.map(\.id), ["artifact.3", "artifact.5"])
        let coins = session.coins
        XCTAssertTrue(session.claimQuest("artifact.3"))
        XCTAssertFalse(session.claimQuest("artifact.3"))
        XCTAssertEqual(session.coins, coins + GameSession.artifactCoins)
        let other = freshSession("quests.other")
        other.absorb(session.backup)
        XCTAssertEqual(other.readyQuests.map(\.id), ["artifact.5"], "The prize is remembered on the next phone.")
    }

    func testCollectAllEmptiesTheInbox() {
        let session = freshSession("quests.all")
        session.absorb(PlayerBackup(highestLevel: 12, stars: Dictionary(uniqueKeysWithValues: (1...11).map { ($0, 3) })))
        XCTAssertGreaterThan(session.waitingRewardCount, 3)
        session.collectEverything()
        XCTAssertEqual(session.waitingRewardCount, 0)
    }

    // MARK: What the screens show is what the board plays

    func testEveryPieceOnTheScreensIsMetOnTheBoard() {
        let levels = (1...GameSession.campaignLength).map { LevelDesign.definition(for: $0) }
        for kind in BlockerKind.allCases {
            let first = levels.firstIndex { level in kind == .ice ? level.blockers.keys.contains { level.blockerKinds[$0] == nil || level.blockerKinds[$0] == .ice } : level.blockerKinds.values.contains(kind) }
            print("MET blocker \(kind.rawValue): level \(first.map { String($0 + 1) } ?? "never")")
            XCTAssertNotNil(first, "\(kind.displayName) is in the Collection but on no board.")
        }
        for kind in LockKind.allCases {
            let first = levels.firstIndex { $0.locks.values.contains { $0.kind == kind } }
            print("MET lock \(kind.rawValue): level \(first.map { String($0 + 1) } ?? "never")")
            XCTAssertNotNil(first, "\(kind.displayName) is in the Collection but on no board.")
        }
        XCTAssertEqual(PowerEntry.bought.count, Booster.allCases.count, "Every booster is on the Power-Ups page.")
        let powers = Set(([.row, .column, .prism, .bomb, .heartlight, .star, .butterfly, .swirl] as [GemPower]).map { "power.\($0)" }), shown = Set(PowerEntry.made.map(\.id))
        XCTAssertTrue(powers.isSubset(of: shown), "Missing on the Power Gems page: \(powers.subtracting(shown).sorted())")
    }

    // MARK: First the power-up, then the fall

    func testNothingFallsUntilThePowerUpIsOver() {
        let board = BoardVFX.Board(rect: CGRect(x: 0, y: 0, width: 320, height: 320), cell: 40)
        for power in [GemPower.row, .column, .bomb, .heartlight, .star, .prism, .swirl] {
            let point = GridPoint(row: 4, column: 4), cells = Set((0..<8).flatMap { [GridPoint(row: 4, column: $0), GridPoint(row: $0, column: 4), GridPoint(row: 3 + $0 % 3, column: 3 + $0 / 3)] })
            let plan = BoardVFX().activate([SpecialActivation(point: point, power: power)], origins: [point], targets: cells, board: board)
            let last = plan.hits.values.map(\.time).max() ?? 0
            XCTAssertEqual(Set(plan.hits.keys), cells, "\(power) reaches every cell it clears.")
            for column in 0..<GameEngine.size { XCTAssertGreaterThan(plan.holds[column] ?? 0, last + 0.1, "\(power): column \(column) waits for the end.") }
            XCTAssertLessThan(plan.settles, 2.6, "\(power) does not keep the player waiting.")
        }
    }

    func testAChainRunsInTheOrderTheForceArrives() {
        // Set off at the bottom right; the gem at the top left is the last to be reached.
        let board = BoardVFX.Board(rect: CGRect(x: 0, y: 0, width: 320, height: 320), cell: 40)
        let first = GridPoint(row: 6, column: 6), second = GridPoint(row: 6, column: 1), third = GridPoint(row: 1, column: 1)
        let cells = Set((0..<8).flatMap { [GridPoint(row: 6, column: $0), GridPoint(row: $0, column: 1)] }).union((0...2).flatMap { row in (0...2).map { GridPoint(row: row, column: $0) } })
        let plan = BoardVFX().activate([SpecialActivation(point: third, power: .bomb), SpecialActivation(point: second, power: .column), SpecialActivation(point: first, power: .row)],
                                       origins: [first], targets: cells, board: board)
        XCTAssertEqual(plan.fuses[first], 0)
        XCTAssertGreaterThan(plan.fuses[second] ?? 0, 0.3, "The second waits until the first reaches it.")
        XCTAssertGreaterThan(plan.fuses[third] ?? 0, (plan.fuses[second] ?? 0) + 0.3)
        XCTAssertGreaterThan(plan.settles, (plan.fuses[third] ?? 0) + 0.9)
    }

    func testAShortLastRowStandsInTheMiddle() {
        XCTAssertEqual((0..<6).map { Paging.indent($0, of: 6) }, [0, 0, 0, 0, 0, 0])
        XCTAssertEqual((0..<4).map { Paging.indent($0, of: 4) }, [0, 0, 0, 1])
        XCTAssertEqual((0..<2).map { Paging.indent($0, of: 2) }, [0.5, 0.5])
    }

    func testOverdrivesHeartOpensFromItsMiddleAndThenLetsJewelsFall() {
        let board = BoardVFX.Board(rect: CGRect(x: 0, y: 0, width: 320, height: 320), cell: 40)
        for tier in 1...3 {
            let heart = RareMatchRules.overdriveHeart(tier: tier), bomb = heart.max { ($0.row, $0.column) < ($1.row, $1.column) }!
            let plan = BoardVFX().heartWave(tier: tier, activations: [SpecialActivation(point: bomb, power: .bomb)], targets: heart, board: board)
            XCTAssertEqual(Set(plan.hits.keys), heart)
            let times = heart.compactMap { plan.hits[$0]?.time }
            XCTAssertGreaterThan((times.max() ?? 0) - (times.min() ?? 0), 0.12, "The wave travels; it is not one flash.")
            XCTAssertEqual(plan.fuses[bomb] ?? 0, plan.hits[bomb]?.time ?? 9, accuracy: 0.5, "A power gem goes off as the wave reaches it.")
            XCTAssertGreaterThan(plan.fuses[bomb] ?? 0, 0.1)
            for column in 0..<GameEngine.size { XCTAssertGreaterThan(plan.holds[column] ?? 0, times.max() ?? 9) }
        }
    }

    func testPowerGemsFillTheirPagesAndNamedPairsAreCounted() {
        XCTAssertEqual(PowerEntry.made.count % Paging.perPage, 0, "No half-empty page.")
        for combo in PowerCombo.allCases {
            let entry = PowerEntry.made.first { $0.id == "combo.\(combo.rawValue)" }
            XCTAssertNotNil(entry, "\(combo) has a card.")
        }
        let defaults = UserDefaults(suiteName: "made.combo")!
        defaults.removePersistentDomain(forName: "made.combo")
        let session = GameSession(defaults: defaults), cross = PowerEntry.made.first { $0.id == "combo.crossBlast" }!
        XCTAssertEqual(session.timesMade(cross), 0)
        var played = TurnResult(isValid: true)
        played.combo = .crossBlast
        session.discoverBoard(after: played)
        session.discoverBoard(after: played)
        XCTAssertEqual(session.timesMade(cross), 2)
        XCTAssertEqual(GameSession(defaults: defaults).timesMade(cross), 2, "The count survives a restart.")
    }

    // MARK: The three newest boosters

    func testNewBoostersWorkFromTheBagAndTheKeyIsKeptWhenNothingIsShut() {
        XCTAssertEqual(PowerEntry.bought.count % Paging.perPage, 0, "No half-empty page of power-ups.")
        XCTAssertEqual(PowerEntry.bought.count, Booster.allCases.count)
        let defaults = UserDefaults(suiteName: "new.boosters")!
        defaults.removePersistentDomain(forName: "new.boosters")
        defaults.set(["key": 1, "meteor": 1, "potion": 1], forKey: "sr.boosterStock.v1")
        let session = GameSession(defaults: defaults)
        if session.locksRemaining + session.blockersRemaining == 0 {
            XCTAssertFalse(session.use(.key).isValid)
            XCTAssertEqual(session.stock(of: .key), 1, "A key that opens nothing is not spent.")
        }
        XCTAssertTrue(session.use(.potion).isValid)
        XCTAssertEqual(session.stock(of: .potion), 0)
        XCTAssertGreaterThan(session.engine.overdriveTier, 0)
        guard session.status == .playing, let target = (0..<8).flatMap({ row in (0..<8).map { GridPoint(row: row, column: $0) } }).first(where: { session.engine.board[$0.row][$0.column] != nil && session.engine.locks[$0] == nil }) else { return }
        XCTAssertFalse(session.use(.meteor).isValid, "It has to be aimed.")
        XCTAssertTrue(session.use(.meteor, at: target).isValid)
        XCTAssertEqual(session.stock(of: .meteor), 0)
    }

    func testKeyAndMeteorsReachEveryCellBeforeAnythingFalls() {
        let board = BoardVFX.Board(rect: CGRect(x: 0, y: 0, width: 320, height: 320), cell: 40), impacts = [GridPoint(row: 1, column: 1), GridPoint(row: 5, column: 6)]
        let cells = Set(impacts.flatMap { [$0] + GridPoint.neighbours(of: $0) })
        for plan in [BoardVFX().meteors(impacts, targets: cells, board: board), BoardVFX().turnKey(Array(cells), board: board)] {
            XCTAssertEqual(Set(plan.hits.keys), cells)
            for column in 0..<GameEngine.size { XCTAssertGreaterThan(plan.holds[column] ?? 0, plan.hits.values.map(\.time).max() ?? 9) }
            XCTAssertLessThan(plan.settles, 2.4)
        }
    }
}
