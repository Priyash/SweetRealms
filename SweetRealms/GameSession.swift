import Foundation
import Combine
import GameCore

@MainActor
final class GameSession: ObservableObject {
    @Published private(set) var engine: GameEngine
    @Published private(set) var score: Int
    @Published private(set) var moves: Int
    @Published private(set) var level: Int
    @Published private(set) var highestUnlockedLevel: Int
    @Published private(set) var coins: Int
    @Published private(set) var lives: Int
    @Published private(set) var bestScore: Int
    @Published private(set) var status: LevelStatus
    @Published private(set) var isPremium = false
    @Published private(set) var collectedCount: Int
    @Published private(set) var blockersRemaining = 0
    @Published private(set) var lastTurn: TurnResult?
    @Published private(set) var levelStars: [Int: Int] = [:]
    @Published private(set) var lastVictoryStars = 0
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
    private struct WalletState: Codable {
        var coins: Int
        var lives: Int
        var appliedPurchaseTransactionIDs: Set<String>
    }
    private static let walletStateKey = "sr.walletState.v1"
    private static let activeLevelSaveKey = "sr.activeLevel.v1"
    private static let levelStarsKey = "sr.levelStars.v1"
    private static let chapterFinaleLevels: Set<Int> = [10, 20, 30]
    private static let restorationMilestones: [Int: String] = [
        3: "Heartflowers bloom", 5: "Crystal bridge restored",
        7: "Village lanterns awaken", 10: "Heart-tree castle awakens",
        13: "Crystal garden illuminates", 15: "Floating bridge restored",
        17: "Observatory lights awaken", 20: "Crystal Palace awakens",
        23: "Celestial garden blooms", 25: "Sun bridge returns",
        27: "Temple lights awaken", 30: "Celestial Crown restored"
    ]
    private var appliedPurchaseTransactionIDs: Set<String>
    private var lifeTask: Task<Void, Never>?
    private let defaults: UserDefaults
    private let now: () -> Date

