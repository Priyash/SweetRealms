import Foundation

public enum GemKind: Int, CaseIterable, Codable {
    case ruby, sapphire, emerald, citrine, amethyst, pearl
}

public enum GemPower: String, Codable, Equatable {
    case none, row, column, prism, bomb
    /// Heartlight Wrapped Jewel: earned only from a player-made square.
    case heartlight
    /// Clears its row and its column. Made where two lines cross as a T or a plus.
    case star
    /// Flies to the cells that need help most: obstacles, then locks, then jewels.
    case butterfly
    /// Swirl Orb: the biggest match of all, five in a line with another line through it.
    /// Draws in its own colour and the most common other one.
    case swirl
}

public struct GemIdentity: Codable, Hashable {
    public let namespace: UInt64
    public let sequence: UInt64

    public init(namespace: UInt64, sequence: UInt64) {
        self.namespace = namespace
        self.sequence = sequence
    }

    public static let legacy = GemIdentity(namespace: 0, sequence: 0)
}

public struct Gem: Codable, Equatable {
    /// Stable deterministic identity scoped to one seeded engine instance.
    public let id: GemIdentity
    public var kind: GemKind
    public var power: GemPower

    public init(kind: GemKind, power: GemPower = .none, id: GemIdentity = .legacy) {
        self.id = id
        self.kind = kind
        self.power = power
    }

    private enum CodingKeys: String, CodingKey { case id, kind, power }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decodeIfPresent(GemIdentity.self, forKey: .id) ?? .legacy
        kind = try values.decode(GemKind.self, forKey: .kind)
        power = try values.decodeIfPresent(GemPower.self, forKey: .power) ?? .none
    }

    public func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(id, forKey: .id)
        try values.encode(kind, forKey: .kind)
        try values.encode(power, forKey: .power)
    }
}

public struct GridPoint: Hashable, Codable {
    public var row: Int
    public var column: Int
    public init(row: Int, column: Int) { self.row = row; self.column = column }
}

public enum TurnEventPhase: String {
    case swapCommitted
    case cascadeStarted
    case specialActivated
    /// Plain jewels turned into power-ups that are about to fire. `affected` holds
    /// the source cell, if there is one; `specialActivations` lists the new power-ups.
    case powersPlanted
    case blockersDamaged
    /// Moss regrew or honey spread at the end of a turn.
    case blockersEvolved
    case matchCleared
    case gemsFell
    case gemsSpawned
    case boardRefilled
    case boardRecovered
    /// A rare-match reward was earned; `TurnEvent.rareReward` carries the details.
    case rareReward
    case turnCompleted
}

public struct SpecialActivation: Equatable {
    public let point: GridPoint
    public let power: GemPower
    /// Where a butterfly lands; empty for every other power.
    public let targets: [GridPoint]
    public init(point: GridPoint, power: GemPower, targets: [GridPoint] = []) {
        self.point = point
        self.power = power
        self.targets = targets
    }
}

public struct BlockerChange: Equatable {
    public let point: GridPoint
    public let previousHitPoints: Int
    public let remainingHitPoints: Int
    public init(point: GridPoint, previousHitPoints: Int, remainingHitPoints: Int) {
        self.point = point
        self.previousHitPoints = previousHitPoints
        self.remainingHitPoints = remainingHitPoints
    }
}

public struct GemMovement: Equatable {
    public let identity: GemIdentity
    public let from: GridPoint
    public let to: GridPoint
    public init(identity: GemIdentity, from: GridPoint, to: GridPoint) {
        self.identity = identity
        self.from = from
        self.to = to
    }
}

public struct GemSpawn: Equatable {
    public let identity: GemIdentity
    public let kind: GemKind
    public let power: GemPower
    public let point: GridPoint
    public init(identity: GemIdentity, kind: GemKind, power: GemPower, point: GridPoint) {
        self.identity = identity
        self.kind = kind
        self.power = power
        self.point = point
    }
}

/// Immutable board checkpoint emitted during a turn. Renderers can animate phases
/// in order without becoming authoritative for game state. Event metadata is a
/// stable diff; snapshots remain available for interruption-safe reconciliation.
public struct TurnEvent {
    public let phase: TurnEventPhase
    public let cascadeIndex: Int
    public let affected: Set<GridPoint>
    public let board: [[Gem?]]
    public let blockers: [GridPoint: Int]
    public let specialActivations: [SpecialActivation]
    public let blockerChanges: [BlockerChange]
    public let gemMovements: [GemMovement]
    public let spawnedGems: [GemSpawn]
    public let rareReward: RareReward?
    public let lockChanges: [LockChange]
    /// Locks still closed when this event was recorded.
    public let locks: [GridPoint: JewelLock]

    public init(phase: TurnEventPhase, cascadeIndex: Int, affected: Set<GridPoint>,
                board: [[Gem?]], blockers: [GridPoint: Int],
                specialActivations: [SpecialActivation] = [],
                blockerChanges: [BlockerChange] = [],
                gemMovements: [GemMovement] = [],
                spawnedGems: [GemSpawn] = [],
                rareReward: RareReward? = nil,
                lockChanges: [LockChange] = [],
                locks: [GridPoint: JewelLock] = [:]) {
        self.phase = phase
        self.cascadeIndex = cascadeIndex
        self.affected = affected
        self.board = board
        self.blockers = blockers
        self.specialActivations = specialActivations
        self.blockerChanges = blockerChanges
        self.gemMovements = gemMovements
        self.spawnedGems = spawnedGems
        self.rareReward = rareReward
        self.lockChanges = lockChanges
        self.locks = locks
    }
}

public struct TurnResult {
    public var cleared: Set<GridPoint> = []
    public var collected: [GemKind: Int] = [:]
    public var blockersCleared = 0
    public var locksOpened = 0
    public var score = 0
    public var cascades = 0
    public var createdPower: GemPower = .none
    public var isValid = false
    public var resolutionLimitReached = false
    public var boardPlayable = true
    /// Rare rewards in the order they were earned this turn.
    public var rareRewards: [RareReward] = []
    /// Extra points already included in `score` because Overdrive was active.
    public var overdriveBonus = 0
    /// Power-ups that fired this turn, across all cascades.
    public var powerChain = 0
    /// Where a Meteor Shower comes down, in the order the meteors fall.
    public var impacts: [GridPoint] = []
    /// The named pair the player swapped together, if it was one.
    public var combo: PowerCombo?
    public var events: [TurnEvent] = []
    public init(isValid: Bool = false) { self.isValid = isValid }
}

/// Two power gems swapped together that have a name and a card of their own.
/// What they clear is decided in `GameEngine.swap`; this only recognises them.
public enum PowerCombo: String, Codable, CaseIterable {
    /// A Row or Column Lightning with a Blast Gem: three rows and three columns.
    case crossBlast
    /// Two colour stones, Color Bomb or Rainbow Gem: the whole board.
    case colorStorm

    public init?(_ first: GemPower, _ second: GemPower) {
        let pair = Set([first, second]), lines: Set<GemPower> = [.row, .column], colours: Set<GemPower> = [.prism, .swirl]
        if pair.isSubset(of: colours) { self = .colorStorm } else if pair.contains(.bomb), !pair.isDisjoint(with: lines) { self = .crossBlast } else { return nil }
    }
}

public enum FinaleRules {
    /// More leftover moves than this would make the celebration drag.
    public static let maximumPlanted = 10
    public static let maximumRounds = 4
}

private struct SeededGenerator: RandomNumberGenerator, Codable {
    private var state: UInt64
    init(seed: UInt64) { state = seed == 0 ? 0x9E3779B97F4A7C15 : seed }
    mutating func next() -> UInt64 {
        state ^= state >> 12
        state ^= state << 25
        state ^= state >> 27
        return state &* 0x2545F4914F6CDD1D
    }
}

public struct GameEngine: Codable {
    public static let size = 8
    public private(set) var board: [[Gem?]]
    public private(set) var blockers: [GridPoint: Int]
    /// Behaviour per obstacle; anything not listed is plain ice.
    public private(set) var blockerKinds: [GridPoint: BlockerKind] = [:]
    private var honeyLimit = 0
    /// Jewels held in place, and what holds them.
    public private(set) var locks: [GridPoint: JewelLock] = [:]
    /// Squares that are not part of this board: notches, gaps and corners. Nothing ever stands there.
    public private(set) var voids: Set<GridPoint> = []
    /// Which jewels fall, and how often.
    public private(set) var spawn = SpawnRules.standard
    /// A gentle push towards one colour, set by whoever counts the moves. See `PityRule`.
    private var pity: PityBoost?
    private var generator: SeededGenerator
    private var resolutionWaveLimit: Int
    /// Presents opened during the current turn. Always empty between turns, so it is never saved.
    private var unwrapped: [BlockerKind] = []
    private var unwrappedCells: [GridPoint] = []
    private var identityNamespace: UInt64
    private var nextGemIdentity: UInt64
    private var refillScript: [GemKind]
    private var refillScriptCursor: Int
    /// Prismatic Surge meter, 0..<`RareMatchRules.surgeCapacity`.
    public private(set) var surgeCharge = 0
    /// Surges already released on this board; later surges are stronger.
    public private(set) var surgesReleased = 0
    /// 0 when Overdrive is inactive, otherwise 1...3.
    public private(set) var overdriveTier = 0
    public private(set) var overdriveMovesRemaining = 0

    public var overdriveMultiplier: Int {
        overdriveMovesRemaining > 0 ? RareMatchRules.overdriveMultiplier(tier: overdriveTier) : 1
    }

    private mutating func makeGem(kind: GemKind, power: GemPower = .none) -> Gem {
        let used = Set(board.flatMap { $0 }.compactMap { $0?.id })
        var sequence = nextGemIdentity
        var identity = GemIdentity(namespace: identityNamespace, sequence: sequence)
        while sequence == 0 || used.contains(identity) {
            sequence = sequence == UInt64.max ? 1 : sequence + 1
            identity = GemIdentity(namespace: identityNamespace, sequence: sequence)
        }
        nextGemIdentity = sequence == UInt64.max ? 1 : sequence + 1
        return Gem(kind: kind, power: power, id: identity)
    }

