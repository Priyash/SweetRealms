import Foundation
import Combine

@MainActor
final class GameSession: ObservableObject {
    @Published private(set) var engine = GameEngine()
    @Published private(set) var score = 0
    @Published private(set) var moves = 24
    @Published private(set) var level = max(1, UserDefaults.standard.integer(forKey: "sr.level"))
    @Published private(set) var coins = UserDefaults.standard.integer(forKey: "sr.coins").clamped(to: 0...999999)
    @Published private(set) var lives = UserDefaults.standard.object(forKey: "sr.lives") as? Int ?? 5
    @Published private(set) var bestScore = UserDefaults.standard.integer(forKey: "sr.best")
    @Published private(set) var status: LevelStatus = .playing
    @Published private(set) var isPremium = false
    @Published var selectedBooster: Booster?
    @Published var toast: String?

    var progress: Double { min(1, Double(score) / Double(targetScore)) }
    var targetScore: Int { 2500 + (level - 1) * 650 }
    var maxLives: Int { isPremium ? 8 : 5 }
    var canClaimDailyReward: Bool { UserDefaults.standard.string(forKey: "sr.dailyRewardDate") != Self.todayKey }

    func swap(_ a: GridPoint, _ b: GridPoint) {
        guard status == .playing else { return }
        let result = engine.swap(a, b)
        guard result.isValid else { toast = "Try a move that makes a match"; return }
        moves -= 1
        score += result.score
        if score > bestScore { bestScore = score; UserDefaults.standard.set(bestScore, forKey: "sr.best") }
        if result.cascades >= 2 { toast = "✨ \(result.cascades)x cascade!" }
        if score >= targetScore { status = .won; coins += 80; persistCoins() }
        else if moves <= 0 { status = .lost; lives = max(0, lives - 1); UserDefaults.standard.set(lives, forKey: "sr.lives") }
    }

    func use(_ booster: Booster, at point: GridPoint? = nil) {
        guard status == .playing else { return }
        if booster == .hammer, let point {
            guard coins >= booster.cost else { toast = "Not enough coins"; return }
            coins -= booster.cost; score += engine.activateHammer(at: point); persistCoins(); selectedBooster = nil
        } else if booster == .prism {
            guard coins >= booster.cost else { toast = "Not enough coins"; return }
            coins -= booster.cost; score += engine.activatePrism(kind: .ruby); persistCoins(); selectedBooster = nil
        } else if booster == .shuffle {
            guard coins >= booster.cost else { toast = "Not enough coins"; return }
            coins -= booster.cost; engine.shuffle(); persistCoins(); selectedBooster = nil
        }
        if score >= targetScore { status = .won; coins += 80; persistCoins() }
    }

    func select(_ booster: Booster) {
        selectedBooster = selectedBooster == booster ? nil : booster
        if booster == .prism { use(.prism) }
        if booster == .shuffle { use(.shuffle) }
    }
    func nextLevel() { level += 1; UserDefaults.standard.set(level, forKey: "sr.level"); score = 0; moves = max(18, 24 - level / 5); engine = GameEngine(); status = .playing }
    func retry() { guard lives > 0 else { toast = "Restore a life to continue"; return }; score = 0; moves = 24; engine = GameEngine(); status = .playing }
    func addCoins(_ amount: Int) { coins = min(999999, coins + amount); persistCoins() }
    func grantRewardedLife() { addLives(1); toast = "A life has been restored!" }
    func addLives(_ amount: Int) { lives = min(maxLives, lives + amount); UserDefaults.standard.set(lives, forKey: "sr.lives") }
    func setPremium(_ enabled: Bool) { isPremium = enabled; lives = min(maxLives, lives); UserDefaults.standard.set(lives, forKey: "sr.lives") }
    func claimDailyReward() {
        guard canClaimDailyReward else { toast = "Your next daily treasure arrives tomorrow"; return }
        UserDefaults.standard.set(Self.todayKey, forKey: "sr.dailyRewardDate")
        addCoins(50); toast = "Daily treasure claimed! +50 coins"
    }
    private static var todayKey: String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }
    private func persistCoins() { UserDefaults.standard.set(coins, forKey: "sr.coins") }
}

enum LevelStatus { case playing, won, lost }
enum Booster: String, CaseIterable, Identifiable {
    case hammer, prism, shuffle
    var id: String { rawValue }
    var title: String { switch self { case .hammer: return "Hammer"; case .prism: return "Prism"; case .shuffle: return "Shuffle" } }
    var symbol: String { switch self { case .hammer: return "hammer.fill"; case .prism: return "sparkles"; case .shuffle: return "shuffle" } }
    var cost: Int { switch self { case .hammer: return 90; case .prism: return 160; case .shuffle: return 60 } }
}
private extension Int {
    func clamped(to range: ClosedRange<Int>) -> Int { min(max(self, range.lowerBound), range.upperBound) }
}
