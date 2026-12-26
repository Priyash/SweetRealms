import GameCore
import SpriteKit
import XCTest
@testable import SweetRealms

@MainActor
final class CastTests: XCTestCase {
    private let acts: [CastMember.Act] = [.idle, .magic, .cheer, .laugh, .surprised, .worried, .sleep, .hurt, .crouch, .leap, .land]

    func testEveryDoingHasItsPictureAndItsJoints() {
        for member in CastMember.allCases {
            for act in acts {
                let pose = member.pose(for: act)
                XCTAssertNotNil(CastPlaces.poses[pose], pose)
                XCTAssertNotNil(CastRig.of[pose], pose)
            }
        }
        XCTAssertEqual(Set(CastRig.of.keys), Set(CastPlaces.poses.keys))
    }

    /// The fox is the face of the game; everybody else belongs to one kingdom, and every kingdom has a master and friends.
    func testEverybodyButTheFoxLivesInAKingdom() {
        XCTAssertEqual(CastMember.allCases.filter { $0.realm == nil }, [.spark, .wizard])
        for realm in AtlasRealm.allCases {
            let friends = CastMember.friends(of: realm), master = RealmMaster.of(realm: realm).member
            XCTAssertFalse(friends.isEmpty)
            XCTAssertTrue((friends + [master]).allSatisfy { $0.realm == realm })
        }
        for level in 1...90 { XCTAssertEqual(CastMember.friend(for: level).realm, .containing(level: level)) }
    }

    /// No pose ever tears or folds, whatever the character does.
    func testNoPoseFolds() {
        let holds = [CastHold(), CastHold(breath: 1.6, tilt: 0.07, turn: 1, squash: 0.10, lean: 0.05, drag: 0.30), CastHold(breath: -1, tilt: -0.08, turn: -1, squash: -0.16, lean: -0.05, drag: -0.30)]
        for member in CastMember.allCases {
            for act in acts {
                guard let rig = CastRig.of[member.pose(for: act)] else { continue }
                for hold in holds {
                    for moment in [CGFloat(0.4), 1.7, 3.1, 6.6] {
                        let n = CastMesh.columns
                        let net = (0...n).map { r in (0...n).map { c in CastMesh.move(CGPoint(x: CGFloat(c) / CGFloat(n), y: CGFloat(r) / CGFloat(n)), rig: rig, act: act, hold: hold, time: moment) } }
                        for r in 0..<n {
                            for c in 0..<n {
                                let a = net[r][c], b = net[r][c + 1], d = net[r + 1][c]
                                XCTAssertGreaterThan((b.x - a.x) * (d.y - a.y) - (d.x - a.x) * (b.y - a.y), 0, "\(member.pose(for: act)) \(act) cell \(c) \(r)")
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: The air

    private func fly(_ stuff: CastStuff, from place: CGPoint, speed: CGVector = CGVector(dx: 0, dy: 0), stir: CastBit.Stir? = nil, seconds: CGFloat) -> CastBit {
        var bit = CastBit(place: place, speed: speed, turn: 0, spin: 1, flip: 0.4, tumble: 2, stuff: stuff, life: 60), t: CGFloat = 0
        while t < seconds { bit.move(1 / 60, time: t, stir: stir, floor: 0); t += 1 / 60 }
        return bit
    }

    func testCrystalsFallFasterThanLeavesAndEmbersRise() {
        let top = CGPoint(x: 0, y: 1)
        let crystal = fly(.crystal, from: top, seconds: 0.6).place.y, leaf = fly(.leaf, from: top, seconds: 0.6).place.y
        XCTAssertLessThan(crystal, leaf - 0.05)
        XCTAssertLessThan(leaf, 1)
        XCTAssertGreaterThan(fly(.ember, from: top, seconds: 0.6).place.y, 1)
    }

    func testNothingFallsThroughTheGroundAndCrystalsBounce() {
        for stuff in CastStuff.allCases where stuff.air.weight > 0 { XCTAssertGreaterThanOrEqual(fly(stuff, from: CGPoint(x: 0, y: 0.4), seconds: 5).place.y, 0) }
        var bit = CastBit(place: CGPoint(x: 0, y: 0.5), speed: CGVector(dx: 0, dy: 0), turn: 0, spin: 0, flip: 0, tumble: 0, stuff: .crystal, life: 60), rose = false
        for step in 0..<120 { bit.move(1 / 60, time: CGFloat(step) / 60, stir: nil, floor: 0); if bit.speed.dy > 0.2 { rose = true } }
        XCTAssertTrue(rose)
    }

    /// Magic keeps things circling round the hand instead of letting them fall.
    func testMagicHoldsThingsRoundTheHand() {
        let hand = CGPoint(x: 0.3, y: 0.8), stir = CastBit.Stir(middle: hand, reach: 0.42, force: 1.5)
        for stuff in [CastStuff.leaf, .flake, .star, .spark, .butterfly] {
            let bit = fly(stuff, from: CGPoint(x: 0.5, y: 0.8), stir: stir, seconds: 1.5)
            XCTAssertLessThan(hypot(bit.place.x - hand.x, bit.place.y - hand.y), 0.48, "\(stuff)")
        }
    }
}
