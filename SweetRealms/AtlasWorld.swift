import CoreGraphics
import Foundation

/// Geometry of the continuous journey through five realms.
///
/// The world is 440 units wide and measured from the bottom, so level 1 is near
/// y = 0 and level 50 near the top. Rendering (`AtlasScene`) and the accessible
/// SwiftUI buttons (`CampaignMapView`) both read these values, so artwork and
/// hit targets cannot drift apart.
enum AtlasRealm: Int, CaseIterable {
    case emerald = 1, crystal, celestial, sapphire, ember

    var artName: String {
        switch self {
        case .emerald: return "Emerald"
        case .crystal: return "Crystal"
        case .celestial: return "Celestial"
        case .sapphire: return "Sapphire"
        case .ember: return "Ember"
        }
    }

    /// The name on signs and in sentences: "the Aurora Kingdom".
    var kingdom: String {
        switch self {
        case .crystal: return "Aurora"
        case .sapphire: return "Sapphire Reef"
        case .ember: return "Emberpeak"
        default: return artName
        }
    }

    var title: String {
        kingdom.uppercased() + " KINGDOM"
    }
    /// The gem that stands for the kingdom on seals and badges.
    var gem: String {
        switch self {
        case .emerald: return "Emerald"
        case .crystal: return "Amethyst"
        case .celestial: return "Pearl"
        case .sapphire: return "Sapphire"
        case .ember: return "Ruby"
        }
    }

    var levels: ClosedRange<Int> { (rawValue * 10 - 9)...(rawValue * 10) }

    /// The road leads through the five realms again and again, each time with new levels.
    static func containing(level: Int) -> AtlasRealm {
        AtlasRealm(rawValue: (Journey.place(of: level) - 1) / 10 + 1) ?? .ember
    }
}

/// One walk along the whole road: fifty levels through five realms.
struct Journey: Equatable {
    static let length = 50
    private static let titles = ["First Light", "Moonlight", "Starfall"]
    /// 0 for the first walk.
    let index: Int

    init(index: Int) { self.index = max(0, index) }
    init(level: Int) { index = max(0, level - 1) / Self.length }

    /// Where a level stands on the road, from 1 to 50.
    static func place(of level: Int) -> Int { max(0, level - 1) % length + 1 }

    var levels: ClosedRange<Int> { index * Self.length + 1 ... (index + 1) * Self.length }
    var title: String { Self.titles.indices.contains(index) ? Self.titles[index] : "Journey \(index + 1)" }

    /// How far a player has come on this walk: 0 before it, 50 when all of it is open.
    func reached(by highest: Int) -> Int { min(Self.length, max(0, highest - levels.lowerBound + 1)) }
    func stars(in all: [Int: Int]) -> [Int: Int] { Dictionary(uniqueKeysWithValues: all.filter { levels.contains($0.key) }.map { (Self.place(of: $0.key), $0.value) }) }
}

struct AtlasRealmGeometry {
    /// World y of the bottom edge of the land painting.
    let base: CGFloat
    let landTop: CGFloat
    /// The land texture is cropped above its highest opaque pixel.
    let landBottom: CGFloat
    let farTop: CGFloat
    let farBottom: CGFloat
    let route: [CGPoint]
    let nodes: [CGPoint]
    let plaque: CGPoint

    var center: CGFloat { (base + farTop) / 2 }
}

enum AtlasWorld {
    static let width: CGFloat = 440
    static let height: CGFloat = 3_540
    /// Portal positions between realms, indexed by destination realm (2 to 5).
    static let gates: [Int: CGPoint] = [2: CGPoint(x: 214, y: 690), 3: CGPoint(x: 214, y: 1_376), 4: CGPoint(x: 208, y: 2_060), 5: CGPoint(x: 312, y: 2_672)]

    /// Height of the band around each border where two realms blend into one another.
    static let transitionZone: CGFloat = 400

    /// Share of scroll movement for each depth layer. The path is locked to the finger.
    enum Layer {
        static let sky: CGFloat = 0.1
        static let horizon: CGFloat = 0.3
        static let midground: CGFloat = 0.6
        static let path: CGFloat = 1.0
        /// Clouds and flowers closer than the path.
        static let bank: CGFloat = 1.10
        static let lens: CGFloat = 1.38
    }

    /// World y of the border below a realm.
    static func border(below realm: AtlasRealm) -> CGFloat { realms[realm]?.base ?? 0 }

