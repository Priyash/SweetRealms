import Foundation

/// Turns a `LevelPlan` into a complete level. The same level number, seed and dials always
/// give the same level.
public enum LevelGenerator {
    /// What the balancer may turn when moves alone cannot bring a level into its band.
    public struct Dials: Equatable {
        /// Multiplies the number of obstacles and held jewels.
        public var density = 1.0
        /// Multiplies the goals.
        public var goals = 1.0
        /// Another arrangement of the same obstacles.
        public var arrangement: UInt64 = 0
        public init() {}
    }

    private struct Dice: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    public static func defaultSeed(for level: Int) -> UInt64 {
        var dice = Dice(state: 0x5357_4545_5400_0000 &+ UInt64(level))
        // JSON numbers stay exact in every tool up to 2^53.
        return dice.next() >> 11
    }

    public static func make(level: Int, seed: UInt64? = nil, dials: Dials = Dials()) -> LevelConfig {
        let plan = DifficultyCurve.plan(for: level), seed = seed ?? defaultSeed(for: plan.level)
        var dice = Dice(state: seed &+ dials.arrangement &* 0x2545_F491_4F6C_DD1D)
        let rows = plan.shape.rows, cells = plan.shape.cells

        // Colours: the goal is always among them, the rest take turns.
        var kinds: [GemKind] = plan.collects.map { [$0] } ?? []
        for offset in 0..<GemKind.allCases.count where kinds.count < plan.colorCount {
            let kind = GemKind.allCases[(offset + plan.level - 1) % GemKind.allCases.count]
            if !kinds.contains(kind) { kinds.append(kind) }
        }
        var weights = Dictionary(uniqueKeysWithValues: kinds.map { ("\($0)", 1.0) })
        if let goal = plan.collects { weights["\(goal)"] = plan.role.isWall ? 0.9 : plan.role == .standard ? 1.0 : 1.2 }

        // Obstacles
        let kindsOnBoard = plan.mechanics.filter(\.isObstacle)
        var obstacles: [PlacedObstacle] = [], held: [PlacedLock] = []
        if !kindsOnBoard.isEmpty {
            let share = (0.09 + 0.12 * plan.targetDifficulty) * dials.density, limit = kindsOnBoard.contains(.honey) ? 10 : 14
            let wanted = min(limit, max(4, Int((share * Double(cells.count) / 2).rounded()) * 2))
            let places = choose(wanted, from: cells, shape: plan.shape, bias: (plan.targetDifficulty - 0.40) * 5, using: &dice)
            for (index, point) in places.enumerated() {
                // Pairs of mirrored cells always carry the same obstacle.
                let mechanic = kindsOnBoard[(index / 2) % kindsOnBoard.count]
                if let kind = mechanic.blocker { obstacles.append(PlacedObstacle(row: point.row, column: point.column, kind: kind, hits: mechanic.hitPoints)) }
                if let kind = mechanic.lock { held.append(PlacedLock(row: point.row, column: point.column, kind: kind, layers: plan.role == .boss && plan.mechanics.contains(.doubleLayers) ? 2 : 1)) }
            }
        }

        var config = LevelConfig(levelId: plan.level, name: LevelNames.name(of: plan.level), region: LevelNames.region(of: plan.chapter), chapter: plan.chapter, role: plan.role,
                                 introduces: plan.introduces, targetDifficulty: plan.targetDifficulty, difficultyScore: 0, shape: plan.shape, gridMask: rows, colorCount: plan.colorCount,
                                 spawnWeights: weights, parMoves: 0, moves: 0, objectives: [], blockerDensity: 0, obstacles: obstacles, heldJewels: held, boosterHints: [], seed: seed, estimate: nil)
        config.blockerDensity = (Double(obstacles.count + held.count) / Double(cells.count) * 1_000).rounded() / 1_000

        // Goals sized to the length the role should have.
        let length = DifficultyCurve.length(for: plan.role) * dials.goals, rules = config.spawnRules
        let open = Double(cells.count) - Double(obstacles.count) * 0.6 - Double(held.count) * 0.4
        let hasWork = plan.collects != nil || !kindsOnBoard.isEmpty
        let score = DifficultyModel.scorePerMove(plan.colorCount, area: open) * length * (plan.collects != nil ? 0.40 : hasWork ? 0.70 : 0.60)
        config.objectives = [LevelGoal(type: .score, target: max(500, Int((score / 500).rounded()) * 500))]
        if let gem = plan.collects {
            let taken = (DifficultyModel.clearedPerMove[plan.colorCount] ?? 12.2) * pow(open / 64, DifficultyModel.areaExponent) * rules.share(of: gem) * DifficultyModel.goalFocus
            config.objectives.append(LevelGoal(type: .collect, gem: gem, target: max(6, Int((taken * length * 0.88).rounded()))))
        }
        if !obstacles.isEmpty { config.objectives.append(LevelGoal(type: .obstacles, target: obstacles.count)) }
        if !held.isEmpty { config.objectives.append(LevelGoal(type: .heldJewels, target: held.count)) }

        config.boosterHints = hints(for: plan)
        config.difficultyScore = DifficultyModel.parts(of: config).score
        config.parMoves = DifficultyModel.parMoves(for: config)
        config.moves = DifficultyModel.moves(par: config.parMoves, difficulty: plan.targetDifficulty)
        return config
    }

