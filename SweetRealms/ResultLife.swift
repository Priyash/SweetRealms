import SpriteKit
import SwiftUI

// MARK: The living fox

/// The fox of Home and of the result panels: one sharp painting on a fine net. Breathing, nodding, a flick of the ear, a wave and a
/// blink are bends of that net, so no frame is ever drawn soft. Everything is in the painting's own units, y down.
struct FoxRig: Equatable {
    enum Limb { case ear, tuft, arm, paw, foot, tail, mouth }
    struct Part: Equatable { let limb: Limb; let pivot: CGPoint; let middle: CGPoint; let reach: CGSize }
    struct Eye: Equatable { let middle: CGPoint; let reach: CGSize }
    enum Mood { case laughing, cheering, dreaming, sad, inviting, winking, welcoming }

    let art: String
    let size: CGSize
    let mood: Mood
    /// The head turns about this point.
    let neck: CGPoint
    /// Below this line he stands still: he leans on the panel.
    let base: CGFloat
    let parts: [Part]
    var eyes: [Eye] = []
    let name: String
    /// Free room around the painting, in its own units, so that a raised ear or a leap is never cut.
    var margin: CGFloat = 14

    private static func part(_ limb: Limb, _ px: CGFloat, _ py: CGFloat, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> Part {
        Part(limb: limb, pivot: CGPoint(x: px, y: py), middle: CGPoint(x: x, y: y), reach: CGSize(width: width, height: height))
    }
    private static func eye(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> Eye { Eye(middle: CGPoint(x: x, y: y), reach: CGSize(width: width, height: height)) }

    static let three = FoxRig(art: "ResultFoxThree", size: CGSize(width: 235, height: 160), mood: .laughing, neck: CGPoint(x: 135, y: 125), base: 150,
                              parts: [part(.arm, 193, 135, 207, 108, 27, 31), part(.ear, 83, 75, 57, 68, 34, 34), part(.tuft, 135, 40, 133, 23, 17, 17), part(.mouth, 153, 93, 153, 93, 17, 17)], name: "The fox laughs with you")
    static let two = FoxRig(art: "ResultFoxTwo", size: CGSize(width: 290, height: 165), mood: .cheering, neck: CGPoint(x: 150, y: 135), base: 150,
                            parts: [part(.ear, 88, 75, 65, 65, 32, 32), part(.tuft, 140, 40, 139, 22, 17, 17)], eyes: [eye(134.7, 87.5, 17, 19), eye(181.5, 69, 13, 14)], name: "The fox is proud of you")
    static let one = FoxRig(art: "ResultFoxOne", size: CGSize(width: 215, height: 155), mood: .dreaming, neck: CGPoint(x: 118, y: 128), base: 144,
                            parts: [part(.ear, 64, 71, 36, 68, 34, 34), part(.tuft, 115, 37, 114, 26, 15, 15)], eyes: [eye(111.7, 82.5, 17, 17), eye(153, 66, 13, 14)], name: "The fox dreams of more stars")
    static let sad = FoxRig(art: "ResultFoxSad", size: CGSize(width: 270, height: 215), mood: .sad, neck: CGPoint(x: 143, y: 150), base: 148,
                            parts: [part(.ear, 80, 113, 48, 131, 30, 28), part(.tuft, 144, 43, 146, 28, 17, 17)], eyes: [eye(124.6, 106.7, 17, 19), eye(177.7, 98, 14, 15)], name: "The fox believes in you")
    static let call = FoxRig(art: "ResultFoxCall", size: CGSize(width: 265, height: 285), mood: .inviting, neck: CGPoint(x: 156, y: 156), base: 214,
                             parts: [part(.arm, 209, 184, 233, 147, 31, 37), part(.ear, 64, 115, 32, 126, 34, 30), part(.tuft, 141, 37, 141, 21, 17, 17), part(.mouth, 155, 109, 155, 109, 19, 19)], name: "The fox believes in you")
    static let tip = FoxRig(art: "ResultFoxTip", size: CGSize(width: 202, height: 260), mood: .winking, neck: CGPoint(x: 134, y: 142), base: 200,
                            parts: [part(.arm, 119, 184, 119, 153, 24, 31), part(.ear, 61, 84, 34, 71, 32, 32), part(.tuft, 121, 38, 121, 25, 17, 17)], eyes: [eye(155, 91, 11, 14)], name: "The fox has a tip for you")
    /// Home: he sits on his rock, waves with both paws, wags his tail and leaps when he is greeted.
    static let home = FoxRig(art: "HomeFox", size: CGSize(width: 280, height: 256), mood: .welcoming, neck: CGPoint(x: 168, y: 156), base: 254,
                             parts: [part(.arm, 226, 146, 252, 117, 27, 29), part(.paw, 158, 172, 139, 150, 22, 24), part(.foot, 236, 196, 259, 187, 22, 25), part(.ear, 78, 72, 53, 55, 30, 34), part(.tuft, 128, 40, 120, 19, 17, 19),
                                     part(.tail, 108, 204, 48, 194, 50, 48), part(.mouth, 192, 98, 192, 98, 17, 17)], name: "The fox is happy to see you", margin: 44)
    static let all = [three, two, one, sad, call, tip, home]
}

/// How far each joint is turned at one moment. Angles are radians.
struct FoxPose: Equatable {
    var breath: CGFloat = 0, nod: CGFloat = 0, ear: CGFloat = 0, tuft: CGFloat = 0, arm: CGFloat = 0, paw: CGFloat = 0, foot: CGFloat = 0, tail: CGFloat = 0, laugh: CGFloat = 0, blink: CGFloat = 0

    init() {}

    /// The whole performance as a function of time, so any moment can be drawn and tested.
    init(_ mood: FoxRig.Mood, at time: CGFloat) {
        func wave(_ period: CGFloat, _ shift: CGFloat = 0) -> CGFloat { sin((time / period + shift) * 2 * .pi) }
        func pulse(every period: CGFloat, lasting length: CGFloat, shift: CGFloat = 0) -> CGFloat {
            let into = (time + shift).truncatingRemainder(dividingBy: period)
            return into < length ? sin(into / length * .pi) : 0
        }
        breath = wave(3.0)
        tuft = 0.13 * wave(1.6, 0.12) + 0.05 * wave(0.7)
        let flick = pulse(every: 3.4, lasting: 0.17, shift: 1.1) + 0.7 * pulse(every: 3.4, lasting: 0.17, shift: 0.87)
        blink = max(pulse(every: 3.9, lasting: 0.19, shift: 0.6), pulse(every: 7.8, lasting: 0.19, shift: 0.32))
        switch mood {
        case .laughing, .inviting:
            // Giggles come in bouts; the raised fist keeps time.
            let bout = max(0, wave(2.7)), giggle = wave(0.30) * bout
            nod = 0.026 * wave(1.8) + 0.010 * giggle
            laugh = 0.30 + 0.70 * bout * (0.5 + 0.5 * wave(0.30))
            arm = 0.17 * wave(0.9)
            ear = -0.17 * flick - 0.03 * wave(1.8, 0.1)
        case .cheering:
            nod = 0.034 * wave(2.1)
            ear = -0.18 * flick - 0.03 * wave(2.1, 0.1)
        case .dreaming:
            nod = 0.028 * wave(4.4)
            ear = -0.17 * flick - 0.02 * wave(4.4, 0.1)
        case .sad:
            // A slow sigh, and an ear that hangs.
            breath = wave(4.6)
            nod = 0.018 * wave(4.6) + 0.006 * wave(0.42) * max(0, wave(9.2))
            ear = 0.05 * wave(4.6, 0.12) - 0.09 * flick
        case .winking:
            nod = 0.028 * wave(2.4)
            arm = 0.08 * wave(1.2)
            ear = -0.17 * flick - 0.03 * wave(2.4, 0.1)
        case .welcoming:
            // He breathes and wags; every few seconds he laughs aloud and waves with both paws, and his feet kick.
            let bout = max(0, wave(5.2)), giggle = wave(0.30) * bout
            nod = 0.024 * wave(2.6) + 0.012 * giggle
            laugh = 0.25 + 0.75 * bout * (0.5 + 0.5 * wave(0.30))
            arm = 0.05 * wave(2.6, 0.2) + 0.24 * bout * wave(0.55)
            paw = 0.04 * wave(2.6, 0.45) - 0.18 * bout * wave(0.55, 0.12)
            foot = 0.05 * wave(1.9) + 0.13 * bout * wave(0.42)
            ear = -0.17 * flick - 0.03 * wave(2.6, 0.1)
        }
        tail = mood == .welcoming ? 0.11 * wave(1.25) : 0.12 * wave(1.5)
    }
}

enum FoxMesh {
    static let columns = 30, rows = 24

    static func smooth(_ low: CGFloat, _ high: CGFloat, _ value: CGFloat) -> CGFloat {
        let share = min(1, max(0, (value - low) / (high - low)))
        return share * share * (3 - 2 * share)
    }
    private static func turned(_ point: CGPoint, about pivot: CGPoint, by angle: CGFloat) -> CGPoint {
        let x = point.x - pivot.x, y = point.y - pivot.y
        return CGPoint(x: pivot.x + x * cos(angle) - y * sin(angle), y: pivot.y + x * sin(angle) + y * cos(angle))
    }

    /// Where one point of the painting goes. Limbs first, then the head carries them, and the foot never moves.
    static func bend(_ point: CGPoint, _ rig: FoxRig, _ pose: FoxPose) -> CGPoint {
        var place = point
        for part in rig.parts {
            let far = hypot((point.x - part.middle.x) / part.reach.width, (point.y - part.middle.y) / part.reach.height), hold = 1 - smooth(0.55, 1.45, far)
            guard hold > 0 else { continue }
            switch part.limb {
            case .ear: place = turned(place, about: part.pivot, by: pose.ear * hold)
            case .tuft: place = turned(place, about: part.pivot, by: pose.tuft * hold)
            case .arm: place = turned(place, about: part.pivot, by: pose.arm * hold)
            case .paw: place = turned(place, about: part.pivot, by: pose.paw * hold)
            case .foot: place = turned(place, about: part.pivot, by: pose.foot * hold)
            case .tail: place = turned(place, about: part.pivot, by: pose.tail * hold)
            case .mouth: place.y = part.middle.y + (place.y - part.middle.y) * (1 + 0.10 * pose.laugh * hold)
            }
        }
        for eye in rig.eyes where pose.blink > 0 {
            // The lids meet a little below the middle of the eye.
            let across = (point.x - eye.middle.x) / eye.reach.width, down = (point.y - eye.middle.y) / eye.reach.height
            let hold = (1 - smooth(0.75, 1.35, abs(across))) * (1 - smooth(0.80, 1.80, abs(down))), line = eye.middle.y + eye.reach.height * 0.25
            place.y += (line - place.y) * 0.86 * pose.blink * hold
        }
        let head = smooth(rig.neck.y + 12, rig.neck.y - 42, point.y)
        if head > 0 { place = turned(place, about: rig.neck, by: pose.nod * head) }
        place.y -= pose.breath * 1.3 * head
        place.x += (point.x - rig.neck.x) * 0.012 * pose.breath * exp(-pow((point.y - rig.neck.y - 14) / 26, 2))
        let free = smooth(rig.base, rig.base - 24, point.y)
        return CGPoint(x: point.x + (place.x - point.x) * free, y: point.y + (place.y - point.y) * free)
    }

    /// The net at rest, row by row from the bottom, in the order SpriteKit wants.
    static func net(_ size: CGSize) -> [CGPoint] {
        (0...rows).flatMap { row in (0...columns).map { CGPoint(x: size.width * CGFloat($0) / CGFloat(columns), y: size.height * (1 - CGFloat(row) / CGFloat(rows))) } }
    }
}

/// He crouches, throws himself up, falls back under his own weight and is squeezed as he lands, twice.
struct FoxHop: Equatable {
    static let weight: CGFloat = 620, power: CGFloat = 205
    private(set) var height: CGFloat = 0, stretch: CGFloat = 0
    private var speed: CGFloat = 0, spring: CGFloat = 0, crouch: CGFloat = 0, bounces = 0
    var isResting: Bool { bounces == 0 && crouch == 0 && height == 0 && abs(stretch) < 0.004 && abs(spring) < 0.05 }

    mutating func start() { if bounces == 0, crouch == 0 { crouch = 0.16; bounces = 2 } }

    mutating func advance(_ step: CGFloat) {
        guard step > 0 else { return }
        var pull: CGFloat = 0
        if crouch > 0 {
            crouch = max(0, crouch - step)
            pull = -0.11
            if crouch == 0 { speed = Self.power }
        } else if height > 0 || speed > 0 {
            speed -= Self.weight * step
            height += speed * step
            pull = min(0.07, max(-0.02, speed / 2_600))
            if height <= 0 {
                height = 0
                bounces -= 1
                spring -= 1.7 * min(1, -speed / Self.power)
                speed = bounces > 0 ? -speed * 0.52 : 0
            }
        }
        // Flesh and fur: a damped spring round what the leap asks for.
        spring += ((pull - stretch) * 240 - spring * 15) * step
        stretch = min(0.14, max(-0.16, stretch + spring * step))
    }
}

@MainActor
final class FoxScene: SKScene {
    private let body = SKSpriteNode()
    private var rig = FoxRig.three
    private var rest: [CGPoint] = []
    private var source: [SIMD2<Float>] = []
    private var began: TimeInterval?
    /// A leap for joy: it is a throw, so weight brings him down again and the landing squeezes him.
    private var hop = FoxHop()
    private var unit: CGFloat = 1, last: TimeInterval?, nextHop: CGFloat = 7

    override func didMove(to view: SKView) { backgroundColor = .clear; view.stayDecoration() }

    func show(_ next: FoxRig, unit: CGFloat) {
        scaleMode = .resizeFill
        backgroundColor = .clear
        self.unit = unit
        size = CGSize(width: (next.size.width + next.margin * 2) * unit, height: (next.size.height + next.margin * 2) * unit)
        if body.parent == nil { addChild(body) }
        if rig != next || rest.isEmpty {
            rig = next
            rest = FoxMesh.net(next.size)
            source = rest.map { share($0) }
            body.texture = SKTexture(imageNamed: next.art)
        }
        body.anchorPoint = CGPoint(x: 0.5, y: 0)
        body.size = CGSize(width: next.size.width * unit, height: next.size.height * unit)
        stand()
        pose(at: 0)
    }

    func leap() { hop.start() }

    private func stand() {
        body.position = CGPoint(x: size.width / 2, y: (rig.margin + hop.height) * unit)
        body.xScale = 1 - hop.stretch * 0.7
        body.yScale = 1 + hop.stretch
    }

    private func share(_ point: CGPoint) -> SIMD2<Float> { SIMD2(Float(point.x / rig.size.width), Float(1 - point.y / rig.size.height)) }

    private func pose(at time: CGFloat) {
        let pose = FoxPose(rig.mood, at: time)
        body.warpGeometry = SKWarpGeometryGrid(columns: FoxMesh.columns, rows: FoxMesh.rows, sourcePositions: source, destinationPositions: rest.map { share(FoxMesh.bend($0, rig, pose)) })
    }

    override func update(_ currentTime: TimeInterval) {
        let start = began ?? currentTime
        began = start
        guard !rest.isEmpty else { return }
        if rig.mood == .welcoming {
            hop.advance(CGFloat(min(0.05, max(0, currentTime - (last ?? currentTime)))))
            last = currentTime
            if CGFloat(currentTime - start) > nextHop { nextHop = CGFloat(currentTime - start) + 11; hop.start() }
            stand()
        }
        pose(at: CGFloat((currentTime - start).truncatingRemainder(dividingBy: 3_600)))
    }
}

/// The fox at his place on a panel. With calm motion he is the still painting.
struct LivingFox: View {
    let rig: FoxRig
    let unit: CGFloat
    let isCalm: Bool
    /// Changes with every greeting; he leaps.
    var greets = 0
    @AppStorage(PowerSaving.key) private var saving = false
    @State private var scene = FoxScene(size: CGSize(width: 200, height: 200))

    var body: some View {
        let width = rig.size.width * unit, height = rig.size.height * unit, edge = rig.margin * 2 * unit
        Group {
            if isCalm {
                Image(rig.art).resizable().frame(width: width, height: height)
            } else {
                SpriteView(scene: scene, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(saving), options: [.allowsTransparency, .ignoresSiblingOrder])
                    .frame(width: width + edge, height: height + edge)
                    .onAppear { scene.show(rig, unit: unit) }
                    .onChange(of: unit) { _, next in scene.show(rig, unit: next) }
                    .onChange(of: greets) { _, _ in scene.leap() }
            }
        }
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(rig.name)
        .accessibilityAddTraits(.isImage)
    }
}

// MARK: The flying stars

/// Where the golden stars live on the winning panel, in its own units.
struct StarSlot: Equatable {
    let place: CGPoint
    let side: CGFloat
    let art: String
    var isTurned = false

    static let all = [StarSlot(place: CGPoint(x: 148.6, y: 75.8), side: 106, art: "ResultStarSide"),
                      StarSlot(place: CGPoint(x: 238.7, y: 55.3), side: 106, art: "ResultStarTop"),
                      StarSlot(place: CGPoint(x: 329.2, y: 74.3), side: 106, art: "ResultStarSide", isTurned: true)]
}

/// One star's whole flight as a function of time: up from the fox in an arc towards the player, spinning, then down
/// hard into its socket, a jelly squash, and a gentle float with a gleam that runs across it.
struct StarFlight: Equatable {
    static let time: CGFloat = 0.58
    var x: CGFloat = 0, y: CGFloat = 0, scale: CGFloat = 0, turn: CGFloat = 0, flip: CGFloat = 1, stretch: CGFloat = 0
    /// From 0 to 1 while the gleam crosses the star.
    var gleam: CGFloat?

    init(_ slot: StarSlot, index: Int, at time: CGFloat) {
        let share = min(1, max(0, time / Self.time)), side: CGFloat = slot.isTurned ? 1 : index == 1 ? 0.001 : -1
        if share < 1 {
            let along = pow(share, 1.35), from = CGPoint(x: 239, y: 262), over = CGPoint(x: slot.place.x + side * 74, y: -78), back = 1 - along
            x = back * back * from.x + 2 * back * along * over.x + along * along * slot.place.x
            y = back * back * from.y + 2 * back * along * over.y + along * along * slot.place.y
            let near = min(1, share / 0.68), down = max(0, (share - 0.68) / 0.32)
            scale = share < 0.68 ? 0.12 + 1.83 * near * near * (3 - 2 * near) : 1.95 - 0.95 * down * down
            turn = (index == 2 ? 1 : -1) * 4.2 * pow(1 - share, 1.4)
            flip = cos(pow(1 - share, 1.2) * 3 * .pi)
        } else {
            let rest = time - Self.time, settled = min(1, rest / 1.2), phase = CGFloat(index) * 0.21
            x = slot.place.x
            y = slot.place.y - 1.9 * sin((rest / 2.8 + phase) * 2 * .pi) * settled
            stretch = 0.24 * exp(-6.5 * rest) * sin(25 * rest)
            scale = 1 + 0.018 * sin((rest / 2.8 + phase + 0.25) * 2 * .pi) * settled
            turn = 0.040 * sin((rest / 3.6 + phase) * 2 * .pi) * settled
            let into = (rest - 0.55 - CGFloat(index) * 0.32).truncatingRemainder(dividingBy: 3.4) / 0.62
            gleam = into >= 0 && into <= 1 ? into : nil
        }
    }
}

/// Draws the stars, their trail of sparks, the flash and ring of the landing, and the golden halo behind them.
@MainActor
final class StarStage: SKScene {
    private struct Star { let node: SKNode; let picture: SKSpriteNode; let gleam: SKSpriteNode; let halo: SKSpriteNode; let index: Int; var clock: CGFloat; var hasLanded = false }
    private let debris = DebrisField()
    private var stars: [Star] = []
    private var unit: CGFloat = 0.8
    private var origin = CGPoint.zero
    private var last: TimeInterval?
    private var isBuilt = false

    override func didMove(to view: SKView) { backgroundColor = .clear; view.stayDecoration() }

    func fit(_ size: CGSize, unit: CGFloat, origin: CGPoint) {
        scaleMode = .resizeFill
        backgroundColor = .clear
        self.size = size
        self.unit = unit
        self.origin = CGPoint(x: origin.x, y: size.height - origin.y)
        debris.setBounds(CGRect(x: -40, y: -40, width: size.width + 80, height: size.height + 80), cell: size.width / 9)
        guard !isBuilt else { return }
        isBuilt = true
        DebrisField.prepare()
        debris.layer.zPosition = 30
        addChild(debris.layer)
    }

    var count: Int { stars.count }
    private func place(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: origin.x + x * unit, y: origin.y - y * unit) }

    func launch(_ index: Int) {
        guard isBuilt, StarSlot.all.indices.contains(index), !stars.contains(where: { $0.index == index }) else { return }
        let slot = StarSlot.all[index], side = slot.side * unit, texture = SKTexture(imageNamed: slot.art), node = SKNode()
        let halo = SKSpriteNode(texture: SKTexture(imageNamed: "FXRays"))
        halo.size = CGSize(width: side * 2.1, height: side * 2.1)
        halo.color = UIColor(red: 1, green: 0.80, blue: 0.30, alpha: 1)
        halo.colorBlendFactor = 0.9
        halo.blendMode = .add
        halo.alpha = 0
        halo.zPosition = -2
        halo.position = place(slot.place.x, slot.place.y)
        halo.run(.repeatForever(.rotate(byAngle: index == 1 ? -.pi : .pi, duration: 13)))
        let picture = SKSpriteNode(texture: texture)
        picture.size = CGSize(width: side, height: side)
        picture.xScale = slot.isTurned ? -1 : 1
        // The gleam is a soft bar of light that only shows on the star itself.
        let crop = SKCropNode(), mask = SKSpriteNode(texture: texture), gleam = SKSpriteNode(texture: SKTexture(imageNamed: "FXGlow"))
        mask.size = picture.size
        mask.xScale = picture.xScale
        crop.maskNode = mask
        crop.zPosition = 1
        gleam.size = CGSize(width: side * 0.55, height: side * 2.4)
        gleam.zRotation = -0.45
        gleam.blendMode = .add
        gleam.alpha = 0
        crop.addChild(gleam)
        node.addChild(picture)
        node.addChild(crop)
        node.zPosition = index == 1 ? 12 : CGFloat(8 + index)
        node.isHidden = true
        addChild(halo)
        addChild(node)
        stars.append(Star(node: node, picture: picture, gleam: gleam, halo: halo, index: index, clock: 0))
    }

    /// Every star hops, one after the other: the last word of a perfect win.
    func applaud() {
        for star in stars {
            let hop = SKAction.sequence([.wait(forDuration: Double(star.index) * 0.11), .moveBy(x: 0, y: 13 * unit, duration: 0.15), .moveBy(x: 0, y: -13 * unit, duration: 0.17)])
            star.picture.run(hop)
            debris.burst(.star, at: place(StarSlot.all[star.index].place.x, StarSlot.all[star.index].place.y), count: 5, speed: 6...14, size: 0.24...0.44, lift: 4, delay: Double(star.index) * 0.11)
        }
    }

    private func land(_ star: Star) {
        let slot = StarSlot.all[star.index], spot = place(slot.place.x, slot.place.y), side = slot.side * unit
        func light(_ art: String, _ from: CGFloat, _ to: CGFloat, _ time: Double, _ tint: UIColor) {
            let node = SKSpriteNode(texture: SKTexture(imageNamed: art))
            node.size = CGSize(width: side, height: side)
            node.color = tint
            node.colorBlendFactor = 0.8
            node.blendMode = .add
            node.position = spot
            node.zPosition = 20
            node.setScale(from)
            let grow = SKAction.scale(to: to, duration: time)
            grow.timingMode = .easeOut
            node.run(.sequence([.group([grow, .fadeOut(withDuration: time)]), .removeFromParent()]))
            addChild(node)
        }
        light("FXGlow", 0.8, 3.2, 0.34, .white)
        light("FXRing", 0.4, 2.5, 0.46, UIColor(red: 1, green: 0.86, blue: 0.46, alpha: 1))
        debris.burst(.spark, at: spot, count: 34, speed: 9...26, size: 0.4...0.9, tint: BoardVFX.gold)
        debris.burst(.star, at: spot, count: 8, speed: 7...16, size: 0.26...0.5, lift: 3)
        debris.burst(.magic, at: spot, count: 1, speed: 0.5...2, size: 0.8...1.1)
        star.halo.run(.fadeAlpha(to: 0.55, duration: 0.4))
    }

    override func update(_ currentTime: TimeInterval) {
        defer { last = currentTime }
        guard isBuilt, let last else { return }
        let step = min(0.05, max(0, currentTime - last))
        for index in stars.indices {
            stars[index].clock += CGFloat(step)
            let star = stars[index], slot = StarSlot.all[star.index], flight = StarFlight(slot, index: star.index, at: star.clock)
            star.node.isHidden = false
            star.node.position = place(flight.x, flight.y)
            star.node.zRotation = -flight.turn
            star.node.xScale = flight.scale * flight.flip * (1 + flight.stretch)
            star.node.yScale = flight.scale * (1 - flight.stretch)
            star.gleam.alpha = flight.gleam == nil ? 0 : 0.85
            star.gleam.position.x = ((flight.gleam ?? 0) * 2 - 1) * slot.side * 0.78 * unit
            if star.clock < StarFlight.time {
                debris.burst(.spark, at: star.node.position, count: 3, speed: 1...5, size: 0.3...0.7, tint: BoardVFX.gold)
                debris.burst(.dust, at: star.node.position, count: 1, speed: 0...2, size: 0.4...0.8, spread: 0.3, tint: BoardVFX.gold)
            } else if !star.hasLanded {
                stars[index].hasLanded = true
                land(star)
            }
        }
        debris.advance(step)
    }
}
