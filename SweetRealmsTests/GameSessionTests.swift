import XCTest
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
}
