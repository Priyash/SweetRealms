import CoreGraphics
import Foundation

/// One part of a painted pose, on its own bone.
struct CastPart {
    let name: String
    /// Below zero it lies behind the body, above zero in front of it.
    let order: Int
    let box: CGRect, root: CGPoint, tip: CGPoint
    init(_ name: String, _ order: Int, _ box: CGRect, _ root: CGPoint, _ tip: CGPoint) {
        self.name = name
        self.order = order
        self.box = box
        self.root = root
        self.tip = tip
    }
}

/// Something small that hinges inside a part: an ear, the tip of a hat, a beard, the hem of a cloak.
struct CastJoint {
    enum Kind: String { case ear, cloth, hair, hat, beard }
    let kind: Kind, pivot: CGPoint, tip: CGPoint, width: CGFloat, part: String
    init(_ kind: Kind, _ pivot: CGPoint, _ tip: CGPoint, _ width: CGFloat, _ part: String) {
        self.kind = kind
        self.pivot = pivot
        self.tip = tip
        self.width = width
        self.part = part
    }
}

/// A painted pose: its parts, and the points that say where the face and the body are, the same ones in every pose.
struct CastPose {
    let parts: [CastPart]
    /// The face, and the body: neck, chest, left foot, right foot, hip, shoulder.
    let head, body: [CGPoint]
    var joints: [CastJoint] = []
    /// Where the half closed and the closed eyelids lie.
    var lids: [CGRect] = []
    /// The painted magic, and the hand or mouth it comes from.
    var orb: CGRect?
    var hand: CGPoint?
    var flies = false

    var neck: CGPoint { body[0] }
    func part(_ name: String) -> CastPart? { parts.first { $0.name == name } }
}

/// How a character holds itself at one moment. All at zero is the painting as it was painted.
struct CastHold: Equatable {
    /// Off the ground, and to the side, in heights.
    var lift: CGFloat = 0, across: CGFloat = 0
    /// Squash is below zero, stretch above; the volume stays.
    var squash: CGFloat = 0
    /// Bends the spine, tips the whole, and turns it in the air.
    var lean: CGFloat = 0, sway: CGFloat = 0, roll: CGFloat = 0
    /// The head: tips, nods, looks aside and up.
    var tilt: CGFloat = 0, nod: CGFloat = 0, turn: CGFloat = 0, look: CGFloat = 0
    var breath: CGFloat = 0
    /// What the limbs want, in radians, up being positive.
    var ears: CGFloat = 0, wings: CGFloat = 0, tail: CGFloat = 0, arms: CGFloat = 0
    var blink: CGFloat = 0
    /// Magic that shines on it.
    var light: CGFloat = 0

    private static let all: [WritableKeyPath<CastHold, CGFloat>] = [\.lift, \.across, \.squash, \.lean, \.sway, \.roll, \.tilt, \.nod, \.turn, \.look, \.breath, \.ears, \.wings, \.tail, \.arms, \.blink, \.light]
    func mixed(_ other: CastHold, _ share: CGFloat) -> CastHold {
        guard share > 0 else { return self }
        guard share < 1 else { return other }
        var mix = self
        for path in Self.all { mix[keyPath: path] += (other[keyPath: path] - self[keyPath: path]) * share }
        return mix
    }
}

/// A bone of three links with weight. It wants to be where the pose puts it, and everything that moves the body pulls at it.
struct CastChain {
    /// How stiff, how soon calm, how heavy, how far it may bend.
    struct Nature { let stiff, calm, weight, most: CGFloat; let soft: Bool }
    private(set) var bend: [CGFloat] = [0, 0, 0]
    private var speed: [CGFloat] = [0, 0, 0]
    private var place = CGPoint.zero, going = CGVector(dx: 0, dy: 0), isNew = true

