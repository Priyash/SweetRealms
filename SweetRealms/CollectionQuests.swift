import GameCore
import SwiftUI

/// A quest without a deadline. Everything the Collection shows belongs to one: each artifact is a landmark that a
/// level restores, and each family of pieces is found by playing the board.
struct RealmQuest: Identifiable, Equatable {
    let id: String
    let title: String
    let art: String
    /// An artifact is a picture of its place on the map; the rest are pieces of the board.
    var isScene = false
    let progress: Int
    let target: Int
    let coins: Int
    var diamonds = 0
    /// Boosters it pays, where it pays any.
    var gift: BoosterGift?
    var isClaimed = false
    var isComplete: Bool { progress >= target }
    var isReady: Bool { isComplete && !isClaimed }
}

extension CollectionFamily {
    /// The pieces of this family, with what the player has really found. Every picture is the one the board uses.
    @MainActor func entries(in game: GameSession) -> [CollectionEntry] {
        switch self {
        case .gems:
            return GemKind.allCases.map { CollectionEntry(id: "jewel.\($0)", art: $0.artName, title: "\($0)".capitalized, detail: "Clear a \($0) on any board.", isFound: game.hasDiscovered("jewel.\($0)")) }
        case .locks:
            return LockKind.allCases.map { CollectionEntry(id: "lock.\($0.rawValue)", art: $0.artName, title: $0.displayName, detail: $0.rule, isFound: game.hasDiscovered("lock.\($0.rawValue)")) }
        case .obstacles:
            return BlockerKind.allCases.map { CollectionEntry(id: "blocker.\($0.rawValue)", art: $0.artName, title: $0.displayName, detail: $0.rule, isFound: game.hasDiscovered("blocker.\($0.rawValue)")) }
        case .powers:
            return PowerEntry.made.map { CollectionEntry(id: $0.id, art: $0.art, title: $0.label, detail: $0.detail, isFound: game.timesMade($0) > 0, rule: $0.rule) }
        case .artifacts:
            return Landmark.all.map { level, name in
                let found = game.completedCampaignLevels >= level
                return CollectionEntry(id: "artifact.\(level)", art: "Landmark\(level)", title: name, detail: found ? "Restored at level \(level)." : "Complete level \(level) to restore this landmark.", isFound: found, isScene: true)
            }
        case .companions:
            // In the order in which they are met.
            return CastMember.allCases.sorted { ($0.joins, $0.rawValue) < ($1.joins, $1.rawValue) }.map { companion($0, in: game) }
        }
    }

    @MainActor private func companion(_ member: CastMember, in game: GameSession) -> CollectionEntry {
        let home: String = member.realm.map { "the \($0.kingdom) Kingdom" } ?? "every kingdom"
        if let master = RealmMaster.allCases.first(where: { $0.member == member }) {
            let found: Bool = game.hasBeaten(master), first: Int = master.levels.first ?? 10
            let detail: String = found ? "\(master.title), and your friend now." : "\(master.title). Win level \(first) to make friends."
            return CollectionEntry(id: "master.\(master.rawValue)", art: member.art + "Idle", title: member.name, detail: detail, isFound: found)
        }
        let found: Bool = game.hasMet(member)
        var detail = "Your friend in \(home)."
        if !found, let stars = member.starsToMeet { detail = "Win \(stars) stars in \(home) to make friends." } else if !found { detail = "Reach level \(member.joins) to meet this friend." }
        return CollectionEntry(id: "companion.\(member.rawValue)", art: member.art + "Idle", title: member.name, detail: detail, isFound: found)
    }

    /// Three pieces of the family for its cover, so the cover is made of what the board shows.
    var cover: [String] {
        switch self {
        case .gems: return [GemKind.sapphire.artName, GemKind.emerald.artName, GemKind.ruby.artName]
        case .powers: return ["LightningRow", "BoosterBomb", "SwirlOrb"]
        case .obstacles: return [BlockerKind.moss.artName, BlockerKind.crate.artName, BlockerKind.blossom.artName]
        case .locks: return [LockKind.vine.artName, LockKind.honey.artName, LockKind.chain.artName]
        case .artifacts: return ["Landmark20"]
        case .companions: return ["NovaIdle", "PipIdle", "SparkIdle"]
        }
    }

    fileprivate var questTitle: String {
        switch self {
        case .gems: return "All jewels"
        case .powers: return "All power gems"
        case .obstacles: return "All obstacles"
        case .locks: return "All locks"
        case .artifacts: return "All artifacts"
        case .companions: return "All companions"
        }
    }
}

extension GameSession {
    static let artifactCoins = 300, friendCoins = 600, familyCoins = 1_000, familyDiamonds = 5

