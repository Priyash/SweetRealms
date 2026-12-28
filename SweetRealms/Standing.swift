import Foundation

/// A player's progress in the numbers that Game Center understands.
struct Standing: Equatable {
    let stars: Int, score: Int, levels: Int

    /// Achievement identifiers with the share reached, in percent.
    var achievements: [String: Double] {
        func share(_ value: Int, of goal: Int) -> Double { min(100, max(0, Double(value) / Double(goal) * 100)).rounded(.down) }
        return ["first.win": share(levels, of: 1), "emerald": share(levels, of: 10), "crystal": share(levels, of: 20), "celestial": share(levels, of: 30), "sapphire": share(levels, of: 40), "ember": share(levels, of: 50),
                "stars.30": share(stars, of: 30), "stars.90": share(stars, of: 90)]
            .filter { $0.value > 0 }
            .reduce(into: [:]) { $0["com.priyash.sweetrealms." + $1.key] = $1.value }
    }
}
