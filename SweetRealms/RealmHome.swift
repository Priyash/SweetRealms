import GameCore
import SwiftUI

/// The front door: the living realm, its friend, and everything the player can do next.
struct HomeScreen: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let onPlay: () -> Void
    let onAtlas: () -> Void
    let onCollection: () -> Void
    let onShop: () -> Void
    let onSettings: () -> Void
    let onPowers: () -> Void
    let onQuests: () -> Void

    @State private var arrived = false
    @State private var hovering = false
    @State private var showsProfile = false
    @State private var greeting = 0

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
                    HStack(spacing: 10) {
                        StoryCurrencyPill(icon: "CurrencyHeart", value: "\(game.lives)").accessibilityLabel("\(game.lives) lives")
                        Spacer()
                        Button(action: onShop) { StoryCurrencyPill(icon: "CurrencyCoin", value: "\(game.coins)", showsPlus: true) }
                            .buttonStyle(StoryPressStyle())
                            .accessibilityLabel("\(game.coins) coins. Open shop")
                    }
                    Image("StoryLogo")
                        .resizable().scaledToFit()
                        .frame(maxWidth: compact ? 230 : 300)
                        .shadow(color: .black.opacity(0.35), radius: 12, y: 8)
                        .scaleEffect(arrived || reduceMotion ? 1 : 0.4)
                        .rotationEffect(.degrees(arrived || reduceMotion ? 0 : -8))
                        .padding(.top, compact ? 0 : 10)
                        .accessibilityLabel("Sweet Realms")
                    Spacer(minLength: 0)
                    Button { greeting += 1 } label: {
                        CompanionView(character: .forRealm(realm), mood: .happy, moment: greeting)
                            .frame(width: compact ? 180 : 262, height: compact ? 140 : 218)
                            .shadow(color: Color.purple.opacity(0.5), radius: 18, y: 10)
                    }
                    .buttonStyle(.plain)
                    .offset(x: arrived || reduceMotion ? 0 : -320)
                    .accessibilityLabel("Say hello to \(CompanionCharacter.forRealm(realm).name)")
                    .accessibilityIdentifier("home.companion")
                    OrnateButton(title: game.hasLevelInProgress ? "Resume" : "Play", subtitle: "Level \(game.level)", icon: "MenuPlay", style: .play,
                                 width: width * (compact ? 0.80 : 0.86), identifier: "home.play",
                                 label: game.hasLevelInProgress ? "Resume level \(game.level)" : "Play level \(game.level)", action: onPlay)
                        .shadow(color: Color.green.opacity(hovering ? 0.60 : 0.2), radius: hovering ? 22 : 10)
                        .scaleEffect(arrived || reduceMotion ? 1 : 0.6)
                        .padding(.top, -10)
                    HStack(spacing: 8) {
                        OrnateButton(title: "Power-Ups", icon: "BoosterBlast", width: width * 0.48, identifier: "home.powers", action: onPowers)
                        OrnateButton(title: "Quests", icon: "NavQuests", width: width * 0.48, identifier: "home.quests",
                                     label: game.claimableChallengeCount > 0 ? "Quests, \(game.claimableChallengeCount) rewards ready" : "Quests", action: onQuests)
                            .overlay(alignment: .topTrailing) { badge(game.claimableChallengeCount) }
                    }
                    .padding(.top, 8)
                    if game.canClaimDailyReward {
                        OrnateButton(title: "Daily Treasure", subtitle: "+\(game.dailyRewardCoins) coins", icon: "BoosterGift", width: width * 0.62, identifier: "home.daily",
                                     label: "Claim daily treasure, \(game.dailyRewardCoins) coins", action: game.claimDailyReward)
                            .shadow(color: StoryPalette.gold.opacity(hovering ? 0.8 : 0.2), radius: hovering ? 16 : 6)
                            .padding(.top, 6)
                            .transition(AnyTransition.scale.combined(with: .opacity))
                    }
                    dock.padding(.top, 10)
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
        .onAppear {
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.72, dampingFraction: 0.62)) { arrived = true }
            guard !reduceMotion, !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
            withAnimation(.easeInOut(duration: 1.7).repeatForever(autoreverses: true)) { hovering = true }
        }
    }

    private var dock: some View {
        HStack(alignment: .bottom, spacing: 0) {
            shortcut("Shop", art: "NavShop", id: "home.shop", action: onShop)
            shortcut("Collection", art: "NavCollection", id: "home.collection", action: onCollection)
            Button(action: onAtlas) {
                Image("DockMapMedallion").resizable().scaledToFit().frame(width: 100)
                    .overlay { Image("HomeCastle").resizable().scaledToFit().frame(width: 58).offset(y: -3) }
                    .overlay(alignment: .bottom) { Text("Map").storyLettering(13).padding(.bottom, 7) }
                    .shadow(color: StoryPalette.gold.opacity(0.6), radius: 10)
                    .contentShape(Rectangle())
            }
            .buttonStyle(StoryPressStyle())
            .accessibilityLabel("Realm map")
            .accessibilityIdentifier("home.atlas")
            shortcut("Profile", art: "MenuProfile", id: "home.profile") { showsProfile = true }
            shortcut("Settings", art: "ButtonGear", id: "home.settings", action: onSettings)
        }
        .padding(.horizontal, 10)
        .frame(height: 78)
        .background { Image("StoryDock").resizable().shadow(color: .black.opacity(0.5), radius: 9, y: 5).accessibilityHidden(true) }
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder private func badge(_ count: Int) -> some View {
        if count > 0 {
            Text("\(count)").storyLettering(14).frame(width: 25, height: 25)
                .background(Circle().fill(Color(red: 0.90, green: 0.10, blue: 0.26)).overlay(Circle().stroke(StoryPalette.gold, lineWidth: 2)))
                .offset(x: -4, y: -4).accessibilityHidden(true)
        }
    }

    private func shortcut(_ title: String, art: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Image(art).resizable().scaledToFit().frame(height: 48).shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                Text(title).storyLettering(10.5).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title)
        .accessibilityIdentifier(id)
    }
}