    var artifactQuests: [RealmQuest] {
        Landmark.all.map { level, name in
            let id = "artifact.\(level)"
            return RealmQuest(id: id, title: name, art: "Landmark\(level)", isScene: true, progress: min(level, completedCampaignLevels), target: level, coins: Self.artifactCoins, isClaimed: claimedQuests.contains(id))
        }
    }

    /// Stars won in one kingdom, on every journey.
    func stars(in realm: AtlasRealm) -> Int { levelStars.reduce(0) { $0 + (AtlasRealm.containing(level: $1.key) == realm ? $1.value : 0) } }

    /// Every kingdom has animals to befriend. The stars won there are the quest; the friend comes as soon as it is done, and the
    /// coins wait to be collected.
    var friendQuests: [RealmQuest] {
        CastMember.animals.compactMap { member in
            guard let target = member.starsToMeet, let realm = member.realm else { return nil }
            let id = "friend.\(member.rawValue)"
            return RealmQuest(id: id, title: "\(member.name): \(target) \(realm.artName) stars", art: member.art + "Idle", progress: min(target, stars(in: realm)), target: target, coins: Self.friendCoins, isClaimed: claimedQuests.contains(id))
        }
    }
    var friendsMet: [CastMember] { CastMember.animals.filter(hasMet) }
    func hasMet(_ member: CastMember) -> Bool {
        guard let target = member.starsToMeet, let realm = member.realm else { return highestUnlockedLevel >= member.joins }
        return stars(in: realm) >= target
    }

    var familyQuests: [RealmQuest] {
        CollectionFamily.allCases.map { family in
            let all = family.entries(in: self), id = "family.\(family.rawValue)"
            return RealmQuest(id: id, title: family.questTitle, art: family.cover.last ?? "", isScene: family == .artifacts, progress: all.filter(\.isFound).count, target: all.count, coins: Self.familyCoins, diamonds: Self.familyDiamonds, isClaimed: claimedQuests.contains(id))
        }
    }

    var readyQuests: [RealmQuest] { (friendQuests + artifactQuests + masterQuests + familyQuests).filter(\.isReady) }
    /// What the badge on the Quests button counts.
    var questsReady: Int { claimableChallengeCount + readyQuests.count }

    /// The artifact this level restores, until it has been won.
    var artifactOfLevel: (art: String, name: String)? {
        guard let mark = Landmark.all.first(where: { $0.level == level }), completedCampaignLevels < level || status == .won else { return nil }
        return ("Landmark\(mark.level)", mark.name)
    }

    @discardableResult
    func claimQuest(_ id: RealmQuest.ID) -> Bool {
        guard let quest = readyQuests.first(where: { $0.id == id }) else { return false }
        markClaimed(quest.id)
        addCoins(quest.coins)
        if quest.diamonds > 0 { addDiamonds(quest.diamonds) }
        if let gift = quest.gift { receive(gift) }
        GameAudioManager.shared.play(.reward)
        return true
    }

    /// Everything that waits in the inbox, at one touch.
    func collectEverything() {
        for letter in mail.prizes { openLetter(letter.id) }
        claimWelcomeGift()
        if canClaimDailyReward { claimDailyReward() }
        while starChestsWaiting > 0 { openStarChest() }
        for challenge in dailyChallenges where challenge.isComplete && !challenge.claimed { claimChallenge(challenge.id) }
        for event in events where event.isComplete && !event.claimed { claimEvent(event.id) }
        for quest in readyQuests { claimQuest(quest.id) }
    }
}

// MARK: Rows

/// The panel's living layer, so a row can throw its prize from where its button is.
struct PrizeStage {
    static let space = "story.panel"
    let scene: PageStageScene
    let unit: CGFloat

    @MainActor func burst(from frame: CGRect, coins: Int, diamonds: Int) {
        scene.burst(x: frame.midX / unit, y: frame.midY / unit, gems: diamonds > 0 ? 9 : 5, coins: min(14, 6 + coins / 300), scale: 36, power: 1)
    }
}

private struct PrizeStageKey: EnvironmentKey { static let defaultValue: PrizeStage? = nil }

extension EnvironmentValues {
    var prizeStage: PrizeStage? {
        get { self[PrizeStageKey.self] }
        set { self[PrizeStageKey.self] = newValue }
    }
}

/// A list that shows it goes on: a golden bar beside it, and an edge that fades while more waits below.
struct GildedScroll<Content: View>: View {
    @ViewBuilder let content: () -> Content
    private struct Reach: Equatable { var offset: CGFloat = 0, length: CGFloat = 1, room: CGFloat = 1 }
    @State private var reach = Reach()

