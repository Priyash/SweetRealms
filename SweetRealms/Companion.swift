import SpriteKit
import SwiftUI

/// Who walks with the player. Every realm has its own friend.
enum CompanionCharacter: String, CaseIterable {
    case spark, dragon, pair

    static func forRealm(_ realm: AtlasRealm) -> CompanionCharacter {
        switch realm {
        case .emerald: return .spark
        case .crystal: return .dragon
        case .celestial: return .pair
        }
    }

    var artName: String {
        switch self {
        case .spark: return "Spark"
        case .dragon: return "CompanionDragon"
        case .pair: return "CompanionPair"
        }
    }

    var name: String {
        switch self {
        case .spark: return "Spark"
        case .dragon: return "Pip"
        case .pair: return "Spark and Nova"
        }
    }

    /// Painted eyes in unit coordinates (origin bottom left), with their size and the lid colour.
    struct Eye { let x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, tilt: CGFloat; var lid: UIColor? }
    var eyes: [Eye] {
        switch self {
        case .spark: return [Eye(x: 0.543, y: 0.630, width: 0.205, height: 0.175, tilt: 0.05), Eye(x: 0.768, y: 0.690, width: 0.125, height: 0.160, tilt: 0.10)]
        case .dragon: return [Eye(x: 0.376, y: 0.703, width: 0.142, height: 0.158, tilt: 0.02), Eye(x: 0.628, y: 0.724, width: 0.142, height: 0.158, tilt: 0.02)]
        case .pair:
            let fleece = UIColor(red: 0.98, green: 0.93, blue: 0.95, alpha: 1)
            return [Eye(x: 0.382, y: 0.660, width: 0.130, height: 0.135, tilt: 0.02), Eye(x: 0.543, y: 0.690, width: 0.100, height: 0.125, tilt: 0.10),
                    Eye(x: 0.608, y: 0.508, width: 0.085, height: 0.100, tilt: 0.05, lid: fleece), Eye(x: 0.738, y: 0.496, width: 0.090, height: 0.100, tilt: 0.05, lid: fleece)]
        }
    }
    var lidColor: UIColor {
        switch self {
        case .spark, .pair: return UIColor(red: 1, green: 0.76, blue: 0.46, alpha: 1)
        case .dragon: return UIColor(red: 0.72, green: 0.54, blue: 0.86, alpha: 1)
        }
    }
    /// What can turn by itself: an ear, a paw, a tail. It hinges at `pivot`, reaches to `tip`, and `width` is half its breadth
    /// as a share of its length.
    struct Joint {
        enum Kind { case ear, paw, tail, wing }
        let kind: Kind, pivot: CGPoint, tip: CGPoint, width: CGFloat
        init(_ kind: Kind, _ px: CGFloat, _ py: CGFloat, _ tx: CGFloat, _ ty: CGFloat, _ width: CGFloat) { self.kind = kind; pivot = CGPoint(x: px, y: py); tip = CGPoint(x: tx, y: ty); self.width = width }
    }
    var joints: [Joint] {
        switch self {
        case .spark: return [Joint(.ear, 0.37, 0.70, 0.15, 0.91, 0.42), Joint(.ear, 0.33, 0.60, 0.03, 0.72, 0.30), Joint(.ear, 0.69, 0.83, 0.67, 0.95, 0.45), Joint(.paw, 0.75, 0.41, 0.97, 0.57, 0.34), Joint(.wing, 0.36, 0.36, 0.02, 0.50, 0.34), Joint(.wing, 0.36, 0.30, 0.07, 0.20, 0.30)]
        case .dragon: return [Joint(.tail, 0.27, 0.22, 0.03, 0.19, 0.55), Joint(.wing, 0.30, 0.56, 0.05, 0.90, 0.36), Joint(.wing, 0.70, 0.56, 0.96, 0.88, 0.36), Joint(.wing, 0.30, 0.47, 0.13, 0.33, 0.50), Joint(.wing, 0.70, 0.47, 0.84, 0.33, 0.50)]
        case .pair: return [Joint(.ear, 0.24, 0.76, 0.10, 0.90, 0.46), Joint(.ear, 0.25, 0.63, 0.03, 0.68, 0.34), Joint(.ear, 0.545, 0.85, 0.52, 0.99, 0.42), Joint(.ear, 0.675, 0.64, 0.765, 0.81, 0.34), Joint(.ear, 0.80, 0.62, 0.93, 0.80, 0.34),
                            Joint(.wing, 0.31, 0.39, 0.02, 0.54, 0.38), Joint(.wing, 0.85, 0.40, 0.98, 0.58, 0.40), Joint(.tail, 0.27, 0.22, 0.16, 0.16, 0.45)]
        }
    }
    /// Vertical band of the wings, and where the head begins.
    var wingBand: ClosedRange<CGFloat> { self == .dragon ? 0.32...0.92 : 0.18...0.62 }
    var neck: CGFloat { self == .dragon ? 0.52 : 0.46 }
}

