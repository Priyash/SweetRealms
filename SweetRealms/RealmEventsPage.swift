import GameCore
import SwiftUI

extension RealmEvent.Kind {
    var cardArt: String { self == .blossom ? "EventBlossom" : (self == .crystals ? "EventCrystals" : "EventTreasure") }
    var emblem: String { self == .blossom ? "StoneBlossom" : (self == .crystals ? "CrystalCrate" : "NavRewards") }
}

/// Three goals that run on the calendar. Each card shows real progress and the real time
/// left, and pays out once.
struct RealmEventsPage: View {
    @EnvironmentObject private var game: GameSession
    let onClose: () -> Void

    var body: some View {
        ZStack {
            PageBackdrop(level: game.level)
            PaintedPage(painting: .powers, title: "Events", closeLabel: "Close events", closeIdentifier: "events.close", onClose: onClose) { grid in
                TimelineView(.periodic(from: .now, by: 30)) { timeline in
                    VStack(spacing: 30 * grid.unit) {
                        ForEach(game.events) { event in card(event, at: timeline.date, unit: grid.unit) }
                    }
                }
                .position(grid.point(600, 900))
            }
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("events.sheet")
        .onAppear { game.refreshEvents() }
    }

    private func card(_ event: RealmEvent, at date: Date, unit: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Image(event.kind.cardArt).resizable().shadow(color: .black.opacity(0.4), radius: 8, y: 5).accessibilityHidden(true)
            Image(event.kind.emblem).resizable().scaledToFit().frame(width: 236 * unit, height: 250 * unit)
                .shadow(color: .black.opacity(0.45), radius: 6, y: 4).position(x: 172 * unit, y: 184 * unit).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8 * unit) {
                Text(event.kind.title).pageTitle(66 * unit).minimumScaleFactor(0.7)
                Text(event.detail).font(StoryFont.label(42 * unit)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.75)
                HStack(spacing: 14 * unit) {
                    StoryProgressBar(value: Double(event.progress) / Double(event.target)).scaleEffect(y: 1.12)
                    Text("\(event.progress)/\(event.target)").storyLettering(38 * unit).monospacedDigit().fixedSize()
                }
                HStack(spacing: 10 * unit) {
                    Image(systemName: "clock.fill").font(.system(size: 34 * unit, weight: .bold)).foregroundStyle(StoryPalette.gold)
                    Text(event.timeLeft(at: date)).storyLettering(44 * unit, color: StoryPalette.gold)
                }
            }
            .frame(width: 490 * unit, alignment: .leading)
            .position(x: 560 * unit, y: 186 * unit)
            prize(event, unit: unit).frame(width: 190 * unit).position(x: 922 * unit, y: 186 * unit)
        }
        .frame(width: 1_040 * unit, height: 364 * unit)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(event.kind.title). \(event.detail) \(event.progress) of \(event.target). \(event.timeLeft(at: date)) left.")
        .accessibilityIdentifier("events.\(event.id)")
    }

    @ViewBuilder private func prize(_ event: RealmEvent, unit: CGFloat) -> some View {
        if event.claimed {
            VStack(spacing: 6 * unit) {
                Image("CollectCheck").resizable().scaledToFit().frame(width: 130 * unit, height: 130 * unit)
                Text("Collected").storyLettering(36 * unit)
            }
        } else {
            Button { game.claimEvent(event.id) } label: {
                VStack(spacing: 4 * unit) {
                    ZStack(alignment: .bottomTrailing) {
                        Image("BoosterGift").resizable().scaledToFit().frame(width: 150 * unit, height: 150 * unit)
                        Image(event.kind.prize.artName).resizable().scaledToFit().frame(width: 84 * unit, height: 84 * unit).offset(x: 14 * unit, y: 8 * unit)
                    }
                    HStack(spacing: 4 * unit) {
                        Image("CurrencyCoin").resizable().scaledToFit().frame(width: 44 * unit, height: 44 * unit)
                        Text("\(event.kind.rewardCoins)").storyLettering(44 * unit, color: StoryPalette.gold)
                    }
                    if event.isComplete {
                        Text("Collect").storyLettering(42 * unit, rim: Color(red: 0.10, green: 0.34, blue: 0.05))
                            .frame(width: 190 * unit, height: 76 * unit).background { PaintedPill(art: "MenuPillGreen") }
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(StoryPressStyle())
            .disabled(!event.isComplete)
            .accessibilityLabel("\(event.isComplete ? "Collect" : "Prize:") \(event.kind.rewardCoins) coins and one \(event.kind.prize.title)")
            .accessibilityIdentifier("events.\(event.id).claim")
        }
    }
}

/// The envelope on Home: everything already earned and not yet picked up.
struct RealmInboxPage: View {
    @EnvironmentObject private var game: GameSession
    let onClose: () -> Void

    var body: some View {
        ZStack {
            PageBackdrop(level: game.level)
            StoryPanel(title: "Inbox", closeLabel: "Close inbox", closeIdentifier: "inbox.close", onClose: onClose) {
                ScrollView(.vertical) {
                    VStack(spacing: 10) {
                        if game.canClaimDailyReward {
                            row("NavRewards", "Daily Treasure", coins: game.dailyRewardCoins, id: "daily") { game.claimDailyReward() }
                        }
                        ForEach(game.dailyChallenges.filter { $0.isComplete && !$0.claimed }) { challenge in
                            row("NavQuests", "Quest finished", coins: challenge.rewardCoins, id: "quest") { game.claimChallenge(challenge.id) }
                        }
                        ForEach(game.events.filter { $0.isComplete && !$0.claimed }) { event in
                            row(event.kind.emblem, event.kind.title, coins: event.kind.rewardCoins, id: event.id) { game.claimEvent(event.id) }
                        }
                        if game.waitingRewardCount == 0 {
                            VStack(spacing: 8) {
                                Image("NavInbox").resizable().scaledToFit().frame(width: 130).saturation(0.6)
                                Text("Nothing waiting").pageLabel(22)
                                Text("Finish quests and events, and their rewards arrive here.")
                                    .font(.system(size: 14, weight: .bold, design: .rounded)).foregroundStyle(StoryPalette.inkSoft).multilineTextAlignment(.center)
                            }
                            .padding(.top, 40)
                        }
                    }
                    .padding(2)
                }
                .scrollIndicators(.hidden)
            }
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("inbox.sheet")
        .onAppear { game.refreshDailyChallenges(); game.refreshEvents() }
    }

    private func row(_ art: String, _ title: String, coins: Int, id: String, claim: @escaping () -> Void) -> some View {
        HStack(spacing: 10) {
            Image(art).resizable().scaledToFit().frame(width: 54, height: 54)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).pageLabel(18).minimumScaleFactor(0.7)
                HStack(spacing: 3) {
                    Image("CurrencyCoin").resizable().scaledToFit().frame(width: 18, height: 18)
                    Text("+\(coins)").font(.system(size: 15, weight: .black, design: .rounded)).foregroundStyle(StoryPalette.ink)
                }
            }
            Spacer(minLength: 0)
            Button { withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { claim() } } label: {
                Text("Collect").storyLettering(16, rim: Color(red: 0.10, green: 0.34, blue: 0.05)).frame(width: 92, height: 44).background { PaintedPill(art: "MenuPillGreen") }
            }
            .buttonStyle(StoryPressStyle())
            .accessibilityLabel("Collect \(coins) coins for \(title)")
            .accessibilityIdentifier("inbox.claim.\(id)")
        }
        .padding(10)
        .background(StoryRowSurface())
    }
}
