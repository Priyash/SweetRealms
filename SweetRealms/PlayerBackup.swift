import Combine
import Foundation

/// What a player would miss on a new phone. It is kept in the player's own iCloud, where only
/// they can read it, so no account and no password are needed.
struct PlayerBackup: Codable, Equatable {
    var schemaVersion = 1
    var highestLevel = 1
    var stars: [Int: Int] = [:]
    var bests: [Int: Int] = [:]
    var discoveries: Set<String> = []
    var name = ""
    var coins = 0
    var diamonds: Int?
    var boosters: [String: Int] = [:]
    /// Every installation that has already taken part. One that is missing here is new, and only a
    /// new one receives the coins and boosters, so the same coins never count twice.
    var installs: Set<String> = []
    /// How often each power gem was made. Missing in copies from before it was counted.
    var made: [String: Int]?
    /// Quests whose prize was collected, so another phone does not pay them again.
    var quests: Set<String>?
    /// Star chests opened and daily treasures taken. Without them a new phone would open every chest again.
    var chests: Int?, treasures: Int?

    /// Two phones, one player: the best of both. Coins and boosters are those of the phone that saves.
    func merged(with other: PlayerBackup) -> PlayerBackup {
        var all = self
        all.highestLevel = max(highestLevel, other.highestLevel)
        all.stars.merge(other.stars, uniquingKeysWith: max)
        all.bests.merge(other.bests, uniquingKeysWith: max)
        all.discoveries.formUnion(other.discoveries)
        all.installs.formUnion(other.installs)
        all.made = (made ?? [:]).merging(other.made ?? [:], uniquingKeysWith: max)
        all.quests = (quests ?? []).union(other.quests ?? [])
        all.chests = max(chests ?? 0, other.chests ?? 0)
        all.treasures = max(treasures ?? 0, other.treasures ?? 0)
        if all.name.isEmpty { all.name = other.name }
        return all
    }
}

/// The part of iCloud's small key-value store that the game uses, so tests can stand in for it.
protocol BackupStore: AnyObject {
    func data(forKey key: String) -> Data?
    func set(_ data: Data?, forKey key: String)
    @discardableResult func synchronize() -> Bool
}

extension NSUbiquitousKeyValueStore: BackupStore {}

/// Carries progress between the player's phones. Without iCloud it does nothing and says nothing.
@MainActor
final class CloudSave: ObservableObject {
    private static let key = "sr.backup.v1"
    private let store: BackupStore
    private var observer: NSObjectProtocol?
    private var lastSaved: PlayerBackup?
    @Published private(set) var isAvailable: Bool

    init(store: BackupStore = NSUbiquitousKeyValueStore.default, isAvailable: Bool = FileManager.default.ubiquityIdentityToken != nil) {
        self.store = store
        self.isAvailable = isAvailable
    }

    deinit { if let observer { NotificationCenter.default.removeObserver(observer) } }

    func start(with game: GameSession) {
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: nil, queue: .main) { [weak self, weak game] _ in
            Task { @MainActor in
                self?.isAvailable = true
                if let game { self?.bringIn(to: game) }
            }
        }
        store.synchronize()
        bringIn(to: game)
    }

    private func bringIn(to game: GameSession) {
        if let saved { game.absorb(saved) }
        save(game)
    }

    /// Never writes less than is already there, and nothing before there is something to keep.
    func save(_ game: GameSession) {
        guard !game.isUntouched else { return }
        let mine = game.backup, next = saved.map(mine.merged) ?? mine
        guard next != lastSaved, let data = try? JSONEncoder().encode(next) else { return }
        lastSaved = next
        store.set(data, forKey: Self.key)
    }

    private var saved: PlayerBackup? { store.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(PlayerBackup.self, from: $0) } }
}
