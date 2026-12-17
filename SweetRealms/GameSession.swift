import Foundation
import Combine
import GameCore

@MainActor
final class GameSession: ObservableObject {
    @Published private(set) var engine: GameEngine
    @Published private(set) var score: Int
    @Published private(set) var moves: Int
    @Published private(set) var level: Int
    @Published private(set) var coins = UserDefaults.standard.integer(forKey: "sr.coins").clamped(to: 0...999999)
    @Published private(set) var lives = UserDefaults.standard.object(forKey: "sr.lives") as? Int ?? 5
    @Published private(set) var bestScore = UserDefaults.standard.integer(forKey: "sr.best")
    @Published private(set) var status: LevelStatus
    @Published private(set) var isPremium = false
    @Published private(set) var collectedCount: Int
    @Published private(set) var blockersRemaining = 0
    @Published private(set) var lastTurn: TurnResult?
    @Published var selectedBooster: Booster?
    @Published var toast: String?

    private var definition: LevelDefinition
    private struct ActiveLevelSave: Codable {
        let schemaVersion: Int
        let engine: GameEngine
        let score: Int
        let moves: Int
        let level: Int
        let collectedCount: Int
        let status: String
    }
    private static let activeLevelSaveKey = "sr.activeLevel.v1"
    private var lifeTask: Task<Void, Never>?

