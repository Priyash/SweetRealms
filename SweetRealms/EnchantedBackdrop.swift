#if canImport(CoreMotion)
import CoreMotion
#endif
import SpriteKit
import SwiftUI

/// Behind the board: the realm at dusk and out of focus, a garden around the edges, lens-round
/// lights that drift, slow shafts of light, fireflies, and a halo that answers big moves.
/// Three depth layers slide against each other as the phone tilts, and the leaves bend on a mesh.
@MainActor
final class EnchantedBackdropScene: SKScene {
    private var realm: AtlasRealm = .emerald
    private let stage = SKNode()
    private var halo: SKSpriteNode?
    /// The leaves bend on a mesh; the depth layers shift against each other as the phone tilts.
    private var garden: SKSpriteNode?
    private var depths: [(node: SKNode, depth: CGFloat)] = []
    private var breeze: TimeInterval = 0
    private var lastTime: TimeInterval?
    private var gust: CGFloat = 0
    private var tilt = CGPoint.zero
    #if canImport(CoreMotion)
    private let motion = CMMotionManager()
    #endif
    /// Centre and side of the board, in points from the bottom left.
    private var board = CGRect.zero

    private var motionEnabled: Bool { !UIAccessibility.isReduceMotionEnabled && !ProcessInfo.processInfo.arguments.contains("--uitesting") }
    private var lights: [UIColor] {
        switch realm {
        case .emerald: return [UIColor(red: 0.72, green: 1, blue: 0.76, alpha: 1), UIColor(red: 1, green: 0.86, blue: 0.50, alpha: 1), UIColor(red: 1, green: 0.66, blue: 0.88, alpha: 1)]
        case .crystal: return [UIColor(red: 0.82, green: 0.66, blue: 1, alpha: 1), UIColor(red: 1, green: 0.60, blue: 0.92, alpha: 1), UIColor(red: 0.60, green: 0.86, blue: 1, alpha: 1)]
        case .celestial: return [UIColor(red: 1, green: 0.86, blue: 0.54, alpha: 1), UIColor(red: 1, green: 0.68, blue: 0.82, alpha: 1), UIColor(red: 0.82, green: 0.74, blue: 1, alpha: 1)]
        }
    }

    override func didMove(to view: SKView) {
        scaleMode = .resizeFill
        backgroundColor = UIColor(red: 0.20, green: 0.12, blue: 0.38, alpha: 1)
        if stage.parent == nil { addChild(stage) }
        build()
    }

    override func didChangeSize(_ oldSize: CGSize) { if stage.parent != nil { build() } }

    func show(_ newRealm: AtlasRealm, board newBoard: CGRect) {
        guard newRealm != realm || newBoard != board else { return }
        realm = newRealm
        board = newBoard
        if stage.parent != nil { build() }
    }

    override func willMove(from view: SKView) {
        #if canImport(CoreMotion)
        motion.stopDeviceMotionUpdates()
        #endif
    }

    override func update(_ currentTime: TimeInterval) {
        let elapsed = min(1.0 / 15, lastTime.map { max(0, currentTime - $0) } ?? 0)
        lastTime = currentTime
        guard motionEnabled else { return }
        breeze += elapsed
        gust = max(0, gust - CGFloat(elapsed) * 0.8)
        bendGarden()
        var goal = CGPoint(x: sin(breeze * 0.31) * 0.35, y: cos(breeze * 0.23) * 0.35)
        #if canImport(CoreMotion)
        if let gravity = motion.deviceMotion?.gravity { goal = CGPoint(x: max(-1, min(1, gravity.x * 2)), y: max(-1, min(1, (gravity.y + 0.7) * 2))) }
        #endif
        tilt.x += (goal.x - tilt.x) * CGFloat(min(1, elapsed * 3))
        tilt.y += (goal.y - tilt.y) * CGFloat(min(1, elapsed * 3))
        for layer in depths { layer.node.position = CGPoint(x: -tilt.x * layer.depth, y: -tilt.y * layer.depth) }
    }

    private static let columns = 6, rows = 12
    private static let rest: [SIMD2<Float>] = (0...rows).flatMap { row in (0...columns).map { SIMD2(Float($0) / Float(columns), Float(row) / Float(rows)) } }

