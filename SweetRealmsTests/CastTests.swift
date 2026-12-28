import GameCore
import SpriteKit
import XCTest
@testable import SweetRealms

@MainActor
final class CastTests: XCTestCase {
    private let acts: [CastMember.Act] = [.idle, .magic, .cheer, .laugh, .surprised, .worried, .sleep, .hurt, .crouch, .leap, .land]

    /// When one painting turns into the next, two pairs of wings must never be seen at once.
    @MainActor func testWingsFoldAndOpenInsteadOfFading() {
        let bird = CastNode(.skye, height: 120, seed: 3)
        bird.hasWhims = false
        var time = 1.0
        for _ in 0..<30 { time += 1.0 / 60; bird.tick(time) }
        bird.feel(.cheer, for: 2)
        var most = 0
        for _ in 0..<60 {
            time += 1.0 / 60
            bird.tick(time)
            let shades = bird.figure.children.compactMap { $0 as? SKSpriteNode }.filter { $0.alpha > 0.02 && $0.alpha < 0.98 && $0.name == "wing" }
            most = max(most, shades.count)
        }
        XCTAssertEqual(most, 0, "A wing is there or it is not; it is never half seen.")
    }

    func testEveryDoingHasItsPaintingWithTheSameMarks() {
        for member in CastMember.allCases {
            let idle = CastPose.all[member.art + "Idle"]
            for act in acts {
                guard let pose = CastPose.all[member.pose(for: act)] else { XCTFail(member.pose(for: act)); continue }
                XCTAssertNotNil(pose.part("Body"), member.pose(for: act))
                XCTAssertEqual(pose.body.count, 6)
                if pose.part("Head") != nil { XCTAssertEqual(pose.head.count, idle?.head.count, member.pose(for: act)) }
            }
            // The dragon's eyes glow; everybody else can close them.
            if member != .ember { XCTAssertEqual(idle?.lids.count, 2, "\(member) can close its eyes") }
        }
    }

    /// At rest every part lies exactly where it was painted.
    func testAtRestItIsThePainting() {
        for (name, pose) in CastPose.all {
            let body = CastSkeleton(pose: pose, hold: CastHold())
            for part in pose.parts {
                let place = body.placer(for: part, chain: nil, joints: [])
                for point in [CGPoint(x: part.box.minX, y: part.box.minY), CGPoint(x: part.box.midX, y: part.box.midY), CGPoint(x: part.box.maxX, y: part.box.maxY)] {
                    let moved = place(point)
                    XCTAssertEqual(moved.x, point.x, accuracy: 0.004, "\(name) \(part.name)")
                    XCTAssertEqual(moved.y, point.y, accuracy: 0.004, "\(name) \(part.name)")
                }
            }
        }
    }

    /// On the way from one painting to the next both have their joints in the same place, so it swings and does not fade.
    func testPaintingsMeetJointByJoint() {
        for member in CastMember.allCases {
            guard let from = CastPose.all[member.art + "Idle"], let to = CastPose.all[member.pose(for: .magic)] else { return XCTFail(member.name) }
            for share in [CGFloat(0), 0.3, 0.5, 0.8, 1] {
                let old = CastSkeleton(pose: from, hold: CastHold(), other: to, share: share), new = CastSkeleton(pose: to, hold: CastHold(), other: from, share: 1 - share)
                for part in from.parts where part.name != "Body" && part.name != "Head" {
                    guard let twin = to.part(part.name) else { continue }
                    let a = old.hinge(of: part), b = new.hinge(of: twin)
                    XCTAssertEqual(a.root.x, b.root.x, accuracy: 0.03, "\(member) \(part.name)")
                    XCTAssertEqual(a.root.y, b.root.y, accuracy: 0.03, "\(member) \(part.name)")
                    XCTAssertGreaterThan(a.axis.dx * b.axis.dx + a.axis.dy * b.axis.dy, 0.98, "\(member) \(part.name)")
                }
            }
        }
    }

    /// Breathing, blinking and floating come back to where they began, so the idle never jumps.
    func testTheIdleLoops() {
        for member in CastMember.allCases {
            var blinks = false, low = CGFloat(1), high = CGFloat(-1)
            for step in 0..<240 {
                let t = CGFloat(step) / 60, a = CastMotion.hold(member, .idle, t, 0, clock: t, flies: false), b = CastMotion.hold(member, .idle, t, 0, clock: t + CastMotion.round, flies: false)
                XCTAssertEqual(a.breath, b.breath, accuracy: 1e-6)
                XCTAssertEqual(a.tilt, b.tilt, accuracy: 1e-6)
                XCTAssertEqual(a.blink, b.blink, accuracy: 1e-3)
                blinks = blinks || a.blink > 0.9
                low = min(low, a.breath); high = max(high, a.breath)
            }
            XCTAssertTrue(blinks, member.name)
            XCTAssertGreaterThan(high - low, 1.5)
        }
    }

