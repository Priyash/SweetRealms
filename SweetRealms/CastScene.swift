import GameCore
import SpriteKit
import SwiftUI

/// One living character: every part of the painting on its own bone and in its own mesh, moved by one line of acting, with
/// weight in everything that hangs. It stands on its own origin and is `height` points tall.
@MainActor
final class CastNode: SKNode {
    let member: CastMember
    private(set) var height: CGFloat
    /// The character alone, and everything in the air round it.
    let figure = SKNode()
    let magic: CastMagic
    private let shade = SKSpriteNode()

    /// One painting on the stage. While one turns into the next there are two.
    @MainActor private final class Suit {
        let name: String, pose: CastPose
        var parts: [Piece] = [], lid: Piece?, orb: SKSpriteNode?
        init(_ name: String, _ pose: CastPose) { self.name = name; self.pose = pose }
    }
    @MainActor private final class Piece {
        let part: CastPart, node: SKSpriteNode, shine: SKSpriteNode?, columns: Int, rows: Int, rest: [SIMD2<Float>], points: [CGPoint]
        init(_ part: CastPart, art: String, rim: String?, isSmall: Bool) {
            self.part = part
            node = SKSpriteNode(texture: RealmArt.texture(art))
            shine = rim.map { SKSpriteNode(texture: RealmArt.texture($0)) }
            let cell: CGFloat = isSmall ? 0.12 : 0.085
            columns = max(2, min(isSmall ? 6 : 9, Int((part.box.width / cell).rounded(.up))))
            rows = max(2, min(isSmall ? 6 : 9, Int((part.box.height / cell).rounded(.up))))
            let c = columns, r = rows
            rest = (0...r).flatMap { row in (0...c).map { SIMD2(Float($0) / Float(c), Float(row) / Float(r)) } }
            points = rest.map { CGPoint(x: part.box.minX + CGFloat($0.x) * part.box.width, y: part.box.minY + CGFloat($0.y) * part.box.height) }
            for sprite in [node, shine].compactMap({ $0 }) { sprite.anchorPoint = .zero }
        }
    }
    private var suit: Suit?, leaving: Suit?
    private var changed: CGFloat = 1, changeTime: CGFloat = 0.15
    private var chains: [String: CastChain] = [:]

    private var now: TimeInterval = 0, clock: CGFloat = 0, began = false
    private var held = CastHold(), start = CastHold()
    private(set) var act: CastMember.Act = .idle
    /// Seconds into the doing, how long it takes (0: for good), and the beats still to come.
    private var into: CGFloat = 0, length: CGFloat = 0, beats: [(CGFloat, CastBeat)] = []
    private var script: [(CastMember.Act, TimeInterval)] = []
    private var greeting = 0, nextWhim: CGFloat = 5, blow: CGFloat = 0, blowAge: CGFloat = 9, arrival: CGFloat = 0
    private var hand = CGPoint(x: 0.3, y: 0.6), tailTip = CGPoint(x: -0.4, y: 0.3), rightHand = CGPoint(x: 0.3, y: 0.3)
    /// What it goes back to when nothing else is going on.
    var base: CastMember.Act = .idle { didSet { if script.isEmpty, length == 0, act != base { begin(base, for: 0) } } }
    /// Does something of its own accord now and then.
    var hasWhims = true
    var isAnimated = true { didSet { magic.behind.isHidden = !isAnimated; magic.before.isHidden = !isAnimated } }
    var plenty: Int { get { magic.plenty } set { magic.plenty = newValue } }
    /// How high it may jump: in a small frame, or beside the board, it stays near the ground.
    var room: CGFloat = 1 { didSet { magic.room = room } }
    /// Jumps up from below when it first appears.
    var arrives = false
    /// A soft shadow on the ground, which shrinks when it leaves the ground.
    /// How far the figure reached since `measures` was set, in its own heights from between its feet. For fitting and for tests.
    var measures = false
    private(set) var reached = CGRect.null
    var castsShadow = false { didSet { shade.isHidden = !castsShadow } }

