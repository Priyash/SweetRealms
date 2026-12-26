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
            XCTAssertTrue((0.12...0.18).contains(layout.header / size.height), "\(name): header \(layout.header / size.height)")
            XCTAssertTrue((0.17...0.215).contains(layout.tray / size.height), "\(name): dock \(layout.tray / size.height)")
            XCTAssertTrue((0.60...0.68).contains(layout.stage / size.height), "\(name): stage \(layout.stage / size.height)")
        }
    }

    func testBoardIsAsWideAsItMayBeAndInTheMiddle() {
        for (name, size) in phones {
            let layout = PlayLayout(size: size)
            XCTAssertEqual(layout.board, size.width - 8, accuracy: 0.01, "\(name) should use the full width")
            XCTAssertEqual(layout.boardFrame.midY, layout.header + layout.stage / 2, accuracy: 0.01, name)
            XCTAssertGreaterThanOrEqual(layout.gap, name.contains("SE") ? PlayLayout.smallestGap - 0.01 : 36, "\(name): the Surge meter fits between header and board")
            XCTAssertLessThanOrEqual(layout.headerWidth, size.width - 8, name)
            // A cell is 1 / 8.96 of the art and must stay easy to hit.
            XCTAssertGreaterThanOrEqual(layout.board / 8.96, 40, name)
        }
    }

    func testDockKeepsComfortableTargets() {
        for (name, size) in phones {
            let layout = PlayLayout(size: size)
            XCTAssertGreaterThanOrEqual(layout.medallion, name.contains("SE") ? 60 : name.contains("mini") ? 65 : 68, name)
            XCTAssertLessThan(layout.medallion, layout.shelfCell, name)
            XCTAssertGreaterThanOrEqual(layout.menuSide, GameTheme.target, name)
            XCTAssertLessThanOrEqual(layout.shelfCell * (CGFloat(BoosterShelf.room + 1) + PlayLayout.menuShare), size.width - GameTheme.edge * 2 + 0.01, name)
        }
    }

    /// Opening the chest must never hide a jewel.
    func testChestTrayStaysBelowTheBoard() {
        for (name, size) in phones {
            let layout = PlayLayout(size: size, below: name.contains("SE") ? 0 : 34)
            XCTAssertLessThanOrEqual(layout.chestTray.height - layout.dip, size.height - layout.boardFrame.maxY, name)
            for tray in [Booster.aimed, Booster.instant] {
                let side = layout.chestMedallion(among: tray.count)
                XCTAssertGreaterThanOrEqual(side, GameTheme.target, name)
                XCTAssertLessThanOrEqual(side * CGFloat(tray.count), layout.width * 384 / 440, name)
            }
        }
    }

    func testEveryBoosterHasAPlaceInTheChest() {
        XCTAssertEqual(Set(Booster.aimed + Booster.instant), Set(Booster.allCases))
        XCTAssertEqual(Booster.aimed.count + Booster.instant.count, Booster.allCases.count)
    }

    func testShelfSuitsTheLevel() {
        let none: (Booster) -> Int = { _ in 0 }
        XCTAssertEqual(BoosterShelf(locks: 0, obstacles: 0, collects: false, stock: none).boosters, [.hammer, .rockets, .blast])
        XCTAssertEqual(BoosterShelf(locks: 0, obstacles: 4, collects: false, stock: none).boosters, [.hammer, .rockets, .blast])
        XCTAssertEqual(BoosterShelf(locks: 5, obstacles: 0, collects: true, stock: none).boosters, [.hammer, .rockets, .prism])
        XCTAssertTrue(BoosterShelf(locks: 0, obstacles: 0, collects: false, stock: { $0 == .gift ? 2 : 0 }).boosters.contains(.gift), "What the player owns comes first")
    }

    func testBoosterFromTheChestStaysAtHand() {
        var shelf = BoosterShelf(locks: 0, obstacles: 4, collects: false, stock: { _ in 0 })
        shelf.bring(.wand)
        XCTAssertEqual(shelf.boosters, [.hammer, .rockets, .wand])
        shelf.bring(.hammer)
        XCTAssertEqual(shelf.boosters, [.hammer, .rockets, .wand])
    }

    func testLargeWindowsStayInsideTheirBounds() {
        for size in tablets {
            let layout = PlayLayout(size: size)
            XCTAssertLessThanOrEqual(layout.board, min(size.width, layout.stage))
            XCTAssertLessThanOrEqual(layout.headerWidth, size.width)
        }
    }
}