    /// It winds up, leaps out, strikes, and comes home, without a single jump in between.
    func testEveryDoingHasItsStages() {
        for member in CastMember.allCases {
            for (act, length) in [(CastMember.Act.magic, CGFloat(3.1)), (.cheer, 3.0), (.cheer, 2.4), (.laugh, 3.0)] {
                let at = CastMotion.stages(member, act, length)
                XCTAssertLessThan(at.act, at.back)
                XCTAssertLessThan(at.back, at.end)
                let wound = CastMotion.hold(member, act, at.act * 0.9, length, clock: at.act * 0.9, flies: false)
                XCTAssertLessThan(wound.squash, -0.05, "\(member) \(act) winds up")
                var before = CastMotion.hold(member, act, 0, length, clock: 0, flies: false), highest: CGFloat = 0, longest: CGFloat = 0
                for step in 1...Int(length * 60) {
                    let t = CGFloat(step) / 60, hold = CastMotion.hold(member, act, t, length, clock: t, flies: false)
                    XCTAssertLessThan(abs(hold.lift - before.lift), 0.085, "\(member) \(act) \(t)")
                    XCTAssertLessThan(abs(hold.squash - before.squash), 0.11, "\(member) \(act) \(t)")
                    XCTAssertLessThan(abs(hold.tilt - before.tilt), 0.09, "\(member) \(act) \(t)")
                    highest = max(highest, hold.lift); longest = max(longest, hold.squash)
                    before = hold
                }
                XCTAssertGreaterThan(highest, 0.03, "\(member) \(act) leaves the ground")
                XCTAssertGreaterThan(longest, 0.02, "\(member) \(act) stretches")
                let rest = CastMotion.hold(member, .idle, length, 0, clock: length, flies: false)
                XCTAssertEqual(before.squash, rest.squash, accuracy: 0.03, "\(member) \(act) comes home")
                XCTAssertEqual(before.lift, rest.lift, accuracy: 0.03, "\(member) \(act) comes home")
            }
        }
    }
    /// Something it does for good never ends and never breaks.
    func testDoingsForGoodRunOn() {
        for member in CastMember.allCases {
            for act in acts {
                XCTAssertTrue(CastMotion.beats(member, act, 0).isEmpty)
                for t in stride(from: CGFloat(0), to: 20, by: 0.37) { XCTAssertTrue(CastMotion.hold(member, act, t, 0, clock: t, flies: false).squash.isFinite, "\(member) \(act)") }
            }
        }
    }

    /// Bones hang back when the body starts, swing on when it stops, and come to rest.
    func testLooseThingsFollowLate() {
        let nature = CastChain.nature(of: "Tail", member: .spark), axis = CGVector(dx: -1, dy: 0)
        var tail = CastChain(), root = CGPoint.zero, most: CGFloat = 0
        for step in 0..<20 { root.y += CGFloat(min(step, 8)) * 0.004; tail.move(1 / 60, wants: [0, 0, 0], root: root, axis: axis, length: 0.4, nature: nature); most = max(most, abs(tail.bend[2])) }
        XCTAssertGreaterThan(most, 0.03)
        for _ in 0..<300 { tail.move(1 / 60, wants: [0, 0, 0], root: root, axis: axis, length: 0.4, nature: nature) }
        for link in tail.bend { XCTAssertEqual(link, 0, accuracy: 0.01) }
    }
    /// However hard it is pulled, a bone never bends so far that its picture folds.
    func testBonesNeverBreak() {
        for member in CastMember.allCases {
            for name in ["Tail", "Wing", "ArmL", "Cloak", "Hair", "EarL", "Pack", "ear", "cloth"] {
                let nature = CastChain.nature(of: name, member: member)
                var bone = CastChain()
                for step in 0..<240 {
                    let shake = CGPoint(x: step % 7 < 3 ? 0.3 : -0.3, y: step % 5 < 2 ? 0.4 : 0)
                    bone.move(1 / 30, wants: [1, 1, 1], root: shake, axis: CGVector(dx: 0.6, dy: 0.8), length: 0.3, nature: nature)
                    for link in bone.bend { XCTAssertLessThanOrEqual(abs(link), nature.most * 0.42 + 1e-6) }
                }
            }
        }
    }

    /// The fox is the face of the game; everybody else belongs to one kingdom, and every kingdom has a master and friends.
    func testEverybodyButTheFoxLivesInAKingdom() {
        XCTAssertEqual(CastMember.allCases.filter { $0.realm == nil }, [.spark, .wizard])
        for realm in AtlasRealm.allCases {
            let friends = CastMember.friends(of: realm), master = RealmMaster.of(realm: realm).member
            // The masters of the reef and of Emberpeak rule alone; friends from the other kingdoms come along.
            XCTAssertEqual(friends.isEmpty, realm == .sapphire || realm == .ember)
            XCTAssertTrue((friends + [master]).allSatisfy { $0.realm == realm })
        }
        for level in 1...90 {
            XCTAssertNil(CastMember.friend(for: level, met: []))
            let friend = CastMember.friend(for: level, met: CastMember.animals), realm = AtlasRealm.containing(level: level)
            XCTAssertNotNil(friend)
            if !CastMember.friends(of: realm).isEmpty { XCTAssertEqual(friend?.realm, realm) }
        }
        XCTAssertEqual(CastMember.friend(for: 15, met: [.petal, .nova]), .nova, "The last friend comes along into a new kingdom.")
        for realm in AtlasRealm.allCases { XCTAssertTrue(CastMember.friends(of: realm).allSatisfy { $0.starsToMeet != nil }) }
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
