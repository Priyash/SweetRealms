import Foundation

/// A letter in the Inbox. The game writes its own: a prize that was won and not collected in time, or the receipt of a purchase.
/// Nothing comes from a server, so the Inbox works without the internet and no letter can promise what the game does not hold.
struct RealmLetter: Codable, Equatable, Identifiable {
    enum Kind: String, Codable { case prize, receipt }

    let id: String, kind: Kind, title: String, words: String, art: String
    var coins = 0, diamonds = 0
    /// Boosters inside, as they are saved.
    var booster: String?, count = 0
    let date: Date
    var isRead = false

    var gift: BoosterGift? { booster.flatMap(Booster.init).flatMap { count > 0 ? BoosterGift(booster: $0, count: count) : nil } }

    /// "Today", "Yesterday" or "5 days ago".
    func age(at now: Date, calendar: Calendar = .current) -> String {
        let days = max(0, calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0)
        return days == 0 ? "Today" : days == 1 ? "Yesterday" : "\(days) days ago"
    }

    /// The receipt of a purchase, with everything that arrived.
    static func receipt(order: String, coins: Int, diamonds: Int, lives: Int, hammers: Int, endlessHours: Int, date: Date) -> RealmLetter {
        var goods: [String] = []
        if coins > 0 { goods.append("\(coins.formatted()) coins") }
        if diamonds > 0 { goods.append("\(diamonds.formatted()) diamonds") }
        if lives > 0 { goods.append("\(lives) lives") }
        if hammers > 0 { goods.append("\(hammers) Hammers") }
        if endlessHours > 0 { goods.append("\(endlessHours) hours of endless lives") }
        let list = goods.count > 1 ? goods.dropLast().joined(separator: ", ") + " and " + goods[goods.count - 1] : goods.first ?? "Your order"
        return RealmLetter(id: "order.\(order)", kind: .receipt, title: "Thank you!", words: "\(list) arrived.", art: diamonds > 0 ? "ShopGemBox" : coins > 0 ? "ShopCoinHeap" : "CurrencyHeart", date: date)
    }
}

/// The letters that are kept. A prize stays until it is collected; receipts are put away after sixty days.
struct RealmMailbox: Codable, Equatable {
    static let receiptDays = 60.0, mostReceipts = 20
    private(set) var letters: [RealmLetter] = []

    var prizes: [RealmLetter] { letters.filter { $0.kind == .prize } }
    var receipts: [RealmLetter] { letters.filter { $0.kind == .receipt } }
    var unread: Int { receipts.filter { !$0.isRead }.count }

    /// Newest first. The same letter never comes twice.
    mutating func deliver(_ letter: RealmLetter) {
        guard !letters.contains(where: { $0.id == letter.id }) else { return }
        letters.insert(letter, at: 0)
        tidy(at: letter.date)
    }
    mutating func take(_ id: RealmLetter.ID) -> RealmLetter? {
        guard let place = letters.firstIndex(where: { $0.id == id && $0.kind == .prize }) else { return nil }
        return letters.remove(at: place)
    }
    mutating func read() { for index in letters.indices where letters[index].kind == .receipt { letters[index].isRead = true } }
    mutating func tidy(at now: Date) {
        let kept = Set(receipts.filter { now.timeIntervalSince($0.date) < Self.receiptDays * 86_400 }.prefix(Self.mostReceipts).map(\.id))
        letters.removeAll { $0.kind == .receipt && !kept.contains($0.id) }
    }
}

/// What has been paid out, by name and date, so that nothing is paid twice, whatever the clock of the phone says.
struct PaidOnce: Codable, Equatable {
    static let most = 600
    private(set) var names: [String] = []
    func has(_ name: String) -> Bool { names.contains(name) }
    /// True the first time.
    mutating func pay(_ name: String) -> Bool {
        guard !has(name) else { return false }
        names = Array((names + [name]).suffix(Self.most))
        return true
    }
}
