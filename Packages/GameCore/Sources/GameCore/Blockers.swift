/// What an obstacle does, not only how many hits it takes.
public enum BlockerKind: String, Codable, CaseIterable {
    /// Cracks when a match clears beside it.
    case ice
    /// Ignores small matches. Opens to a clear of four or more jewels, or a power-up.
    case chain
    /// Grows back one layer at the end of any turn in which it was not touched.
    case moss
    /// Creeps onto a neighbouring jewel when a turn passes without touching any honey.
    case honey
    /// Bursts when cut, clearing the jewels beside it.
    case thorn
    /// Blooms when a match clears beside it, and lets a butterfly go.
    case blossom
    /// A strong box. The last hit opens it and leaves a star or a bomb behind.
    case crate

    /// True for obstacles that give the player something when they open.
    var holdsPower: Bool { self == .blossom || self == .crate }

    public var displayName: String {
        switch self {
        case .ice: return "Frost Crystal"
        case .chain: return "Chained Stone"
        case .moss: return "Living Moss"
        case .honey: return "Creeping Honey"
        case .thorn: return "Thorn Knot"
        case .blossom: return "Stone Blossom"
        case .crate: return "Crystal Crate"
        }
    }

    public var rule: String {
        switch self {
        case .ice: return "Match beside it to crack the ice."
        case .chain: return "Only a match of four or more, or a power-up, breaks the chain."
        case .moss: return "Keep cutting: untouched moss grows back."
        case .honey: return "Touch any honey each turn, or it spreads."
        case .thorn: return "Cut it and it bursts, clearing the jewels around it."
        case .blossom: return "Match beside it to set a butterfly free."
        case .crate: return "Break it open to win a star or a bomb."
        }
    }
}

public enum BlockerRules {
    /// A chain opens to a clear of at least this many jewels in one wave.
    public static let chainClearSize = 4
    public static let mossMaximumLayers = 2
    /// Honey never covers more than this many cells beyond where it started,
    /// so a bad run slows a level down but cannot swallow the board.
    public static let honeyExtraCells = 4
}

/// Help that arrives after repeated defeats on the same level.
public enum FairPlay {
    public static func bonusMoves(afterLosses losses: Int) -> Int { losses < 2 ? 0 : min(6, (losses - 1) * 2) }
    public static func startsWithHeartlight(afterLosses losses: Int) -> Bool { losses >= 3 }
}
