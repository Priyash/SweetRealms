import SpriteKit
import SwiftUI

/// The two bottom bars of the game, painted by the owner: the gold bar under the board and the wooden bar of Home, the map
/// and the pages. Places are measured on the pictures themselves, from their upper left corner.
enum MenuBarArt {
    case play, home

    var picture: String { self == .play ? "PlayBar" : "HomeBar" }
    var size: CGSize { self == .play ? CGSize(width: 1_503, height: 293) : CGSize(width: 2_107, height: 481) }
    var ratio: CGFloat { size.height / size.width }
    var places: [Place] {
        switch self {
        case .play: return [Place(.gear, 271, 163, 99), Place(.horn, 511, 164, 99), Place(.bag, 758, 163, 100), Place(.orb, 1_004, 164, 99), Place(.chest, 1_253, 162, 111)]
        case .home: return [Place(.shop, 271, 199, 150), Place(.potion, 617, 197, 140), Place(.map, 1_053, 170, 205), Place(.quests, 1_479, 200, 140), Place(.book, 1_832, 206, 150)]
        }
    }

    enum Thing: String, CaseIterable { case gear, horn, bag, orb, chest, shop, potion, map, quests, book }
    struct Place {
        let thing: Thing, middle: CGPoint, reach: CGFloat
        init(_ thing: Thing, _ x: CGFloat, _ y: CGFloat, _ reach: CGFloat) { self.thing = thing; middle = CGPoint(x: x, y: y); self.reach = reach }
    }
}

/// Loose light and small stones round the things on a bar. Everything here has weight, drag or a spring; nothing follows a
/// drawn path. Lengths are points of the picture with y upwards, times are seconds.
struct MenuSparks {
    enum Kind { case dust, spark, bubble, gem, glint }
    struct Bit {
        let kind: Kind, home: Int
        var place: CGPoint, speed: CGVector, size: CGFloat, hue: Int, lasts: CGFloat
        var age: CGFloat = 0, turn: CGFloat = 0, spin: CGFloat = 0
        /// Held on a ring round its home by a spring, until it is let go.
        var ring: CGFloat?
        var light: CGFloat { min(1, age / 0.12) * min(1, max(0, lasts - age) / (kind == .gem ? 0.25 : 0.4)) }
    }
    /// Where bubbles live: a round flask with a surface.
    struct Flask { var middle: CGPoint, radius: CGFloat, surface: CGFloat }

    static let most = 110
    private(set) var bits: [Bit] = []
    var homes: [CGPoint] = [], floor: CGFloat = 0, flask: Flask?

    mutating func add(_ bit: Bit) { if bits.count < Self.most { bits.append(bit) } }
    mutating func clear() { bits.removeAll() }
    /// What was held on a ring round `home` flies off.
    mutating func release(_ home: Int, push: CGFloat) {
        for index in bits.indices where bits[index].home == home && bits[index].ring != nil {
            let dx = bits[index].place.x - homes[home].x, dy = bits[index].place.y - homes[home].y, far = max(1, hypot(dx, dy))
            bits[index].ring = nil
            bits[index].speed.dx += dx / far * push
            bits[index].speed.dy += dy / far * push
            bits[index].lasts = min(bits[index].lasts, bits[index].age + 0.7)
        }
    }

    mutating func advance(_ elapsed: CGFloat) {
        let dt = min(0.05, max(0, elapsed)), steps = max(1, Int((dt * 120).rounded(.up))), h = dt / CGFloat(steps)
        for index in bits.indices { for _ in 0..<steps { step(&bits[index], h) } }
        bits.removeAll { $0.age >= $0.lasts }
    }

