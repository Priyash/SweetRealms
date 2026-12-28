import Foundation

/// What the curve asks of one level, before anything is laid out.
public struct LevelPlan: Equatable {
    public let level: Int
    public let chapter: Int
    public let role: LevelRole
    public let targetDifficulty: Double
    public let introduces: Mechanic?
    /// Everything on the board, the new mechanic included.
    public let mechanics: [Mechanic]
    public let shape: BoardShape
    public let colorCount: Int
    public let collects: GemKind?
}

/// A sawtooth in chapters of ten: a gentle start, a climb to a wall, relief, then the next idea.
/// A new mechanic gets its own level and two more to settle before it meets an older one.
public enum DifficultyCurve {
    public static let chapterLength = 10
    public static let campaignLength = 30
    /// Levels that ship measured and balanced. Later ones are new versions of the last thirty of these.
    public static let tunedLength = 150

    /// The first ten hold no wall: people are still deciding whether they like it here.
    private static let firstChapter: [LevelRole] = [.tutorial, .warmUp, .tutorial, .standard, .standard, .standard, .relief, .tutorial, .standard, .boss]
    private static let laterChapter: [LevelRole] = [.relief, .tutorial, .standard, .standard, .gatekeeper, .relief, .tutorial, .standard, .standard, .boss]

    /// When each mechanic first appears. Moss and later arrive after the campaign.
    public static let unlocks: [(level: Int, mechanic: Mechanic)] = [
        (1, .match), (2, .collect), (3, .ice), (8, .cutouts), (12, .honey), (17, .crate), (22, .chainedJewels), (27, .doubleLayers),
        (32, .moss), (37, .chainedStone), (42, .thorn), (47, .vineJewels), (52, .frozenJewels), (57, .honeyedJewels), (62, .blossom)
    ]
    /// Levels after an introduction in which the new obstacle stays on its own.
    public static let reinforcement = 2

    private static let campaignShapes: [BoardShape] = [
        .square, .square, .square, .square, .square, .square, .square, .clover, .leaf, .butterfly,
        .gemstone, .square, .icicles, .hourglass, .snowflake, .twinPrisms, .square, .lantern, .crystal, .palace,
        .cloud, .square, .crown, .halo, .star, .heart, .square, .twinIsles, .sunburst, .throne
    ]
    private static let campaignColors = [5, 5, 5, 6, 6, 6, 5, 5, 6, 6, 5, 5, 6, 6, 6, 5, 5, 6, 6, 6, 5, 5, 6, 6, 6, 4, 5, 6, 6, 6]

    public static func chapter(of level: Int) -> Int { (max(1, level) - 1) / chapterLength + 1 }
    public static func role(of level: Int) -> LevelRole {
        let role = (chapter(of: level) == 1 ? firstChapter : laterChapter)[(max(1, level) - 1) % chapterLength]
        // Once everything has been taught, a lesson becomes a warm-up.
        return role == .tutorial && !unlocks.contains { $0.level == level } ? .warmUp : role
    }

    /// The tooth of the saw: the role sets the height, the place in the chapter and the chapter itself lift it a little.
    public static func targetDifficulty(of level: Int) -> Double {
        let chapter = Double(min(6, chapter(of: level)) - 1), place = Double((max(1, level) - 1) % chapterLength) / Double(chapterLength - 1)
        let value: Double
        switch role(of: level) {
        case .tutorial: value = 0.10 + 0.05 * chapter
        case .warmUp: value = 0.14 + 0.04 * chapter
        case .relief: value = 0.16 + 0.04 * chapter
        case .standard: value = 0.28 + 0.06 * chapter + 0.10 * place
        case .gatekeeper: value = 0.58 + 0.06 * chapter
        case .boss: value = 0.64 + 0.07 * chapter
        }
        return (min(0.95, value) * 100).rounded() / 100
    }

    public static func plan(for number: Int) -> LevelPlan {
        let level = max(1, number), role = role(of: level), chapter = chapter(of: level), place = (level - 1) % chapterLength
        let introduces = unlocks.first { $0.level == level }?.mechanic
        let isCampaign = level <= campaignLength
        let shape: BoardShape
        if isCampaign { shape = campaignShapes[level - 1] } else {
            let next = BoardShape.allCases[1 + (level * 7) % (BoardShape.allCases.count - 1)]
            // Narrow boards full of obstacles keep running out of moves; hard levels get a roomier outline.
            let isTooTight = next == .twinPrisms || (role.isWall && (next == .star || next == .lantern))
            shape = introduces != nil ? .square : isTooTight ? [.gemstone, .palace, .crown][level % 3] : next
        }
        let colors = isCampaign ? campaignColors[level - 1] : (role == .tutorial || role == .relief ? 5 : 6)

        let known = unlocks.filter { $0.level <= level && $0.mechanic.isObstacle }
        var mechanics: [Mechanic] = []
        if let newest = known.last {
            if level - newest.level <= reinforcement {
                mechanics = [newest.mechanic]
            } else {
                // Thick ice is ice; the two together would teach nothing.
                let older = known.dropLast().map(\.mechanic).filter { !($0 == .ice && newest.mechanic == .doubleLayers) }
                switch role {
                case .relief, .warmUp:
                    // One familiar obstacle at most, and none at all in the middle of a chapter.
                    mechanics = place == 0 ? [older.last ?? newest.mechanic] : []
                case .boss:
                    mechanics = known.count > 1 && !(level == 10) ? [newest.mechanic] + rotate(Array(older), by: level).prefix(2) : [newest.mechanic]
                default:
                    mechanics = [newest.mechanic] + rotate(Array(older), by: level).prefix(1)
                }
            }
        }
        if introduces == .cutouts || (level > 8 && level <= 10) { mechanics = [] }
        var all = mechanics
        if shape != .square { all.append(.cutouts) }
        let gems: [GemKind] = [.sapphire, .emerald, .ruby, .amethyst, .citrine, .pearl]
        // A tutorial about an obstacle asks for nothing else.
        let collects = level == 1 || (role == .tutorial && introduces != .cutouts) || (level > 2 && level - (known.last?.level ?? 0) == 1) ? nil : gems[(level + chapter) % gems.count]
        if collects != nil { all.append(.collect) }
        if all.isEmpty { all = [.match] }
        return LevelPlan(level: level, chapter: chapter, role: role, targetDifficulty: targetDifficulty(of: level), introduces: introduces,
                         mechanics: all, shape: shape, colorCount: colors, collects: collects)
    }

    private static func rotate(_ list: [Mechanic], by offset: Int) -> [Mechanic] {
        guard !list.isEmpty else { return [] }
        let start = offset % list.count
        return Array(list[start...] + list[..<start])
    }

    /// Where the simulated player should land on a first try, without boosters.
    public static func winBand(for role: LevelRole) -> ClosedRange<Double> {
        switch role {
        case .tutorial: return 0.92...1.00
        case .warmUp, .relief: return 0.86...0.99
        case .standard: return 0.64...0.84
        case .gatekeeper: return 0.36...0.52
        case .boss: return 0.42...0.58
        }
    }

    /// How long a level should feel, in moves.
    static func length(for role: LevelRole) -> Double {
        switch role {
        case .tutorial: return 14
        case .warmUp, .relief: return 16
        case .standard: return 19
        case .gatekeeper: return 22
        case .boss: return 25
        }
    }
    public static let allowedMoves = 12...36
}