    private mutating func advanceIdentityCounter(past identity: GemIdentity) {
        guard identity.namespace == identityNamespace else { return }
        if identity.sequence >= nextGemIdentity {
            nextGemIdentity = identity.sequence == UInt64.max ? 1 : identity.sequence + 1
        }
    }

    /// Migrates legacy saves and fixture boards that predate stable gem IDs.
    private mutating func normalizeGemIdentities() {
        guard board.count == Self.size, board.allSatisfy({ $0.count == Self.size }) else { return }
        let reserved = Set(board.flatMap { $0 }.compactMap { $0?.id }.filter { $0 != .legacy })
        var seen = Set<GemIdentity>()
        for row in 0..<Self.size {
            for column in 0..<Self.size {
                guard let gem = board[row][column] else { continue }
                if gem.id == .legacy || seen.contains(gem.id) {
                    var sequence = nextGemIdentity
                    var identity = GemIdentity(namespace: identityNamespace, sequence: sequence)
                    while sequence == 0 || reserved.contains(identity) || seen.contains(identity) {
                        sequence = sequence == UInt64.max ? 1 : sequence + 1
                        identity = GemIdentity(namespace: identityNamespace, sequence: sequence)
                    }
                    board[row][column] = Gem(kind: gem.kind, power: gem.power, id: identity)
                    seen.insert(identity)
                    nextGemIdentity = sequence == UInt64.max ? 1 : sequence + 1
                } else {
                    seen.insert(gem.id)
                    advanceIdentityCounter(past: gem.id)
                }
            }
        }
    }

    private enum CodingKeys: String, CodingKey { case board, blockers, generator, resolutionWaveLimit, identityNamespace, nextGemIdentity, refillScript, refillScriptCursor
        case surgeCharge, surgesReleased, overdriveTier, overdriveMovesRemaining
        case blockerKinds, honeyLimit, locks, voids, spawn, pity
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        board = try values.decode([[Gem?]].self, forKey: .board)
        blockers = try values.decode([GridPoint: Int].self, forKey: .blockers)
        blockerKinds = try values.decodeIfPresent([GridPoint: BlockerKind].self, forKey: .blockerKinds) ?? [:]
        honeyLimit = max(0, try values.decodeIfPresent(Int.self, forKey: .honeyLimit) ?? 0)
        locks = try values.decodeIfPresent([GridPoint: JewelLock].self, forKey: .locks) ?? [:]
        voids = try values.decodeIfPresent(Set<GridPoint>.self, forKey: .voids) ?? []
        spawn = try values.decodeIfPresent(SpawnRules.self, forKey: .spawn) ?? .standard
        pity = try values.decodeIfPresent(PityBoost.self, forKey: .pity)
        generator = try values.decode(SeededGenerator.self, forKey: .generator)
        resolutionWaveLimit = max(0, min(30, try values.decodeIfPresent(Int.self, forKey: .resolutionWaveLimit) ?? 30))
        identityNamespace = try values.decodeIfPresent(UInt64.self, forKey: .identityNamespace) ?? 0x5357454554524541
        nextGemIdentity = try values.decodeIfPresent(UInt64.self, forKey: .nextGemIdentity) ?? 1
        refillScript = try values.decodeIfPresent([GemKind].self, forKey: .refillScript) ?? []
        refillScriptCursor = max(0, try values.decodeIfPresent(Int.self, forKey: .refillScriptCursor) ?? 0)
        // Saves written before rare matches existed simply start with an empty meter.
        surgeCharge = min(RareMatchRules.surgeCapacity - 1,
                          max(0, try values.decodeIfPresent(Int.self, forKey: .surgeCharge) ?? 0))
        surgesReleased = max(0, try values.decodeIfPresent(Int.self, forKey: .surgesReleased) ?? 0)
        overdriveTier = min(3, max(0, try values.decodeIfPresent(Int.self, forKey: .overdriveTier) ?? 0))
        overdriveMovesRemaining = min(RareMatchRules.overdriveDuration,
                                      max(0, try values.decodeIfPresent(Int.self, forKey: .overdriveMovesRemaining) ?? 0))
        normalizeGemIdentities()
    }