    init(_ member: CastMember, height: CGFloat, seed: UInt64 = .random(in: 1...9_999_999)) {
        self.member = member
        self.height = height
        magic = CastMagic(member, height: height, seed: seed)
        super.init()
        shade.texture = RealmArt.texture("MagicGlow")
        shade.color = UIColor(red: 0.10, green: 0.03, blue: 0.20, alpha: 1)
        shade.colorBlendFactor = 1
        shade.isHidden = true
        shade.zPosition = -0.9
        magic.behind.zPosition = -0.8
        figure.zPosition = 0
        magic.before.zPosition = 0.6
        for node in [shade, magic.behind, figure, magic.before] as [SKNode] { addChild(node) }
        wear(member.pose(for: .idle), softly: false)
        draw()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("CastNode is built in code") }

    func resize(_ next: CGFloat) {
        guard next > 0, abs(next - height) > 0.5 else { return }
        height = next
        magic.height = next
        if let worn = suit?.name { take(&leaving); take(&suit); wear(worn, softly: false) }
        draw()
    }

    // MARK: Doing

    func perform(_ acts: [(CastMember.Act, TimeInterval)]) {
        guard isAnimated, let first = acts.first else { return }
        script = Array(acts.dropFirst())
        begin(first.0, for: first.1)
    }
    func feel(_ act: CastMember.Act, for time: TimeInterval = 2.4) { perform([(act, time)]) }

    func greet() {
        let all = member.greetings
        perform(all[greeting % all.count])
        greeting += 1
    }

    /// A blow from the board: `force` from 0 to 1.
    func hit(_ force: CGFloat) {
        guard isAnimated else { return }
        blow = force
        blowAge = 0
        for key in chains.keys { chains[key]?.push(force * (key.hasSuffix("L") ? -4 : 4)) }
        feel(.hurt, for: 0.7 + Double(force) * 0.4)
        magic.knock(force)
    }

    private func begin(_ next: CastMember.Act, for time: TimeInterval) {
        act = next
        into = 0
        length = CGFloat(time)
        start = held
        beats = isAnimated ? CastMotion.beats(member, next, length) : []
        let first = CastMotion.pose(member, next, 0, length)
        if first != suit?.name { wear(first, softly: isAnimated) }
    }

    // MARK: Paintings

    private func take(_ old: inout Suit?) {
        old?.parts.forEach { $0.node.removeFromParent(); $0.shine?.removeFromParent() }
        old?.lid?.node.removeFromParent()
        old?.orb?.removeFromParent()
        old = nil
    }

    private func wear(_ next: String, softly: Bool) {
        guard next != suit?.name, let pose = CastPose.all[next] else { return }
        take(&leaving)
        if softly, suit != nil { leaving = suit; changed = 0; changeTime = (member.beats > 0 ? 0.30 : 0.15) * member.temper.pace } else { take(&suit); changed = 1 }
        let new = Suit(next, pose), isSmall = height < 110
        for part in pose.parts {
            let lit = !isSmall && (part.name == "Head" || part.name == "Body"), piece = Piece(part, art: next + part.name, rim: lit ? next + part.name + "Rim" : nil, isSmall: isSmall)
            piece.node.zPosition = CGFloat(part.order) * 0.05
            if isWing(part) { piece.node.name = "wing" }
            figure.addChild(piece.node)
            if let shine = piece.shine {
                shine.zPosition = piece.node.zPosition + 0.01
                shine.blendMode = .add
                shine.color = UIColor(red: member.lights.0.red, green: member.lights.0.green, blue: member.lights.0.blue, alpha: 1)
                shine.colorBlendFactor = 1
                shine.alpha = 0
                figure.addChild(shine)
            }
            new.parts.append(piece)
        }
        if pose.lids.count == 2 {
            let lid = Piece(CastPart("Head", 3, pose.lids[1], pose.neck, pose.neck), art: next + "LidShut", rim: nil, isSmall: false)
            lid.node.zPosition = 0.155
            lid.node.isHidden = true
            figure.addChild(lid.node)
            new.lid = lid
        }
        if let place = pose.orb {
            let orb = SKSpriteNode(texture: RealmArt.texture(next + "Glow"))
            orb.anchorPoint = CGPoint(x: member == .pip ? 0 : 0.5, y: 0.5)
            orb.size = CGSize(width: place.width * height, height: place.height * height)
            orb.zPosition = member == .pip ? 0.29 : 0.26
            orb.alpha = 0
            figure.addChild(orb)
            new.orb = orb
        }
        suit = new
    }