    init() {
        let decodedSave = UserDefaults.standard.data(forKey: Self.activeLevelSaveKey)
            .flatMap { try? JSONDecoder().decode(ActiveLevelSave.self, from: $0) }
        let restored = decodedSave.flatMap { Self.isValid($0) ? $0 : nil }
        let savedLevel = max(1, restored?.level ?? UserDefaults.standard.integer(forKey: "sr.level"))
        let levelDefinition = LevelDesign.definition(for: savedLevel)
        level = savedLevel
        definition = levelDefinition
        moves = restored?.moves ?? levelDefinition.moves
        score = restored?.score ?? 0
        collectedCount = restored?.collectedCount ?? 0
        status = LevelStatus(rawValue: restored?.status ?? "playing") ?? .playing
        engine = restored?.engine ?? GameEngine(blockers: levelDefinition.blockers)
        blockersRemaining = engine.blockers.count
        if restored == nil {
            engine = GameEngine(blockers: levelDefinition.blockers)
            score = 0
            moves = levelDefinition.moves
            collectedCount = 0
            status = .playing
            blockersRemaining = levelDefinition.blockers.count
        }
        persistProgress()
        tickLives()
        lifeTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(30))
                self?.tickLives()
            }
        }
    }

    deinit { lifeTask?.cancel() }

    var targetScore: Int { definition.scoreTarget }
    var regionTitle: String { definition.region }
    var levelTitle: String { definition.name }
    var progress: Double {
        let scoreProgress = min(1, Double(score) / Double(targetScore))
        let collectionProgress = definition.collectionTarget == 0 ? 1 :
            min(1, Double(collectedCount) / Double(definition.collectionTarget))
        let blockerProgress = definition.blockers.isEmpty ? 1 :
            1 - min(1, Double(blockersRemaining) / Double(definition.blockers.count))
        return (scoreProgress + collectionProgress + blockerProgress) / 3
    }
    var objectiveSummary: String {
        var items = ["Score \(score)/\(targetScore)"]
        if let kind = definition.collectionKind, definition.collectionTarget > 0 {
            items.append("\(kind) \(collectedCount)/\(definition.collectionTarget)")
        }
        if !definition.blockers.isEmpty { items.append("Locks \(blockersRemaining) left") }
        return items.joined(separator: "  ·  ")
    }
    var maxLives: Int { isPremium ? 8 : 5 }
    var canClaimDailyReward: Bool { UserDefaults.standard.string(forKey: "sr.dailyRewardDate") != Self.todayKey }
    var nextLifeSeconds: Int {
        guard lives < maxLives else { return 0 }
        let last = UserDefaults.standard.double(forKey: "sr.life.last")
        return max(0, Int(30 * 60 - (Date().timeIntervalSince1970 - last)))
    }

    @discardableResult
    func swap(_ first: GridPoint, _ second: GridPoint) -> TurnResult {
        guard status == .playing else { return TurnResult() }
        let result = engine.swap(first, second)
        guard result.isValid else { toast = "Try a move that makes a match"; return result }
        moves -= 1
        apply(result)
        finishTurn()
        return result
    }

    @discardableResult
    func use(_ booster: Booster, at point: GridPoint? = nil) -> TurnResult {
        guard status == .playing else { return TurnResult() }
        guard coins >= booster.cost else { toast = "Not enough coins"; return TurnResult() }
        let result: TurnResult
        switch booster {
        case .hammer:
            guard let point else { return TurnResult() }
            result = engine.activateHammer(at: point)
        case .prism:
            GameAudioManager.shared.play(.prism)
            let counts = GemKind.allCases.map { kind in
                (kind, engine.board.flatMap { $0 }.compactMap { $0 }.filter { $0.kind == kind }.count)
            }
            let mostCommon = counts.max { $0.1 < $1.1 }?.0 ?? .ruby
            result = engine.activatePrism(kind: mostCommon)
        case .shuffle:
            GameAudioManager.shared.play(.shuffle)
            engine.shuffle()
            coins -= booster.cost
            persistCoins()
            selectedBooster = nil
            toast = "The jewels have been reshuffled"
            persistProgress()
            return TurnResult(isValid: true)
        }
        guard result.isValid else { toast = "That booster can't be used there"; return result }
        coins -= booster.cost
        persistCoins()
        selectedBooster = nil
        apply(result)
        finishTurn()
        return result
    }

    func select(_ booster: Booster) {
        selectedBooster = selectedBooster == booster ? nil : booster
        if booster == .prism || booster == .shuffle {
            _ = use(booster)
        }
    }

    func hint() -> (GridPoint, GridPoint)? {
        guard let move = engine.hint() else {
            engine.shuffle()
            toast = "No moves left — the board has been refreshed"
            persistProgress()
            return nil
        }
        toast = "A little hint from the realm ✨"
        return move
    }

    func nextLevel() {
        level += 1
        UserDefaults.standard.set(level, forKey: "sr.level")
        beginLevel()
    }

    func retry() {
        guard lives > 0 else { toast = "Restore a life to continue"; return }
        beginLevel()
    }

    func addCoins(_ amount: Int) {
        coins = min(999999, max(0, coins + amount))
        persistCoins()
    }

    func grantRewardedLife() { addLives(1); toast = "A life has been restored!" }

    func addLives(_ amount: Int) {
        lives = min(maxLives, lives + max(0, amount))
        UserDefaults.standard.set(lives, forKey: "sr.lives")
        if lives < maxLives { UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "sr.life.last") }
    }

    func setPremium(_ enabled: Bool) {
        isPremium = enabled
        lives = min(maxLives, lives)
        UserDefaults.standard.set(lives, forKey: "sr.lives")
    }

    func claimDailyReward() {
        guard canClaimDailyReward else { toast = "Your next daily treasure arrives tomorrow"; return }
        UserDefaults.standard.set(Self.todayKey, forKey: "sr.dailyRewardDate")
        addCoins(50)
        toast = "Daily treasure claimed! +50 coins"
    }

    private func apply(_ result: TurnResult) {
        score += result.score
        if score > bestScore {
            bestScore = score
            UserDefaults.standard.set(bestScore, forKey: "sr.best")
        }
        if let kind = definition.collectionKind {
            collectedCount += result.collected[kind, default: 0]
        }
        blockersRemaining = engine.blockers.count
        lastTurn = result
        if result.cascades >= 2 { toast = "✨ \(result.cascades)x cascade!" }
        else if result.blockersCleared > 0 { toast = "Crystal lock shattered! 💎" }
        else if result.createdPower != .none { toast = "A powerful \(result.createdPower) gem was created!" }
    }

    private func finishTurn() {
        if score >= targetScore,
           collectedCount >= definition.collectionTarget,
           blockersRemaining == 0 {
            status = .won
            coins += 80
            persistCoins()
            toast = "Realm restored! +80 coins"
        } else if moves <= 0 {
            status = .lost
            lives = max(0, lives - 1)
            UserDefaults.standard.set(lives, forKey: "sr.lives")
            if lives < maxLives { UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "sr.life.last") }
        }
        persistProgress()
    }

    private func beginLevel() {
        definition = LevelDesign.definition(for: level)
        engine = GameEngine(blockers: definition.blockers)
        score = 0
        moves = definition.moves
        collectedCount = 0
        blockersRemaining = definition.blockers.count
        status = .playing
        selectedBooster = nil
        lastTurn = nil
        persistProgress()
    }

    private static func isValid(_ save: ActiveLevelSave) -> Bool {
        guard save.schemaVersion == 1,
              save.level > 0, save.score >= 0, save.moves >= 0,
              save.collectedCount >= 0,
              LevelStatus(rawValue: save.status) != nil,
              save.engine.board.count == GameEngine.size,
              save.engine.board.allSatisfy({ $0.count == GameEngine.size }),
              save.engine.blockers.allSatisfy({ point, hitPoints in
                  (0..<GameEngine.size).contains(point.row) &&
                  (0..<GameEngine.size).contains(point.column) &&
                  hitPoints > 0 && save.engine.board[point.row][point.column] == nil
              }) else { return false }
        for row in 0..<GameEngine.size {
            for column in 0..<GameEngine.size {
                let point = GridPoint(row: row, column: column)
                if save.engine.blockers[point] == nil && save.engine.board[row][column] == nil {
                    return false
                }
            }
        }
        return save.status != LevelStatus.playing.rawValue || save.engine.isPlayable
    }

    private func persistProgress() {
        let save = ActiveLevelSave(schemaVersion: 1, engine: engine, score: score,
                                   moves: moves, level: level, collectedCount: collectedCount,
                                   status: status.rawValue)
        guard let data = try? JSONEncoder().encode(save) else { return }
        UserDefaults.standard.set(data, forKey: Self.activeLevelSaveKey)
        UserDefaults.standard.set(level, forKey: "sr.level")
    }

    private func tickLives() {
        guard lives < maxLives else {
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "sr.life.last")
            return
        }
        let now = Date().timeIntervalSince1970
        var last = UserDefaults.standard.double(forKey: "sr.life.last")
        if last <= 0 { last = now; UserDefaults.standard.set(last, forKey: "sr.life.last") }
        let restored = Int((now - last) / (30 * 60))
        guard restored > 0 else { return }
        lives = min(maxLives, lives + restored)
        UserDefaults.standard.set(lives, forKey: "sr.lives")
        if lives == maxLives { UserDefaults.standard.set(now, forKey: "sr.life.last") }
        else { UserDefaults.standard.set(last + Double(restored) * 30 * 60, forKey: "sr.life.last") }
    }

    private func persistCoins() { UserDefaults.standard.set(coins, forKey: "sr.coins") }

    private static var todayKey: String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }
}

enum LevelStatus: String { case playing, won, lost }

enum Booster: String, CaseIterable, Identifiable {
    case hammer, prism, shuffle
    var id: String { rawValue }
    var title: String {
        switch self { case .hammer: return "Hammer"; case .prism: return "Prism"; case .shuffle: return "Shuffle" }
    }
    var symbol: String {
        switch self { case .hammer: return "hammer.fill"; case .prism: return "sparkles"; case .shuffle: return "shuffle" }
    }
    var cost: Int {
        switch self { case .hammer: return 90; case .prism: return 160; case .shuffle: return 60 }
    }
}

private extension Int {
    func clamped(to range: ClosedRange<Int>) -> Int { Swift.min(Swift.max(self, range.lowerBound), range.upperBound) }
}
