import GameCore
import SpriteKit
import SwiftUI

/// Who rules a kingdom. A master waits on the last level of each of its stretches of road (10, 20, 30, …), loses
/// heart as the goals are met, and is a friend once the level is won. The rules of the board stay as they are.
enum RealmMaster: String, CaseIterable, Identifiable {
    case oakheart, glacira, astrion

    enum Mood: String, CaseIterable { case proud, hurt, friend }

    var id: String { rawValue }
    var realm: AtlasRealm {
        switch self {
        case .oakheart: return .emerald
        case .glacira: return .crystal
        case .astrion: return .celestial
        }
    }
    var name: String { rawValue.capitalized }
    var title: String { "Master of the \(realm.artName) Kingdom" }
    /// What the master gives away once beaten.
    var gift: Booster {
        switch self {
        case .oakheart: return .key
        case .glacira: return .potion
        case .astrion: return .meteor
        }
    }
    /// The light its magic has.
    var light: UIColor {
        switch self {
        case .oakheart: return UIColor(red: 0.62, green: 0.96, blue: 0.30, alpha: 1)
        case .glacira: return UIColor(red: 0.42, green: 0.84, blue: 1, alpha: 1)
        case .astrion: return UIColor(red: 1, green: 0.62, blue: 0.95, alpha: 1)
        }
    }

    func art(_ mood: Mood) -> String { "Master" + name + (mood == .proud ? "" : mood.rawValue.capitalized) }

    static func of(realm: AtlasRealm) -> RealmMaster { allCases.first { $0.realm == realm } ?? .oakheart }
    /// The master who guards this level, if one does.
    static func guarding(_ level: Int) -> RealmMaster? { DifficultyCurve.role(of: level) == .boss ? of(realm: .containing(level: level)) : nil }
    /// The levels of the campaign this master guards, one for each journey.
    var levels: [Int] { (1...DifficultyCurve.tunedLength).filter { Self.guarding($0) == self } }
}

/// Boosters given as a prize.
struct BoosterGift: Equatable {
    let booster: Booster, count: Int
    var spoken: String { "\(count) \(booster.title)" }
}

extension GameSession {
    var masterOfLevel: RealmMaster? { RealmMaster.guarding(level) }
    func hasBeaten(_ master: RealmMaster) -> Bool { master.levels.contains { $0 <= completedCampaignLevels } }

    /// How much heart the master has left: what is still missing from the goals, so it runs out exactly when the level is won.
    var masterHealth: Double {
        guard status != .won else { return 0 }
        var left = [1 - min(1, Double(score) / Double(max(1, targetScore)))]
        left += objectives.map { Double($0.remaining) / Double(max(1, total(of: $0))) }
        return min(1, max(0, left.reduce(0, +) / Double(left.count)))
    }

    /// The gift of every master level: more on each journey.
    var masterQuests: [RealmQuest] {
        (1...Self.campaignLength).compactMap { level in
            guard let master = RealmMaster.guarding(level) else { return nil }
            let id = "master.\(level)"
            return RealmQuest(id: id, title: "\(master.name)'s gift", art: master.art(completedCampaignLevels >= level ? .friend : .proud), progress: min(level, completedCampaignLevels), target: level,
                              coins: 0, gift: BoosterGift(booster: master.gift, count: Journey(level: level).index + 1), isClaimed: claimedQuests.contains(id))
        }
    }
    /// The gift that waits behind this level, until it has been won.
    var giftOfLevel: BoosterGift? { masterQuests.first { $0.id == "master.\(level)" && (!$0.isComplete || status == .won && !$0.isClaimed) }?.gift }
}

// MARK: The living picture

/// A master, brought to life by bending its picture: it breathes, sways, puffs itself up, and shakes when it is hit.
@MainActor
final class RealmMasterScene: SKScene {
    private static let columns = 6, rows = 7
    private static let rest: [SIMD2<Float>] = (0...rows).flatMap { row in (0...columns).map { SIMD2(Float($0) / Float(columns), Float(row) / Float(rows)) } }

    struct Pose: Equatable { var breath: CGFloat = 0, sway: CGFloat = 0, squash: CGFloat = 0, lean: CGFloat = 0 }

