import XCTest
@testable import GameCore

final class CampaignPacingTests: XCTestCase {
    func testOpeningTeachesOneObjectiveAtATime() {
        for level in 1...3 {
            let definition = LevelDesign.definition(for: level)
            XCTAssertNil(definition.collectionKind, "Opening level \(level) should focus on matching and score")
            XCTAssertEqual(definition.collectionTarget, 0)
            XCTAssertTrue(definition.blockers.isEmpty)
        }

        for level in 4...5 {
            let definition = LevelDesign.definition(for: level)
            XCTAssertNotNil(definition.collectionKind)
            XCTAssertGreaterThan(definition.collectionTarget, 0)
            XCTAssertTrue(definition.blockers.isEmpty, "Collection is taught before blockers are combined")
        }

        let blockerIntroduction = LevelDesign.definition(for: 6)
        XCTAssertNil(blockerIntroduction.collectionKind)
        XCTAssertFalse(blockerIntroduction.blockers.isEmpty)
    }

    func testCampaignUsesBreatherLevelsAfterDifficultyPeaks() {
        for level in [15, 25] {
            let definition = LevelDesign.definition(for: level)
            XCTAssertTrue(definition.blockers.isEmpty)
            XCTAssertGreaterThanOrEqual(definition.moves, 25)
        }
        for level in [10, 20, 30] {
            XCTAssertGreaterThanOrEqual(LevelDesign.definition(for: level).moves, 27)
        }
    }

    func testAllThirtyLevelsStayWithinReadableObjectiveBudgets() {
        XCTAssertEqual(LevelDesign.campaign.count, 30)
        for (index, definition) in LevelDesign.campaign.enumerated() {
            XCTAssertGreaterThanOrEqual(definition.moves, 20, "Level \(index + 1) needs a fair move budget")
            XCTAssertLessThanOrEqual(definition.collectionTarget, definition.moves + 2,
                                     "Level \(index + 1) collection target is too dense for its move budget")
            XCTAssertLessThanOrEqual(definition.blockers.count, 6)
            XCTAssertLessThanOrEqual(definition.scoreTarget / definition.moves, 230,
                                     "Level \(index + 1) score target is too aggressive per move")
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
        XCTAssertGreaterThan(level31.scoreTarget, level30.scoreTarget)
    }
}
