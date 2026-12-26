import GameCore
import SpriteKit
import SwiftUI

/// One living character: its painted poses, each bent by its own mesh, and the air round it with real weight, wind and
/// drag. It stands on its own origin and is `height` points tall in its idle pose.
@MainActor
final class CastNode: SKNode {
    private static func net(_ n: Int) -> [SIMD2<Float>] { (0...n).flatMap { row in (0...n).map { SIMD2(Float($0) / Float(n), Float(row) / Float(n)) } } }
    private static let fine = net(CastMesh.columns), coarse = net(10)

    let member: CastMember
    private(set) var height: CGFloat
    private let body = SKSpriteNode(), ghost = SKSpriteNode(), aura = SKSpriteNode(), air = SKNode()
    private var art = ""
    private var rig = CastRig(neck: CGPoint(x: 0.5, y: 0.5))
    private var now: TimeInterval = 0, began: TimeInterval = 0
    private var hold = CastHold()
    /// Springs: a jelly squash at every change of pose, and loose things that follow late.
    private var jelly: CGFloat = 0, jellySpeed: CGFloat = 0, drag: CGFloat = 0, dragSpeed: CGFloat = 0
    private var blow: CGFloat = 0
    private var bits: [(CastBit, SKSpriteNode)] = []
    private var spare: [SKSpriteNode] = []
    private var debt: CGFloat = 0
    private var greeting = 0
    private var nextWhim: TimeInterval = 0
    private(set) var act: CastMember.Act = .idle
    private var actBegan: TimeInterval = 0, actEnds: TimeInterval = 0
    private var script: [(CastMember.Act, TimeInterval)] = []
    /// What it goes back to when nothing else is going on.
    var base: CastMember.Act = .idle { didSet { if script.isEmpty, actEnds == 0 || now >= actEnds { begin(base, for: 0) } } }
    /// Does something of its own accord now and then.
    var hasWhims = true
    var isAnimated = true { didSet { air.isHidden = !isAnimated } }
    /// Most things in the air at once; small places need fewer.
    var plenty = 26
    /// Jumps up from below when it first appears.
    var arrives = false

    init(_ member: CastMember, height: CGFloat) {
        self.member = member
        self.height = height
        super.init()
        ghost.isHidden = true
        aura.isHidden = true
        ghost.zPosition = 0.1
        body.zPosition = 0.2
        aura.zPosition = member == .pip ? 0.3 : 0.15
        air.zPosition = 0.4
        for node in [ghost, body, aura, air] as [SKNode] { addChild(node) }
        wear(member.pose(for: .idle), softly: false)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("CastNode is built in code") }

    func resize(_ next: CGFloat) {
        guard next > 0, abs(next - height) > 0.5 else { return }
        height = next
        let worn = art
        art = ""
        wear(worn, softly: false)
    }

    // MARK: Doing

    func perform(_ acts: [(CastMember.Act, TimeInterval)]) {
        guard isAnimated, let first = acts.first else { return }
        script = Array(acts.dropFirst())
        begin(first.0, for: first.1)
    }
    func feel(_ act: CastMember.Act, for time: TimeInterval = 1.8) { perform([(act, time)]) }

    func greet() {
        let all = member.greetings
        perform(all[greeting % all.count])
        greeting += 1
    }

    /// A blow from the board: `force` from 0 to 1.
    func hit(_ force: CGFloat) {
        blow = force
        dragSpeed += force * 5
        jellySpeed -= force * 5
        guard isAnimated else { return }
        feel(.hurt, for: 0.55 + Double(force) * 0.5)
        burst(Int(8 + force * 14), power: 1.1 + force * 0.9)
        body.color = .white
        let ring = SKSpriteNode(texture: RealmArt.texture("FXRing"))
        ring.size = CGSize(width: height * 0.7, height: height * 0.7)
        ring.position = CGPoint(x: 0, y: height * 0.55)
        ring.blendMode = .add
        ring.setScale(0.3)
        air.addChild(ring)
        ring.run(.sequence([.group([.scale(to: 1.6 + force * 0.5, duration: 0.42), .fadeOut(withDuration: 0.42)]), .removeFromParent()]))
    }

