import GameCore
import SpriteKit
import SwiftUI

/// The front door, as the owner painted it: the castle over the waterfalls, the fox on his rock, one great button and two
/// small ones, three daily places on the left, four on the right and the menu. Every layer is a picture of its own; every number is the player's.
struct HomeScreen: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(PowerSaving.key) private var saving = false
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 844))
    @State private var life = HomeLifeScene(size: CGSize(width: 390, height: 844))
    let onPlay: () -> Void
    /// Begins the level in progress again from its first move.
    let onStartFresh: () -> Void
    let onAchievements: () -> Void
    let onGo: (RealmPlace) -> Void

    @State private var arrived = false
    @State private var sways = false
    @State private var greetings = 0
    @State private var showsProfile = false
    @State private var asksToRestart = false

    private var isCalm: Bool { CalmPreference.isCalm(reduceMotion: reduceMotion, saving: saving) }

    var body: some View {
        ZStack {
            // Home falls silent under a page, so that its buttons never answer for the page's own.
            FullScreenCanvas { frame in layers(frame) }.accessibilityHidden(showsProfile)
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
        let plan = HomePlan(frame), unit = frame.unit, resumes = game.hasLevelInProgress, wide = plan.play.width, play = plan.play.midY, row = plan.row, ground = plan.ground, name = plan.logo.size
        return ZStack(alignment: .topLeading) {
            SpriteView(scene: alive(plan.logo), preferredFramesPerSecond: PowerSaving.sceneryFrameRate(saving), options: [.ignoresSiblingOrder])
                .frame(width: frame.size.width, height: frame.size.height)
                .contentShape(Rectangle())
                .onTapGesture(coordinateSpace: .local) { place in
                    GameHaptics.impact(.light)
                    life.wake(at: place)
                }
                .accessibilityHidden(true)
            GardenBlossoms(frame: frame, sways: sways)
            CampaignFlag(level: game.level, width: plan.flag.width, isCalm: isCalm) { onGo(.map) }.scaleEffect(arrived || reduceMotion ? 1 : 0.2, anchor: .bottomLeading).position(x: plan.flag.midX, y: plan.flag.midY)
            friend(width: plan.fox, ground: ground, unit: unit)
            GardenCrystals(frame: frame, foot: frame.menuTop + 14 * unit, sways: sways, left: "GardenPetalsLeft")
            SpriteView(scene: stage, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(saving), options: [.allowsTransparency, .ignoresSiblingOrder])
                .frame(width: frame.size.width, height: frame.size.height).allowsHitTesting(false).accessibilityHidden(true)
            logo(width: name.width).position(x: plan.logo.midX, y: plan.logo.midY)
            places(plan, width: frame.size.width)
            RealmButton(title: resumes ? "Resume" : "Play", subtitle: resumes ? "Level \(game.level) · \(game.moves) moves" : "Level \(game.level)", width: wide, identifier: "home.play",
                        label: resumes ? "Resume level \(game.level), \(game.moves) moves left" : "Play level \(game.level)", action: onPlay)
                .modifier(Gleam(rest: 2.8, delay: 1.0, isOn: !isCalm))
                .shadow(color: Color(red: 1, green: 0.80, blue: 0.30).opacity(sways ? 0.75 : 0.25), radius: sways ? 16 : 8)
                .scaleEffect(arrived || reduceMotion ? (sways ? 1.018 : 1) : 0.6)
                .position(x: frame.middle, y: play)
            HStack(spacing: 10 * unit) {
                if resumes {
                    JewelPill(title: "Start Fresh", subtitle: "Level \(game.level)", symbol: "arrow.counterclockwise", hue: .blue, size: CGSize(width: 138 * unit, height: row - 8 * unit), identifier: "home.startFresh",
                              label: game.restartCostsLife ? "Start level \(game.level) again. Uses one life." : "Start level \(game.level) again") {
                        if game.restartCostsLife { asksToRestart = true } else { onStartFresh() }
                    }
                }
                JewelPill(title: "Explore", subtitle: "World Map", art: "HomeCompass", hue: .violet, size: CGSize(width: 138 * unit, height: row - 8 * unit), identifier: "home.explore", label: "Explore the world map") { onGo(.map) }
            }
            .position(x: frame.middle, y: frame.menuTop - row / 2 - 1)
            RealmCounts(page: .home, onLives: { onGo(.lives) }, onShop: { onGo(.shop) }, onSettings: { onGo(.settings) })
                .frame(width: frame.hudWidth).position(x: frame.middle, y: frame.hud)
            avatar(unit: unit)
                .shadow(color: Color(red: 1, green: 0.78, blue: 0.34).opacity(sways ? 0.85 : 0), radius: 9)
                .modifier(Bob(lift: 1.6, pace: 1.9, isOn: !isCalm))
                .offset(x: arrived || reduceMotion ? 0 : -120)
                .position(x: plan.avatar.midX, y: plan.avatar.midY)
            RealmMenu(prefix: "home", questsReady: game.questsReady, onGo: onGo).frame(width: frame.menuWidth).position(x: frame.middle, y: frame.menu)
        }
        .onAppear { fit(frame, ground: ground) }
        .onChange(of: frame.size) { _, _ in fit(frame, ground: ground) }
    }

    /// The scene is told before it is shown whether it may move.
    private func alive(_ logo: CGRect) -> HomeLifeScene {
        life.logo = logo
        life.scaleMode = .resizeFill
        life.isCalm = isCalm
        return life
    }

    /// Light gathers round the blossoms, the crystals and the fox.
    private func fit(_ frame: GardenFrame, ground: CGFloat) {
        let unit = frame.unit, wide = frame.size.width
        stage.scaleMode = .resizeFill
        stage.isCalm = isCalm
        let beds: [(CGFloat, CGFloat, CGFloat)] = [(40 * unit, frame.down(150), 54), (wide - 40 * unit, frame.down(60), 54), (46 * unit, frame.menuTop - 64 * unit, 62), (wide - 42 * unit, frame.menuTop - 52 * unit, 58), (150 * unit, ground - 80 * unit, 92), (240 * unit, frame.top + 330 * unit, 70)]
        stage.bushes = beds.map { MoteField.Bed(middle: frame.stage($0.0, $0.1), reach: $0.2) }
        stage.glints = [CGPoint(x: 212, y: 62), CGPoint(x: 212, y: 146), CGPoint(x: 250, y: 290), CGPoint(x: 270, y: 330)]
        stage.fit(frame.size, unit: unit, width: GardenFrame.width, height: (frame.size.height - frame.top) / unit, shelf: (frame.menuTop - frame.top) / unit, origin: CGPoint(x: frame.left, y: frame.top))
    }

    private func logo(width: CGFloat) -> some View {
        Image("HomeLogo").resizable().frame(width: width, height: width * 531 / 1_246)
            .modifier(Gleam(delay: 0.6, isOn: !isCalm))
            .modifier(Bob(lift: 2.6, tilt: 0.7, pace: 2.6, isOn: !isCalm))
            .shadow(color: .black.opacity(0.38), radius: 8, y: 6)
            .scaleEffect(arrived || reduceMotion ? 1 : 0.4)
            .rotationEffect(.degrees(arrived || reduceMotion ? 0 : -8))
            .accessibilityLabel("Sweet Realms")
    }

    /// One fox, whole and alive: he breathes, laughs, waves and leaps when he is greeted. He sits on his rock, so both share one ground.
    private func friend(width: CGFloat, ground: CGFloat, unit: CGFloat) -> some View {
        let scale: CGFloat = width / FoxRig.home.size.width, tall: CGFloat = FoxRig.home.size.height * scale, rock: CGFloat = width * 0.94
        return ZStack(alignment: .topLeading) {
            Image("HomeRock").resizable().frame(width: rock, height: rock * 380 / 876).position(x: width * 0.64, y: ground + 4 * unit).accessibilityHidden(true)
            HomeFox(unit: scale, isCalm: isCalm, greets: greetings)
                .offset(x: arrived || reduceMotion ? 0 : -320)
                .position(x: width / 2 + 4 * unit, y: ground - tall / 2 + 12 * unit)
                .accessibilityHidden(true)
            Button {
                GameHaptics.impact(.light)
                GameAudioManager.shared.play(.pick)
                stage.sparkle(x: width / 2 / unit, y: (ground - 90 * unit) / unit, count: 20)
                greetings += 1
            } label: {
                Color.clear.frame(width: width, height: tall).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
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
                .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Profile, level \(game.level)")
        .accessibilityIdentifier("home.profile")
    }

    /// What every day brings, down the left side; events, the Royal Pass, the inbox and the achievements down the right.
    private func places(_ plan: HomePlan, width: CGFloat) -> some View {
        let unit = plan.placeUnit
        func place(_ title: String, _ art: HomePlace.Art, _ id: String, badge: Int = 0, mark: Bool = false, note: String? = nil, order: Int, isLeft: Bool = false, _ action: @escaping () -> Void) -> some View {
            HomePlace(title: title, art: art, identifier: id, badge: badge, isMarked: mark, note: note, unit: unit, isLively: sways, action: action)
                .modifier(HomeArrival(order: order, hasCome: arrived || reduceMotion, isAlive: !isCalm, isLeft: isLeft))
                .position(x: plan.place(order, isLeft: isLeft).midX, y: plan.place(order, isLeft: isLeft).midY)
        }
        return ZStack(alignment: .topLeading) {
            place("Daily Reward", .chest(isOpen: game.canClaimDailyReward), "home.dailyReward", mark: game.canClaimDailyReward, order: 0, isLeft: true) { onGo(.reward) }
            place("Lucky Spin", .wheel(isReady: game.canSpinWheel), "home.luckySpin", mark: game.canSpinWheel, order: 1, isLeft: true) { onGo(.spin) }
            place("Daily Quest", .picture("HomeQuests"), "home.dailyQuest", badge: game.claimableChallengeCount, order: 2, isLeft: true) { onGo(.quests) }
            place("Events", .picture("HomeGift"), "home.events", badge: game.claimableEventCount, note: game.events.min { $0.ends < $1.ends }?.timeLeft(at: Date()), order: 0) { onGo(.events) }
            place("Royal Pass", .picture("HomeCrown"), "home.pass", order: 1) { onGo(.pass) }
            place("Inbox", .picture("NavInbox"), "home.inbox", badge: game.waitingRewardCount, order: 2) { onGo(.inbox) }
            place("Achievements", .picture("HomeTrophy"), "home.achievements", order: 3, onAchievements)
        }
    }
}

/// Where everything stands on Home, on any phone. `HomeAtlasTests` checks that nothing touches its neighbour.
struct HomePlan {
    let isShort: Bool, row: CGFloat, ground: CGFloat, fox: CGFloat, placeUnit: CGFloat
    /// The great button, the name, the avatar and the banner.
    let play: CGRect, logo: CGRect, avatar: CGRect, flag: CGRect
    private let step: CGFloat, left: CGFloat, right: CGFloat, width: CGFloat

    init(_ frame: GardenFrame) {
        let unit = frame.unit, isShort = frame.size.height / frame.size.width < 1.95, head = frame.hud + HudArt.height(for: frame.hudWidth) / 2
        self.isShort = isShort
        width = frame.size.width
        row = (isShort ? 40 : 50) * unit
        let wide: CGFloat = (isShort ? 236 : 290) * unit, tall: CGFloat = wide * 443 / 1_481, middle: CGFloat = frame.menuTop - 3 * unit - row - tall / 2
        play = CGRect(x: frame.middle - wide / 2, y: middle - tall / 2, width: wide, height: tall)
        ground = middle - tall / 2 + 16 * unit
        fox = (isShort ? 170 : 232) * unit
        let name: CGFloat = (isShort ? 186 : 236) * unit, side: CGFloat = 74 * unit
        logo = CGRect(x: frame.middle + 8 * unit - name / 2, y: head - 2 * unit, width: name, height: name * 531 / 1_246)
        avatar = CGRect(x: 42 * unit - side / 2, y: head + 36 * unit - side * 423 / 398 / 2, width: side, height: side * 423 / 398)
        placeUnit = unit * (isShort ? 0.80 : 1)
        step = (isShort ? 70 : 74) * placeUnit
        right = head + (isShort ? 40 : 112) * unit
        left = max(right, avatar.maxY + 38 * placeUnit)
        // The banner keeps clear of the last place on the right, or stands lower than it.
        let banner: CGFloat = (isShort ? 92 : 112) * unit, high: CGFloat = banner * CampaignFlag.size.height / CampaignFlag.size.width, y: CGFloat = ground - (isShort ? 92 : 146) * unit
        let isBelow: Bool = y - high * 0.42 > right + step * 3 + 33 * placeUnit, x: CGFloat = isBelow ? width * 0.70 : width - 82 * placeUnit - banner / 2
        flag = CGRect(x: x - banner / 2, y: y - high / 2, width: banner, height: high)
    }

    func place(_ order: Int, isLeft: Bool) -> CGRect {
        let y: CGFloat = (isLeft ? left : right) + step * CGFloat(order), wide: CGFloat = 78 * placeUnit, tall: CGFloat = 66 * placeUnit
        return CGRect(x: (isLeft ? 41 * placeUnit : width - 41 * placeUnit) - wide / 2, y: y - tall / 2, width: wide, height: tall)
    }

    /// The part of the fox that must stay in sight: his head and body, without the air round his ears.
    var foxBody: CGRect { CGRect(x: 0, y: ground - fox * 0.80, width: fox * 0.9, height: fox * 0.80) }
}

/// The places come in one after another from the right, and then float, each in its own time.
private struct HomeArrival: ViewModifier {
    let order: Int
    let hasCome: Bool
    let isAlive: Bool
    var isLeft = false

    func body(content: Content) -> some View {
        content
            .modifier(Gleam(rest: 4.6, delay: 1.4 + Double(order) * 0.35, isOn: isAlive))
            .modifier(Bob(lift: 2.2, tilt: 0.8, pace: 1.5 + Double(order) * 0.27, isOn: isAlive))
            .offset(x: hasCome ? 0 : isLeft ? -130 : 130)
            .animation(.spring(response: 0.6, dampingFraction: 0.68).delay(0.18 + Double(order) * 0.09), value: hasCome)
    }
}

/// A picture standing on a plum plate with a gold rim.
private struct HomePlace: View {
    let title: String
    /// A picture, the chest that opens when a treasure waits, or the wheel that turns while a spin is free.
    enum Art { case picture(String), chest(isOpen: Bool), wheel(isReady: Bool) }
    let art: Art
    let identifier: String
    var badge = 0
    var isMarked = false
    /// The time that is left, on a golden label under the plate.
    var note: String?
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
                picture.offset(y: ((badge > 0 || isMarked) && isLively ? -24 : -21) * unit)
            }
            .frame(width: 78 * unit, height: 66 * unit, alignment: .bottom)
            .overlay(alignment: .topTrailing) {
                if badge > 0 { CountBadge(text: "\(badge)", width: 32 * unit).scaleEffect(isLively ? 1.12 : 0.98).accessibilityHidden(true) } else if isMarked {
                    Image("HomeAlert").resizable().scaledToFit().frame(width: 21 * unit).scaleEffect(isLively ? 1.15 : 0.95).accessibilityHidden(true)
                }
            }
            .overlay(alignment: .bottom) {
                if let note {
                    HStack(spacing: 3 * unit) {
                        Image(systemName: "stopwatch.fill").font(.system(size: 8.5 * unit, weight: .bold))
                        Text(note).font(StoryFont.price(10 * unit)).lineLimit(1)
                    }
                    .foregroundStyle(Color(red: 0.36, green: 0.12, blue: 0.10)).padding(.horizontal, 7 * unit).frame(height: 15 * unit)
                    .background(Capsule().fill(LinearGradient(colors: [Color(red: 1, green: 0.94, blue: 0.62), Color(red: 0.98, green: 0.74, blue: 0.26)], startPoint: .top, endPoint: .bottom)).overlay(Capsule().stroke(Color(red: 0.62, green: 0.32, blue: 0.05), lineWidth: 1)))
                    .offset(y: 9 * unit).accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title + (badge > 0 ? ", \(badge) waiting" : isMarked ? ", ready" : "") + (note.map { ", \($0) left" } ?? ""))
        .accessibilityIdentifier(identifier)
    }

    @ViewBuilder private var picture: some View {
        switch art {
        case .picture(let name):
            Image(name).resizable().scaledToFit().frame(width: 54 * unit, height: 42 * unit).shadow(color: .black.opacity(0.4), radius: 3, y: 2)
        case .chest(let isOpen):
            let lift: CGFloat = isOpen ? (isLively ? 1 : 0.35) : 0, side: CGFloat = 50 * unit
            ZStack {
                Image("FXRays").resizable().frame(width: side * 1.7, height: side * 1.7).blendMode(.plusLighter).opacity(isOpen ? 0.55 : 0).rotationEffect(.degrees(isLively ? 16 : -16))
                Image("PlayChestInside").resizable().frame(width: side, height: side * 0.87)
                Image("PlayChestBase").resizable().frame(width: side, height: side * 0.87)
                Image("PlayChestLid").resizable().frame(width: side, height: side * 0.87).rotationEffect(.degrees(-7 * lift)).offset(y: -side * 0.15 * lift)
            }
            .frame(width: 54 * unit, height: 42 * unit).shadow(color: .black.opacity(0.4), radius: 3, y: 2)
        case .wheel(let isReady):
            SpinningWheel(side: 45 * unit, isTurning: isReady).frame(width: 54 * unit, height: 42 * unit).shadow(color: .black.opacity(0.4), radius: 3, y: 2)
        }
    }
}

private struct SpinningWheel: View {
    let side: CGFloat
    let isTurning: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var turned = false
    var body: some View {
        ZStack(alignment: .top) {
            LuckyWheelView(angle: turned ? 360 : 0, side: side, showsPrizes: false)
            Image("SpinPointer").resizable().frame(width: side * 0.22, height: side * 0.26).offset(y: -side * 0.08)
        }
        .onAppear {
            guard isTurning, !CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) else { return }
            withAnimation(.linear(duration: 5).repeatForever(autoreverses: false)) { turned = true }
        }
    }
}

