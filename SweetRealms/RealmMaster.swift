import GameCore
import SpriteKit
import SwiftUI

/// Who rules a kingdom. A master waits on the last level of each of its stretches of road (10, 20, 30, …), loses
/// heart as the goals are met, and is a friend once the level is won. The rules of the board stay as they are.
enum RealmMaster: String, CaseIterable, Identifiable {
    case oakheart, glacira, astrion, coralyn, ignar

    enum Mood { case proud, friend }

    var id: String { rawValue }
    var realm: AtlasRealm {
        switch self {
        case .oakheart: return .emerald
        case .glacira: return .crystal
        case .astrion: return .celestial
        case .coralyn: return .sapphire
        case .ignar: return .ember
        }
    }
    var member: CastMember {
        switch self {
        case .oakheart: return .oak
        case .glacira: return .frost
        case .astrion: return .sol
        case .coralyn: return .reef
        case .ignar: return .ember
        }
    }
    var name: String { member.name }
    var title: String { "Master of the \(realm.kingdom) Kingdom" }
    /// What the master gives away once beaten.
    var gift: Booster {
        switch self {
        case .oakheart: return .key
        case .glacira: return .potion
        case .astrion: return .meteor
        case .coralyn: return .swarm
        case .ignar: return .blast
        }
    }
    /// The still picture, for lists and the map. The living one is `CastView`.
    func art(_ mood: Mood) -> String { member.art + (mood == .proud ? "Idle" : "Cheer") }

    static func of(realm: AtlasRealm) -> RealmMaster { allCases.first { $0.realm == realm } ?? .oakheart }
    /// The master who guards this level, if one does.
    static func guarding(_ level: Int) -> RealmMaster? { DifficultyCurve.role(of: level) == .boss ? of(realm: .containing(level: level)) : nil }
    /// The levels of the campaign this master guards, one for each journey.
    var levels: [Int] { (1...DifficultyCurve.tunedLength).filter { Self.guarding($0) == self } }
}

/// Boosters given as a prize.
struct BoosterGift: Equatable {
    let booster: Booster, count: Int
    var spoken: String { "\(count) \(booster.title)" }
}

extension GameSession {
    var masterOfLevel: RealmMaster? { RealmMaster.guarding(level) }
    func hasBeaten(_ master: RealmMaster) -> Bool { master.levels.contains { $0 <= completedCampaignLevels } }

    /// How much heart the master has left: what is still missing from the goals, so it runs out exactly when the level is won.
    var masterHealth: Double {
        guard status != .won else { return 0 }
        var left = [1 - min(1, Double(score) / Double(max(1, targetScore)))]
        left += objectives.map { Double($0.remaining) / Double(max(1, total(of: $0))) }
        return min(1, max(0, left.reduce(0, +) / Double(left.count)))
    }

    /// The gift of every master level: more on each journey.
    var masterQuests: [RealmQuest] {
        (1...Self.campaignLength).compactMap { level in
            guard let master = RealmMaster.guarding(level) else { return nil }
            let id = "master.\(level)"
            return RealmQuest(id: id, title: "\(master.name)'s gift", art: master.art(completedCampaignLevels >= level ? .friend : .proud), progress: min(level, completedCampaignLevels), target: level,
                              coins: 0, gift: BoosterGift(booster: master.gift, count: Journey(level: level).index + 1), isClaimed: claimedQuests.contains(id))
        }
    }
    /// The gift that waits behind this level, until it has been won.
    var giftOfLevel: BoosterGift? { masterQuests.first { $0.id == "master.\(level)" && (!$0.isComplete || status == .won && !$0.isClaimed) }?.gift }
}

/// The master behind the shelf, with the heart it has left. It stands in the free strip under the board and takes no touches.
struct RealmMasterStage: View {
    @ObservedObject var game: GameSession
    let master: RealmMaster
    let layout: PlayLayout
    @State private var hits = 0
    @State private var force = 0.0
    @State private var shown = 1.0
    @AppStorage(PowerSaving.key) private var savesPower = false