    private func step(_ bit: inout Bit, _ h: CGFloat) {
        bit.age += h
        bit.turn += bit.spin * h
        if let ring = bit.ring, homes.indices.contains(bit.home) {
            // Pulled to its ring and carried round it.
            let home = homes[bit.home], dx = bit.place.x - home.x, dy = (bit.place.y - home.y) / 0.62, far = max(1, hypot(dx, dy)), out = ring - far
            bit.speed.dx += (dx / far * out * 60 - bit.speed.dx * 3 - dy / far * 620) * h
            bit.speed.dy += (dy / far * out * 60 * 0.62 - bit.speed.dy * 3 + dx / far * 620 * 0.62) * h
        } else {
            switch bit.kind {
            case .dust:
                bit.speed.dx += (sin(bit.age * 5 + bit.size) * 60 - bit.speed.dx * 1.6) * h
                bit.speed.dy += (46 - bit.speed.dy * 1.6) * h
            case .spark, .gem:
                bit.speed.dy -= 900 * h
                bit.speed.dx *= 1 - 0.8 * h
                if bit.place.y < floor, bit.speed.dy < 0 { bit.place.y = floor; bit.speed.dy *= -0.46; bit.speed.dx *= 0.7; bit.spin *= 0.6 }
            case .bubble:
                bit.speed.dy += (150 - bit.speed.dy * 1.9) * h
                bit.speed.dx += (sin(bit.age * 9 + bit.size) * 120 - bit.speed.dx * 2.4) * h
                if let flask {
                    let dx = bit.place.x - flask.middle.x, dy = bit.place.y - flask.middle.y, far = hypot(dx, dy)
                    if far > flask.radius { bit.place.x = flask.middle.x + dx / far * flask.radius; bit.place.y = flask.middle.y + dy / far * flask.radius; bit.speed.dx -= dx / far * 40 }
                    if bit.place.y > flask.surface { bit.place.y = flask.surface; bit.speed.dy = 0; bit.lasts = min(bit.lasts, bit.age + 0.10) }
                }
            case .glint: break
            }
        }
        bit.place.x += bit.speed.dx * h
        bit.place.y += bit.speed.dy * h
    }
}

/// A value on a spring: where a press, a hop or a swing goes, and how it comes back.
struct MenuSpring {
    var value: CGFloat = 0, speed: CGFloat = 0, goal: CGFloat = 0, stiff: CGFloat, damp: CGFloat
    init(_ stiff: CGFloat, _ damp: CGFloat, at value: CGFloat = 0) { self.stiff = stiff; self.damp = damp; self.value = value; goal = value }
    mutating func advance(_ dt: CGFloat) {
        let steps = max(1, Int((dt * 240).rounded(.up))), h = dt / CGFloat(steps)
        for _ in 0..<steps { speed += ((goal - value) * stiff - speed * damp) * h; value += speed * h }
    }
}

/// A living bar. Each thing on it moves in its own way: the gear clicks round, the horn calls, the bag breathes, stars turn in
/// the orb, the chest opens on its treasure, the awning waves, the potion bubbles, the compass seeks north, the page swings and
/// the book opens a little. A chosen thing glows and draws light round it; a pressed one gives way and throws sparks.
@MainActor
final class MenuBarStage: SKScene {
    /// How far light may reach over the edge of the bar, as a share of its width.
    static let spill: CGFloat = 0.06

    var art = MenuBarArt.play { didSet { if art != oldValue { isBuilt = false } } }
    var isAnimated = true
    var chosen: Set<MenuBarArt.Thing> = []
    /// A soft light on what would help here.
    var offered: MenuBarArt.Thing?
    /// The quest page shows its red seal.
    var hasAlert = false
    /// What floats in the orb; the star when nothing else does.
    var orbArt = "PlayStar"
    private(set) var sparks = MenuSparks()

    @MainActor private final class Figure {
        let place: MenuBarArt.Place, node = SKNode()
        var parts: [String: SKSpriteNode] = [:]
        var press = MenuSpring(900, 26), hop = MenuSpring(260, 9), glow = MenuSpring(60, 13), turn = MenuSpring(210, 13), open = MenuSpring(170, 15)
        var next: CGFloat, held = false, isPressed = false
        init(_ place: MenuBarArt.Place, next: CGFloat) { self.place = place; self.next = next }
    }
    private let bar = SKNode(), air = SKNode()
    private var figures: [Figure] = [], pool: [SKSpriteNode] = [], isBuilt = false, life: CGFloat = 0, lastTime: TimeInterval?, feed: CGFloat = 0
    private static let hues: [UIColor] = [UIColor(red: 1, green: 0.82, blue: 0.32, alpha: 1), UIColor(red: 1, green: 0.42, blue: 0.82, alpha: 1), UIColor(red: 0.72, green: 0.42, blue: 1, alpha: 1), UIColor(red: 0.40, green: 0.80, blue: 1, alpha: 1), UIColor(red: 1, green: 0.96, blue: 0.86, alpha: 1)]

