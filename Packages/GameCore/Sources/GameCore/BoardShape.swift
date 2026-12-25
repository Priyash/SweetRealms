/// The outline of a board on the 8 × 8 grid. Each kingdom has its own family of shapes, and
/// every shape has its own panel in the asset catalogue (`Tools/Assets/board_panel.py`).
public enum BoardShape: String, Codable, CaseIterable {
    case square
    // Emerald Enchantment: things that grow.
    case clover, leaf, butterfly
    // Crystal Aurora: cut stone and ice.
    case gemstone, icicles, hourglass, snowflake, twinPrisms, lantern, crystal, palace
    // Celestial Kingdom: sky and crown.
    case cloud, crown, halo, star, heart, twinIsles, sunburst, throne

    /// `X` is a cell, `.` is not part of the board. Rows run from the top.
    public var rows: [String] {
        let full = "XXXXXXXX"
        switch self {
        case .square: return Array(repeating: full, count: 8)
        case .clover: return ["XXX..XXX", full, full, ".XXXXXX.", ".XXXXXX.", full, full, "XXX..XXX"]
        case .leaf: return ["...XXXXX", "..XXXXXX", ".XXXXXXX", full, full, "XXXXXXX.", "XXXXXX..", "XXXXX..."]
        case .butterfly: return ["XXX..XXX", full, full, ".XXXXXX.", "..XXXX..", ".XXXXXX.", full, "XXX..XXX"]
        case .gemstone: return ["..XXXX..", ".XXXXXX.", full, full, full, full, ".XXXXXX.", "..XXXX.."]
        case .icicles: return [full, full, full, full, full, full, "XX.XX.XX", "X..XX..X"]
        case .hourglass: return [full, full, ".XXXXXX.", "..XXXX..", "..XXXX..", ".XXXXXX.", full, full]
        case .snowflake: return ["XX.XX.XX", full, ".XXXXXX.", full, full, ".XXXXXX.", full, "XX.XX.XX"]
        case .twinPrisms: return ["XXX..XXX", "XXX..XXX", "XXX..XXX", full, full, "XXX..XXX", "XXX..XXX", "XXX..XXX"]
        case .lantern: return [".XXXXXX.", full, "XX.XX.XX", full, full, "XX.XX.XX", full, ".XXXXXX."]
        case .crystal: return ["...XX...", "..XXXX..", ".XXXXXX.", full, full, ".XXXXXX.", "..XXXX..", "...XX..."]
        case .palace: return ["XX.XX.XX", full, full, full, full, full, "XXX..XXX", "XXX..XXX"]
        case .cloud: return ["..XXX...", ".XXXXXX.", full, full, full, full, ".XXXXXX.", "..XX.XX."]
        case .crown: return ["X..XX..X", "XX.XX.XX", full, full, full, full, full, ".XXXXXX."]
        case .halo: return [".XXXXXX.", full, full, "XXX..XXX", "XXX..XXX", full, full, ".XXXXXX."]
        case .star: return ["...XX...", "..XXXX..", full, full, ".XXXXXX.", ".XXXXXX.", full, "XX....XX"]
        case .heart: return [".XX..XX.", full, full, full, full, ".XXXXXX.", "..XXXX..", "...XX..."]
        case .twinIsles: return ["XXXXXX..", "XXXXXX..", "XXXXXX..", full, full, "..XXXXXX", "..XXXXXX", "..XXXXXX"]
        case .sunburst: return ["..XXXX..", "..XXXX..", full, full, full, full, "..XXXX..", "..XXXX.."]
        case .throne: return ["XX.XX.XX", full, full, "XXX..XXX", full, full, full, ".XXXXXX."]
        }
    }

    /// The shape with exactly these gaps, or the square.
    public init(voids: Set<GridPoint>) { self = voids.isEmpty ? .square : Self.allCases.first { $0.voids == voids } ?? .square }

    public var voids: Set<GridPoint> { Self.voids(in: rows) }
    public var cells: [GridPoint] { Self.cells(in: rows) }

    /// The chapter whose look this shape belongs to; the square belongs to all of them.
    public var chapter: Int? {
        switch self {
        case .square: return nil
        case .clover, .leaf, .butterfly: return 1
        case .gemstone, .icicles, .hourglass, .snowflake, .twinPrisms, .lantern, .crystal, .palace: return 2
        case .cloud, .crown, .halo, .star, .heart, .twinIsles, .sunburst, .throne: return 3
        }
    }

    static func voids(in rows: [String]) -> Set<GridPoint> { Set(points(in: rows, where: { $0 != "X" })) }
    static func cells(in rows: [String]) -> [GridPoint] { points(in: rows, where: { $0 == "X" }) }

    private static func points(in rows: [String], where test: (Character) -> Bool) -> [GridPoint] {
        rows.enumerated().flatMap { row, line in line.enumerated().compactMap { test($1) ? GridPoint(row: row, column: $0) : nil } }
    }

    /// Every cell can be reached from every other, so a goal is never stranded.
    static func isConnected(_ rows: [String]) -> Bool {
        let all = Set(cells(in: rows))
        guard var queue = all.first.map({ [$0] }) else { return false }
        var seen = Set(queue)
        while let point = queue.popLast() {
            for step in [(-1, 0), (1, 0), (0, -1), (0, 1)] {
                let next = GridPoint(row: point.row + step.0, column: point.column + step.1)
                if all.contains(next), seen.insert(next).inserted { queue.append(next) }
            }
        }
        return seen.count == all.count
    }
}