    // MARK: Living

    func tick(_ time: TimeInterval) {
        let step = CGFloat(min(0.05, max(0, now == 0 ? 0 : time - now)))
        now = time
        guard isAnimated, height > 0 else { return }
        if !began { began = true; nextWhim = clock + magicRoll(3.5...7) }
        clock += step
        into += step
        if length > 0, into >= length {
            if script.isEmpty { begin(base, for: 0) } else { let next = script.removeFirst(); begin(next.0, for: next.1) }
        }
        if hasWhims, act == .idle, script.isEmpty, clock > nextWhim { nextWhim = clock + magicRoll(9...15); greet() }
        let worn = CastMotion.pose(member, act, into, length)
        if worn != suit?.name { wear(worn, softly: true) }

        // One line of acting. What went before runs into it for a moment, so there is never a jump.
        var want = CastMotion.hold(member, act, into, length, clock: clock, flies: suit?.pose.flies ?? false)
        want.lift *= room
        want.across *= room
        want = start.mixed(want, CastMotion.smooth(into / 0.14))
        if blowAge < 1.2 {
            blowAge += step
            want.squash -= 0.10 * blow * CastMotion.ring(blowAge, 3.4, 5) * member.temper.spring
            want.across += 0.04 * blow * CastMotion.ring(blowAge, 4.5, 5)
        }
        if arrives {
            // From below, over the edge, and down with a bounce.
            arrival += step
            let u = min(1, arrival / 0.55)
            if u < 1 { want.lift += (u - 1) * 1.10 + sin(u * .pi) * 0.24; want.squash += 0.12 * (1 - u) } else {
                want.squash += -0.18 * member.temper.spring * CastMotion.ring(arrival - 0.55, 2.4, 5.5)
                if arrival > 1.6 { arrives = false }
            }
        }
        held = want
        if changed < 1 { changed = min(1, changed + step / changeTime); if changed >= 1 { take(&leaving) } }
        swing(step)
        draw()
        play()
        let isCasting = act == .magic && suit?.name == member.pose(for: .magic), at = CastMotion.stages(member, .magic, length), charges = isCasting && into < at.strike + 0.05
        magic.move(step, clock: clock, act: act, casts: charges && !member.breathesFire, breathesFire: isCasting && member.breathesFire && into > at.act + 0.16 && into < at.back - 0.10, hand: hand)
    }
    private func magicRoll(_ range: ClosedRange<CGFloat>) -> CGFloat { var dice = CastDice(UInt64(clock * 1000) &+ UInt64(greeting + 1) &* 77 &+ UInt64(member.name.count) &* 131); _ = dice.next(); return dice.roll(range) }

    private func play() {
        while let next = beats.first, into >= next.0 {
            beats.removeFirst()
            switch next.1 {
            case .gather: magic.gather(at: hand)
            case .trail:
                if act == .magic {
                    let at = CastMotion.stages(member, .magic, length)
                    if !member.breathesFire { magic.wind(to: { [weak self] in self?.hand ?? .zero }, for: at.strike - into) }
                } else {
                    magic.trail(after: [{ [weak self] in self?.rightHand ?? .zero }, { [weak self] in self?.tailTip ?? .zero }], for: act == .leap ? 0.55 : 0.62)
                }
            case .strike: magic.strike(at: member.breathesFire ? CGPoint(x: hand.x + 0.42, y: hand.y) : hand)
            case .dust: if held.lift < 0.12 { magic.dust(member.beats > 0 ? 0.6 : 1) }
            case .pop: magic.pop(at: CGPoint(x: held.across, y: 0.55 + held.lift))
            case .shine: magic.twinkle(at: CGPoint(x: held.across + magicRoll(-0.35...0.35), y: 0.75 + held.lift))
            }
        }
    }

