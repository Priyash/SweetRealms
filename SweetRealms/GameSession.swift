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
    /// The rarer currency: earned from star chests and the seventh treasure, or bought.
    @Published private(set) var diamonds: Int
    /// While this lies ahead, losing costs nothing.
    @Published private(set) var endlessUntil: Date
    @Published private(set) var bestScore: Int
    @Published private(set) var status: LevelStatus
    @Published private(set) var isPremium = false
    @Published private(set) var collectedCount: Int
    @Published private(set) var blockersRemaining = 0
    /// Jewels still held in place.
    @Published private(set) var locksRemaining = 0
    /// Three small goals that refresh every day.
    @Published private(set) var dailyChallenges: [DailyChallenge] = []
    /// The three timed celebrations that are running now.
    @Published private(set) var events: [RealmEvent] = []
    /// A short tip shown beside the companion the first time something happens.
    @Published private(set) var coachTip: CoachTip?
    /// Best score of every level won.
    @Published private(set) var levelBests: [Int: Int] = [:]
    /// Coins the last win brought.
    @Published private(set) var victoryRewardCoins = VictoryReward.firstWin
    /// One line for the win screen: a new best, or what one star more would have taken.
    @Published private(set) var victoryNote: String?
    private var movesUsed = 0
    @Published private(set) var dailyTreasures = 0
    @Published private var spunOn = ""
    /// Letters that wait in the Inbox.
    @Published private(set) var mail = RealmMailbox()
    /// What has been paid out already, whatever the clock says.
    private var paid = PaidOnce()
    /// The day the screens show. It changes at midnight, also while a page is open.
    @Published private(set) var shownDay = ""
    /// Levels won in a row, first wins only.
    @Published private(set) var winStreak = 0
    /// A gift for somebody who was away; it waits in the Inbox.
    @Published private(set) var welcomeGift: BoosterGift?
    private(set) var rhythm = PlayRhythm()
    /// Power-ups that the streak left on this board.
    private(set) var streakGifts: [StartHelper] = []
    @Published private var starChestsOpened = 0
    /// Extra moves granted on this attempt after repeated defeats.
    @Published private(set) var assistMoves = 0
    @Published private(set) var lastTurn: TurnResult?
    @Published private(set) var levelStars: [Int: Int] = [:]
    @Published private(set) var lastVictoryStars = 0
    /// Boosters bought ahead in the shop. They are used before coins.
    @Published private(set) var boosterStock: [Booster: Int] = [:]
    /// Everything the player has met so far; the Collection is drawn from it.
    @Published private(set) var discoveries: Set<String> = []
    /// Quests without a deadline whose prize was collected.
    @Published private(set) var claimedQuests: Set<String> = []
    /// How often each power gem has been made, by its Collection id.
    @Published private(set) var madeCounts: [String: Int] = [:]
    /// Times this attempt was continued after running out of moves.
    @Published private(set) var continuesUsed = 0
    @Published var selectedBooster: Booster?
    @Published var toast: String?

    private(set) var definition: LevelDefinition
    private struct ActiveLevelSave: Codable {
        let schemaVersion: Int
        let engine: GameEngine
        let score: Int
        let moves: Int
        let level: Int
        let collectedCount: Int
        let status: String
        /// The level as it was when it began, so new tuning never moves a goal in the middle of a try.
        var config: LevelConfig?
        /// Moves played, whatever was added to them. Stars are measured against this.
        var movesUsed: Int?
    }
    private struct WalletState: Codable {
        var coins: Int
        var lives: Int
        var appliedPurchaseTransactionIDs: Set<String>
        var diamonds: Int?
        var endlessUntil: Double?
    }
    static let mostCoins = 9_999_999
    static let mostDiamonds = 999_999
    /// The shop fills the bag up to 99 of a kind. What was won or paid for always fits on top.
    static let fullBag = 99, mostBoosters = 9_999
    private static let walletStateKey = "sr.walletState.v1"
    private static let activeLevelSaveKey = "sr.activeLevel.v1"
    private static let levelStarsKey = "sr.levelStars.v1"
    private static let levelBestsKey = "sr.levelBests.v1"
    private static let dailyTreasuresKey = "sr.dailyTreasures.v1"
    private static let winStreakKey = "sr.winStreak.v1"
    private static let mailKey = "sr.mail.v1", paidKey = "sr.paid.v1"
    private static let rhythmKey = "sr.rhythm.v1", welcomeKey = "sr.welcomeGift.v1"
    private static let starChestsKey = "sr.starChests.v1"
    private static let lastRewardKey = "sr.lastReward.v1"
    private static let boosterStockKey = "sr.boosterStock.v1"
    private static let discoveriesKey = "sr.discoveries.v1"
    private static let claimedQuestsKey = "sr.quests.claimed.v1"
    private static let madeCountsKey = "sr.madeCounts.v1"
    private static let continuesKey = "sr.continuesUsed.v1"
    private static let helpersKey = "sr.startHelpers.v1"
    static let continueMoves = 5
    static let crateMoves = 5
    static let restorationMilestones: [Int: String] = [
        3: "Heartflowers bloom", 5: "Crystal bridge restored",
        7: "Village lanterns awaken", 10: "Heart-tree castle awakens",
        13: "Crystal garden illuminates", 15: "Floating bridge restored",
        17: "Observatory lights awaken", 20: "Crystal Palace awakens",
        23: "Celestial garden blooms", 25: "Sun bridge returns",
        27: "Temple lights awaken", 30: "Celestial Crown restored",
        33: "Coral garden glows again", 35: "Pearl spring opens",
        37: "Reef arch restored", 40: "Tidal Palace awakens",
        43: "Ember bridge stands again", 45: "The great forge burns",
        47: "Lava mill turns", 50: "Emberpeak Castle awakens"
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
        coins = (walletState?.coins ?? defaults.integer(forKey: "sr.coins")).clamped(to: 0...Self.mostCoins)
        lives = min(99, max(0, walletState?.lives ?? (defaults.object(forKey: "sr.lives") as? Int ?? 5)))
        appliedPurchaseTransactionIDs = walletState?.appliedPurchaseTransactionIDs ?? []
        diamonds = (walletState?.diamonds ?? 0).clamped(to: 0...Self.mostDiamonds)
        endlessUntil = Date(timeIntervalSince1970: walletState?.endlessUntil ?? 0)
        bestScore = defaults.integer(forKey: "sr.best")
        let decodedSave = defaults.data(forKey: Self.activeLevelSaveKey)
            .flatMap { try? JSONDecoder().decode(ActiveLevelSave.self, from: $0) }
        let restored = decodedSave.flatMap { Self.isValid($0) ? $0 : nil }
        let savedLevel = max(1, restored?.level ?? defaults.integer(forKey: "sr.level"))
        let unlockedLevel = max(savedLevel, max(1, defaults.integer(forKey: "sr.highestUnlockedLevel")))
        highestUnlockedLevel = unlockedLevel
        defaults.set(unlockedLevel, forKey: "sr.highestUnlockedLevel")
        let levelDefinition = restored?.config.map { LevelDefinition($0) } ?? LevelDesign.definition(for: savedLevel)
        level = savedLevel
        definition = levelDefinition
        lastVictoryStars = (restored?.status == LevelStatus.won.rawValue) ? (loadedLevelStars[savedLevel] ?? 0) : 0
        moves = restored?.moves ?? levelDefinition.moves
        score = restored?.score ?? 0
        collectedCount = restored?.collectedCount ?? 0
        status = LevelStatus(rawValue: restored?.status ?? "playing") ?? .playing
        engine = restored?.engine ?? levelDefinition.makeEngine(attempt: Self.attempts(on: savedLevel, in: defaults))
        blockersRemaining = engine.blockers.count
        if restored == nil {
            score = 0
            moves = levelDefinition.moves
            collectedCount = 0
            status = .playing
            blockersRemaining = levelDefinition.blockers.count
        }
        locksRemaining = engine.locks.count
        assistMoves = max(0, moves - levelDefinition.moves)
        movesUsed = restored.map { max(0, $0.movesUsed ?? (levelDefinition.moves - $0.moves)) } ?? 0
        spunOn = defaults.string(forKey: "sr.luckySpinDate") ?? ""
        dailyTreasures = max(0, defaults.integer(forKey: Self.dailyTreasuresKey))
        winStreak = max(0, defaults.integer(forKey: Self.winStreakKey))
        starChestsOpened = max(0, defaults.integer(forKey: Self.starChestsKey))
        levelBests = Self.readNumbers(Self.levelBestsKey, from: defaults)
        if let coins = defaults.object(forKey: Self.lastRewardKey) as? Int { victoryRewardCoins = coins }
        for (name, count) in defaults.dictionary(forKey: Self.boosterStockKey) ?? [:] {
            if let booster = Booster(rawValue: name), let count = count as? Int, count > 0 { boosterStock[booster] = min(Self.mostBoosters, count) }
        }
        discoveries = Set(defaults.stringArray(forKey: Self.discoveriesKey) ?? [])
        claimedQuests = Set(defaults.stringArray(forKey: Self.claimedQuestsKey) ?? [])
        for (id, count) in defaults.dictionary(forKey: Self.madeCountsKey) ?? [:] { if let count = count as? Int, count > 0 { madeCounts[id] = count } }
        continuesUsed = restored == nil ? 0 : max(0, defaults.integer(forKey: Self.continuesKey))
        rememberPastLevels()
        noteFriends()
        persistProgress()
        tickLives()
        if let data = defaults.data(forKey: Self.mailKey), let kept = try? JSONDecoder().decode(RealmMailbox.self, from: data) { mail = kept }
        if let data = defaults.data(forKey: Self.paidKey), let kept = try? JSONDecoder().decode(PaidOnce.self, from: data) { paid = kept }
        mail.tidy(at: now())
        if let data = defaults.data(forKey: Self.rhythmKey), let known = try? JSONDecoder().decode(PlayRhythm.self, from: data) { rhythm = known }
        if let kept = defaults.dictionary(forKey: Self.welcomeKey), let booster = (kept["booster"] as? String).flatMap(Booster.init), let count = kept["count"] as? Int { welcomeGift = BoosterGift(booster: booster, count: count) }
        arrive()
        keepTime()
        if startsLifeTimer {
            lifeTask = Task { [weak self] in
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(30))
                    self?.keepTime()
                }
            }
        }
    }

    deinit { lifeTask?.cancel() }

    var targetScore: Int { definition.scoreTarget }
    var regionTitle: String { definition.region }
    /// The levels made by hand, all journeys together; after them the levels go on for ever.
    static let campaignLength = DifficultyCurve.tunedLength
    static let campaignStars = campaignLength * 3
    var completedCampaignLevels: Int { min(Self.campaignLength, max(0, highestUnlockedLevel - 1)) }
    var totalCampaignStars: Int { (1...Self.campaignLength).reduce(0) { $0 + (levelStars[$1] ?? 0) } }
    var victoryMilestoneTitle: String? {
        guard status == .won else { return nil }
        return Self.restorationMilestones[level]
    }
    func stars(for levelNumber: Int) -> Int { levelStars[levelNumber] ?? 0 }

    func restoredLandmarkCount(in chapter: Int) -> Int {
        let milestones: [[Int]] = [[3, 5, 7, 10], [13, 15, 17, 20], [23, 25, 27, 30], [33, 35, 37, 40], [43, 45, 47, 50]]
        guard (1...milestones.count).contains(chapter) else { return 0 }
        return milestones[chapter - 1].filter { $0 <= completedCampaignLevels }.count
    }
    var levelTitle: String { definition.name }
    var progress: Double {
        let scoreProgress = min(1, Double(score) / Double(targetScore))
        let collectionProgress = definition.collectionTarget == 0 ? 1 :
            min(1, Double(collectedCount) / Double(definition.collectionTarget))
        let toClear = definition.blockers.count + definition.locks.count
        let blockerProgress = toClear == 0 ? 1 :
            1 - min(1, Double(blockersRemaining + locksRemaining) / Double(toClear))
        return (scoreProgress + collectionProgress + blockerProgress) / 3
    }
    var objectiveSummary: String {
        var items = ["Score \(score)/\(targetScore)"]
        if let kind = definition.collectionKind, definition.collectionTarget > 0 {
            items.append("\(kind) \(collectedCount)/\(definition.collectionTarget)")
        }
        if !definition.blockers.isEmpty { items.append("Obstacles \(blockersRemaining) left") }
        if !definition.locks.isEmpty { items.append("Held jewels \(locksRemaining) left") }
        return items.joined(separator: "  ·  ")
    }
    var maxLives: Int { isPremium ? 8 : 5 }
    /// The Royal Pass doubles the daily treasure.
    var dailyRewardCoins: Int { DailyTreasure.coins(collected: dailyTreasures, doubled: isPremium) }
    /// 1 to 7. A missed day changes nothing.
    var dailyTreasureDay: Int { DailyTreasure.day(collected: dailyTreasures) }
    /// The pack of boosters that comes with the seventh day.
    var dailyTreasureGift: BoosterGift? { DailyTreasure.booster(collected: dailyTreasures).map { BoosterGift(booster: $0, count: Booster.packSize) } }
    /// True when a board is waiting mid-level.
    var hasLevelInProgress: Bool { status == .playing && (score > 0 || restartCostsLife) }
    /// How many of the seven days are ticked off.
    var dailyDaysCollected: Int { canClaimDailyReward ? dailyTreasureDay - 1 : dailyTreasureDay == 1 ? 7 : dailyTreasureDay - 1 }
    /// One free turn of the lucky wheel a day.
    var canSpinWheel: Bool { spunOn != todayKey && !paid.has("spin.\(todayKey)") }
    var canClaimDailyReward: Bool { defaults.string(forKey: "sr.dailyRewardDate") != todayKey && !paid.has("daily.\(todayKey)") }
    /// Seconds of endless lives still to come. A phone clock set back cannot stretch them.
    var endlessSeconds: Int { min(72 * 3_600, max(0, Int(endlessUntil.timeIntervalSince(now()).rounded(.up)))) }
    var hasEndlessLives: Bool { endlessSeconds > 0 }
    var canPlay: Bool { lives > 0 || hasEndlessLives }
    var nextLifeSeconds: Int {
        guard lives < maxLives else { return 0 }
        let last = defaults.double(forKey: "sr.life.last")
        return min(30 * 60, max(0, Int(30 * 60 - (now().timeIntervalSince1970 - last))))
    }

    @discardableResult
    func swap(_ first: GridPoint, _ second: GridPoint) -> TurnResult {
        guard status == .playing else { return TurnResult() }
        leanTowardsGoal()
        var result = engine.swap(first, second)
        guard result.isValid else { toast = "Try a move that makes a match"; return result }
        moves = max(0, moves - 1)
        movesUsed += 1
        apply(result)
        coach(after: result)
        finishTurn()
        playFinale(after: &result)
        return result
    }

    @discardableResult
    func use(_ booster: Booster, at point: GridPoint? = nil) -> TurnResult {
        guard status == .playing else { return TurnResult() }
        guard canUse(booster) else { toast = "Not enough coins"; return TurnResult() }
        var result: TurnResult
        switch booster {
        case .hammer:
            guard let point else { return TurnResult() }
            result = engine.activateHammer(at: point)
        case .rockets:
            guard let point else { return TurnResult() }
            result = engine.strike(.star, at: point)
        case .blast:
            guard let point else { return TurnResult() }
            result = engine.strike(.bomb, at: point)
        case .wand:
            guard let point else { return TurnResult() }
            result = engine.enchant(at: point)
        case .meteor:
            guard let point else { return TurnResult() }
            result = engine.meteorShower(at: point)
        case .key:
            result = engine.turnKey()
            guard result.isValid else { toast = "Nothing is locked here. Your key is safe."; return result }
            GameAudioManager.shared.play(.starAward)
        case .potion:
            GameAudioManager.shared.play(.starAward)
            result = engine.pourOverdrive()
        case .swarm:
            GameAudioManager.shared.play(.prism)
            result = engine.releaseSwarm()
        case .gift:
            GameAudioManager.shared.play(.starAward)
            result = engine.openGift()
        case .crate:
            GameAudioManager.shared.play(.reward)
            moves += Self.crateMoves
            result = TurnResult(isValid: true)
            result.events = [TurnEvent(phase: .turnCompleted, cascadeIndex: 0, affected: [], board: engine.board, blockers: engine.blockers, locks: engine.locks)]
            spend(booster)
            selectedBooster = nil
            persistProgress()
            return result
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
            spend(booster)
            selectedBooster = nil
            toast = "The jewels have been reshuffled"
            persistProgress()
            return TurnResult(isValid: true)
        }
        guard result.isValid else {
            toast = point.flatMap { engine.locks[$0] } == nil ? "That booster can't be used there" : "Free that jewel first"
            return result
        }
        spend(booster)
        selectedBooster = nil
        apply(result)
        finishTurn()
        playFinale(after: &result)
        return result
    }

    func canUse(_ booster: Booster) -> Bool { stock(of: booster) > 0 || coins >= booster.cost }
    func stock(of booster: Booster) -> Int { boosterStock[booster] ?? 0 }

    /// Help can only be bought while the board is untouched.
    var canPlantHelpers: Bool { status == .playing && score == 0 && !restartCostsLife && !hasPlantedHelpers }
    private var hasPlantedHelpers: Bool { defaults.integer(forKey: Self.helpersKey) == level }

    /// Plants the power-ups chosen on the level card. All or nothing, so nobody pays for half.
    func plantHelpers(_ helpers: Set<StartHelper>) -> TurnResult {
        let chosen = StartHelper.allCases.filter(helpers.contains), cost = chosen.reduce(0) { $0 + $1.cost }
        guard canPlantHelpers, !chosen.isEmpty else { return TurnResult() }
        let bill = price(cost)
        guard canAfford(bill) else { toast = "Not enough coins"; return TurnResult() }
        let result = engine.plantStart(chosen.map(\.power))
        guard result.isValid else { toast = "This board has no room for them"; return result }
        _ = pay(bill)
        defaults.set(level, forKey: Self.helpersKey)
        persistProgress()
        return result
    }

    private func spend(_ booster: Booster) {
        if stock(of: booster) > 0 {
            boosterStock[booster] = stock(of: booster) - 1
            persistBoosterStock()
        } else {
            coins -= booster.cost
            persistCoins()
        }
    }

    /// Three boosters for the price of two and a half, kept until they are used.
    @discardableResult
    func buyPack(of booster: Booster) -> Bool {
        guard stock(of: booster) + Booster.packSize <= Self.fullBag else { toast = "Your bag is full"; return false }
        guard pay(price(booster.packCost)) else { toast = "Not enough coins"; return false }
        boosterStock[booster] = stock(of: booster) + Booster.packSize
        persistCoins()
        persistBoosterStock()
        GameAudioManager.shared.play(.reward)
        return true
    }

    /// Boosters won, or paid for in the App Store. They always arrive, also in a full bag.
    func receive(_ gift: BoosterGift) {
        boosterStock[gift.booster] = min(Self.mostBoosters, stock(of: gift.booster) + max(0, gift.count))
        persistBoosterStock()
    }

    /// Three of each explosive booster for less than the packs cost apart.
    @discardableResult
    func buyBoosterTrio() -> Bool {
        guard Booster.bundle.allSatisfy({ stock(of: $0) + Booster.packSize <= Self.fullBag }) else { toast = "Your bag is full"; return false }
        guard pay(price(Booster.bundleCost)) else { toast = "Not enough coins"; return false }
        for booster in Booster.bundle { boosterStock[booster] = stock(of: booster) + Booster.packSize }
        persistCoins()
        persistBoosterStock()
        GameAudioManager.shared.play(.reward)
        return true
    }

    // MARK: Prices and diamonds

    /// Everything in the game is priced in coins. When those run short, diamonds pay instead.
    enum Price: Equatable {
        case coins(Int), diamonds(Int)
        var amount: Int { switch self { case .coins(let n), .diamonds(let n): return n } }
        var art: String { if case .coins = self { return "CurrencyCoin" } else { return "CurrencyDiamond" } }
        var name: String { if case .coins = self { return "coins" } else { return "diamonds" } }
    }
    /// What one diamond is worth, from the prices of the two packs in the shop.
    static let coinsPerDiamond = 60
    static let refillDiamonds = 120, endlessDiamonds = 250, endlessHours = 3

    func price(_ cost: Int) -> Price {
        let gems = (cost + Self.coinsPerDiamond - 1) / Self.coinsPerDiamond
        return coins < cost && diamonds >= gems ? .diamonds(gems) : .coins(cost)
    }
    func canAfford(_ price: Price) -> Bool { if case .coins(let cost) = price { return coins >= cost } else { return diamonds >= price.amount } }

    private func pay(_ price: Price) -> Bool {
        guard canAfford(price) else { return false }
        if case .coins(let cost) = price { coins -= cost } else { diamonds -= price.amount }
        persistWalletState()
        return true
    }

    func addDiamonds(_ amount: Int) {
        diamonds = min(Self.mostDiamonds, max(0, diamonds + amount))
        persistWalletState()
    }

    /// A full row of hearts for diamonds.
    @discardableResult
    func refillLives() -> Bool {
        guard lives < maxLives else { toast = "Your hearts are full"; return false }
        guard pay(.diamonds(Self.refillDiamonds)) else { toast = "Not enough diamonds"; return false }
        lives = maxLives
        persistWalletState()
        GameAudioManager.shared.play(.reward)
        return true
    }

    @discardableResult
    func buyEndlessLives() -> Bool {
        guard pay(.diamonds(Self.endlessDiamonds)) else { toast = "Not enough diamonds"; return false }
        extendEndlessLives(hours: Self.endlessHours)
        GameAudioManager.shared.play(.reward)
        return true
    }

    /// Time that is still running is added to, never cut short.
    private func extendEndlessLives(hours: Int) {
        endlessUntil = max(now(), endlessUntil).addingTimeInterval(Double(max(0, hours)) * 3_600)
        persistWalletState()
    }

    private func persistBoosterStock() {
        let stored = Dictionary(uniqueKeysWithValues: boosterStock.filter { $0.value > 0 }.map { ($0.key.rawValue, $0.value) })
        defaults.set(stored, forKey: Self.boosterStockKey)
    }

    // MARK: Keep playing

    var continueCost: Int { 2_400 * (continuesUsed + 1) }
    /// Paid in diamonds, at the shop's own rate, as the owner's Out of Moves panel shows it.
    var continuePrice: Price { .diamonds((continueCost + Self.coinsPerDiamond - 1) / Self.coinsPerDiamond) }
    /// How often this level has beaten the player since he last won it.
    var lossesHere: Int { lossStreak(on: level) }
    var canContinue: Bool { status == .lost && canAfford(continuePrice) }

    /// Five more moves on the same board. The life lost with the last move comes back.
    @discardableResult
    func continueLevel() -> Bool {
        guard status == .lost else { return false }
        guard pay(continuePrice) else { toast = "Not enough diamonds"; return false }
        continuesUsed += 1
        defaults.set(continuesUsed, forKey: Self.continuesKey)
        if !hasEndlessLives { lives = max(lives, min(maxLives, lives + 1)) }
        defaults.set([level, max(0, lossStreak(on: level) - 1)], forKey: Self.lossStreakKey)
        moves += Self.continueMoves
        status = .playing
        persistWalletState()
        persistProgress()
        return true
    }

    // MARK: Collection

    func markClaimed(_ quest: String) {
        claimedQuests.insert(quest)
        defaults.set(claimedQuests.sorted(), forKey: Self.claimedQuestsKey)
    }

    func hasDiscovered(_ id: String) -> Bool { discoveries.contains(id) }

    /// Counted since this counter exists; a piece found earlier counts as one.
    func timesMade(_ id: String) -> Int { max(madeCounts[id] ?? 0, hasDiscovered(id) ? 1 : 0) }

    func timesMade(_ entry: PowerEntry) -> Int { timesMade(entry.id) }

    private func countMade(_ result: TurnResult) {
        var made = result.rareRewards.map { "reward.\($0.kind.rawValue)" }
        if result.createdPower != GemPower.none { made.append("power.\(result.createdPower)") }
        if let combo = result.combo { made.append("combo.\(combo.rawValue)") }
        guard !made.isEmpty else { return }
        for id in made { madeCounts[id] = min(99_999, (madeCounts[id] ?? 0) + 1) }
        defaults.set(madeCounts, forKey: Self.madeCountsKey)
    }

    private func discover(_ ids: Set<String>) {
        guard !ids.isSubset(of: discoveries) else { return }
        discoveries.formUnion(ids)
        defaults.set(discoveries.sorted(), forKey: Self.discoveriesKey)
    }

    func discoverBoard(after result: TurnResult? = nil) {
        var found = Set(engine.locks.values.map { "lock.\($0.kind.rawValue)" })
        for point in engine.blockers.keys { found.insert("blocker.\((engine.blockerKinds[point] ?? .ice).rawValue)") }
        for gem in engine.board.joined() { if let gem, gem.power != GemPower.none { found.insert("power.\(gem.power)") } }
        if let result {
            countMade(result)
            if result.createdPower != GemPower.none { found.insert("power.\(result.createdPower)") }
            if let combo = result.combo { found.insert("combo.\(combo.rawValue)") }
            for reward in result.rareRewards { found.insert("reward.\(reward.kind.rawValue)") }
            for (kind, count) in result.collected where count > 0 { found.insert("jewel.\(kind)") }
        }
        discover(found)
    }

    /// Players who were here before the Collection keep credit for what they have beaten.
    private func rememberPastLevels() {
        guard highestUnlockedLevel > 1 else { return discoverBoard() }
        var found = Set(GemKind.allCases.map { "jewel.\($0)" })
        for past in 1..<min(31, highestUnlockedLevel) {
            let design = LevelDesign.definition(for: past)
            for lock in design.locks.values { found.insert("lock.\(lock.kind.rawValue)") }
            for point in design.blockers.keys { found.insert("blocker.\((design.blockerKinds[point] ?? .ice).rawValue)") }
        }
        discover(found)
        discoverBoard()
    }

    func select(_ booster: Booster) {
        selectedBooster = selectedBooster == booster ? nil : booster
        if !booster.needsTarget {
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
        guard canPlay else { toast = "Restore a life to continue"; return }
        beginLevel()
    }

    /// True once a move has been spent; restarting before that is free.
    var restartCostsLife: Bool { status == .playing && moves < definition.moves + assistMoves }

    /// Abandons the current board. A started level costs a life, exactly like
    /// losing it, so restarting can never be used to dodge a defeat.
    func restartLevel() {
        guard status == .playing else { return }
        if restartCostsLife && !hasEndlessLives {
            guard lives > 1 else { toast = "Keep going — this is your last life"; return }
            lives -= 1
            if lives == maxLives - 1 { defaults.set(now().timeIntervalSince1970, forKey: "sr.life.last") }
            persistWalletState()
        }
        beginLevel()
    }

    var surgeProgress: Double { Double(engine.surgeCharge) / Double(RareMatchRules.surgeCapacity) }
    var collectsJewels: Bool { definition.collectionKind != nil && definition.collectionTarget > collectedCount }
    var objectives: [LevelObjective] {
        var items: [LevelObjective] = []
        if let kind = definition.collectionKind, definition.collectionTarget > 0 {
            items.append(LevelObjective(art: kind.artName, remaining: max(0, definition.collectionTarget - collectedCount), name: "\(kind)"))
        }
        if !definition.blockers.isEmpty {
            items.append(LevelObjective(art: (definition.featuredBlocker ?? .ice).artName, remaining: blockersRemaining, name: "obstacles"))
        }
        if let lock = definition.featuredLock {
            items.append(LevelObjective(art: lock.artName, remaining: locksRemaining, name: "held jewels"))
        }
        return items
    }

    /// How much of a goal the level asked for in the first place.
    func total(of objective: LevelObjective) -> Int {
        switch objective.name {
        case "obstacles": return max(objective.remaining, definition.blockers.count)
        case "held jewels": return max(objective.remaining, definition.locks.count)
        default: return definition.collectionTarget
        }
    }

    func addCoins(_ amount: Int) {
        coins = min(Self.mostCoins, max(0, coins + amount))
        persistCoins()
    }

    /// Apply a verified consumable purchase once. The wallet balances and
    /// transaction receipt are persisted together so replay after a crash is safe.
    @discardableResult
    func applyPurchaseGrant(transactionID: String, coins coinAmount: Int, lives lifeAmount: Int, diamonds gemAmount: Int = 0, hammers: Int = 0, endlessHours: Int = 0) -> Bool {
        guard !transactionID.isEmpty,
              !appliedPurchaseTransactionIDs.contains(transactionID) else { return false }
        appliedPurchaseTransactionIDs.insert(transactionID)
        coins = min(Self.mostCoins, max(0, coins + max(0, coinAmount)))
        diamonds = min(Self.mostDiamonds, diamonds + max(0, gemAmount))
        if hammers > 0 { receive(BoosterGift(booster: .hammer, count: hammers)) }
        if endlessHours > 0 { endlessUntil = max(now(), endlessUntil).addingTimeInterval(Double(endlessHours) * 3_600) }
        // Lives that were paid for always arrive, even on top of a full row of hearts.
        lives = min(99, lives + max(0, lifeAmount))
        persistWalletState()
        // The receipt also tells of a purchase that a parent approved later, or that arrived after a crash.
        deliver(.receipt(order: transactionID, coins: coinAmount, diamonds: gemAmount, lives: lifeAmount, hammers: hammers, endlessHours: endlessHours, date: now()))
        return true
    }

    /// False when a pack from the App Store would not fit, so nobody pays for coins that cannot be counted.
    func hasRoom(coins more: Int = 0, diamonds gems: Int = 0) -> Bool { coins + more <= Self.mostCoins && diamonds + gems <= Self.mostDiamonds }

    // MARK: Letters

    private func deliver(_ letter: RealmLetter) {
        mail.deliver(letter)
        persistMail()
    }

    /// Takes the prize out of a letter. The letter is gone before the prize is counted, so a second tap finds nothing.
    @discardableResult
    func openLetter(_ id: RealmLetter.ID) -> Bool {
        guard let letter = mail.take(id) else { return false }
        persistMail()
        if letter.coins > 0 { addCoins(letter.coins) }
        if letter.diamonds > 0 { addDiamonds(letter.diamonds) }
        if let gift = letter.gift { receive(gift) }
        GameAudioManager.shared.play(.reward)
        return true
    }

    func readLetters() {
        guard mail.unread > 0 else { return }
        mail.read()
        persistMail()
    }

    private func persistMail() { defaults.set(try? JSONEncoder().encode(mail), forKey: Self.mailKey) }

    /// True the first time something is paid, and remembered at once.
    private func payOnce(_ name: String) -> Bool {
        guard paid.pay(name) else { return false }
        defaults.set(try? JSONEncoder().encode(paid), forKey: Self.paidKey)
        return true
    }

    /// Hearts, the new day and the end of an event. It runs by itself while the game is open, so a page that is
    /// left open over midnight shows the new day too.
    func keepTime() {
        tickLives()
        if shownDay != todayKey {
            shownDay = todayKey
            refreshDailyChallenges()
        }
        if events.isEmpty || events.contains(where: { !$0.isRunning(at: now()) }) { refreshEvents() }
    }

    func grantRewardedLife() { addLives(1); toast = "A life has been restored!" }

    func addLives(_ amount: Int) {
        lives = max(lives, min(maxLives, lives + max(0, amount)))
        persistWalletState()
    }

    func setPremium(_ enabled: Bool) {
        // Hearts already earned are never taken away: the pass is only confirmed a moment after launch.
        isPremium = enabled
    }

    #if DEBUG
    /// Deterministic terminal-state fixture for UI journey automation only.
    func configureTerminalStateForUITesting(_ terminalStatus: LevelStatus, levelNumber: Int? = nil) {
        if let levelNumber {
            level = max(1, levelNumber)
            defaults.set(level, forKey: "sr.level")
            definition = LevelDesign.definition(for: level)
            engine = definition.makeEngine()
            moves = definition.moves
            score = 0
            collectedCount = 0
            blockersRemaining = engine.blockers.count
            locksRemaining = engine.locks.count
        }
        switch terminalStatus {
        case .won:
            score = targetScore
            collectedCount = definition.collectionTarget
            blockersRemaining = 0
            locksRemaining = 0
            lastVictoryStars = 3
            victoryRewardCoins = VictoryReward.coins(earned: 3, before: 0, isFirstWin: true, isFinale: level % DifficultyCurve.chapterLength == 0)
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
        addCoins(100_000)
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

    /// Loads an exact board, so rare rewards can be reproduced in tests and captures.
    func configureBoardForUITesting(_ testEngine: GameEngine, levelNumber: Int) {
        configurePlayableTurnForUITesting(levelNumber: levelNumber)
        engine = testEngine
        blockersRemaining = testEngine.blockers.count
        locksRemaining = testEngine.locks.count
        persistProgress()
    }

    /// A prize that was left behind and a purchase, both as letters.
    func configureLettersForUITesting() {
        configureCampaignProgressForUITesting()
        deliver(RealmLetter(id: "event.test", kind: .prize, title: RealmEvent.Kind.crystals.title, words: "The event is over. Your prize is safe.", art: RealmEvent.Kind.crystals.emblem, coins: 1_800, booster: Booster.blast.rawValue, count: 1, date: now()))
        applyPurchaseGrant(transactionID: "test", coins: 0, lives: 0, diamonds: 500)
    }

    /// Two of every booster on a level that no booster can finish.
    func configureFullBagForUITesting() {
        configurePlayableTurnForUITesting(levelNumber: 1)
        addCoins(900_000)
        for booster in Booster.allCases { buyPack(of: booster) }
        score = -9_000_000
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
        let coins = dailyRewardCoins, day = dailyTreasureDay, extra = DailyTreasure.booster(collected: dailyTreasures)
        guard payOnce("daily.\(todayKey)") else { return }
        defaults.set(todayKey, forKey: "sr.dailyRewardDate")
        dailyTreasures += 1
        defaults.set(dailyTreasures, forKey: Self.dailyTreasuresKey)
        if let extra {
            receive(BoosterGift(booster: extra, count: Booster.packSize))
        }
        addCoins(coins)
        if extra != nil { addDiamonds(DailyTreasure.finalDiamonds) }
        toast = "Day \(day): +\(coins.formatted()) coins" + (extra.map { ", \(DailyTreasure.finalDiamonds) diamonds and \(Booster.packSize) \($0.title)" } ?? "")
    }

    /// Turns the wheel, pays at once and says which slice it was. Nothing happens when today's turn is used.
    func spinLuckyWheel(landing: Int? = nil) -> Int? {
        guard canSpinWheel else { return nil }
        guard payOnce("spin.\(todayKey)") else { return nil }
        let slice = landing ?? Int.random(in: 0..<LuckyWheel.slices.count)
        spunOn = todayKey
        defaults.set(spunOn, forKey: "sr.luckySpinDate")
        switch LuckyWheel.slices[slice] {
        case .coins(let amount): addCoins(amount)
        case .diamonds(let amount): addDiamonds(amount)
        case .booster(let booster): receive(BoosterGift(booster: booster, count: 1))
        case .endless(let hours): extendEndlessLives(hours: hours)
        }
        return slice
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
        locksRemaining = engine.locks.count
        lastTurn = result
        discoverBoard(after: result)
        recordChallenges { $0.record(result) }
        recordEvents { $0.record(result) }
        // Rare rewards and cascades are announced on the board itself.
        if !result.rareRewards.isEmpty { toast = nil }
        else if result.cascades >= 2 { toast = "✨ \(result.cascades)x cascade!" }
        else if result.blockersCleared > 0 { toast = "Obstacle cleared!" }
        else if result.createdPower != .none { toast = "A powerful \(result.createdPower) gem was created!" }
        if let goal = finishedGoal { toast = goal; finishedGoal = nil }
    }

    // MARK: Guardrails

    private static let attemptsKey = "sr.attempts.v1"

    private static func attempts(on level: Int, in defaults: UserDefaults) -> Int {
        (defaults.dictionary(forKey: attemptsKey)?["\(level)"] as? Int).map { max(0, $0) } ?? 0
    }

    private func recordAttempt() {
        var all = defaults.dictionary(forKey: Self.attemptsKey) ?? [:]
        all["\(level)"] = Self.attempts(on: level, in: defaults) + 1
        defaults.set(all, forKey: Self.attemptsKey)
    }

    /// Before each move: the goal colour falls a little more often in the last moves and in a drought.
    private func leanTowardsGoal() {
        engine.lean(towards: LevelDesign.catalog.pity.boost(for: definition.collectionKind, remaining: definition.collectionTarget - collectedCount,
                                                            movesLeft: moves, board: engine.board))
    }

    /// After two defeats at a wall the shelf points out a booster that suits the level. It only
    /// points: the board and everything that falls stay exactly as they would have been.
    var suggestedBooster: Booster? {
        guard status == .playing, definition.role.isWall, lossStreak(on: level) >= 2 else { return nil }
        let suited = definition.config.boosterHints.compactMap(Booster.init(rawValue:))
        return suited.first { stock(of: $0) > 0 } ?? suited.first
    }

    private func finishTurn() {
        if score >= targetScore,
           collectedCount >= definition.collectionTarget,
           blockersRemaining == 0, locksRemaining == 0 {
            status = .won
            settleVictory()
            recordChallenges { $0.recordWin() }
            recordEvents { $0.recordWin() }
            if let goal = finishedGoal { toast = goal; finishedGoal = nil }
            defaults.removeObject(forKey: Self.lossStreakKey)
            recordAttempt()
            highestUnlockedLevel = max(highestUnlockedLevel, level + 1)
            defaults.set(highestUnlockedLevel, forKey: "sr.highestUnlockedLevel")
        } else if moves <= 0 {
            status = .lost
            let pays = !hasEndlessLives
            if pays { lives = max(0, lives - 1) }
            if pays, lives == 0 { rhythm.ranOut(at: now().timeIntervalSince1970); persistRhythm() }
            defaults.set([level, lossStreak(on: level) + 1], forKey: Self.lossStreakKey)
            if (levelStars[level] ?? 0) == 0 { keepStreak(WinStreak.afterLoss(winStreak)) }
            recordAttempt()
            if pays, lives == maxLives - 1 { defaults.set(now().timeIntervalSince1970, forKey: "sr.life.last") }
            persistWalletState()
        }
        persistProgress()
    }

    /// A win with moves to spare ends in a celebration: leftover moves become
    /// power-ups and fire. Stars and rewards are already settled; this adds score only.
    private func playFinale(after result: inout TurnResult) {
        guard status == .won, !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
        let finale = engine.finale(moves: moves)
        guard !finale.events.isEmpty else { return }
        if result.events.last?.phase == .turnCompleted { result.events.removeLast() }
        result.events.append(contentsOf: finale.events)
        score += finale.score
        if score > bestScore {
            bestScore = score
            defaults.set(bestScore, forKey: "sr.best")
        }
        recordBest()
        lastTurn = result
        persistProgress()
    }

    private func beginLevel() {
        definition = LevelDesign.definition(for: level)
        // The first try is the designed board; every later one is new, yet repeatable.
        engine = definition.makeEngine(attempt: Self.attempts(on: level, in: defaults))
        score = 0
        // Repeated defeats on one level quietly bring extra moves, then a head start.
        let losses = lossStreak(on: level)
        assistMoves = FairPlay.bonusMoves(afterLosses: losses)
        moves = definition.moves + assistMoves
        if FairPlay.startsWithHeartlight(afterLosses: losses) { engine.grantHeartlight() }
        plantStreakGifts()
        collectedCount = 0
        blockersRemaining = definition.blockers.count
        locksRemaining = engine.locks.count
        status = .playing
        selectedBooster = nil
        lastTurn = nil
        lastVictoryStars = 0
        victoryNote = nil
        movesUsed = 0
        continuesUsed = 0
        defaults.removeObject(forKey: Self.continuesKey)
        defaults.removeObject(forKey: Self.helpersKey)
        discoverBoard()
        persistProgress()
    }

    /// The same level again after a win.
    func replay() {
        guard status == .won else { return }
        beginLevel()
    }

    // MARK: Fair recovery

    private static let lossStreakKey = "sr.lossStreak.v1"

    private func lossStreak(on level: Int) -> Int {
        guard let stored = defaults.array(forKey: Self.lossStreakKey) as? [Int], stored.count == 2, stored[0] == level else { return 0 }
        return max(0, stored[1])
    }

    // MARK: Daily challenges

    private struct DailySave: Codable {
        let day: String
        let challenges: [DailyChallenge]
    }

    private static let dailyChallengeKey = "sr.dailyChallenges.v1"

    func refreshDailyChallenges() {
        let saved = defaults.data(forKey: Self.dailyChallengeKey).flatMap { try? JSONDecoder().decode(DailySave.self, from: $0) }
        if let saved, saved.day == todayKey {
            if dailyChallenges != saved.challenges { dailyChallenges = saved.challenges }
        } else {
            // A prize that was won yesterday and left there comes with a letter.
            if let saved {
                for won in saved.challenges where won.isComplete && !won.claimed && payOnce("challenge.\(saved.day).\(won.id)") {
                    deliver(RealmLetter(id: "challenge.\(saved.day).\(won.id)", kind: .prize, title: won.title, words: "You did it, and the prize was left behind.", art: won.goal.art, coins: won.rewardCoins, date: now()))
                }
            }
            dailyChallenges = DailyChallenge.challenges(forDay: todayKey, highestLevel: highestUnlockedLevel).map { fresh in
                guard paid.has("challenge.\(todayKey).\(fresh.id)") else { return fresh }
                var done = fresh
                done.progress = fresh.target
                done.claimed = true
                return done
            }
            persistDailyChallenges()
        }
    }

    func claimChallenge(_ id: DailyChallenge.ID) {
        refreshDailyChallenges()
        guard let index = dailyChallenges.firstIndex(where: { $0.id == id }),
              dailyChallenges[index].isComplete, !dailyChallenges[index].claimed else { return }
        dailyChallenges[index].claimed = true
        persistDailyChallenges()
        guard payOnce("challenge.\(todayKey).\(id)") else { return }
        addCoins(dailyChallenges[index].rewardCoins)
        GameAudioManager.shared.play(.reward)
    }

    var claimableChallengeCount: Int { dailyChallenges.filter { $0.isComplete && !$0.claimed }.count }

    /// A goal that this turn has reached, said once.
    private var finishedGoal: String?

    private func recordChallenges(_ update: (inout DailyChallenge) -> Void) {
        refreshDailyChallenges()
        for index in dailyChallenges.indices where !dailyChallenges[index].isComplete {
            update(&dailyChallenges[index])
            if dailyChallenges[index].isComplete { finishedGoal = "Quest done! Your prize waits in Quests." }
        }
        persistDailyChallenges()
    }

    private func persistDailyChallenges() {
        guard let data = try? JSONEncoder().encode(DailySave(day: todayKey, challenges: dailyChallenges)) else { return }
        defaults.set(data, forKey: Self.dailyChallengeKey)
    }

    // MARK: Events

    private static let eventsKey = "sr.events.v1"

    /// Moves on to the next run when one ends. A finished prize nobody collected comes with a letter.
    func refreshEvents() {
        let date = now()
        let saved = defaults.data(forKey: Self.eventsKey).flatMap { try? JSONDecoder().decode([RealmEvent].self, from: $0) } ?? []
        let known = saved.isEmpty ? events : saved
        var next: [RealmEvent] = []
        for fresh in RealmEvent.current(at: date) {
            guard let old = known.first(where: { $0.kind == fresh.kind }) else { next.append(fresh); continue }
            if old.run == fresh.run { next.append(old); continue }
            if old.isComplete, !old.claimed, payOnce(Self.name(of: old)) {
                deliver(RealmLetter(id: Self.name(of: old), kind: .prize, title: old.kind.title, words: "The event is over. Your prize is safe.", art: old.kind.emblem, coins: old.kind.rewardCoins, booster: old.kind.prize.rawValue, count: 1, date: date))
            }
            // A clock that was set back cannot bring a finished run back to life.
            var run = fresh
            if paid.has(Self.name(of: fresh)) { run.progress = run.target; run.claimed = true }
            next.append(run)
        }
        guard next != events || saved != next else { return }
        events = next
        persistEvents()
    }

    private static func name(of event: RealmEvent) -> String { "event.\(event.id).\(event.run)" }

    @discardableResult
    func claimEvent(_ id: RealmEvent.ID) -> Bool {
        refreshEvents()
        guard let index = events.firstIndex(where: { $0.id == id }), events[index].isComplete, !events[index].claimed else { return false }
        events[index].claimed = true
        persistEvents()
        guard payOnce(Self.name(of: events[index])) else { return false }
        award(events[index])
        GameAudioManager.shared.play(.reward)
        return true
    }

    /// Said when the level the player stands on cannot bring this event forward. Any other level can.
    func detour(for event: RealmEvent) -> String? {
        guard !event.isComplete else { return nil }
        switch event.kind {
        case .blossom where definition.config.spawnWeights["\(GemKind.amethyst)"] == nil: return "None on level \(level). Replay another level."
        case .crystals where definition.blockers.isEmpty && definition.locks.isEmpty: return highestUnlockedLevel < 4 ? "The first ones wait on level 3." : "None on level \(level). Replay another level."
        default: return nil
        }
    }

    var claimableEventCount: Int { events.filter { $0.isComplete && !$0.claimed }.count }
    /// Everything waiting to be collected, for the badges on Home and Profile.
    var waitingRewardCount: Int { claimableEventCount + questsReady + starChestsWaiting + (canClaimDailyReward ? 1 : 0) + (welcomeGift == nil ? 0 : 1) + mail.prizes.count }
    /// The number on the envelope: prizes to collect and receipts not yet seen.
    var inboxCount: Int { waitingRewardCount + mail.unread }

    private func award(_ event: RealmEvent) {
        addCoins(event.kind.rewardCoins)
        receive(BoosterGift(booster: event.kind.prize, count: 1))
    }

    private func recordEvents(_ update: (inout RealmEvent) -> Void) {
        refreshEvents()
        for index in events.indices where !events[index].isComplete {
            update(&events[index])
            if events[index].isComplete { finishedGoal = "\(events[index].kind.title) done! Your prize waits in Events." }
        }
        persistEvents()
    }

    private func persistEvents() {
        if let data = try? JSONEncoder().encode(events) { defaults.set(data, forKey: Self.eventsKey) }
    }

    // MARK: Learning by playing

    private static let coachedKey = "sr.coach.seen.v1"

    /// Shows a tip once, at the moment it is useful.
    private func offer(_ tip: CoachTip) {
        var seen = Set(defaults.stringArray(forKey: Self.coachedKey) ?? [])
        guard seen.insert(tip.id).inserted else { return }
        defaults.set(Array(seen).sorted(), forKey: Self.coachedKey)
        coachTip = tip
    }

    func dismissCoachTip() { coachTip = nil }
    func tellAboutHurrying() { offer(CoachTip(id: "hurry", text: "Enjoy the show, or tap the board to speed it up.")) }

    /// Called when a board first appears, so new obstacles are explained before the first move.
    func coachLevelStart() {
        coachTip = nil
        guard status == .playing else { return }
        if assistMoves > 0 {
            coachTip = CoachTip(id: "assist", text: "I found \(assistMoves) extra moves for you. Let's get it this time!")
        } else if !streakGifts.isEmpty, movesUsed == 0 {
            coachTip = CoachTip(id: "streak", text: "\(winStreak) wins in a row! I left you \(streakGifts.count == 1 ? "a gift" : "\(streakGifts.count) gifts") on the board.", art: streakGifts.last?.artName)
        } else if let kind = definition.featuredBlocker {
            offer(CoachTip(id: "blocker.\(kind.rawValue)", text: "\(kind.displayName): \(kind.rule)", art: kind.artName))
        } else if let lock = definition.featuredLock {
            offer(CoachTip(id: "lock.\(lock.rawValue)", text: "\(lock.displayName): \(lock.rule)", art: lock.artName))
        } else if level == 1 && moves == definition.moves {
            offer(CoachTip(id: "swap", text: "Slide a jewel to line up three of a kind."))
        } else if level == 2 {
            offer(CoachTip(id: "four", text: "Line up four and you make a Lightning gem. Try it!", art: "LightningGem"))
        } else if level == 3 {
            offer(CoachTip(id: "square", text: "Make a 2 by 2 square for a Heartlight Gem.", art: "HeartlightWrappedJewel"))
        }
    }

    private func coach(after result: TurnResult) {
        coachTip = nil
        guard status == .playing else { return }
        switch result.createdPower {
        case .row, .column: offer(CoachTip(id: "made.rocket", text: result.createdPower == .row ? "Row Lightning! Match it to clear its whole row." : "Column Lightning! Match it to clear its whole column.", art: result.createdPower == .row ? "LightningRow" : "LightningColumn"))
        case .bomb: offer(CoachTip(id: "made.bomb", text: "A Blast Gem! Match it, or swap it with a Lightning Gem for a Cross Blast.", art: "BoosterBomb"))
        case .prism: offer(CoachTip(id: "made.prism", text: "A Color Bomb! Swap it with any jewel to clear that colour. Two together make a Color Storm.", art: "PrismaticSurge"))
        case .heartlight: offer(CoachTip(id: "made.heartlight", text: "A Heartlight Gem! Swap it with another power jewel for a huge combo.", art: "HeartlightWrappedJewel"))
        case .star: offer(CoachTip(id: "made.star", text: "A Star Gem! Match it to clear a row and a column at once.", art: "StarCrystal"))
        case .swirl: offer(CoachTip(id: "made.swirl", text: "A Rainbow Gem! Match it and two whole colours are pulled in.", art: "SwirlOrb"))
        case .butterfly, .none:
            if engine.board.joined().contains(where: { $0?.power == .butterfly }) {
                offer(CoachTip(id: "made.butterfly", text: "A long chain left a butterfly! It flies to whatever needs help most.", art: "ButterflyJewel"))
            } else if let lock = definition.featuredLock, engine.locks.values.contains(where: { $0.kind != lock }),
                      let other = engine.locks.values.map(\.kind).first(where: { $0 != lock }) {
                offer(CoachTip(id: "lock.\(other.rawValue)", text: "\(other.displayName): \(other.rule)", art: other.artName))
            } else if result.events.contains(where: { $0.phase == .blockersEvolved }) {
                let honey = engine.blockerKinds.values.contains(.honey)
                offer(CoachTip(id: honey ? "honey.spread" : "moss.grew", text: honey ? "The honey spread! Match beside it to stop it." : "The moss grew back. Keep cutting it.",
                               art: honey ? "HoneyBlocker" : "MossBlocker"))
            } else if surgeProgress > 0.6 {
                offer(CoachTip(id: "surge", text: "The rainbow bar is nearly full. A big match will release a Prismatic Surge!", art: "OverdriveEmblem"))
            }
        }
    }

    /// Stars this level would award if it were won now.
    var projectedStars: Int {
        definition.config.starRule.stars(movesUsed: movesUsed, of: definition.moves, score: score)
    }

    /// What three stars take on this level, for the card before it.
    var starGoalText: String {
        let rule = definition.config.starRule, spare = "\(rule.threeMoves) moves left"
        return "3 stars: " + (rule.threeScore.map { "\(spare) or \($0.formatted()) points" } ?? spare)
    }

    func best(for level: Int) -> Int? { levelBests[level] }
    /// The number on the leaderboard: every level counts with its best result.
    var totalBestScore: Int { levelBests.values.reduce(0, +) }

    /// Stars, coins, best score and the note, all from the board as it stood when the last goal was met.
    private func settleVictory() {
        let earned = projectedStars, before = levelStars[level] ?? 0, known = friendsMet
        lastVictoryStars = earned
        victoryNote = Self.note(for: definition.config.starRule.missing(movesUsed: movesUsed, of: definition.moves, score: score), stars: earned, budget: definition.moves)
        if before == 0 { keepStreak(winStreak + 1) }
        pay(for: earned, before: before)
        levelStars[level] = max(before, earned)
        persistLevelStars()
        recordBest()
        if victoryNote == nil || (before == 0 && masterOfLevel != nil) { victoryNote = nextJoy }
        if let friend = friendsMet.first(where: { !known.contains($0) }) { victoryNote = "\(friend.name) is your friend now!" }
    }

    /// What is worth looking forward to, once this level has given all its stars.
    private var nextJoy: String? {
        if let master = masterOfLevel, masterQuests.contains(where: { $0.id == "master.\(level)" && !$0.isClaimed }) { return "\(master.name)'s gift is waiting in your Inbox!" }
        if starChestsWaiting > 0 { return "A star chest is waiting in your Inbox!" }
        for ahead in 1...4 {
            if let idea = LevelDesign.definition(for: level + ahead).config.introduces?.teaser { return "Level \(level + ahead) brings \(idea)" }
        }
        let stars = StarChest.missing(stars: totalStars)
        return stars == 1 ? "1 more star to the next chest" : "\(stars) more stars to the next chest"
    }

    /// The friend whose quest is done and whom the player has not met on the map yet: the latest, if there are several.
    var friendToMeet: CastMember? { friendsMet.last { !friendsGreeted.contains($0) } }
    private var friendsGreeted: [CastMember] { CastMember.met(in: defaults.string(forKey: "sr.friendsGreeted") ?? "") }
    func greetFriends() { defaults.set(friendsMet.map(\.rawValue).joined(separator: ","), forKey: "sr.friendsGreeted") }

    /// The pages that show friends read this list.
    private func noteFriends() {
        let list = friendsMet.map(\.rawValue).joined(separator: ",")
        if defaults.string(forKey: CastMember.metKey) != list { defaults.set(list, forKey: CastMember.metKey) }
    }

    // MARK: Coming back

    /// The day, counted from 1970 in the player's own time zone.
    private var today: Int {
        let date = now()
        return Int(((date.timeIntervalSince1970 + Double(TimeZone.current.secondsFromGMT(for: date))) / 86_400).rounded(.down))
    }

    /// The game was opened. After some days away a gift waits, and nothing has been taken.
    func arrive() {
        keepTime()
        let away = rhythm.visit(on: today)
        persistRhythm()
        guard welcomeGift == nil, let gift = WelcomeBack.gift(daysAway: away) else { return }
        welcomeGift = gift
        defaults.set(["booster": gift.booster.rawValue, "count": gift.count], forKey: Self.welcomeKey)
        toast = "Welcome back! A gift waits in your Inbox."
    }

    func claimWelcomeGift() {
        guard let gift = welcomeGift else { return }
        welcomeGift = nil
        defaults.removeObject(forKey: Self.welcomeKey)
        receive(gift)
        addLives(maxLives)
        GameAudioManager.shared.play(.reward)
        toast = "+\(gift.spoken) and full hearts"
    }

    private func persistRhythm() { defaults.set(try? JSONEncoder().encode(rhythm), forKey: Self.rhythmKey) }

    /// What the shop may say by itself, if anything.
    func shopAdvice(sellsPass: Bool, sellsElixir: Bool) -> ShopAdvice? {
        let advice = ShopAdvice.pick(.init(lives: lives, isEndless: hasEndlessLives, diamonds: diamonds, refillCost: Self.refillDiamonds, secondsToHeart: nextLifeSeconds,
                                           isPremium: isPremium, sellsPass: sellsPass, sellsElixir: sellsElixir,
                                           timesOutThisWeek: rhythm.timesOut(inWeekBefore: now().timeIntervalSince1970), daysThisWeek: rhythm.daysPlayed(inWeekOf: today),
                                           daysSincePass: rhythm.passShown.map { today - $0 }))
        if advice?.goal == .pass, lives > 0, rhythm.passShown != today { rhythm.passShown = today; persistRhythm() }
        return advice
    }

    /// Whether five more moves are likely to be enough.
    var continueOutlook: ContinueOutlook {
        var gaps = objectives.map { (missing: $0.remaining, done: total(of: $0) - $0.remaining, name: $0.art == definition.collectionKind?.artName ? "\($0.name) \($0.remaining == 1 ? "jewel" : "jewels")" : $0.name) }
        gaps.append((missing: max(0, targetScore - score), done: score, name: "points"))
        return .of(gaps: gaps, movesUsed: movesUsed, moreMoves: Self.continueMoves)
    }

    /// The win streak as the level card tells it. Only levels that are still to be won count.
    var streakLine: String? {
        guard winStreak > 0, (levelStars[level] ?? 0) == 0 else { return nil }
        let wins = winStreak == 1 ? "1 win in a row" : "\(winStreak) wins in a row"
        guard winStreak < WinStreak.step * 3 else { return "\(wins)! Three gifts on every board" }
        let next = (winStreak / WinStreak.step + 1) * WinStreak.step
        return "\(wins)! Next gift at \(next)"
    }

    // MARK: Star chests and streaks

    var totalStars: Int { levelStars.values.reduce(0, +) }
    var starChestsWaiting: Int { max(0, StarChest.earned(stars: totalStars) - starChestsOpened) }
    var nextStarChest: (number: Int, coins: Int, booster: Booster) { let number = starChestsOpened + 1; return (number, StarChest.coins(number), StarChest.booster(number)) }

    func openStarChest() {
        guard starChestsWaiting > 0 else { return }
        let chest = nextStarChest
        starChestsOpened += 1
        defaults.set(starChestsOpened, forKey: Self.starChestsKey)
        receive(BoosterGift(booster: chest.booster, count: Booster.packSize))
        addCoins(chest.coins)
        addDiamonds(StarChest.diamonds)
        GameAudioManager.shared.play(.reward)
        toast = "+\(chest.coins.formatted()) coins, \(StarChest.diamonds) diamonds and \(Booster.packSize) \(chest.booster.title)"
    }

    private func keepStreak(_ wins: Int) {
        winStreak = wins
        defaults.set(wins, forKey: Self.winStreakKey)
    }

    /// Only levels that are still to be won get gifts, so an old level cannot be farmed.
    private func plantStreakGifts() {
        streakGifts = (levelStars[level] ?? 0) == 0 ? WinStreak.gifts(for: winStreak) : []
        if !streakGifts.isEmpty, !engine.plantStart(streakGifts.map(\.power)).isValid { streakGifts = [] }
    }

    private func pay(for earned: Int, before: Int) {
        victoryRewardCoins = VictoryReward.coins(earned: earned, before: before, isFirstWin: before == 0, isFinale: level % DifficultyCurve.chapterLength == 0)
        defaults.set(victoryRewardCoins, forKey: Self.lastRewardKey)
        addCoins(victoryRewardCoins)
    }

    private func recordBest() {
        let old = levelBests[level]
        guard score > old ?? 0 else { return }
        levelBests[level] = score
        defaults.set(Dictionary(uniqueKeysWithValues: levelBests.map { (String($0.key), $0.value) }), forKey: Self.levelBestsKey)
        if old != nil, lastVictoryStars == 3 { victoryNote = "New best score!" }
    }

    static func note(for missing: (stars: Int, moves: Int, points: Int?)?, stars: Int, budget: Int) -> String? {
        guard let missing else { return stars < 3 ? "Win within \(budget) moves for more stars" : nil }
        let moves = missing.moves == 1 ? "1 more move" : "\(missing.moves) more moves"
        return moves + (missing.points.map { " or \($0.formatted()) points" } ?? "") + " for \(missing.stars) stars"
    }

    private static func readNumbers(_ key: String, from defaults: UserDefaults) -> [Int: Int] {
        Dictionary((defaults.dictionary(forKey: key) ?? [:]).compactMap { name, value in
            guard let number = Int(name), number > 0, let value = value as? Int, value > 0 else { return nil }
            return (number, value)
        }, uniquingKeysWith: max)
    }

    var standing: Standing { Standing(stars: totalStars, score: totalBestScore, levels: highestUnlockedLevel - 1) }

    // MARK: A new phone

    var backup: PlayerBackup {
        PlayerBackup(highestLevel: highestUnlockedLevel, stars: levelStars, bests: levelBests, discoveries: discoveries,
                     name: defaults.string(forKey: "sr.profile.name") ?? "", coins: coins, diamonds: diamonds,
                     boosters: Dictionary(uniqueKeysWithValues: boosterStock.map { ($0.key.rawValue, $0.value) }), installs: [installID], made: madeCounts, quests: claimedQuests, chests: starChestsOpened, treasures: dailyTreasures)
    }

    private var installID: String {
        if let id = defaults.string(forKey: "sr.install.id") { return id }
        let id = UUID().uuidString
        defaults.set(id, forKey: "sr.install.id")
        return id
    }

    /// Nothing has been won, earned or bought on this phone yet.
    var isUntouched: Bool { highestUnlockedLevel == 1 && levelStars.isEmpty && coins == 0 && diamonds == 0 && boosterStock.isEmpty }

    /// Takes in progress from the player's other phone. Nothing earned here is ever lowered. A new
    /// phone also receives the coins and boosters, once.
    func absorb(_ other: PlayerBackup) {
        let isNewPhone = !other.installs.contains(installID), wasUntouched = isUntouched, all = backup.merged(with: other)
        guard isNewPhone || all.highestLevel > highestUnlockedLevel || all.stars != levelStars || all.bests != levelBests || all.discoveries != discoveries || all.made != madeCounts || (all.quests ?? []) != claimedQuests || (all.chests ?? 0) > starChestsOpened || (all.treasures ?? 0) > dailyTreasures else { return }
        // Before the stars arrive, so that their chests are not opened a second time.
        starChestsOpened = max(starChestsOpened, all.chests ?? 0)
        defaults.set(starChestsOpened, forKey: Self.starChestsKey)
        dailyTreasures = max(dailyTreasures, all.treasures ?? 0)
        defaults.set(dailyTreasures, forKey: Self.dailyTreasuresKey)
        levelStars = all.stars.filter { $0.key > 0 && (1...3).contains($0.value) }
        levelBests = all.bests.filter { $0.key > 0 && $0.value > 0 }
        highestUnlockedLevel = max(1, all.highestLevel)
        for find in all.discoveries.subtracting(discoveries).sorted() { discoveries.insert(find) }
        defaults.set(Array(discoveries).sorted(), forKey: Self.discoveriesKey)
        madeCounts = all.made ?? madeCounts
        defaults.set(madeCounts, forKey: Self.madeCountsKey)
        for quest in (all.quests ?? []).subtracting(claimedQuests).sorted() { markClaimed(quest) }
        defaults.set(highestUnlockedLevel, forKey: "sr.highestUnlockedLevel")
        defaults.set(Dictionary(uniqueKeysWithValues: levelBests.map { (String($0.key), $0.value) }), forKey: Self.levelBestsKey)
        if !all.name.isEmpty { defaults.set(all.name, forKey: "sr.profile.name") }
        persistLevelStars()
        guard isNewPhone else { return }
        addCoins(max(0, min(Self.mostCoins, other.coins)))
        addDiamonds(max(0, min(Self.mostDiamonds, other.diamonds ?? 0)))
        for (name, count) in other.boosters { if let booster = Booster(rawValue: name), count > 0 { boosterStock[booster] = min(Self.mostBoosters, stock(of: booster) + count) } }
        persistBoosterStock()
        if wasUntouched, highestUnlockedLevel > 1, !restartCostsLife { selectLevel(highestUnlockedLevel) }
        toast = "Welcome back! Your progress is here."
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
        noteFriends()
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
              }),
              save.engine.locks.keys.allSatisfy({ point in
                  (0..<GameEngine.size).contains(point.row) && (0..<GameEngine.size).contains(point.column)
                      && save.engine.board[point.row][point.column] != nil
              }) else { return false }
        for row in 0..<GameEngine.size {
            for column in 0..<GameEngine.size {
                let point = GridPoint(row: row, column: column)
                if save.engine.blockers[point] == nil && save.engine.board[row][column] == nil && !save.engine.voids.contains(point) {
                    return false
                }
            }
        }
        return save.status != LevelStatus.playing.rawValue || save.engine.isPlayable
    }

    private func persistProgress() {
        let save = ActiveLevelSave(schemaVersion: 1, engine: engine, score: score,
                                   moves: moves, level: level, collectedCount: collectedCount,
                                   status: status.rawValue, config: definition.config, movesUsed: movesUsed)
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
        // A clock that was set back must not keep the hearts away.
        if last <= 0 || last > currentTimestamp { last = currentTimestamp; defaults.set(last, forKey: "sr.life.last") }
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
                                appliedPurchaseTransactionIDs: appliedPurchaseTransactionIDs,
                                diamonds: diamonds, endlessUntil: endlessUntil.timeIntervalSince1970)
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: Self.walletStateKey)
        // Keep legacy keys in sync for older app versions; walletStateKey is authoritative.
        defaults.set(coins, forKey: "sr.coins")
        defaults.set(lives, forKey: "sr.lives")
    }

    private var todayKey: String {
        // The same calendar on every phone, whichever one the player reads.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let parts = calendar.dateComponents([.year, .month, .day], from: now())
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }
}

struct CoachTip: Identifiable, Equatable {
    let id: String
    let text: String
    var art: String?
}

struct LevelObjective: Identifiable, Equatable {
    let art: String
    let remaining: Int
    let name: String
    var id: String { art }
}

enum LevelStatus: String { case playing, won, lost }

private extension Int {
    func clamped(to range: ClosedRange<Int>) -> Int { Swift.min(Swift.max(self, range.lowerBound), range.upperBound) }
}
