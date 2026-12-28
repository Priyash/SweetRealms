import Foundation

/// How somebody plays, in the few numbers the game needs to be helpful. It is kept on the phone and never sent anywhere.
struct PlayRhythm: Codable, Equatable {
    /// Days on which the game was opened, as day numbers; the last four weeks.
    var days: [Int] = []
    /// When the last heart was lost; the last week.
    var heartsOut: [Double] = []
    /// The day on which the shop last spoke of the Royal Pass by itself.
    var passShown: Int?

    /// Notes today and says how many days have passed since the last visit.
    mutating func visit(on day: Int) -> Int {
        let away = days.last.map { max(0, day - $0) } ?? 0
        if days.last.map({ day > $0 }) ?? true { days = (days + [day]).filter { $0 > day - 28 } }
        return away
    }
    mutating func ranOut(at time: Double) { heartsOut = (heartsOut + [time]).filter { $0 > time - 7 * 86_400 }.suffix(20) }

    func daysPlayed(inWeekOf day: Int) -> Int { days.filter { $0 > day - 7 && $0 <= day }.count }
    func timesOut(inWeekBefore time: Double) -> Int { heartsOut.filter { $0 > time - 7 * 86_400 && $0 <= time }.count }
}

/// Somebody was away for some days. Nothing was lost meanwhile, and something waits.
enum WelcomeBack {
    static let after = 3
    static func gift(daysAway: Int) -> BoosterGift? {
        switch daysAway {
        case ..<after: return nil
        case ..<14: return BoosterGift(booster: .hammer, count: 3)
        default: return BoosterGift(booster: .rockets, count: 5)
        }
    }
}

/// The one thing in the shop that fits this player right now, with the true reason, or nothing.
///
/// Rules it keeps: what is free or already owned comes before anything that costs money; it speaks only inside the shop, never over the
/// game; it has no countdown and no invented discount; and losing never makes it louder.
struct ShopAdvice: Equatable {
    enum Goal: String { case wait, refill, elixir, pass }
    let goal: Goal, text: String

    struct Facts: Equatable {
        var lives = 5, isEndless = false, diamonds = 0, refillCost = 120, secondsToHeart = 0
        var isPremium = false, sellsPass = true, sellsElixir = true
        var timesOutThisWeek = 0, daysThisWeek = 0
        /// Days since the pass was last mentioned without being asked; nil if never.
        var daysSincePass: Int?
    }

    static func pick(_ facts: Facts) -> ShopAdvice? {
        let minutes = max(1, Int((Double(facts.secondsToHeart) / 60).rounded(.up)))
        if facts.lives <= 0, !facts.isEndless {
            if facts.secondsToHeart > 0, minutes <= 5 { return ShopAdvice(goal: .wait, text: "A free heart arrives in \(minutes) \(minutes == 1 ? "minute" : "minutes").") }
            if facts.diamonds >= facts.refillCost { return ShopAdvice(goal: .refill, text: "Your diamonds are enough for full hearts.") }
            if !facts.isPremium, facts.sellsPass, facts.timesOutThisWeek >= 3 { return ShopAdvice(goal: .pass, text: "Out of hearts \(facts.timesOutThisWeek) times this week? The Royal Pass gives you 8.") }
            if facts.sellsElixir { return ShopAdvice(goal: .elixir, text: "Five hearts now, or a free one in \(minutes) minutes.") }
            return nil
        }
        // Somebody who comes nearly every day gets the most from the pass. Said once a fortnight at most.
        if !facts.isPremium, facts.sellsPass, facts.daysThisWeek >= 5, facts.daysSincePass.map({ $0 == 0 || $0 >= 14 }) ?? true {
            return ShopAdvice(goal: .pass, text: "You came on \(facts.daysThisWeek) days this week. The Royal Pass doubles your daily coins.")
        }
        return nil
    }
}

/// Is it worth going on after the last move? Told honestly, from what every move has brought so far.
enum ContinueOutlook: Equatable {
    case close(String), open, far

    static func of(gaps: [(missing: Int, done: Int, name: String)], movesUsed: Int, moreMoves: Int) -> ContinueOutlook {
        let open = gaps.filter { $0.missing > 0 }
        guard let hardest = open.map({ gap in Double(gap.missing) / max(0.02, Double(gap.done) / Double(max(1, movesUsed)) * Double(moreMoves)) }).max() else { return .open }
        if hardest <= 1, open.count == 1, let gap = open.first { return .close("\(gap.missing.formatted()) \(gap.name)") }
        return hardest <= 2.5 ? .open : .far
    }
}