    var body: some View {
        let place = layout.masterFrame, health = game.masterHealth, side = place.height, stand = layout.standing(master.member)
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .trailing, spacing: side * 0.03) {
                Text(master.name).storyLettering(min(24, side * 0.25))
                heart(health).frame(height: min(26, side * 0.30))
            }
            .padding(.leading, layout.width * 0.09)
            .opacity(game.selectedBooster?.needsTarget == true ? 0 : 1)
            CastView(master.member, base: game.status == .won ? .cheer : .idle, tall: stand.tall, sunk: -CastMember.footing, hits: hits, force: force, arrives: true, answers: false, plenty: 18, room: CastMember.boardRoom, frameRate: PowerSaving.boardFrameRate(savesPower))
                .frame(width: stand.frame.width, height: stand.frame.height)
                .padding(.trailing, 4)
        }
        .frame(width: layout.width, height: side)
        .onAppear { shown = health }
        .onChange(of: health) { old, next in
            guard next < old else { shown = next; return }
            force = old - next
            Task {
                // The jewels burst first, then the master feels it.
                try? await Task.sleep(for: .milliseconds(320))
                hits += 1
                shown = next
            }
        }
        .accessibilityHidden(true)
        // Its sparks fly further than its place; what is spoken stays with the place.
        .overlay {
            Color.clear.contentShape(Rectangle())
                .accessibilityElement()
                .accessibilityLabel("\(master.name), \(master.title)")
                .accessibilityValue("\(Int((health * 100).rounded(.up))) percent heart left")
                .accessibilityIdentifier("game.master")
        }
        .allowsHitTesting(false)
    }

    /// The bar loses its colour at once; a pale trace of what went follows a moment later.
    private func heart(_ health: Double) -> some View {
        GeometryReader { room in
            let tall = room.size.height, bar = tall * 0.66, inner = room.size.width - tall * 0.5
            // The start of the bar lies under the heart, so it is counted from the heart's edge: the last bit stays in sight.
            let hidden = tall * 0.70, length = { (share: Double) -> CGFloat in share <= 0 ? 0 : hidden + max(9, (inner - hidden) * share) }
            ZStack(alignment: .leading) {
                ZStack(alignment: .leading) {
                    Capsule().fill(GameTheme.night.opacity(0.82))
                    Capsule().fill(.white.opacity(0.85)).frame(width: length(shown)).padding(2.5).animation(.easeOut(duration: 0.5).delay(0.35), value: shown).opacity(shown > 0 ? 1 : 0)
                    Capsule().fill(LinearGradient(colors: [Color(red: 1, green: 0.52, blue: 0.62), Color(red: 0.90, green: 0.06, blue: 0.30)], startPoint: .top, endPoint: .bottom))
                        .overlay(alignment: .top) { Capsule().fill(.white.opacity(0.45)).frame(height: bar * 0.20).padding(.horizontal, bar * 0.4).padding(.top, bar * 0.10) }
                        .frame(width: length(shown)).padding(2.5).opacity(shown > 0 ? 1 : 0)
                        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: shown)
                    Capsule().stroke(GameTheme.gold, lineWidth: 1.8)
                }
                .frame(width: inner, height: bar)
                .offset(x: tall * 0.5)
                Image("CurrencyHeart").resizable().scaledToFit().frame(width: tall * 1.15, height: tall * 1.15).themeShadow(GameTheme.badgeShadow)
            }
            .frame(height: tall)
        }
    }
}

/// On every other level a friend of the kingdom stands on the bar, under the board, and lives along with it.
struct RealmFriendStage: View {
    let member: CastMember
    let layout: PlayLayout
    let act: CastMember.Act, moment: Int

    var body: some View {
        let stand = layout.standing(member)
        HStack {
            Spacer(minLength: 0)
            CastView(member, tall: stand.tall, sunk: -CastMember.footing, act: act, moment: moment, arrives: true, answers: false, plenty: 12, room: CastMember.boardRoom, frameRate: PowerSaving.backdropFrameRate)
                .frame(width: stand.frame.width, height: stand.frame.height).padding(.trailing, 6)
        }
        .frame(width: layout.width, height: stand.frame.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