    private func begin(_ next: CastMember.Act, for time: TimeInterval) {
        let changes = next != act
        act = next
        actBegan = now
        actEnds = time > 0 ? now + time : 0
        wear(member.pose(for: next), softly: isAnimated)
        guard isAnimated, changes else { return }
        switch next {
        case .cheer, .laugh: burst(10, power: 1.2)
        case .land: burst(8, power: 0.8, low: true)
        case .surprised: jellySpeed += 3
        default: break
        }
    }

    private func wear(_ next: String, softly: Bool) {
        guard next != art, let place = CastPlaces.poses[next] else { return }
        if softly, !art.isEmpty {
            // The old pose melts into the new one while the whole body gives like jelly.
            ghost.texture = body.texture
            ghost.size = body.size
            ghost.anchorPoint = body.anchorPoint
            ghost.warpGeometry = body.warpGeometry
            ghost.position = body.position
            ghost.isHidden = false
            ghost.alpha = 1
            ghost.removeAllActions()
            ghost.run(.sequence([.fadeOut(withDuration: 0.07), .hide()]))
            jelly = -0.10
            jellySpeed = 1.6
        }
        art = next
        rig = CastRig.of[next] ?? CastRig(neck: CGPoint(x: 0.5, y: 0.5))
        body.texture = RealmArt.texture(next)
        body.size = CGSize(width: place.size.width * height, height: place.size.height * height)
        body.anchorPoint = place.foot
        bend(at: 0)
        if let glow = place.aura {
            aura.texture = RealmArt.texture(next + "Glow")
            aura.size = CGSize(width: glow.width * body.size.width, height: glow.height * body.size.height)
            aura.anchorPoint = CGPoint(x: member == .pip ? 0 : 0.5, y: 0.5)
            aura.position = CGPoint(x: (glow.minX + glow.width * aura.anchorPoint.x - place.foot.x) * body.size.width, y: (glow.midY - place.foot.y) * body.size.height)
            aura.isHidden = false
            aura.alpha = isAnimated ? 0 : 1
        } else {
            aura.isHidden = true
        }
    }

    // MARK: Living

    func tick(_ time: TimeInterval) {
        let step = CGFloat(min(0.05, max(0, time - now)))
        now = time
        guard isAnimated, height > 0 else { return }
        if began == 0 { began = time; nextWhim = time + .random(in: 3.5...7) }
        if actEnds > 0, time >= actEnds {
            if script.isEmpty { begin(base, for: 0) } else { let next = script.removeFirst(); begin(next.0, for: next.1) }
        }
        if hasWhims, act == .idle, script.isEmpty, time > nextWhim { nextWhim = time + .random(in: 8...14); greet() }
        let t = CGFloat(time.truncatingRemainder(dividingBy: 6_283)), age = CGFloat(time - actBegan)
        var want = CastHold(), lift: CGFloat = 0, across: CGFloat = 0
        let look = 0.6 * sin(t * 0.53) + 0.4 * sin(t * 1.27 + 1)
        switch act {
        case .idle:
            want = CastHold(breath: sin(t * 2.0), tilt: 0.030 * sin(t * 0.8) + 0.010 * sin(t * 2.3), turn: look, squash: 0.006 * sin(t * 2.0), lean: 0.012 * sin(t * 0.6))
        case .magic:
            want = CastHold(breath: 0.5 + 0.5 * sin(t * 3), tilt: 0.045 * sin(t * 2.2), turn: 0.6 * sin(t * 1.4), squash: 0.012 * sin(t * 4.4), lean: 0.022 * sin(t * 2.2))
            if member == .pip { want.lean = 0.012 * sin(t * 28); want.squash = 0.008 * sin(t * 31) }
        case .cheer, .laugh:
            let beat = abs(sin(t * 5.2))
            want = CastHold(breath: 0.6, tilt: 0.055 * sin(t * 5.2), turn: 0.5 * sin(t * 2.6), squash: (beat - 0.42) * 0.07, lean: 0.035 * sin(t * 5.2))
            lift = act == .laugh && member == .spark ? 0 : beat * 0.075
        case .surprised: want = CastHold(breath: 1, tilt: -0.04, squash: 0.05); lift = max(0, 0.10 - age * 0.3)
        case .worried: want = CastHold(breath: sin(t * 5), tilt: -0.03 + 0.008 * sin(t * 25), squash: -0.03, lean: 0.008 * sin(t * 22))
        case .sleep: want = CastHold(breath: 1.6 * sin(t * 1.2), tilt: 0.012 * sin(t * 1.2), squash: 0.014 * sin(t * 1.2))
        case .hurt: want = CastHold(breath: 1, tilt: sin(t * 24) * (0.03 + blow * 0.06), squash: -abs(sin(t * 16)) * blow * 0.09, lean: sin(t * 31) * (0.02 + blow * 0.06), blink: 1); across = sin(t * 37) * blow * 0.03
        case .crouch: want = CastHold(squash: -0.07, lean: -0.02)
        case .leap: let u = min(1, age / CGFloat(max(0.1, actEnds - actBegan))); lift = sin(u * .pi) * 0.42; want = CastHold(tilt: 0.05 - 0.10 * u, squash: 0.05 * cos(u * .pi)); across = (u - 0.5) * 0.10
        case .land: want = CastHold(squash: -0.09 * max(0, 1 - age * 4))
        }
        if rig.flies, act != .leap { lift += 0.055 + 0.035 * sin(t * 2.7); want.lean += 0.018 * sin(t * 1.9) }
        if act == .idle || act == .magic || act == .worried { want.blink = blink(at: time) }
        blow *= exp(-step * 4)
        // From one hold to the next, and springs for what gives and what hangs.
        let near = min(1, step * (act == .hurt ? 32 : 13))
        let before = hold.tilt + hold.lean * 2
        hold.breath += (want.breath - hold.breath) * near
        hold.tilt += (want.tilt - hold.tilt) * near
        hold.turn += (want.turn - hold.turn) * min(1, step * 5)
        hold.lean += (want.lean - hold.lean) * near
        hold.blink = want.blink
        jellySpeed += (-jelly * 260 - jellySpeed * 13) * step
        jelly += jellySpeed * step
        hold.squash += (want.squash - hold.squash) * near
        dragSpeed += ((hold.tilt + hold.lean * 2 - before) * 40 - drag * 60 - dragSpeed * 6) * step
        drag += dragSpeed * step
        hold.drag = max(-0.30, min(0.30, drag))
        if arrives {
            let since = CGFloat(time - began)
            if since < 0.6 { let u = since / 0.6; lift = (u - 1) * 1.05 + sin(u * .pi) * 0.20 } else if since < 0.7 { jellySpeed = -2.4; arrives = false }
        }
        body.position = CGPoint(x: across * height, y: lift * height)
        body.colorBlendFactor = act == .hurt ? min(0.55, blow * 0.6) : 0
        bend(at: t)
        glowing(at: t, step: step)
        breathe(step, t)
    }

