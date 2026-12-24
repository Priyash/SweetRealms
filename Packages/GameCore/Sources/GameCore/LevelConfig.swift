import Foundation

/// What a level is for. The curve hands these out; everything else follows from them.
public enum LevelRole: String, Codable, CaseIterable {
    /// Shows one new thing on a roomy board.
    case tutorial
    case warmUp
    case standard
    /// The wall before the next idea: beatable, but not on every first try.
    case gatekeeper
    /// Breathing room right after a wall.
    case relief
    /// The end of a kingdom.
    case boss

    public var isWall: Bool { self == .gatekeeper || self == .boss }
}

/// One thing a player has to understand. A level never introduces more than one.
public enum Mechanic: String, Codable, CaseIterable {
    case match, collect
    case ice, cutouts, honey, crate, chainedJewels, doubleLayers
    case moss, chainedStone, thorn, vineJewels, frozenJewels, honeyedJewels, blossom

    /// Obstacles are what may not be mixed while a new one is being learned. Goals and
    /// outlines bring no rule of their own to remember.
    public var isObstacle: Bool { ![.match, .collect, .cutouts].contains(self) }

    var blocker: BlockerKind? {
        switch self {
        case .ice, .doubleLayers: return .ice
        case .honey: return .honey
        case .crate: return .crate
        case .moss: return .moss
        case .chainedStone: return .chain
        case .thorn: return .thorn
        case .blossom: return .blossom
        default: return nil
        }
    }

    var lock: LockKind? {
        switch self {
        case .chainedJewels: return .chain
        case .vineJewels: return .vine
        case .frozenJewels: return .ice
        case .honeyedJewels: return .honey
        default: return nil
        }
    }

    var hitPoints: Int { self == .doubleLayers || self == .crate ? 2 : 1 }
}

public struct LevelGoal: Codable, Equatable {
    public enum Kind: String, Codable { case score, collect, obstacles, heldJewels }
    public let type: Kind
    /// The colour to collect; nil for every other goal.
    public let gem: GemKind?
    public let target: Int

    public init(type: Kind, gem: GemKind? = nil, target: Int) {
        self.type = type
        self.gem = gem
        self.target = target
    }

    private enum CodingKeys: String, CodingKey { case type, gem, target }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        type = try values.decode(Kind.self, forKey: .type)
        gem = try values.decodeIfPresent(String.self, forKey: .gem).map { try GemKind(name: $0, in: values, key: .gem) }
        target = try values.decode(Int.self, forKey: .target)
    }

    public func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(type, forKey: .type)
        try values.encodeIfPresent(gem.map { "\($0)" }, forKey: .gem)
        try values.encode(target, forKey: .target)
    }
}

extension GemKind {
    /// Level files name jewels; saved games number them.
    init<Key: CodingKey>(name: String, in values: KeyedDecodingContainer<Key>, key: Key) throws {
        guard let kind = GemKind.allCases.first(where: { "\($0)" == name }) else {
            throw DecodingError.dataCorruptedError(forKey: key, in: values, debugDescription: "Unknown jewel \(name)")
        }
        self = kind
    }
}

public struct PlacedObstacle: Codable, Equatable {
    public let row: Int, column: Int
    public let kind: BlockerKind
    public let hits: Int

    public init(row: Int, column: Int, kind: BlockerKind, hits: Int) {
        self.row = row
        self.column = column
        self.kind = kind
        self.hits = hits
    }
}

public struct PlacedLock: Codable, Equatable {
    public let row: Int, column: Int
    public let kind: LockKind
    public let layers: Int
}

/// What the simulated player made of a level. Bots, not people: useful for comparing levels
/// with each other, not as a promise about real players.
public struct LevelEstimate: Codable, Equatable {
    public init() {}
    public var runs = 0
    public var winRate = 0.0
    public var winRateWithBoosters = 0.0
    /// Average moves left after a win.
    public var movesLeft = 0.0
    /// Board refreshes for want of a legal move, per run.
    public var reshufflesPerRun = 0.0
    /// Losses with at most a tenth of the goals missing.
    public var nearMissRate = 0.0
    /// Runs in which six moves in a row brought no goal closer.
    public var stallRate = 0.0
    /// Points that three in ten, and one in ten, winning runs reach when they meet the last goal.
    public var goodScore: Int?
    public var greatScore: Int?
}

/// One level as data. `gridMask` is the truth about the outline; `shape` names its artwork.
public struct LevelConfig: Codable, Equatable {
    public var levelId: Int
    public var name: String
    public var region: String
    public var chapter: Int
    public var role: LevelRole
    public var introduces: Mechanic?
    /// 0 is a stroll, 1 the hardest thing the curve may ask for.
    public var targetDifficulty: Double
    /// Worked out from the finished layout by `DifficultyModel`.
    public var difficultyScore: Double
    public var shape: BoardShape
    public var gridMask: [String]
    public var colorCount: Int
    /// Jewel name to weight. Exactly `colorCount` entries.
    public var spawnWeights: [String: Double]
    public var parMoves: Double
    public var moves: Int
    public var objectives: [LevelGoal]
    /// Obstacles and held jewels, as a share of the board's cells.
    public var blockerDensity: Double
    public var obstacles: [PlacedObstacle]
    public var heldJewels: [PlacedLock]
    /// Booster names that suit the level, best first.
    public var boosterHints: [String]
    /// Decides the first board and everything that falls. See `seed(forAttempt:)`.
    public var seed: UInt64
    public var estimate: LevelEstimate?