/// Win and lose, on the painted frame, with the realm's friend standing over it.
struct ResultPage: View {
    @ObservedObject var game: GameSession
    let onContinue: () -> Void
    let onKeepPlaying: () -> Void
    let onReplay: () -> Void
    let onMap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var starsShown = 0
    @State private var countedScore = 0
    @State private var glowing = false

    private static let frame = CGSize(width: 1_216, height: 1_776)
    /// Room above the frame for the companion.
    private static let headroom: CGFloat = 470

    private var won: Bool { game.status == .won }
    private var isCalm: Bool { reduceMotion || ProcessInfo.processInfo.arguments.contains("--uitesting") }

    var body: some View {
        ZStack {
            StoryPalette.night.opacity(0.76).ignoresSafeArea()
            if won {
                AtlasAmbientParticleField(tint: StoryPalette.gold, realmNumber: 4, reducedMotion: isCalm).ignoresSafeArea()
            }
            GeometryReader { geometry in
                let total = Self.frame.height + Self.headroom
                let unit = min(500 / Self.frame.width, (geometry.size.width - 8) / Self.frame.width, (geometry.size.height - 16) / total)
                let grid = PageGrid(unit: unit)
                ZStack(alignment: .topLeading) {
                    PageHalo(lights: [(point: CGPoint(x: 540, y: 330), reach: 330, tint: won ? Color(red: 1, green: 0.72, blue: 0.30) : Color(red: 0.42, green: 0.50, blue: 1))],
                             unit: Self.frame.width * unit / 1_080)
                        .opacity(won ? 1 : 0.55)
                    Image("MenuPanelPowers").resizable()
                        .frame(width: Self.frame.width * unit, height: Self.frame.height * unit)
                        .shadow(color: .black.opacity(0.5), radius: 22, y: 14)
                        .offset(y: Self.headroom * unit)
                        .accessibilityHidden(true)
                    CompanionView(character: .forRealm(.containing(level: game.level)), mood: won ? .cheer : .worried, moment: starsShown, canSleep: false)
                        .frame(width: 640 * unit, height: 530 * unit)
                        .shadow(color: Color.purple.opacity(0.6), radius: 14, y: 8)
                        .position(grid.point(600, 312))
                        .accessibilityLabel("\(CompanionCharacter.forRealm(.containing(level: game.level)).name) \(won ? "is cheering for you" : "believes in you")")
                    Text(won ? "Realm Restored" : "So Close!")
                        .pageTitle((won ? 74 : 92) * unit)
                        .accessibilityLabel(won ? "REALM RESTORED!" : "ONE MORE TRY")
                        .accessibilityAddTraits(.isHeader)
                        .position(grid.point(600, Self.headroom + 178))
                    if won { victory(grid) } else { defeat(grid) }
                }
                .frame(width: Self.frame.width * unit, height: total * unit)
                .modifier(PageArrival())
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(won ? "result.won" : "result.lost")
        .task { await reveal() }
    }

    /// Stars land one after another while the score counts up.
    private func reveal() async {
        guard won, !isCalm else { starsShown = game.lastVictoryStars; countedScore = game.score; return }
        withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) { glowing = true }
        try? await Task.sleep(for: .milliseconds(420))
        for star in 1...max(1, game.lastVictoryStars) {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.48)) { starsShown = star }
            withAnimation(.easeOut(duration: 0.34)) { countedScore = game.score * star / max(1, game.lastVictoryStars) }
            GameAudioManager.shared.play(.starAward)
            GameHaptics.impact(.medium)
            try? await Task.sleep(for: .milliseconds(360))
        }
    }

    // MARK: Win

    @ViewBuilder private func victory(_ grid: PageGrid) -> some View {
        let unit = grid.unit, top = Self.headroom
        ZStack {
            ForEach(0..<3, id: \.self) { index in
                let side: CGFloat = index == 1 ? 310 : 244
                ZStack {
                    Image("NodeStarEmpty").resizable().scaledToFit().opacity(0.75)
                    Image("NodeStar").resizable().scaledToFit()
                        .shadow(color: Color.orange.opacity(glowing ? 0.95 : 0.5), radius: (glowing ? 34 : 16) * unit)
                        .scaleEffect(index < starsShown ? 1 : 2.4)
                        .rotationEffect(.degrees(index < starsShown ? 0 : -50))
                        .opacity(index < starsShown ? 1 : 0)
                }
                .frame(width: side * unit, height: side * unit)
                .rotationEffect(.degrees(Double(index - 1) * 10))
                .offset(x: CGFloat(index - 1) * 280 * unit, y: (index == 1 ? -34 : 20) * unit)
            }
        }
        .position(grid.point(600, top + 498))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(game.lastVictoryStars) out of 3 stars earned")
        .accessibilityIdentifier("result.stars")
        Text(game.victoryMilestoneTitle ?? "A new path through the realm has opened")
            .font(StoryFont.label(56 * unit)).foregroundStyle(.white)
            .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
            .frame(width: 900 * unit)
            .accessibilityIdentifier("result.milestone")
            .position(grid.point(600, top + 722))
        Text(countedScore.formatted())
            .pageTitle(124 * unit).contentTransition(.numericText()).monospacedDigit()
            .accessibilityLabel("Score \(game.score)")
            .position(grid.point(600, top + 852))
        HStack(spacing: 14 * unit) {
            Image("CurrencyCoin").resizable().scaledToFit().frame(width: 92 * unit, height: 92 * unit).accessibilityHidden(true)
            Text("+\(game.victoryRewardCoins) coins").storyLettering(68 * unit, color: StoryPalette.gold)
                .accessibilityLabel("+\(game.victoryRewardCoins) COINS")
                .accessibilityIdentifier("result.reward")
        }
        .position(grid.point(600, top + 988))
        OrnateButton(title: "Next Level", icon: "MenuPlay", style: .play, width: 800 * unit, identifier: "result.continue", label: "NEXT LEVEL", action: onContinue)
            .shadow(color: Color.green.opacity(glowing ? 0.6 : 0.2), radius: glowing ? 18 : 8)
            .position(grid.point(600, top + 1_190))
        HStack(spacing: 26 * unit) {
            OrnateButton(title: "Replay", width: 440 * unit, identifier: "result.replay", action: onReplay)
            OrnateButton(title: "Map", width: 440 * unit, identifier: "result.map", action: onMap)
        }
        .position(grid.point(600, top + 1_388))
        ShareLink(item: "I restored \(game.levelTitle) in Sweet Realms and earned \(game.lastVictoryStars) stars!") {
            Image(systemName: "square.and.arrow.up").font(.system(size: 52 * unit, weight: .bold)).foregroundStyle(StoryPalette.gold)
                .frame(width: max(44, 120 * unit), height: max(44, 120 * unit)).contentShape(Rectangle())
        }
        .accessibilityLabel("Share victory")
        .position(grid.point(1_050, top + 300))
    }

    // MARK: Lose

    @ViewBuilder private func defeat(_ grid: PageGrid) -> some View {
        let unit = grid.unit, top = Self.headroom, hasLives = game.lives > 0
        Text("Still to go").pageTitle(66 * unit).position(grid.point(600, top + 382))
        HStack(spacing: 44 * unit) {
            if game.score < game.targetScore { missing("NodeStar", (game.targetScore - game.score).formatted(), unit: unit) }
            ForEach(game.objectives.filter { $0.remaining > 0 }) { objective in missing(objective.art, "\(objective.remaining)", unit: unit) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(game.objectiveSummary)
        .accessibilityIdentifier("result.objective-gap")
        .position(grid.point(600, top + 560))
        Text(hasLives ? "Let's finish this together." : "You are out of lives.")
            .font(StoryFont.label(54 * unit)).foregroundStyle(.white)
            .position(grid.point(600, top + 746))
        OrnateButton(title: "+\(GameSession.continueMoves) Moves", subtitle: "\(game.continueCost) coins", icon: "CurrencyCoin", style: .play, width: 800 * unit,
                     identifier: "result.keepPlaying", label: "Keep playing with \(GameSession.continueMoves) more moves for \(game.continueCost) coins", action: onKeepPlaying)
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