    /// Two eyes close for a moment, now and then twice.
    private func blink(at time: TimeInterval) -> CGFloat {
        guard !rig.eyes.isEmpty || member == .spark else { return 0 }
        let u = (time - began).truncatingRemainder(dividingBy: 4.1)
        func shut(_ from: Double) -> CGFloat { u > from && u < from + 0.17 ? CGFloat(sin((u - from) / 0.17 * .pi)) : 0 }
        return max(shut(2.0), Int((time - began) / 4.1) % 3 == 0 ? shut(2.26) : 0)
    }

    private func bend(at t: CGFloat) {
        if member == .spark, art == "SparkIdle" || art == "SparkBlink" {
            // Spark has a painting of his own for closed eyes.
            let eyes = hold.blink > 0.35 || act == .sleep ? "SparkBlink" : "SparkIdle"
            if eyes != art, let place = CastPlaces.poses[eyes] {
                art = eyes
                body.texture = RealmArt.texture(eyes)
                body.size = CGSize(width: place.size.width * height, height: place.size.height * height)
                body.anchorPoint = place.foot
            }
        }
        var whole = hold
        whole.squash += max(-0.16, min(0.16, jelly))
        // A small figure needs fewer points.
        let isFine = height > 130, rest = isFine ? Self.fine : Self.coarse, cells = isFine ? CastMesh.columns : 10
        body.warpGeometry = SKWarpGeometryGrid(columns: cells, rows: cells, sourcePositions: rest, destinationPositions: rest.map { u in
            let to = CastMesh.move(CGPoint(x: CGFloat(u.x), y: CGFloat(u.y)), rig: rig, act: act, hold: whole, time: t)
            return SIMD2(Float(to.x), Float(to.y))
        })
    }