    private let body = SKSpriteNode()
    private let magic = SKNode()
    private var master: RealmMaster?
    private var mood = RealmMaster.Mood.proud
    private var now: TimeInterval = 0
    private var hurtUntil: TimeInterval = 0
    /// How hard the last blow was, dying away; and the time of the entrance.
    private var blow: CGFloat = 0
    private var arrived: TimeInterval = 0
    private var arrives = false
    var isAnimated = true
    /// Room around the master for what it throws off, as a share of its own frame on every side.
    static let spill: CGFloat = 0.4
    private var inner: CGRect {
        let whole = 1 + Self.spill * 2
        return CGRect(x: size.width * Self.spill / whole, y: size.height * Self.spill / whole, width: size.width / whole, height: size.height / whole)
    }
    private(set) var pose = Pose()

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        view.allowsTransparency = true
        if body.parent == nil {
            body.anchorPoint = CGPoint(x: 0.5, y: 0)
            magic.zPosition = 2
            addChild(body)
            addChild(magic)
        }
        lay()
    }

    override func didChangeSize(_ oldSize: CGSize) { lay() }

    func show(_ next: RealmMaster, mood newMood: RealmMaster.Mood, arriving: Bool) {
        master = next
        mood = newMood
        arrives = arriving && isAnimated
        arrived = 0
        lay()
    }

    func change(to newMood: RealmMaster.Mood) {
        guard newMood != mood else { return }
        mood = newMood
        lay()
        if newMood == .friend { shower("CurrencyHeart", tint: nil, count: 9, force: 0.9) }
    }

    /// The goals came nearer by `share` of the whole.
    func hit(_ share: Double) {
        guard let master else { return }
        let force = min(1, 0.35 + CGFloat(share) * 3.2)
        hurtUntil = now + 0.55 + Double(force) * 0.5
        blow = force
        lay()
        guard isAnimated else { return }
        shower("FXSpark", tint: master.light, count: Int(8 + force * 14), force: 0.7 + force * 0.6)
        shower(master.gift == .key ? "FXPetal" : "FXCrystalA", tint: nil, count: Int(3 + force * 6), force: 0.8 + force * 0.5)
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

    private var shownMood: RealmMaster.Mood { mood == .friend ? .friend : (now < hurtUntil ? .hurt : mood) }

    private func lay() {
        guard let master, size.height > 0 else { return }
        let texture = RealmArt.texture(master.art(shownMood)), ratio = texture.size().width / max(1, texture.size().height)
        let height = min(inner.height * 0.94, inner.width * 0.98 / max(0.1, ratio))
        body.texture = texture
        body.size = CGSize(width: height * ratio, height: height)
        body.position = CGPoint(x: inner.midX, y: inner.minY + inner.height * 0.02)
        body.warpGeometry = Self.grid(Pose())
    }

    /// Bits thrown out of the master, falling under their own weight.
    private func shower(_ asset: String, tint: UIColor?, count: Int, force: CGFloat) {
        guard isAnimated, size.height > 0 else { return }
        let reach = inner.height * force, middle = CGPoint(x: inner.midX, y: inner.minY + inner.height * 0.45)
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

    override func update(_ time: TimeInterval) {
        let step = min(0.05, max(0, time - now)), wasHurt = now < hurtUntil
        now = time
        if hurtUntil > 0, wasHurt, time >= hurtUntil { lay() }
        guard isAnimated, body.size.height > 0 else { return }
        if arrived == 0 { arrived = time }
        blow *= CGFloat(exp(-step * 4.2))
        let t = CGFloat(time.truncatingRemainder(dividingBy: 6_283)), age = CGFloat(time - arrived), pace: CGFloat = mood == .friend ? 4.4 : 2.1
        pose = Pose(breath: sin(t * pace), sway: sin(t * pace * 0.5) * (mood == .friend ? 0.055 : 0.030), squash: sin(t * pace) * 0.014, lean: 0)
        if mood == .proud, blow < 0.05 { let puff = max(0, sin(t * 0.55) - 0.86) * 7; pose.squash += puff * 0.035; pose.breath += puff * 0.9 }
        if blow > 0.02 { pose.lean = sin(t * 34) * blow * 0.10; pose.squash -= abs(sin(t * 17)) * blow * 0.16; pose.sway += sin(t * 23) * blow * 0.10 }
        var lift: CGFloat = mood == .friend ? abs(sin(t * 2.2)) * 0.05 : 0
        if arrives, age < 1.1 {                                    // jumps up from behind the shelf and lands
            let s = min(1, age / 0.55); lift = (s - 1) * 1.05 + sin(s * .pi) * 0.22
            if age > 0.55 { let d = (age - 0.55) / 0.55; pose.squash -= sin(d * .pi * 3) * (1 - d) * 0.16 }
        }
        body.position.y = inner.minY + inner.height * (0.02 + lift)
        body.warpGeometry = Self.grid(pose)
    }

    /// Bends one point of the picture. Pure, so the shape can be tested.
    nonisolated static func bend(_ u: CGFloat, _ v: CGFloat, pose: Pose) -> CGPoint {
        var x = u - 0.5, y = v
        let chest = exp(-pow((v - 0.32) / 0.22, 2))
        x *= 1 + pose.breath * 0.020 * chest
        y += pose.breath * 0.008 * min(1, v * 2)
        let turned = pose.sway * v * v
        x += turned + pose.lean * v
        y -= abs(turned) * 0.12 * v
        return CGPoint(x: x * (1 - pose.squash * 0.6) + 0.5, y: y * (1 + pose.squash))
    }

    private static func grid(_ pose: Pose) -> SKWarpGeometryGrid {
        SKWarpGeometryGrid(columns: columns, rows: rows, sourcePositions: rest, destinationPositions: rest.map { point in
            let bent = bend(CGFloat(point.x), CGFloat(point.y), pose: pose)
            return SIMD2(Float(bent.x), Float(bent.y))
        })
    }
}

struct RealmMasterView: View {
    let master: RealmMaster
    var mood = RealmMaster.Mood.proud
    /// Changes with every blow; `force` is how much of the goals it took.
    var hits = 0
    var force = 0.0
    var arrives = false
    var frameRate: Int?

    @AppStorage(PowerSaving.key) private var savesPower = false
    @State private var scene = RealmMasterScene(size: CGSize(width: 120, height: 120))

    var body: some View {
        GeometryReader { room in
            let whole = 1 + RealmMasterScene.spill * 2
            SpriteView(scene: scene, preferredFramesPerSecond: frameRate ?? PowerSaving.sceneryFrameRate(savesPower), options: [.allowsTransparency, .ignoresSiblingOrder])
                .frame(width: room.size.width * whole, height: room.size.height * whole)
                .position(x: room.size.width / 2, y: room.size.height / 2)
        }
            .allowsHitTesting(false)
            .onAppear {
                scene.scaleMode = .resizeFill
                scene.isAnimated = !UIAccessibility.isReduceMotionEnabled && !ProcessInfo.processInfo.arguments.contains("--uitesting")
                scene.show(master, mood: mood, arriving: arrives)
            }
            .onChange(of: master) { _, next in scene.show(next, mood: mood, arriving: arrives) }
            .onChange(of: mood) { _, next in scene.change(to: next) }
            .onChange(of: hits) { _, _ in scene.hit(force) }
            .accessibilityElement()
            .accessibilityLabel("\(master.name), \(master.title)")
    }
}

/// The master behind the shelf, with the heart it has left. It stands in the free strip under the board and takes no touches.
struct RealmMasterStage: View {
    @ObservedObject var game: GameSession
    let master: RealmMaster
    let layout: PlayLayout
    @State private var hits = 0
    @State private var force = 0.0
    @State private var shown = 1.0

    var body: some View {
        let place = layout.masterFrame, health = game.masterHealth, side = place.height
        HStack(alignment: .center, spacing: 4) {
            VStack(alignment: .trailing, spacing: side * 0.03) {
                Text(master.name).storyLettering(min(24, side * 0.25))
                heart(health).frame(height: min(26, side * 0.30))
            }
            .padding(.leading, layout.width * 0.09)
            .opacity(game.selectedBooster?.needsTarget == true ? 0 : 1)
            RealmMasterView(master: master, mood: game.status == .won ? .friend : .proud, hits: hits, force: force, arrives: true, frameRate: PowerSaving.backdropFrameRate)
                .frame(width: side * 1.24, height: side * 1.0)
                .padding(.trailing, layout.width * 0.03)
        }
        .frame(width: layout.width, height: side)
        .onAppear { shown = health }
        .onChange(of: health) { old, next in
            guard next < old else { shown = next; return }
            force = old - next
            Task {
                // The jewels burst first, then the master feels it.
                try? await Task.sleep(for: .milliseconds(320))
                hits += 1
                shown = next
            }
        }
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(master.name), \(master.title)")
        .accessibilityValue("\(Int((health * 100).rounded(.up))) percent heart left")
        .accessibilityIdentifier("game.master")
    }

    /// The bar loses its colour at once; a pale trace of what went follows a moment later.
    private func heart(_ health: Double) -> some View {
        GeometryReader { room in
            let tall = room.size.height, bar = tall * 0.66, inner = room.size.width - tall * 0.5
            // The start of the bar lies under the heart, so it is counted from the heart's edge: the last bit stays in sight.
            let hidden = tall * 0.70, length = { (share: Double) -> CGFloat in share <= 0 ? 0 : hidden + max(9, (inner - hidden) * share) }
            ZStack(alignment: .leading) {
                ZStack(alignment: .leading) {
                    Capsule().fill(GameTheme.night.opacity(0.82))
                    Capsule().fill(.white.opacity(0.85)).frame(width: length(shown)).padding(2.5).animation(.easeOut(duration: 0.5).delay(0.35), value: shown).opacity(shown > 0 ? 1 : 0)
                    Capsule().fill(LinearGradient(colors: [Color(red: 1, green: 0.52, blue: 0.62), Color(red: 0.90, green: 0.06, blue: 0.30)], startPoint: .top, endPoint: .bottom))
                        .overlay(alignment: .top) { Capsule().fill(.white.opacity(0.45)).frame(height: bar * 0.20).padding(.horizontal, bar * 0.4).padding(.top, bar * 0.10) }
                        .frame(width: length(shown)).padding(2.5).opacity(shown > 0 ? 1 : 0)
                        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: shown)
                    Capsule().stroke(GameTheme.gold, lineWidth: 1.8)
                }
                .frame(width: inner, height: bar)
                .offset(x: tall * 0.5)
                Image("CurrencyHeart").resizable().scaledToFit().frame(width: tall * 1.15, height: tall * 1.15).themeShadow(GameTheme.badgeShadow)
            }
            .frame(height: tall)
        }
    }
}
