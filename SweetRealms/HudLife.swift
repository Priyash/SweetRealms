import SpriteKit
import SwiftUI

/// The bar of lives, coins, diamonds and settings that hangs at the top of Home, the map and the framed pages. The gold is one
/// painting; heart, jewel and gear are parts that move, sparks fly from them, and every number is the player's.
enum HudArt {
    static let size = CGSize(width: 2_155, height: 323)
    static let heart = CGRect(x: 148, y: 76, width: 241, height: 205), gem = CGRect(x: 1_271, y: 64, width: 222, height: 212), gear = CGRect(x: 1_841, y: 81, width: 172, height: 171)
    static let coin = CGPoint(x: 803, y: 167), coinReach: CGFloat = 82
    static let digit = CGPoint(x: 269, y: 166), note = CGPoint(x: 511, y: 174), coins = CGPoint(x: 1_026, y: 174), diamonds = CGPoint(x: 1_588, y: 174)
    static let pluses = [CGPoint(x: 632, y: 172), CGPoint(x: 1_195, y: 172), CGPoint(x: 1_732, y: 172)]
    /// Where a finger counts, from left to right.
    static let doors: [ClosedRange<CGFloat>] = [60...694, 700...1_262, 1_268...1_794, 1_800...2_080]
    static func height(for width: CGFloat) -> CGFloat { width * size.height / size.width }
}

/// Sparks over the bar. New coins and diamonds fall in from above, bounce on the rail and go out.
@MainActor
final class HudStage: SKScene {
    private var sparks = DropField(room: 56), rain = DropField(room: 40)
    private var sparkNodes: [SKSpriteNode] = [], rainNodes: [SKSpriteNode] = []
    private var last: TimeInterval?, spent: CGFloat = 0, due: CGFloat = 0, dice = CastDice(77)
    var isCalm = false
    private var unit: CGFloat { size.width / HudArt.size.width }
    var alive: Int { sparks.alive + rain.alive }

    override func didMove(to view: SKView) {
        view.stayDecoration()
        backgroundColor = .clear
        view.allowsTransparency = true
        guard sparkNodes.isEmpty, !isCalm else { return }
        func pool(_ count: Int, _ art: String, _ blend: SKBlendMode) -> [SKSpriteNode] {
            (0..<count).map { _ in
                let node = SKSpriteNode(texture: RealmArt.texture(art))
                node.blendMode = blend
                node.isHidden = true
                addChild(node)
                return node
            }
        }
        sparkNodes = pool(sparks.drops.count, "SheetSparkle1", .add)
        rainNodes = pool(rain.drops.count, "CurrencyCoin", .alpha)
    }

    /// The bar lies at the foot of the stage; the room over it is for what falls in.
    private func place(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * unit, y: (HudArt.size.height - y) * unit) }

    /// Something was won: `share` says which counter, 0 for coins and 1 for diamonds.
    func pour(_ which: Int) {
        guard !isCalm, unit > 0 else { return }
        let middle = which == 0 ? HudArt.coin : CGPoint(x: HudArt.gem.midX, y: HudArt.gem.midY)
        for _ in 0..<14 {
            var drop = DropField.Drop()
            drop.position = place(middle.x + dice.roll(-70...70), -20 - dice.roll(0...160))
            drop.velocity = CGVector(dx: dice.roll(-26...26), dy: 0)
            drop.age = 0
            drop.life = dice.roll(0.9...1.5)
            drop.size = 74 * unit * dice.roll(0.8...1.2)
            drop.weight = 520
            drop.drag = 0.2
            drop.tint = which
            rain.add(drop)
        }
        for _ in 0..<18 { spark(CGPoint(x: middle.x, y: middle.y), speed: 90) }
    }

    private func spark(_ at: CGPoint, speed: CGFloat) {
        var drop = DropField.Drop()
        let angle = dice.roll(0...6.28)
        drop.position = place(at.x + cos(angle) * 80, at.y + sin(angle) * 70)
        drop.velocity = CGVector(dx: cos(angle) * speed * dice.roll(0.3...1), dy: -sin(angle) * speed * dice.roll(0.3...1) + 8)
        drop.age = 0
        drop.life = dice.roll(0.5...1.2)
        drop.size = dice.roll(6...13)
        drop.weight = 22
        drop.drag = 1.4
        sparks.add(drop)
    }

    override func update(_ currentTime: TimeInterval) {
        defer { last = currentTime }
        guard let last, !isCalm, unit > 0 else { return }
        advance(CGFloat(min(0.05, max(0, currentTime - last))))
    }

    func advance(_ step: CGFloat) {
        spent += step
        due += step * 3.4
        while due >= 1 {
            due -= 1
            let homes = [CGPoint(x: HudArt.gem.midX, y: HudArt.gem.midY), HudArt.coin, CGPoint(x: 1_009, y: 50), CGPoint(x: 1_578, y: 62), CGPoint(x: HudArt.gem.midX, y: HudArt.gem.midY)]
            spark(homes[Int(dice.roll(0...4.99))], speed: 12)
        }
        sparks.advance(step)
        rain.advance(step)
        rain.turnBack(at: (HudArt.size.height - 262) * unit, spring: 0.45)
        for (node, drop) in zip(sparkNodes, sparks.drops) { show(node, drop, turn: drop.age * 1.5) }
        for (node, drop) in zip(rainNodes, rain.drops) {
            if drop.isAlive, node.isHidden { node.texture = RealmArt.texture(drop.tint == 0 ? "CurrencyCoin" : "HudGem") }
            show(node, drop, turn: drop.velocity.dx * drop.age * 0.12)
        }
    }

    private func show(_ node: SKSpriteNode, _ drop: DropField.Drop, turn: CGFloat) {
        node.isHidden = !drop.isAlive
        guard drop.isAlive else { return }
        node.position = drop.position
        node.size = CGSize(width: drop.size, height: drop.size)
        node.alpha = min(1, drop.glow * 1.4)
        node.zRotation = turn
    }
}

