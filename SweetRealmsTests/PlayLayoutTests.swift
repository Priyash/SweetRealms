import XCTest
@testable import SweetRealms

/// The play screen on every iPhone from 16 on, two smaller ones, and very large windows. Sizes are the safe area in points.
final class PlayLayoutTests: XCTestCase {
    /// The phones this game is made for.
    private let phones: [(name: String, size: CGSize)] = [
        ("iPhone 16e, 17e", CGSize(width: 390, height: 763)),
        ("iPhone 16", CGSize(width: 393, height: 759)),
        ("iPhone 16 Pro, 17, 17 Pro, 18 Pro", CGSize(width: 402, height: 778)),
        ("iPhone Air", CGSize(width: 420, height: 810)),
        ("iPhone 16 Plus", CGSize(width: 430, height: 839)),
        ("iPhone 16, 17, 18 Pro Max", CGSize(width: 440, height: 860)),
        // Older and smaller, but still able to run iOS 18.
        ("iPhone SE", CGSize(width: 375, height: 647)),
        ("iPhone 13 mini", CGSize(width: 375, height: 728))
    ]
    private let tablets: [CGSize] = [CGSize(width: 744, height: 1_089), CGSize(width: 1_024, height: 1_322), CGSize(width: 1_133, height: 700)]

    func testZonesFillTheScreenAndNothingScrolls() {
        for (name, size) in phones {
            let layout = PlayLayout(size: size)
            XCTAssertEqual(layout.header + layout.stage + layout.tray, size.height, accuracy: 0.01, name)
            XCTAssertTrue((0.12...0.17).contains(layout.header / size.height), "\(name): header \(layout.header / size.height)")
            XCTAssertTrue((0.13...0.155).contains(layout.tray / size.height), "\(name): ledge \(layout.tray / size.height)")
            XCTAssertTrue((0.65...0.75).contains(layout.stage / size.height), "\(name): stage \(layout.stage / size.height)")
        }
    }

    func testBoardIsAsWideAsItMayBeAndTheBeamFitsAboveIt() {
        for (name, size) in phones {
            let layout = PlayLayout(size: size)
            if name.contains("SE") { XCTAssertGreaterThan(layout.board, 325, name) }
            else { XCTAssertEqual(layout.board, size.width - PlayLayout.edge * 2, accuracy: 0.01, "\(name) should use the full width between the edge gestures") }
            XCTAssertGreaterThanOrEqual(layout.beamRise - layout.beam / 2, 0, "\(name): the beam must not cover the board")
            XCTAssertLessThanOrEqual(layout.beamRise + layout.beam / 2, layout.gap, "\(name): the beam must not meet the header")
        }
    }

    func testBoostersKeepAComfortableTargetAndStandOnTheLedge() {
        for (name, size) in phones {
            let layout = PlayLayout(size: size)
            XCTAssertGreaterThanOrEqual(layout.medallion, 60, name)
            XCTAssertLessThanOrEqual(layout.medallion, layout.boosterCell, name)
            XCTAssertLessThanOrEqual(4 + layout.medallion + 16, layout.tray, "\(name): the price fits under the booster")
            XCTAssertLessThan(layout.ledgeTop, 4 + layout.medallion, name)
            // The art must reach the bottom edge of the screen, past the 34-point Home Indicator area.
            let ledge = layout.width * 1.02 * PlayLayout.ledgeArt.height / PlayLayout.ledgeArt.width
            XCTAssertGreaterThanOrEqual(layout.ledgeTop + ledge, layout.tray + 34, name)
        }
    }

    func testLargeWindowsStayInsideTheirBounds() {
        for size in tablets {
            let layout = PlayLayout(size: size)
            XCTAssertLessThanOrEqual(layout.board, size.width)
            XCTAssertLessThanOrEqual(layout.beam, layout.gap)
        }
    }
}
