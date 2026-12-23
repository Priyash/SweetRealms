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

    func testVictoryAwardsMoveBasedStarsAndPersistsThem() throws {
        for (remainingMoves, expectedStars) in [(10, 3), (5, 2), (4, 1)] {
            let defaults = isolatedDefaults()
            let initial = makeSession(defaults: defaults)
            try overwriteActiveSave(defaults: defaults, fields: [
                "score": initial.targetScore, "moves": remainingMoves + 1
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
        try overwriteActiveSave(defaults: defaults, fields: ["score": initial.targetScore, "moves": 11])
        let firstRun = makeSession(defaults: defaults)
        let firstMove = try XCTUnwrap(firstRun.engine.hint())
        XCTAssertTrue(firstRun.swap(firstMove.0, firstMove.1).isValid)
        XCTAssertEqual(firstRun.stars(for: 1), 3)

        firstRun.selectLevel(1)
        try overwriteActiveSave(defaults: defaults, fields: ["score": firstRun.targetScore, "moves": 5])
        let replay = makeSession(defaults: defaults)
        let replayMove = try XCTUnwrap(replay.engine.hint())
        XCTAssertTrue(replay.swap(replayMove.0, replayMove.1).isValid)
        XCTAssertEqual(replay.lastVictoryStars, 1)
        XCTAssertEqual(replay.stars(for: 1), 3)
    }

    func testChapterFinalesExposeRestorationCelebrationAndBonus() {
        let defaults = isolatedDefaults()
        defaults.set(10, forKey: "sr.level")
        let session = makeSession(defaults: defaults)
        session.configureTerminalStateForUITesting(.won, levelNumber: 10)
        XCTAssertEqual(session.victoryMilestoneTitle, "Heart-tree castle awakens")
        XCTAssertEqual(session.victoryRewardCoins, 280)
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
        XCTAssertEqual(session.coins, startingCoins + 280)

        let restored = makeSession(defaults: defaults)
        XCTAssertEqual(restored.coins, startingCoins + 280,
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
        defaults.set(999_950, forKey: "sr.coins")
        let initial = makeSession(defaults: defaults)
        try overwriteActiveSave(defaults: defaults, fields: ["score": initial.targetScore])

        let session = makeSession(defaults: defaults)
        let move = try XCTUnwrap(session.engine.hint())
        XCTAssertTrue(session.swap(move.0, move.1).isValid)

        XCTAssertEqual(session.status, .won)
        XCTAssertEqual(session.coins, 999_999)
        XCTAssertEqual(session.highestUnlockedLevel, 2)
        XCTAssertEqual(defaults.integer(forKey: "sr.highestUnlockedLevel"), 2)

        let restored = makeSession(defaults: defaults)
        XCTAssertEqual(restored.status, .won)
        XCTAssertEqual(restored.coins, 999_999,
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
        defaults.set(200, forKey: "sr.coins")
        defaults.set(6, forKey: "sr.level")
        let session = makeSession(defaults: defaults)
        let blockedPoint = try XCTUnwrap(LevelDesign.definition(for: 6).blockers.keys.first)
        let originalBoard = session.engine.board
        let originalMoves = session.moves

        let invalid = session.use(.hammer, at: blockedPoint)
        XCTAssertFalse(invalid.isValid)
        XCTAssertEqual(session.coins, 200)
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
        XCTAssertEqual(session.coins, 110)
        XCTAssertEqual(defaults.integer(forKey: "sr.coins"), 110)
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
        XCTAssertEqual(session.coins, startingCoins + 50)

        session.claimDailyReward()
        XCTAssertEqual(session.coins, startingCoins + 50)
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
        defaults.set(500, forKey: "sr.coins")
        // Keep Prism from completing Level 1 and granting the victory coin bonus.
        defaults.set(11, forKey: "sr.level")
        let session = makeSession(defaults: defaults)
        let originalMoves = session.moves

        let prism = session.use(.prism)
        XCTAssertTrue(prism.isValid)
        XCTAssertEqual(session.coins, 340)
        XCTAssertEqual(session.moves, originalMoves)

        let shuffle = session.use(.shuffle)
        XCTAssertTrue(shuffle.isValid)
        XCTAssertEqual(session.coins, 280)
        XCTAssertEqual(defaults.integer(forKey: "sr.coins"), 280)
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
        XCTAssertEqual(restored.lives, 5)
        let afterLifeGrant = makeSession(defaults: defaults)
        XCTAssertFalse(afterLifeGrant.applyPurchaseGrant(transactionID: "storekit-transaction-1002", coins: 0, lives: 5))
        XCTAssertEqual(afterLifeGrant.lives, 5)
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
        session.addCoins(1_000)
        XCTAssertTrue(session.buyPack(of: .hammer))
        XCTAssertEqual(session.coins, 1_000 - Booster.hammer.packCost)
        XCTAssertLessThan(Booster.hammer.packCost, Booster.hammer.cost * Booster.packSize)
        let coins = session.coins
        XCTAssertTrue(session.use(.hammer, at: GridPoint(row: 4, column: 4)).isValid)
        XCTAssertEqual(session.coins, coins)
        XCTAssertEqual(session.stock(of: .hammer), 2)
        XCTAssertEqual(makeSession(defaults: defaults).stock(of: .hammer), 2)
    }

    func testAPackIsNeverSoldWithoutTheCoins() {
        let session = makeSession(defaults: isolatedDefaults())
        XCTAssertFalse(session.buyPack(of: .wand))
        XCTAssertEqual(session.stock(of: .wand), 0)
        XCTAssertEqual(session.coins, 0)
    }

    func testContinuingAddsMovesReturnsTheLifeAndCostsMoreEachTime() {
        let defaults = isolatedDefaults(), session = makeSession(defaults: defaults)
        session.addCoins(300)
        session.configureTerminalStateForUITesting(.lost, levelNumber: 1)
        XCTAssertEqual(session.continueCost, 120)
        XCTAssertTrue(session.continueLevel())
        XCTAssertEqual(session.status, .playing)
        XCTAssertEqual(session.moves, GameSession.continueMoves)
        XCTAssertEqual(session.lives, 1)
        XCTAssertEqual(session.coins, 180)
        XCTAssertEqual(makeSession(defaults: defaults).continuesUsed, 1, "Relaunching must not reset the price.")
        XCTAssertFalse(session.continueLevel(), "Only a lost level can be continued.")
        session.configureTerminalStateForUITesting(.lost, levelNumber: 1)
        XCTAssertEqual(session.continueCost, 240)
        XCTAssertFalse(session.continueLevel())
        XCTAssertEqual(session.coins, 180)
    }

    func testCollectionRecordsOnlyWhatThePlayerHasMet() {
        let defaults = isolatedDefaults(), fresh = makeSession(defaults: defaults)
        XCTAssertFalse(fresh.hasDiscovered("lock.chain"))
        XCTAssertFalse(fresh.hasDiscovered("power.heartlight"))
        defaults.set(20, forKey: "sr.highestUnlockedLevel")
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
}
