import Foundation

enum GemKind: Int, CaseIterable, Codable {
    case ruby, sapphire, emerald, citrine, amethyst, pearl

    var title: String {
        switch self {
        case .ruby: return "Ruby"
        case .sapphire: return "Sapphire"
        case .emerald: return "Emerald"
        case .citrine: return "Citrine"
        case .amethyst: return "Amethyst"
        case .pearl: return "Pearl"
        }
    }
}

enum GemPower: Codable, Equatable {
    case none
    case row
    case column
    case prism
}

struct Gem: Codable, Equatable {
    var kind: GemKind
    var power: GemPower = .none
}

struct GridPoint: Hashable, Codable {
    var row: Int
    var column: Int
}

struct TurnResult {
    var cleared: Set<GridPoint> = []
    var score: Int = 0
    var cascades: Int = 0
    var createdPower: GemPower = .none
    var isValid: Bool = false
}

struct GameEngine {
    static let size = 8
    private(set) var board: [[Gem?]]
    private var generator: SystemRandomNumberGenerator

    init() {
        generator = SystemRandomNumberGenerator()
        board = Array(repeating: Array(repeating: nil, count: Self.size), count: Self.size)
        for row in 0..<Self.size {
            for column in 0..<Self.size {
                board[row][column] = Gem(kind: availableKinds(for: row, column).randomElement(using: &generator) ?? .ruby)
            }
        }
    }

    init(seedBoard: [[Gem?]]) {
        generator = SystemRandomNumberGenerator()
        board = seedBoard
    }

    private func availableKinds(for row: Int, _ column: Int) -> [GemKind] {
        GemKind.allCases.filter { kind in
            let horizontal = column >= 2
                && board[row][column - 1]?.kind == kind
                && board[row][column - 2]?.kind == kind
            let vertical = row >= 2
                && board[row - 1][column]?.kind == kind
                && board[row - 2][column]?.kind == kind
            return !horizontal && !vertical
        }
    }

    func matches(in grid: [[Gem?]]) -> Set<GridPoint> {
        var found = Set<GridPoint>()
        for row in 0..<Self.size {
            var start = 0
            while start < Self.size {
                guard let kind = grid[row][start]?.kind else { start += 1; continue }
                var end = start + 1
                while end < Self.size && grid[row][end]?.kind == kind { end += 1 }
                if end - start >= 3 {
                    for column in start..<end { found.insert(GridPoint(row: row, column: column)) }
                }
                start = end
            }
        }
        for column in 0..<Self.size {
            var start = 0
            while start < Self.size {
                guard let kind = grid[start][column]?.kind else { start += 1; continue }
                var end = start + 1
                while end < Self.size && grid[end][column]?.kind == kind { end += 1 }
                if end - start >= 3 {
                    for row in start..<end { found.insert(GridPoint(row: row, column: column)) }
                }
                start = end
            }
        }
        return found
    }

    mutating func swap(_ first: GridPoint, _ second: GridPoint) -> TurnResult {
        guard isInside(first), isInside(second),
              abs(first.row - second.row) + abs(first.column - second.column) == 1 else { return TurnResult() }

        let original = board
        let temporary = board[first.row][first.column]
        board[first.row][first.column] = board[second.row][second.column]
        board[second.row][second.column] = temporary
        var matched = matches(in: board)
        if matched.isEmpty {
            board = original
            return TurnResult()
        }

        var result = TurnResult(isValid: true)
        let anchor = matched.contains(first) ? first : second
        if let anchorGem = board[anchor.row][anchor.column] {
            let horizontal = lineLength(at: anchor, kind: anchorGem.kind, horizontal: true)
            let vertical = lineLength(at: anchor, kind: anchorGem.kind, horizontal: false)
            let power: GemPower = max(horizontal, vertical) >= 5 ? .prism
                : horizontal >= 4 ? .row
                : vertical >= 4 ? .column : .none
            if power != .none {
                board[anchor.row][anchor.column] = Gem(kind: anchorGem.kind, power: power)
                matched.remove(anchor)
                result.createdPower = power
            }
        }
        var chain = 0
        while !matched.isEmpty && chain < 20 {
            chain += 1
            result.cascades = chain
            let expanded = expandedClears(for: matched)
            result.cleared.formUnion(expanded)
            let preservedSpecial = chain == 1 && result.createdPower != .none ? 1 : 0
            result.score += (expanded.count + preservedSpecial) * 60 * chain
            clearAndDrop(expanded)
            refill()
            matched = matches(in: board)
        }
        return result
    }

