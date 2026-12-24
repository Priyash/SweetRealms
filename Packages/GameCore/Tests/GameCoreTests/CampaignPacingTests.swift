import XCTest
@testable import GameCore

final class CampaignPacingTests: XCTestCase {
    func testOpeningTeachesOneObjectiveAtATime() {
        XCTAssertNil(LevelDesign.definition(for: 1).collectionKind, "The first level is about matching")
        XCTAssertNotNil(LevelDesign.definition(for: 2).collectionKind)
        for level in 1...2 { XCTAssertTrue(LevelDesign.definition(for: level).blockers.isEmpty) }
        let ice = LevelDesign.definition(for: 3)
        XCTAssertNil(ice.collectionKind, "Obstacles are taught on their own")
        XCTAssertFalse(ice.blockers.isEmpty)
    }

    func testReliefFollowsEveryWall() {
        for level in 1..<30 where LevelDesign.definition(for: level).role.isWall {
            XCTAssertEqual(LevelDesign.definition(for: level + 1).role, .relief, "level \(level + 1)")
        }
    }

    func testAllThirtyLevelsStayReadable() {
        XCTAssertEqual(LevelDesign.campaign.count, 30)
        for (index, definition) in LevelDesign.campaign.enumerated() {
            XCTAssertTrue(DifficultyCurve.allowedMoves.contains(definition.moves), "level \(index + 1)")
            XCTAssertLessThanOrEqual(definition.blockers.count + definition.locks.count, 14, "level \(index + 1)")
            XCTAssertLessThanOrEqual(definition.config.objectives.count, 4, "The top bar shows four goals at most")
        }
    }

    func testCampaignRealmIdentityMatchesTheThreeAtlasActs() {
        for level in 1...10 {
            XCTAssertEqual(LevelDesign.definition(for: level).region, "EMERALD ENCHANTMENT")
        }
        for level in 11...20 {
            XCTAssertEqual(LevelDesign.definition(for: level).region, "CRYSTAL AURORA")
        }
        for level in 21...30 {
            XCTAssertEqual(LevelDesign.definition(for: level).region, "CELESTIAL KINGDOM")
        }
    }

    func testEndlessTrackContinuesBeyondLaunchCampaign() {
        let level30 = LevelDesign.definition(for: 30)
        let level31 = LevelDesign.definition(for: 31)
        XCTAssertEqual(level30.name, "The Enchanted Crown")
        XCTAssertNotEqual(level31.name, level30.name)
        XCTAssertGreaterThan(level31.config.targetDifficulty, LevelDesign.definition(for: 1).config.targetDifficulty)
    }
}