    override func didMove(to view: SKView) { backgroundColor = .clear; view.stayDecoration(); build() }
    override func didChangeSize(_ oldSize: CGSize) { lay() }

    private func at(_ point: CGPoint) -> CGPoint { CGPoint(x: point.x, y: art.size.height - point.y) }

    private func build() {
        guard !isBuilt else { return }
        isBuilt = true
        removeAllChildren()
        bar.removeAllChildren()
        air.removeAllChildren()
        figures = []
        pool = []
        sparks.clear()
        addChild(bar)
        let picture = SKSpriteNode(texture: RealmArt.texture(art.picture), size: art.size)
        picture.anchorPoint = .zero
        bar.addChild(picture)
        air.zPosition = 30
        bar.addChild(air)
        for (index, place) in art.places.enumerated() {
            let figure = Figure(place, next: 0.8 + CGFloat(index) * 0.7)
            figure.node.position = at(place.middle)
            figure.node.zPosition = 4
            bar.addChild(figure.node)
            add("rays", "FXRays", place.reach * 2.7, to: figure, z: -0.6, adds: true)
            add("glow", "FXGlow", place.reach * 3.1, to: figure, z: -0.5, adds: true)
            if art == .play { add("aura", "SheetRing4", place.reach * 2.5, to: figure, z: -0.55) } else { add("light2", "FXGlow", place.reach * 2.4, to: figure, z: -0.55, adds: true) }
            add("warm", "FXGlow", place.reach * 2.1, to: figure, z: -0.45, adds: true)
            add("ground", "SheetGround1", place.reach * 2.5, to: figure, z: -0.4, y: -place.reach * 0.72)
            for part in Self.parts(of: place.thing) { add(part.name, part.art, part.side, to: figure, z: part.z, x: part.x, y: part.y) }
            if art == .home, place.thing != .map {
                let wide: CGFloat = place.thing == .book ? 326 : place.thing == .quests ? 298 : 314, plate = SKSpriteNode(texture: RealmArt.texture("MenuPlate"), size: CGSize(width: wide, height: 116))
                plate.position = at(CGPoint(x: place.middle.x, y: 347))
                plate.zPosition = 12
                bar.addChild(plate)
                figure.parts["plate"] = plate
            }
            figures.append(figure)
        }
        sparks.homes = figures.map(\.node.position)
        sparks.floor = art == .play ? 40 : 60
        if let potion = figures.first(where: { $0.place.thing == .potion }) { sparks.flask = .init(middle: CGPoint(x: potion.node.position.x + 2, y: potion.node.position.y - 38), radius: 76, surface: potion.node.position.y - 12) }
        lay()
        placeFigures(after: 0)
    }

    private struct Part { let name: String, art: String, side: CGFloat, z: CGFloat, x: CGFloat, y: CGFloat }
    /// Sides and places as they lie in the picture, from the middle of the thing.
    private static func parts(of thing: MenuBarArt.Thing) -> [Part] {
        func p(_ name: String, _ art: String, _ side: CGFloat, _ z: CGFloat, _ x: CGFloat = 0, _ y: CGFloat = 0) -> Part { Part(name: name, art: art, side: side, z: z, x: x, y: y) }
        switch thing {
        case .gear: return [p("body", "PlayGear", 157, 1, 0, 3), p("shine", "SheetSparkle1", 70, 2, -8, 6)]
        case .horn: return [p("body", "PlayHorn", 178, 1, 1, 7), p("shine", "SheetSparkle2", 60, 2, -46, -18)]
        case .bag: return [p("light", "FXGlow", 190, 0.5, 0, 30), p("body", "PlayBag", 160, 1, -3, 6), p("shine", "SheetSparkle1", 60, 2, -20, 4)]
        case .orb: return [p("body", "PlayOrb", 178, 1), p("star", "PlayStar", 104, 1.5, 0, 4), p("shine", "SheetSparkle2", 54, 2, -42, 46)]
        case .chest: return [p("inside", "PlayChestInside", 192, 0.9, 0, 2), p("base", "PlayChestBase", 192, 1, 0, 2), p("light", "FXGlow", 190, 1.2, 0, 14), p("rays2", "SheetFan", 170, 1.3, 0, 52), p("lid", "PlayChestLid", 192, 1.6, 0, 2), p("shine", "SheetSparkle1", 64, 2, 24, -34)]
        case .shop: return [p("body", "HomeShop", 262, 1, 3), p("shine", "SheetSparkle1", 80, 2, -8, -52)]
        case .potion: return [p("body", "HomePotion", 220, 1, -2), p("shine", "SheetSparkle2", 76, 2, -48, 0)]
        case .map: return [p("body", "HomeMap", 344, 1, 0, 6), p("compass", "HomeCompass", 135, 1.4, 59, 29), p("needle", "HomeNeedle", 68, 1.6, 58, 35), p("shine", "SheetSparkle1", 90, 2, 58, 35)]
        case .quests: return [p("body", "HomeQuests", 234, 1, -5), p("alert", "HomeAlert", 88, 3, 98, 74), p("shine", "SheetSparkle1", 70, 2, -6, 30)]
        case .book: return [p("light", "FXGlow", 230, 0.5, 20, -30), p("body", "HomeBook", 278, 1, 5, -3), p("shine", "SheetSparkle2", 84, 2, 24, 28)]
        }
    }