    /// How much of `realm` shows at a camera height: 0 below its transition zone, 1 above it.
    static func presence(of realm: AtlasRealm, at cameraY: CGFloat) -> CGFloat {
        guard realm != .emerald else { return 1 }
        let t = min(1, max(0, (cameraY - border(below: realm)) / transitionZone + 0.5))
        return t * t * (3 - 2 * t)
    }

    static let realms: [AtlasRealm: AtlasRealmGeometry] = [
        .emerald: geometry(
            base: 0, sourceHeight: 1_345, scale: 440.0 / 760.0, originX: 190,
            landTopPixels: 235, farTopPixels: -190, farHeightPixels: 834,
            route: [(560, 1_215), (525, 1_150), (450, 1_090), (370, 1_040), (350, 985), (420, 950), (480, 935),
                    (520, 890), (545, 850), (610, 800), (690, 775), (770, 735), (800, 690), (720, 650), (620, 630),
                    (545, 600), (600, 570), (690, 555), (790, 530), (880, 505), (925, 480), (870, 458), (760, 440), (672, 418)],
            nodes: [(530, 1_140), (384, 1_030), (478, 930), (555, 842), (690, 772),
                    (738, 658), (600, 612), (694, 553), (794, 526), (882, 466)],
            plaque: CGPoint(x: 92, y: 566)),
        .crystal: geometry(
            base: 690, sourceHeight: 1_136.8, scale: 440.0 / 707.0, originX: 0,
            landTopPixels: 383.6, farTopPixels: -226.8, farHeightPixels: 907.2,
            route: [(300, 1_120), (215, 1_072), (190, 1_020), (262, 960), (360, 940), (470, 905), (535, 850), (500, 800),
                    (415, 775), (335, 745), (318, 700), (360, 655), (430, 632), (510, 598), (535, 568), (480, 545), (385, 532)],
            nodes: [(222, 1_072), (252, 964), (392, 932), (520, 868), (470, 789),
                    (362, 754), (322, 682), (426, 632), (529, 575), (430, 535)],
            plaque: CGPoint(x: 100, y: 1_296)),
        .celestial: geometry(
            base: 1_390, sourceHeight: 1_136.8, scale: 440.0 / 705.6, originX: 0,
            landTopPixels: 278.6, farTopPixels: -162.4, farHeightPixels: 756,
            route: [(230, 1_120), (165, 1_078), (210, 1_030), (300, 990), (430, 950), (540, 890), (570, 850), (520, 810),
                    (420, 775), (320, 730), (245, 690), (222, 650), (265, 612), (345, 585), (430, 530), (505, 478), (545, 430), (565, 385)],
            nodes: [(172, 1_075), (290, 995), (432, 948), (548, 868), (420, 775),
                    (306, 722), (228, 655), (345, 585), (450, 515), (556, 400)],
            plaque: CGPoint(x: 94, y: 1_842)),
        .sapphire: geometry(
            base: 2_080, sourceHeight: 558, scale: 440.0 / 470.0, originX: 0,
            landTopPixels: 0, farTopPixels: -150, farHeightPixels: 502,
            route: [(40, 500), (92, 482), (160, 468), (268, 452), (357, 440), (410, 424), (411, 393), (416, 366), (432, 344), (387, 324), (310, 300),
                    (226, 280), (176, 256), (202, 229), (256, 205), (266, 184), (226, 166), (178, 153), (196, 138), (226, 129)],
            nodes: [(54, 492), (160, 468), (268, 452), (380, 434), (430, 350),
                    (345, 311), (255, 288), (178, 254), (264, 196), (184, 151)],
            plaque: CGPoint(x: 352, y: 2_534)),
        .ember: geometry(
            base: 2_720, sourceHeight: 558, scale: 440.0 / 470.0, originX: 0,
            landTopPixels: 0, farTopPixels: -300, farHeightPixels: 502,
            route: [(52, 536), (20, 512), (66, 487), (140, 464), (232, 432), (321, 405), (288, 386), (260, 358), (268, 336), (320, 326), (381, 317),
                    (416, 297), (375, 286), (303, 265), (244, 244), (211, 229), (238, 208), (297, 196), (321, 181), (286, 164), (238, 149), (232, 128), (268, 110)],
            nodes: [(46, 496), (140, 464), (232, 432), (321, 405), (262, 350),
                    (346, 322), (416, 295), (318, 269), (213, 231), (318, 185)],
            plaque: CGPoint(x: 98, y: 3_268))
    ]

