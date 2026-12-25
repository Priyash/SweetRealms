import GameCore
import SwiftUI

/// The front door: the living realm, its friend, and everything the player can do next.
struct HomeScreen: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let onPlay: () -> Void
    /// Begins the level in progress again from its first move.
    let onStartFresh: () -> Void
    let onAtlas: () -> Void
    let onCollection: () -> Void
    let onShop: () -> Void
    let onLives: () -> Void
    let onSettings: () -> Void
    let onPowers: () -> Void
    let onQuests: () -> Void
    let onEvents: () -> Void
    let onInbox: () -> Void

    @State private var arrived = false
    @State private var hovering = false
    @State private var showsProfile = false
    @State private var greeting = 0
    @State private var asksToRestart = false

    private var realm: AtlasRealm { .containing(level: game.level) }

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.height < 700, safe = geometry.safeAreaInsets
            let whole = CGSize(width: geometry.size.width + safe.leading + safe.trailing, height: geometry.size.height + safe.top + safe.bottom)
            let frame = GardenFrame(size: whole, top: safe.top, bottom: safe.bottom), unit = frame.unit
            ZStack {
                RealmStage(realm: realm)
                LinearGradient(stops: [.init(color: StoryPalette.night.opacity(0.42), location: 0), .init(color: .clear, location: 0.22),
                                       .init(color: .clear, location: 0.55), .init(color: StoryPalette.night.opacity(0.66), location: 1)],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                Color.clear
                    .overlay {
                        ZStack(alignment: .topLeading) {
                            GardenBlossoms(frame: frame, sways: hovering)
                            GardenCrystals(frame: frame, foot: frame.menu - 76 * unit, sways: hovering, left: "GardenPetalsLeft")
                        }
                        .frame(width: whole.width, height: whole.height)
                    }
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                VStack(spacing: 0) {
                    RealmCounts(isHome: true, onLives: onLives, onShop: onShop, onSettings: onSettings)
                    logo(width: (compact ? 200 : 262) * unit)
                        .padding(.top, compact ? -6 : -2)
                    Spacer(minLength: 0)
                    HStack(alignment: .bottom, spacing: 0) {
                        VStack(spacing: compact ? 4 : 10) {
                            side("Events", art: "GardenChest", id: "home.events", badge: game.claimableEventCount, small: compact, unit: unit, action: onEvents)
                            side("Inbox", art: "NavInbox", id: "home.inbox", badge: game.waitingRewardCount, small: compact, unit: unit, action: onInbox)
                        }
                        Button { greeting += 1 } label: {
                            CompanionView(character: .forRealm(realm), mood: .happy, moment: greeting)
                                .frame(maxWidth: .infinity).frame(height: compact ? 150 : 226)
                                .shadow(color: Color.purple.opacity(0.5), radius: 18, y: 10)
                        }
                        .buttonStyle(.plain)
                        .offset(x: arrived || reduceMotion ? 0 : -320)
                        .accessibilityLabel("Say hello to \(CompanionCharacter.forRealm(realm).name)")
                        .accessibilityIdentifier("home.companion")
                        VStack(spacing: compact ? 4 : 10) {
                            side(game.canClaimDailyReward ? "+\(game.dailyRewardCoins.formatted())" : "Tomorrow", art: "NavRewards", id: "home.daily", badge: game.canClaimDailyReward ? 1 : 0, small: compact, unit: unit,
                                 label: game.canClaimDailyReward ? "Claim daily treasure, \(game.dailyRewardCoins) coins" : "Daily treasure, back tomorrow") { if game.canClaimDailyReward { game.claimDailyReward() } }
                                .saturation(game.canClaimDailyReward ? 1 : 0.35)
                            side("Profile", art: "NavFriends", id: "home.profile", badge: 0, small: compact, unit: unit) { showsProfile = true }
                        }
                    }
                    if let event = leadingEvent { eventStrip(event, unit: unit).padding(.top, 6 * unit) }
                    playButtons(unit: unit, compact: compact)
                    HomeDock(questsReady: game.claimableChallengeCount, onShop: onShop, onPowerUps: onPowers, onMap: onAtlas, onQuests: onQuests, onCollection: onCollection)
                        .padding(.horizontal, -5)
                        .padding(.top, compact ? 2 : 8)
                }
                .frame(maxWidth: 560)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .opacity(arrived ? 1 : 0)
                if showsProfile {
                    StoryPalette.night.opacity(0.6).ignoresSafeArea().onTapGesture { showsProfile = false }.accessibilityHidden(true)
                    ProfilePanel(game: game) { showsProfile = false }.transition(.opacity)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("home")
        .confirmationDialog("Start Level \(game.level) again?", isPresented: $asksToRestart, titleVisibility: .visible) {
            Button("Start Fresh", role: .destructive, action: onStartFresh)
            Button("Keep my board", role: .cancel) {}
        } message: {
            Text(game.hasEndlessLives ? "This board is cleared. Your lives are endless right now, so none is used." : game.lives > 1 ? "This board is cleared and one life is used." : "This is your last life. Finish this board, or wait for another life.")
        }
        .onAppear {
            game.refreshDailyChallenges()
            game.refreshEvents()
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.72, dampingFraction: 0.62)) { arrived = true }
            guard !reduceMotion, !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
            withAnimation(.easeInOut(duration: 1.7).repeatForever(autoreverses: true)) { hovering = true }
        }
    }

    /// The owner's crest and ribbon. The ribbon carries the stars really won.
    private func logo(width: CGFloat) -> some View {
        let height: CGFloat = width * 629 / 906, points: CGFloat = width * 0.082
        return Image("GardenLogoRibbon").resizable().frame(width: width, height: height)
            .accessibilityLabel("Sweet Realms")
            .overlay {
                HStack(spacing: points * 0.2) {
                    Image("HomeStar").resizable().scaledToFit().frame(width: points * 1.35, height: points * 1.35)
                    StallWords(text: "\(game.totalCampaignStars) / \(GameSession.campaignStars)", points: points, rim: Color(red: 0.29, green: 0.02, blue: 0.38))
                }
                .frame(width: width * 0.60)
                .offset(y: height * 0.243)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(game.totalCampaignStars) of \(GameSession.campaignStars) stars")
                .accessibilityIdentifier("home.stars")
            }
            .shadow(color: .black.opacity(0.38), radius: 8, y: 6)
            .scaleEffect(arrived || reduceMotion ? 1 : 0.4)
            .rotationEffect(.degrees(arrived || reduceMotion ? 0 : -8))
    }

    /// The running event that is closest to its prize.
    private var leadingEvent: RealmEvent? {
        game.events.filter { !$0.claimed }.max { Double($0.progress) / Double($0.target) < Double($1.progress) / Double($1.target) }
    }

    private func eventStrip(_ event: RealmEvent, unit: CGFloat) -> some View {
        Button(action: onEvents) {
            VStack(spacing: 3 * unit) {
                HStack(spacing: 6 * unit) {
                    StallWords(text: event.kind.title, points: 14.5 * unit)
                    Image("GardenClock").resizable().frame(width: 15 * unit, height: 15 * unit)
                    TimelineView(.periodic(from: .now, by: 30)) { timeline in
                        StallWords(text: event.timeLeft(at: timeline.date), points: 13.5 * unit)
                    }
                }
                .padding(.horizontal, 10 * unit).frame(height: 20 * unit)
                .background(Capsule().fill(Color(red: 0.11, green: 0.05, blue: 0.23).opacity(0.80)))
                GardenProgress(value: min(event.progress, event.target), total: event.target, width: 212 * unit, height: 27 * unit)
                    .overlay(alignment: .leading) { Image(event.kind.emblem).resizable().scaledToFit().frame(width: 42 * unit, height: 42 * unit).shadow(color: .black.opacity(0.4), radius: 2, y: 2).offset(x: -22 * unit) }
                    .overlay(alignment: .trailing) { Image("GardenIconEvents").resizable().scaledToFit().frame(width: 41 * unit, height: 41 * unit).shadow(color: .black.opacity(0.4), radius: 2, y: 2).offset(x: 22 * unit, y: -2 * unit).scaleEffect(event.isComplete && hovering ? 1.08 : 1) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(event.kind.title). \(event.detail). \(min(event.progress, event.target)) of \(event.target)")
        .accessibilityIdentifier("home.eventProgress")
    }

    /// A board already begun offers both: carry on, or begin it again.
    @ViewBuilder private func playButtons(unit: CGFloat, compact: Bool) -> some View {
        let resumes = game.hasLevelInProgress
        GardenButton(title: resumes ? "Resume" : "Play", subtitle: resumes ? "Level \(game.level) · \(game.moves) moves" : "Level \(game.level)", width: (compact ? 250 : 300) * unit,
                     identifier: "home.play", label: resumes ? "Resume level \(game.level), \(game.moves) moves left" : "Play level \(game.level)", action: onPlay)
            .shadow(color: Color(red: 1, green: 0.80, blue: 0.30).opacity(hovering ? 0.75 : 0.25), radius: hovering ? 16 : 8)
            .scaleEffect(arrived || reduceMotion ? 1 : 0.6)
            .padding(.top, (compact ? 4 : 9) * unit)
        if resumes {
            OrnateButton(title: "Start Fresh", icon: "MenuRestart", width: (compact ? 172 : 196) * unit, identifier: "home.startFresh",
                         label: game.restartCostsLife ? "Start level \(game.level) again. Uses one life." : "Start level \(game.level) again") {
                if game.restartCostsLife { asksToRestart = true } else { onStartFresh() }
            }
            .padding(.top, 3)
        }
    }

    private func side(_ title: String, art: String, id: String, badge: Int, small: Bool, unit: CGFloat, label: String? = nil, action: @escaping () -> Void) -> some View {
        let shape = Capsule(), side: CGFloat = (small ? 46 : 60) * unit
        let violet = LinearGradient(colors: [Color(red: 0.48, green: 0.19, blue: 0.75), Color(red: 0.29, green: 0.07, blue: 0.53)], startPoint: .top, endPoint: .bottom)
        return Button(action: action) {
            VStack(spacing: -4 * unit) {
                Image(art).resizable().scaledToFit().frame(width: side, height: side * 0.95)
                    .shadow(color: Color(red: 1, green: 0.85, blue: 0.54).opacity(0.5), radius: 5).shadow(color: .black.opacity(0.45), radius: 3, y: 3)
                    .offset(y: badge > 0 && hovering ? -3 : 0)
                StallWords(text: title, points: 12.5 * unit).padding(.horizontal, 5 * unit).frame(width: 76 * unit, height: 21 * unit)
                    .background { shape.fill(violet).overlay(shape.strokeBorder(Color(red: 0.94, green: 0.71, blue: 0.35), lineWidth: 1.8 * unit)).shadow(color: .black.opacity(0.4), radius: 2, y: 2) }
            }
            .overlay(alignment: .topTrailing) { if badge > 0 { CountBadge(text: "\(badge)", width: 31 * unit).offset(x: -4 * unit, y: -5 * unit).accessibilityHidden(true) } }
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel((label ?? title) + (badge > 0 && label == nil ? ", \(badge) waiting" : ""))
        .accessibilityIdentifier(id)
    }
}

extension Int {
    /// 124,350 in full; from a million on, 1.2M.
    var brief: String { self < 1_000_000 ? formatted() : "\(self / 1_000_000).\(self / 100_000 % 10)M" }
    /// For narrow counters: 9,850 in full, then 12.4K, 124K and 1.2M. Always rounded down.
    var short: String {
        if self < 10_000 { return formatted() }
        if self < 100_000 { return "\(self / 1_000).\(self / 100 % 10)K" }
        return self < 1_000_000 ? "\(self / 1_000)K" : brief
    }
    /// 2:59:07 or 18:42.
    var countdown: String {
        func two(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
        return self >= 3_600 ? "\(self / 3_600):\(two(self / 60 % 60)):\(two(self % 60))" : "\(self / 60):\(two(self % 60))"
    }
}

/// Win or lose. The lose page sits on the painted frame, with the realm's friend standing over it.
struct ResultPage: View {
    @ObservedObject var game: GameSession
    let onContinue: () -> Void
    let onKeepPlaying: () -> Void
    let onReplay: () -> Void
    let onMap: () -> Void

    private static let frame = CGSize(width: 1_216, height: 1_776)
    /// Room above the frame for the companion.
    private static let headroom: CGFloat = 470

    var body: some View {
        if game.status == .won { VictoryPage(game: game, onContinue: onContinue, onReplay: onReplay, onMap: onMap) } else { lost }
    }

    private var lost: some View {
        ZStack {
            StoryPalette.night.opacity(0.76).ignoresSafeArea()
            GeometryReader { geometry in
                let total = Self.frame.height + Self.headroom
                let unit = min(500 / Self.frame.width, (geometry.size.width - 8) / Self.frame.width, (geometry.size.height - 16) / total)
                let grid = PageGrid(unit: unit)
                ZStack(alignment: .topLeading) {
                    PageHalo(lights: [(point: CGPoint(x: 540, y: 330), reach: 330, tint: Color(red: 0.42, green: 0.50, blue: 1))],
                             unit: Self.frame.width * unit / 1_080)
                        .opacity(0.55)
                    Image("MenuPanelPowers").resizable()
                        .frame(width: Self.frame.width * unit, height: Self.frame.height * unit)
                        .shadow(color: .black.opacity(0.5), radius: 22, y: 14)
                        .offset(y: Self.headroom * unit)
                        .accessibilityHidden(true)
                    CompanionView(character: .forRealm(.containing(level: game.level)), mood: .worried, canSleep: false)
                        .frame(width: 640 * unit, height: 530 * unit)
                        .shadow(color: Color.purple.opacity(0.6), radius: 14, y: 8)
                        .position(grid.point(600, 312))
                        .accessibilityLabel("\(CompanionCharacter.forRealm(.containing(level: game.level)).name) believes in you")
                    Text("So Close!")
                        .pageTitle(92 * unit)
                        .accessibilityLabel("ONE MORE TRY")
                        .accessibilityAddTraits(.isHeader)
                        .position(grid.point(600, Self.headroom + 178))
                    defeat(grid)
                }
                .frame(width: Self.frame.width * unit, height: total * unit)
                .modifier(PageArrival())
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("result.lost")
    }

    // MARK: Lose

    @ViewBuilder private func defeat(_ grid: PageGrid) -> some View {
        let unit = grid.unit, top = Self.headroom, hasLives = game.canPlay, price = game.continuePrice
        Text("Still to go").pageTitle(66 * unit).position(grid.point(600, top + 382))
        HStack(spacing: 44 * unit) {
            if game.score < game.targetScore { missing("NodeStar", (game.targetScore - game.score).formatted(), unit: unit) }
            ForEach(game.objectives.filter { $0.remaining > 0 }) { objective in missing(objective.art, "\(objective.remaining)", unit: unit) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(game.objectiveSummary)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityIdentifier("result.objective-gap")
        .position(grid.point(600, top + 560))
        Text(hasLives ? "Let's finish this together." : "You are out of lives.")
            .font(StoryFont.label(54 * unit)).foregroundStyle(.white)
            .position(grid.point(600, top + 746))
        OrnateButton(title: "+\(GameSession.continueMoves) Moves", subtitle: "\(price.amount.formatted()) \(price.name)", icon: price.art, style: .play, width: 800 * unit,
                     identifier: "result.keepPlaying", label: "Keep playing with \(GameSession.continueMoves) more moves for \(price.amount) \(price.name)", action: onKeepPlaying)
            .saturation(game.canContinue ? 1 : 0.15)
            .disabled(!game.canContinue)
            .position(grid.point(600, top + 930))
        OrnateButton(title: hasLives ? "Try Again" : "Get Lives", icon: hasLives ? "MenuRestart" : "CurrencyHeart", width: 700 * unit, identifier: "result.continue",
                     label: hasLives ? "PLAY AGAIN" : "RESTORE LIVES", action: onContinue)
            .position(grid.point(600, top + 1_160))
        OrnateButton(title: "Map", width: 480 * unit, identifier: "result.map", action: onMap)
            .position(grid.point(600, top + 1_366))
    }

    private func missing(_ art: String, _ count: String, unit: CGFloat) -> some View {
        VStack(spacing: 6 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 176 * unit, height: 176 * unit)
                .shadow(color: Color(red: 0.78, green: 0.42, blue: 1), radius: 12 * unit)
            Text(count).pageTitle(70 * unit)
        }
    }
}
