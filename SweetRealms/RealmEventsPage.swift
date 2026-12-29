import GameCore
import SpriteKit
import SwiftUI

extension RealmEvent.Kind {
    var emblem: String { self == .blossom ? GemKind.amethyst.artName : (self == .crystals ? "CrystalCrate" : "NavRewards") }
}

/// Three goals that run on the calendar, on the same painted page as the Game Menu. Each plate
/// shows real progress and the real time left, and pays out once, with the treasure it shows.
struct RealmEventsPage: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 618))
    @State private var beckons = false
    /// The clock of the page starts once. The game itself moves on to the next event when one ends.
    @State private var opened = Date()
    let onClose: () -> Void

    private var isCalm: Bool { CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) }

    var body: some View {
        ZStack {
            PageBackdrop(level: game.level)
            PaintedPage(painting: .gameMenu, title: "Events", closeLabel: "Close events", closeIdentifier: "events.close", onClose: onClose, guests: 0) { grid in
                TimelineView(.periodic(from: opened, by: 30)) { timeline in plates(at: timeline.date, grid: grid) }
                sparkle(grid)
            }
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("events.sheet")
        .onAppear {
            game.refreshEvents()
            guard !isCalm else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { beckons = true }
        }
    }

    private static let rows: [CGFloat] = [592, 916, 1_240]

    private func plates(at date: Date, grid: PageGrid) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(game.events.prefix(Self.rows.count).enumerated()), id: \.element.id) { index, event in
                plate(event, at: date, row: index, unit: grid.unit)
                    .modifier(DealtIn(order: index * 2))
                    .position(grid.point(541, Self.rows[index]))
            }
        }
    }

    /// Coins and gems fly over the page when a prize is collected.
    private func sparkle(_ grid: PageGrid) -> some View {
        let size = CGSize(width: PageGrid.width * grid.unit, height: PageGrid.height * grid.unit)
        return SpriteView(scene: stage, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(PowerSaving.enabled), options: [.allowsTransparency, .ignoresSiblingOrder])
            .frame(width: size.width, height: size.height)
            .allowsHitTesting(false).accessibilityHidden(true)
            .onAppear {
                stage.scaleMode = .resizeFill
                stage.isCalm = isCalm
                stage.glints = Self.rows.flatMap { [CGPoint(x: 210, y: $0 - 60), CGPoint(x: 880, y: $0 - 70)] }
                stage.fit(size, unit: grid.unit, width: PageGrid.width, height: PageGrid.height, shelf: 1_560, origin: .zero)
            }
            .onChange(of: size) { _, size in
                stage.fit(size, unit: size.width / PageGrid.width, width: PageGrid.width, height: PageGrid.height, shelf: 1_560, origin: .zero)
            }
    }

    private func plate(_ event: RealmEvent, at date: Date, row: Int, unit: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            EventPlate(tint: event.kind.plate, unit: unit)
            Image("FXRays").resizable().frame(width: 330 * unit, height: 330 * unit).blendMode(.plusLighter).opacity(0.5)
                .rotationEffect(.degrees(beckons ? 14 : -14)).position(x: 142 * unit, y: 142 * unit).accessibilityHidden(true)
            Image(event.kind.emblem).resizable().scaledToFit().frame(width: 212 * unit, height: 218 * unit)
                .shadow(color: .black.opacity(0.45), radius: 12 * unit, y: 9 * unit).offset(y: (beckons == row.isMultiple(of: 2) ? -5 : 5) * unit)
                .position(x: 142 * unit, y: 140 * unit).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 7 * unit) {
                Text(event.kind.title).pageTitle(54 * unit, rim: event.kind.plate.rim).minimumScaleFactor(0.7)
                Text(game.detour(for: event) ?? event.detail).font(StoryFont.label(37 * unit)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.75)
                    .shadow(color: event.kind.plate.rim.opacity(0.9), radius: 2 * unit, y: 2 * unit)
                HStack(spacing: 12 * unit) {
                    StoryProgressBar(value: Double(event.progress) / Double(event.target)).scaleEffect(y: 1.05)
                    Text("\(event.progress)/\(event.target)").storyLettering(34 * unit, rim: event.kind.plate.rim).monospacedDigit().fixedSize()
                }
                HStack(spacing: 9 * unit) {
                    Image(systemName: "stopwatch.fill").font(.system(size: 29 * unit, weight: .bold)).foregroundStyle(StoryPalette.gold)
                    Text(event.timeLeft(at: date)).storyLettering(34 * unit)
                }
                .padding(.horizontal, 18 * unit).frame(height: 50 * unit)
                .background(Capsule().fill(Color(red: 0.16, green: 0.04, blue: 0.34).opacity(0.92)).overlay(Capsule().stroke(StoryPalette.gold.opacity(0.75), lineWidth: 1)))
            }
            .frame(width: 360 * unit, alignment: .leading)
            .position(x: 446 * unit, y: 142 * unit)
            prize(event, row: row, unit: unit).position(x: 720 * unit, y: 142 * unit)
        }
        .frame(width: 846 * unit, height: 284 * unit)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(event.kind.title). \(event.detail). \(game.detour(for: event) ?? "") \(event.progress) of \(event.target). \(event.timeLeft(at: date)) left.")
        .accessibilityIdentifier("events.\(event.id)")
    }

    /// The gift with the booster it holds. A finished event needs room for its button, so its gift is smaller.
    private func gift(_ event: RealmEvent, unit: CGFloat) -> some View {
        let side: CGFloat = (event.isComplete ? 100 : 146) * unit, prize: CGFloat = (event.isComplete ? 56 : 78) * unit
        return ZStack(alignment: .bottomTrailing) {
            Image("HomeGift").resizable().scaledToFit().frame(width: side, height: side).shadow(color: .black.opacity(0.4), radius: 9 * unit, y: 7 * unit)
                .rotationEffect(.degrees(event.isComplete ? (beckons ? 6 : -6) : 0), anchor: .bottom)
            Image(event.kind.prize.artName).resizable().scaledToFit().frame(width: prize, height: prize).shadow(color: .black.opacity(0.4), radius: 4 * unit, y: 3 * unit).offset(x: 14 * unit, y: 6 * unit)
        }
    }

    private func collect(_ event: RealmEvent, row: Int) {
        guard game.claimEvent(event.id) else { return }
        stage.burst(x: 855, y: Self.rows[row], gems: 9, coins: 12, scale: 36, power: 1.0)
        GameHaptics.impact(.heavy)
    }

    @ViewBuilder private func prize(_ event: RealmEvent, row: Int, unit: CGFloat) -> some View {
        if event.claimed {
            VStack(spacing: 6 * unit) {
                Image("CollectCheck").resizable().scaledToFit().frame(width: 124 * unit, height: 116 * unit)
                Text("Collected").storyLettering(32 * unit, rim: event.kind.plate.rim)
            }
        } else {
            Button { collect(event, row: row) } label: {
                VStack(spacing: 3 * unit) {
                    gift(event, unit: unit)
                    HStack(spacing: 4 * unit) {
                        Image("CurrencyCoin").resizable().scaledToFit().frame(width: 42 * unit, height: 42 * unit)
                        Text(event.kind.rewardCoins.formatted()).storyLettering(38 * unit, color: Color(red: 1, green: 0.92, blue: 0.62), rim: event.kind.plate.rim)
                    }
                    .frame(height: 44 * unit)
                    if event.isComplete {
                        Text("Collect").storyLettering(38 * unit, rim: Color(red: 0.10, green: 0.34, blue: 0.05))
                            .frame(width: 180 * unit, height: 66 * unit).background { Image("ShopPill").resizable().shadow(color: .black.opacity(0.35), radius: 3, y: 2) }
                    }
                }
                .frame(width: 190 * unit, height: 262 * unit)
                .contentShape(Rectangle())
            }
            .buttonStyle(StoryPressStyle())
            .disabled(!event.isComplete)
            .accessibilityLabel("\(event.isComplete ? "Collect" : "Prize:") \(event.kind.rewardCoins) coins and one \(event.kind.prize.title)")
            .accessibilityIdentifier("events.\(event.id).claim")
        }
    }
}