    /// Every bone feels what the body does.
    private func swing(_ step: CGFloat) {
        guard let suit else { return }
        let body = CastSkeleton(pose: suit.pose, hold: held, other: leaving?.pose, share: leaving == nil ? 0 : 1 - eased)
        for piece in suit.parts where piece.part.name != "Head" && piece.part.name != "Body" {
            let part = piece.part, hinge = body.hinge(of: part), nature = CastChain.nature(of: part.name, member: member)
            chains[part.name, default: CastChain()].move(step, wants: CastMotion.wants(part.name, member, root: part.root, tip: part.tip, hold: held, act: act, clock: clock), root: hinge.root, axis: hinge.axis, length: hinge.length, nature: nature)
        }
        for (index, joint) in suit.pose.joints.enumerated() {
            let hinge = body.hinge(of: joint), kind = joint.kind.rawValue
            chains[key(joint, index), default: CastChain()].move(step, wants: CastMotion.wants(kind, member, root: joint.pivot, tip: joint.tip, hold: held, act: act, clock: clock), root: hinge.root, axis: hinge.axis, length: hinge.length, nature: CastChain.nature(of: kind, member: member))
        }
    }
    private func key(_ joint: CastJoint, _ index: Int) -> String { "\(joint.kind.rawValue)\(index)" }
    private var eased: CGFloat { CastMotion.smooth(changed) }

    // MARK: Drawing

    private func draw() {
        guard let suit else { return }
        figure.position = CGPoint(x: held.across * height, y: held.lift * height)
        // Both paintings lean towards each other. Whoever has wings changes over in the one moment when they meet, with the wings
        // half folded, so no wing is ever seen through another; the others melt into each other.
        let isChanging = leaving != nil && changed < 1, flies = member.beats > 0
        if let leaving, isChanging { draw(leaving, towards: suit.pose, share: eased, seen: flies ? (changed < 0.5 ? 1 : 0) : 1 - CastMotion.smooth((changed - 0.50) / 0.42), open: 1 - 0.48 * CastMotion.smooth(changed / 0.5)) }
        draw(suit, towards: isChanging ? leaving?.pose : nil, share: isChanging ? 1 - eased : 0, seen: isChanging ? (flies ? (changed < 0.5 ? 0 : 1) : CastMotion.smooth((changed - 0.12) / 0.38)) : 1, open: isChanging ? 0.52 + 0.48 * CastMotion.smooth((changed - 0.5) / 0.5) : 1)
        shade.size = CGSize(width: height * 0.95, height: height * 0.17)
        shade.position = CGPoint(x: held.across * height, y: 0)
        shade.alpha = 0.42 * max(0.25, 1 - held.lift * 1.6)
        shade.setScale(max(0.5, 1 - held.lift * 0.8) * (1 - held.squash * 0.6))
    }

