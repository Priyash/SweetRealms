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
            let compact = geometry.size.height < 700
            let width = min(430, geometry.size.width - 24)
            ZStack {
                RealmStage(realm: realm)
                LinearGradient(stops: [.init(color: StoryPalette.night.opacity(0.42), location: 0), .init(color: .clear, location: 0.22),
                                       .init(color: .clear, location: 0.55), .init(color: StoryPalette.night.opacity(0.66), location: 1)],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                VStack(spacing: 0) {
                    counts
                    Image("StoryLogo")
                        .resizable().scaledToFit()
                        .frame(maxWidth: compact ? 210 : 290)
                        .shadow(color: .black.opacity(0.35), radius: 12, y: 8)
                        .scaleEffect(arrived || reduceMotion ? 1 : 0.4)
                        .rotationEffect(.degrees(arrived || reduceMotion ? 0 : -8))
                        .padding(.top, compact ? 0 : 8)
                        .accessibilityLabel("Sweet Realms")
                    Spacer(minLength: 0)
                    HStack(alignment: .bottom, spacing: 0) {
                        VStack(spacing: compact ? 6 : 14) {
                            side("Events", art: "EventCalendar", id: "home.events", badge: game.claimableEventCount, small: compact, action: onEvents)
                            side("Inbox", art: "NavInbox", id: "home.inbox", badge: game.waitingRewardCount, small: compact, action: onInbox)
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
                        VStack(spacing: compact ? 6 : 14) {
                            side(game.canClaimDailyReward ? "+\(game.dailyRewardCoins.formatted())" : "Tomorrow", art: "NavRewards", id: "home.daily", badge: game.canClaimDailyReward ? 1 : 0, small: compact,
                                 label: game.canClaimDailyReward ? "Claim daily treasure, \(game.dailyRewardCoins) coins" : "Daily treasure, back tomorrow") { if game.canClaimDailyReward { game.claimDailyReward() } }
                                .saturation(game.canClaimDailyReward ? 1 : 0.35)
                            side("Profile", art: "NavFriends", id: "home.profile", badge: 0, small: compact) { showsProfile = true }
                        }
                    }
                    playButtons(width: width, compact: compact)
                    HomeDock(questsReady: game.claimableChallengeCount, onShop: onShop, onPowerUps: onPowers, onMap: onAtlas, onQuests: onQuests, onCollection: onCollection)
                        .padding(.horizontal, -5)
                        .padding(.top, compact ? 4 : 12)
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

    /// Lives with the time to the next one, coins, stars and settings.
    private var counts: some View {
        HStack(spacing: 4) {
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                Button(action: onLives) {
                    HomeCounter(art: game.hasEndlessLives ? "ShopEndlessHeart" : "CurrencyHeart", count: game.lives, note: game.hasEndlessLives ? game.endlessSeconds.countdown : game.lives >= game.maxLives ? "Full" : clock(game.nextLifeSeconds), showsCount: !game.hasEndlessLives)
                }
                .buttonStyle(StoryPressStyle())
                .accessibilityLabel(game.hasEndlessLives ? "Endless lives for \((game.endlessSeconds + 59) / 60) minutes" : game.lives >= game.maxLives ? "\(game.lives) lives, full" : "\(game.lives) lives, next in \((game.nextLifeSeconds + 59) / 60) minutes")
                .accessibilityIdentifier("home.lives")
            }
            Spacer(minLength: 0)
            Button(action: onShop) { HomeCounter(art: "CurrencyCoin", count: game.coins, showsPlus: true) }
                .buttonStyle(StoryPressStyle())
                .accessibilityLabel("Coins, \(game.coins)")
                .accessibilityIdentifier("currency.coins")
            Spacer(minLength: 0)
            HomeCounter(art: "HomeStar", count: game.totalStars).accessibilityLabel("\(game.totalStars) stars").accessibilityIdentifier("home.stars")
            Button(action: onSettings) { Image("ButtonGear").resizable().scaledToFit().frame(width: 42, height: 42).frame(width: 44, height: 44).contentShape(Rectangle()) }
                .buttonStyle(StoryPressStyle())
                .accessibilityLabel("Settings")
                .accessibilityIdentifier("home.settings")
        }
    }

    private func clock(_ seconds: Int) -> String { "\(seconds / 60):" + (seconds % 60 < 10 ? "0" : "") + "\(seconds % 60)" }

    /// A board already begun offers both: carry on, or begin it again.
    @ViewBuilder private func playButtons(width: CGFloat, compact: Bool) -> some View {
        let resumes = game.hasLevelInProgress
        OrnateButton(title: resumes ? "Resume" : "Play", subtitle: resumes ? "Level \(game.level) · \(game.moves) moves" : "Level \(game.level)", icon: "MenuPlay", style: .play,
                     width: width * (compact ? 0.74 : 0.84), identifier: "home.play", label: resumes ? "Resume level \(game.level), \(game.moves) moves left" : "Play level \(game.level)", action: onPlay)
            .shadow(color: Color.green.opacity(hovering ? 0.60 : 0.2), radius: hovering ? 22 : 10)
            .scaleEffect(arrived || reduceMotion ? 1 : 0.6)
            .padding(.top, -8)
        if resumes {
            OrnateButton(title: "Start Fresh", icon: "MenuRestart", width: width * (compact ? 0.48 : 0.54), identifier: "home.startFresh",
                         label: game.restartCostsLife ? "Start level \(game.level) again. Uses one life." : "Start level \(game.level) again") {
                if game.restartCostsLife { asksToRestart = true } else { onStartFresh() }
            }
            .padding(.top, 4)
        }
    }

    private func side(_ title: String, art: String, id: String, badge: Int, small: Bool, label: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: -4) {
                Image(art).resizable().scaledToFit().frame(width: small ? 50 : 62, height: small ? 46 : 58).shadow(color: .black.opacity(0.45), radius: 4, y: 3)
                    .offset(y: badge > 0 && hovering ? -3 : 0)
                Text(title).storyLettering(11).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 6)
                    .frame(width: small ? 62 : 72, height: 22)
                    .background { Image("DockPlate").resizable().accessibilityHidden(true) }
            }
            .overlay(alignment: .topTrailing) {
                if badge > 0 {
                    Text("\(badge)").storyLettering(13).frame(width: 23, height: 23)
                        .background(Circle().fill(Color(red: 0.90, green: 0.10, blue: 0.20)).overlay(Circle().stroke(StoryPalette.gold, lineWidth: 2)))
                        .offset(x: 2, y: -5).accessibilityHidden(true)
                }
            }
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
    /// 2:59:07 or 18:42.
    var countdown: String {
        func two(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
        return self >= 3_600 ? "\(self / 3_600):\(two(self / 60 % 60)):\(two(self % 60))" : "\(self / 60):\(two(self % 60))"
    }
}

/// A counter on Home: a gold-set jewel resting on an enamel plate. It hops when its number changes,
/// and light runs over the jewel now and then.
private struct HomeCounter: View {
    let art: String
    let count: Int
    /// Said more quietly beside the number: the wait for the next life.
    var note: String?
    var showsPlus = false
    var showsCount = true

    @AppStorage(PowerSaving.key) private var savesPower = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hops = false
    @State private var gleams = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            if showsCount { Text(count.brief)
                .font(.system(size: 15, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(LinearGradient(colors: [.white, Color(red: 1, green: 0.93, blue: 0.74)], startPoint: .top, endPoint: .bottom))
                .contentTransition(.numericText(countsDown: false))
                .animation(.easeOut(duration: 0.3), value: count) }
            if let note {
                Text(note)
                    .font(.system(size: 12, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(Color(red: 1, green: 0.84, blue: 0.62))
            }
        }
        .lineLimit(1)
        .fixedSize()
        .shadow(color: .black.opacity(0.55), radius: 1, y: 1)
        .padding(.leading, 33)
        .padding(.trailing, showsPlus ? 29 : 12)
        .frame(height: 31)
        .background { plate }
        .overlay(alignment: .trailing) {
            if showsPlus { Image("ButtonPlus").resizable().scaledToFit().frame(width: 24, height: 24).padding(.trailing, 3.5) }
        }
        .overlay(alignment: .leading) { jewel.offset(x: -11) }
        .padding(.leading, 11)
        .frame(height: 44)
        .accessibilityElement(children: .ignore)
        .onChange(of: count) { _, _ in
            guard !reduceMotion else { return }
            withAnimation(.spring(response: 0.18, dampingFraction: 0.5)) { hops = true }
            withAnimation(.spring(response: 0.42, dampingFraction: 0.45).delay(0.16)) { hops = false }
        }
        .onAppear {
            guard !reduceMotion, !savesPower, !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
            withAnimation(.easeInOut(duration: 0.9).delay(3.6).repeatForever(autoreverses: false)) { gleams = true }
        }
    }

    private var jewel: some View {
        Image(art).resizable().scaledToFit().frame(width: 42, height: 42)
            .overlay {
                LinearGradient(colors: [.clear, .white.opacity(0.75), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: 15, height: 66)
                    .rotationEffect(.degrees(24))
                    .offset(x: gleams ? 40 : -40)
                    .frame(width: 42, height: 42)
                    .mask { Image(art).resizable().scaledToFit() }
                    .allowsHitTesting(false)
            }
            .scaleEffect(hops ? 1.24 : 1)
            .shadow(color: .black.opacity(0.42), radius: 3, y: 2)
    }

    /// Two rims of gold around plum enamel with a lit upper half, like the name plates below.
    private var plate: some View {
        Capsule()
            .fill(LinearGradient(colors: [Color(red: 1, green: 0.90, blue: 0.52), Color(red: 0.90, green: 0.56, blue: 0.14), Color(red: 0.62, green: 0.30, blue: 0.06)],
                                 startPoint: .top, endPoint: .bottom))
            .overlay {
                Capsule().inset(by: 2)
                    .fill(LinearGradient(colors: [Color(red: 0.42, green: 0.15, blue: 0.56), Color(red: 0.24, green: 0.07, blue: 0.38), Color(red: 0.15, green: 0.03, blue: 0.25)],
                                         startPoint: .top, endPoint: .bottom))
                Capsule().inset(by: 3.2)
                    .stroke(Color(red: 1, green: 0.74, blue: 0.30).opacity(0.55), lineWidth: 0.8)
                Capsule()
                    .fill(LinearGradient(colors: [.white.opacity(0.34), .white.opacity(0.03)], startPoint: .top, endPoint: .bottom))
                    .frame(height: 10).padding(.horizontal, 9).offset(y: -6.5)
            }
            .shadow(color: .black.opacity(0.45), radius: 4, y: 3)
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