    private func glowing(at t: CGFloat, step: CGFloat) {
        guard !aura.isHidden else { return }
        aura.alpha = min(1, aura.alpha + step * 4)
        if member == .pip {
            // The flame licks and pushes.
            aura.xScale = 0.96 + 0.09 * sin(t * 21) + 0.04 * sin(t * 33)
            aura.yScale = 0.96 + 0.12 * sin(t * 26 + 1)
        } else {
            aura.setScale(1 + 0.035 * sin(t * 3.4))
            aura.zRotation = 0.07 * sin(t * 1.7)
        }
    }

    // MARK: The air

    private var hand: CGPoint {
        guard let hand = rig.hand, let place = CastPlaces.poses[art] else { return CGPoint(x: 0, y: 0.6) }
        return CGPoint(x: (hand.x - place.foot.x) * place.size.width, y: (hand.y - place.foot.y) * place.size.height)
    }

    private func breathe(_ step: CGFloat, _ t: CGFloat) {
        let casts = act == .magic, stir = casts && member != .pip ? CastBit.Stir(middle: hand, reach: 0.42, force: 1.5) : nil
        // How much is in the air: a little always, much when there is magic.
        debt += step * (casts ? (member == .pip ? 62 : 15) : act == .cheer || act == .laugh ? 7 : act == .sleep ? 0.8 : 1.6)
        while debt >= 1 {
            debt -= 1
            guard bits.count < (casts ? plenty * 2 : plenty) else { continue }
            if casts, member == .pip { flame() } else if let stuff = member.stuff.randomElement() { casts ? conjure(stuff) : drift(stuff) }
        }
        for index in bits.indices.reversed() {
            bits[index].0.move(step, time: t, stir: stir, floor: 0.01)
            let bit = bits[index].0, node = bits[index].1
            if bit.isOver {
                node.isHidden = true
                spare.append(node)
                bits.remove(at: index)
                continue
            }
            node.position = CGPoint(x: bit.place.x * height, y: bit.place.y * height)
            node.zRotation = bit.turn
            let air = bit.stuff.air
            if bit.stuff == .ember {
                // From white heat through orange to dark red, growing as it cools.
                let u = bit.age / bit.life
                node.color = UIColor(red: 1, green: max(0.10, 0.92 - u * 1.05), blue: max(0.02, 0.55 - u * 1.4), alpha: 1)
                node.setScale(0.55 + u * 1.5)
                node.alpha = (1 - u) * 0.85
            } else {
                let turned = air.flutter > 0 ? cos(bit.flip) : 1
                node.xScale = bit.stuff == .butterfly ? 0.35 + 0.65 * abs(sin(bit.flip * 2.4)) : abs(turned) < 0.18 ? 0.18 : turned
                node.alpha = air.glows ? bit.presence * (0.65 + 0.35 * sin(bit.flip * 3)) : bit.presence
            }
        }
    }

    private func add(_ bit: CastBit, size share: CGFloat) {
        let node = spare.popLast() ?? SKSpriteNode(), texture = RealmArt.texture(bit.stuff.art.randomElement() ?? "MagicSpark"), size = texture.size(), side = share * height / max(size.width, size.height, 1)
        if node.parent == nil { air.addChild(node) }
        node.isHidden = false
        node.setScale(1)
        node.texture = texture
        node.size = CGSize(width: size.width * side, height: size.height * side)
        node.blendMode = bit.stuff.air.glows ? .add : .alpha
        node.colorBlendFactor = bit.stuff == .ember ? 1 : 0
        // Half of it passes behind the figure, so the face stays clear.
        node.zPosition = bit.stuff == .ember || Int.random(in: 0..<5) < 2 ? CGFloat.random(in: 0...0.05) : -0.5
        node.alpha = 0
        bits.append((bit, node))
    }

    private func bit(_ stuff: CastStuff, at place: CGPoint, speed: CGVector, life: ClosedRange<CGFloat>) -> CastBit {
        CastBit(place: place, speed: speed, turn: .random(in: 0...6.28), spin: .random(in: -3...3), flip: .random(in: 0...6.28), tumble: .random(in: 1.5...5), stuff: stuff, life: .random(in: life))
    }

    /// Something falls or floats by.
    private func drift(_ stuff: CastStuff) {
        let rises = stuff.air.weight < 0.3
        add(bit(stuff, at: CGPoint(x: .random(in: -0.62...0.62), y: rises ? .random(in: 0.05...0.7) : .random(in: 0.85...1.2)), speed: CGVector(dx: .random(in: -0.12...0.12), dy: rises ? 0.12 : 0), life: 1.6...3.0), size: stuff.air.size * .random(in: 0.65...1.05))
    }