    private func draw(_ suit: Suit, towards other: CastPose?, share: CGFloat, seen: CGFloat, open: CGFloat) {
        let body = CastSkeleton(pose: suit.pose, hold: held, other: other, share: share)
        var joints: [String: [(CastJoint, CastChain)]] = [:]
        for (index, joint) in suit.pose.joints.enumerated() { if let chain = chains[key(joint, index)] { joints[joint.part, default: []].append((joint, chain)) } }
        let light = min(1, max(0, held.light)), isFront = suit === self.suit
        for piece in suit.parts {
            let place = body.placer(for: piece.part, chain: chains[piece.part.name], joints: joints[piece.part.name] ?? [])
            if open < 1, isWing(piece.part) {
                // The old wing folds towards its shoulder, and the new one opens from there.
                let root = place(piece.part.root)
                lay(piece) { let p = place($0); return CGPoint(x: root.x + (p.x - root.x) * open, y: root.y + (p.y - root.y) * open) }
                piece.node.alpha = seen
            } else {
                lay(piece, place)
                piece.node.alpha = seen
            }
            piece.node.zPosition = CGFloat(piece.part.order) * 0.05 + (isFront ? 0.004 : 0)
            piece.shine?.alpha = min(1, light * 1.35) * seen
            guard isFront else { continue }
            if piece.part.name == "ArmR" { rightHand = lifted(place(piece.part.tip)) }
            if piece.part.name == "Tail" { tailTip = lifted(place(piece.part.tip)) }
            if let tip = suit.pose.hand, piece.part.name == holder(suit.pose) { hand = lifted(place(tip)) }
        }
        if let lid = suit.lid {
            // Two paintings of the lids: half shut on the way, and shut.
            let isHalf = held.blink < 0.72, art = suit.name + (isHalf ? "LidHalf" : "LidShut")
            lid.node.isHidden = held.blink < 0.28
            if !lid.node.isHidden {
                lid.node.texture = RealmArt.texture(art)
                let box = suit.pose.lids[isHalf ? 0 : 1], place = body.placer(for: lid.part, chain: nil, joints: joints["Head"] ?? [])
                lay(lid, place, box: box)
                lid.node.alpha = seen
            }
        }
        if let orb = suit.orb, let place = suit.pose.orb {
            let from = member == .pip ? CGPoint(x: place.minX, y: place.midY) : CGPoint(x: place.midX, y: place.midY), hangs = suit.pose.hand ?? from
            let at = isFront ? CGPoint(x: hand.x - held.across + from.x - hangs.x, y: hand.y - held.lift + from.y - hangs.y) : from
            orb.position = CGPoint(x: at.x * height, y: at.y * height)
            let stage = CastMotion.stages(member, .magic, length), fades = 1 - CastMotion.smooth((into - (member == .pip ? stage.back - 0.22 : stage.strike)) / 0.16)
            orb.alpha = isAnimated ? seen * min(1, max(0, (into - stage.act - 0.05) * 5)) * (length > 0 ? fades : 1) : 1
            if !isAnimated { orb.setScale(1) } else if member == .pip {
                // The flame licks and pushes.
                orb.xScale = 0.96 + 0.09 * sin(clock * 21) + 0.04 * sin(clock * 33)
                orb.yScale = 0.96 + 0.12 * sin(clock * 26 + 1)
            } else {
                orb.setScale((0.72 + 0.34 * CastMotion.spring(max(0, into - stage.act), 1.8, 4)) * (1 + 0.05 * sin(clock * 5)))
                orb.zRotation = 0.16 * sin(clock * 1.9)
            }
        }
    }
    private func isWing(_ part: CastPart) -> Bool { part.name.hasPrefix("Wing") || member.isBird && (part.name == "ArmL" || part.name == "ArmR") }
    private func lifted(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x + held.across, y: p.y + held.lift) }
    /// The part the magic comes from.
    private func holder(_ pose: CastPose) -> String { member.breathesFire || member == .reef ? "Head" : pose.part("Gem") != nil ? "Gem" : pose.part("ArmR") != nil ? "ArmR" : "Body" }

    private func lay(_ piece: Piece, _ place: (CGPoint) -> CGPoint, box other: CGRect? = nil) {
        let box = other ?? piece.part.box, w = Float(1 / box.width), h = Float(1 / box.height), x = Float(box.minX), y = Float(box.minY)
        let points = other.map { box in piece.rest.map { CGPoint(x: box.minX + CGFloat($0.x) * box.width, y: box.minY + CGFloat($0.y) * box.height) } } ?? piece.points
        if measures, piece.node.alpha > 0.3 { for point in points { let p = place(point); reached = reached.union(CGRect(x: p.x + held.across, y: p.y + held.lift, width: 0.0001, height: 0.0001)) } }
        let net = SKWarpGeometryGrid(columns: piece.columns, rows: piece.rows, sourcePositions: piece.rest, destinationPositions: points.map { let p = place($0); return SIMD2((Float(p.x) - x) * w, (Float(p.y) - y) * h) })
        for node in [piece.node, piece.shine].compactMap({ $0 }) {
            node.position = CGPoint(x: box.minX * height, y: box.minY * height)
            node.size = CGSize(width: box.width * height, height: box.height * height)
            node.net = net
        }
    }

    /// The pictures of every painting it wears, fetched before they are needed.
    func warmUp() {
        let acts: [CastMember.Act] = [.idle, .magic, .cheer] + (member == .spark ? [.laugh, .crouch, .leap, .land] : member == .petal ? [.sleep] : [])
        var names: [String] = ["MagicRing", "MagicRays", "MagicFlare", "MagicRibbon", "MagicPuff", "MagicGlow"] + member.stuff.flatMap(\.art)
        for name in Set(acts.map(member.pose)) { if let pose = CastPose.all[name] { names += pose.parts.map { name + $0.name } + (pose.lids.isEmpty ? [] : [name + "LidHalf", name + "LidShut"]) } }
        SKTexture.preload(names.map { RealmArt.texture($0) }) {}
    }
}