    private func add(_ name: String, _ picture: String, _ side: CGFloat, to figure: Figure, z: CGFloat, x: CGFloat = 0, y: CGFloat = 0, adds: Bool = false) {
        let texture = RealmArt.texture(picture), size = texture.size(), longest = max(size.width, size.height, 1), node = SKSpriteNode(texture: texture, size: CGSize(width: side * size.width / longest, height: side * size.height / longest))
        node.position = CGPoint(x: x, y: y)
        node.zPosition = z
        if adds || name.hasPrefix("light") || name == "shine" { node.blendMode = .add }
        if adds || name.hasPrefix("light") { node.color = Self.hues[0]; node.colorBlendFactor = 1 }
        node.userData = ["x": x, "y": y]
        figure.node.addChild(node)
        figure.parts[name] = node
    }

    private func lay() {
        guard size.width > 1 else { return }
        let scale = size.width / (1 + Self.spill * 2) / art.size.width
        bar.setScale(scale)
        bar.position = CGPoint(x: size.width / 2 - art.size.width * scale / 2, y: size.height / 2 - art.size.height * scale / 2)
    }

    // MARK: What happens

    func press(_ thing: MenuBarArt.Thing, _ isDown: Bool) {
        guard let index = figures.firstIndex(where: { $0.place.thing == thing }), figures[index].isPressed != isDown else { return }
        let figure = figures[index]
        figure.isPressed = isDown
        guard isAnimated else { return }
        if isDown {
            figure.press.goal = 1
            figure.press.speed = 22
        } else {
            // Let go: it springs up, and the light under it bursts.
            figure.press.goal = 0
            figure.hop.speed = 900
            act(figure, index)
            burst(index, count: 14)
            sparks.release(index, push: 420)
        }
    }

    /// Its own little turn, on its own now and then, and with every press.
    private func act(_ figure: Figure, _ index: Int) {
        let home = figure.node.position
        switch figure.place.thing {
        case .gear: figure.turn.goal -= .pi / 4 * (figure.hop.speed > 400 ? 4 : 1)
        case .horn:
            figure.turn.speed += 5
            for step in 0..<9 {
                let aim = CGFloat.pi * 0.27 + CGFloat.random(in: -0.42...0.42), pace = CGFloat.random(in: 260...620)
                sparks.add(.init(kind: step % 3 == 0 ? .glint : .spark, home: index, place: CGPoint(x: home.x + 52, y: home.y + 54), speed: CGVector(dx: cos(aim) * pace * (step % 3 == 0 ? 0.3 : 1), dy: sin(aim) * pace * (step % 3 == 0 ? 0.3 : 1)), size: .random(in: 14...30), hue: [0, 4, 1][step % 3], lasts: .random(in: 0.5...0.95), spin: 4))
            }
        case .bag: figure.open.speed += 8
        case .orb: figure.turn.speed += 9
        case .chest:
            figure.open.goal = 1
            figure.held = true
            for step in 0..<7 {
                sparks.add(.init(kind: step < 4 ? .gem : .spark, home: index, place: CGPoint(x: home.x + .random(in: -40...40), y: home.y + 16), speed: CGVector(dx: .random(in: -170...170), dy: .random(in: 330...560)), size: step < 4 ? .random(in: 24...34) : .random(in: 14...26), hue: step, lasts: .random(in: 0.9...1.5), spin: .random(in: -9...9)))
            }
        case .shop: figure.open.speed += 9
        case .potion:
            figure.turn.speed += 3.6
            for _ in 0..<8 { bubble(index) }
        case .map: figure.turn.speed += CGFloat.random(in: 7...12) * (Bool.random() ? 1 : -1)
        case .quests: figure.turn.speed += 3.4
        case .book: figure.open.speed += 7
        }
    }