    /// Injectable dependencies keep persistence and life regeneration deterministic in tests.
    init(defaults: UserDefaults = .standard,
         now: @escaping () -> Date = Date.init,
         startsLifeTimer: Bool = true) {
        self.defaults = defaults
        self.now = now
        let loadedLevelStars = Self.readLevelStars(from: defaults)
        levelStars = loadedLevelStars
        let walletState = defaults.data(forKey: Self.walletStateKey)
            .flatMap { try? JSONDecoder().decode(WalletState.self, from: $0) }
        coins = (walletState?.coins ?? defaults.integer(forKey: "sr.coins")).clamped(to: 0...999999)
        lives = min(8, max(0, walletState?.lives ?? (defaults.object(forKey: "sr.lives") as? Int ?? 5)))
        appliedPurchaseTransactionIDs = walletState?.appliedPurchaseTransactionIDs ?? []
        bestScore = defaults.integer(forKey: "sr.best")
        let decodedSave = defaults.data(forKey: Self.activeLevelSaveKey)
            .flatMap { try? JSONDecoder().decode(ActiveLevelSave.self, from: $0) }
        let restored = decodedSave.flatMap { Self.isValid($0) ? $0 : nil }
        let savedLevel = max(1, restored?.level ?? defaults.integer(forKey: "sr.level"))
        let unlockedLevel = max(savedLevel, max(1, defaults.integer(forKey: "sr.highestUnlockedLevel")))
        highestUnlockedLevel = unlockedLevel
        defaults.set(unlockedLevel, forKey: "sr.highestUnlockedLevel")
        let levelDefinition = LevelDesign.definition(for: savedLevel)
        level = savedLevel
        definition = levelDefinition
        lastVictoryStars = (restored?.status == LevelStatus.won.rawValue) ? (loadedLevelStars[savedLevel] ?? 0) : 0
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
        if startsLifeTimer {
            lifeTask = Task { [weak self] in
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(30))
                    self?.tickLives()
                }
            }
        }
    }

    deinit { lifeTask?.cancel() }

    var targetScore: Int { definition.scoreTarget }
    var regionTitle: String { definition.region }
    var completedCampaignLevels: Int { min(30, max(0, highestUnlockedLevel - 1)) }
    var totalCampaignStars: Int { (1...30).reduce(0) { $0 + (levelStars[$1] ?? 0) } }
    var victoryMilestoneTitle: String? {
        guard status == .won else { return nil }
        return Self.restorationMilestones[level]
    }
    var victoryRewardCoins: Int { 80 + (Self.chapterFinaleLevels.contains(level) ? 200 : 0) }
    func stars(for levelNumber: Int) -> Int { levelStars[levelNumber] ?? 0 }

    func restoredLandmarkCount(in chapter: Int) -> Int {
        let milestones: [[Int]] = [[3, 5, 7, 10], [13, 15, 17, 20], [23, 25, 27, 30]]
        guard (1...milestones.count).contains(chapter) else { return 0 }
        return milestones[chapter - 1].filter { $0 <= completedCampaignLevels }.count
    }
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
    var canClaimDailyReward: Bool { defaults.string(forKey: "sr.dailyRewardDate") != todayKey }
    var nextLifeSeconds: Int {
        guard lives < maxLives else { return 0 }
        let last = defaults.double(forKey: "sr.life.last")
        return min(30 * 60, max(0, Int(30 * 60 - (now().timeIntervalSince1970 - last))))
    }

    @discardableResult
    func swap(_ first: GridPoint, _ second: GridPoint) -> TurnResult {
        guard status == .playing else { return TurnResult() }
        let result = engine.swap(first, second)
        guard result.isValid else { toast = "Try a move that makes a match"; return result }
        moves = max(0, moves - 1)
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
            guard engine.shuffle() else {
                toast = "The board could not be safely reshuffled"
                return TurnResult()
            }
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
        highestUnlockedLevel = max(highestUnlockedLevel, level)
        defaults.set(highestUnlockedLevel, forKey: "sr.highestUnlockedLevel")
        defaults.set(level, forKey: "sr.level")
        beginLevel()
    }

    /// Start a previously unlocked stage from a fresh board. Choosing the
    /// in-progress stage keeps its exact saved board and counters intact.
    func selectLevel(_ requestedLevel: Int) {
        guard requestedLevel > 0, requestedLevel <= highestUnlockedLevel else {
            toast = "That realm path is still locked"
            return
        }
        guard requestedLevel != level || status != .playing else { return }
        level = requestedLevel
        defaults.set(level, forKey: "sr.level")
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

    /// Apply a verified consumable purchase once. The wallet balances and
    /// transaction receipt are persisted together so replay after a crash is safe.
    @discardableResult
    func applyPurchaseGrant(transactionID: String, coins coinAmount: Int, lives lifeAmount: Int) -> Bool {
        guard !transactionID.isEmpty,
              !appliedPurchaseTransactionIDs.contains(transactionID) else { return false }
        appliedPurchaseTransactionIDs.insert(transactionID)
        coins = min(999999, max(0, coins + max(0, coinAmount)))
        lives = min(maxLives, lives + max(0, lifeAmount))
        persistWalletState()
        return true
    }

    func grantRewardedLife() { addLives(1); toast = "A life has been restored!" }

    func addLives(_ amount: Int) {
        lives = min(maxLives, lives + max(0, amount))
        if lives < maxLives { defaults.set(now().timeIntervalSince1970, forKey: "sr.life.last") }
        persistWalletState()
    }

    func setPremium(_ enabled: Bool) {
        isPremium = enabled
        lives = min(maxLives, lives)
        persistWalletState()
    }

    #if DEBUG
    /// Deterministic terminal-state fixture for UI journey automation only.
    func configureTerminalStateForUITesting(_ terminalStatus: LevelStatus, levelNumber: Int? = nil) {
        if let levelNumber {
            level = max(1, levelNumber)
            defaults.set(level, forKey: "sr.level")
            definition = LevelDesign.definition(for: level)
            engine = GameEngine(blockers: definition.blockers)
            moves = definition.moves
            score = 0
            collectedCount = 0
            blockersRemaining = engine.blockers.count
        }
        switch terminalStatus {
        case .won:
            score = targetScore
            collectedCount = definition.collectionTarget
            blockersRemaining = 0
            lastVictoryStars = 3
            status = .won
        case .lost:
            moves = 0
            lives = 0
            status = .lost
            persistWalletState()
        case .playing:
            status = .playing
        }
        persistProgress()
    }

    func configureCampaignProgressForUITesting() {
        highestUnlockedLevel = 11
        defaults.set(highestUnlockedLevel, forKey: "sr.highestUnlockedLevel")
        for levelNumber in 1...10 { levelStars[levelNumber] = levelNumber == 1 ? 3 : 2 }
        persistLevelStars()
        persistProgress()
    }

    func configurePlayableTurnForUITesting(levelNumber: Int) {
        level = max(1, levelNumber)
        defaults.set(level, forKey: "sr.level")
        definition = LevelDesign.definition(for: level)
        engine = GameEngine(seed: UInt64(level))
        moves = definition.moves
        score = 0
        collectedCount = 0
        blockersRemaining = 0
        status = .playing
        persistProgress()
    }

    func configureReadyToWinForUITesting(levelNumber: Int) {
        level = max(1, levelNumber)
        defaults.set(level, forKey: "sr.level")
        definition = LevelDesign.definition(for: level)
        engine = GameEngine(seed: UInt64(level))
        moves = definition.moves
        score = definition.scoreTarget
        collectedCount = definition.collectionTarget
        blockersRemaining = 0
        status = .playing
        persistProgress()
    }
    #endif

    func claimDailyReward() {
        guard canClaimDailyReward else { toast = "Your next daily treasure arrives tomorrow"; return }
        defaults.set(todayKey, forKey: "sr.dailyRewardDate")
        addCoins(50)
        toast = "Daily treasure claimed! +50 coins"
    }

    private func apply(_ result: TurnResult) {
        score += result.score
        if score > bestScore {
            bestScore = score
            defaults.set(bestScore, forKey: "sr.best")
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
            recordVictoryStars()
            highestUnlockedLevel = max(highestUnlockedLevel, level + 1)
            defaults.set(highestUnlockedLevel, forKey: "sr.highestUnlockedLevel")
            addCoins(victoryRewardCoins)
            if let milestone = victoryMilestoneTitle {
                toast = "\(milestone)! +\(victoryRewardCoins) coins"
            } else {
                toast = "Realm restored! +\(victoryRewardCoins) coins"
            }
        } else if moves <= 0 {
            status = .lost
            lives = max(0, lives - 1)
            if lives < maxLives { defaults.set(now().timeIntervalSince1970, forKey: "sr.life.last") }
            persistWalletState()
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
        lastVictoryStars = 0
        persistProgress()
    }

    private func recordVictoryStars() {
        let twoStarThreshold = max(1, Int(ceil(Double(definition.moves) * 0.25)))
        let threeStarThreshold = max(twoStarThreshold, Int(ceil(Double(definition.moves) * 0.50)))
        let earned = moves >= threeStarThreshold ? 3 : (moves >= twoStarThreshold ? 2 : 1)
        lastVictoryStars = earned
        levelStars[level] = max(levelStars[level] ?? 0, earned)
        persistLevelStars()
    }

    private static func readLevelStars(from defaults: UserDefaults) -> [Int: Int] {
        let stored = defaults.dictionary(forKey: levelStarsKey) ?? [:]
        var result: [Int: Int] = [:]
        for (key, rawValue) in stored {
            guard let level = Int(key), level > 0,
                  let stars = rawValue as? Int, (1...3).contains(stars) else { continue }
            result[level] = stars
        }
        return result
    }

    private func persistLevelStars() {
        defaults.set(Dictionary(uniqueKeysWithValues: levelStars.map { (String($0.key), $0.value) }),
                     forKey: Self.levelStarsKey)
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
        defaults.set(data, forKey: Self.activeLevelSaveKey)
        defaults.set(level, forKey: "sr.level")
    }

    private func tickLives() {
        guard lives < maxLives else {
            defaults.set(now().timeIntervalSince1970, forKey: "sr.life.last")
            return
        }
        let currentTimestamp = now().timeIntervalSince1970
        var last = defaults.double(forKey: "sr.life.last")
        if last <= 0 { last = currentTimestamp; defaults.set(last, forKey: "sr.life.last") }
        let restored = Int((currentTimestamp - last) / (30 * 60))
        guard restored > 0 else { return }
        lives = min(maxLives, lives + restored)
        if lives == maxLives { defaults.set(currentTimestamp, forKey: "sr.life.last") }
        else { defaults.set(last + Double(restored) * 30 * 60, forKey: "sr.life.last") }
        persistWalletState()
    }

    private func persistCoins() {
        persistWalletState()
    }

    private func persistWalletState() {
        let state = WalletState(coins: coins, lives: lives,
                                appliedPurchaseTransactionIDs: appliedPurchaseTransactionIDs)
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: Self.walletStateKey)
        // Keep legacy keys in sync for older app versions; walletStateKey is authoritative.
        defaults.set(coins, forKey: "sr.coins")
        defaults.set(lives, forKey: "sr.lives")
    }

    private var todayKey: String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: now())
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