/// One or several characters on one small stage.
@MainActor
final class CastScene: SKScene {
    struct Place: Equatable {
        let member: CastMember
        /// Middle of its feet across the frame, 0 to 1; how tall it is as a share of the frame; and how much of it stands
        /// behind whatever is in front.
        var x: CGFloat = 0.5, tall: CGFloat = 0.92, sunk: CGFloat = 0
        var turned = false
    }

    private(set) var actors: [CastNode] = []
    private var places: [Place] = []
    private var base: CastMember.Act = .idle
    var isAnimated = true, arrives = false, hasWhims = true, plenty = 26, castsShadow = false, room: CGFloat = 1
    /// Makes a run repeat itself exactly.
    var seed: UInt64?
    /// Free air round the frame, as a share of it on every side, so nothing that flies is cut off.
    static let spill: CGFloat = 0.45
    private var inner: CGRect {
        let whole = 1 + Self.spill * 2
        return CGRect(x: size.width * Self.spill / whole, y: size.height * Self.spill / whole, width: size.width / whole, height: size.height / whole)
    }

    override func didMove(to view: SKView) {
        view.stayDecoration()
        backgroundColor = .clear
        view.allowsTransparency = true
        lay()
    }
    override func didChangeSize(_ oldSize: CGSize) { lay() }

    func show(_ next: [Place], base act: CastMember.Act) {
        base = act
        if next != places {
            places = next
            actors.forEach { $0.removeFromParent() }
            actors = []
        }
        lay()
        for actor in actors { actor.base = act }
    }

    private func lay() {
        guard size.width > 1, size.height > 1 else { return }
        if actors.isEmpty {
            for (index, place) in places.enumerated() {
                let actor = CastNode(place.member, height: max(1, inner.height * place.tall), seed: seed ?? .random(in: 1...9_999_999))
                actor.castsShadow = castsShadow
                actor.isAnimated = isAnimated
                actor.arrives = arrives && isAnimated
                actor.hasWhims = hasWhims
                actor.plenty = plenty
                actor.room = room
                actor.zPosition = CGFloat(index) * 2
                actor.xScale = place.turned ? -1 : 1
                actor.base = base
                if isAnimated { actor.warmUp() }
                addChild(actor)
                actors.append(actor)
            }
        }
        for (actor, place) in zip(actors, places) {
            actor.resize(max(1, inner.height * place.tall))
            actor.position = CGPoint(x: inner.minX + inner.width * place.x, y: inner.minY - place.sunk * actor.height)
        }
    }

    override func update(_ time: TimeInterval) { for actor in actors { actor.tick(time) } }
}

