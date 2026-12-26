import CoreGraphics
import Foundation

/// How a master holds itself at one moment. Angles in radians, distances in the units of its model.
struct RealmMasterPose: Equatable {
    /// Breathing, -1…1, and how far it is puffed up or pressed down.
    var breath: CGFloat = 0, squash: CGFloat = 0, lean: CGFloat = 0
    /// The head: tilted, turned to a side, raised.
    var tilt: CGFloat = 0, turn: CGFloat = 0, nod: CGFloat = 0
    /// The shoulders, positive raises the arm.
    var left: CGFloat = 0, right: CGFloat = 0
    /// The face: brows up, brows drawn together, mouth open wider.
    var brow: CGFloat = 0, frown: CGFloat = 0, talk: CGFloat = 0
    /// What hangs or stands loose follows the head late.
    var drag: CGFloat = 0, bounce: CGFloat = 0
    /// Lively hair, leaves and flames: 1 is a calm day.
    var wind: CGFloat = 1
    /// The turn of the sun and the place of the planet on its way.
    var spin: CGFloat = 0, orbit: CGFloat = 0
}

/// The mesh of the masters. Each part has its own net; every point of it first moves with its part and then with the
/// whole body. Pure, so the shapes can be tested. Points are given in the square the parts were painted in, 0…1 from the
/// bottom left; the model itself is measured from its middle, 2.78 across.
enum RealmMasterMotion {
    static let across: CGFloat = 2.78

    static func smooth(_ low: CGFloat, _ high: CGFloat, _ value: CGFloat) -> CGFloat {
        let share = min(1, max(0, (value - low) / (high - low)))
        return share * share * (3 - 2 * share)
    }
    private static func turned(_ p: CGPoint, about c: CGPoint, by angle: CGFloat) -> CGPoint {
        let x = p.x - c.x, y = p.y - c.y
        return CGPoint(x: c.x + x * cos(angle) - y * sin(angle), y: c.y + x * sin(angle) + y * cos(angle))
    }

    /// Height of the model's middle in its picture.
    static func rise(_ master: RealmMaster) -> CGFloat {
        switch master {
        case .oakheart: return -0.04
        case .glacira: return -0.06
        case .astrion: return 0.06
        }
    }
    static func neck(_ master: RealmMaster) -> CGFloat {
        switch master {
        case .oakheart: return -0.52
        case .glacira: return -0.42
        case .astrion: return -0.38
        }
    }
    /// How near a part is to the viewer. Near parts travel further when the head turns, those behind it the other way.
    static func depth(_ part: String) -> CGFloat {
        switch part {
        case "Eyes", "Mouth": return 1
        case "BrowL", "BrowR": return 1.08
        case "Stache": return 1.25
        case "Band": return 0.75
        case "Hair", "Beard", "Flame": return 0.62
        case "LockL", "LockR": return 0.40
        case "Crown": return 0.15
        case "AntlerL", "AntlerR", "HornL", "HornR", "Crystals": return -0.25
        case "SunA", "SunB": return -0.75
        default: return 0
        }
    }

    /// Where a point of a part goes. `time` drives the waves in hair, leaves and flames.
    static func move(_ point: CGPoint, part: String, of master: RealmMaster, pose: RealmMasterPose, time t: CGFloat) -> CGPoint {
        let rise = rise(master)
        let m = CGPoint(x: (point.x - 0.5) * across, y: (point.y - 0.5) * across - rise)
        let q = carry(loosen(m, part: part, of: master, pose: pose, time: t), part: part, of: master, pose: pose)
        return CGPoint(x: q.x / across + 0.5, y: (q.y + rise) / across + 0.5)
    }

