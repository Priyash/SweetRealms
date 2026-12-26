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

    /// Every part of every master has its picture and its place, in all faces.
    func testEveryPartOfTheMastersHasItsPlace() {
        for master in RealmMaster.allCases {
            for part in RealmMasterScene.order(of: master) { XCTAssertNotNil(RealmMasterParts.place[RealmMasterScene.art(of: master, part: part)], "\(master) \(part)") }
            for face in ["EyesProud", "EyesShut", "EyesHurt", "EyesFriend", "MouthProud", "MouthHurt", "MouthFriend"] { XCTAssertNotNil(RealmMasterParts.place["M" + master.name + face]) }
            XCTAssertNotNil(RealmMasterParts.still[master.rawValue])
        }
    }

    func testBendingNeverFoldsAMaster() {
        let poses = [RealmMasterPose(), RealmMasterPose(breath: 1.7, squash: 0.06, tilt: 0.12, turn: 1, nod: 1, left: 0.25, right: 0.4, brow: 1, frown: -0.62, talk: 1, drag: 0.34, bounce: 0.9, wind: 3.4, spin: 1, orbit: 4),
                     RealmMasterPose(breath: -1, squash: -0.15, lean: 0.12, tilt: -0.15, turn: -1, nod: -0.4, left: -0.2, right: -0.3, brow: -0.3, frown: 0.3, talk: 0, drag: -0.34, bounce: -0.9, wind: 2.2, spin: 5, orbit: 1)]
        for master in RealmMaster.allCases {
            for part in RealmMasterScene.order(of: master) {
                guard let place = RealmMasterParts.place[RealmMasterScene.art(of: master, part: part)] else { continue }
                for pose in poses {
                    for moment in [CGFloat(0.3), 1.1, 2.9, 7.7] {
                        func at(_ c: Int, _ r: Int) -> CGPoint { RealmMasterMotion.move(CGPoint(x: place.minX + place.width * CGFloat(c) / 9, y: place.minY + place.height * CGFloat(r) / 9), part: part, of: master, pose: pose, time: moment) }
                        for r in 0..<9 {
                            for c in 0..<9 {
                                let a = at(c, r), b = at(c + 1, r), d = at(c, r + 1)
                                XCTAssertGreaterThan((b.x - a.x) * (d.y - a.y) - (d.x - a.x) * (b.y - a.y), 0, "\(master) \(part) cell \(c) \(r)")
                            }
                        }
                    }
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
