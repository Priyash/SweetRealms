import GameCore
import SwiftUI

extension RealmEvent.Kind {
    var cardArt: String { self == .blossom ? "EventBlossom" : (self == .crystals ? "EventCrystals" : "EventTreasure") }
    var emblem: String { self == .blossom ? "StoneBlossom" : (self == .crystals ? "CrystalCrate" : "NavRewards") }
}

/// Three goals that run on the calendar. Each card shows real progress and the real time
/// left, and pays out once, with the treasure it pays.
struct RealmEventsPage: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 760))
    @State private var beckons = false
    let onClose: () -> Void

    var body: some View {
        ZStack {
            PageBackdrop(level: game.level)
            ParchmentPage(title: "Events", emblem: "EventCalendar", closeLabel: "Close events", closeIdentifier: "events.close", stage: stage, onClose: onClose) { grid in
                TimelineView(.periodic(from: .now, by: 30)) { timeline in cards(at: timeline.date, grid: grid) }
            }
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("events.sheet")
        .onAppear {
            game.refreshEvents()
            for row in 0..<3 {
                let top = CGFloat(row) * 408
                stage.glints += [CGPoint(x: 236, y: 640 + top), CGPoint(x: 1_010, y: 650 + top), CGPoint(x: 300, y: 740 + top)]
            }
            guard !CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { beckons = true }
        }
    }

    private func cards(at date: Date, grid: PageGrid) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(game.events.enumerated()), id: \.element.id) { index, event in
                card(event, at: date, row: index, unit: grid.unit)
                    .scaleEffect(0.96)
                    .modifier(DealtIn(order: index * 2))
                    .position(grid.point(620, 690 + CGFloat(index) * 408))
            }
        }
    }

    private func card(_ event: RealmEvent, at date: Date, row: Int, unit: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Image(event.kind.cardArt).resizable().shadow(color: Color(red: 0.35, green: 0.12, blue: 0.10).opacity(0.5), radius: 8, y: 6).accessibilityHidden(true)
            Image("FXRays").resizable().frame(width: 420 * unit, height: 420 * unit).blendMode(.plusLighter).opacity(0.55).rotationEffect(.degrees(beckons ? 14 : -14)).position(x: 180 * unit, y: 188 * unit).accessibilityHidden(true)
            Image(event.kind.emblem).resizable().scaledToFit().frame(width: 262 * unit, height: 268 * unit)
                .shadow(color: .black.opacity(0.45), radius: 6, y: 4).offset(y: (beckons == row.isMultiple(of: 2) ? -7 : 7) * unit).position(x: 180 * unit, y: 188 * unit).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8 * unit) {
                Text(event.kind.title).pageTitle(68 * unit).minimumScaleFactor(0.7)
                Text(event.detail).font(StoryFont.label(43 * unit)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.75)
                HStack(spacing: 14 * unit) {
                    StoryProgressBar(value: Double(event.progress) / Double(event.target)).scaleEffect(y: 1.12)
                    Text("\(event.progress)/\(event.target)").storyLettering(38 * unit).monospacedDigit().fixedSize()
                }
                HStack(spacing: 10 * unit) {
                    Image(systemName: "stopwatch.fill").font(.system(size: 34 * unit, weight: .bold)).foregroundStyle(StoryPalette.gold)
                    Text(event.timeLeft(at: date)).storyLettering(42 * unit)
                }
                .padding(.horizontal, 22 * unit).frame(height: 62 * unit)
                .background(Capsule().fill(Color(red: 0.16, green: 0.04, blue: 0.34)).overlay(Capsule().stroke(StoryPalette.gold.opacity(0.75), lineWidth: 1)))
            }
            .frame(width: 474 * unit, alignment: .leading)
            .position(x: 568 * unit, y: 190 * unit)
            prize(event, row: row, unit: unit).frame(width: 200 * unit).position(x: 922 * unit, y: 188 * unit)
        }
        .frame(width: 1_046 * unit, height: 376 * unit)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(event.kind.title). \(event.detail) \(event.progress) of \(event.target). \(event.timeLeft(at: date)) left.")
        .accessibilityIdentifier("events.\(event.id)")
    }

    private func collect(_ event: RealmEvent, row: Int) {
        guard game.claimEvent(event.id) else { return }
        stage.burst(x: 1_020, y: 650 + CGFloat(row) * 408, gems: 9, coins: 12, scale: 40, power: 1.05)
        GameHaptics.impact(.heavy)
    }

    @ViewBuilder private func prize(_ event: RealmEvent, row: Int, unit: CGFloat) -> some View {
        if event.claimed {
            VStack(spacing: 6 * unit) {
                Image("CollectCheck").resizable().scaledToFit().frame(width: 140 * unit, height: 130 * unit)
                Text("Collected").storyLettering(36 * unit)
            }
        } else {
            Button { collect(event, row: row) } label: {
                VStack(spacing: 2 * unit) {
                    ZStack(alignment: .bottomTrailing) {
                        Image("PageGift").resizable().scaledToFit().frame(width: 176 * unit, height: 176 * unit).shadow(color: .black.opacity(0.4), radius: 5, y: 4)
                            .rotationEffect(.degrees(event.isComplete ? (beckons ? 7 : -7) : 0), anchor: .bottom).scaleEffect(event.isComplete && beckons ? 1.08 : 1)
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
                            row("NavRewards", "Daily Treasure, day \(game.dailyTreasureDay) of 7", coins: game.dailyRewardCoins, id: "daily") { game.claimDailyReward() }
                        }
                        if game.starChestsWaiting > 0 {
                            row("PageGift", "Star chest \(game.nextStarChest.number)", coins: game.nextStarChest.coins, id: "stars") { game.openStarChest() }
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