    var body: some View {
        let more = reach.length - reach.room, isLong = more > 6, share = min(1, max(0, reach.offset / max(1, more)))
        ScrollView(.vertical) {
            content().padding(.vertical, 3).padding(.leading, 2).padding(.trailing, isLong ? 13 : 2)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.always)
        .onScrollGeometryChange(for: Reach.self) { Reach(offset: $0.contentOffset.y, length: $0.contentSize.height, room: $0.containerSize.height) } action: { _, now in reach = now }
        .mask {
            VStack(spacing: 0) {
                LinearGradient(colors: [.black.opacity(isLong && share > 0.02 ? 0.1 : 1), .black], startPoint: .top, endPoint: .bottom).frame(height: 18)
                Color.black
                LinearGradient(colors: [.black, .black.opacity(isLong && share < 0.98 ? 0.1 : 1)], startPoint: .top, endPoint: .bottom).frame(height: 26)
            }
        }
        .overlay(alignment: .topTrailing) {
            if isLong {
                let track = max(1, reach.room - 12), thumb = max(34, track * reach.room / reach.length)
                ZStack(alignment: .top) {
                    Capsule().fill(Color(red: 0.42, green: 0.18, blue: 0.10).opacity(0.30)).frame(width: 6, height: track)
                    Capsule().fill(LinearGradient(colors: [Color(red: 1, green: 0.90, blue: 0.48), Color(red: 0.93, green: 0.56, blue: 0.12)], startPoint: .top, endPoint: .bottom))
                        .overlay(Capsule().strokeBorder(Color(red: 0.55, green: 0.24, blue: 0.05), lineWidth: 1)).frame(width: 7, height: thumb).offset(y: (track - thumb) * share)
                }
                .padding(.top, 6).padding(.trailing, 1).allowsHitTesting(false).accessibilityHidden(true)
            }
        }
    }
}

/// What a quest or a letter pays: coins, and diamonds where there are any.
struct PrizeLine: View {
    let coins: Int
    var diamonds = 0
    var gift: BoosterGift?
    /// Everything it pays, in words.
    var spoken: String {
        [coins > 0 ? "\(coins) coins" : nil, gift?.spoken, diamonds > 0 ? "\(diamonds) diamonds" : nil].compactMap { $0 }.joined(separator: " and ")
    }
    var body: some View {
        HStack(spacing: 3) {
            if coins > 0 {
                Image("CurrencyCoin").resizable().scaledToFit().frame(width: 18, height: 18)
                Text("+\(coins.formatted())").font(StoryFont.price(16)).foregroundStyle(StoryPalette.ink)
            }
            if let gift {
                Image(gift.booster.artName).resizable().scaledToFit().frame(width: 26, height: 26)
                Text("×\(gift.count)").font(StoryFont.price(16)).foregroundStyle(StoryPalette.ink)
            }
            if diamonds > 0 {
                Image("CurrencyDiamond").resizable().scaledToFit().frame(width: 20, height: 20).padding(.leading, 3)
                Text("+\(diamonds)").font(StoryFont.price(16)).foregroundStyle(StoryPalette.ink)
            }
        }
        .lineLimit(1).minimumScaleFactor(0.55)
    }
}

/// A piece of the board, or the picture of a landmark in a golden rim.
struct QuestPicture: View {
    let art: String
    var isScene = false
    var side: CGFloat = 50
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: side * 0.20, style: .continuous)
        Group {
            if isScene {
                Image(art).resizable().scaledToFill().frame(width: side, height: side).clipShape(shape).overlay(shape.strokeBorder(Color(red: 0.90, green: 0.64, blue: 0.22), lineWidth: side * 0.05))
            } else {
                Image(art).resizable().scaledToFit().frame(width: side, height: side)
            }
        }
        .shadow(color: Color(red: 0.4, green: 0.16, blue: 0.12).opacity(0.4), radius: 2, y: 2).accessibilityHidden(true)
    }
}

/// One goal with its picture, how far it has come, and its prize. Ready prizes have a button.
struct QuestRow: View {
    let title: String
    var words: String?
    let art: String
    var isScene = false
    let progress: Int
    let target: Int
    let coins: Int
    var diamonds = 0
    var gift: BoosterGift?
    var isClaimed = false
    let identifier: String
    let onClaim: () -> Void

    @Environment(\.prizeStage) private var prizeStage
    private var isReady: Bool { progress >= target && !isClaimed }

