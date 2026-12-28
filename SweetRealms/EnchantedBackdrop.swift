#if canImport(CoreMotion)
import CoreMotion
#endif
import SpriteKit
import SwiftUI

/// Behind the board: the realm at dusk and out of focus, a garden around the edges, lens-round
/// lights that drift, fireflies, and a halo that answers big moves. Depth layers slide against
/// each other as the phone tilts, and the leaves bend on a mesh.
///
/// It must never cost the board a frame, so it runs at 30 frames a second, and all light that
/// does not move (shafts, glow and shadow around the board) is part of the painting.
@MainActor
final class EnchantedBackdropScene: SKScene {
    private var realm: AtlasRealm = .emerald
    private let stage = SKNode()
    private var halo: SKSpriteNode?
    /// The leaves bend on a mesh; the depth layers shift against each other as the phone tilts.
    private var garden: [(node: SKSpriteNode, from: Float)] = []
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
        case .sapphire: return [UIColor(red: 0.56, green: 0.90, blue: 1, alpha: 1), UIColor(red: 0.90, green: 0.66, blue: 1, alpha: 1), UIColor(red: 0.62, green: 1, blue: 0.92, alpha: 1)]
        case .ember: return [UIColor(red: 1, green: 0.62, blue: 0.28, alpha: 1), UIColor(red: 1, green: 0.42, blue: 0.40, alpha: 1), UIColor(red: 1, green: 0.84, blue: 0.48, alpha: 1)]
        }
    }

    override func didMove(to view: SKView) {
        view.stayDecoration()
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

    /// Each strip is this share of the painting's width; the empty middle is never drawn.
    private static let strip: Float = 0.40
    private static let columns = 6, rows = 18
    private static let rest: [SIMD2<Float>] = (0...rows).flatMap { row in (0...columns).map { SIMD2(Float($0) / Float(columns), Float(row) / Float(rows)) } }

    /// A breeze runs up the stems: the outer edge is rooted, the tips reach furthest.
    private func bendGarden() {
        let time = Float(breeze), force = 0.010 + Float(gust) * 0.020
        for side in garden {
            side.node.net = SKWarpGeometryGrid(columns: Self.columns, rows: Self.rows, sourcePositions: Self.rest, destinationPositions: Self.rest.map { point in
                let across = side.from + point.x * Self.strip, inward = 1 - abs(across * 2 - 1), reach = min(1, inward * 2.4)
                let phase = time * 1.1 + point.y * 7 + (across < 0.5 ? 0 : 1.9)
                let sway = (sin(phase) + 0.45 * sin(phase * 2.3 + across * 5)) * force * reach
                return SIMD2(point.x + sway / Self.strip, point.y + cos(phase * 0.8) * force * 0.45 * reach)
            })
        }
    }

    /// Lights up for a cascade or a reward.
    func pulse(_ strength: CGFloat) {
        guard motionEnabled, let halo else { return }
        gust = min(1, gust + strength)
        halo.isHidden = false
        let brightest: CGFloat = min(0.8, 0.22 + 0.50 * strength), widest: CGFloat = 1.10 + 0.08 * strength
        let swell = SKAction.group([.fadeAlpha(to: brightest, duration: 0.16), .scale(to: widest, duration: 0.22)])
        let fade = SKAction.group([.fadeOut(withDuration: 1.1), .scale(to: 1, duration: 1.1)])
        halo.run(.sequence([swell, fade, .hide()]), withKey: "pulse")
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
        garden = []
        let far = SKNode(), middle = SKNode(), front = SKNode()
        depths = [(far, 5), (middle, 11), (front, 20)]
        depths.forEach { stage.addChild($0.node) }
        guard size.width > 0, size.height > 0 else { return }
        let picture = SKSpriteNode(texture: RealmArt.texture(GameArt.backdrop(realm))), ratio: CGFloat = 2_868 / 1_320
        let width = max(size.width, size.height / ratio) * 1.08
        picture.size = CGSize(width: width, height: width * ratio)
        picture.position = CGPoint(x: size.width / 2, y: size.height / 2)
        picture.zPosition = -20
        // It covers everything, so nothing under it needs blending.
        picture.blendMode = .replace
        far.addChild(picture)

        let glow = sprite("FXGlow", size: board.width * 1.6, color: UIColor(red: 0.86, green: 0.42, blue: 1, alpha: 1), alpha: 0)
        glow.position = CGPoint(x: board.midX, y: board.midY)
        glow.zPosition = -8
        glow.isHidden = true
        stage.addChild(glow)
        halo = glow

        // Leaves and blossoms around the edges, nearer than the realm.
        let cover = max(size.width, size.height / ratio) * 1.10, share = CGFloat(Self.strip)
        for isLeft in [true, false] {
            let side = SKSpriteNode(texture: RealmArt.texture((isLeft ? GameArt.gardenLeft : .gardenRight).rawValue))
            side.size = CGSize(width: cover * share, height: cover * ratio)
            side.position = CGPoint(x: size.width / 2 + (isLeft ? -1 : 1) * cover * (1 - share) / 2, y: size.height / 2)
            side.zPosition = -5
            front.addChild(side)
            garden.append((side, isLeft ? 0 : 1 - Self.strip))
        }

        // Lights out of focus, larger and slower the nearer they are.
        for index in 0..<12 {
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
    }
}

struct EnchantedBackdrop: View {
    let scene: EnchantedBackdropScene
    let realm: AtlasRealm
    /// The board in the safe area, from the top left.
    let board: CGRect
    /// True while a page hides it.
    var isCovered = false

    var body: some View {
        GeometryReader { geometry in
            let insets = geometry.safeAreaInsets
            SpriteView(scene: scene, preferredFramesPerSecond: isCovered ? PowerSaving.coveredFrameRate : PowerSaving.backdropFrameRate, options: [.ignoresSiblingOrder])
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