extension RealmEvent.Kind {
    /// The colours of an event's plate, from its lit top edge to its shaded foot.
    struct Plate { let light: Color, body: Color, foot: Color, rim: Color }
    var plate: Plate {
        switch self {
        case .blossom: return Plate(light: Color(red: 1, green: 0.52, blue: 0.74), body: Color(red: 0.93, green: 0.22, blue: 0.54), foot: Color(red: 0.68, green: 0.07, blue: 0.38), rim: Color(red: 0.45, green: 0.02, blue: 0.24))
        case .crystals: return Plate(light: Color(red: 0.62, green: 0.50, blue: 1), body: Color(red: 0.42, green: 0.22, blue: 0.90), foot: Color(red: 0.25, green: 0.08, blue: 0.62), rim: Color(red: 0.17, green: 0.03, blue: 0.44))
        case .treasure: return Plate(light: Color(red: 1, green: 0.78, blue: 0.24), body: Color(red: 0.96, green: 0.56, blue: 0.06), foot: Color(red: 0.76, green: 0.34, blue: 0.02), rim: Color(red: 0.48, green: 0.18, blue: 0))
        }
    }
}

/// A glossy plate in a gold setting, made like the buttons of the Game Menu but tall enough for an event.
private struct EventPlate: View {
    let tint: RealmEvent.Kind.Plate
    let unit: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 92 * unit, style: .continuous)
        shape.fill(LinearGradient(colors: [Color(red: 1, green: 0.90, blue: 0.50), Color(red: 0.93, green: 0.60, blue: 0.14), Color(red: 0.70, green: 0.35, blue: 0.05)], startPoint: .top, endPoint: .bottom))
            .overlay {
                shape.inset(by: 9 * unit).fill(LinearGradient(colors: [tint.light, tint.body, tint.foot], startPoint: .top, endPoint: .bottom))
                shape.inset(by: 9 * unit).strokeBorder(LinearGradient(colors: [.white.opacity(0.75), .white.opacity(0.05), tint.rim.opacity(0.55)], startPoint: .top, endPoint: .bottom), lineWidth: 5 * unit)
                RoundedRectangle(cornerRadius: 60 * unit, style: .continuous)
                    .fill(LinearGradient(colors: [.white.opacity(0.42), .white.opacity(0.02)], startPoint: .top, endPoint: .bottom))
                    .frame(height: 104 * unit).padding(.horizontal, 34 * unit).offset(y: -76 * unit)
            }
            .shadow(color: Color(red: 0.42, green: 0.18, blue: 0.08).opacity(0.55), radius: 10 * unit, y: 9 * unit)
            .accessibilityHidden(true)
    }
}