/// A small glossy button like a cut stone, with a picture and two lines.
struct JewelPill: View {
    enum Hue { case blue, violet }
    let title: String
    let subtitle: String
    var art: String?
    var symbol: String?
    let hue: Hue
    let size: CGSize
    let identifier: String
    let label: String
    let action: () -> Void

    var body: some View {
        let tall = size.height, colours: [Color] = hue == .blue ? [Color(red: 0.36, green: 0.62, blue: 1), Color(red: 0.12, green: 0.30, blue: 0.90), Color(red: 0.06, green: 0.12, blue: 0.62)] : [Color(red: 0.86, green: 0.44, blue: 1), Color(red: 0.56, green: 0.14, blue: 0.86), Color(red: 0.32, green: 0.04, blue: 0.56)]
        let rim = hue == .blue ? Color(red: 0.03, green: 0.06, blue: 0.36) : Color(red: 0.20, green: 0.02, blue: 0.34)
        Button { GameHaptics.impact(.light); action() } label: {
            HStack(spacing: tall * 0.12) {
                Group {
                    if let art { Image(art).resizable().scaledToFit() } else if let symbol {
                        Image(systemName: symbol).font(.system(size: tall * 0.38, weight: .black)).foregroundStyle(Color(red: 1, green: 0.86, blue: 0.40)).frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Circle().fill(rim.opacity(0.55)).overlay(Circle().stroke(Color(red: 1, green: 0.80, blue: 0.34), lineWidth: tall * 0.05)))
                    }
                }
                .frame(width: tall * 0.74, height: tall * 0.74)
                VStack(spacing: -tall * 0.02) {
                    StallWords(text: title, points: tall * 0.40, rim: rim)
                    StallWords(text: subtitle, points: tall * 0.25, rim: rim)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, tall * 0.20)
            .frame(width: size.width, height: tall)
            .background {
                Capsule().fill(LinearGradient(colors: colours, startPoint: .top, endPoint: .bottom))
                    .overlay { Capsule().inset(by: tall * 0.05).stroke(LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.15), colours[0].opacity(0.9)], startPoint: .top, endPoint: .bottom), lineWidth: tall * 0.05) }
                    .overlay(alignment: .top) { Capsule().fill(LinearGradient(colors: [.white.opacity(0.42), .white.opacity(0)], startPoint: .top, endPoint: .bottom)).frame(height: tall * 0.40).padding(.horizontal, tall * 0.34).padding(.top, tall * 0.10) }
                    .shadow(color: colours[1].opacity(0.9), radius: 7).shadow(color: .black.opacity(0.4), radius: 3, y: 3)
            }
            .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }
}

