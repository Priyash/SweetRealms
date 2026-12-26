import GameCore
import SpriteKit
import SwiftUI

/// A master as a puppet of twenty parts, each with its own mesh: hair, crown, arms, brows, eyes and mouth all move by
/// themselves and with the body. It breathes, looks about, blinks, laughs at you, shows off its magic, shakes when it is
/// hit, and waves once it is a friend.
@MainActor
final class RealmMasterScene: SKScene {
    /// Back to front.
    static func order(of master: RealmMaster) -> [String] {
        switch master {
        case .oakheart: return ["AntlerL", "AntlerR", "Crown", "Body", "ArmL", "ArmR", "UpL", "UpR", "Eyes", "Mouth", "Beard", "Stache", "Hair", "BrowL", "BrowR"]
        case .glacira: return ["Crystals", "Body", "ArmL", "ArmR", "UpL", "UpR", "LockL", "LockR", "Eyes", "Mouth", "Hair", "BrowL", "BrowR"]
        case .astrion: return ["SunA", "SunB", "HornL", "HornR", "Body", "ArmL", "ArmR", "UpL", "UpR", "Flame", "Eyes", "Mouth", "Band", "BrowL", "BrowR", "Planet"]
        }
    }
    static func art(of master: RealmMaster, part: String) -> String {
        "M" + master.name + part + (part == "Eyes" || part == "Mouth" ? "Proud" : "")
    }
    /// Points of the model where light catches: tips of the crystals, the crown, the brooch.
    private static func glints(of master: RealmMaster) -> [(CGPoint, String)] {
        switch master {
        case .oakheart: return [(CGPoint(x: -0.40, y: 0.99), "Crown"), (CGPoint(x: 0.42, y: 0.99), "Crown"), (CGPoint(x: 0, y: -0.70), "Body"), (CGPoint(x: -0.92, y: 1.10), "AntlerL"), (CGPoint(x: 0.92, y: 1.10), "AntlerR")]
        case .glacira: return [(CGPoint(x: 0, y: 1.18), "Crystals"), (CGPoint(x: -0.32, y: 1.02), "Crystals"), (CGPoint(x: 0.34, y: 1.02), "Crystals"), (CGPoint(x: -0.56, y: 0.78), "Crystals"), (CGPoint(x: 0.56, y: 0.78), "Crystals"), (CGPoint(x: 0, y: 0.48), "Hair"), (CGPoint(x: 0, y: -0.50), "Body")]
        case .astrion: return [(CGPoint(x: -0.03, y: 0.62), "Band"), (CGPoint(x: 0, y: -0.52), "Body"), (CGPoint(x: -0.40, y: -0.80), "Body"), (CGPoint(x: 0.42, y: -0.62), "Body"), (CGPoint(x: -0.70, y: 0.96), "HornL"), (CGPoint(x: 0.70, y: 0.96), "HornR")]
        }
    }

    private final class Part {
        let name: String, node: SKSpriteNode, place: CGRect, columns: Int, rows: Int, rest: [SIMD2<Float>]
        init(name: String, node: SKSpriteNode, place: CGRect) {
            self.name = name
            self.node = node
            self.place = place
            let fine = ["Body", "Hair", "Flame", "Crystals", "LockL", "LockR", "Beard"].contains(name), stiff = ["SunA", "SunB", "Planet", "Eyes", "BrowL", "BrowR"].contains(name)
            columns = fine ? 9 : stiff ? 3 : 5
            rows = columns
            let c = columns, r = rows
            rest = (0...r).flatMap { row in (0...c).map { SIMD2(Float($0) / Float(c), Float(row) / Float(r)) } }
        }
    }

    private let figure = SKNode(), magic = SKNode()
    private var parts: [Part] = []
    private var lights: [(SKSpriteNode, CGPoint, String)] = []
    private var master: RealmMaster?
    private var mood = RealmMaster.Mood.proud
    private var now: TimeInterval = 0, arrived: TimeInterval = 0, hurtUntil: TimeInterval = 0
    /// How hard the last blow was, dying away.
    private var blow: CGFloat = 0
    private var arrives = false
    /// The head's late followers: where they hang and how fast they swing.
    private var swing: CGFloat = 0, swingSpeed: CGFloat = 0, jump: CGFloat = 0, jumpSpeed: CGFloat = 0, lastLift: CGFloat = 0
    private var spinSpeed: CGFloat = 0.12, showedOff = -1
    private var side: CGFloat = 0
    private(set) var pose = RealmMasterPose()
    var isAnimated = true