    /// A breeze runs up the stems: the outer edge is rooted, the tips reach furthest.
    private func bendGarden() {
        guard let garden else { return }
        let time = Float(breeze), force = 0.010 + Float(gust) * 0.020
        garden.warpGeometry = SKWarpGeometryGrid(columns: Self.columns, rows: Self.rows, sourcePositions: Self.rest, destinationPositions: Self.rest.map { point in
            let inward = 1 - abs(point.x * 2 - 1), reach = min(1, inward * 2.4), phase = time * 1.1 + point.y * 7 + (point.x < 0.5 ? 0 : 1.9)
            let sway = (sin(phase) + 0.45 * sin(phase * 2.3 + point.x * 5)) * force * reach
            return SIMD2(point.x + sway, point.y + cos(phase * 0.8) * force * 0.45 * reach)
        })
    }

    /// Lights up for a cascade or a reward.
    func pulse(_ strength: CGFloat) {
        guard motionEnabled, let halo else { return }
        gust = min(1, gust + strength)
        halo.run(.sequence([.group([.fadeAlpha(to: min(0.9, 0.42 + 0.40 * strength), duration: 0.16), .scale(to: 1.10 + 0.08 * strength, duration: 0.22)]),
                            .group([.fadeAlpha(to: 0.32, duration: 1.1), .scale(to: 1, duration: 1.1)])]), withKey: "pulse")
        for index in 0..<Int(8 + 10 * strength) {
            let light = lights[index % 3], angle = CGFloat(index) * 2.399, from = CGPoint(x: board.midX + cos(angle) * board.width * 0.46, y: board.midY + sin(angle) * board.width * 0.46)
            let mote = sprite("FXSpark", size: 12 + CGFloat(index % 4) * 5, color: light, alpha: 0.9)
            mote.position = from
            mote.zPosition = 6
            stage.addChild(mote)
            let rise = SKAction.moveBy(x: cos(angle) * 90, y: sin(angle) * 90 + 50, duration: 1.3)
            rise.timingMode = .easeOut
            mote.run(.sequence([.group([rise, .fadeOut(withDuration: 1.3), .rotate(byAngle: 2, duration: 1.3)]), .removeFromParent()]))
        }
    }

    private func sprite(_ name: String, size: CGFloat, color: UIColor, alpha: CGFloat) -> SKSpriteNode {
        let node = SKSpriteNode(texture: RealmArt.texture(name))
        node.size = CGSize(width: size, height: size)
        node.color = color
        node.colorBlendFactor = 1
        node.blendMode = .add
        node.alpha = alpha
        return node
    }