    public func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(board, forKey: .board)
        try values.encode(blockers, forKey: .blockers)
        try values.encode(blockerKinds, forKey: .blockerKinds)
        try values.encode(honeyLimit, forKey: .honeyLimit)
        try values.encode(locks, forKey: .locks)
        if !voids.isEmpty { try values.encode(voids, forKey: .voids) }
        if spawn != .standard { try values.encode(spawn, forKey: .spawn) }
        try values.encodeIfPresent(pity, forKey: .pity)
        try values.encode(generator, forKey: .generator)
        try values.encode(resolutionWaveLimit, forKey: .resolutionWaveLimit)
        try values.encode(identityNamespace, forKey: .identityNamespace)
        try values.encode(nextGemIdentity, forKey: .nextGemIdentity)
        try values.encode(refillScript, forKey: .refillScript)
        try values.encode(refillScriptCursor, forKey: .refillScriptCursor)
        try values.encode(surgeCharge, forKey: .surgeCharge)
        try values.encode(surgesReleased, forKey: .surgesReleased)
        try values.encode(overdriveTier, forKey: .overdriveTier)
        try values.encode(overdriveMovesRemaining, forKey: .overdriveMovesRemaining)
    }

    public init(blockers initialBlockers: [GridPoint: Int] = [:], kinds: [GridPoint: BlockerKind] = [:],
                locks initialLocks: [GridPoint: JewelLock] = [:], voids initialVoids: Set<GridPoint> = [], spawn rules: SpawnRules = .standard,
                seed: UInt64 = UInt64.random(in: UInt64.min...UInt64.max)) {
        generator = SeededGenerator(seed: seed)
        resolutionWaveLimit = 30
        identityNamespace = seed == 0 ? 0x5357454554524541 : seed
        nextGemIdentity = 1
        refillScript = []
        refillScriptCursor = 0
        voids = initialVoids.filter(Self.isInside)
        spawn = rules
        blockers = initialBlockers.filter { Self.isInside($0.key) && !initialVoids.contains($0.key) && $0.value > 0 }
        board = Array(repeating: Array(repeating: nil, count: Self.size), count: Self.size)
        adoptKinds(kinds)
        locks = initialLocks.filter { Self.isInside($0.key) && !initialVoids.contains($0.key) && blockers[$0.key] == nil }
        for row in 0..<Self.size {
            for column in 0..<Self.size where holdsJewel(GridPoint(row: row, column: column)) {
                let choices = spawn.kinds.filter { kind in
                    let horizontal = column >= 2 && board[row][column - 1]?.kind == kind && board[row][column - 2]?.kind == kind
                    let vertical = row >= 2 && board[row - 1][column]?.kind == kind && board[row - 2][column]?.kind == kind
                    return !horizontal && !vertical
                }
                board[row][column] = makeGem(kind: spawn.draw(from: choices, using: &generator))
            }
        }
        ensurePlayable()
    }

    public init(seedBoard: [[Gem?]], blockers: [GridPoint: Int] = [:], kinds: [GridPoint: BlockerKind] = [:],
                locks: [GridPoint: JewelLock] = [:], voids: Set<GridPoint> = [], spawn: SpawnRules = .standard, seed: UInt64 = 0xA11CE) {
        self.init(seedBoard: seedBoard, blockers: blockers.filter { !voids.contains($0.key) }, seed: seed, resolutionWaveLimit: 30)
        self.voids = voids.filter(Self.isInside)
        self.spawn = spawn
        for point in self.voids { board[point.row][point.column] = nil }
        adoptKinds(kinds)
        self.locks = locks.filter { Self.isInside($0.key) && self.blockers[$0.key] == nil && board[$0.key.row][$0.key.column] != nil }
    }

    /// Internal deterministic seam for exercising safety-cutoff recovery.
    init(seedBoard: [[Gem?]], blockers: [GridPoint: Int] = [:], seed: UInt64, resolutionWaveLimit: Int, refillScript: [GemKind] = []) {
        generator = SeededGenerator(seed: seed)
        self.resolutionWaveLimit = max(0, min(30, resolutionWaveLimit))
        identityNamespace = seed == 0 ? 0x5357454554524541 : seed
        nextGemIdentity = 1
        self.refillScript = refillScript
        refillScriptCursor = 0
        self.blockers = blockers.filter { Self.isInside($0.key) && $0.value > 0 }
        if seedBoard.count == Self.size && seedBoard.allSatisfy({ $0.count == Self.size }) {
            board = seedBoard
        } else {
            board = Array(repeating: Array(repeating: nil, count: Self.size), count: Self.size)
        }
        for point in self.blockers.keys {
            board[point.row][point.column] = nil
        }
        normalizeGemIdentities()
    }

    public func matches(in grid: [[Gem?]]) -> Set<GridPoint> {
        guard grid.count == Self.size, grid.allSatisfy({ $0.count == Self.size }) else { return [] }
        var found = Set<GridPoint>()
        for row in 0..<Self.size {
            var start = 0
            while start < Self.size {
                guard let kind = grid[row][start]?.kind else { start += 1; continue }
                var end = start + 1
                while end < Self.size && grid[row][end]?.kind == kind { end += 1 }
                if end - start >= 3 {
                    for col in start..<end { found.insert(GridPoint(row: row, column: col)) }
                }
                start = end
            }
        }
        for col in 0..<Self.size {
            var start = 0
            while start < Self.size {
                guard let kind = grid[start][col]?.kind else { start += 1; continue }
                var end = start + 1
                while end < Self.size && grid[end][col]?.kind == kind { end += 1 }
                if end - start >= 3 {
                    for row in start..<end { found.insert(GridPoint(row: row, column: col)) }
                }
                start = end
            }
        }
        return found
    }

    public mutating func swap(_ first: GridPoint, _ second: GridPoint) -> TurnResult {
        guard Self.isInside(first), Self.isInside(second),
              abs(first.row - second.row) + abs(first.column - second.column) == 1,
              blockers[first] == nil, blockers[second] == nil,
              locks[first] == nil, locks[second] == nil,
              let firstGem = board[first.row][first.column],
              let secondGem = board[second.row][second.column] else { return TurnResult() }

        let original = board
        board[first.row][first.column] = secondGem
        board[second.row][second.column] = firstGem

        if firstGem.power != .none || secondGem.power != .none {
            var seeds = Set<GridPoint>()
            var forcedActivations: [SpecialActivation] = []
            var forcedActivationBoard: [[Gem?]]?
            var planted: [SpecialActivation] = []
            if Set([firstGem.power, secondGem.power]).isSubset(of: [.prism, .swirl]) {
                // Two colour stones together take the whole board.
                for row in 0..<Self.size {
                    for col in 0..<Self.size where board[row][col] != nil {
                        seeds.insert(GridPoint(row: row, column: col))
                    }
                }
            } else if firstGem.power == .prism || secondGem.power == .prism {
                let target = firstGem.power == .prism ? secondGem.kind : firstGem.kind
                let prismPoint = firstGem.power == .prism ? second : first
                let prismGem = board[prismPoint.row][prismPoint.column]
                let partner = firstGem.power == .prism ? secondGem.power : firstGem.power
                forcedActivationBoard = board
                forcedActivations.append(SpecialActivation(point: prismPoint, power: .prism))
                board[prismPoint.row][prismPoint.column] = Gem(kind: target, id: prismGem?.id ?? .legacy)
                for row in 0..<Self.size {
                    for col in 0..<Self.size where board[row][col]?.kind == target {
                        seeds.insert(GridPoint(row: row, column: col))
                    }
                }
                if partner != .none {
                    // Every jewel of the partner's colour takes on its power, then all fire.
                    planted = plant(partner, at: seeds.subtracting([prismPoint]))
                }
                seeds.formUnion(matches(in: board))
            } else if firstGem.power != .none, secondGem.power != .none, firstGem.power != secondGem.power,
                      firstGem.power == .butterfly || secondGem.power == .butterfly {
                // The butterflies carry the other power to where it helps the goal most.
                let carrier = firstGem.power == .butterfly ? second : first
                let cargo = firstGem.power == .butterfly ? secondGem.power : firstGem.power
                if let gem = board[carrier.row][carrier.column] { board[carrier.row][carrier.column] = Gem(kind: gem.kind, id: gem.id) }
                let landings = landingCells(RareMatchRules.butterflyTargets, avoiding: [first, second], salt: firstGem.id.sequence &+ secondGem.id.sequence)
                planted = plant(cargo, at: landings)
                seeds.formUnion(landings)
                seeds.formUnion([first, second])
                seeds.formUnion(matches(in: board))
            } else if firstGem.power != .none && secondGem.power != .none {
                seeds.formUnion(comboArea(first, second, firstGem.power, secondGem.power))
            } else {
                let specialPoint = firstGem.power != .none ? second : first
                seeds.insert(specialPoint)
                // A line completed by the same swap clears together with the power-up.
                seeds.formUnion(matches(in: board))
            }
            let swappedBoard = board
            let swappedBlockers = blockers
            var result = resolve(seeds: seeds, anchor: nil, original: original)
            result.events.insert(TurnEvent(
                phase: .swapCommitted, cascadeIndex: 0,
                affected: [first, second], board: swappedBoard, blockers: swappedBlockers
            ), at: 0)
            if !forcedActivations.isEmpty {
                result.events.insert(TurnEvent(
                    phase: .specialActivated, cascadeIndex: 1,
                    affected: Set(forcedActivations.map(\.point)),
                    board: forcedActivationBoard ?? swappedBoard,
                    blockers: swappedBlockers, specialActivations: forcedActivations
                ), at: planted.isEmpty ? min(2, result.events.count) : 1)
            }
            if !planted.isEmpty {
                result.events.insert(TurnEvent(
                    phase: .powersPlanted, cascadeIndex: 1,
                    affected: Set(forcedActivations.map(\.point)), board: swappedBoard,
                    blockers: swappedBlockers, specialActivations: planted
                ), at: forcedActivations.isEmpty ? 1 : 2)
            }
            result.combo = PowerCombo(firstGem.power, secondGem.power)
            applyRareMatchRules(to: &result)
            evolveBlockers(in: &result)
            return result
        }

        // Squares count only when the player's own swap completes them. They are
        // never auto-cleared by gravity or refills, which keeps them rare and
        // keeps every settled board stable.
        let firstSquare = squareCells(containing: first, in: board)
        let secondSquare = squareCells(containing: second, in: board)
        let found = matches(in: board).union(firstSquare).union(secondSquare)
        guard !found.isEmpty else {
            board = original
            return TurnResult()
        }

        var result = TurnResult(isValid: true)
        var seeds = found
        var anchor = found.contains(second) ? second : first
        if !firstSquare.isEmpty, secondSquare.isEmpty,
           !found.contains(second) || createdPower(at: second, square: secondSquare) == .none {
            // Never lose an earned Heartlight jewel to a plain match on the other side.
            anchor = first
        }
        // Both ends of a swap can finish a big match. Each keeps the power it earned.
        var forged: [(point: GridPoint, square: Set<GridPoint>)] = []
        let earned = [anchor, anchor == first ? second : first].filter(found.contains).map { point in
            (point: point, square: point == second ? secondSquare : firstSquare)
        }.map { ($0.point, $0.square, createdPower(at: $0.point, square: $0.square)) }
        for (point, square, power) in earned where power != .none {
            guard let gem = board[point.row][point.column] else { continue }
            board[point.row][point.column] = Gem(kind: gem.kind, power: power, id: gem.id)
            seeds.remove(point)
            if result.createdPower == .none { result.createdPower = power }
            if power == .heartlight { forged.append((point, square)) }
        }
        let swappedBoard = board
        let swappedBlockers = blockers
        let resolved = resolve(seeds: seeds, anchor: anchor, original: original)
        result.cleared = resolved.cleared
        result.collected = resolved.collected
        result.blockersCleared = resolved.blockersCleared
        result.score = resolved.score
        result.cascades = resolved.cascades
        result.resolutionLimitReached = resolved.resolutionLimitReached
        result.boardPlayable = resolved.boardPlayable
        result.events = resolved.events
        result.isValid = true
        result.events.insert(TurnEvent(
            phase: .swapCommitted, cascadeIndex: 0,
            affected: [first, second], board: swappedBoard, blockers: swappedBlockers
        ), at: 0)
        for (order, jewel) in forged.enumerated() {
            let reward = RareReward(kind: .heartlightJewel, tier: 1,
                                    points: jewel.square.sorted { ($0.row, $0.column) < ($1.row, $1.column) })
            result.rareRewards.append(reward)
            result.events.insert(TurnEvent(
                phase: .rareReward, cascadeIndex: 0, affected: jewel.square,
                board: swappedBoard, blockers: swappedBlockers, rareReward: reward
            ), at: 1 + order)
        }
        applyRareMatchRules(to: &result)
        evolveBlockers(in: &result)
        return result
    }

    /// Gives plain jewels a power while keeping their colour and identity. Rockets
    /// alternate direction, so a planted set crosses the whole board.
    private mutating func plant(_ power: GemPower, at points: Set<GridPoint>) -> [SpecialActivation] {
        let ordered = points.sorted { ($0.row, $0.column) < ($1.row, $1.column) }
        var planted: [SpecialActivation] = []
        for (index, point) in ordered.enumerated() {
            guard let gem = board[point.row][point.column], gem.power == .none, locks[point] == nil else { continue }
            let given: GemPower
            switch power {
            case .row, .column: given = index.isMultiple(of: 2) ? .row : .column
            case .heartlight: given = .bomb
            case .swirl: given = .star
            default: given = power
            }
            board[point.row][point.column] = Gem(kind: gem.kind, power: given, id: gem.id)
            planted.append(SpecialActivation(point: point, power: given))
        }
        return planted
    }

    /// The end of a won level: every move left becomes a power-up, then all power-ups
    /// fire until none remain. Score only; it never changes whether the level was won.
    public mutating func finale(moves: Int) -> TurnResult {
        var result = TurnResult(isValid: true)
        var plain: [GridPoint] = [], armed = 0
        for row in 0..<Self.size {
            for column in 0..<Self.size {
                guard let gem = board[row][column] else { continue }
                if gem.power != .none { armed += 1 } else if locks[GridPoint(row: row, column: column)] == nil { plain.append(GridPoint(row: row, column: column)) }
            }
        }
        let count = min(max(0, moves), FinaleRules.maximumPlanted)
        guard count + armed > 0 else { return result }
        if count > 0 {
            let cycle: [GemPower] = [.row, .bomb, .column, .row, .column]
            var planted: [SpecialActivation] = []
            for (index, point) in plain.shuffled(using: &generator).prefix(count).enumerated() {
                guard let gem = board[point.row][point.column] else { continue }
                let power = cycle[index % cycle.count]
                board[point.row][point.column] = Gem(kind: gem.kind, power: power, id: gem.id)
                planted.append(SpecialActivation(point: point, power: power))
            }
            result.events.append(TurnEvent(phase: .powersPlanted, cascadeIndex: 0, affected: [], board: board,
                                           blockers: blockers, specialActivations: planted))
        }
        for _ in 0..<FinaleRules.maximumRounds {
            var seeds = Set<GridPoint>()
            for row in 0..<Self.size {
                for column in 0..<Self.size where (board[row][column]?.power ?? GemPower.none) != GemPower.none {
                    seeds.insert(GridPoint(row: row, column: column))
                }
            }
            guard !seeds.isEmpty else { break }
            let round = resolve(seeds: seeds, anchor: nil, original: board)
            result.score += round.score
            result.cascades = max(result.cascades, round.cascades)
            result.cleared.formUnion(round.cleared)
            result.boardPlayable = round.boardPlayable
            result.powerChain += round.events.flatMap(\.specialActivations).count
            result.events.append(contentsOf: round.events.dropLast())
        }
        result.events.append(TurnEvent(phase: .turnCompleted, cascadeIndex: result.cascades, affected: [], board: board, blockers: blockers))
        return result
    }

    private func createdPower(at point: GridPoint, square: Set<GridPoint>) -> GemPower {
        guard let gem = board[point.row][point.column] else { return .none }
        let horizontal = lineLength(at: point, kind: gem.kind, horizontal: true)
        let vertical = lineLength(at: point, kind: gem.kind, horizontal: false)
        if !square.isEmpty && max(horizontal, vertical) < 5 { return .heartlight }
        if horizontal >= 3 && vertical >= 3 && max(horizontal, vertical) < 5 {
            // A corner makes a bomb; a T or a plus, where a line passes through, makes a star.
            func same(_ row: Int, _ column: Int) -> Bool {
                Self.isInside(GridPoint(row: row, column: column)) && board[row][column]?.kind == gem.kind
            }
            let passesThrough = (same(point.row, point.column - 1) && same(point.row, point.column + 1))
                || (same(point.row - 1, point.column) && same(point.row + 1, point.column))
            return passesThrough ? .star : .bomb
        }
        return horizontal >= 3 && vertical >= 3 ? .swirl
            : max(horizontal, vertical) >= 5 ? .prism
            : horizontal >= 4 ? .row
            : vertical >= 4 ? .column : .none
    }

    /// Cells of every same-colour 2×2 square that includes `point`.
    private func squareCells(containing point: GridPoint, in grid: [[Gem?]]) -> Set<GridPoint> {
        guard let kind = grid[point.row][point.column]?.kind else { return [] }
        var cells = Set<GridPoint>()
        for top in [point.row - 1, point.row] where top >= 0 && top + 1 < Self.size {
            for left in [point.column - 1, point.column] where left >= 0 && left + 1 < Self.size {
                if grid[top][left]?.kind == kind, grid[top][left + 1]?.kind == kind,
                   grid[top + 1][left]?.kind == kind, grid[top + 1][left + 1]?.kind == kind {
                    cells.formUnion([GridPoint(row: top, column: left), GridPoint(row: top, column: left + 1),
                                     GridPoint(row: top + 1, column: left), GridPoint(row: top + 1, column: left + 1)])
                }
            }
        }
        return cells
    }

    /// Applies the Overdrive multiplier, then awards Overdrive and Prismatic Surge.
    /// Only swaps reach this method: purchased boosters never feed the meter.
    private mutating func applyRareMatchRules(to result: inout TurnResult) {
        guard result.isValid else { return }

        let multiplier = overdriveMultiplier
        if multiplier > 1 {
            result.overdriveBonus = result.score * (multiplier - 1)
            result.score += result.overdriveBonus
        }
        if overdriveMovesRemaining > 0 {
            overdriveMovesRemaining -= 1
            if overdriveMovesRemaining == 0 { overdriveTier = 0 }
        }

        let closing = result.events.popLast()
        let cascade = result.cascades

        let activations = result.events.filter { $0.phase == .specialActivated }.flatMap(\.specialActivations)
        result.powerChain = activations.count
        let tier = RareMatchRules.overdriveTier(forChain: activations.count)
        if tier > 0 {
            // The heart is released when Overdrive starts and each time it climbs a tier. Extending
            // it only adds moves, so one Overdrive cannot go on feeding the next.
            let climbs = tier > overdriveTier
            overdriveTier = max(overdriveTier, tier)
            overdriveMovesRemaining = RareMatchRules.overdriveDuration
            let reward = RareReward(kind: .heartlightOverdrive, tier: overdriveTier,
                                    points: activations.map(\.point))
            result.rareRewards.append(reward)
            result.events.append(TurnEvent(
                phase: .rareReward, cascadeIndex: cascade, affected: Set(reward.points),
                board: board, blockers: blockers, rareReward: reward
            ))
            if climbs { releaseOverdriveHeart(tier: overdriveTier, cascade: cascade, into: &result) }
        }

        if cascade >= RareMatchRules.butterflyCascades, let point = plantButterfly() {
            result.events.append(TurnEvent(
                phase: .powersPlanted, cascadeIndex: cascade, affected: [], board: board, blockers: blockers,
                specialActivations: [SpecialActivation(point: point, power: .butterfly)], locks: locks
            ))
        }

        let gained = RareMatchRules.surgeCharge(forCreated: result.createdPower)
            + RareMatchRules.surgeCharge(forCascades: result.cascades)
        surgeCharge += min(RareMatchRules.maximumSurgeChargePerTurn, gained)
        if surgeCharge >= RareMatchRules.surgeCapacity {
            surgeCharge -= RareMatchRules.surgeCapacity
            if let reward = releasePrismaticSurge() {
                result.rareRewards.append(reward)
                result.events.append(TurnEvent(
                    phase: .rareReward, cascadeIndex: cascade, affected: Set(reward.points),
                    board: board, blockers: blockers, rareReward: reward
                ))
            }
        }

        if let closing {
            result.events.append(TurnEvent(phase: closing.phase, cascadeIndex: closing.cascadeIndex,
                                           affected: closing.affected, board: board, blockers: blockers))
        }
    }

    /// Overdrive's heart of light: it clears its shape, sets off the power gems inside,
    /// lets new jewels fall, and leaves power gems where it passed.
    private mutating func releaseOverdriveHeart(tier: Int, cascade: Int, into result: inout TurnResult) {
        let heart = RareMatchRules.overdriveHeart(tier: tier)
        let seeds = heart.filter { board[$0.row][$0.column] != nil || blockers[$0] != nil }
        guard !seeds.isEmpty else { return }
        let round = resolve(seeds: seeds, anchor: nil, original: board, isPowered: true, after: cascade)
        result.score += round.score
        result.cleared.formUnion(round.cleared)
        result.collected.merge(round.collected, uniquingKeysWith: +)
        result.blockersCleared += round.blockersCleared
        result.locksOpened += round.locksOpened
        result.resolutionLimitReached = result.resolutionLimitReached || round.resolutionLimitReached
        result.boardPlayable = round.boardPlayable
        result.events.append(contentsOf: round.events.dropLast())

        let order: (GridPoint, GridPoint) -> Bool = { ($0.row, $0.column) < ($1.row, $1.column) }
        let plain = heart.filter { board[$0.row][$0.column]?.power == GemPower.none && locks[$0] == nil }.sorted(by: order)
        var planted: [SpecialActivation] = []
        for (point, power) in zip(plain.shuffled(using: &generator), RareMatchRules.overdriveGifts(tier: tier)) {
            guard let gem = board[point.row][point.column] else { continue }
            board[point.row][point.column] = Gem(kind: gem.kind, power: power, id: gem.id)
            planted.append(SpecialActivation(point: point, power: power))
        }
        guard !planted.isEmpty else { return }
        result.events.append(TurnEvent(phase: .powersPlanted, cascadeIndex: max(1, cascade), affected: [], board: board, blockers: blockers,
                                       specialActivations: planted, locks: locks))
    }

    private mutating func plantButterfly() -> GridPoint? {
        var plain: [GridPoint] = []
        for row in 0..<Self.size {
            for column in 0..<Self.size where board[row][column]?.power == GemPower.none && locks[GridPoint(row: row, column: column)] == nil {
                plain.append(GridPoint(row: row, column: column))
            }
        }
        guard let point = plain.randomElement(using: &generator), let gem = board[point.row][point.column] else { return nil }
        board[point.row][point.column] = Gem(kind: gem.kind, power: .butterfly, id: gem.id)
        return point
    }

    /// The cells butterflies are drawn to, most useful first. Deterministic, so the
    /// same board always sends them to the same place.
    private func butterflyTargets(_ count: Int, avoiding taken: Set<GridPoint>, salt: UInt64) -> [GridPoint] {
        let order: (GridPoint, GridPoint) -> Bool = { ($0.row, $0.column) < ($1.row, $1.column) }
        var picks = blockers.keys.filter { !taken.contains($0) }.sorted { a, b in
            (blockers[a] ?? 0, a.row, a.column) < (blockers[b] ?? 0, b.row, b.column)
        }
        picks += locks.keys.filter { !taken.contains($0) }.sorted(by: order)
        if picks.count < count {
            var plain: [GridPoint] = []
            for row in 0..<Self.size {
                for column in 0..<Self.size {
                    let point = GridPoint(row: row, column: column)
                    if board[row][column] != nil, locks[point] == nil, !taken.contains(point) { plain.append(point) }
                }
            }
            func scatter(_ point: GridPoint) -> UInt64 {
                (UInt64(point.row * 8 + point.column + 1) &* 0x9E3779B97F4A7C15) ^ (salt &* 0xBF58476D1CE4E5B9)
            }
            picks += plain.sorted { scatter($0) < scatter($1) }
        }
        return Array(picks.prefix(count))
    }

    /// Transforms plain jewels in place. Colour and identity are preserved, so a
    /// settled board stays settled and renderers can animate the same nodes.
    private mutating func releasePrismaticSurge() -> RareReward? {
        let plain = (0..<Self.size).flatMap { row in
            (0..<Self.size).compactMap { column -> GridPoint? in
                board[row][column]?.power == GemPower.none && locks[GridPoint(row: row, column: column)] == nil
                    ? GridPoint(row: row, column: column) : nil
            }
        }
        guard !plain.isEmpty else { return nil }
        surgesReleased += 1
        let tier = min(3, surgesReleased)
        let targets = plain.shuffled(using: &generator)
            .prefix(RareMatchRules.surgeTransformCount(tier: tier))
        let cycle: [GemPower] = [.row, .column, .bomb]
        var powers: [GemPower] = []
        for (index, point) in targets.enumerated() {
            guard let gem = board[point.row][point.column] else { continue }
            let power = cycle[index % cycle.count]
            board[point.row][point.column] = Gem(kind: gem.kind, power: power, id: gem.id)
            powers.append(power)
        }
        return RareReward(kind: .prismaticSurge, tier: tier, points: Array(targets), powers: powers)
    }

    private static func blast(around center: GridPoint, radius: Int, trimmingCorners: Bool) -> Set<GridPoint> {
        var cells = Set<GridPoint>()
        for row in max(0, center.row - radius)...min(size - 1, center.row + radius) {
            for column in max(0, center.column - radius)...min(size - 1, center.column + radius) {
                if trimmingCorners && abs(row - center.row) == radius && abs(column - center.column) == radius { continue }
                cells.insert(GridPoint(row: row, column: column))
            }
        }
        return cells
    }

    /// What two power gems clear together. `second` is where the player's finger went, and the force is centred there;
    /// `a` lies at `second` after the swap and `b` at `first`. Every pair keeps the reach of both its halves:
    /// lines run the whole board, blasts are round, and a blast on a line makes the line three wide.
    private func comboArea(_ first: GridPoint, _ second: GridPoint, _ a: GemPower, _ b: GemPower) -> Set<GridPoint> {
        var points: Set<GridPoint> = [first, second]
        let pair = [a, b], center = second, line = 0..<Self.size
        func rows(_ row: Int, wide: Int) { for near in (row - wide)...(row + wide) { points.formUnion(line.map { GridPoint(row: near, column: $0) }) } }
        func columns(_ column: Int, wide: Int) { for near in (column - wide)...(column + wide) { points.formUnion(line.map { GridPoint(row: $0, column: near) }) } }
        let lines = pair.contains(.row) || pair.contains(.column) || pair.contains(.star)
        if pair.contains(.heartlight) {
            // The largest blast. A line gem sends it across the board; two of them leave no corner standing.
            points.formUnion(Self.blast(around: center, radius: 3, trimmingCorners: a != b))
            if pair.contains(.row) || pair.contains(.star) { rows(center.row, wide: 1) }
            if pair.contains(.column) || pair.contains(.star) { columns(center.column, wide: 1) }
        } else if pair.contains(.star) || (pair.contains(.bomb) && lines) {
            rows(center.row, wide: 1)
            columns(center.column, wide: 1)
        } else if pair.contains(.bomb) {
            points.formUnion(Self.blast(around: center, radius: 2, trimmingCorners: false))
        } else if a == .row && b == .row {
            rows(center.row, wide: 1)
        } else if a == .column && b == .column {
            columns(center.column, wide: 1)
        } else if lines {
            // One of each: a clean cross through the two gems.
            rows(a == .row ? second.row : first.row, wide: 0)
            columns(a == .column ? second.column : first.column, wide: 0)
        } else {
            points.formUnion(Self.blast(around: center, radius: 1, trimmingCorners: false))
        }
        return points.filter(Self.isInside)
    }

    /// `isPowered` marks a booster, which opens chains and briars like a power jewel.
    /// `charge` is a power fired from a cell without a jewel, such as an obstacle.
    private mutating func resolve(seeds: Set<GridPoint>, anchor: GridPoint?, original: [[Gem?]],
                                  isPowered: Bool = false, charge: SpecialActivation? = nil, after earlier: Int = 0) -> TurnResult {
        var result = TurnResult(isValid: true)
        var pending = seeds
        // A wave that follows others in the same turn goes on counting where they stopped.
        var chain = earlier
        let first = earlier + 1
        while !pending.isEmpty && chain < earlier + resolutionWaveLimit {
            chain += 1
            result.cascades = chain
            result.events.append(TurnEvent(
                phase: .cascadeStarted, cascadeIndex: chain,
                affected: pending, board: board, blockers: blockers
            ))

            var flights: [GridPoint: [GridPoint]] = [:]
            var expanded = expandSpecials(pending, flights: &flights)
            var activations = expanded.compactMap { point -> SpecialActivation? in
                guard let gem = board[point.row][point.column], gem.power != .none else { return nil }
                return SpecialActivation(point: point, power: gem.power, targets: flights[point] ?? [])
            }.sorted { ($0.point.row, $0.point.column) < ($1.point.row, $1.point.column) }
            if chain == first, let charge { activations.insert(charge, at: 0) }
            let powered = !activations.isEmpty || (isPowered && chain == first)
            if !activations.isEmpty {
                result.events.append(TurnEvent(
                    phase: .specialActivated, cascadeIndex: chain,
                    affected: Set(activations.map(\.point)), board: board,
                    blockers: blockers, specialActivations: activations
                ))
            }

            expanded.formUnion(thornBurst(from: expanded, activations: activations))

            // A held jewel is loosened instead of cleared.
            let touched = expanded
            let lockChanges = loosenLocks(touchedBy: touched, powered: powered)
            expanded.subtract(lockChanges.map(\.point))
            expanded.subtract(locks.keys)
            let opened = lockChanges.filter { $0.remainingLayers == 0 }.count
            result.locksOpened += opened
            result.score += opened * LockRules.scorePerOpening

            for point in expanded {
                guard let gem = board[point.row][point.column] else { continue }
                result.collected[gem.kind, default: 0] += 1
            }
            result.cleared.formUnion(expanded)
            let gemCount = expanded.reduce(into: 0) { count, point in
                if board[point.row][point.column] != nil { count += 1 }
            }
            result.score += gemCount * 60 * chain

            let blockersBefore = blockers
            result.blockersCleared += damageBlockers(
                affectedBy: touched,
                opensChains: powered || gemCount >= BlockerRules.chainClearSize,
                shattering: activations.filter { $0.power == .heartlight }
                    .reduce(into: Set<GridPoint>()) {
                        $0.formUnion(Self.blast(around: $1.point, radius: 2, trimmingCorners: true))
                    }
            )
            let blockerChanges = Set(blockersBefore.keys).union(blockers.keys).compactMap { point -> BlockerChange? in
                let before = blockersBefore[point] ?? 0
                let after = blockers[point] ?? 0
                guard before != after else { return nil }
                return BlockerChange(point: point, previousHitPoints: before, remainingHitPoints: after)
            }.sorted { ($0.point.row, $0.point.column) < ($1.point.row, $1.point.column) }
            if !blockerChanges.isEmpty || !lockChanges.isEmpty {
                result.events.append(TurnEvent(
                    phase: .blockersDamaged, cascadeIndex: chain,
                    affected: Set(blockerChanges.map(\.point)), board: board,
                    blockers: blockers, blockerChanges: blockerChanges, lockChanges: lockChanges, locks: locks
                ))
            }

            result.events.append(TurnEvent(
                phase: .matchCleared, cascadeIndex: chain,
                affected: expanded, board: board, blockers: blockers, locks: locks
            ))

            let boardBeforeDrop = board
            clearAndDrop(expanded)
            let positionsBefore = identityPositions(in: boardBeforeDrop)
            let positionsAfter = identityPositions(in: board)
            let movements = positionsBefore.compactMap { identity, from -> GemMovement? in
                guard let to = positionsAfter[identity], to != from else { return nil }
                return GemMovement(identity: identity, from: from, to: to)
            }.sorted {
                ($0.from.column, $0.from.row, $0.to.row) < ($1.from.column, $1.from.row, $1.to.row)
            }
            result.events.append(TurnEvent(
                phase: .gemsFell, cascadeIndex: chain,
                affected: Set(movements.map(\.to)), board: board,
                blockers: blockers, gemMovements: movements
            ))

            let boardBeforeRefill = board
            refill()
            let spawned = spawnedGems(from: boardBeforeRefill, to: board)
            result.events.append(TurnEvent(
                phase: .gemsSpawned, cascadeIndex: chain,
                affected: Set(spawned.map(\.point)), board: board,
                blockers: blockers, spawnedGems: spawned
            ))
            // Retained as a compatibility checkpoint for existing renderers and tools.
            result.events.append(TurnEvent(
                phase: .boardRefilled, cascadeIndex: chain,
                affected: expanded, board: board, blockers: blockers
            ))
            pending = matches(in: board)
        }
        result.resolutionLimitReached = !pending.isEmpty
        let positionsBeforeRecovery = identityPositions(in: board)
        result.boardPlayable = ensurePlayable()
        let positionsAfterRecovery = identityPositions(in: board)
        let recoveryMovements = positionsBeforeRecovery.compactMap { identity, from -> GemMovement? in
            guard let to = positionsAfterRecovery[identity], to != from else { return nil }
            return GemMovement(identity: identity, from: from, to: to)
        }.sorted {
            ($0.from.column, $0.from.row, $0.to.row) < ($1.from.column, $1.from.row, $1.to.row)
        }
        if !recoveryMovements.isEmpty {
            result.events.append(TurnEvent(
                phase: .boardRecovered, cascadeIndex: chain,
                affected: Set(recoveryMovements.flatMap { [$0.from, $0.to] }),
                board: board, blockers: blockers, gemMovements: recoveryMovements
            ))
        }
        let gifts = unwrapPresents()
        if !gifts.isEmpty {
            result.events.append(TurnEvent(phase: .powersPlanted, cascadeIndex: chain, affected: [], board: board, blockers: blockers,
                                           specialActivations: gifts, locks: locks))
        }
        result.events.append(TurnEvent(phase: .turnCompleted, cascadeIndex: chain, affected: [], board: board, blockers: blockers))
        return result
    }

    /// A Stone Blossom sets a butterfly free; a Crystal Crate holds a star or a bomb.
    /// Each lands on the nearest plain jewel, once the board has settled.
    private mutating func unwrapPresents() -> [SpecialActivation] {
        defer { unwrapped = []; unwrappedCells = [] }
        var made: [SpecialActivation] = []
        for (kind, cell) in zip(unwrapped, unwrappedCells) {
            let near = (0..<Self.size * Self.size).map { GridPoint(row: $0 / Self.size, column: $0 % Self.size) }.filter {
                blockers[$0] == nil && locks[$0] == nil && board[$0.row][$0.column]?.power == GemPower.none
            }.min { a, b in
                let first = abs(a.row - cell.row) + abs(a.column - cell.column), second = abs(b.row - cell.row) + abs(b.column - cell.column)
                return first == second ? (a.row, a.column) < (b.row, b.column) : first < second
            }
            guard let near, let gem = board[near.row][near.column] else { continue }
            let power: GemPower = kind == .blossom ? .butterfly : ((cell.row + cell.column).isMultiple(of: 2) ? .star : .bomb)
            board[near.row][near.column] = Gem(kind: gem.kind, power: power, id: gem.id)
            made.append(SpecialActivation(point: near, power: power))
        }
        return made
    }

    private func identityPositions(in grid: [[Gem?]]) -> [GemIdentity: GridPoint] {
        var positions: [GemIdentity: GridPoint] = [:]
        for row in 0..<Self.size {
            for column in 0..<Self.size {
                if let gem = grid[row][column] {
                    positions[gem.id] = GridPoint(row: row, column: column)
                }
            }
        }
        return positions
    }

    private func spawnedGems(from previous: [[Gem?]], to current: [[Gem?]]) -> [GemSpawn] {
        var spawned: [GemSpawn] = []
        for row in 0..<Self.size {
            for column in 0..<Self.size where previous[row][column] == nil {
                guard let gem = current[row][column] else { continue }
                spawned.append(GemSpawn(
                    identity: gem.id, kind: gem.kind, power: gem.power,
                    point: GridPoint(row: row, column: column)
                ))
            }
        }
        return spawned.sorted { ($0.point.column, $0.point.row) < ($1.point.column, $1.point.row) }
    }

    private func expandSpecials(_ seeds: Set<GridPoint>, flights: inout [GridPoint: [GridPoint]]) -> Set<GridPoint> {
        var expanded = seeds
        let order: (GridPoint, GridPoint) -> Bool = { ($0.row, $0.column) > ($1.row, $1.column) }
        var queue = seeds.sorted(by: order)
        var butterflies: [GridPoint] = []
        // Butterflies wait until every other power has spread, so none flies to a cell that is already clearing.
        while let point = queue.popLast() ?? butterflies.popLast() {
            guard Self.isInside(point), let gem = board[point.row][point.column], gem.power != .none else { continue }
            var extra = Set<GridPoint>()
            if gem.power == .butterfly {
                if !queue.isEmpty { butterflies.append(point); continue }
                let targets = butterflyTargets(RareMatchRules.butterflyTargets, avoiding: expanded, salt: gem.id.sequence)
                flights[point] = targets
                extra.formUnion(targets)
            } else {
                extra = area(of: gem.power, at: point, kind: gem.kind)
            }
            for next in extra.sorted(by: order) where !expanded.contains(next) {
                expanded.insert(next)
                queue.append(next)
            }
        }
        return expanded
    }

    /// Every cell a power reaches on its own.
    private func area(of power: GemPower, at point: GridPoint, kind: GemKind) -> Set<GridPoint> {
        let line = 0..<Self.size
        switch power {
        case .none, .butterfly: return []
        case .row: return Set(line.map { GridPoint(row: point.row, column: $0) })
        case .column: return Set(line.map { GridPoint(row: $0, column: point.column) })
        case .star: return Set(line.flatMap { [GridPoint(row: point.row, column: $0), GridPoint(row: $0, column: point.column)] })
        case .prism: return cells(of: [kind])
        case .swirl: return cells(of: [kind, busiestKind(besides: kind)])
        case .bomb: return Self.blast(around: point, radius: 1, trimmingCorners: false)
        case .heartlight: return Self.blast(around: point, radius: 2, trimmingCorners: true)
        }
    }

    private func cells(of kinds: Set<GemKind>) -> Set<GridPoint> {
        Set((0..<Self.size).flatMap { row in
            (0..<Self.size).compactMap { column in
                board[row][column].flatMap { kinds.contains($0.kind) ? GridPoint(row: row, column: column) : nil }
            }
        })
    }

    private func busiestKind(besides kind: GemKind) -> GemKind {
        let counts = board.joined().reduce(into: [GemKind: Int]()) { if let gem = $1, gem.kind != kind { $0[gem.kind, default: 0] += 1 } }
        return GemKind.allCases.max { (counts[$0] ?? 0) < (counts[$1] ?? 0) } ?? kind
    }

    /// Jewels where a carried power does the most good: on, or right beside, what is still needed.
    private func landingCells(_ count: Int, avoiding taken: Set<GridPoint>, salt: UInt64) -> Set<GridPoint> {
        var cells = Set<GridPoint>()
        func isFree(_ point: GridPoint) -> Bool {
            blockers[point] == nil && locks[point] == nil && board[point.row][point.column]?.power == GemPower.none
                && !taken.contains(point) && !cells.contains(point)
        }
        for goal in butterflyTargets(Self.size * Self.size, avoiding: taken, salt: salt) where cells.count < count {
            if let cell = ([goal] + Self.neighbors(of: goal)).first(where: isFree) { cells.insert(cell) }
        }
        return cells
    }

    /// Blockers inside a Heartlight blast (`shattering`) take two hits instead of one.
    private mutating func damageBlockers(affectedBy cleared: Set<GridPoint>, opensChains: Bool = true, shattering: Set<GridPoint> = []) -> Int {
        var hit = Set<GridPoint>()
        for point in cleared {
            if blockers[point] != nil {
                hit.insert(point)
                // A hammer aimed at an obstacle strikes that obstacle alone.
                if cleared.count == 1 { continue }
            }
            for delta in [(-1, 0), (1, 0), (0, -1), (0, 1)] {
                let neighbor = GridPoint(row: point.row + delta.0, column: point.column + delta.1)
                if blockers[neighbor] != nil { hit.insert(neighbor) }
            }
        }
        var removed = 0
        for point in hit {
            guard let hp = blockers[point] else { continue }
            if blockerKinds[point] == .chain && !opensChains { continue }
            let damage = shattering.contains(point) ? 2 : 1
            if hp <= damage {
                if let kind = blockerKinds[point], kind.holdsPower { unwrapped.append(kind); unwrappedCells.append(point) }
                blockers.removeValue(forKey: point); blockerKinds.removeValue(forKey: point); removed += 1
            }
            else { blockers[point] = hp - damage }
        }
        return removed
    }

    private mutating func adoptKinds(_ kinds: [GridPoint: BlockerKind]) {
        blockerKinds = kinds.filter { blockers[$0.key] != nil && $0.value != .ice }
        honeyLimit = blockerKinds.values.filter { $0 == .honey }.count
        if honeyLimit > 0 { honeyLimit += BlockerRules.honeyExtraCells }
    }

    private static func neighbors(of point: GridPoint) -> [GridPoint] {
        [(-1, 0), (1, 0), (0, -1), (0, 1)]
            .map { GridPoint(row: point.row + $0.0, column: point.column + $0.1) }
            .filter(isInside)
    }

    /// Jewels swept up by thorns that this wave is about to cut through.
    private func thornBurst(from cleared: Set<GridPoint>, activations: [SpecialActivation]) -> Set<GridPoint> {
        guard blockerKinds.values.contains(.thorn) else { return [] }
        var burst = Set<GridPoint>()
        for (point, kind) in blockerKinds where kind == .thorn && blockers[point] == 1 {
            let touched = cleared.contains(point) || Self.neighbors(of: point).contains(where: cleared.contains)
            guard touched else { continue }
            // Power jewels are left alone: a burst must never waste one.
            burst.formUnion(Self.neighbors(of: point).filter {
                blockers[$0] == nil && board[$0.row][$0.column]?.power == GemPower.none
            })
        }
        return burst
    }

    /// End of a player's turn: untouched moss thickens and neglected honey spreads.
    private mutating func evolveBlockers(in result: inout TurnResult) {
        guard result.isValid, !blockerKinds.isEmpty else { return }
        let touched = Set(result.events.flatMap(\.blockerChanges).map(\.point))
        var changes: [BlockerChange] = []
        let order: (GridPoint, GridPoint) -> Bool = { ($0.row, $0.column) < ($1.row, $1.column) }

        for point in blockerKinds.keys.sorted(by: order) where blockerKinds[point] == .moss && !touched.contains(point) {
            let layers = blockers[point] ?? 0
            guard layers > 0, layers < BlockerRules.mossMaximumLayers else { continue }
            blockers[point] = layers + 1
            changes.append(BlockerChange(point: point, previousHitPoints: layers, remainingHitPoints: layers + 1))
        }

        let honey = blockerKinds.keys.filter { blockerKinds[$0] == .honey }.sorted(by: order)
        // `touched` still lists honey that was cleared this turn, which also keeps it calm.
        let honeyTouched = result.events.contains { event in
            event.blockerChanges.contains { $0.remainingHitPoints == 0 || blockerKinds[$0.point] == .honey }
        }
        if !honey.isEmpty, !honeyTouched, honey.count < honeyLimit {
            let options = Set(honey.flatMap(Self.neighbors(of:))).filter {
                blockers[$0] == nil && locks[$0] == nil && board[$0.row][$0.column]?.power == GemPower.none
            }.sorted(by: order)
            if let target = options.randomElement(using: &generator) {
                let covered = board[target.row][target.column]
                board[target.row][target.column] = nil
                blockers[target] = 1
                blockerKinds[target] = .honey
                if hasPossibleMoves() {
                    changes.append(BlockerChange(point: target, previousHitPoints: 0, remainingHitPoints: 1))
                } else {
                    // Honey may slow a player down but never locks the board.
                    blockers[target] = nil
                    blockerKinds[target] = nil
                    board[target.row][target.column] = covered
                }
            }
        }
        guard !changes.isEmpty else { return }
        let closing = result.events.popLast()
        result.events.append(TurnEvent(
            phase: .blockersEvolved, cascadeIndex: result.cascades, affected: Set(changes.map(\.point)),
            board: board, blockers: blockers, blockerChanges: changes
        ))
        if let closing {
            result.events.append(TurnEvent(phase: closing.phase, cascadeIndex: closing.cascadeIndex,
                                           affected: closing.affected, board: board, blockers: blockers))
        }
    }

    /// Turns one plain jewel into a Heartlight jewel, as help after repeated defeats.
    @discardableResult
    public mutating func grantHeartlight() -> GridPoint? {
        var plain: [GridPoint] = []
        for row in 0..<Self.size {
            for column in 0..<Self.size where board[row][column]?.power == GemPower.none && locks[GridPoint(row: row, column: column)] == nil {
                plain.append(GridPoint(row: row, column: column))
            }
        }
        plain.sort { (first: GridPoint, second: GridPoint) -> Bool in
            let a = abs(first.row - 4) + abs(first.column - 4), b = abs(second.row - 4) + abs(second.column - 4)
            return a == b ? (first.row, first.column) < (second.row, second.column) : a < b
        }
        guard let point = plain.first, let gem = board[point.row][point.column] else { return nil }
        board[point.row][point.column] = Gem(kind: gem.kind, power: .heartlight, id: gem.id)
        return point
    }

    /// Applies the rules in `LockKind`. A lock loses at most one layer per wave.
    private mutating func loosenLocks(touchedBy cleared: Set<GridPoint>, powered: Bool) -> [LockChange] {
        guard !locks.isEmpty else { return [] }
        let leaving = cleared.filter { locks[$0] == nil && board[$0.row][$0.column] != nil }
        var changes: [LockChange] = []
        for (point, lock) in locks.sorted(by: { ($0.key.row, $0.key.column) < ($1.key.row, $1.key.column) }) {
            let beside = Self.neighbors(of: point).filter(leaving.contains)
            let opens: Bool
            if cleared.contains(point) { opens = true } else {
                switch lock.kind {
                case .chain: opens = false
                case .ice: opens = !beside.isEmpty
                case .honey: opens = beside.contains { board[$0.row][$0.column]?.kind == board[point.row][point.column]?.kind }
                case .vine: opens = !beside.isEmpty && (powered || leaving.count >= LockRules.vineClearSize)
                }
            }
            guard opens else { continue }
            let remaining = lock.layers - 1
            locks[point] = remaining > 0 ? JewelLock(kind: lock.kind, layers: remaining) : nil
            changes.append(LockChange(point: point, kind: lock.kind, remainingLayers: remaining))
        }
        return changes
    }

    private mutating func clearAndDrop(_ points: Set<GridPoint>) {
        for point in points where Self.isInside(point) && blockers[point] == nil {
            board[point.row][point.column] = nil
        }
        for col in 0..<Self.size {
            var segment: [Int] = []
            for row in (0..<Self.size).reversed() {
                let point = GridPoint(row: row, column: col)
                // Obstacles and held jewels both keep what is above them from falling past.
                if blockers[point] != nil || locks[point] != nil || voids.contains(point) {
                    compact(segment, column: col)
                    segment.removeAll(keepingCapacity: true)
                } else {
                    segment.append(row)
                }
            }
            compact(segment, column: col)
        }
    }

    private mutating func compact(_ rows: [Int], column: Int) {
        let survivors = rows.compactMap { board[$0][column] }
        for row in rows { board[row][column] = nil }
        for (index, gem) in survivors.enumerated() {
            board[rows[index]][column] = gem
        }
    }

    private mutating func refill() {
        for row in 0..<Self.size {
            for col in 0..<Self.size {
                let point = GridPoint(row: row, column: col)
                if holdsJewel(point) && board[row][col] == nil {
                    let kind: GemKind
                    if refillScriptCursor < refillScript.count {
                        kind = refillScript[refillScriptCursor]
                        refillScriptCursor += 1
                    } else {
                        kind = spawn.draw(from: spawn.kinds, pity: pity, using: &generator)
                    }
                    board[row][col] = makeGem(kind: kind)
                }
            }
        }
    }

    /// Part of the board and not taken by an obstacle.
    private func holdsJewel(_ point: GridPoint) -> Bool { blockers[point] == nil && !voids.contains(point) }

    /// Leans the refill towards one colour until told otherwise. Boards, swaps and boosters are untouched.
    public mutating func lean(towards boost: PityBoost?) { pity = boost }

    /// What a player can see a swap do before making it: no refill, no luck.
    func preview(_ first: GridPoint, _ second: GridPoint) -> SwapPreview {
        var trial = self
        guard let a = board[first.row][first.column], let b = board[second.row][second.column] else { return SwapPreview() }
        trial.board[first.row][first.column] = b
        trial.board[second.row][second.column] = a
        var preview = SwapPreview(), seeds = trial.matches(in: trial.board)
        if a.power != .none || b.power != .none {
            if Set([a.power, b.power]).isSubset(of: [.prism, .swirl]) {
                seeds = trial.cells(of: Set(GemKind.allCases))
            } else if a.power == .prism || b.power == .prism {
                seeds.formUnion(trial.cells(of: [a.power == .prism ? b.kind : a.kind]))
            } else if a.power != .none, b.power != .none {
                seeds.formUnion(comboArea(first, second, a.power, b.power).filter(Self.isInside))
            } else {
                seeds.insert(a.power != .none ? second : first)
            }
            preview.firesPower = true
        } else {
            for point in [first, second] {
                let square = trial.squareCells(containing: point, in: trial.board)
                seeds.formUnion(square)
                if seeds.contains(point) || !square.isEmpty, preview.created == .none { preview.created = trial.createdPower(at: point, square: square) }
            }
        }
        var flights: [GridPoint: [GridPoint]] = [:]
        let cleared = trial.expandSpecials(seeds, flights: &flights)
        for point in cleared {
            if let gem = trial.board[point.row][point.column], locks[point] == nil { preview.cleared[gem.kind, default: 0] += 1 }
            if blockers[point] != nil { preview.obstacles.insert(point) }
            if locks[point] != nil { preview.locks.insert(point) }
            for near in Self.neighbors(of: point) {
                if let kind = blockers[near].map({ _ in blockerKinds[near] ?? .ice }), kind != .chain || preview.firesPower || cleared.count >= BlockerRules.chainClearSize { preview.obstacles.insert(near) }
                if locks[near]?.kind == .ice { preview.locks.insert(near) }
            }
        }
        return preview
    }

    public mutating func activateHammer(at point: GridPoint) -> TurnResult {
        guard Self.isInside(point), blockers[point] != nil || board[point.row][point.column] != nil else { return TurnResult() }
        return resolve(seeds: [point], anchor: nil, original: board, isPowered: true)
    }

    // MARK: Boosters

    private func canEnchant(_ point: GridPoint) -> Bool {
        Self.isInside(point) && blockers[point] == nil && locks[point] == nil && board[point.row][point.column] != nil
    }

    /// Fires a power from any jewel: twin rockets use `.star`, the blast bomb `.bomb`.
    /// Aimed at a held jewel it breaks the whole lock first. It can also be aimed at an obstacle.
    public mutating func strike(_ power: GemPower, at point: GridPoint) -> TurnResult {
        if Self.isInside(point), blockers[point] != nil, power == .star || power == .bomb {
            return resolve(seeds: area(of: power, at: point, kind: .ruby), anchor: nil, original: board,
                           isPowered: true, charge: SpecialActivation(point: point, power: power))
        }
        guard Self.isInside(point), blockers[point] == nil, power != .none, let gem = board[point.row][point.column] else { return TurnResult() }
        let broken = locks.removeValue(forKey: point)
        if gem.power == .none { board[point.row][point.column] = Gem(kind: gem.kind, power: power, id: gem.id) }
        var result = resolve(seeds: [point], anchor: nil, original: board)
        if let broken, let index = result.events.firstIndex(where: { $0.phase == .matchCleared }) {
            let clear = result.events[index]
            result.locksOpened += 1
            result.score += LockRules.scorePerOpening
            result.events.insert(TurnEvent(phase: .blockersDamaged, cascadeIndex: clear.cascadeIndex, affected: [], board: clear.board, blockers: clear.blockers,
                                           lockChanges: [LockChange(point: point, kind: broken.kind, remainingLayers: 0)], locks: clear.locks), at: index)
        }
        return result
    }

    /// A swarm of butterflies. The landing cells come back in the first event.
    public mutating func releaseSwarm(_ count: Int = RareMatchRules.swarmTargets) -> TurnResult {
        let targets = butterflyTargets(count, avoiding: [], salt: generator.next())
        guard !targets.isEmpty else { return TurnResult() }
        return resolve(seeds: Set(targets), anchor: nil, original: board, isPowered: true)
    }

    /// The Golden Key: every lock on the board falls open and every obstacle takes one hit.
    /// The jewels that were held stay where they are, free to move.
    public mutating func turnKey() -> TurnResult {
        let held = locks, obstacles = Set(blockers.keys)
        guard !held.isEmpty || !obstacles.isEmpty else { return TurnResult() }
        locks = [:]
        let changes = held.keys.sorted { ($0.row, $0.column) < ($1.row, $1.column) }.map { LockChange(point: $0, kind: held[$0]?.kind ?? .chain, remainingLayers: 0) }
        var result: TurnResult
        if obstacles.isEmpty {
            result = TurnResult(isValid: true)
            result.cascades = 1
            result.boardPlayable = isPlayable
            for phase in [TurnEventPhase.cascadeStarted, .matchCleared, .gemsSpawned, .turnCompleted] {
                result.events.append(TurnEvent(phase: phase, cascadeIndex: 1, affected: [], board: board, blockers: blockers))
            }
        } else {
            result = resolve(seeds: obstacles, anchor: nil, original: board, isPowered: true)
        }
        if !changes.isEmpty, let index = result.events.firstIndex(where: { $0.phase == .matchCleared }) {
            let clear = result.events[index]
            result.events.insert(TurnEvent(phase: .blockersDamaged, cascadeIndex: clear.cascadeIndex, affected: [], board: clear.board, blockers: clear.blockers,
                                           lockChanges: changes, locks: [:]), at: index)
        }
        result.locksOpened += changes.count
        result.score += changes.count * LockRules.scorePerOpening
        return result
    }

    /// Five meteors. The first comes down where the player points, the others where they help
    /// most, never on top of each other. Each clears its cell and the four beside it.
    public mutating func meteorShower(at point: GridPoint) -> TurnResult {
        guard Self.isInside(point), !voids.contains(point), blockers[point] != nil || board[point.row][point.column] != nil else { return TurnResult() }
        var impacts = [point]
        for next in butterflyTargets(Self.size * Self.size, avoiding: [point], salt: generator.next()) where impacts.count < RareMatchRules.meteors {
            if impacts.allSatisfy({ abs($0.row - next.row) + abs($0.column - next.column) > 2 }) { impacts.append(next) }
        }
        let seeds = Set(impacts.flatMap { [$0] + Self.neighbors(of: $0) }).filter { blockers[$0] != nil || board[$0.row][$0.column] != nil }
        var result = resolve(seeds: seeds, anchor: nil, original: board, isPowered: true)
        result.impacts = impacts
        return result
    }

    /// The Heart Potion: Heartlight Overdrive begins at once, or climbs a tier when it is already running.
    public mutating func pourOverdrive() -> TurnResult {
        let tier = min(3, overdriveTier + 1), middle = GridPoint(row: 3, column: 3)
        var result = TurnResult(isValid: true)
        result.cascades = 1
        overdriveTier = tier
        overdriveMovesRemaining = RareMatchRules.overdriveDuration
        let reward = RareReward(kind: .heartlightOverdrive, tier: tier, points: [middle])
        result.rareRewards.append(reward)
        result.events.append(TurnEvent(phase: .rareReward, cascadeIndex: 1, affected: [middle], board: board, blockers: blockers, rareReward: reward))
        result.boardPlayable = isPlayable
        releaseOverdriveHeart(tier: tier, cascade: 0, into: &result)
        result.events.append(TurnEvent(phase: .turnCompleted, cascadeIndex: 1, affected: [], board: board, blockers: blockers, locks: locks))
        return result
    }

    /// Turns one jewel into a prism, ready to be swapped.
    public mutating func enchant(at point: GridPoint) -> TurnResult {
        guard canEnchant(point), let gem = board[point.row][point.column], gem.power != .prism else { return TurnResult() }
        board[point.row][point.column] = Gem(kind: gem.kind, power: .prism, id: gem.id)
        return planted([SpecialActivation(point: point, power: .prism)])
    }

    /// A present: a few plain jewels become power-ups that wait for the player.
    public mutating func openGift() -> TurnResult {
        var plain: [GridPoint] = []
        for row in 0..<Self.size {
            for column in 0..<Self.size where canEnchant(GridPoint(row: row, column: column)) && board[row][column]?.power == GemPower.none {
                plain.append(GridPoint(row: row, column: column))
            }
        }
        guard !plain.isEmpty else { return TurnResult() }
        return hide([GemPower.star, .bomb, .butterfly].shuffled(using: &generator), among: plain)
    }

    /// Power-ups chosen before the level, waiting on the board when it opens.
    /// They keep away from the edges, where a rocket or star would do less.
    public mutating func plantStart(_ powers: [GemPower]) -> TurnResult {
        var plain: [GridPoint] = []
        for row in 1..<(Self.size - 1) {
            for column in 1..<(Self.size - 1) where canEnchant(GridPoint(row: row, column: column)) && board[row][column]?.power == GemPower.none {
                plain.append(GridPoint(row: row, column: column))
            }
        }
        guard !powers.isEmpty, plain.count >= powers.count else { return TurnResult() }
        return hide(powers, among: plain)
    }

    private mutating func hide(_ powers: [GemPower], among plain: [GridPoint]) -> TurnResult {
        var made: [SpecialActivation] = []
        for (point, power) in zip(plain.shuffled(using: &generator), powers) {
            guard let gem = board[point.row][point.column] else { continue }
            board[point.row][point.column] = Gem(kind: gem.kind, power: power, id: gem.id)
            made.append(SpecialActivation(point: point, power: power))
        }
        return planted(made)
    }

    private func planted(_ made: [SpecialActivation]) -> TurnResult {
        var result = TurnResult(isValid: true)
        result.events = [
            TurnEvent(phase: .powersPlanted, cascadeIndex: 1, affected: [], board: board, blockers: blockers, specialActivations: made, locks: locks),
            TurnEvent(phase: .turnCompleted, cascadeIndex: 1, affected: [], board: board, blockers: blockers, locks: locks)
        ]
        return result
    }

    public mutating func activatePrism(kind: GemKind) -> TurnResult {
        var seeds = Set<GridPoint>()
        for row in 0..<Self.size {
            for col in 0..<Self.size where board[row][col]?.kind == kind {
                seeds.insert(GridPoint(row: row, column: col))
            }
        }
        // A prism with no matching colour is a no-op, not a successful activation.
        // Returning an invalid result prevents callers from charging a booster.
        guard !seeds.isEmpty else { return TurnResult() }
        return resolve(seeds: seeds, anchor: nil, original: board, isPowered: true)
    }

    /// Shuffles the movable cells and reports whether a playable stable board
    /// could be produced for the current blocker topology.
    @discardableResult
    public mutating func shuffle() -> Bool {
        // Shuffle is transactional: an impossible blocker topology must not
        // leave a partially randomized board or consume deterministic RNG state.
        let originalBoard = board
        let originalGenerator = generator
        let originalNextGemIdentity = nextGemIdentity
        let movable = (0..<Self.size).flatMap { row in
            (0..<Self.size).compactMap { col -> GridPoint? in
                let point = GridPoint(row: row, column: col)
                return holdsJewel(point) && locks[point] == nil ? point : nil
            }
        }
        let gems = movable.compactMap { board[$0.row][$0.column] }.shuffled(using: &generator)
        for (index, point) in movable.enumerated() { board[point.row][point.column] = gems[index] }
        guard ensurePlayable() else {
            board = originalBoard
            generator = originalGenerator
            nextGemIdentity = originalNextGemIdentity
            return false
        }
        return true
    }

    /// True only when the board is stable (no automatic matches) and at least one
    /// legal move exists. Blocker layouts that make play impossible are reported,
    /// never silently described as playable.
    public var isPlayable: Bool {
        matches(in: board).isEmpty && hasPossibleMoves()
    }

    /// Returns every legal adjacent swap in a stable row-major order.
    /// The ordering is part of the deterministic simulation contract: callers
    /// can implement reproducible policies without duplicating board rules.
    public func legalMoves() -> [(GridPoint, GridPoint)] {
        var moves: [(GridPoint, GridPoint)] = []
        for row in 0..<Self.size {
            for col in 0..<Self.size {
                let point = GridPoint(row: row, column: col)
                for next in [GridPoint(row: row, column: col + 1), GridPoint(row: row + 1, column: col)] where Self.isInside(next) {
                    guard blockers[point] == nil, blockers[next] == nil, locks[point] == nil, locks[next] == nil,
                          let first = board[row][col], let second = board[next.row][next.column] else { continue }
                    if first.power != .none || second.power != .none {
                        moves.append((point, next))
                        continue
                    }
                    var candidate = board
                    candidate[row][col] = second
                    candidate[next.row][next.column] = first
                    if !matches(in: candidate).isEmpty
                        || !squareCells(containing: point, in: candidate).isEmpty
                        || !squareCells(containing: next, in: candidate).isEmpty {
                        moves.append((point, next))
                    }
                }
            }
        }
        return moves
    }

    public func hasPossibleMoves() -> Bool {
        !legalMoves().isEmpty
    }

    /// The first legal move in the same stable ordering used by legalMoves().
    public func hint() -> (GridPoint, GridPoint)? {
        legalMoves().first
    }
    @discardableResult
    private mutating func ensurePlayable() -> Bool {
        if matches(in: board).isEmpty && hasPossibleMoves() { return true }
        for _ in 0..<100 {
            let movable = (0..<Self.size).flatMap { row in
                (0..<Self.size).compactMap { col -> GridPoint? in
                    let point = GridPoint(row: row, column: col)
                    return holdsJewel(point) && locks[point] == nil ? point : nil
                }
            }
            let gems = movable.compactMap { board[$0.row][$0.column] }.shuffled(using: &generator)
            for (index, point) in movable.enumerated() { board[point.row][point.column] = gems[index] }
            if matches(in: board).isEmpty && hasPossibleMoves() { return true }
        }
        for row in 0..<Self.size {
            for col in 0..<Self.size {
                let point = GridPoint(row: row, column: col)
                if holdsJewel(point) && locks[point] == nil {
                    let options = spawn.kinds.filter { kind in
                        let h = col >= 2 && board[row][col - 1]?.kind == kind && board[row][col - 2]?.kind == kind
                        let v = row >= 2 && board[row - 1][col]?.kind == kind && board[row - 2][col]?.kind == kind
                        return !h && !v
                    }
                    board[row][col] = makeGem(kind: spawn.draw(from: options, using: &generator))
                }
            }
        }
        return matches(in: board).isEmpty && hasPossibleMoves()
    }

    private func lineLength(at point: GridPoint, kind: GemKind, horizontal: Bool) -> Int {
        var count = 1
        let rowStep = horizontal ? 0 : 1
        let colStep = horizontal ? 1 : 0
        for direction in [-1, 1] {
            var row = point.row + rowStep * direction
            var col = point.column + colStep * direction
            while (0..<Self.size).contains(row) && (0..<Self.size).contains(col) && board[row][col]?.kind == kind {
                count += 1
                row += rowStep * direction
                col += colStep * direction
            }
        }
        return count
    }

    private static func isInside(_ point: GridPoint) -> Bool {
        (0..<Self.size).contains(point.row) && (0..<Self.size).contains(point.column)
    }
}