enum CompanionEmotion: Equatable {
    case idle, happy, cheer, surprised, worried, sleepy
}

/// A single painting brought to life by bending it: breathing, head tilts, wing
/// beats, hops and blinks all come from one small deformation grid.
@MainActor
final class CompanionNode: SKNode {
    static let columns = 16, rows = 16
    private static let rest: [SIMD2<Float>] = (0...rows).flatMap { row in
        (0...columns).map { SIMD2(Float($0) / Float(columns), Float(row) / Float(rows)) }
    }

    let character: CompanionCharacter
    private let body: SKSpriteNode
    private var lids: [SKSpriteNode] = []
    private let height: CGFloat
    private(set) var emotion: CompanionEmotion = .idle
    private var emotionEnds: TimeInterval = 0
    private var clock: TimeInterval = 0
    private var nextBlink: TimeInterval = 1.2
    private var lastTouched: TimeInterval = 0
    private var hop: CGFloat = 0
    private var pose = Pose()
    private lazy var turns = [CGFloat](repeating: 0, count: character.joints.count)
    /// The home and atlas companions doze off when nobody plays; the board one stays alert.
    var canSleep = true
    var isAnimated = true

    struct Pose {
        var breath: CGFloat = 0, tilt: CGFloat = 0, flap: CGFloat = 0, squash: CGFloat = 0, lean: CGFloat = 0
    }

    init(_ character: CompanionCharacter, height: CGFloat) {
        self.character = character
        self.height = height
        let texture = RealmArt.texture(character.artName)
        body = SKSpriteNode(texture: texture)
        super.init()
        let ratio = texture.size().width / max(1, texture.size().height)
        body.size = CGSize(width: height * ratio, height: height)
        body.anchorPoint = CGPoint(x: 0.5, y: 0)
        body.name = "companion.body"
        addChild(body)
        for eye in character.eyes {
            let lid = SKSpriteNode(texture: RealmArt.texture("CompanionLid"))
            lid.size = CGSize(width: body.size.width * eye.width, height: height * eye.height)
            lid.color = eye.lid ?? character.lidColor
            lid.colorBlendFactor = 1
            lid.zRotation = eye.tilt
            lid.zPosition = 0.1
            lid.isHidden = true
            body.addChild(lid)
            lids.append(lid)
        }
        apply(Pose())
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("CompanionNode is built in code") }

    /// Plays a feeling, then drifts back to idle.
    func feel(_ newEmotion: CompanionEmotion, for duration: TimeInterval = 1.8) {
        lastTouched = clock
        emotion = newEmotion
        emotionEnds = clock + duration
        guard isAnimated else { return }
        switch newEmotion {
        case .cheer: sprinkle("FXSpark", tint: UIColor(red: 1, green: 0.84, blue: 0.40, alpha: 1), count: 12)
        case .happy: sprinkle("CurrencyHeart", tint: nil, count: 4)
        case .surprised: sprinkle("FXSpark", tint: UIColor(red: 0.62, green: 0.90, blue: 1, alpha: 1), count: 8)
        case .idle, .worried, .sleepy: break
        }
    }

