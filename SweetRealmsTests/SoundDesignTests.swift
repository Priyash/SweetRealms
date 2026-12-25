import XCTest
@testable import SweetRealms

final class SoundDesignTests: XCTestCase {
    func testCascadeClimbsAndThenHolds() {
        let steps = (1...8).map(SoundDesign.climb)
        XCTAssertEqual(steps.first, 0)
        XCTAssertEqual(steps, steps.sorted())
        XCTAssertEqual(steps.last, 12, "A very long chain stays at the top instead of becoming shrill.")
    }

    func testEveryLevelHasAThemeAndItsOwnAir() {
        XCTAssertEqual(SoundDesign.track(forLevel: 10), "emerald_theme")
        XCTAssertEqual(SoundDesign.track(forLevel: 11), "crystal_theme")
        XCTAssertEqual(SoundDesign.track(forLevel: 21), "celestial_theme")
        XCTAssertEqual(SoundDesign.track(forLevel: 31), "emerald_theme", "The second journey starts in the first realm.")
        XCTAssertEqual(SoundDesign.ambience(forTrack: "crystal_theme"), "crystal_ambience")
        XCTAssertEqual(SoundDesign.ambience(forTrack: SoundDesign.homeTrack), "atlas_ambience")
    }

    func testTheStrongestPowersLeadWhenSeveralFire() {
        XCTAssertEqual(SoundDesign.event(forPowers: ["row", "column"]), [.rocket])
        XCTAssertEqual(SoundDesign.event(forPowers: ["row", "bomb", "heartlight"]), [.wrappedJewel, .bomb])
        XCTAssertEqual(SoundDesign.event(forPowers: []), [.cascade])
    }

    func testMusicLeansForwardOnlyForTheLastMoves() {
        XCTAssertEqual(SoundDesign.tempo(movesLeft: 6, isPlaying: true), 1)
        XCTAssertGreaterThan(SoundDesign.tempo(movesLeft: 5, isPlaying: true), 1)
        XCTAssertEqual(SoundDesign.tempo(movesLeft: 0, isPlaying: false), 1)
    }

    func testTheSameSoundIsNotStackedInOneInstant() {
        var book = VoiceBook(voices: 4)
        let cue = SoundDesign.cue(for: .iceBreak)
        XCTAssertNotNil(book.claim(.iceBreak, cue: cue, at: 10, lasting: 1))
        XCTAssertNil(book.claim(.iceBreak, cue: cue, at: 10.01, lasting: 1))
        XCTAssertNotNil(book.claim(.iceBreak, cue: cue, at: 10 + cue.rest, lasting: 1))
    }

    func testImportantSoundsTakeAVoiceFromLesserOnesButNeverTheReverse() {
        var book = VoiceBook(voices: 2)
        XCTAssertEqual(book.claim(.land, cue: SoundDesign.cue(for: .land), at: 0, lasting: 5), 0)
        XCTAssertEqual(book.claim(.victory, cue: SoundDesign.cue(for: .victory), at: 0, lasting: 5), 1)
        XCTAssertEqual(book.claim(.surge, cue: SoundDesign.cue(for: .surge), at: 1, lasting: 5), 0)
        XCTAssertNil(book.claim(.tap, cue: SoundDesign.cue(for: .tap), at: 2, lasting: 1))
        XCTAssertEqual(book.claim(.tap, cue: SoundDesign.cue(for: .tap), at: 7, lasting: 1), 0)
    }
}
