/// A jewel that is still on the board but held in place. It cannot be swapped and
/// does not fall. It still counts towards a line of its own colour, and that always
/// loosens it. Each kind has one more way to open.
public enum LockKind: String, Codable, CaseIterable {
    /// Opens only when the jewel itself is matched, or a power-up strikes it.
    case chain
    /// Also cracks when anything clears beside it.
    case ice
    /// Also melts when its own colour clears beside it.
    case honey
    /// Also gives way when four or more jewels clear beside it.
    case vine

    public var displayName: String {
        switch self {
        case .chain: return "Chained Jewel"
        case .ice: return "Frozen Jewel"
        case .honey: return "Honeyed Jewel"
        case .vine: return "Briar Jewel"
        }
    }

    public var rule: String {
        switch self {
        case .chain: return "Match the chained jewel with its own colour to open the lock."
        case .ice: return "Match the jewel, or anything beside it, to crack the ice."
        case .honey: return "Match the jewel, or clear its colour beside it, to melt the honey."
        case .vine: return "Match the jewel, or clear four or more beside it, to cut the vines."
        }
    }
}

public struct JewelLock: Codable, Equatable {
    public let kind: LockKind
    public var layers: Int
    public init(kind: LockKind, layers: Int = 1) {
        self.kind = kind
        self.layers = min(LockRules.maximumLayers, max(1, layers))
    }
}

public struct LockChange: Equatable {
    public let point: GridPoint
    public let kind: LockKind
    public let remainingLayers: Int
    public init(point: GridPoint, kind: LockKind, remainingLayers: Int) {
        self.point = point
        self.kind = kind
        self.remainingLayers = remainingLayers
    }
}

public enum LockRules {
    public static let maximumLayers = 2
    public static let vineClearSize = 4
    public static let scorePerOpening = 120
}