/// Lives with the time to the next one, coins, diamonds and settings.
struct RealmCounts: View {
    /// Every page names its counters for itself.
    enum Page: String { case home, garden, map }
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(PowerSaving.key) private var saving = false
    @State private var stage = HudStage(size: CGSize(width: 400, height: 60))
    @State private var lives = false
    var page = Page.garden
    let onLives: () -> Void
    let onShop: () -> Void
    let onSettings: () -> Void

    private var isCalm: Bool { CalmPreference.isCalm(reduceMotion: reduceMotion, saving: saving) }

    var body: some View {
        GeometryReader { room in
            let unit = room.size.width / HudArt.size.width
            ZStack(alignment: .topLeading) {
                paintings(unit).accessibilityHidden(true)
                // The clock ticks in the picture only, so that the buttons under the finger stay the same.
                TimelineView(.periodic(from: .now, by: 1)) { _ in words(unit) }.allowsHitTesting(false).accessibilityHidden(true)
                if !isCalm {
                    SpriteView(scene: living(), preferredFramesPerSecond: PowerSaving.sceneryFrameRate(saving), options: [.allowsTransparency, .ignoresSiblingOrder])
                        .frame(width: room.size.width, height: room.size.height * 2).offset(y: -room.size.height).allowsHitTesting(false).accessibilityHidden(true)
                }
                doors(unit, height: room.size.height)
            }
        }
        .aspectRatio(HudArt.size.width / HudArt.size.height, contentMode: .fit)
        .onChange(of: game.coins) { old, next in if next > old { stage.pour(0) } }
        .onChange(of: game.diamonds) { old, next in if next > old { stage.pour(1) } }
        .onAppear {
            guard !isCalm else { return }
            withAnimation(.easeInOut(duration: 0.62).repeatForever(autoreverses: true)) { lives = true }
        }
    }

    private func living() -> HudStage {
        stage.scaleMode = .resizeFill
        stage.isCalm = isCalm
        return stage
    }

    private func part(_ name: String, _ box: CGRect, _ unit: CGFloat) -> some View {
        Image(name).resizable().frame(width: box.width * unit, height: box.height * unit)
    }