    /// What a part does on its own.
    private static func loosen(_ m: CGPoint, part: String, of master: RealmMaster, pose: RealmMasterPose, time t: CGFloat) -> CGPoint {
        var p = m
        let side: CGFloat = part.hasSuffix("L") ? -1 : 1, wind = min(2, pose.wind)
        switch part {
        case "ArmL", "ArmR", "UpL", "UpR":
            let raise = (side < 0 ? pose.left : pose.right) * side, shoulder = CGPoint(x: side * 0.58, y: -0.40), far = hypot(m.x - shoulder.x, m.y - shoulder.y)
            // The hand follows a little later than the elbow, so a wave runs through the arm.
            p = turned(m, about: shoulder, by: raise * (0.35 + 0.65 * smooth(0, 0.42, far)) + side * 0.03 * sin(t * 1.9 - far * 4) * smooth(0.1, 0.5, far))
        case "AntlerL", "AntlerR":
            let root = CGPoint(x: side * 0.32, y: 0.42), far = hypot(m.x - root.x, m.y - root.y)
            p = turned(m, about: root, by: (pose.drag * 0.9 + 0.045 * wind * sin(t * 1.5 + side) + 0.03 * wind * sin(t * 3.7 + m.x * 7)) * smooth(0, 0.7, far) + side * pose.bounce * 0.10)
        case "HornL", "HornR":
            let root = CGPoint(x: side * 0.40, y: 0.52)
            p = turned(m, about: root, by: pose.drag * 0.5 + side * (0.025 * sin(t * 1.6) + pose.bounce * 0.12))
        case "Hair" where master == .oakheart:
            // Every leaf of the crown lifts and falls in turn, like a tree in a breeze.
            let c = CGPoint(x: 0, y: 0.30), far = hypot(m.x, m.y - c.y), angle = atan2(m.y - c.y, m.x), loose = smooth(0.24, 0.72, far)
            let lift = 1 + (0.050 * wind * sin(t * 2.6 + angle * 5) + pose.bounce * 0.16) * loose
            p = turned(CGPoint(x: m.x * lift, y: c.y + (m.y - c.y) * lift), about: c, by: (0.050 * wind * sin(t * 1.9 + angle * 3) + pose.drag * 0.8) * loose)
        case "Hair":
            p.y += pose.bounce * 0.05 * smooth(0.2, 0.6, m.y)
        case "Beard":
            let low = min(1, max(0, -0.40 - m.y) / 0.45)
            p.x += (pose.drag * 0.35 + 0.026 * wind * sin(t * 2.1 + m.x * 5)) * low * low
            p.y -= (0.016 * wind * sin(t * 2.7 + m.x * 9) + pose.bounce * 0.08 - pose.talk * -0.035) * low
        case "Stache":
            p.y += abs(m.x) * (0.10 * sin(t * 1.7) + pose.talk * 0.32 + pose.bounce * 0.6)
            p.x *= 1 + pose.talk * 0.05
        case "Crown":
            p = turned(m, about: CGPoint(x: 0, y: 0.70), by: pose.drag * 0.7)
            p.y += max(0, pose.bounce) * 0.16 + 0.006 * sin(t * 2.1)
        case "Crystals":
            let c = CGPoint(x: 0, y: 0.30), far = hypot(m.x, m.y - c.y), angle = atan2(m.y - c.y, m.x), loose = smooth(0.2, 0.9, far)
            let grow = 1 + (0.022 * wind * sin(t * 2.4 + angle * 6) + pose.bounce * 0.10) * loose
            p = turned(CGPoint(x: m.x * grow, y: c.y + (m.y - c.y) * grow), about: c, by: (pose.drag * 0.35 + 0.014 * sin(t * 1.3 + angle * 4)) * loose)
        case "LockL", "LockR":
            // A slow wave runs down the hair and swings wide at its end.
            let low = min(1.1, max(0, 0.44 - m.y) / 0.90)
            p.x += (0.060 * wind * sin(t * 1.8 - low * 3.4 + side * 0.5) + pose.drag * 0.75) * low * low + side * pose.bounce * 0.12 * low
            p.y += 0.018 * wind * sin(t * 1.8 - low * 3 + side) * low + pose.bounce * 0.05 * low
        case "SunA", "SunB":
            let c = CGPoint(x: 0, y: 0.16), beat = 1 + 0.018 * sin(t * 2.2 + (part == "SunA" ? 0 : 2)) + pose.bounce * 0.07
            p = turned(CGPoint(x: c.x + m.x * beat, y: c.y + (m.y - c.y) * beat), about: c, by: part == "SunA" ? pose.spin : -pose.spin * 0.7)
        case "Flame":
            let high = min(1.25, max(0, m.y - 0.36) / 0.36)
            p.y += high * (0.034 * wind * (sin(t * 5.3 + m.x * 12) + 0.4 * sin(t * 9.1 + m.x * 19)) + pose.bounce * 0.12)
            p.x += high * high * (0.026 * wind * sin(t * 3.9 + m.x * 6) + pose.drag * 0.30)
        case "Planet":
            let home = CGPoint(x: 0.98, y: 0.62), size = 1 - 0.20 * sin(pose.orbit), at = CGPoint(x: 1.10 * cos(pose.orbit), y: 0.06 + 0.64 * sin(pose.orbit) + 0.42 * cos(pose.orbit))
            let own = turned(CGPoint(x: (m.x - home.x) * size, y: (m.y - home.y) * size), about: .zero, by: 0.12 * sin(t * 1.3))
            p = CGPoint(x: at.x + own.x, y: at.y + own.y)
        case "BrowL", "BrowR":
            let middle = CGPoint(x: side * 0.225, y: 0.30)
            p = turned(m, about: middle, by: side * pose.frown)
            p.y += pose.brow * 0.075
        case "Mouth":
            let line: CGFloat = master == .oakheart ? -0.33 : (master == .glacira ? -0.20 : -0.16)
            p.y = line + (m.y - line) * (1 + pose.talk * 0.55)
            p.x *= 1 - pose.talk * 0.08
        default: break
        }
        return p
    }

    /// The body takes every part along: breath, the turning head, and the weight of a jump.
    private static func carry(_ m: CGPoint, part: String, of master: RealmMaster, pose: RealmMasterPose) -> CGPoint {
        var p = m
        // The planet and the light behind the head are not flesh.
        let isFree = part == "Planet"
        let neck = neck(master), isLimb = part.hasPrefix("Arm") || part.hasPrefix("Up"), head = isLimb || isFree ? 0 : smooth(neck - 0.14, neck + 0.26, m.y)
        if head > 0 {
            // The face is a dome: its middle travels, its rim stays.
            let dome = part == "Body" ? 0.62 * max(0, 1 - pow(m.x / 0.62, 2)) * smooth(neck, neck + 0.3, m.y) * (1 - smooth(0.2, 0.62, m.y)) : depth(part)
            p.x += pose.turn * 0.070 * dome * head
            p.y += pose.nod * 0.050 * dome * head
            p = turned(p, about: CGPoint(x: 0, y: neck), by: pose.tilt * head)
        }
        if !isFree {
            let chest = exp(-pow((m.y + 0.52) / 0.24, 2))
            p.x *= 1 + pose.breath * 0.026 * chest
            p.y += pose.breath * 0.016 * smooth(-0.95, -0.40, m.y)
        }
        let floor: CGFloat = -1.08, high = max(0, p.y - floor)
        p.x += pose.lean * high * 0.5
        return CGPoint(x: p.x * (1 - pose.squash * 0.55), y: floor + (p.y - floor) * (1 + pose.squash))
    }
}
