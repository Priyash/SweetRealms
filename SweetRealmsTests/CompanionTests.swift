import XCTest
@testable import SweetRealms

final class CompanionTests: XCTestCase {
    private let poses: [CompanionNode.Pose] = [
        .init(), .init(breath: 1, tilt: 0.11, flap: 1, squash: 0.03, lean: 0.05), .init(breath: 0.6, tilt: -0.09, flap: 1, squash: 0.09, lean: -0.07),
        .init(breath: 1.7, tilt: -0.13, flap: 0, squash: -0.05, lean: 0)
    ]

    func testARestingPoseLeavesThePaintingUntouched() {
        for u in stride(from: CGFloat(0), through: 1, by: 0.25) {
            for v in stride(from: CGFloat(0), through: 1, by: 0.25) {
                let point = CompanionNode.bend(u, v, pose: .init(), neck: 0.46, wings: 0.18...0.62)
                XCTAssertEqual(point.x, u, accuracy: 0.0001)
                XCTAssertEqual(point.y, v, accuracy: 0.0001)
            }
        }
    }

    /// A folded grid would tear the painting, so neighbours must keep their order.
    func testNoPoseFoldsThePainting() {
        for character in CompanionCharacter.allCases {
            for pose in poses {
                for row in 0...7 {
                    for column in 0..<6 {
                        let v = CGFloat(row) / 7
                        let left = CompanionNode.bend(CGFloat(column) / 6, v, pose: pose, neck: character.neck, wings: character.wingBand)
                        let right = CompanionNode.bend(CGFloat(column + 1) / 6, v, pose: pose, neck: character.neck, wings: character.wingBand)
                        XCTAssertLessThan(left.x, right.x)
                    }
                }
                for column in 0...6 {
                    for row in 0..<7 {
                        let u = CGFloat(column) / 6
                        let low = CompanionNode.bend(u, CGFloat(row) / 7, pose: pose, neck: character.neck, wings: character.wingBand)
                        let high = CompanionNode.bend(u, CGFloat(row + 1) / 7, pose: pose, neck: character.neck, wings: character.wingBand)
                        XCTAssertLessThan(low.y, high.y)
                    }
                }
            }
        }
    }

    func testEveryRealmHasItsOwnFriend() {
        XCTAssertEqual(Set(AtlasRealm.allCases.map(CompanionCharacter.forRealm)).count, AtlasRealm.allCases.count)
    }

    /// Ears, paws and tails turn without tearing or folding the painting, in every feeling.
    func testJointsNeverFoldThePainting() {
        let feelings: [CompanionEmotion] = [.idle, .happy, .cheer, .surprised, .worried, .sleepy]
        for character in CompanionCharacter.allCases {
            let joints = character.joints, columns = CompanionNode.columns, rows = CompanionNode.rows
            for feeling in feelings {
                for moment in stride(from: CGFloat(0), to: 12, by: 0.37) {
                    let turns = joints.enumerated().map { CompanionNode.turn(of: $0.element, index: $0.offset, feeling: feeling, at: moment) }
                    XCTAssertLessThan(turns.map(abs).max() ?? 0, 0.25)
                    func at(_ c: Int, _ r: Int) -> CGPoint { CompanionNode.stir(CGPoint(x: CGFloat(c) / CGFloat(columns), y: CGFloat(r) / CGFloat(rows)), joints: joints, turns: turns) }
                    for r in 0..<rows {
                        for c in 0..<columns {
                            let a = at(c, r), b = at(c + 1, r), d = at(c, r + 1)
                            XCTAssertGreaterThan((b.x - a.x) * (d.y - a.y) - (d.x - a.x) * (b.y - a.y), 0, "\(character) \(feeling) at \(moment), cell \(c) \(r)")
                        }
                    }
                }
            }
        }
    }
}