    /// A level beyond the catalogue: a measured one again, with its colours exchanged and a fresh seed. Difficulty stays as measured.
    static func encore(of catalog: LevelCatalog, level: Int) -> LevelConfig {
        let count = catalog.levels.count, span = min(30, count / 10 * 10)
        guard span > 0 else { return make(level: level) }
        // The same place in a chapter, so walls and relief keep their rhythm.
        var config = catalog.levels[count - span + (level - count - 1) % span]
        let turn = 1 + (level / span) % (GemKind.allCases.count - 1), kinds = GemKind.allCases
        func other(_ kind: GemKind) -> GemKind { kinds[(kind.rawValue + turn) % kinds.count] }
        config.spawnWeights = Dictionary(uniqueKeysWithValues: kinds.compactMap { kind in config.spawnWeights["\(kind)"].map { ("\(other(kind))", $0) } })
        config.objectives = config.objectives.map { LevelGoal(type: $0.type, gem: $0.gem.map(other), target: $0.target) }
        config.levelId = level
        config.chapter = DifficultyCurve.chapter(of: level)
        config.name = LevelNames.name(of: level)
        config.region = LevelNames.region(of: config.chapter)
        config.introduces = nil
        config.role = DifficultyCurve.role(of: level)
        config.seed = defaultSeed(for: level)
        return config
    }

    /// Mirrored pairs, never side by side, so lanes stay open. Easy levels keep them near the
    /// edge, where they only slow the cleanup; hard ones move them to the middle, where they break combos.
    private static func choose(_ count: Int, from cells: [GridPoint], shape: BoardShape, bias: Double, using dice: inout Dice) -> [GridPoint] {
        let all = Set(cells)
        func partner(_ point: GridPoint) -> GridPoint? {
            let mirrored = GridPoint(row: point.row, column: 7 - point.column), turned = GridPoint(row: 7 - point.row, column: 7 - point.column)
            let isMirrored = cells.allSatisfy { all.contains(GridPoint(row: $0.row, column: 7 - $0.column)) }
            return isMirrored ? (all.contains(mirrored) ? mirrored : nil) : (all.contains(turned) ? turned : nil)
        }
        func touch(_ a: GridPoint, _ b: GridPoint) -> Bool { abs(a.row - b.row) + abs(a.column - b.column) <= 1 }
        var picked: [GridPoint] = []
        var open = cells.filter { point in partner(point).map { !touch(point, $0) && (point.row, point.column) < ($0.row, $0.column) } ?? false }
        while picked.count < count, !open.isEmpty {
            let odds = open.map { point -> Double in
                let middle = 1 - (abs(Double(point.row) - 3.5) + abs(Double(point.column) - 3.5)) / 7
                return exp(bias * 2 * middle)
            }
            var mark = Double.random(in: 0..<odds.reduce(0, +), using: &dice), index = 0
            while index < odds.count - 1, mark >= odds[index] { mark -= odds[index]; index += 1 }
            guard let twin = partner(open[index]) else { break }
            let pair = [open[index], twin]
            picked += pair
            open.removeAll { point in
                guard let other = partner(point) else { return true }
                return picked.contains { touch($0, point) || touch($0, other) }
            }
        }
        return picked
    }

    private static func hints(for plan: LevelPlan) -> [String] {
        var hints: [String] = []
        if plan.mechanics.contains(where: { $0.lock != nil }) { hints += ["rockets", "hammer"] }
        if plan.mechanics.contains(where: { $0.blocker != nil }) { hints += ["blast", "rockets"] }
        if plan.shape != .square { hints.append("swarm") }
        if plan.collects != nil { hints.append("prism") }
        if hints.isEmpty { hints = ["rockets"] }
        return Array(hints.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }.prefix(3))
    }
}

