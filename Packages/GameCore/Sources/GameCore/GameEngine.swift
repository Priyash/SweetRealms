import Foundation

public enum GemKind: Int, CaseIterable, Codable {
    case ruby, sapphire, emerald, citrine, amethyst, pearl
}

public enum GemPower: String, Codable, Equatable {
    case none, row, column, prism, bomb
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
    case blockersDamaged
    case matchCleared
    case gemsFell
    case gemsSpawned
    case boardRefilled
    case boardRecovered
    case turnCompleted
}

public struct SpecialActivation: Equatable {
    public let point: GridPoint
    public let power: GemPower
    public init(point: GridPoint, power: GemPower) {
        self.point = point
        self.power = power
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

    public init(phase: TurnEventPhase, cascadeIndex: Int, affected: Set<GridPoint>,
                board: [[Gem?]], blockers: [GridPoint: Int],
                specialActivations: [SpecialActivation] = [],
                blockerChanges: [BlockerChange] = [],
                gemMovements: [GemMovement] = [],
                spawnedGems: [GemSpawn] = []) {
        self.phase = phase
        self.cascadeIndex = cascadeIndex
        self.affected = affected
        self.board = board
        self.blockers = blockers
        self.specialActivations = specialActivations
        self.blockerChanges = blockerChanges
        self.gemMovements = gemMovements
        self.spawnedGems = spawnedGems
    }
}

public struct TurnResult {
    public var cleared: Set<GridPoint> = []
    public var collected: [GemKind: Int] = [:]
    public var blockersCleared = 0
    public var score = 0
    public var cascades = 0
    public var createdPower: GemPower = .none
    public var isValid = false
    public var resolutionLimitReached = false
    public var boardPlayable = true
    public var events: [TurnEvent] = []
    public init(isValid: Bool = false) { self.isValid = isValid }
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
    private var generator: SeededGenerator
    private var resolutionWaveLimit: Int
    private var identityNamespace: UInt64
    private var nextGemIdentity: UInt64
    private var refillScript: [GemKind]
    private var refillScriptCursor: Int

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

    private enum CodingKeys: String, CodingKey { case board, blockers, generator, resolutionWaveLimit, identityNamespace, nextGemIdentity, refillScript, refillScriptCursor }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        board = try values.decode([[Gem?]].self, forKey: .board)
        blockers = try values.decode([GridPoint: Int].self, forKey: .blockers)
        generator = try values.decode(SeededGenerator.self, forKey: .generator)
        resolutionWaveLimit = max(0, min(30, try values.decodeIfPresent(Int.self, forKey: .resolutionWaveLimit) ?? 30))
        identityNamespace = try values.decodeIfPresent(UInt64.self, forKey: .identityNamespace) ?? 0x5357454554524541
        nextGemIdentity = try values.decodeIfPresent(UInt64.self, forKey: .nextGemIdentity) ?? 1
        refillScript = try values.decodeIfPresent([GemKind].self, forKey: .refillScript) ?? []
        refillScriptCursor = max(0, try values.decodeIfPresent(Int.self, forKey: .refillScriptCursor) ?? 0)
        normalizeGemIdentities()
    }