    static func nature(of name: String, member: CastMember) -> Nature {
        switch name {
        case "Tail", "Tail2": return Nature(stiff: 9.5, calm: 0.30, weight: 0.85, most: member == .pip ? 0.75 : 0.95, soft: true)
        case "Wing", "Wing2", "Wing3", "Wing4", "WingR": return Nature(stiff: max(20, member.beats * 11), calm: 0.55, weight: 0.45, most: 0.85, soft: false)
        case "ArmL", "ArmR": return member.isBird ? Nature(stiff: 27, calm: 0.6, weight: 0.35, most: 0.80, soft: false) : Nature(stiff: 17, calm: 0.42, weight: 0.32, most: 0.42, soft: false)
        case "Cloak", "Scarf": return Nature(stiff: 8, calm: 0.26, weight: 1.05, most: 0.75, soft: true)
        case "Hair", "Hair2": return Nature(stiff: 8.5, calm: 0.28, weight: 0.80, most: 0.60, soft: true)
        case "EarL", "EarR": return Nature(stiff: 12.5, calm: 0.26, weight: 0.80, most: 0.62, soft: true)
        case "ear": return Nature(stiff: 17, calm: 0.30, weight: 0.45, most: 0.34, soft: false)
        case "hat", "beard", "hair": return Nature(stiff: 11, calm: 0.28, weight: 0.45, most: 0.30, soft: true)
        case "cloth": return Nature(stiff: 9, calm: 0.28, weight: 0.65, most: 0.32, soft: true)
        case "Pack": return Nature(stiff: 19, calm: 0.30, weight: 0.16, most: 0.14, soft: false)
        case "Gem": return Nature(stiff: 15, calm: 0.35, weight: 0.10, most: 0.14, soft: false)
        case "Staff": return Nature(stiff: 15, calm: 0.45, weight: 0.05, most: 0.07, soft: false)
        default: return Nature(stiff: 15, calm: 0.5, weight: 0, most: 0.1, soft: false)
        }
    }

    /// One step. `wants` are the three links' own wishes, `root` is where the hinge is now and `axis` where the bone points.
    mutating func move(_ step: CGFloat, wants: [CGFloat], root: CGPoint, axis: CGVector, length: CGFloat, nature: Nature) {
        guard step > 0 else { return }
        if isNew { place = root; isNew = false; bend = wants }
        let now = CGVector(dx: (root.x - place.x) / step, dy: (root.y - place.y) / step)
        // What the hinge does to the bone: a jerk one way swings it the other.
        let jerkX = max(-34, min(34, (now.dx - going.dx) / step)), jerkY = max(-34, min(34, (now.dy - going.dy) / step))
        going.dx += (now.dx - going.dx) * 0.5
        going.dy += (now.dy - going.dy) * 0.5
        place = root
        let sideJerk: CGFloat = jerkY * axis.dx - jerkX * axis.dy, sidePace: CGFloat = going.dy * axis.dx - going.dx * axis.dy
        let across: CGFloat = -sideJerk / max(0.18, length) * nature.weight * 0.5
        let drag: CGFloat = -sidePace * nature.weight * 1.6
        let slices = max(1, Int((step * 120).rounded(.up))), part = step / CGFloat(slices)
        for _ in 0..<slices {
            for link in 0..<3 {
                let number = CGFloat(link)
                let late: CGFloat = nature.soft ? 0.7 + 0.35 * number : 1
                let stiff: CGFloat = nature.soft ? nature.stiff * (1.12 - 0.12 * number) : nature.stiff
                let pull: CGFloat = (wants[link] - bend[link]) * stiff * stiff
                let brake: CGFloat = 2 * nature.calm * stiff * speed[link]
                let force: CGFloat = pull - brake + (across + drag) * late
                speed[link] += force * part
                bend[link] += speed[link] * part
                let most = nature.most * 0.42
                if abs(bend[link]) > most { bend[link] = bend[link] > 0 ? most : -most; speed[link] *= -0.2 }
            }
        }
    }
    /// A gust, or a blow.
    mutating func push(_ force: CGFloat) { for link in 0..<3 { speed[link] += force * (0.6 + 0.4 * CGFloat(link)) } }
}

/// The body as it is held now, and the way from one painting to the next. Pure numbers, so the shapes can be tested.
struct CastSkeleton {
    let pose: CastPose, hold: CastHold
    /// The other painting while one turns into the other, and how far this one has come towards it.
    var other: CastPose?, share: CGFloat = 0
    private let neck: CGPoint
    private let bodyMorph, headMorph: CastMorph?

    init(pose: CastPose, hold: CastHold, other: CastPose? = nil, share: CGFloat = 0) {
        self.pose = pose
        self.hold = hold
        self.other = other
        self.share = share
        if let other, share > 0 {
            let body = CastMorph(from: pose.body, to: other.body, share: share)
            bodyMorph = body
            headMorph = pose.head.count == other.head.count ? CastMorph(from: pose.head + [pose.neck], to: other.head + [other.neck], share: share) : nil
            neck = body.targets[0]
        } else {
            bodyMorph = nil
            headMorph = nil
            neck = pose.neck
        }
    }