    private func burst(_ index: Int, count: Int) {
        let home = figures[index].node.position, reach = figures[index].place.reach
        for step in 0..<count {
            let aim = CGFloat(step) / CGFloat(count) * 2 * .pi + .random(in: -0.2...0.2), pace = CGFloat.random(in: 260...520)
            sparks.add(.init(kind: .spark, home: index, place: CGPoint(x: home.x + cos(aim) * reach * 0.6, y: home.y + sin(aim) * reach * 0.6), speed: CGVector(dx: cos(aim) * pace, dy: sin(aim) * pace + 160), size: .random(in: 16...34), hue: step % 5, lasts: .random(in: 0.5...0.9)))
        }
    }
    private func bubble(_ index: Int) {
        guard let flask = sparks.flask else { return }
        let aim = CGFloat.random(in: -2.6 ... -0.5)
        sparks.add(.init(kind: .bubble, home: index, place: CGPoint(x: flask.middle.x + cos(aim) * flask.radius * 0.8, y: flask.middle.y + sin(aim) * flask.radius * 0.8), speed: CGVector(dx: 0, dy: 0), size: .random(in: 8...20), hue: 4, lasts: 2.4))
    }

    // MARK: Every frame

    override func update(_ time: TimeInterval) {
        let elapsed = lastTime.map { min(0.1, max(0, time - $0)) } ?? 0
        lastTime = time
        tick(elapsed)
    }

    func tick(_ elapsed: TimeInterval) {
        build()
        guard isAnimated else { placeFigures(after: 0); return }
        let dt = CGFloat(elapsed)
        life += dt
        feed -= dt
        for (index, figure) in figures.enumerated() {
            figure.next -= dt
            if figure.next <= 0 {
                figure.next = figure.held ? 3.6 + .random(in: 0...2.4) : figure.place.thing == .chest ? 0.9 : .random(in: 2.6...5.2)
                if figure.held { figure.open.goal = 0; figure.held = false } else { act(figure, index); if figure.held { figure.next = 0.8 } }
            }
            let isLit = chosen.contains(figure.place.thing)
            figure.glow.goal = figure.isPressed ? 1.2 : isLit ? 1 : figure.place.thing == offered ? 0.55 + 0.35 * sin(life * 3.2) : 0
            // Light gathers round what is chosen and is carried round it.
            if isLit, sparks.bits.lazy.filter({ $0.home == index && $0.ring != nil }).count < 16 {
                let aim = CGFloat.random(in: 0...(2 * .pi)), reach = figure.place.reach
                sparks.add(.init(kind: .dust, home: index, place: CGPoint(x: figure.node.position.x + cos(aim) * reach * 1.6, y: figure.node.position.y + sin(aim) * reach), speed: CGVector(dx: 0, dy: 0), size: .random(in: 14...30), hue: [0, 4, 1][Int.random(in: 0...2)], lasts: .random(in: 1.6...3), ring: reach * .random(in: 0.92...1.12)))
            }
        }
        if feed <= 0 {
            feed = 0.16
            if let index = figures.firstIndex(where: { $0.place.thing == .potion }) { bubble(index) }
            // Dust that rises from somewhere along the bar, and glints on its gold.
            let index = Int.random(in: 0..<max(1, figures.count))
            if figures.indices.contains(index), Bool.random() {
                let home = figures[index].node.position, reach = figures[index].place.reach
                sparks.add(.init(kind: .dust, home: index, place: CGPoint(x: home.x + .random(in: -reach...reach), y: home.y - reach * 0.6), speed: CGVector(dx: 0, dy: 20), size: .random(in: 8...17), hue: .random(in: 0...4), lasts: .random(in: 1.4...2.6)))
            }
            if Int.random(in: 0...5) == 0 { sparks.add(.init(kind: .glint, home: 0, place: CGPoint(x: .random(in: 0.08...0.92) * art.size.width, y: Bool.random() ? 34 : art.size.height * 0.80), speed: CGVector(dx: 0, dy: 0), size: .random(in: 30...56), hue: 4, lasts: 0.7, spin: 1.4)) }
        }
        sparks.advance(dt)
        placeFigures(after: dt)
        show()
    }