    private func paintings(_ unit: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Image("HudBar").resizable().frame(width: HudArt.size.width * unit, height: HudArt.size.height * unit).shadow(color: .black.opacity(0.38), radius: 5, y: 4)
            // The heart beats, the jewel breathes light, the gear turns.
            part("HudHeart", HudArt.heart, unit).scaleEffect(lives ? 1.055 : 1).shadow(color: Color(red: 1, green: 0.2, blue: 0.3).opacity(lives ? 0.7 : 0), radius: 4)
                .position(x: HudArt.heart.midX * unit, y: HudArt.heart.midY * unit)
            Circle().fill(.white.opacity(0.001)).frame(width: HudArt.coinReach * 2 * unit, height: HudArt.coinReach * 2 * unit).overlay { CoinGleam(isOn: !isCalm) }.clipShape(Circle())
                .position(x: HudArt.coin.x * unit, y: HudArt.coin.y * unit)
            part("HudGem", HudArt.gem, unit).scaleEffect(lives ? 1.04 : 1).shadow(color: Color(red: 0.95, green: 0.4, blue: 1).opacity(lives ? 0.9 : 0.3), radius: lives ? 7 : 3)
                .position(x: HudArt.gem.midX * unit, y: HudArt.gem.midY * unit)
            part("HudGear", HudArt.gear, unit).modifier(SlowTurn(isOn: !isCalm)).position(x: HudArt.gear.midX * unit, y: HudArt.gear.midY * unit)
        }
    }

    private func words(_ unit: CGFloat) -> some View {
        let endless = game.hasEndlessLives, full = game.lives >= game.maxLives
        func word(_ text: String, _ size: CGFloat, _ wide: CGFloat, _ at: CGPoint) -> some View {
            StallWords(text: text, points: size * unit).monospacedDigit().frame(width: wide * unit).position(x: at.x * unit, y: at.y * unit)
        }
        return ZStack(alignment: .topLeading) {
            word(endless ? "∞" : "\(game.lives)", 118, 170, HudArt.digit)
            word(endless ? game.endlessSeconds.countdown : full ? "Full" : clock(game.nextLifeSeconds), 82, 136, HudArt.note)
            word(game.coins.short, 88, 210, HudArt.coins)
            word(game.diamonds.short, 88, 168, HudArt.diamonds)
        }
    }

    private func doors(_ unit: CGFloat, height: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            door(0, unit, height, label: game.hasEndlessLives ? "Endless lives for \((game.endlessSeconds + 59) / 60) minutes" : game.lives >= game.maxLives ? "\(game.lives) lives, full" : "\(game.lives) lives, next in \((game.nextLifeSeconds + 59) / 60) minutes", id: "\(page.rawValue).lives", action: onLives)
            door(1, unit, height, label: "Coins, \(game.coins)", id: page == .home ? "currency.coins" : "\(page.rawValue).coins", action: onShop)
            door(2, unit, height, label: "Diamonds, \(game.diamonds)", id: page == .home ? "currency.diamonds" : "\(page.rawValue).diamonds", action: onShop)
            door(3, unit, height, label: "Settings", id: "\(page.rawValue).settings", action: onSettings)
        }
    }

    private func door(_ index: Int, _ unit: CGFloat, _ height: CGFloat, label: String, id: String, action: @escaping () -> Void) -> some View {
        let span = HudArt.doors[index]
        return Button {
            GameHaptics.impact(.light)
            action()
        } label: { Color.clear.frame(width: (span.upperBound - span.lowerBound) * unit, height: max(44, height)).contentShape(Rectangle()) }
            .buttonStyle(HudPress())
            .accessibilityLabel(label)
            .accessibilityIdentifier(id)
            .position(x: (span.lowerBound + span.upperBound) / 2 * unit, y: height / 2)
    }

    private func clock(_ seconds: Int) -> String { "\(seconds / 60):" + (seconds % 60 < 10 ? "0" : "") + "\(seconds % 60)" }
}

/// A press lights up the part of the bar under the finger.
private struct HudPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.background {
            Capsule().fill(RadialGradient(colors: [Color(red: 1, green: 0.92, blue: 0.62).opacity(0.75), .clear], center: .center, startRadius: 2, endRadius: 60))
                .blendMode(.plusLighter).opacity(configuration.isPressed ? 1 : 0).animation(.easeOut(duration: 0.18), value: configuration.isPressed)
        }
    }
}

/// A band of light that crosses the coin every few seconds.
private struct CoinGleam: View {
    let isOn: Bool
    @State private var passes = false
    var body: some View {
        GeometryReader { room in
            if isOn {
                LinearGradient(colors: [.clear, .white.opacity(0.85), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: room.size.width * 0.4, height: room.size.height * 1.6).rotationEffect(.degrees(22))
                    .position(x: passes ? room.size.width * 1.5 : -room.size.width * 0.5, y: room.size.height / 2).blendMode(.plusLighter)
                    .onAppear { withAnimation(.easeInOut(duration: 0.9).delay(2.6).repeatForever(autoreverses: false)) { passes = true } }
            }
        }
    }
}

private struct SlowTurn: ViewModifier {
    let isOn: Bool
    @State private var turned = false
    func body(content: Content) -> some View {
        content.rotationEffect(.degrees(turned ? 360 : 0)).onAppear { if isOn { withAnimation(.linear(duration: 14).repeatForever(autoreverses: false)) { turned = true } } }
    }
}
