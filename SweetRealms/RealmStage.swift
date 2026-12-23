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

/// Title screen: the player's current realm, Spark, and one obvious next step.
struct HomeScreen: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let onPlay: () -> Void
    let onAtlas: () -> Void
    let onCollection: () -> Void
    let onShop: () -> Void
    let onSettings: () -> Void

    @State private var arrived = false
    @State private var hovering = false
    @State private var showsProfile = false

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.height < 700
            ZStack {
                RealmStage(realm: .containing(level: game.level))
                LinearGradient(stops: [.init(color: StoryPalette.night.opacity(0.42), location: 0), .init(color: .clear, location: 0.22),
                                       .init(color: .clear, location: 0.55), .init(color: StoryPalette.night.opacity(0.66), location: 1)],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                VStack(spacing: 0) {
                    HStack(spacing: 10) {
                        StoryCurrencyPill(icon: "CurrencyHeart", value: "\(game.lives)").accessibilityLabel("\(game.lives) lives")
                        Button(action: onShop) { StoryCurrencyPill(icon: "CurrencyCoin", value: "\(game.coins)", showsPlus: true) }
                            .buttonStyle(StoryPressStyle())
                            .accessibilityLabel("\(game.coins) coins. Open shop")
                        Spacer()
                        Button { showsProfile = true } label: { Image("MenuProfile").resizable().scaledToFit().frame(width: 46, height: 46) }
                            .buttonStyle(StoryPressStyle())
                            .accessibilityLabel("My profile")
                            .accessibilityIdentifier("home.profile")
                        Button(action: onSettings) { Image("ButtonGear").resizable().scaledToFit().frame(width: 46, height: 46) }
                            .buttonStyle(StoryPressStyle())
                            .accessibilityLabel("Settings")
                    }
                    Image("StoryLogo")
                        .resizable().scaledToFit()
                        .frame(maxWidth: compact ? 250 : 320)
                        .shadow(color: .black.opacity(0.35), radius: 12, y: 8)
                        .scaleEffect(arrived || reduceMotion ? 1 : 0.4)
                        .rotationEffect(.degrees(arrived || reduceMotion ? 0 : -8))
                        .padding(.top, compact ? 6 : 26)
                        .accessibilityLabel("Sweet Realms")
                    Spacer(minLength: 0)
                    CompanionView(character: .forRealm(.containing(level: game.level)), mood: .happy)
                        .frame(width: compact ? 210 : 290, height: compact ? 170 : 250)
                        .shadow(color: Color.purple.opacity(0.5), radius: 18, y: 10)
                        .offset(x: arrived || reduceMotion ? 0 : -320)
                    Button(action: onPlay) {
                        HStack(spacing: 14) {
                            Image(systemName: "play.fill").font(.system(size: 30, weight: .black)).foregroundStyle(StoryPalette.gold)
                                .shadow(color: .black.opacity(0.4), radius: 1, y: 2)
                            VStack(spacing: -3) {
                                Text("Play").storyLettering(32, rim: Color(red: 0.03, green: 0.26, blue: 0.05))
                                Text("Level \(game.level)").storyLettering(17, rim: Color(red: 0.03, green: 0.26, blue: 0.05))
                            }
                        }
                        .frame(maxWidth: 310)
                        .frame(height: 98)
                        .background { Image("StoryButtonGreen").resizable().accessibilityHidden(true) }
                        .contentShape(Capsule())
                    }
                    .buttonStyle(StoryPressStyle())
                    .shadow(color: Color.green.opacity(hovering ? 0.55 : 0.2), radius: hovering ? 22 : 10)
                    .scaleEffect(arrived || reduceMotion ? 1 : 0.6)
                    .padding(.top, -14)
                    .accessibilityLabel("Play level \(game.level)")
                    .accessibilityIdentifier("home.play")
                    HStack(alignment: .bottom, spacing: 4) {
                        shortcut("Atlas", art: "KitMedallionAtlas", action: onAtlas)
                        shortcut("Collection", art: "NavCollection", action: onCollection)
                        shortcut("Shop", art: "NavShop", action: onShop)
                        if game.canClaimDailyReward {
                            shortcut("Daily", art: "NavRewards", action: game.claimDailyReward)
                        }
                    }
                    .padding(.top, 20)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .opacity(arrived ? 1 : 0)
                if showsProfile {
                    StoryPalette.night.opacity(0.6).ignoresSafeArea().onTapGesture { showsProfile = false }.accessibilityHidden(true)
                    ProfilePanel(game: game) { showsProfile = false }.transition(.opacity)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("home")
        .onAppear {
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.72, dampingFraction: 0.62)) { arrived = true }
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.7).repeatForever(autoreverses: true)) { hovering = true }
        }
    }

    private func shortcut(_ title: String, art: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: -2) {
                Image(art).resizable().scaledToFit().frame(height: 62).shadow(color: .black.opacity(0.4), radius: 5, y: 3)
                Text(title).storyLettering(14)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title)
    }
}