    public static let boosterNames: Set<String> = ["hammer", "rockets", "blast", "prism", "swarm", "wand", "gift", "crate", "shuffle"]

    public var voids: Set<GridPoint> { BoardShape.voids(in: gridMask) }

    /// Moves to have left for two and for three stars, measured against what a typical win leaves over.
    /// A fixed share would hand out three stars on easy levels and never on a wall.
    public var starMoves: (two: Int, three: Int) {
        let typical = estimate.map(\.movesLeft) ?? Double(moves) * 0.2, two = max(1, Int((typical * 0.5).rounded(.up)))
        return (two, max(two + 1, Int((typical * 1.25).rounded(.up))))
    }
    public var spawnRules: SpawnRules {
        let kinds = GemKind.allCases.filter { spawnWeights["\($0)"] != nil }
        return SpawnRules(kinds: kinds, weights: kinds.map { spawnWeights["\($0)"] ?? 1 })
    }
    public func goal(_ type: LevelGoal.Kind) -> LevelGoal? { objectives.first { $0.type == type } }

    /// The first try is the same board for everyone, so results can be compared. Later tries differ, but repeat exactly.
    public func seed(forAttempt attempt: Int) -> UInt64 { seed &+ UInt64(max(0, attempt)) &* 0x9E37_79B9_7F4A_7C15 }

    public func makeEngine(seed: UInt64) -> GameEngine {
        let definition = LevelDefinition(self)
        return definition.makeEngine(seed: seed)
    }
}

extension LevelDefinition {
    public init(_ config: LevelConfig) {
        let collect = config.goal(.collect)
        self.init(name: config.name, region: config.region, moves: config.moves, scoreTarget: config.goal(.score)?.target ?? 0,
                  collectionKind: collect?.gem, collectionTarget: collect?.target ?? 0,
                  blockers: Dictionary(config.obstacles.map { (GridPoint(row: $0.row, column: $0.column), $0.hits) }, uniquingKeysWith: max),
                  blockerKinds: Dictionary(config.obstacles.filter { $0.kind != .ice }.map { (GridPoint(row: $0.row, column: $0.column), $0.kind) }, uniquingKeysWith: { $1 }),
                  locks: Dictionary(config.heldJewels.map { (GridPoint(row: $0.row, column: $0.column), JewelLock(kind: $0.kind, layers: $0.layers)) }, uniquingKeysWith: { $1 }),
                  config: config)
    }
}

/// A whole set of levels. A server can send a different one without a new app version: another
/// `tuningBucket` for an A/B test, a higher `revision` for a correction.
public struct LevelCatalog: Codable, Equatable {
    /// Raised only when the shape of the file changes. The app refuses files it does not understand.
    public static let supportedSchema = 1

    public var schemaVersion = LevelCatalog.supportedSchema
    public var tuningBucket: String
    public var revision: Int
    public var pity = PityRule()
    public var levels: [LevelConfig]

    public init(tuningBucket: String, revision: Int, levels: [LevelConfig]) {
        self.tuningBucket = tuningBucket
        self.revision = revision
        self.levels = levels
    }

    /// Reads and checks a file. Anything the validator objects to is refused as a whole.
    public static func decode(_ data: Data) throws -> LevelCatalog {
        struct Header: Decodable { let schemaVersion: Int }
        let version = try JSONDecoder().decode(Header.self, from: data).schemaVersion
        guard version == supportedSchema else { throw LevelCatalogError.unsupportedSchema(version) }
        let catalog = try JSONDecoder().decode(LevelCatalog.self, from: data)
        let problems = LevelValidator.problems(in: catalog)
        guard problems.isEmpty else { throw LevelCatalogError.invalid(problems) }
        return catalog
    }

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(self)
    }

    /// The levels that ship with the app. If the file were ever damaged, the generator writes the same curve untuned.
    public static let bundled: LevelCatalog = {
        if let url = Bundle.module.url(forResource: "levels", withExtension: "json"), let data = try? Data(contentsOf: url),
           let catalog = try? decode(data) { return catalog }
        return LevelCatalog(tuningBucket: "generated", revision: 0, levels: (1...DifficultyCurve.tunedLength).map { LevelGenerator.make(level: $0) })
    }()
}

public enum LevelCatalogError: Error, Equatable {
    case unsupportedSchema(Int)
    case invalid([String])
}

/// Where the app keeps a catalogue received from outside. Fetching it is up to the app; this
/// only checks, stores and hands it out. A new catalogue takes effect at the next launch, so
/// goals never change under a player's hands.
public struct LevelCatalogStore {
    public let folder: URL
    private var file: URL { folder.appendingPathComponent("level-catalog.json") }

    public init(folder: URL) { self.folder = folder }

    @discardableResult
    public func install(_ data: Data) throws -> LevelCatalog {
        let catalog = try LevelCatalog.decode(data)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try data.write(to: file, options: .atomic)
        return catalog
    }

    public func remove() { try? FileManager.default.removeItem(at: file) }

    /// The stored catalogue if there is a sound one, else the levels in the app.
    public func current() -> LevelCatalog {
        (try? Data(contentsOf: file)).flatMap { try? LevelCatalog.decode($0) } ?? .bundled
    }
}