    mutating func activateHammer(at point: GridPoint) -> Int {
        guard isInside(point) else { return 0 }
        board[point.row][point.column] = nil
        clearAndDrop([point])
        refill()
        let chain = matches(in: board)
        if !chain.isEmpty { resolveFreeCascade() }
        return 180
    }

    mutating func activatePrism(kind: GemKind) -> Int {
        var points = Set<GridPoint>()
        for row in 0..<Self.size {
            for column in 0..<Self.size where board[row][column]?.kind == kind {
                points.insert(GridPoint(row: row, column: column))
            }
        }
        let count = points.count
        clearAndDrop(points)
        refill()
        resolveFreeCascade()
        return count * 100
    }

    mutating func shuffle() {
        var gems = board.flatMap { $0 }.compactMap { $0 }
        gems.shuffle(using: &generator)
        for row in 0..<Self.size {
            for column in 0..<Self.size {
                board[row][column] = gems.removeLast()
            }
        }
        if !matches(in: board).isEmpty { shuffle() }
    }

    private func isInside(_ point: GridPoint) -> Bool {
        (0..<Self.size).contains(point.row) && (0..<Self.size).contains(point.column)
    }

    private func lineLength(at point: GridPoint, kind: GemKind, horizontal: Bool) -> Int {
        var count = 1
        let rowStep = horizontal ? 0 : 1
        let colStep = horizontal ? 1 : 0
        for direction in [-1, 1] {
            var row = point.row + rowStep * direction
            var col = point.column + colStep * direction
            while (0..<Self.size).contains(row) && (0..<Self.size).contains(col)
                && board[row][col]?.kind == kind {
                count += 1
                row += rowStep * direction
                col += colStep * direction
            }
        }
        return count
    }

    private func expandedClears(for matched: Set<GridPoint>) -> Set<GridPoint> {
        var cleared = matched
        for point in matched {
            guard let gem = board[point.row][point.column] else { continue }
            switch gem.power {
            case .none: break
            case .row:
                for column in 0..<Self.size { cleared.insert(GridPoint(row: point.row, column: column)) }
            case .column:
                for row in 0..<Self.size { cleared.insert(GridPoint(row: row, column: point.column)) }
            case .prism:
                for row in 0..<Self.size {
                    for column in 0..<Self.size where board[row][column]?.kind == gem.kind {
                        cleared.insert(GridPoint(row: row, column: column))
                    }
                }
            }
        }
        return cleared
    }

    private mutating func clearAndDrop(_ points: Set<GridPoint>) {
        for point in points where isInside(point) {
            board[point.row][point.column] = nil
        }
        for column in 0..<Self.size {
            let survivors = (0..<Self.size).reversed().compactMap { row -> Gem? in
                board[row][column]
            }
            for row in 0..<Self.size { board[row][column] = nil }
            for (offset, gem) in survivors.enumerated() {
                board[Self.size - 1 - offset][column] = gem
            }
        }
    }

    private mutating func refill() {
        for row in 0..<Self.size {
            for column in 0..<Self.size where board[row][column] == nil {
                board[row][column] = Gem(kind: GemKind.allCases.randomElement(using: &generator) ?? .ruby)
            }
        }
    }

    private mutating func resolveFreeCascade() {
        var next = matches(in: board)
        var safety = 0
        while !next.isEmpty && safety < 20 {
            safety += 1
            let expanded = expandedClears(for: next)
            clearAndDrop(expanded)
            refill()
            next = matches(in: board)
        }
    }
}