    static func smooth(_ low: CGFloat, _ high: CGFloat, _ value: CGFloat) -> CGFloat {
        let share = min(1, max(0, (value - low) / (high - low)))
        return share * share * (3 - 2 * share)
    }

    // MARK: Body and head

    private var tall: CGFloat { 1 + hold.squash }
    private var wide: CGFloat { 1 / tall.squareRoot() }

    /// Where a point of the body goes.
    func body(_ point: CGPoint) -> CGPoint {
        let chest = exp(-pow((point.y - neck.y * 0.60) / 0.20, 2))
        var x = point.x + (point.x - neck.x) * hold.breath * 0.022 * chest
        var y = point.y + hold.breath * 0.011 * Self.smooth(0.05, 0.5, point.y)
        // The belly gives more than the feet and the shoulders.
        let give = 1 + 0.35 * exp(-pow((point.y - 0.22) / 0.20, 2))
        x *= 1 + (wide - 1) * give
        y *= tall
        x += hold.lean * y * y + hold.sway * y
        guard hold.roll != 0 else { return CGPoint(x: x, y: y) }
        let c = cos(hold.roll), s = sin(hold.roll), up = y - 0.40
        return CGPoint(x: x * c - up * s, y: 0.40 + x * s + up * c)
    }
    /// How far the spine is turned at a height.
    func turned(at y: CGFloat) -> CGFloat { hold.roll - atan(2 * hold.lean * y + hold.sway) }

    /// Something that hangs on the body at `root` goes along with it.
    private func carried(_ point: CGPoint, by root: CGPoint) -> CGPoint {
        let base = body(root), angle = turned(at: root.y), c = cos(angle), s = sin(angle)
        let x = (point.x - root.x) * (1 + (wide - 1) * 0.7), y = (point.y - root.y) * (1 + (tall - 1) * 0.7)
        return CGPoint(x: base.x + x * c - y * s, y: base.y + x * s + y * c)
    }

    func head(_ point: CGPoint) -> CGPoint {
        // A round head: what is in the middle of the face moves more than its edge when it turns.
        let eyes = headMorph.map { mid($0.targets[0], $0.targets[1]) } ?? (pose.head.count > 1 ? mid(pose.head[0], pose.head[1]) : neck)
        let dx = (point.x - eyes.x) / 0.36, dy = (point.y - eyes.y + 0.03) / 0.36, dome = max(0, 1 - dx * dx - dy * dy)
        var p = CGPoint(x: point.x + hold.turn * 0.030 * dome * (2 - dome), y: point.y + hold.look * 0.024 * dome * (2 - dome))
        let angle = hold.tilt, c = cos(angle), s = sin(angle), x = p.x - neck.x, y = p.y - neck.y
        p = CGPoint(x: neck.x + x * c - y * s + hold.turn * 0.006, y: neck.y + x * s + y * c + hold.nod)
        return carried(p, by: neck)
    }
    private func mid(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }

    // MARK: Parts

    /// Where the hinge of a part is now, where the bone points and how long it is.
    func hinge(of part: CastPart) -> (root: CGPoint, axis: CGVector, length: CGFloat) {
        let bone = between(part), far = max(0.01, hypot(bone.tip.x - bone.root.x, bone.tip.y - bone.root.y)), rides = part.name.hasPrefix("Ear")
        let root = rides ? head(bone.root) : body(bone.root), angle = turned(at: bone.root.y) + (rides ? hold.tilt : 0), c = cos(angle), s = sin(angle)
        let x = (bone.tip.x - bone.root.x) / far, y = (bone.tip.y - bone.root.y) / far
        return (CGPoint(x: root.x + hold.across, y: root.y + hold.lift), CGVector(dx: x * c - y * s, dy: x * s + y * c), far)
    }
    func hinge(of joint: CastJoint) -> (root: CGPoint, axis: CGVector, length: CGFloat) {
        let far = max(0.01, hypot(joint.tip.x - joint.pivot.x, joint.tip.y - joint.pivot.y)), root = joint.part == "Head" ? head(joint.pivot) : body(joint.pivot)
        return (CGPoint(x: root.x + hold.across, y: root.y + hold.lift), CGVector(dx: (joint.tip.x - joint.pivot.x) / far, dy: (joint.tip.y - joint.pivot.y) / far), far)
    }