    func tick(_ time: TimeInterval) {
        clock = time
        guard isAnimated else { return }
        if emotion != .idle && emotion != .sleepy && time > emotionEnds { emotion = .idle }
        if canSleep && emotion == .idle && lastTouched > 0 && time - lastTouched > 26 { emotion = .sleepy }
        if lastTouched == 0 { lastTouched = time }
        let t = CGFloat(time.truncatingRemainder(dividingBy: 6_283))
        var target = Pose()
        var bounce: CGFloat = 0
        switch emotion {
        case .idle:
            target = Pose(breath: sin(t * 2.0), tilt: 0.055 * sin(t * 0.7) + 0.02 * sin(t * 1.9), flap: 0.35 + 0.35 * sin(t * 3.2), squash: 0, lean: 0.02 * sin(t * 0.5))
        case .happy:
            target = Pose(breath: sin(t * 4), tilt: 0.11 * sin(t * 5), flap: 0.5 + 0.5 * sin(t * 13), squash: 0.03 * sin(t * 10), lean: 0.05 * sin(t * 5))
            bounce = abs(sin(t * 5)) * 0.05
        case .cheer:
            let beat = abs(sin(t * 6.4))
            target = Pose(breath: 0.6, tilt: 0.09 * sin(t * 6.4), flap: 0.5 + 0.5 * sin(t * 24), squash: 0.13 * (beat - 0.35), lean: 0.07 * sin(t * 6.4))
            bounce = beat * 0.20
        case .surprised:
            target = Pose(breath: 1, tilt: -0.05, flap: 1, squash: 0.09, lean: 0)
            bounce = 0.05
        case .worried:
            target = Pose(breath: sin(t * 5), tilt: -0.07 + 0.012 * sin(t * 26), flap: 0.05, squash: -0.05, lean: 0.012 * sin(t * 22))
        case .sleepy:
            target = Pose(breath: 1.7 * sin(t * 1.1), tilt: -0.10 + 0.03 * sin(t * 1.1), flap: 0, squash: -0.03, lean: 0)
        }
        // Critically damped follow, so one feeling melts into the next.
        let follow: CGFloat = emotion == .cheer || emotion == .happy ? 0.45 : 0.16
        pose.breath += (target.breath - pose.breath) * follow
        pose.tilt += (target.tilt - pose.tilt) * follow
        pose.flap += (target.flap - pose.flap) * 0.6
        pose.squash += (target.squash - pose.squash) * follow
        pose.lean += (target.lean - pose.lean) * follow
        hop += (bounce - hop) * 0.5
        for (index, joint) in character.joints.enumerated() {
            let aim = Self.turn(of: joint, index: index, feeling: emotion, at: t) - pose.tilt * 0.5
            turns[index] += (aim - turns[index]) * (joint.kind == .tail ? 0.14 : 0.30)
        }
        body.position.y = hop * height
        apply(pose)
        updateLids(time)
    }

    /// How far a joint is turned: a slow sway, now and then a quick double flick of an ear, and what the feeling adds.
    nonisolated static func turn(of joint: CompanionCharacter.Joint, index: Int, feeling: CompanionEmotion, at t: CGFloat) -> CGFloat {
        let up: CGFloat = joint.tip.x < joint.pivot.x ? -1 : 1, i = CGFloat(index)
        let into = (t + i * 1.7).truncatingRemainder(dividingBy: 4.3 + i * 0.6), flick = into < 0.55 ? sin(into / 0.55 * 4 * .pi) * (1 - into / 0.55) : 0
        switch joint.kind {
        case .ear:
            let mood: CGFloat
            switch feeling {
            case .happy: mood = 0.09 * sin(t * 8 + i)
            case .cheer: mood = 0.12 * sin(t * 12.8 + i * 0.6)
            case .surprised: mood = up * 0.10
            case .worried: mood = up * -0.17 + 0.02 * sin(t * 25)
            case .sleepy: mood = up * -0.12
            case .idle: mood = 0.15 * flick
            }
            return 0.030 * sin(t * 1.4 + i * 0.8) + mood
        case .paw:
            return feeling == .happy || feeling == .cheer ? 0.05 + 0.17 * sin(t * 9) : feeling == .sleepy || feeling == .worried ? -0.10 : 0.055 * sin(t * 1.9) + 0.10 * flick
        case .tail:
            return feeling == .happy || feeling == .cheer ? 0.15 * sin(t * 7.5) : 0.085 * sin(t * 1.6) + 0.03 * sin(t * 3.9)
        case .wing:
            return up * (feeling == .cheer ? 0.13 * sin(t * 24) : feeling == .happy ? 0.11 * sin(t * 13) : feeling == .sleepy ? -0.05 : 0.055 * sin(t * 3.2 - 0.5) + 0.02 * sin(t * 1.1 + i))
        }
    }