    /// Room around the master for what it throws off, as a share of its own frame on every side.
    static let spill: CGFloat = 0.4
    private var inner: CGRect {
        let whole = 1 + Self.spill * 2
        return CGRect(x: size.width * Self.spill / whole, y: size.height * Self.spill / whole, width: size.width / whole, height: size.height / whole)
    }

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        view.allowsTransparency = true
        if figure.parent == nil {
            magic.zPosition = 40
            addChild(figure)
            addChild(magic)
        }
        lay()
    }

    override func didChangeSize(_ oldSize: CGSize) { lay() }

    func show(_ next: RealmMaster, mood newMood: RealmMaster.Mood, arriving: Bool) {
        if next != master { build(next) }
        master = next
        mood = newMood
        arrives = arriving && isAnimated
        arrived = 0
        lay()
    }

    func change(to newMood: RealmMaster.Mood) {
        guard newMood != mood else { return }
        mood = newMood
        jumpSpeed += 3
        dress(at: 0)
        bendAll(at: 0)
        if newMood == .friend { shower("CurrencyHeart", tint: nil, count: 9, force: 0.9) }
    }

    /// The goals came nearer by `share` of the whole.
    func hit(_ share: Double) {
        guard let master else { return }
        let force = min(1, 0.35 + CGFloat(share) * 3.2)
        hurtUntil = now + 0.65 + Double(force) * 0.6
        blow = force
        swingSpeed += force * 5
        jumpSpeed += force * 4
        guard isAnimated else { return }
        shower("FXSpark", tint: master.light, count: Int(8 + force * 14), force: 0.7 + force * 0.6)
        shower(master.debris, tint: nil, count: Int(3 + force * 6), force: 0.8 + force * 0.5)
        let ring = SKSpriteNode(texture: RealmArt.texture("FXRing"))
        ring.size = CGSize(width: inner.height * 0.5, height: inner.height * 0.5)
        ring.position = CGPoint(x: inner.midX, y: inner.minY + inner.height * 0.42)
        ring.color = master.light
        ring.colorBlendFactor = 1
        ring.blendMode = .add
        ring.setScale(0.3)
        magic.addChild(ring)
        ring.run(.sequence([.group([.scale(to: 1.7 + force * 0.6, duration: 0.42), .fadeOut(withDuration: 0.42)]), .removeFromParent()]))
    }

    // MARK: Building

    private func build(_ master: RealmMaster) {
        figure.removeAllChildren()
        parts = []
        lights = []
        worn = [:]
        for (index, name) in Self.order(of: master).enumerated() {
            let art = Self.art(of: master, part: name)
            guard let place = RealmMasterParts.place[art] else { continue }
            let node = SKSpriteNode(texture: RealmArt.texture(art))
            node.zPosition = CGFloat(index + 1)
            figure.addChild(node)
            parts.append(Part(name: name, node: node, place: place))
        }
        // The faces it is not wearing yet, so the first blow does not wait for them.
        SKTexture.preload(["EyesShut", "EyesHurt", "EyesFriend", "MouthHurt", "MouthFriend"].map { RealmArt.texture("M" + master.name + $0) }) {}
        for (point, part) in Self.glints(of: master) {
            let light = SKSpriteNode(texture: RealmArt.texture("FXSpark"))
            light.blendMode = .add
            light.zPosition = 30
            light.alpha = 0
            figure.addChild(light)
            lights.append((light, point, part))
        }
    }

    private func lay() {
        guard let master, size.height > 0 else { return }
        // The figure fills its frame as its still picture does.
        let still = RealmMasterParts.still[master.rawValue] ?? CGRect(x: 0, y: 0, width: 1, height: 1)
        side = min(inner.height * 0.94 / still.height, inner.width * 0.98 / still.width)
        figure.position = CGPoint(x: inner.midX - still.midX * side, y: inner.minY + inner.height * 0.02 - still.minY * side)
        for part in parts {
            let place = worn[part.name]?.1 ?? part.place
            part.node.size = CGSize(width: place.width * side, height: place.height * side)
            part.node.position = CGPoint(x: place.midX * side, y: place.midY * side)
        }
        dress(at: now)
        bendAll(at: CGFloat(now.truncatingRemainder(dividingBy: 6_283)))
    }

    // MARK: Living

    private var isHurt: Bool { mood != .friend && now < hurtUntil }
    /// The proud master laughs at the start of every round and shows its magic later in it.
    private static let round: TimeInterval = 8.5
    private var age: TimeInterval { arrived == 0 ? 0 : now - arrived }
    private var laugh: CGFloat { bump((age + 2).truncatingRemainder(dividingBy: Self.round), from: 3.1, for: 1.5) }
    private var show: CGFloat { bump((age + 2).truncatingRemainder(dividingBy: Self.round), from: 6.4, for: 1.6) }
    private func bump(_ time: TimeInterval, from start: TimeInterval, for length: TimeInterval) -> CGFloat {
        guard mood == .proud, !isHurt else { return 0 }
        let u = CGFloat((time - start) / length)
        return u <= 0 || u >= 1 ? 0 : RealmMasterMotion.smooth(0, 0.2, u) * (1 - RealmMasterMotion.smooth(0.8, 1, u))
    }
    private var blinks: Bool {
        guard isAnimated else { return false }
        let u = age.truncatingRemainder(dividingBy: mood == .friend ? 2.7 : 3.9)
        return (u > 2.10 && u < 2.23) || (u > 2.36 && u < 2.46 && mood == .friend)
    }

    /// Which face and which arms are worn now.
    private func dress(at time: TimeInterval) {
        guard let master else { return }
        let name = "M" + master.name, hurt = isHurt, raised = hurt || (isAnimated && show > 0.02)
        for part in parts {
            switch part.name {
            case "ArmL": part.node.isHidden = raised
            case "ArmR": part.node.isHidden = raised || mood == .friend
            case "UpL": part.node.isHidden = !raised
            case "UpR": part.node.isHidden = !(raised || mood == .friend)
            case "Eyes": wear(part, name + "Eyes" + (hurt ? "Hurt" : blinks ? "Shut" : mood == .friend ? "Friend" : "Proud"))
            case "Mouth": wear(part, name + "Mouth" + (hurt ? "Hurt" : mood == .friend || laugh > 0.05 || show > 0.05 ? "Friend" : "Proud"))
            default: break
            }
        }
    }

    private var worn: [String: (String, CGRect)] = [:]
    private func wear(_ part: Part, _ art: String) {
        guard worn[part.name]?.0 != art, let place = RealmMasterParts.place[art] else { return }
        worn[part.name] = (art, place)
        part.node.texture = RealmArt.texture(art)
        part.node.size = CGSize(width: place.width * side, height: place.height * side)
        part.node.position = CGPoint(x: place.midX * side, y: place.midY * side)
    }

    override func update(_ time: TimeInterval) {
        let step = CGFloat(min(0.05, max(0, time - now)))
        now = time
        guard isAnimated, side > 0, master != nil else { return }
        if arrived == 0 { arrived = time }
        blow *= exp(-step * 4.2)
        let t = CGFloat(time.truncatingRemainder(dividingBy: 6_283)), laugh = laugh, show = show, hurt = isHurt
        var next = RealmMasterPose(), lift: CGFloat = 0
        // Looking about: slow waves of different length never quite repeat.
        let look = 0.62 * sin(t * 0.53) + 0.38 * sin(t * 1.27 + 1)
        next.wind = 1 + show * 2.4 + blow * 1.5
        if hurt {
            next = RealmMasterPose(breath: 1, squash: -abs(sin(t * 15)) * blow * 0.14, lean: sin(t * 31) * blow * 0.12, tilt: sin(t * 23) * (0.05 + blow * 0.10), turn: sin(t * 19) * 0.5, nod: 0.4,
                                   left: 0.20 * sin(t * 26), right: 0.20 * sin(t * 26 + 1.4), brow: 0.2, frown: -0.62, talk: 0.25 + blow * 0.5, wind: 2.2)
        } else if mood == .friend {
            let beat = abs(sin(t * 2.4))
            lift = beat * 0.07
            next = RealmMasterPose(breath: sin(t * 4.8), squash: (beat - 0.4) * 0.05, tilt: 0.075 * sin(t * 2.4), turn: 0.35 * sin(t * 1.2), nod: 0.3 * beat,
                                   left: 0.10 * sin(t * 2.4), right: 0.05 + 0.34 * sin(t * 8.2), brow: 0.75 + 0.2 * sin(t * 2.4), frown: -0.42, talk: 0.25 * sin(t * 4.8), wind: 1.3)
        } else {
            let ha = abs(sin(t * 9.5)) * laugh
            next = RealmMasterPose(breath: sin(t * 2.0) + laugh * sin(t * 19) * 0.7, squash: sin(t * 2.0) * 0.010 + (ha - 0.4 * laugh) * 0.045, tilt: 0.045 * sin(t * 0.8) - 0.07 * laugh + 0.05 * show * sin(t * 6), turn: look * (1 - laugh * 0.6), nod: 0.35 * sin(t * 0.9) + laugh * 0.8,
                                   left: 0.05 * sin(t * 1.6) + ha * 0.10 + show * (0.12 + 0.12 * sin(t * 7)), right: 0.05 * sin(t * 1.6 + 0.9) + ha * 0.10 + show * (0.12 + 0.12 * sin(t * 7 + 0.6)),
                                   brow: 0.15 * sin(t * 1.1) + laugh * 0.35 * sin(t * 9.5) + show * 0.6, frown: 0.05 * sin(t * 0.7) - show * 0.25, talk: ha * 0.9 + show * 0.4, wind: 1 + show * 2.4)
            lift = ha * 0.018 + show * 0.03 * abs(sin(t * 5))
            if show > 0.5 { showOff() }
        }
        if arrives, age < 1.2 {                                    // jumps up from behind the shelf and lands
            let s = min(1, CGFloat(age) / 0.55)
            lift = (s - 1) * 1.05 + sin(s * .pi) * 0.22
            if age > 0.55 { let d = (CGFloat(age) - 0.55) / 0.65; next.squash -= sin(d * .pi * 3) * (1 - d) * 0.15 }
        }
        // One feeling melts into the next.
        let follow = min(1, step * (hurt ? 30 : 14))
        pose = pose.nearer(to: next, by: follow)
        // Hair and crown hang on springs: they are thrown by the head and by every jump.
        let pull = -(pose.tilt * 1.6 + pose.turn * 0.05 + pose.lean) - swing
        swingSpeed += (pull * 70 - swingSpeed * 5.5) * step
        swing += swingSpeed * step
        let fall = (lastLift - lift) / max(step, 0.004)
        lastLift = lift
        jumpSpeed += (-jump * 120 - jumpSpeed * 8 + min(3, max(-3, fall)) * 14) * step
        jump += jumpSpeed * step
        pose.drag = min(0.34, max(-0.34, swing))
        pose.bounce = min(0.9, max(-0.9, jump))
        spinSpeed += ((0.12 + show * 2.6 + (mood == .friend ? 0.35 : 0)) - spinSpeed) * min(1, step * 3)
        pose.spin += spinSpeed * step
        pose.orbit += (0.62 + show * 2.4 + blow * 2) * step
        dress(at: time)
        figure.position.y = inner.minY + inner.height * (0.02 + lift) - (RealmMasterParts.still[master?.rawValue ?? ""]?.minY ?? 0) * side
        bendAll(at: t)
    }

    /// Bends every net to the pose.
    private func bendAll(at t: CGFloat) {
        guard let master, side > 0 else { return }
        for part in parts where !part.node.isHidden {
            let place = worn[part.name]?.1 ?? part.place
            part.node.warpGeometry = SKWarpGeometryGrid(columns: part.columns, rows: part.rows, sourcePositions: part.rest, destinationPositions: part.rest.map { u in
                let to = RealmMasterMotion.move(CGPoint(x: place.minX + CGFloat(u.x) * place.width, y: place.minY + CGFloat(u.y) * place.height), part: part.name, of: master, pose: pose, time: t)
                return SIMD2(Float((to.x - place.minX) / place.width), Float((to.y - place.minY) / place.height))
            })
            // On the far half of its way the planet passes behind everything.
            if part.name == "Planet" { part.node.zPosition = sin(pose.orbit) > 0.15 ? 0.5 : 20 }
        }
        let rise = RealmMasterMotion.rise(master)
        for (index, (light, point, part)) in lights.enumerated() {
            let place = RealmMasterMotion.move(CGPoint(x: point.x / RealmMasterMotion.across + 0.5, y: (point.y + rise) / RealmMasterMotion.across + 0.5), part: part, of: master, pose: pose, time: t)
            let shine = isAnimated ? pow(max(0, sin(t * 1.15 + CGFloat(index) * 2.4)), 10) + show * 0.7 * abs(sin(t * 7 + CGFloat(index))) : 0
            light.position = CGPoint(x: place.x * side, y: place.y * side)
            light.size = CGSize(width: side * (0.04 + 0.11 * shine), height: side * (0.04 + 0.11 * shine))
            light.zRotation = t * 0.6
            light.alpha = min(1, shine)
        }
    }

    /// Once in every round: leaves fly, crystals flash, the sun races.
    private func showOff() {
        let round = Int((age + 2) / Self.round)
        guard round != showedOff, let master else { return }
        showedOff = round
        shower(master.debris, tint: nil, count: 9, force: 0.75)
        shower("FXSpark", tint: master.light, count: 12, force: 0.9)
    }

    /// Bits thrown out of the master, falling under their own weight.
    private func shower(_ asset: String, tint: UIColor?, count: Int, force: CGFloat) {
        guard isAnimated, size.height > 0 else { return }
        let reach = inner.height * force, middle = CGPoint(x: inner.midX, y: inner.minY + inner.height * 0.5)
        for _ in 0..<count {
            let bit = SKSpriteNode(texture: RealmArt.texture(asset)), side = inner.height * CGFloat.random(in: 0.07...0.14)
            bit.size = CGSize(width: side, height: side)
            bit.position = middle
            if let tint { bit.color = tint; bit.colorBlendFactor = 0.8; bit.blendMode = .add }
            let angle = CGFloat.random(in: 0...(2 * .pi)), speed = reach * CGFloat.random(in: 0.9...2.1), across = cos(angle) * speed, up = sin(angle) * speed + reach * 0.9, fall = reach * 4.2, spin = CGFloat.random(in: -7...7), life = Double.random(in: 0.55...0.95)
            magic.addChild(bit)
            bit.run(.sequence([.customAction(withDuration: life) { node, t in
                node.position = CGPoint(x: middle.x + across * t, y: middle.y + up * t - fall * t * t / 2)
                node.zRotation = spin * t
                node.alpha = min(1, max(0, (CGFloat(life) - t) * 4))
            }, .removeFromParent()]))
        }
    }
}

extension RealmMasterPose {
    /// The way to another pose, part of it. What hangs and what turns round keeps its own pace.
    func nearer(to other: RealmMasterPose, by share: CGFloat) -> RealmMasterPose {
        func go(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * share }
        var next = self
        next.breath = go(breath, other.breath); next.squash = go(squash, other.squash); next.lean = go(lean, other.lean)
        next.tilt = go(tilt, other.tilt); next.turn = go(turn, other.turn); next.nod = go(nod, other.nod)
        next.left = go(left, other.left); next.right = go(right, other.right)
        next.brow = go(brow, other.brow); next.frown = go(frown, other.frown); next.talk = go(talk, other.talk); next.wind = go(wind, other.wind)
        return next
    }
}

extension RealmMaster {
    /// What flies off when it is hit.
    var debris: String {
        switch self {
        case .oakheart: return "FXPetal"
        case .glacira: return "FXCrystalA"
        case .astrion: return "FXCrystalB"
        }
    }
}