    /// The bone of a part on its way to the same bone of the other painting: it swings, it does not fade.
    private func between(_ part: CastPart) -> (root: CGPoint, tip: CGPoint, wide: CGFloat) {
        guard let other, share > 0 else { return (part.root, part.tip, 1) }
        guard let twin = other.part(part.name) else {
            let root = bodyMorph?.move(part.root) ?? part.root
            let small = 1 - 0.35 * share
            return (root, CGPoint(x: root.x + (part.tip.x - part.root.x) * small, y: root.y + (part.tip.y - part.root.y) * small), small)
        }
        let a = CGVector(dx: part.tip.x - part.root.x, dy: part.tip.y - part.root.y), b = CGVector(dx: twin.tip.x - twin.root.x, dy: twin.tip.y - twin.root.y)
        let long = hypot(a.dx, a.dy), far = hypot(b.dx, b.dy), length = long + (far - long) * share
        var swing = atan2(b.dy, b.dx) - atan2(a.dy, a.dx)
        while swing > .pi { swing -= 2 * .pi }
        while swing < -.pi { swing += 2 * .pi }
        let angle = atan2(a.dy, a.dx) + swing * share, root = CGPoint(x: part.root.x + (twin.root.x - part.root.x) * share, y: part.root.y + (twin.root.y - part.root.y) * share)
        let breadth = min(1.7, max(0.6, max(0.05, across(twin)) / max(0.05, across(part))))
        return (root, CGPoint(x: root.x + cos(angle) * length, y: root.y + sin(angle) * length), 1 + (breadth - 1) * share)
    }
    /// How broad a part is across its bone.
    private func across(_ part: CastPart) -> CGFloat {
        let x = abs(part.tip.x - part.root.x), y = abs(part.tip.y - part.root.y), far = max(0.01, hypot(x, y))
        return (part.box.width * y + part.box.height * x) / far
    }

    /// A way to place every point of one part: bent by its own chain, turned towards the other painting, carried by the body.
    func placer(for part: CastPart, chain: CastChain?, joints: [(CastJoint, CastChain)]) -> (CGPoint) -> CGPoint {
        if part.name == "Body" {
            return { point in body((bodyMorph?.move(self.hinged(point, joints))) ?? self.hinged(point, joints)) }
        }
        if part.name == "Head" {
            return { point in head((headMorph ?? bodyMorph)?.move(self.hinged(point, joints)) ?? self.hinged(point, joints)) }
        }
        let ax = part.tip.x - part.root.x, ay = part.tip.y - part.root.y, long = max(0.01, hypot(ax, ay)), ux = ax / long, uy = ay / long
        let bone = between(part), bx = bone.tip.x - bone.root.x, by = bone.tip.y - bone.root.y, far = max(0.01, hypot(bx, by)), vx = bx / far, vy = by / far
        // The bent bone, as a line of small steps.
        let steps = 16, reach: CGFloat = 1.6, links = chain?.bend ?? [0, 0, 0]
        var spots: [(x: CGFloat, y: CGFloat, turn: CGFloat)] = []
        var x: CGFloat = 0, y: CGFloat = 0
        for index in 0...steps {
            let s = reach * CGFloat(index) / CGFloat(steps)
            let turn = links[0] * Self.smooth(-0.05, 0.40, s) + links[1] * Self.smooth(0.25, 0.75, s) + links[2] * Self.smooth(0.55, 1.10, s)
            spots.append((x, y, turn))
            x += cos(turn) * reach / CGFloat(steps)
            y += sin(turn) * reach / CGFloat(steps)
        }
        let isWing = part.name.hasPrefix("Wing"), beat = links[0] + links[1], flat = isWing ? 1 - 0.22 * min(1, abs(beat) / 0.6) : 1
        let rides = part.name.hasPrefix("Ear")
        return { point in
            let px = point.x - part.root.x, py = point.y - part.root.y
            // Along the bone and beside it, in lengths of the bone.
            let along = (px * ux + py * uy) / long, beside = (py * ux - px * uy) / long
            var lx = along, ly = beside
            if along > 0 {
                let at = min(along, reach) / reach * CGFloat(steps), low = min(steps - 1, Int(at)), rest = at - CGFloat(low), a = spots[low], b = spots[low + 1]
                let turn = a.turn + (b.turn - a.turn) * rest
                lx = a.x + (b.x - a.x) * rest - sin(turn) * beside
                ly = a.y + (b.y - a.y) * rest + cos(turn) * beside
                // What reaches further than the measured line goes straight on.
                if along > reach { lx += cos(turn) * (along - reach); ly += sin(turn) * (along - reach) }
            }
            lx *= far
            ly *= long * bone.wide * flat
            let p = CGPoint(x: bone.root.x + vx * lx - vy * ly, y: bone.root.y + vy * lx + vx * ly)
            return rides ? head(p) : carried(p, by: bone.root)
        }
    }