    static func position(of level: Int) -> CGPoint {
        let clamped = min(Journey.length, max(1, level))
        let realm = AtlasRealm.containing(level: clamped)
        return realms[realm]!.nodes[clamped - realm.levels.lowerBound]
    }

    /// Perspective: medallions shrink as the path climbs away from the viewer.
    static func nodeSize(of level: Int) -> CGFloat {
        let step = CGFloat((min(Journey.length, max(1, level)) - 1) % 10) / 9
        return 64 - 18 * step
    }

    /// One polyline from the first stone to the fire of Emberpeak, including the
    /// light bridges that join neighbouring realms.
    static let journey: [CGPoint] = {
        // The painted road of each kingdom as far as its last level, then the road between the kingdoms.
        func walk(_ realm: AtlasRealm) -> [CGPoint] {
            guard let land = realms[realm], let last = land.nodes.last, realm != .ember else { return realms[realm]?.route ?? [] }
            let end = land.route.indices.min { hypot(land.route[$0].x - last.x, land.route[$0].y - last.y) < hypot(land.route[$1].x - last.x, land.route[$1].y - last.y) } ?? 0
            return Array(land.route[..<end])
        }
        func begin(_ realm: AtlasRealm, _ road: [CGPoint]) -> [CGPoint] {
            guard let first = realms[realm]?.nodes.first, let start = road.indices.min(by: { hypot(road[$0].x - first.x, road[$0].y - first.y) < hypot(road[$1].x - first.x, road[$1].y - first.y) }) else { return road }
            return Array(road[min(start + 1, road.count)...])
        }
        var points = walk(.emerald)
        for realm in AtlasRealm.allCases.dropFirst() {
            points += CrossingPlan.into(realm)?.points ?? []
            points += begin(realm, walk(realm))
        }
        return smooth(points, segments: 8)
    }()

    /// Arc-length samples used for the glowing beads and Spark's flight path.
    static func samples(every spacing: CGFloat) -> [CGPoint] {
        var result: [CGPoint] = []
        var carried: CGFloat = 0
        for (start, end) in zip(journey, journey.dropFirst()) {
            let length = hypot(end.x - start.x, end.y - start.y)
            guard length > 0 else { continue }
            var distance = carried
            while distance < length {
                let t = distance / length
                result.append(CGPoint(x: start.x + (end.x - start.x) * t, y: start.y + (end.y - start.y) * t))
                distance += spacing
            }
            carried = distance - length
        }
        return result
    }

    private static func geometry(base: CGFloat, sourceHeight: CGFloat, scale: CGFloat, originX: CGFloat,
                                 landTopPixels: CGFloat, farTopPixels: CGFloat, farHeightPixels: CGFloat,
                                 route: [(CGFloat, CGFloat)], nodes: [(CGFloat, CGFloat)],
                                 plaque: CGPoint) -> AtlasRealmGeometry {
        func world(_ point: (CGFloat, CGFloat)) -> CGPoint {
            CGPoint(x: (point.0 - originX) * scale, y: base + (sourceHeight - point.1) * scale)
        }
        let farTop = base + (sourceHeight - farTopPixels) * scale
        return AtlasRealmGeometry(base: base, landTop: base + (sourceHeight - landTopPixels) * scale, landBottom: base,
                                  farTop: farTop, farBottom: farTop - farHeightPixels * scale,
                                  route: route.map(world), nodes: nodes.map(world), plaque: plaque)
    }

    /// Catmull–Rom interpolation keeps the route curved between authored stones.
    static func smooth(_ points: [CGPoint], segments: Int) -> [CGPoint] {
        guard points.count > 2 else { return points }
        var result: [CGPoint] = []
        for index in 0..<(points.count - 1) {
            let p0 = points[max(0, index - 1)], p1 = points[index]
            let p2 = points[index + 1], p3 = points[min(points.count - 1, index + 2)]
            for step in 0..<segments {
                let t = CGFloat(step) / CGFloat(segments)
                func axis(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
                    let first = 2 * b + (c - a) * t
                    let second = (2 * a - 5 * b + 4 * c - d) * t * t
                    let third = (3 * b - a - 3 * c + d) * t * t * t
                    return (first + second + third) / 2
                }
                result.append(CGPoint(x: axis(p0.x, p1.x, p2.x, p3.x), y: axis(p0.y, p1.y, p2.y, p3.y)))
            }
        }
        result.append(points[points.count - 1])
        return result
    }
}