    /// Called up round the hand, where the whirl takes it.
    private func conjure(_ stuff: CastStuff) {
        let angle = CGFloat.random(in: 0...6.28), far = CGFloat.random(in: 0.10...0.36), middle = hand
        add(bit(stuff, at: CGPoint(x: middle.x + cos(angle) * far, y: middle.y + sin(angle) * far), speed: CGVector(dx: -sin(angle) * 0.7, dy: cos(angle) * 0.7), life: 0.9...1.9), size: stuff.air.size * .random(in: 0.7...1.15))
    }

    private func flame() {
        let mouth = hand, push = CGFloat.random(in: 1.5...2.7), spread = CGFloat.random(in: -0.16...0.16)
        add(bit(.ember, at: CGPoint(x: mouth.x + .random(in: 0...0.05), y: mouth.y + .random(in: -0.02...0.02)), speed: CGVector(dx: push, dy: push * spread + 0.10), life: 0.35...0.75), size: CastStuff.ember.air.size * .random(in: 0.6...1.2))
    }

    /// Everything at once, in all directions.
    private func burst(_ count: Int, power: CGFloat, low: Bool = false) {
        for _ in 0..<count {
            guard bits.count < plenty * 2, let stuff = member.stuff.randomElement() else { return }
            let angle = low ? CGFloat.random(in: 0.1...3.04) : CGFloat.random(in: 0...6.28), force = power * CGFloat.random(in: 0.5...1.2)
            add(bit(stuff == .ember ? .spark : stuff, at: CGPoint(x: .random(in: -0.15...0.15), y: low ? 0.05 : .random(in: 0.35...0.75)), speed: CGVector(dx: cos(angle) * force, dy: sin(angle) * force + (low ? 0.2 : 0.7)), life: 0.9...1.7), size: stuff.air.size * .random(in: 0.7...1.1))
        }
    }

    /// The pictures of every pose, fetched before they are needed.
    func warmUp() {
        let acts: [CastMember.Act] = [.idle, .magic, .cheer, .laugh] + (member == .spark ? [.crouch, .leap, .land, .sleep] : member == .petal ? [.sleep] : [])
        SKTexture.preload((Set(acts.map(member.pose)).map { RealmArt.texture($0) }) + member.stuff.flatMap(\.art).map { RealmArt.texture($0) }) {}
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
    var isAnimated = true, arrives = false, hasWhims = true, plenty = 26
    /// Free air round the frame, as a share of it on every side, so nothing that flies is cut off.
    static let spill: CGFloat = 0.45
    private var inner: CGRect {
        let whole = 1 + Self.spill * 2
        return CGRect(x: size.width * Self.spill / whole, y: size.height * Self.spill / whole, width: size.width / whole, height: size.height / whole)
    }

    override func didMove(to view: SKView) {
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
                let actor = CastNode(place.member, height: max(1, inner.height * place.tall))
                actor.isAnimated = isAnimated
                actor.arrives = arrives && isAnimated
                actor.hasWhims = hasWhims
                actor.plenty = plenty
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
    var frameRate: Int?

    @AppStorage(PowerSaving.key) private var savesPower = false
    @State private var scene = CastScene(size: CGSize(width: 120, height: 120))

    init(_ member: CastMember, base: CastMember.Act = .idle, tall: CGFloat = 0.92, sunk: CGFloat = 0, act: CastMember.Act = .cheer, moment: Int = 0, hits: Int = 0, force: Double = 0, greets: Int = 0, arrives: Bool = false, hasWhims: Bool = true, answers: Bool = true, plenty: Int = 26, frameRate: Int? = nil) {
        self.init([.init(member: member, tall: tall, sunk: sunk)], base: base, act: act, moment: moment, hits: hits, force: force, greets: greets, arrives: arrives, hasWhims: hasWhims, answers: answers, plenty: plenty, frameRate: frameRate)
    }
    init(_ places: [CastScene.Place], base: CastMember.Act = .idle, act: CastMember.Act = .cheer, moment: Int = 0, hits: Int = 0, force: Double = 0, greets: Int = 0, arrives: Bool = false, hasWhims: Bool = true, answers: Bool = true, plenty: Int = 26, frameRate: Int? = nil) {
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
