import Foundation
import GameCore

/// Reasons to come back that are earned and never taken away: chests for stars, gifts for a run
/// of wins, a week of daily treasure that waits when a day is missed. No countdown pushes anyone.
enum StarChest {
    static let every = 20
    static let diamonds = 15

    static func earned(stars: Int) -> Int { stars / every }
    static func missing(stars: Int) -> Int { every - stars % every }
    static func coins(_ number: Int) -> Int { min(6_000, 1_600 + number * 400) }
    /// The booster in the chest; all nine take their turn.
    static func booster(_ number: Int) -> Booster { Booster.allCases[max(0, number - 1) % Booster.allCases.count] }
}

/// Wins in a row leave power-ups on the next board. A loss costs one step, not the whole run.
enum WinStreak {
    static let step = 3

    static func gifts(for wins: Int) -> [StartHelper] {
        switch wins {
        case ..<step: return []
        case ..<(step * 2): return [.rocket]
        case ..<(step * 3): return [.rocket, .star]
        default: return [.rocket, .star, .prism]
        }
    }
    static func afterLoss(_ wins: Int) -> Int { max(0, min(wins, step * 3) - step) }
}

/// Seven treasures that grow. The next one waits until it is collected.
enum DailyTreasure {
    static let coins = [1_000, 1_200, 1_500, 1_800, 2_200, 2_600, 4_000]
    /// The seventh day also brings diamonds.
    static let finalDiamonds = 20

    static func day(collected: Int) -> Int { max(0, collected) % coins.count + 1 }
    static func coins(collected: Int, doubled: Bool) -> Int { coins[day(collected: collected) - 1] * (doubled ? 2 : 1) }
    /// The seventh day adds a pack of boosters.
    static func booster(collected: Int) -> Booster? { day(collected: collected) == coins.count ? Booster.allCases[max(0, collected) / coins.count % Booster.allCases.count] : nil }
}

extension Mechanic {
    /// How a new idea is announced before it arrives.
    var teaser: String? {
        switch self {
        case .match, .collect: return nil
        case .ice: return "frost crystals"
        case .cutouts: return "boards with new shapes"
        case .honey: return "creeping honey"
        case .crate: return "crystal crates"
        case .chainedJewels: return "chained jewels"
        case .doubleLayers: return "double ice"
        case .moss: return "living moss"
        case .chainedStone: return "chained stones"
        case .thorn: return "thorn knots"
        case .vineJewels: return "vines"
        case .frozenJewels: return "frozen jewels"
        case .honeyedJewels: return "honeyed jewels"
        case .blossom: return "stone blossoms"
        }
    }
}