    private func placeFigures(after dt: CGFloat) {
        for (index, figure) in figures.enumerated() {
            figure.press.advance(dt)
            figure.hop.advance(dt)
            figure.glow.advance(dt)
            figure.turn.advance(dt)
            figure.open.advance(dt)
            let own = life + CGFloat(index) * 1.7, press = figure.press.value, hop = max(-20, figure.hop.value), glow = min(1.3, max(0, figure.glow.value)), breath = isAnimated ? sin(own * 2.1) : 0
            // It floats a little, gives way under the finger and springs up.
            figure.node.position = CGPoint(x: at(figure.place.middle).x, y: at(figure.place.middle).y + (art == .home ? 3 + breath * 3 : breath * 1.5) + hop * 0.5 - press * 7)
            figure.node.xScale = 1 + press * 0.05 - hop * 0.0016 + glow * 0.04
            figure.node.yScale = 1 - press * 0.10 + hop * 0.0024 + glow * 0.04
            figure.parts["glow"]?.alpha = min(1, glow * 1.1)
            figure.parts["aura"]?.alpha = min(1, glow) * 0.95
            figure.parts["light2"]?.alpha = min(1, glow)
            figure.parts["aura"]?.zRotation = -own * 0.9
            figure.parts["warm"]?.alpha = min(1, glow) * (0.65 + 0.25 * sin(own * 4))
            figure.parts["glow"]?.setScale(0.92 + 0.10 * sin(own * 4))
            figure.parts["rays"]?.alpha = min(1, glow * 0.9)
            figure.parts["rays"]?.zRotation = own * 0.5
            figure.parts["ground"]?.alpha = min(1, max(0, press) + max(0, hop) * 0.02)
            figure.parts["ground"]?.setScale(0.7 + 0.35 * max(0, press) + max(0, hop) * 0.008)
            figure.parts["plate"]?.setScale(1 - press * 0.05 + hop * 0.0012)
            let twinkle = max(0, sin(own * 1.9 + 1)), shine = figure.parts["shine"]
            shine?.alpha = isAnimated ? pow(twinkle, 6) : 0
            shine?.setScale(0.3 + 0.8 * pow(twinkle, 6))
            shine?.zRotation = own * 0.7
            pose(figure, own, breath)
        }
    }

    private func pose(_ figure: Figure, _ own: CGFloat, _ breath: CGFloat) {
        let body = figure.parts["body"], turn = figure.turn.value, open = figure.open.value
        switch figure.place.thing {
        case .gear: body?.zRotation = turn
        case .horn:
            body?.zRotation = turn * 0.35 + breath * 0.05
            body?.xScale = 1 + min(0.12, abs(turn) * 0.16)
        case .bag:
            // The lid swells, as if something inside wanted out.
            warp(body, columns: 3, rows: 4) { p in CGPoint(x: p.x + (p.x - 0.5) * p.y * (0.05 * breath + open * 0.10), y: p.y + max(0, p.y - 0.45) * (0.05 * breath + open * 0.30)) }
            figure.parts["light"]?.alpha = 0.30 + 0.20 * breath + min(0.6, max(0, open) * 1.2)
        case .orb:
            if let star = figure.parts["star"] {
                if star.name != orbArt {
                    star.name = orbArt
                    let texture = RealmArt.texture(orbArt), source = texture.size(), side: CGFloat = orbArt == "PlayStar" ? 104 : 132, longest = max(source.width, source.height, 1)
                    star.setScale(1)
                    star.texture = texture
                    star.size = CGSize(width: side * source.width / longest, height: side * source.height / longest)
                }
                star.zRotation = turn * 0.5 + breath * 0.10
                star.setScale(1 + 0.05 * sin(own * 3.1) + abs(turn) * 0.10)
            }
            body?.zRotation = isAnimated ? own * 0.35 : 0
        case .chest:
            let lift = max(0, open)
            if let lid = figure.parts["lid"] {
                lid.position = CGPoint(x: -4 * lift, y: 2 + 30 * lift)
                lid.zRotation = 0.10 * lift + breath * 0.004
                lid.yScale = 1 - 0.10 * lift
            }
            figure.parts["light"]?.alpha = min(1, lift * 1.1)
            figure.parts["rays2"]?.alpha = min(1, lift) * (0.75 + 0.25 * sin(own * 13))
            figure.parts["rays2"]?.setScale(0.5 + 0.5 * lift)
        default: poseHome(figure, own, breath)
        }
    }

