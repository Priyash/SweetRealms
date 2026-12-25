import GameCore
import SpriteKit
import SwiftUI

/// The front door, as the owner painted it: the castle over the waterfalls, the fox on his rock, one great button,
/// four places on the right and the menu. Every layer is a picture of its own; every number is the player's.
struct HomeScreen: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(PowerSaving.key) private var saving = false
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 844))
    let onPlay: () -> Void
    /// Begins the level in progress again from its first move.
    let onStartFresh: () -> Void
    let onAchievements: () -> Void
    let onGo: (RealmPlace) -> Void

    @State private var arrived = false
    @State private var sways = false
    @State private var cheers = false
    @State private var showsProfile = false
    @State private var asksToRestart = false

    private var isCalm: Bool { CalmPreference.isCalm(reduceMotion: reduceMotion, saving: saving) }

    var body: some View {
        ZStack {
            FullScreenCanvas { frame in layers(frame) }
            if showsProfile {
                StoryPalette.night.opacity(0.6).ignoresSafeArea().onTapGesture { showsProfile = false }.accessibilityHidden(true)
                ProfilePanel(game: game) { showsProfile = false }.transition(.opacity)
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
            guard !isCalm else { return }
            withAnimation(.easeInOut(duration: 2.1).repeatForever(autoreverses: true)) { sways = true }
        }
    }

    private func layers(_ frame: GardenFrame) -> some View {
        let unit = frame.unit, isShort = frame.size.height / frame.size.width < 1.95
        let resumes = game.hasLevelInProgress, wide: CGFloat = (isShort ? 250 : 300) * unit, tall: CGFloat = wide * 443 / 1_481
        let fresh: CGFloat = resumes ? (isShort ? 48 : 56) * unit : 0, play: CGFloat = frame.menuTop - 4 * unit - fresh - tall / 2
        let fox: CGFloat = (isShort ? 206 : 252) * unit, ground: CGFloat = play - tall / 2 + 16 * unit
        return ZStack(alignment: .topLeading) {
            Image("HomeScene").resizable().scaledToFill().frame(width: frame.size.width, height: frame.size.height).clipped().accessibilityHidden(true)
            GardenBlossoms(frame: frame, sways: sways)
            friend(width: fox, ground: ground, unit: unit)
            GardenCrystals(frame: frame, foot: frame.menuTop + 14 * unit, sways: sways, left: "GardenPetalsLeft")
            SpriteView(scene: stage, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(saving), options: [.allowsTransparency, .ignoresSiblingOrder])
                .frame(width: frame.size.width, height: frame.size.height).allowsHitTesting(false).accessibilityHidden(true)
            logo(width: (isShort ? 200 : 244) * unit).position(x: frame.middle + 8 * unit, y: frame.top + 46 + (isShort ? 44 : 56) * unit)
            places(frame, isShort: isShort)
            RealmButton(title: resumes ? "Resume" : "Play", subtitle: resumes ? "Level \(game.level) · \(game.moves) moves" : "Level \(game.level)", width: wide, identifier: "home.play",
                        label: resumes ? "Resume level \(game.level), \(game.moves) moves left" : "Play level \(game.level)", action: onPlay)
                .shadow(color: Color(red: 1, green: 0.80, blue: 0.30).opacity(sways ? 0.75 : 0.25), radius: sways ? 16 : 8)
                .scaleEffect(arrived || reduceMotion ? 1 : 0.6)
                .position(x: frame.middle, y: play)
            if resumes {
                OrnateButton(title: "Start Fresh", icon: "MenuRestart", width: (isShort ? 158 : 182) * unit, identifier: "home.startFresh",
                             label: game.restartCostsLife ? "Start level \(game.level) again. Uses one life." : "Start level \(game.level) again") {
                    if game.restartCostsLife { asksToRestart = true } else { onStartFresh() }
                }
                .position(x: frame.middle, y: frame.menuTop - fresh / 2 - 1)
            }
            RealmCounts(isHome: true, onLives: { onGo(.lives) }, onShop: { onGo(.shop) }, onSettings: { onGo(.settings) })
                .frame(width: min(frame.size.width - 24, 536)).position(x: frame.middle, y: frame.top + 22)
            avatar(unit: unit).position(x: 44 * unit, y: frame.top + 48 + 38 * unit)
            RealmMenu(prefix: "home", questsReady: game.claimableChallengeCount, onGo: onGo).frame(width: frame.menuWidth).position(x: frame.middle, y: frame.menu)
        }
        .onAppear { fit(frame, ground: ground) }
        .onChange(of: frame.size) { _, _ in fit(frame, ground: ground) }
    }

    /// Light gathers round the blossoms, the crystals and the fox.
    private func fit(_ frame: GardenFrame, ground: CGFloat) {
        let unit = frame.unit, wide = frame.size.width
        stage.scaleMode = .resizeFill
        stage.isCalm = isCalm
        let beds: [(CGFloat, CGFloat, CGFloat)] = [(44 * unit, frame.down(150), 36), (wide - 34 * unit, frame.down(40), 32), (44 * unit, frame.menuTop - 60 * unit, 40), (wide - 40 * unit, frame.menuTop - 46 * unit, 36), (150 * unit, ground - 70 * unit, 80)]
        stage.bushes = beds.map { MoteField.Bed(middle: frame.stage($0.0, $0.1), reach: $0.2) }
        stage.glints = [CGPoint(x: 212, y: 62), CGPoint(x: 212, y: 146), CGPoint(x: 250, y: 290), CGPoint(x: 270, y: 330)]
        stage.fit(frame.size, unit: unit, width: GardenFrame.width, height: (frame.size.height - frame.top) / unit, shelf: (frame.menuTop - frame.top) / unit, origin: CGPoint(x: frame.left, y: frame.top))
    }

    private func logo(width: CGFloat) -> some View {
        Image("HomeLogo").resizable().frame(width: width, height: width * 531 / 1_246)
            .shadow(color: .black.opacity(0.38), radius: 8, y: 6)
            .scaleEffect(arrived || reduceMotion ? 1 : 0.4)
            .rotationEffect(.degrees(arrived || reduceMotion ? 0 : -8))
            .accessibilityLabel("Sweet Realms")
    }

    /// The fox breathes, sways and hops when he is greeted. He sits on his rock, so both share one ground.
    private func friend(width: CGFloat, ground: CGFloat, unit: CGFloat) -> some View {
        let tall: CGFloat = width * 1_023 / 1_118, rock: CGFloat = width * 0.90
        let stretch: CGFloat = cheers ? 1.05 : sways ? 1.018 : 0.992, squash: CGFloat = cheers ? 0.97 : sways ? 0.994 : 1.006
        return ZStack(alignment: .topLeading) {
            Image("HomeRock").resizable().frame(width: rock, height: rock * 380 / 876).position(x: width * 0.66, y: ground + 4 * unit).accessibilityHidden(true)
            Button {
                GameHaptics.impact(.light)
                stage.sparkle(x: 150, y: (ground - 90 * unit) / unit, count: 20)
                withAnimation(reduceMotion ? nil : .spring(response: 0.22, dampingFraction: 0.45)) { cheers = true }
                withAnimation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.4).delay(0.24)) { cheers = false }
            } label: {
                Image("HomeFox").resizable().frame(width: width, height: tall)
                    .scaleEffect(x: squash, y: stretch, anchor: .bottom)
                    .rotationEffect(.degrees(cheers ? -4 : sways ? 0.9 : -0.9), anchor: .bottom)
                    .shadow(color: Color(red: 0.12, green: 0.02, blue: 0.24).opacity(0.5), radius: 10, y: 8)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .offset(y: cheers ? -14 * unit : 0)
            .offset(x: arrived || reduceMotion ? 0 : -320)
            .accessibilityLabel("Say hello to the fox")
            .accessibilityIdentifier("home.companion")
            .position(x: width / 2 + 4 * unit, y: ground - tall / 2 + 12 * unit)
        }
    }

    private func avatar(unit: CGFloat) -> some View {
        let side: CGFloat = 74 * unit
        return Button { showsProfile = true } label: {
            Image("HomeAvatar").resizable().frame(width: side, height: side * 423 / 398)
                .overlay { StallWords(text: "\(game.level)", points: 15 * unit).frame(width: 25 * unit).position(x: side * 0.795, y: side * 423 / 398 * 0.792) }
                .shadow(color: .black.opacity(0.4), radius: 4, y: 3)
                .contentShape(Circle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Profile, level \(game.level)")
        .accessibilityIdentifier("home.profile")
    }

    /// Events, the Royal Pass, the inbox and the achievements, down the right side.
    private func places(_ frame: GardenFrame, isShort: Bool) -> some View {
        let unit = frame.unit * (isShort ? 0.86 : 1), step: CGFloat = 74 * unit, first: CGFloat = frame.top + (isShort ? 128 : 196) * frame.unit, x: CGFloat = frame.size.width - 42 * unit
        return ZStack(alignment: .topLeading) {
            HomePlace(title: "Events", art: "HomeGift", identifier: "home.events", badge: game.claimableEventCount, unit: unit, isLively: sways) { onGo(.events) }.position(x: x, y: first)
            HomePlace(title: "Royal Pass", art: "HomeCrown", identifier: "home.pass", badge: 0, unit: unit, isLively: sways) { onGo(.pass) }.position(x: x, y: first + step)
            HomePlace(title: "Inbox", art: "NavInbox", identifier: "home.inbox", badge: game.waitingRewardCount, unit: unit, isLively: sways) { onGo(.inbox) }.position(x: x, y: first + step * 2)
            HomePlace(title: "Achievements", art: "HomeTrophy", identifier: "home.achievements", badge: 0, unit: unit, isLively: sways, action: onAchievements).position(x: x, y: first + step * 3)
        }
    }
}

/// A picture standing on a plum plate with a gold rim.
private struct HomePlace: View {
    let title: String
    let art: String
    let identifier: String
    let badge: Int
    let unit: CGFloat
    let isLively: Bool
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 19 * unit, style: .continuous)
        let plum = LinearGradient(colors: [Color(red: 0.44, green: 0.12, blue: 0.42), Color(red: 0.27, green: 0.04, blue: 0.29)], startPoint: .top, endPoint: .bottom)
        let gold = LinearGradient(colors: [Color(red: 1, green: 0.88, blue: 0.48), Color(red: 0.91, green: 0.58, blue: 0.16), Color(red: 0.98, green: 0.76, blue: 0.32)], startPoint: .top, endPoint: .bottom)
        Button { GameHaptics.impact(.light); action() } label: {
            ZStack(alignment: .bottom) {
                shape.fill(plum).overlay(shape.strokeBorder(gold, lineWidth: 3 * unit)).frame(width: 76 * unit, height: 40 * unit).shadow(color: .black.opacity(0.45), radius: 3, y: 3)
                StallWords(text: title, points: 14 * unit).frame(width: 67 * unit, height: 18 * unit).padding(.bottom, 4 * unit)
                Image(art).resizable().scaledToFit().frame(width: 54 * unit, height: 42 * unit).shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                    .offset(y: (badge > 0 && isLively ? -24 : -21) * unit)
            }
            .frame(width: 78 * unit, height: 66 * unit, alignment: .bottom)
            .overlay(alignment: .topTrailing) { if badge > 0 { CountBadge(text: "\(badge)", width: 32 * unit).accessibilityHidden(true) } }
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title + (badge > 0 ? ", \(badge) waiting" : ""))
        .accessibilityIdentifier(identifier)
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