    /// Turns whatever hinges at a joint, and leaves the rest of the painting where it is.
    nonisolated static func stir(_ point: CGPoint, joints: [CompanionCharacter.Joint], turns: [CGFloat]) -> CGPoint {
        func smooth(_ a: CGFloat, _ b: CGFloat, _ x: CGFloat) -> CGFloat { let t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t) }
        var move = CGPoint.zero
        for (joint, angle) in zip(joints, turns) {
            let ax = joint.tip.x - joint.pivot.x, ay = joint.tip.y - joint.pivot.y, length = hypot(ax, ay), x = point.x - joint.pivot.x, y = point.y - joint.pivot.y
            let along = (x * ax + y * ay) / (length * length), beside = abs(x * ay - y * ax) / (length * length)
            let hold = smooth(0, 0.85, along) * (1 - smooth(joint.width, joint.width * 2.2, beside)) * (1 - smooth(1.25, 1.9, along))
            guard hold > 0 else { continue }
            let turned = angle * hold
            move.x += x * cos(turned) - y * sin(turned) - x
            move.y += x * sin(turned) + y * cos(turned) - y
        }
        return CGPoint(x: point.x + move.x, y: point.y + move.y)
    }

    /// Bends one point of the painting. Pure, so the shape can be tested.
    nonisolated static func bend(_ u: CGFloat, _ v: CGFloat, pose: Pose, neck: CGFloat, wings: ClosedRange<CGFloat>) -> CGPoint {
        func smooth(_ a: CGFloat, _ b: CGFloat, _ x: CGFloat) -> CGFloat { let t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t) }
        var x = u - 0.5, y = v
        let chest = exp(-pow((v - 0.30) / 0.18, 2))
        x *= 1 + pose.breath * 0.022 * chest
        y += pose.breath * 0.010 * smooth(0.1, 0.5, v)
        let wing = smooth(0.24, 0.46, abs(x)) * smooth(wings.lowerBound - 0.1, wings.lowerBound + 0.08, v) * (1 - smooth(wings.upperBound - 0.06, wings.upperBound + 0.06, v))
        x -= (x < 0 ? -1 : 1) * wing * pose.flap * 0.075
        y += wing * pose.flap * 0.035
        let head = smooth(neck - 0.10, neck + 0.12, v), angle = pose.tilt * head
        if head > 0 {
            let dy = y - neck, turnedX = x * cos(angle) - dy * sin(angle), turnedY = neck + x * sin(angle) + dy * cos(angle)
            x = turnedX
            y = turnedY
        }
        x += pose.lean * v * v
        x *= 1 - pose.squash * 0.5
        y *= 1 + pose.squash
        return CGPoint(x: x + 0.5, y: y)
    }

    private func apply(_ pose: Pose) {
        let joints = character.joints
        let moved = Self.rest.map { point -> SIMD2<Float> in
            let stirred = Self.stir(CGPoint(x: CGFloat(point.x), y: CGFloat(point.y)), joints: joints, turns: turns)
            let bent = Self.bend(stirred.x, stirred.y, pose: pose, neck: character.neck, wings: character.wingBand)
            return SIMD2(Float(bent.x), Float(bent.y))
        }
        body.warpGeometry = SKWarpGeometryGrid(columns: Self.columns, rows: Self.rows, sourcePositions: Self.rest, destinationPositions: moved)
        for (lid, eye) in zip(lids, character.eyes) {
            let place = Self.bend(eye.x, eye.y, pose: pose, neck: character.neck, wings: character.wingBand)
            lid.position = CGPoint(x: (place.x - 0.5) * body.size.width, y: place.y * height)
            lid.zRotation = eye.tilt + pose.tilt
        }
    }

    private func updateLids(_ time: TimeInterval) {
        let closed: Bool
        switch emotion {
        case .sleepy: closed = true
        case .happy: closed = sin(time * 5) > -0.2
        case .surprised: closed = false
        case .idle, .cheer, .worried:
            if time >= nextBlink + 0.13 {
                // Every few blinks is a quick double, which reads as attention.
                nextBlink = time + (Int.random(in: 0..<4) == 0 ? 0.16 : Double.random(in: 1.8...4.6))
            }
            closed = time >= nextBlink
        }
        for lid in lids where lid.isHidden == closed { lid.isHidden = !closed }
    }

    private func sprinkle(_ asset: String, tint: UIColor?, count: Int) {
        guard childNode(withName: "companion.sprinkle") == nil else { return }
        let cloud = SKNode()
        cloud.name = "companion.sprinkle"
        addChild(cloud)
        for index in 0..<count {
            let bit = SKSpriteNode(texture: RealmArt.texture(asset))
            let side = height * CGFloat.random(in: 0.10...0.17)
            bit.size = CGSize(width: side, height: side)
            if let tint { bit.color = tint; bit.colorBlendFactor = 1; bit.blendMode = .add }
            let angle = CGFloat(index) / CGFloat(count) * .pi * 1.3 - 0.15 * .pi
            bit.position = CGPoint(x: 0, y: height * 0.55)
            bit.zPosition = 1
            bit.setScale(0.2)
            let reach = height * CGFloat.random(in: 0.55...0.85), drift = SKAction.moveBy(x: cos(angle) * reach, y: sin(angle) * reach * 0.8, duration: 0.7)
            drift.timingMode = .easeOut
            bit.run(.sequence([.wait(forDuration: Double(index) * 0.03), .group([drift, .scale(to: 1, duration: 0.25), .rotate(byAngle: 0.6, duration: 0.7)]),
                               .fadeOut(withDuration: 0.3), .removeFromParent()]))
            cloud.addChild(bit)
        }
        cloud.run(.sequence([.wait(forDuration: 1.8), .removeFromParent()]))
    }
}