    private func build() {
        stage.removeAllChildren()
        halo = nil
        garden = nil
        let far = SKNode(), middle = SKNode(), front = SKNode()
        depths = [(far, 5), (middle, 11), (front, 20)]
        depths.forEach { stage.addChild($0.node) }
        guard size.width > 0, size.height > 0 else { return }
        let picture = SKSpriteNode(texture: RealmArt.texture(GameArt.backdrop(realm))), ratio: CGFloat = 2_868 / 1_320
        let width = max(size.width, size.height / ratio) * 1.08
        picture.size = CGSize(width: width, height: width * ratio)
        picture.position = CGPoint(x: size.width / 2, y: size.height / 2)
        picture.zPosition = -20
        far.addChild(picture)

        let glow = sprite("FXGlow", size: board.width * 1.75, color: UIColor(red: 0.86, green: 0.42, blue: 1, alpha: 1), alpha: 0.32)
        glow.position = CGPoint(x: board.midX, y: board.midY)
        glow.zPosition = -8
        stage.addChild(glow)
        halo = glow

        // Leaves and blossoms around the edges, nearer than the realm.
        let garden = SKSpriteNode(texture: RealmArt.texture(GameArt.garden.rawValue)), cover = max(size.width, size.height / ratio) * 1.10
        garden.size = CGSize(width: cover, height: cover * ratio)
        garden.position = picture.position
        garden.zPosition = -5
        front.addChild(garden)
        self.garden = garden
        garden.subdivisionLevels = 2

        // The board floats in front of the realm and throws a soft shadow on it. The square in the art is 344 of 512.
        let cast = SKSpriteNode(texture: RealmArt.texture("BoardCast"))
        cast.size = CGSize(width: board.width * 512 / 344 * 0.90, height: board.width * 512 / 344 * 0.90)
        cast.position = CGPoint(x: board.midX, y: board.midY - board.width * 0.045)
        cast.zPosition = -4
        stage.addChild(cast)

        // Shafts of light from the upper left.
        for index in 0..<3 {
            let shaft = SKSpriteNode(texture: RealmArt.texture("LightShaft"))
            shaft.size = CGSize(width: size.width * (0.46 + 0.14 * CGFloat(index)), height: size.height * 0.95)
            shaft.anchorPoint = CGPoint(x: 0.5, y: 1)
            shaft.position = CGPoint(x: size.width * (0.02 + 0.26 * CGFloat(index)), y: size.height * 1.08)
            shaft.zRotation = 0.30 + 0.07 * CGFloat(index)
            shaft.color = lights[index]
            shaft.colorBlendFactor = 1
            shaft.blendMode = .add
            shaft.alpha = 0.16
            shaft.zPosition = -12
            middle.addChild(shaft)
            guard motionEnabled else { continue }
            let period = 6.0 + Double(index) * 1.7
            shaft.run(.repeatForever(.sequence([.group([.fadeAlpha(to: 0.30, duration: period), .rotate(byAngle: 0.05, duration: period)]),
                                                .group([.fadeAlpha(to: 0.10, duration: period), .rotate(byAngle: -0.05, duration: period)])])))
        }

        // Lights out of focus, larger and slower the nearer they are.
        for index in 0..<22 {
            let near = CGFloat((index * 7) % 11) / 10, spot = CGPoint(x: size.width * CGFloat((index * 37) % 100) / 100, y: size.height * CGFloat((index * 61 + 13) % 100) / 100)
            let disc = sprite("BokehDisc", size: 14 + 58 * near * near, color: lights[index % 3], alpha: 0.10 + 0.16 * (1 - near))
            disc.position = spot
            disc.zPosition = -6
            (index.isMultiple(of: 3) ? front : middle).addChild(disc)
            guard motionEnabled else { continue }
            let period = 5.0 + Double(near) * 6, drift = SKAction.moveBy(x: (index.isMultiple(of: 2) ? 14 : -14) * (0.5 + near), y: 26 + 30 * near, duration: period), base = disc.alpha
            drift.timingMode = .easeInEaseOut
            disc.run(.repeatForever(.sequence([.group([drift, .fadeAlpha(to: min(0.42, base * 1.9), duration: period)]), .group([drift.reversed(), .fadeAlpha(to: base * 0.5, duration: period)])])))
        }

        guard motionEnabled else { return }
        #if canImport(CoreMotion)
        if motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive {
            motion.deviceMotionUpdateInterval = 1.0 / 30
            motion.startDeviceMotionUpdates()
        }
        #endif
        for kind in RealmArt.ambiences(for: realm) {
            let emitter = RealmArt.ambience(kind, area: CGSize(width: size.width, height: size.height))
            emitter.position = CGPoint(x: size.width / 2, y: size.height * 0.48)
            emitter.zPosition = 4
            emitter.advanceSimulationTime(5)
            stage.addChild(emitter)
        }
        let sway = SKAction.moveBy(x: 7, y: 5, duration: 9)
        sway.timingMode = .easeInEaseOut
        picture.run(.repeatForever(.sequence([sway, sway.reversed()])))
        glow.run(.repeatForever(.sequence([.scale(to: 1.06, duration: 3.2), .scale(to: 0.97, duration: 3.2)])))
    }
}

struct EnchantedBackdrop: View {
    let scene: EnchantedBackdropScene
    let realm: AtlasRealm
    /// The board in the safe area, from the top left.
    let board: CGRect

    var body: some View {
        GeometryReader { geometry in
            let insets = geometry.safeAreaInsets
            SpriteView(scene: scene, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(PowerSaving.enabled), options: [.ignoresSiblingOrder])
                .ignoresSafeArea()
                .onAppear { place(in: geometry.size, insets) }
                .onChange(of: realm) { _, _ in place(in: geometry.size, insets) }
                .onChange(of: board) { _, _ in place(in: geometry.size, insets) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// SwiftUI measures from the top of the safe area, SpriteKit from the bottom of the screen.
    private func place(in size: CGSize, _ insets: EdgeInsets) {
        scene.show(realm, board: CGRect(x: board.minX + insets.leading, y: insets.bottom + size.height - board.maxY, width: board.width, height: board.height))
    }
}
