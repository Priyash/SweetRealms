import SpriteKit
import SwiftUI

/// One living realm, filling the screen behind the board or the home screen.
@MainActor
final class RealmStageScene: SKScene {
    private var realm: AtlasRealm = .emerald
    private var planes: RealmPlanes?
    private let stage = SKNode()

    private var motionEnabled: Bool {
        !UIAccessibility.isReduceMotionEnabled && !ProcessInfo.processInfo.arguments.contains("--uitesting")
    }

    override func didMove(to view: SKView) {
        view.stayDecoration()
        scaleMode = .resizeFill
        backgroundColor = UIColor(red: 0.12, green: 0.10, blue: 0.30, alpha: 1)
        if stage.parent == nil { addChild(stage) }
        build()
    }

    override func didChangeSize(_ oldSize: CGSize) { layoutStage() }

    func show(_ newRealm: AtlasRealm) {
        guard newRealm != realm else { return }
        realm = newRealm
        if stage.parent != nil { build() }
    }

    private func build() {
        stage.removeAllChildren()
        guard let geometry = AtlasWorld.realms[realm] else { return }
        let planes = RealmPlanes(realm: realm, vitality: 1, motion: motionEnabled)
        planes.far.size = CGSize(width: AtlasWorld.width * 1.08, height: (geometry.farTop - geometry.farBottom) * 1.08)
        planes.far.position = CGPoint(x: 0, y: (geometry.farTop + geometry.farBottom) / 2 - geometry.base)
        planes.far.zPosition = -20
        planes.land.size = CGSize(width: AtlasWorld.width * 1.04, height: geometry.landTop - geometry.landBottom)
        planes.land.anchorPoint = CGPoint(x: 0.5, y: 0)
        planes.land.position = .zero
        planes.land.zPosition = -10
        stage.addChild(planes.far)
        stage.addChild(planes.land)
        self.planes = planes
        if realm != .emerald {
            for (index, x) in [CGFloat(-150), 0, 160].enumerated() {
                let cloud = SKSpriteNode(texture: RealmArt.texture("WorldCloud\(index + 1)"))
                cloud.size = CGSize(width: 330, height: 115)
                cloud.position = CGPoint(x: x, y: 8)
                cloud.zPosition = -5
                stage.addChild(cloud)
                guard motionEnabled else { continue }
                let drift = SKAction.moveBy(x: index == 1 ? -26 : 26, y: 0, duration: 9)
                drift.timingMode = .easeInEaseOut
                cloud.run(.repeatForever(.sequence([drift, drift.reversed()])))
            }
        }
        if motionEnabled {
            let area = CGSize(width: AtlasWorld.width, height: 760)
            for kind in RealmArt.ambiences(for: realm) {
                let emitter = RealmArt.ambience(kind, area: area)
                emitter.position = CGPoint(x: 0, y: 360)
                emitter.zPosition = 5
                emitter.advanceSimulationTime(5)
                stage.addChild(emitter)
            }
            // The planes breathe against each other, so depth is visible at rest.
            for (node, travel, period) in [(planes.far as SKNode, CGFloat(7), 11.0), (planes.land as SKNode, -4, 8.0)] {
                let sway = SKAction.moveBy(x: travel, y: travel * 0.4, duration: period)
                sway.timingMode = .easeInEaseOut
                node.run(.repeatForever(.sequence([sway, sway.reversed()])))
            }
        }
        layoutStage()
    }

    private func layoutStage() {
        guard let geometry = AtlasWorld.realms[realm], size.width > 0 else { return }
        let height = geometry.farTop - geometry.base - 70
        stage.setScale(max(size.width / AtlasWorld.width, size.height / height))
        stage.position = CGPoint(x: size.width / 2, y: realm == .emerald ? -2 : -14)
    }
}

extension SKSpriteNode {
    /// A picture that bends uses this and never `warpGeometry` itself. SpriteKit cuts every cell of a net into four more unless told not to,
    /// and with many cells in one picture that runs over the end of its own buffer and ends the app (seen on iOS 26). Our nets are fine enough as they are.
    var net: SKWarpGeometryGrid? {
        get { warpGeometry as? SKWarpGeometryGrid }
        set { if subdivisionLevels != 0 { subdivisionLevels = 0 }; warpGeometry = newValue }
    }
}

struct RealmStage: View {
    let realm: AtlasRealm
    @State private var scene = RealmStageScene(size: CGSize(width: 390, height: 844))

    var body: some View {
        SpriteView(scene: scene, preferredFramesPerSecond: 30, options: [.ignoresSiblingOrder])
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear { scene.show(realm) }
            .onChange(of: realm) { _, newRealm in scene.show(newRealm) }
    }
}