    private func poseHome(_ figure: Figure, _ own: CGFloat, _ breath: CGFloat) {
        let body = figure.parts["body"], turn = figure.turn.value, open = figure.open.value
        switch figure.place.thing {
        case .shop:
            // Wind in the awning: a wave runs along its scallops.
            warp(body, columns: 8, rows: 5) { p in
                let hang = max(0, 1 - abs(p.y - 0.52) / 0.24)
                return CGPoint(x: p.x + hang * 0.004 * sin(own * 3 + p.x * 9), y: p.y + hang * (0.016 + min(0.05, abs(open) * 0.06)) * sin(own * 3.4 + p.x * 11))
            }
        case .potion: body?.zRotation = turn * 0.5 + breath * 0.035
        case .map:
            warp(body, columns: 6, rows: 3) { p in CGPoint(x: p.x, y: p.y + 0.018 * sin(own * 2.2 + abs(p.x - 0.5) * 7) * abs(p.x - 0.5) * 2) }
            // The needle is heavy and swings past north before it finds it.
            figure.parts["needle"]?.zRotation = turn * 1.4 + 0.10 * sin(own * 5.3) * (0.4 + min(1, abs(figure.turn.speed) * 0.2))
            figure.parts["compass"]?.setScale(1 + 0.02 * breath)
        case .quests:
            // It hangs on its two rings; the lower corner lags behind.
            let swing = turn * 0.30 + breath * 0.03
            body?.zRotation = swing
            warp(body, columns: 4, rows: 4) { p in let low = (1 - p.y) * (1 - p.y); return CGPoint(x: p.x + low * (swing * 0.35 + 0.012 * sin(own * 3)), y: p.y + low * p.x * 0.05 * (0.5 + 0.5 * sin(own * 1.6))) }
            if let alert = figure.parts["alert"] {
                alert.isHidden = !hasAlert
                let beat = isAnimated ? pow(max(0, sin(own * 3.4)), 8) : 0
                alert.setScale(1 + 0.16 * beat)
                alert.zRotation = 0.18 * beat * sin(own * 40)
            }
        case .book:
            // The cover lifts a finger's breadth and light comes from between the pages.
            let lift = 0.5 + 0.5 * breath + min(1.6, abs(open) * 2)
            warp(body, columns: 4, rows: 4) { p in let edge = max(0, p.x - 0.15) * max(0, p.y - 0.30); return CGPoint(x: p.x, y: p.y + edge * 0.05 * lift) }
            body?.zRotation = breath * 0.018 + open * 0.06
            figure.parts["light"]?.alpha = 0.10 + 0.22 * lift
        default: break
        }
    }

    private static var nets: [Int: [SIMD2<Float>]] = [:]
    private func warp(_ node: SKSpriteNode?, columns: Int, rows: Int, _ bend: (CGPoint) -> CGPoint) {
        guard let node, isAnimated else { return }
        let key = columns * 100 + rows, rest = Self.nets[key] ?? (0...rows).flatMap { row in (0...columns).map { SIMD2(Float($0) / Float(columns), Float(row) / Float(rows)) } }
        Self.nets[key] = rest
        node.warpGeometry = SKWarpGeometryGrid(columns: columns, rows: rows, sourcePositions: rest, destinationPositions: rest.map { let q = bend(CGPoint(x: CGFloat($0.x), y: CGFloat($0.y))); return SIMD2(Float(q.x), Float(q.y)) })
        node.subdivisionLevels = 1
    }