/// The banner by the path. The wind runs through the cloth in slices, words and all; the level on it is the player's.
struct CampaignFlag: View {
    static let size = CGSize(width: 766, height: 597)
    let level: Int
    let width: CGFloat
    let isCalm: Bool
    let action: () -> Void

    var body: some View {
        let unit = width / Self.size.width
        Button { GameHaptics.impact(.light); action() } label: {
            ZStack(alignment: .topLeading) {
                Image("HomeRock").resizable().frame(width: 560 * unit, height: 243 * unit).scaleEffect(x: -1).position(x: 170 * unit, y: 676 * unit)
                Image("HomeFlagPole").resizable().frame(width: 188 * unit, height: 597 * unit)
                TimelineView(.animation(minimumInterval: 1 / 30, paused: isCalm)) { timeline in
                    let time = isCalm ? 0 : timeline.date.timeIntervalSinceReferenceDate
                    Canvas { canvas, size in
                        guard let cloth = canvas.resolveSymbol(id: 0) else { return }
                        let count = 40, slice = size.width / CGFloat(count), whole = CGRect(x: 0, y: 60 * unit, width: 632 * unit, height: 354 * unit)
                        for index in 0..<count {
                            let share = CGFloat(index) / CGFloat(count), lift = 22 * unit * share * CGFloat(sin(Double(share) * 6.4 - time * 3.6)) + 7 * unit * share * CGFloat(sin(Double(share) * 13 - time * 6.1))
                            var strip = canvas
                            strip.clip(to: Path(CGRect(x: CGFloat(index) * slice, y: 0, width: slice + 0.6, height: size.height)))
                            strip.translateBy(x: 0, y: lift)
                            strip.draw(cloth, in: whole)
                            // Where the cloth turns towards the light it is brighter.
                            let light = cos(Double(share) * 6.4 - time * 3.6) * Double(share)
                            if light > 0 { strip.opacity = light * 0.20; strip.blendMode = .plusLighter; strip.draw(cloth, in: whole) }
                        }
                    } symbols: { cloth(unit).tag(0) }
                    .frame(width: 632 * unit, height: 474 * unit)
                }
                .offset(x: 134 * unit, y: 33 * unit)
            }
            .frame(width: width, height: Self.size.height * unit, alignment: .topLeading)
            .shadow(color: .black.opacity(0.35), radius: 4, y: 3)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Campaign, level \(level). Open the world map")
        .accessibilityIdentifier("home.campaign")
    }

    private func cloth(_ unit: CGFloat) -> some View {
        Image("HomeFlagCloth").resizable().frame(width: 632 * unit, height: 354 * unit)
            .overlay {
                VStack(spacing: -6 * unit) {
                    StallWords(text: "Campaign", points: 92 * unit)
                    StallWords(text: "Level \(level)", points: 92 * unit)
                }
                .frame(width: 440 * unit).position(x: 262 * unit, y: 170 * unit)
            }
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
