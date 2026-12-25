import Foundation

/// Three small goals that change every day and are met during normal play.
public struct DailyChallenge: Codable, Equatable, Identifiable {
    public enum Goal: String, Codable, CaseIterable {
        case jewels, powers, blockers, cascades, surges, wins
    }

    public let goal: Goal
    public let target: Int
    public let rewardCoins: Int
    public var progress = 0
    public var claimed = false

    public var id: String { goal.rawValue }
    public var isComplete: Bool { progress >= target }

    public var title: String {
        switch goal {
        case .jewels: return "Collect \(target) jewels"
        case .powers: return "Create \(target) power jewels"
        case .blockers: return "Clear \(target) obstacles"
        case .cascades: return "Make \(target) cascades"
        case .surges: return target == 1 ? "Release a Prismatic Surge" : "Release \(target) Prismatic Surges"
        case .wins: return target == 1 ? "Win a level" : "Win \(target) levels"
        }
    }

    public init(goal: Goal, target: Int, rewardCoins: Int) {
        self.goal = goal; self.target = target; self.rewardCoins = rewardCoins
    }

    /// The same calendar day gives every player the same three goals.
    public static func challenges(forDay day: String, highestLevel: Int) -> [DailyChallenge] {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in day.utf8 { hash = (hash ^ UInt64(byte)) &* 0x100000001b3 }
        // Neighbouring dates differ by one byte, so spread that change over every bit.
        hash = (hash ^ (hash >> 30)) &* 0xBF58476D1CE4E5B9
        hash = (hash ^ (hash >> 27)) &* 0x94D049BB133111EB
        hash ^= hash >> 31
        func pick(_ values: [Int], _ shift: UInt64) -> Int { values[Int((hash >> shift) % UInt64(values.count))] }
        // Obstacles only appear once the player has met them.
        let skill: [DailyChallenge] = [
            DailyChallenge(goal: .powers, target: pick([4, 5, 6], 8), rewardCoins: 800),
            DailyChallenge(goal: .cascades, target: pick([6, 8, 10], 16), rewardCoins: 800)
        ] + (highestLevel >= 7 ? [DailyChallenge(goal: .blockers, target: pick([6, 8, 10], 24), rewardCoins: 900)] : [])
        let finale: [DailyChallenge] = [
            DailyChallenge(goal: .surges, target: pick([1, 2], 32), rewardCoins: 1_200),
            DailyChallenge(goal: .wins, target: pick([1, 2, 3], 40), rewardCoins: 1_200)
        ]
        return [DailyChallenge(goal: .jewels, target: pick([120, 150, 180], 0), rewardCoins: 600),
                skill[Int((hash >> 48) % UInt64(skill.count))], finale[Int((hash >> 56) % UInt64(finale.count))]]
    }

    public mutating func record(_ result: TurnResult) {
        switch goal {
        case .jewels: advance(result.collected.values.reduce(0, +))
        case .powers: advance(result.createdPower == .none ? 0 : 1)
        case .blockers: advance(result.blockersCleared + result.locksOpened)
        case .cascades: advance(max(0, result.cascades - 1))
        case .surges: advance(result.rareRewards.filter { $0.kind == .prismaticSurge }.count)
        case .wins: break
        }
    }

    public mutating func recordWin() { if goal == .wins { advance(1) } }

    private mutating func advance(_ amount: Int) { progress = min(target, progress + max(0, amount)) }
}
