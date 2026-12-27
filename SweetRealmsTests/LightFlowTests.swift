import XCTest
#if os(iOS)
import UIKit
#endif
@testable import SweetRealms

/// The great effects are simulated. They must form, hold together, let go, and leave nothing behind.
final class LightFlowTests: XCTestCase {
    private func run(_ physics: inout FlowPhysics, _ seconds: Double, _ each: (FlowPhysics) -> Void = { _ in }) {
        for _ in 0..<Int(seconds * 60) { physics.advance(1.0 / 60); each(physics) }
    }
    private var shows: [(String, FlowPhysics.Show)] {
        [("storm", .storm(eye: [4, 4], reach: 4.3, starts: 0, ends: 1.4, grand: true, thin: 1)), ("whirl", .storm(eye: [2, 6], reach: 2.8, starts: 0, ends: 0.8, grand: false, thin: 1)),
         ("heart", .heart(middle: [4, 4], side: 3.8, starts: 0, ends: 1.2, beats: [0.6, 0.9], hasWings: true, thin: 1)), ("surge", .surge(foot: [4, 1.7], tall: 4.3, starts: 0, ends: 1.6, beats: [0.9, 1.1, 1.3], thin: 1)),
         ("cross", .cross(middle: [3, 5], arms: [5, 3, 3, 5], starts: 0, ends: 0.9, thin: 1)),
         ("charm", .charm(on: FlowAnchor([4, 4]), side: 2.2, look: .gift, starts: 0, ends: 0.7, thin: 1)), ("comet", .comet(on: FlowAnchor([4, 4]), goal: [4, 4], size: 1.5, starts: 0, ends: 0.46, thin: 1)), ("love", .love(middle: [4, 4], from: 0.8, to: 3.6, starts: 0, ends: 0.6, beats: [0.2], thin: 1))]
    }

    func testEveryShowFormsHoldsAndClearsAway() {
        for (name, show) in shows {
            var physics = FlowPhysics()
            physics.shows = [show]
            XCTAssertLessThan(show.grains.count, 460, "\(name) must stay light enough for sixty frames a second.")
            run(&physics, show.ends - 0.05) { state in
                for grain in state.shows.first?.grains ?? [] {
                    XCTAssertTrue(grain.place.x.isFinite && grain.place.y.isFinite && grain.light.isFinite, name)
                    XCTAssertTrue((-14...22).contains(grain.place.x) && (-14...22).contains(grain.place.y), "\(name) \(grain.art ?? "light") \(grain.place)")
                }
            }
            XCTAssertEqual(physics.shows.count, 1)
            run(&physics, 2.2)
            XCTAssertTrue(physics.shows.isEmpty, "\(name) leaves nothing on the board.")
        }
    }

    func testTheCrystalIsWholeBeforeItsFirstBeat() {
        var physics = FlowPhysics()
        physics.shows = [shows[2].1]
        run(&physics, 0.52)
        let pieces = physics.shows[0].grains.filter { $0.art?.hasPrefix("HeartCrystalPiece") == true }
        XCTAssertEqual(pieces.count, CrystalPiece.heart.count)
        for (piece, home) in zip(pieces, CrystalPiece.heart) {
            XCTAssertEqual(piece.place.x, 4 + home.x * 3.8, accuracy: 0.16)
            XCTAssertEqual(piece.place.y, 4 + home.y * 3.8, accuracy: 0.26)
        }
    }

    func testItsPiecesFlyApartAndFall() {
        var physics = FlowPhysics()
        physics.width = 8
        physics.shows = [shows[2].1]
        run(&physics, 1.35)
        let apart = physics.shows[0].grains.filter { $0.isSolid }.map { hypot($0.place.x - 4, $0.place.y - 4) }.max() ?? 0
        XCTAssertGreaterThan(apart, 2.2)
        let high = physics.shows[0].grains.filter { $0.isSolid }.map(\.place.y).reduce(0, +)
        run(&physics, 0.5)
        XCTAssertLessThan(physics.shows.first?.grains.filter { $0.isSolid }.map(\.place.y).reduce(0, +) ?? 0, high)
    }

    func testLightFollowsWhatItBelongsTo() {
        let anchor = FlowAnchor([1, 6])
        var physics = FlowPhysics()
        physics.shows = [.charm(on: anchor, side: 2, look: .wand, starts: 0, ends: 1, thin: 1)]
        for frame in 1...48 {
            anchor.note([1 + Double(frame) * 0.12, 6 - Double(frame) * 0.06], at: Double(frame) / 60)
            physics.advance(1.0 / 60)
            guard frame > 20 else { continue }
            let near = physics.shows[0].grains.filter { !$0.isFixed && $0.pull > 3000 }.map(\.place), middle = near.reduce(SIMD2(0, 0), +) / Double(near.count), at = anchor.place(at: Double(frame) / 60)
            XCTAssertLessThan(hypot(middle.x - at.x, middle.y - at.y), 0.9, "The light stays round the booster.")
        }
    }

    @MainActor func testEveryElementOfTheAtlasIsUsedAndInTheApp() {
        let used = Set(shows.flatMap { $0.1.grains.compactMap(\.art) })
        for name in LightFlow.art { XCTAssertTrue(used.contains(name), "\(name) is not used") }
        #if os(iOS)
        for name in used { XCTAssertNotNil(UIImage(named: name), name) }
        #endif
    }
}