    /// The small hinges inside a part.
    private func hinged(_ point: CGPoint, _ joints: [(CastJoint, CastChain)]) -> CGPoint {
        var shift = CGPoint.zero
        for (joint, chain) in joints {
            let ax = joint.tip.x - joint.pivot.x, ay = joint.tip.y - joint.pivot.y, length = max(0.01, hypot(ax, ay)), x = point.x - joint.pivot.x, y = point.y - joint.pivot.y
            let along = (x * ax + y * ay) / (length * length), beside = abs(x * ay - y * ax) / (length * length)
            let grip = (1 - Self.smooth(joint.width * 0.9, joint.width * 2.4, beside)) * (1 - Self.smooth(1.4, 2.1, along))
            guard grip > 0, along > 0 else { continue }
            let bent = chain.bend[0] * Self.smooth(0, 0.7, along) + chain.bend[1] * Self.smooth(0.3, 0.9, along) + chain.bend[2] * Self.smooth(0.5, 1.1, along)
            let most = min(0.30, joint.width * 0.44), angle = max(-most, min(most, bent)) * grip
            shift.x += x * cos(angle) - y * sin(angle) - x
            shift.y += x * sin(angle) + y * cos(angle) - y
        }
        return CGPoint(x: point.x + shift.x, y: point.y + shift.y)
    }
}

/// Bends a picture so that its marks lie on the marks of another one, part of the way or all of it.
struct CastMorph {
    let marks: [CGPoint], targets: [CGPoint]

    init(from: [CGPoint], to: [CGPoint], share: CGFloat) {
        marks = from
        // The whole turns and grows first; only what is left over is bent.
        let n = CGFloat(from.count)
        func mean(_ p: [CGPoint]) -> CGPoint { CGPoint(x: p.reduce(0) { $0 + $1.x } / n, y: p.reduce(0) { $0 + $1.y } / n) }
        let a = mean(from), b = mean(to)
        var dot: CGFloat = 0, cross: CGFloat = 0, size: CGFloat = 0
        for (p, q) in zip(from, to) {
            let x = p.x - a.x, y = p.y - a.y, u = q.x - b.x, v = q.y - b.y
            dot += x * u + y * v
            cross += x * v - y * u
            size += x * x + y * y
        }
        let angle = atan2(cross, dot), scale = hypot(dot, cross) / max(1e-6, size)
        targets = zip(from, to).map { p, q in
            func laid(_ share: CGFloat) -> CGPoint {
                let k = 1 + (scale - 1) * share, c = cos(angle * share) * k, s = sin(angle * share) * k, x = p.x - a.x, y = p.y - a.y
                return CGPoint(x: a.x + (b.x - a.x) * share + x * c - y * s, y: a.y + (b.y - a.y) * share + x * s + y * c)
            }
            let whole = laid(1), now = laid(share)
            return CGPoint(x: now.x + (q.x - whole.x) * share, y: now.y + (q.y - whole.y) * share)
        }
    }

    /// Every point follows the marks near it, turning and growing but never shearing.
    func move(_ point: CGPoint) -> CGPoint {
        var weights: [CGFloat] = [], sum: CGFloat = 0, a = CGPoint.zero, b = CGPoint.zero
        weights.reserveCapacity(marks.count)
        for (p, q) in zip(marks, targets) {
            let x = p.x - point.x, y = p.y - point.y, w = 1 / (x * x + y * y + 0.0025)
            weights.append(w)
            sum += w
            a.x += p.x * w; a.y += p.y * w
            b.x += q.x * w; b.y += q.y * w
        }
        a = CGPoint(x: a.x / sum, y: a.y / sum)
        b = CGPoint(x: b.x / sum, y: b.y / sum)
        var dot: CGFloat = 0, cross: CGFloat = 0, size: CGFloat = 0
        for index in marks.indices {
            let x = marks[index].x - a.x, y = marks[index].y - a.y, u = targets[index].x - b.x, v = targets[index].y - b.y, w = weights[index]
            dot += w * (x * u + y * v)
            cross += w * (x * v - y * u)
            size += w * (x * x + y * y)
        }
        let c = dot / max(1e-9, size), s = cross / max(1e-9, size), x = point.x - a.x, y = point.y - a.y
        return CGPoint(x: b.x + x * c - y * s, y: b.y + x * s + y * c)
    }
}