/// Characters anywhere in the interface. A touch greets them.
struct CastView: View {
    let places: [CastScene.Place]
    var base: CastMember.Act = .idle
    /// Plays `act` whenever `moment` changes.
    var act: CastMember.Act = .cheer, moment = 0
    /// Counts the blows, with the force of the last.
    var hits = 0, force = 0.0
    /// Changes with every greeting that comes from outside.
    var greets = 0
    var arrives = false, hasWhims = true, answers = true, plenty = 26
    /// Room to jump, 0 to 1.
    var room: CGFloat = 1
    var frameRate: Int?

    @AppStorage(PowerSaving.key) private var savesPower = false
    @State private var scene = CastScene(size: CGSize(width: 120, height: 120))

    init(_ member: CastMember, base: CastMember.Act = .idle, tall: CGFloat = 0.92, sunk: CGFloat = 0, act: CastMember.Act = .cheer, moment: Int = 0, hits: Int = 0, force: Double = 0, greets: Int = 0, arrives: Bool = false, hasWhims: Bool = true, answers: Bool = true, plenty: Int = 26, room: CGFloat = 1, frameRate: Int? = nil) {
        self.init([.init(member: member, tall: tall, sunk: sunk)], base: base, act: act, moment: moment, hits: hits, force: force, greets: greets, arrives: arrives, hasWhims: hasWhims, answers: answers, plenty: plenty, room: room, frameRate: frameRate)
    }
    init(_ places: [CastScene.Place], base: CastMember.Act = .idle, act: CastMember.Act = .cheer, moment: Int = 0, hits: Int = 0, force: Double = 0, greets: Int = 0, arrives: Bool = false, hasWhims: Bool = true, answers: Bool = true, plenty: Int = 26, room: CGFloat = 1, frameRate: Int? = nil) {
        self.places = places
        self.base = base
        self.act = act
        self.moment = moment
        self.hits = hits
        self.force = force
        self.greets = greets
        self.arrives = arrives
        self.hasWhims = hasWhims
        self.answers = answers
        self.plenty = plenty
        self.room = room
        self.frameRate = frameRate
    }

    private var isStill: Bool { UIAccessibility.isReduceMotionEnabled || ProcessInfo.processInfo.arguments.contains("--uitesting") }

    var body: some View {
        GeometryReader { room in
            let whole = 1 + CastScene.spill * 2
            if room.size.width > 1, room.size.height > 1 {
                SpriteView(scene: scene, preferredFramesPerSecond: isStill ? 5 : frameRate ?? PowerSaving.sceneryFrameRate(savesPower), options: [.allowsTransparency, .ignoresSiblingOrder])
                    .frame(width: room.size.width * whole, height: room.size.height * whole)
                    .position(x: room.size.width / 2, y: room.size.height / 2)
                    .allowsHitTesting(false)
            }
        }
        .contentShape(Rectangle())
        .allowsHitTesting(answers)
        .onTapGesture {
            scene.actors.first?.greet()
            GameHaptics.impact(.light)
        }
        .onAppear {
            scene.scaleMode = .resizeFill
            scene.isAnimated = !isStill
            scene.arrives = arrives
            scene.hasWhims = hasWhims
            scene.plenty = plenty
            scene.room = room
            scene.show(places, base: base)
        }
        .onChange(of: places) { _, next in scene.show(next, base: base) }
        .onChange(of: base) { _, next in scene.show(places, base: next) }
        .onChange(of: moment) { _, _ in scene.actors.first?.feel(act, for: act == .worried ? 3 : 2.1) }
        .onChange(of: greets) { _, _ in scene.actors.first?.greet() }
        .onChange(of: hits) { _, _ in scene.actors.first?.hit(CGFloat(min(1, 0.35 + force * 3.2))) }
        .accessibilityElement()
        .accessibilityLabel(places.first?.member.name ?? "")
        .accessibilityHint(answers ? "Tap to say hello." : "")
    }
}
