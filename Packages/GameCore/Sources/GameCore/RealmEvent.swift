import Foundation

/// A timed celebration that runs on the device's own calendar. Every player sees
/// the same three, each repeats when it ends, and progress comes from normal play.
public struct RealmEvent: Codable, Equatable, Identifiable {
    public enum Kind: String, Codable, CaseIterable {
        case blossom, crystals, treasure

        public var title: String {
            switch self {
            case .blossom: return "Blossom Festival"
            case .crystals: return "Crystal Rush"
            case .treasure: return "Royal Treasure"
            }
        }
        /// How many days one run lasts, and the day of the cycle it starts on.
        var days: Int { self == .blossom ? 3 : (self == .crystals ? 2 : 7) }
        var offset: Int { self == .blossom ? 0 : (self == .crystals ? 1 : 4) }
        public var target: Int { self == .blossom ? 150 : (self == .crystals ? 25 : 6) }
        public var rewardCoins: Int { self == .blossom ? 2_400 : (self == .crystals ? 1_800 : 5_000) }
    }

    public let kind: Kind
    /// Which run of the event this is. A new run starts from zero.
    public let run: Int
    public var progress = 0
    public var claimed = false

    public var id: String { kind.rawValue }
    public var target: Int { kind.target }
    public var isComplete: Bool { progress >= target }

    public var detail: String {
        switch kind {
        case .blossom: return "Collect \(target) purple jewels"
        case .crystals: return "Break \(target) locks and obstacles"
        case .treasure: return "Win \(target) levels"
        }
    }

    public init(kind: Kind, run: Int) { self.kind = kind; self.run = run }

    private static let day = 86_400.0
    private static func run(of kind: Kind, at date: Date) -> Int {
        Int((date.timeIntervalSince1970 / day - Double(kind.offset)) / Double(kind.days))
    }

    public static func current(at date: Date) -> [RealmEvent] { Kind.allCases.map { RealmEvent(kind: $0, run: run(of: $0, at: date)) } }

    public var ends: Date { Date(timeIntervalSince1970: (Double(run + 1) * Double(kind.days) + Double(kind.offset)) * Self.day) }

    public func isRunning(at date: Date) -> Bool { Self.run(of: kind, at: date) == run }

    /// "2d 12h", "8h 20m" or "14m".
    public func timeLeft(at date: Date) -> String {
        let minutes = max(0, Int((ends.timeIntervalSince(date) / 60).rounded(.up)))
        if minutes >= 1_440 { return "\(minutes / 1_440)d \(minutes % 1_440 / 60)h" }
        return minutes >= 60 ? "\(minutes / 60)h \(minutes % 60)m" : "\(minutes)m"
    }

    public mutating func record(_ result: TurnResult) {
        switch kind {
        case .blossom: advance(result.collected[.amethyst] ?? 0)
        case .crystals: advance(result.blockersCleared + result.locksOpened)
        case .treasure: break
        }
    }

    public mutating func recordWin() { if kind == .treasure { advance(1) } }

    private mutating func advance(_ amount: Int) { progress = min(target, progress + max(0, amount)) }
}
