import XCTest
@testable import GameCore

final class RealmEventTests: XCTestCase {
    func testThreeEventsAlwaysRunAndHandOverWithoutAGap() {
        for hour in stride(from: 0, to: 24 * 30, by: 5) {
            let now = Date(timeIntervalSince1970: 1_798_000_000 + Double(hour) * 3_600)
            let events = RealmEvent.current(at: now)
            XCTAssertEqual(events.map(\.kind), RealmEvent.Kind.allCases)
            for event in events {
                XCTAssertGreaterThan(event.ends, now)
                XCTAssertTrue(event.isRunning(at: now))
                XCTAssertFalse(event.isRunning(at: event.ends))
                XCTAssertEqual(RealmEvent.current(at: event.ends).first { $0.kind == event.kind }?.run, event.run + 1)
            }
        }
    }

    func testTimeLeftReadsLikeTheCard() {
        let event = RealmEvent.current(at: Date(timeIntervalSince1970: 1_798_000_000))[2]
        XCTAssertEqual(event.timeLeft(at: event.ends.addingTimeInterval(-2.5 * 86_400)), "2d 12h")
        XCTAssertEqual(event.timeLeft(at: event.ends.addingTimeInterval(-8 * 3_600 - 1_200)), "8h 20m")
        XCTAssertEqual(event.timeLeft(at: event.ends.addingTimeInterval(-30)), "1m")
    }

    func testProgressComesOnlyFromMatchingPlayAndStopsAtTheTarget() {
        var result = TurnResult(isValid: true)
        result.collected = [.amethyst: 7, .ruby: 40]
        result.locksOpened = 2
        result.blockersCleared = 3
        var events = RealmEvent.current(at: Date(timeIntervalSince1970: 1_798_000_000))
        for index in events.indices { events[index].record(result); events[index].recordWin() }
        XCTAssertEqual(events.map(\.progress), [7, 5, 1])
        for _ in 0..<100 { events[0].record(result) }
        XCTAssertEqual(events[0].progress, events[0].target)
        XCTAssertTrue(events[0].isComplete)
    }
}
