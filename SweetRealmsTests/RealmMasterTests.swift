import GameCore
import XCTest
@testable import SweetRealms

@MainActor
final class RealmMasterTests: XCTestCase {
    private func session(level: Int = 1, highest: Int = 1, stars: [Int: Int] = [:]) -> GameSession {
        let suite = "RealmMasterTests.\(UUID().uuidString)", defaults = UserDefaults(suiteName: suite)!
        addTeardownBlock { defaults.removePersistentDomain(forName: suite) }
        defaults.set(level, forKey: "sr.level")
        defaults.set(highest, forKey: "sr.highestUnlockedLevel")
        return GameSession(defaults: defaults, startsLifeTimer: false)
    }

    func testEveryKingdomHasItsOwnMasterOnItsLastLevels() {
        XCTAssertEqual(AtlasRealm.allCases.map { RealmMaster.of(realm: $0).levels }, [[10, 40, 70], [20, 50, 80], [30, 60, 90]])
        XCTAssertEqual(Set(AtlasRealm.allCases.map(RealmMaster.of(realm:))).count, 3)
        for level in 1...120 {
            XCTAssertEqual(RealmMaster.guarding(level) != nil, level % 10 == 0, "level \(level)")
            if let master = RealmMaster.guarding(level) { XCTAssertEqual(master.realm, .containing(level: level)) }
        }
    }

    func testHeartIsFullAtTheStartAndGoneWithTheLastGoal() {
        for level in [10, 20, 30, 40, 50, 60, 70, 80, 90] {
            let game = session(level: level, highest: level)
            XCTAssertNotNil(game.masterOfLevel)
            XCTAssertEqual(game.masterHealth, 1, accuracy: 0.0001, "level \(level)")
        }
        let game = session()
        game.configureTerminalStateForUITesting(.won, levelNumber: 10)
        XCTAssertEqual(game.masterHealth, 0)
    }

    func testAGiftWaitsForEveryMasterBeatenAndIsGivenOnce() {
        let game = session(level: 21, highest: 21)
        XCTAssertEqual(game.masterQuests.count, 9)
        XCTAssertEqual(game.masterQuests.filter(\.isReady).map(\.id), ["master.10", "master.20"])
        let keys = game.stock(of: .key), coins = game.coins
        XCTAssertTrue(game.claimQuest("master.10"))
        XCTAssertFalse(game.claimQuest("master.10"))
        XCTAssertFalse(game.claimQuest("master.30"))
        XCTAssertEqual(game.stock(of: .key), keys + 1)
        XCTAssertEqual(game.coins, coins)
        let potions = game.stock(of: .potion)
        game.collectEverything()
        XCTAssertGreaterThanOrEqual(game.stock(of: .potion), potions + 1)
        XCTAssertEqual(game.masterQuests.filter(\.isReady).count, 0)
        XCTAssertEqual(game.masterQuests.map { $0.gift?.count }, [1, 1, 1, 2, 2, 2, 3, 3, 3])
    }

    func testMastersJoinTheCompanionsOnceBeaten() {
        let before = CollectionFamily.companions.entries(in: session(level: 10, highest: 10)), after = CollectionFamily.companions.entries(in: session(level: 11, highest: 11))
        XCTAssertEqual(before.count, 6)
        XCTAssertEqual(before.filter { $0.id.hasPrefix("master.") && $0.isFound }.count, 0)
        XCTAssertEqual(after.filter { $0.id.hasPrefix("master.") && $0.isFound }.map(\.title), ["Oakheart"])
    }

    func testBendingNeverFoldsAMaster() {
        for pose in [RealmMasterScene.Pose(), .init(breath: 1.9, sway: 0.05, squash: 0.05), .init(breath: -1, sway: -0.14, squash: -0.17, lean: 0.10), .init(breath: 1, sway: 0.15, squash: 0.03, lean: -0.10)] {
            for row in 0..<7 {
                for column in 0..<6 {
                    let u = CGFloat(column) / 6, v = CGFloat(row) / 7
                    XCTAssertLessThan(RealmMasterScene.bend(u, v, pose: pose).x, RealmMasterScene.bend(u + 1.0 / 6, v, pose: pose).x)
                    XCTAssertLessThan(RealmMasterScene.bend(u, v, pose: pose).y, RealmMasterScene.bend(u, v + 1.0 / 7, pose: pose).y)
                }
            }
        }
    }

    /// The master stands in free space: never on the board, never on a booster.
    func testMasterStandsBetweenBoardAndShelfOnEveryPhone() {
        for size in [CGSize(width: 393, height: 759), CGSize(width: 402, height: 778), CGSize(width: 440, height: 860), CGSize(width: 420, height: 816), CGSize(width: 390, height: 763)] {
            let layout = PlayLayout(size: size, below: 34), place = layout.masterFrame
            XCTAssertGreaterThan(place.minY, layout.boardFrame.maxY - layout.board * 0.02)
            XCTAssertLessThanOrEqual(place.maxY, size.height - layout.tray / 2 - layout.medallion / 2 + 12)
            XCTAssertGreaterThan(place.height, 60, "\(size)")
        }
    }
}