enum LevelNames {
    private static let campaign = [
        "Crystal Grove", "Frostspire", "Ember Peaks", "Moonberry Gardens", "Whispering Falls", "Glacier Gate", "Cinder Crossing", "Starlit Orchard", "Crystal Catacombs", "Aurora Bridge",
        "Dragon's Anvil", "Silvermoon Lake", "Thornwood Maze", "Frost King's Hall", "Magmaheart Forge", "Moonfall Observatory", "Sunken Reliquary", "Winterglass Keep", "Ashen Dragonpass", "Dreamweaver Glade",
        "Prism Caverns", "Northstar Summit", "Phoenix Caldera", "Eclipse Sanctuary", "Royal Vault", "Glacial Crown", "Inferno Throne", "Celestial Conservatory", "Heart of the Kingdom", "The Enchanted Crown",
        "Bubblewhisper Cove", "Coral Lanterns", "The Pearl Nursery", "Seahorse Stables", "Jellylight Drift", "Tidepool Theatre", "The Sunken Galleon", "Mermaid's Mirror", "Whalesong Trench", "The Tidal Palace",
        "Cinderbloom Path", "Sparkfall Bridge", "The Coal Market", "Emberwheel Mill", "Furnace Gate", "Obsidian Stair", "The Smouldering Mine", "Dragonwatch", "Lavalight Terrace", "Emberpeak Castle",
        "Moonlit Clover", "Lanternwood", "Dewdrop Hollow", "Firefly Ferry", "The Mossy Stair", "Nightbloom Gate", "Owlfeather Rest", "Willow Lantern", "Bramble Court", "Heartroot Hall",
        "Opal Shallows", "Echoing Geode", "Silver Icefall", "Aurora Loom", "The Mirror Stair", "Snowglass Garden", "Comet Harbour", "Frozen Carillon", "Sapphire Vault", "Palace of Echoes",
        "Cloud Orchard", "Sunbell Terrace", "Halo Crossing", "Featherlight Isles", "The Gilded Orrery", "Starwoven Bridge", "Evening Temple", "Skylark Steps", "Dawn Conservatory", "Crown of Moonlight",
        "Starfish Steps", "The Kelp Cathedral", "Mantaray Gate", "Shimmer Shoals", "The Singing Conch", "Anemone Alley", "Lagoon of Lights", "The Drowned Clock", "Abyss Garden", "Throne of Tides",
        "Ashwillow Rise", "The Firefly Forge", "Brimstone Crossing", "Molten Mirror", "The Glowing Quarry", "Salamander Steps", "Kiln of Stars", "The Burning Bell", "Magma Falls", "Throne of Embers",
        "Starfall Meadow", "Petalwind Rise", "Golden Thicket", "Honeybee Hamlet", "The Singing Roots", "Foxglove Fair", "Rainleaf Pavilion", "Sunpatch Mill", "Amber Undergrowth", "The Elder Tree",
        "Glimmer Quarry", "Prismatic Falls", "Frostlace Bridge", "The Blue Cathedral", "Shiver Lagoon", "Crystal Menagerie", "Polar Lantern", "Hall of Facets", "Diamond Drift", "The Aurora Throne",
        "Meteor Garden", "Nimbus Market", "Skyglass Tower", "The Winged Library", "Sunrise Causeway", "Constellation Court", "Cloudpiercer", "The Star Foundry", "Gate of Seven Lights", "The Eternal Crown",
        "Saltglass Harbour", "The Coral Maze", "Turtleback Reef", "Moonwake Bay", "Gate of Pearls", "The Deep Observatory", "Riptide Run", "Sapphire Grotto", "The Last Lighthouse", "Crown of the Reef",
        "Sootfeather Pass", "The Copper Dragon", "Flintlock Tower", "Redglass Canyon", "The Ever-Burning Lamp", "Volcano's Cradle", "Smokeveil Ridge", "The Last Anvil", "Heart of the Mountain", "Crown of Fire"
    ]
    static func name(of level: Int) -> String { campaign[(max(1, level) - 1) % campaign.count] }
    /// The road leads through the five realms again and again.
    static func region(of chapter: Int) -> String { ["EMERALD KINGDOM", "AURORA KINGDOM", "CELESTIAL KINGDOM", "SAPPHIRE REEF KINGDOM", "EMBERPEAK KINGDOM"][(max(1, chapter) - 1) % 5] }
}