@MainActor
final class CompanionScene: SKScene {
    private var companion: CompanionNode?
    private var character: CompanionCharacter = .spark
    var canSleep = true

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        view.allowsTransparency = true
        rebuild()
    }

    override func didChangeSize(_ oldSize: CGSize) { rebuild() }

    func show(_ newCharacter: CompanionCharacter) {
        guard newCharacter != character || companion == nil else { return }
        character = newCharacter
        rebuild()
    }

    func feel(_ emotion: CompanionEmotion, for duration: TimeInterval = 1.8) { companion?.feel(emotion, for: duration) }

    private func rebuild() {
        guard size.height > 0 else { return }
        companion?.removeFromParent()
        let node = CompanionNode(character, height: size.height * 0.78)
        node.canSleep = canSleep
        node.isAnimated = !UIAccessibility.isReduceMotionEnabled && !ProcessInfo.processInfo.arguments.contains("--uitesting")
        node.position = CGPoint(x: size.width / 2, y: size.height * 0.03)
        addChild(node)
        companion = node
    }

    override func update(_ currentTime: TimeInterval) { companion?.tick(currentTime) }
}

/// A companion anywhere in the interface. Tap it for a reaction.
struct CompanionView: View {
    let character: CompanionCharacter
    var mood: CompanionEmotion = .idle
    /// Changes whenever the same mood should play again.
    var moment = 0
    var canSleep = true
    /// Fixed frame rate for small portraits; nil follows the scenery.
    var frameRate: Int?

    @AppStorage(PowerSaving.key) private var savesPower = false
    @State private var scene = CompanionScene(size: CGSize(width: 120, height: 120))
    @State private var taps = 0

    var body: some View {
        SpriteView(scene: scene, preferredFramesPerSecond: frameRate ?? PowerSaving.sceneryFrameRate(savesPower), options: [.allowsTransparency, .ignoresSiblingOrder])
            .contentShape(Rectangle())
            .onTapGesture {
                taps += 1
                scene.feel([.happy, .surprised, .cheer][taps % 3])
                GameHaptics.impact(.light)
            }
            .onAppear {
                scene.scaleMode = .resizeFill
                scene.canSleep = canSleep
                scene.show(character)
                if mood != .idle { scene.feel(mood, for: 3) }
            }
            .onChange(of: character) { _, next in scene.show(next) }
            .onChange(of: moment) { _, _ in scene.feel(mood, for: mood == .worried ? 4 : 2.2) }
            .accessibilityElement()
            .accessibilityLabel(character.name)
            .accessibilityHint("Tap to say hello.")
    }
}