    private func show() {
        for (index, bit) in sparks.bits.enumerated() {
            if index >= pool.count { let node = SKSpriteNode(texture: RealmArt.texture("BloomMote")); air.addChild(node); pool.append(node) }
            let node = pool[index], picture = bit.kind == .gem ? "SheetGem\(abs(bit.hue) % 5 + 1)" : bit.kind == .glint ? "SheetSparkle1" : bit.kind == .bubble ? "FXRing" : "BloomMote"
            if node.name != picture { node.name = picture; node.texture = RealmArt.texture(picture) }
            let pace = hypot(bit.speed.dx, bit.speed.dy), long = bit.kind == .spark ? min(46, pace * 0.06) : 0, source = node.texture?.size() ?? CGSize(width: 1, height: 1), longest = max(source.width, source.height, 1)
            node.isHidden = false
            node.size = bit.kind == .gem ? CGSize(width: bit.size * source.width / longest, height: bit.size * source.height / longest) : CGSize(width: bit.size + long, height: bit.size)
            node.position = bit.place
            node.zRotation = bit.kind == .spark ? atan2(bit.speed.dy, bit.speed.dx) : bit.turn
            node.blendMode = bit.kind == .gem ? .alpha : .add
            node.color = Self.hues[abs(bit.hue) % Self.hues.count]
            node.colorBlendFactor = bit.kind == .gem || bit.kind == .glint ? 0 : 1
            node.alpha = bit.light * (bit.kind == .bubble ? 0.9 : 1)
            // What circles a thing passes behind it and in front of it.
            node.zPosition = bit.ring != nil && sparks.homes.indices.contains(bit.home) && bit.place.y > sparks.homes[bit.home].y ? -27 : bit.kind == .bubble ? -20 : 0
        }
        for index in sparks.bits.count..<max(sparks.bits.count, pool.count) { pool[index].isHidden = true }
    }
}

/// The stage behind the buttons of a bar.
struct MenuBarView: View {
    let art: MenuBarArt
    let stage: MenuBarStage
    var chosen: Set<MenuBarArt.Thing> = []
    var offered: MenuBarArt.Thing?
    var hasAlert = false
    var orbArt = "PlayStar"
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(PowerSaving.key) private var saving = false

    var body: some View {
        GeometryReader { room in
            let spill = room.size.width * MenuBarStage.spill * 2, isCalm = CalmPreference.isCalm(reduceMotion: reduceMotion, saving: saving)
            if room.size.width > 1 {
                SpriteView(scene: stage, preferredFramesPerSecond: isCalm ? 5 : chosen.isEmpty ? PowerSaving.backdropFrameRate : PowerSaving.sceneryFrameRate(saving), options: [.allowsTransparency, .ignoresSiblingOrder])
                    .frame(width: room.size.width + spill, height: room.size.height + spill)
                    .position(x: room.size.width / 2, y: room.size.height / 2)
                    .onAppear { tell(isCalm) }
                    .onChange(of: chosen) { _, _ in tell(isCalm) }
                    .onChange(of: offered) { _, _ in tell(isCalm) }
                    .onChange(of: hasAlert) { _, _ in tell(isCalm) }
                    .onChange(of: orbArt) { _, _ in tell(isCalm) }
                    .onChange(of: isCalm) { _, calm in tell(calm) }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func tell(_ isCalm: Bool) {
        stage.scaleMode = .resizeFill
        stage.art = art
        stage.isAnimated = !isCalm
        stage.chosen = chosen
        stage.offered = offered
        stage.hasAlert = hasAlert
        stage.orbArt = orbArt
    }
}

/// A finger on a bar is felt by the thing under it.
struct MenuPressStyle: ButtonStyle {
    let stage: MenuBarStage
    let thing: MenuBarArt.Thing

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, isPressed in
                stage.press(thing, isPressed)
                if isPressed { GameAudioManager.shared.play(.tap) }
            }
    }
}