    public func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(board, forKey: .board)
        try values.encode(blockers, forKey: .blockers)
        try values.encode(generator, forKey: .generator)
        try values.encode(resolutionWaveLimit, forKey: .resolutionWaveLimit)
        try values.encode(identityNamespace, forKey: .identityNamespace)
        try values.encode(nextGemIdentity, forKey: .nextGemIdentity)
        try values.encode(refillScript, forKey: .refillScript)
        try values.encode(refillScriptCursor, forKey: .refillScriptCursor)
    }

    public init(blockers initialBlockers: [GridPoint: Int] = [:], seed: UInt64 = UInt64.random(in: UInt64.min...UInt64.max)) {
        generator = SeededGenerator(seed: seed)
        resolutionWaveLimit = 30
        identityNamespace = seed == 0 ? 0x5357454554524541 : seed
        nextGemIdentity = 1
        refillScript = []
        refillScriptCursor = 0
        blockers = initialBlockers.filter { Self.isInside($0.key) && $0.value > 0 }
        board = Array(repeating: Array(repeating: nil, count: Self.size), count: Self.size)
        for row in 0..<Self.size {
            for column in 0..<Self.size where blockers[GridPoint(row: row, column: column)] == nil {
                let choices = GemKind.allCases.filter { kind in
                    let horizontal = column >= 2 && board[row][column - 1]?.kind == kind && board[row][column - 2]?.kind == kind
                    let vertical = row >= 2 && board[row - 1][column]?.kind == kind && board[row - 2][column]?.kind == kind
                    return !horizontal && !vertical
                }
                board[row][column] = makeGem(kind: choices.randomElement(using: &generator) ?? .ruby)
            }
        }
        ensurePlayable()
    }

    public init(seedBoard: [[Gem?]], blockers: [GridPoint: Int] = [:], seed: UInt64 = 0xA11CE) {
        self.init(seedBoard: seedBoard, blockers: blockers, seed: seed, resolutionWaveLimit: 30)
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
              let firstGem = board[first.row][first.column],
              let secondGem = board[second.row][second.column] else { return TurnResult() }

        let original = board
        board[first.row][first.column] = secondGem
        board[second.row][second.column] = firstGem

        if firstGem.power != .none || secondGem.power != .none {
            var seeds = Set<GridPoint>()
            var forcedActivations: [SpecialActivation] = []
            var forcedActivationBoard: [[Gem?]]?
            if firstGem.power == .prism && secondGem.power == .prism {
                for row in 0..<Self.size {
                    for col in 0..<Self.size where board[row][col] != nil {
                        seeds.insert(GridPoint(row: row, column: col))
                    }
                }
            } else if firstGem.power == .prism || secondGem.power == .prism {
                let target = firstGem.power == .prism ? secondGem.kind : firstGem.kind
                let prismPoint = firstGem.power == .prism ? second : first
                let prismGem = board[prismPoint.row][prismPoint.column]
                forcedActivationBoard = board
                forcedActivations.append(SpecialActivation(point: prismPoint, power: .prism))
                board[prismPoint.row][prismPoint.column] = Gem(kind: target, id: prismGem?.id ?? .legacy)
                for row in 0..<Self.size {
                    for col in 0..<Self.size where board[row][col]?.kind == target {
                        seeds.insert(GridPoint(row: row, column: col))
                    }
                }
            } else if firstGem.power != .none && secondGem.power != .none {
                seeds.formUnion(comboArea(first, second, firstGem.power, secondGem.power))
            } else {
                let specialPoint = firstGem.power != .none ? second : first
                seeds.insert(specialPoint)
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
                ), at: min(2, result.events.count))
            }
            return result
        }

        let found = matches(in: board)
        guard !found.isEmpty else {
            board = original
            return TurnResult()
        }

        var result = TurnResult(isValid: true)
        var seeds = found
        let anchor = found.contains(second) ? second : first
        if let gem = board[anchor.row][anchor.column] {
            let horizontal = lineLength(at: anchor, kind: gem.kind, horizontal: true)
            let vertical = lineLength(at: anchor, kind: gem.kind, horizontal: false)
            let power: GemPower = horizontal >= 3 && vertical >= 3 ? .bomb
                : max(horizontal, vertical) >= 5 ? .prism
                : horizontal >= 4 ? .row
                : vertical >= 4 ? .column : .none
            if power != .none {
                board[anchor.row][anchor.column] = Gem(kind: gem.kind, power: power, id: gem.id)
                seeds.remove(anchor)
                result.createdPower = power
            }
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
        return result
    }

    private func comboArea(_ first: GridPoint, _ second: GridPoint, _ a: GemPower, _ b: GemPower) -> Set<GridPoint> {
        var points = Set<GridPoint>()
        let center = GridPoint(row: (first.row + second.row) / 2, column: (first.column + second.column) / 2)
        if (a == .row && b == .column) || (a == .column && b == .row) {
            for col in 0..<Self.size { points.insert(GridPoint(row: center.row, column: col)) }
            for row in 0..<Self.size { points.insert(GridPoint(row: row, column: center.column)) }
        } else if a == .bomb || b == .bomb {
            for row in max(0, center.row - 2)...min(Self.size - 1, center.row + 2) {
                for col in max(0, center.column - 2)...min(Self.size - 1, center.column + 2) {
                    points.insert(GridPoint(row: row, column: col))
                }
            }
        } else if a == .column && b == .column {
            for col in max(0, center.column - 1)...min(Self.size - 1, center.column + 1) {
                for row in 0..<Self.size { points.insert(GridPoint(row: row, column: col)) }
            }
        } else if a == .row && b == .row {
            for row in max(0, center.row - 1)...min(Self.size - 1, center.row + 1) {
                for col in 0..<Self.size { points.insert(GridPoint(row: row, column: col)) }
            }
        } else {
            for row in max(0, center.row - 1)...min(Self.size - 1, center.row + 1) {
                for col in max(0, center.column - 1)...min(Self.size - 1, center.column + 1) {
                    points.insert(GridPoint(row: row, column: col))
                }
            }
        }
        points.insert(first); points.insert(second)
        return points
    }

    private mutating func resolve(seeds: Set<GridPoint>, anchor: GridPoint?, original: [[Gem?]]) -> TurnResult {
        var result = TurnResult(isValid: true)
        var pending = seeds
        var chain = 0
        while !pending.isEmpty && chain < resolutionWaveLimit {
            chain += 1
            result.cascades = chain
            result.events.append(TurnEvent(
                phase: .cascadeStarted, cascadeIndex: chain,
                affected: pending, board: board, blockers: blockers
            ))

            let expanded = expandSpecials(pending)
            let activations = expanded.compactMap { point -> SpecialActivation? in
                guard let gem = board[point.row][point.column], gem.power != .none else { return nil }
                return SpecialActivation(point: point, power: gem.power)
            }.sorted { ($0.point.row, $0.point.column) < ($1.point.row, $1.point.column) }
            if !activations.isEmpty {
                result.events.append(TurnEvent(
                    phase: .specialActivated, cascadeIndex: chain,
                    affected: Set(activations.map(\.point)), board: board,
                    blockers: blockers, specialActivations: activations
                ))
            }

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
            result.blockersCleared += damageBlockers(affectedBy: expanded)
            let blockerChanges = Set(blockersBefore.keys).union(blockers.keys).compactMap { point -> BlockerChange? in
                let before = blockersBefore[point] ?? 0
                let after = blockers[point] ?? 0
                guard before != after else { return nil }
                return BlockerChange(point: point, previousHitPoints: before, remainingHitPoints: after)
            }.sorted { ($0.point.row, $0.point.column) < ($1.point.row, $1.point.column) }
            if !blockerChanges.isEmpty {
                result.events.append(TurnEvent(
                    phase: .blockersDamaged, cascadeIndex: chain,
                    affected: Set(blockerChanges.map(\.point)), board: board,
                    blockers: blockers, blockerChanges: blockerChanges
                ))
            }

            result.events.append(TurnEvent(
                phase: .matchCleared, cascadeIndex: chain,
                affected: expanded, board: board, blockers: blockers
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
        result.events.append(TurnEvent(phase: .turnCompleted, cascadeIndex: chain, affected: [], board: board, blockers: blockers))
        return result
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

    private func expandSpecials(_ seeds: Set<GridPoint>) -> Set<GridPoint> {
        var expanded = seeds
        var queue = Array(seeds)
        while let point = queue.popLast() {
            guard Self.isInside(point), let gem = board[point.row][point.column] else { continue }
            var extra = Set<GridPoint>()
            switch gem.power {
            case .none: break
            case .row:
                for col in 0..<Self.size { extra.insert(GridPoint(row: point.row, column: col)) }
            case .column:
                for row in 0..<Self.size { extra.insert(GridPoint(row: row, column: point.column)) }
            case .prism:
                for row in 0..<Self.size {
                    for col in 0..<Self.size where board[row][col]?.kind == gem.kind {
                        extra.insert(GridPoint(row: row, column: col))
                    }
                }
            case .bomb:
                for row in max(0, point.row - 1)...min(Self.size - 1, point.row + 1) {
                    for col in max(0, point.column - 1)...min(Self.size - 1, point.column + 1) {
                        extra.insert(GridPoint(row: row, column: col))
                    }
                }
            }
            for next in extra where !expanded.contains(next) {
                expanded.insert(next)
                queue.append(next)
            }
        }
        return expanded
    }

    private mutating func damageBlockers(affectedBy cleared: Set<GridPoint>) -> Int {
        var hit = Set<GridPoint>()
        for point in cleared {
            if blockers[point] != nil { hit.insert(point) }
            for delta in [(-1, 0), (1, 0), (0, -1), (0, 1)] {
                let neighbor = GridPoint(row: point.row + delta.0, column: point.column + delta.1)
                if blockers[neighbor] != nil { hit.insert(neighbor) }
            }
        }
        var removed = 0
        for point in hit {
            guard let hp = blockers[point] else { continue }
            if hp <= 1 { blockers.removeValue(forKey: point); removed += 1 }
            else { blockers[point] = hp - 1 }
        }
        return removed
    }

    private mutating func clearAndDrop(_ points: Set<GridPoint>) {
        for point in points where Self.isInside(point) && blockers[point] == nil {
            board[point.row][point.column] = nil
        }
        for col in 0..<Self.size {
            var segment: [Int] = []
            for row in (0..<Self.size).reversed() {
                let point = GridPoint(row: row, column: col)
                if blockers[point] != nil {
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
                if blockers[point] == nil && board[row][col] == nil {
                    let kind: GemKind
                    if refillScriptCursor < refillScript.count {
                        kind = refillScript[refillScriptCursor]
                        refillScriptCursor += 1
                    } else {
                        kind = GemKind.allCases.randomElement(using: &generator) ?? .ruby
                    }
                    board[row][col] = makeGem(kind: kind)
                }
            }
        }
    }

    public mutating func activateHammer(at point: GridPoint) -> TurnResult {
        guard Self.isInside(point), blockers[point] == nil, board[point.row][point.column] != nil else { return TurnResult() }
        let result = resolve(seeds: [point], anchor: nil, original: board)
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
        return resolve(seeds: seeds, anchor: nil, original: board)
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
                return blockers[point] == nil ? point : nil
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
                    guard blockers[point] == nil, blockers[next] == nil,
                          let first = board[row][col], let second = board[next.row][next.column] else { continue }
                    if first.power != .none || second.power != .none {
                        moves.append((point, next))
                        continue
                    }
                    var candidate = board
                    candidate[row][col] = second
                    candidate[next.row][next.column] = first
                    if !matches(in: candidate).isEmpty { moves.append((point, next)) }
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
                    return blockers[point] == nil ? point : nil
                }
            }
            let gems = movable.compactMap { board[$0.row][$0.column] }.shuffled(using: &generator)
            for (index, point) in movable.enumerated() { board[point.row][point.column] = gems[index] }
            if matches(in: board).isEmpty && hasPossibleMoves() { return true }
        }
        for row in 0..<Self.size {
            for col in 0..<Self.size {
                let point = GridPoint(row: row, column: col)
                if blockers[point] == nil {
                    let options = GemKind.allCases.filter { kind in
                        let h = col >= 2 && board[row][col - 1]?.kind == kind && board[row][col - 2]?.kind == kind
                        let v = row >= 2 && board[row - 1][col]?.kind == kind && board[row - 2][col]?.kind == kind
                        return !h && !v
                    }
                    board[row][col] = makeGem(kind: options.randomElement(using: &generator) ?? .ruby)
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