    var body: some View {
        HStack(spacing: 8) {
            QuestPicture(art: art, isScene: isScene)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).pageLabel(17).minimumScaleFactor(0.65).accessibilityIdentifier(identifier.isEmpty ? "" : identifier + ".title")
                if progress < target {
                    StoryProgressBar(value: Double(progress) / Double(max(1, target)))
                    HStack(spacing: 8) {
                        Text("\(progress.formatted())/\(target.formatted())").font(StoryFont.price(14)).foregroundStyle(StoryPalette.inkSoft)
                        Spacer(minLength: 0)
                        PrizeLine(coins: coins, diamonds: diamonds, gift: gift)
                    }
                } else {
                    if let words { Text(words).font(.system(size: 12, weight: .bold, design: .rounded)).foregroundStyle(StoryPalette.inkSoft).fixedSize(horizontal: false, vertical: true) }
                    // Three kinds of treasure need a second line beside the button.
                    if coins > 0, diamonds > 0, let gift, isReady {
                        PrizeLine(coins: coins, diamonds: diamonds)
                        PrizeLine(coins: 0, gift: gift)
                    } else {
                        PrizeLine(coins: coins, diamonds: diamonds, gift: gift)
                    }
                }
            }
            if isReady {
                GeometryReader { place in
                    Button {
                        prizeStage?.burst(from: place.frame(in: .named(PrizeStage.space)), coins: coins, diamonds: diamonds)
                        GameHaptics.impact(.heavy)
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { onClaim() }
                    } label: {
                        Text("Collect").storyLettering(16, rim: Color(red: 0.10, green: 0.34, blue: 0.05)).frame(width: 78, height: 44).background { PaintedPill(art: "MenuPillGreen") }
                    }
                .buttonStyle(StoryPressStyle())
                .accessibilityLabel("Collect \(PrizeLine(coins: coins, diamonds: diamonds, gift: gift).spoken) for \(title)")
                .accessibilityIdentifier(identifier)
                }
                .frame(width: 78, height: 44)
            } else if isClaimed {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 27)).foregroundStyle(Color(red: 0.20, green: 0.62, blue: 0.12)).accessibilityLabel("Collected")
            }
        }
        .padding(10)
        .background(StoryRowSurface())
        .opacity(isClaimed ? 0.72 : 1)
    }
}

extension DailyChallenge.Goal {
    /// The board's own picture of what is asked for.
    var art: String {
        switch self {
        case .jewels: return "Ruby"
        case .powers: return "LightningGem"
        case .blockers: return "IceBlocker"
        case .cascades: return "StarCrystal"
        case .surges: return "OverdriveEmblem"
        case .wins: return "NodeStar"
        }
    }
}

/// Today's goals, then the artifacts of the road and the families of the Collection.
struct QuestList: View {
    @EnvironmentObject private var game: GameSession

    var body: some View {
        let artifacts = game.artifactQuests, next = artifacts.first { !$0.isComplete }, masters = game.masterQuests, friends = game.friendQuests
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .bottom) {
                heading("Today's challenges")
                Spacer(minLength: 0)
                // Nova the explorer keeps the log.
                CastView(.nova, plenty: 8, room: 0.35).frame(width: 66, height: 58).padding(.trailing, 14)
            }
            .padding(.vertical, -4)
            ForEach(game.dailyChallenges) { challenge in
                QuestRow(title: challenge.title, art: challenge.goal.art, progress: challenge.progress, target: challenge.target, coins: challenge.rewardCoins, isClaimed: challenge.claimed, identifier: "daily.challenge.\(challenge.id)") { game.claimChallenge(challenge.id) }
            }
            heading("Kingdom friends  \(friends.filter(\.isComplete).count)/\(friends.count)")
            Text("Win stars in a kingdom and its animals join you on the board.").font(.system(size: 13, weight: .bold, design: .rounded)).foregroundStyle(StoryPalette.inkSoft).fixedSize(horizontal: false, vertical: true)
            ForEach(friends.filter(\.isReady)) { row($0) }
            // The next friend of every kingdom.
            ForEach(AtlasRealm.allCases, id: \.self) { realm in
                if let next = zip(CastMember.animals, friends).first(where: { $0.0.realm == realm && !$0.1.isComplete })?.1 { row(next) }
            }
            heading("Artifacts  \(artifacts.filter(\.isComplete).count)/\(artifacts.count)")
            ForEach(artifacts.filter(\.isReady)) { row($0) }
            if let next { row(next) }
            heading("Realm Masters  \(masters.filter(\.isComplete).count)/\(masters.count)")
            ForEach(masters.filter(\.isReady)) { row($0) }
            if let master = masters.first(where: { !$0.isComplete }) { row(master) }
            heading("Collection")
            ForEach(game.familyQuests) { row($0) }
        }
        .onAppear { game.refreshDailyChallenges() }
    }

    private func heading(_ text: String) -> some View { Text(text).storyLettering(19).padding(.top, 3).accessibilityAddTraits(.isHeader) }

    private func row(_ quest: RealmQuest) -> some View {
        QuestRow(title: quest.title, art: quest.art, isScene: quest.isScene, progress: quest.progress, target: quest.target, coins: quest.coins, diamonds: quest.diamonds, gift: quest.gift, isClaimed: quest.isClaimed, identifier: "quest.\(quest.id)") { game.claimQuest(quest.id) }
    }
}