/// The envelope on Home: everything already earned and not yet picked up, then what is on its way, then what was
/// collected today. The list scrolls and says so.
struct RealmInboxPage: View {
    @EnvironmentObject private var game: GameSession
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 618))
    let onClose: () -> Void

    var body: some View {
        ZStack {
            PageBackdrop(level: game.level)
            StoryPanel(title: "Inbox", closeLabel: "Close inbox", closeIdentifier: "inbox.close", onClose: onClose, stage: stage, guests: 1) {
                GildedScroll {
                    VStack(alignment: .leading, spacing: 9) {
                        if game.waitingRewardCount == 0 { empty } else { ready }
                        receipts
                        coming
                        collected
                    }
                    .frame(maxWidth: .infinity)
                }
                .accessibilityElement(children: .contain).accessibilityIdentifier("inbox.list")
            }
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("inbox.sheet")
        .onAppear { game.keepTime(); game.refreshDailyChallenges(); game.refreshEvents() }
        // Seen is read. The dots stay until the page is closed.
        .onDisappear { game.readLetters() }
    }

    /// What was bought, and when it arrived. Nothing to collect: it is in the purse already.
    @ViewBuilder private var receipts: some View {
        if !game.mail.receipts.isEmpty {
            heading("Your purchases")
            ForEach(game.mail.receipts) { letter in
                HStack(spacing: 8) {
                    QuestPicture(art: letter.art).overlay(alignment: .topLeading) {
                        if !letter.isRead { Circle().fill(Color(red: 0.93, green: 0.12, blue: 0.24)).overlay(Circle().stroke(.white, lineWidth: 2)).frame(width: 15, height: 15).offset(x: -3, y: -3) }
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(letter.title).pageLabel(17)
                            Spacer(minLength: 0)
                            Text(letter.age(at: Date())).font(.system(size: 12, weight: .bold, design: .rounded)).foregroundStyle(StoryPalette.inkSoft)
                        }
                        Text(letter.words).font(.system(size: 13, weight: .bold, design: .rounded)).foregroundStyle(StoryPalette.inkSoft).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(10).background(StoryRowSurface())
                .accessibilityElement(children: .ignore).accessibilityLabel("\(letter.isRead ? "" : "New. ")\(letter.title) \(letter.words) \(letter.age(at: Date()))")
                .accessibilityIdentifier("inbox.receipt")
            }
        }
    }

    private func heading(_ text: String) -> some View { Text(text).storyLettering(19).padding(.top, 3).accessibilityAddTraits(.isHeader) }

    private var empty: some View {
        HStack(spacing: 12) {
            CastView(.hoot, plenty: 8, room: 0.35).frame(width: 74, height: 70)
            VStack(alignment: .leading, spacing: 2) {
                Text("Nothing waiting").pageLabel(20)
                Text("Prizes and receipts arrive here by themselves. A prize never runs out.").font(.system(size: 13, weight: .bold, design: .rounded)).foregroundStyle(StoryPalette.inkSoft).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(10).background(StoryRowSurface())
    }

    @ViewBuilder private var ready: some View {
        HStack {
            // Hoot brings the letters.
            CastView(.hoot, plenty: 8, room: 0.35).frame(width: 58, height: 52).padding(.leading, 2)
            heading("Ready")
            Spacer(minLength: 0)
            if game.waitingRewardCount > 1 {
                Button {
                    stage.burst(x: 541, y: 560, gems: 16, coins: 22, scale: 36, power: 1.25)
                    GameHaptics.impact(.heavy)
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { game.collectEverything() }
                } label: {
                    Text("Collect all").storyLettering(15, rim: Color(red: 0.10, green: 0.34, blue: 0.05)).frame(width: 104, height: 44).background { PaintedPill(art: "MenuPillGreen") }
                }
                .buttonStyle(StoryPressStyle()).accessibilityLabel("Collect all \(game.waitingRewardCount) rewards").accessibilityIdentifier("inbox.claim.all")
            }
        }
        ForEach(game.mail.prizes) { prize in
            letter(prize.art, prize.title, words: prize.words, coins: prize.coins, diamonds: prize.diamonds, gift: prize.gift, id: "letter") { game.openLetter(prize.id) }
        }
        if let gift = game.welcomeGift {
            letter("HomeGift", "Welcome back!", coins: 0, gift: gift, id: "welcome") { game.claimWelcomeGift() }
        }
        if game.canClaimDailyReward {
            letter("NavRewards", "Daily Treasure", coins: game.dailyRewardCoins, diamonds: game.dailyTreasureDay == 7 ? DailyTreasure.finalDiamonds : 0, gift: game.dailyTreasureGift, id: "daily") { game.claimDailyReward() }
        }
        if game.starChestsWaiting > 0 {
            letter("HomeGift", "Star chest \(game.nextStarChest.number)", coins: game.nextStarChest.coins, diamonds: StarChest.diamonds, gift: BoosterGift(booster: game.nextStarChest.booster, count: Booster.packSize), id: "stars") { game.openStarChest() }
        }
        ForEach(game.dailyChallenges.filter { $0.isComplete && !$0.claimed }) { challenge in
            letter(challenge.goal.art, challenge.title, coins: challenge.rewardCoins, id: "quest") { game.claimChallenge(challenge.id) }
        }
        ForEach(game.events.filter { $0.isComplete && !$0.claimed }) { event in
            letter(event.kind.emblem, event.kind.title, coins: event.kind.rewardCoins, gift: BoosterGift(booster: event.kind.prize, count: 1), id: event.id) { game.claimEvent(event.id) }
        }
        ForEach(game.readyQuests) { quest in
            letter(quest.art, quest.title, isScene: quest.isScene, coins: quest.coins, diamonds: quest.diamonds, gift: quest.gift, id: quest.id) { game.claimQuest(quest.id) }
        }
    }

    /// Prizes that are being earned right now, with how far they have come.
    @ViewBuilder private var coming: some View {
        heading("On the way")
        ForEach(game.dailyChallenges.filter { !$0.isComplete }) { challenge in
            way(challenge.title, challenge.goal.art, challenge.progress, challenge.target, coins: challenge.rewardCoins)
        }
        ForEach(game.events.filter { !$0.isComplete }) { event in
            way(event.kind.title, event.kind.emblem, event.progress, event.kind.target, coins: event.kind.rewardCoins, gift: BoosterGift(booster: event.kind.prize, count: 1))
        }
        way("Star chest \(game.nextStarChest.number + game.starChestsWaiting)", "HomeGift", StarChest.every - StarChest.missing(stars: game.totalStars), StarChest.every, coins: StarChest.coins(game.nextStarChest.number + game.starChestsWaiting), diamonds: StarChest.diamonds, gift: BoosterGift(booster: StarChest.booster(game.nextStarChest.number + game.starChestsWaiting), count: Booster.packSize))
        if let artifact = game.artifactQuests.first(where: { !$0.isComplete }) {
            way(artifact.title, artifact.art, artifact.progress, artifact.target, coins: artifact.coins, isScene: true)
        }
        if let master = game.masterQuests.first(where: { !$0.isComplete }) {
            way(master.title, master.art, master.progress, master.target, coins: 0, gift: master.gift)
        }
    }

    @ViewBuilder private var collected: some View {
        let quests = game.dailyChallenges.filter(\.claimed), events = game.events.filter(\.claimed)
        if !quests.isEmpty || !events.isEmpty {
            heading("Collected")
            ForEach(quests) { QuestRow(title: $0.title, art: $0.goal.art, progress: $0.progress, target: $0.target, coins: $0.rewardCoins, isClaimed: true, identifier: "") {} }
            ForEach(events) { QuestRow(title: $0.kind.title, art: $0.kind.emblem, progress: $0.progress, target: $0.kind.target, coins: $0.kind.rewardCoins, isClaimed: true, identifier: "") {} }
        }
    }

    private func letter(_ art: String, _ title: String, words: String? = nil, isScene: Bool = false, coins: Int, diamonds: Int = 0, gift: BoosterGift? = nil, id: String, claim: @escaping () -> Void) -> some View {
        QuestRow(title: title, words: words, art: art, isScene: isScene, progress: 1, target: 1, coins: coins, diamonds: diamonds, gift: gift, identifier: "inbox.claim.\(id)", onClaim: claim)
    }

    private func way(_ title: String, _ art: String, _ progress: Int, _ target: Int, coins: Int, diamonds: Int = 0, gift: BoosterGift? = nil, isScene: Bool = false) -> some View {
        QuestRow(title: title, art: art, isScene: isScene, progress: progress, target: target, coins: coins, diamonds: diamonds, gift: gift, identifier: "") {}
            .accessibilityElement(children: .ignore).accessibilityLabel("\(title), \(progress) of \(target), pays \(PrizeLine(coins: coins, diamonds: diamonds, gift: gift).spoken)")
    }
}
