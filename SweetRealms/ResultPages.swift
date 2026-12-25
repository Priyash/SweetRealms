import GameCore
import SpriteKit
import SwiftUI

/// The one result panel: a gold frame with bushes and crystals and a ribbon. Winning and losing fill it with their own
/// fox, words and buttons. Light gathers in the bushes and obeys `MoteField`.
struct ResultPanel<Behind: View, Content: View, Below: View>: View {
    /// The owner's three frames: a score plate and tray, a plain tray, and one open to the ground.
    enum Frame: String { case plate = "ResultFrame", tray = "ResultFrameTray", open = "ResultFrameOpen" }

    let frame: Frame
    let title: String
    var spoken: String?
    let isOpen: Bool
    let isCalm: Bool
    let stage: PageStageScene
    /// What stands under the panel, and the room it needs, in page units.
    var belowRoom: CGFloat = 20
    /// Ornaments and the fox: over the wall, under the ribbon.
    @ViewBuilder let behind: (PanelGrid) -> Behind
    @ViewBuilder let content: (PanelGrid) -> Content
    @ViewBuilder let below: (CGFloat) -> Below

    @AppStorage(PowerSaving.key) private var saving = false

    var body: some View {
        GeometryReader { geometry in
            let page = GardenFrame(size: geometry.size, top: 0, bottom: 0), unit = page.unit
            let grid = PanelGrid(.result, in: page, top: 48, foot: geometry.size.height - (belowRoom + 8) * unit)
            ZStack(alignment: .topLeading) {
                Image(frame.rawValue).resizable().frame(width: grid.size.width, height: grid.size.height)
                    .shadow(color: .black.opacity(0.5), radius: 16, y: 9).position(x: page.middle, y: grid.origin.y + grid.size.height / 2).accessibilityHidden(true)
                behind(grid)
                if frame == .open {
                    Image("ResultPlants").resizable().frame(width: 470 * grid.unit, height: 213.75 * grid.unit).position(grid.point(235, 433.9)).accessibilityHidden(true)
                }
                Image("ResultRibbon").resizable().frame(width: 386 * grid.unit, height: 116 * grid.unit).shadow(color: .black.opacity(0.35), radius: 5, y: 4)
                    .scaleEffect(x: isOpen || isCalm ? 1 : 0.15).position(grid.point(239, 164)).accessibilityHidden(true)
                ArcLettering(text: title, size: 40 * grid.unit, rise: 17 * grid.unit, isShown: isOpen, isCalm: isCalm)
                    .accessibilityLabel(spoken ?? title).accessibilityAddTraits([.isHeader, .isStaticText]).position(grid.point(239, 142))
                content(grid)
                below(unit).position(x: page.middle, y: min(geometry.size.height - belowRoom * unit / 2, grid.origin.y + grid.size.height + (belowRoom / 2 + 10) * unit))
                SpriteView(scene: stage, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(saving), options: [.allowsTransparency, .ignoresSiblingOrder])
                    .frame(width: geometry.size.width, height: geometry.size.height).allowsHitTesting(false).accessibilityHidden(true)
            }
            .onAppear { fit(page, grid) }
            .onChange(of: geometry.size) { _, _ in fit(page, grid) }
        }
    }

    private func fit(_ page: GardenFrame, _ grid: PanelGrid) {
        stage.scaleMode = .resizeFill
        stage.isCalm = isCalm
        stage.bushes = PanelSkin.result.flowers.map { MoteField.Bed(middle: $0.0, reach: $0.1) }
        stage.glints = PanelSkin.result.glints
        stage.fit(page.size, unit: grid.unit, width: PanelSkin.result.size.width, height: (page.size.height - grid.origin.y) / grid.unit, shelf: 540, origin: grid.origin)
    }
}

/// Golden light turning on the wall behind the fox.
private struct ResultRays: View {
    let grid: PanelGrid
    let middle: CGPoint
    let side: CGFloat
    /// How far down the wall is open.
    let foot: CGFloat
    let isCalm: Bool
    @State private var turns = false

    var body: some View {
        let top: CGFloat = 120, height: CGFloat = foot - top, unit = grid.unit
        ZStack {
            RadialGradient(colors: [Color(red: 1, green: 0.86, blue: 0.44).opacity(0.75), Color(red: 1, green: 0.62, blue: 0.70).opacity(0.28), .clear], center: .center, startRadius: 0, endRadius: side * 0.42 * unit)
                .frame(width: side * unit, height: side * unit)
            Image("FXRays").resizable().frame(width: side * unit, height: side * unit).colorMultiply(Color(red: 1, green: 0.80, blue: 0.36)).blendMode(.plusLighter).opacity(0.85)
                .rotationEffect(.degrees(turns ? 360 : 0))
        }
        .position(x: (middle.x - 60) * unit, y: (middle.y - top) * unit)
        .frame(width: 358 * unit, height: height * unit)
        .clipped()
        .position(grid.point(239, top + height / 2))
        .allowsHitTesting(false).accessibilityHidden(true)
        .onAppear {
            guard !isCalm else { return }
            withAnimation(.linear(duration: 48).repeatForever(autoreverses: false)) { turns = true }
        }
    }
}

extension PanelSkin {
    static let result = PanelSkin(art: "ResultFrame", size: CGSize(width: 470, height: 545), title: CGPoint(x: 239, y: 142), titleSize: 40, titleRise: 17, close: .zero, stretch: 240...280, most: 0,
                                  glints: [CGPoint(x: 128, y: 285), CGPoint(x: 350, y: 285), CGPoint(x: 418, y: 440)],
                                  flowers: [(CGPoint(x: 66, y: 94), 56), (CGPoint(x: 412, y: 94), 56), (CGPoint(x: 46, y: 425), 70), (CGPoint(x: 430, y: 420), 70), (CGPoint(x: 118, y: 306), 42), (CGPoint(x: 360, y: 306), 42)])
}

/// Win or lose.
struct ResultPage: View {
    @ObservedObject var game: GameSession
    let onContinue: () -> Void
    let onKeepPlaying: () -> Void
    let onReplay: () -> Void
    let onMap: () -> Void

    var body: some View {
        if game.status == .won { VictoryPage(game: game, onContinue: onContinue, onReplay: onReplay, onMap: onMap) } else { DefeatPage(game: game, onContinue: onContinue, onKeepPlaying: onKeepPlaying, onMap: onMap) }
    }
}

/// A round jewel button of the result panel.
private struct ResultRound: View {
    let art: String
    let label: String
    let identifier: String
    let side: CGFloat
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(art).resizable().scaledToFit().frame(width: side, height: side).shadow(color: .black.opacity(0.4), radius: 4, y: 3).frame(minWidth: 44, minHeight: 44).contentShape(Circle())
        }
        .buttonStyle(StoryPressStyle()).accessibilityLabel(label).accessibilityIdentifier(identifier)
    }
}

private let resultInk = Color(red: 0.33, green: 0.05, blue: 0.14)

/// Level Complete: the stars land one by one, each with a shower of the board's own jewels; the fox leaps up behind
/// the score; then the coins that were really won fly out.
struct VictoryPage: View {
    @ObservedObject var game: GameSession
    let onContinue: () -> Void
    let onReplay: () -> Void
    let onMap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 393, height: 760))
    @State private var starsShown = 0
    @State private var isOpen = false
    @State private var isUp = false
    @State private var countedScore = 0
    @State private var coinsShown = 0
    @State private var sways = false
    @State private var turning = false

    private var isCalm: Bool { reduceMotion || ProcessInfo.processInfo.arguments.contains("--uitesting") }
    private var realm: AtlasRealm { .containing(level: game.level) }
    /// Three, two or one star: laughing with a raised fist, thumbs up, and dreaming of more.
    private var fox: (art: String, x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
        switch game.lastVictoryStars {
        case 3: return ("ResultFoxThree", 226, 230, 210, 163)
        case 2: return ("ResultFoxTwo", 214, 229, 236, 161)
        default: return ("ResultFoxOne", 222, 239, 202, 145)
        }
    }

    var body: some View {
        ZStack {
            backdrop
            ResultPanel(frame: .plate, title: "Level Complete!", spoken: "REALM RESTORED!", isOpen: isOpen, isCalm: isCalm, stage: stage, belowRoom: 104) { grid in
                ResultRays(grid: grid, middle: CGPoint(x: 238, y: 262), side: 420, foot: 330, isCalm: isCalm)
                friend(grid)
                Image("ResultPlate").resizable().frame(width: 218 * grid.unit, height: 85.75 * grid.unit).position(grid.point(238.75, 332.1)).accessibilityHidden(true)
            } content: { grid in
                score(grid.unit).position(grid.point(214, 335))
                rewards(grid.unit).frame(width: 310 * grid.unit, height: 66 * grid.unit).position(grid.point(238, 409))
                stars(grid)
                buttons(grid)
            } below: { unit in below(unit) }
            VStack { counters.padding(.top, 2); Spacer(minLength: 0) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("result.won")
        .task { await celebrate() }
    }

    private var backdrop: some View {
        GeometryReader { geometry in
            let width = geometry.size.width, height = geometry.size.height
            ZStack {
                Image("WinBackdrop\(realm.artName)").resizable().scaledToFill().frame(width: width, height: height).clipped()
                Image("FXRays").resizable().frame(width: width * 2.1, height: width * 2.1).blendMode(.plusLighter).opacity(0.36).rotationEffect(.degrees(turning ? 360 : 0)).position(x: width / 2, y: height * 0.30)
            }
        }
        .ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
    }

    private var counters: some View {
        HStack(spacing: 14) {
            RealmCounter(art: "CurrencyCoin", count: game.coins - game.victoryRewardCoins + coinsShown).accessibilityLabel("\(game.coins) coins")
            RealmCounter(art: "HomeStar", count: game.totalCampaignStars).accessibilityLabel("\(game.totalCampaignStars) stars")
        }
    }

    private func stars(_ grid: PanelGrid) -> some View {
        let unit = grid.unit, places: [(CGFloat, CGFloat, CGFloat, Double)] = [(146, 78, 92, -10), (238, 57, 108, 0), (330, 78, 92, 10)]
        return ZStack(alignment: .topLeading) {
            ForEach(0..<3, id: \.self) { index in
                let place = places[index], isWon = starsShown > index
                ZStack {
                    Image("FamilyArtifacts").resizable().scaledToFit().saturation(0).brightness(-0.12).shadow(color: .black.opacity(0.4), radius: 4, y: 3)
                    Image("FamilyArtifacts").resizable().scaledToFit().shadow(color: Color(red: 1, green: 0.76, blue: 0.20).opacity(0.95), radius: 11)
                        .scaleEffect(isWon ? (sways ? 1.04 : 1) : 2.6).opacity(isWon ? 1 : 0).rotationEffect(.degrees(isWon ? 0 : -150))
                }
                .frame(width: place.2 * unit, height: place.2 * unit).rotationEffect(.degrees(place.3)).position(grid.point(place.0, place.1))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(game.lastVictoryStars) out of 3 stars earned")
        .accessibilityIdentifier("result.stars")
    }

    private func friend(_ grid: PanelGrid) -> some View {
        let unit = grid.unit, pose = fox
        return Image(pose.art).resizable().frame(width: pose.width * unit, height: pose.height * unit)
            .scaleEffect(x: sways ? 0.995 : 1.005, y: isUp || isCalm ? (sways ? 1.02 : 0.995) : 0.1, anchor: .bottom)
            .rotationEffect(.degrees(sways ? 1.2 : -1.2), anchor: .bottom)
            .opacity(isUp || isCalm ? 1 : 0)
            .position(grid.point(pose.x, pose.y)).accessibilityHidden(true)
    }

    private func score(_ unit: CGFloat) -> some View {
        VStack(spacing: -3 * unit) {
            Text("Level \(game.level) Score").font(StoryFont.price(17 * unit)).foregroundStyle(resultInk)
            Text(countedScore.formatted()).font(StoryFont.price(34 * unit)).foregroundStyle(resultInk).monospacedDigit().contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(width: 164 * unit)
        .offset(x: 30 * unit, y: -1 * unit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Score \(game.score)")
    }

    /// Only what was really won: the coins, the stars, and how far the next star chest is.
    private func rewards(_ unit: CGFloat) -> some View {
        let toChest = StarChest.every - StarChest.missing(stars: game.totalStars)
        return HStack(spacing: 0) {
            prize("CurrencyCoin", "+\(coinsShown.formatted())", unit)
                .accessibilityElement(children: .ignore).accessibilityLabel("+\(game.victoryRewardCoins) COINS").accessibilityAddTraits(.isStaticText).accessibilityIdentifier("result.reward")
            prize("HomeStar", "\(game.lastVictoryStars)/3", unit).accessibilityHidden(true)
            prize("HomeGift", "\(toChest)/\(StarChest.every)", unit)
                .accessibilityElement(children: .ignore).accessibilityLabel("Star chest, \(toChest) of \(StarChest.every) stars")
        }
    }

    private func prize(_ art: String, _ words: String, _ unit: CGFloat) -> some View {
        VStack(spacing: 1 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 62 * unit, height: 42 * unit).shadow(color: Color(red: 0.4, green: 0.16, blue: 0.12).opacity(0.45), radius: 3, y: 3)
            Text(words).font(StoryFont.price(20 * unit)).foregroundStyle(resultInk).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(width: 98 * unit)
    }

    private func buttons(_ grid: PanelGrid) -> some View {
        let unit = grid.unit
        return ZStack(alignment: .topLeading) {
            ResultRound(art: "ResultReplay", label: "Replay level", identifier: "result.replay", side: 96 * unit, action: onReplay).position(grid.point(112, 490))
            RealmButton(title: "Next Level", width: 262 * unit, identifier: "result.continue", label: "NEXT LEVEL", action: onContinue)
                .shadow(color: Color(red: 1, green: 0.80, blue: 0.30).opacity(sways ? 0.7 : 0.2), radius: sways ? 14 : 6).position(grid.point(290, 486))
        }
    }

    private func below(_ unit: CGFloat) -> some View {
        VStack(spacing: 8 * unit) {
            if let milestone = game.victoryMilestoneTitle { note(milestone, id: "result.milestone", unit) } else if let words = game.victoryNote { note(words, id: "result.note", unit) }
            HStack(spacing: 26 * unit) {
                ResultRound(art: "NavMap", label: "Map", identifier: "result.map", side: 54 * unit, action: onMap)
                ShareLink(item: "I restored \(game.levelTitle) in Sweet Realms and earned \(game.lastVictoryStars) stars!") {
                    Image(systemName: "square.and.arrow.up").font(.system(size: 20 * unit, weight: .bold)).foregroundStyle(StoryPalette.gold).frame(width: max(44, 50 * unit), height: max(44, 50 * unit)).background { Image("BoosterRing").resizable() }.contentShape(Circle())
                }
                .accessibilityLabel("Share victory")
            }
        }
    }

    private func note(_ text: String, id: String, _ unit: CGFloat) -> some View {
        StallWords(text: text, points: 18 * unit).padding(.horizontal, 16 * unit).frame(height: 32 * unit)
            .background(Capsule().fill(Color(red: 0.20, green: 0.05, blue: 0.36).opacity(0.88)).overlay(Capsule().strokeBorder(Color(red: 0.95, green: 0.72, blue: 0.34), lineWidth: 2 * unit)))
            .accessibilityElement(children: .ignore).accessibilityLabel(text).accessibilityAddTraits(.isStaticText).accessibilityIdentifier(id)
    }

    // MARK: The celebration

    private func celebrate() async {
        let earned = game.lastVictoryStars, places: [CGFloat] = [146, 238, 330]
        guard !isCalm else {
            isOpen = true
            isUp = true
            starsShown = earned
            countedScore = game.score
            coinsShown = game.victoryRewardCoins
            return
        }
        withAnimation(.linear(duration: 60).repeatForever(autoreverses: false)) { turning = true }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { isOpen = true }
        try? await Task.sleep(for: .milliseconds(420))
        withAnimation(.spring(response: 0.52, dampingFraction: 0.5)) { isUp = true }
        for index in 0..<max(1, earned) {
            try? await Task.sleep(for: .milliseconds(360))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.40, dampingFraction: 0.52)) { starsShown = index + 1 }
            withAnimation(.easeOut(duration: 0.34)) { countedScore = game.score * (index + 1) / max(1, earned) }
            try? await Task.sleep(for: .milliseconds(150))
            stage.burst(x: places[index], y: index == 1 ? 57 : 78, gems: 9 + index * 3, coins: 0, scale: 15, power: 0.95)
            GameAudioManager.shared.play(.starAward)
            GameHaptics.impact(.heavy)
        }
        try? await Task.sleep(for: .milliseconds(320))
        stage.burst(x: 135, y: 398, gems: 0, coins: 12, scale: 14, power: 0.9)
        for step in 1...6 {
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) { coinsShown = game.victoryRewardCoins * step / 6 }
            GameAudioManager.shared.play(.coin)
            try? await Task.sleep(for: .milliseconds(90))
        }
        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) { sways = true }
    }
}

/// Losing takes one to two panels: an offer of five more moves while the player can pay for it, then what was missed,
/// or, when the level has beaten him more than once, what helps.
struct DefeatPage: View {
    enum Step { case moves, failed, again }

    @ObservedObject var game: GameSession
    let onContinue: () -> Void
    let onKeepPlaying: () -> Void
    let onMap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 393, height: 760))
    @State private var declined = false
    @State private var isOpen = false
    @State private var sways = false

    private var isCalm: Bool { CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) }
    private var step: Step { game.canContinue && !declined ? .moves : game.lossesHere > 1 ? .again : .failed }

    var body: some View {
        ZStack {
            StoryPalette.night.opacity(0.78).ignoresSafeArea()
            panel.id(step).transition(isCalm ? .opacity : .asymmetric(insertion: .scale(scale: 0.86).combined(with: .opacity), removal: .opacity))
            VStack {
                HStack(spacing: 14) {
                    RealmCounter(art: game.hasEndlessLives ? "ShopEndlessHeart" : "CurrencyHeart", count: game.lives, note: game.hasEndlessLives ? game.endlessSeconds.countdown : game.lives >= game.maxLives ? "Full" : "left", showsCount: !game.hasEndlessLives, isInside: true).accessibilityLabel("\(game.lives) lives")
                    RealmCounter(art: "CurrencyCoin", count: game.coins).accessibilityLabel("\(game.coins) coins")
                    RealmCounter(art: "CurrencyDiamond", count: game.diamonds).accessibilityLabel("\(game.diamonds) diamonds")
                }
                .padding(.top, 2)
                Spacer(minLength: 0)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("result.lost")
        .onAppear {
            withAnimation(isCalm ? nil : .spring(response: 0.5, dampingFraction: 0.6)) { isOpen = true }
            guard !isCalm else { return }
            withAnimation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true)) { sways = true }
        }
    }

    @ViewBuilder private var panel: some View {
        switch step {
        case .moves: outOfMoves
        case .failed: levelFailed
        case .again: tryAgain
        }
    }

    // MARK: Out of Moves

    private var outOfMoves: some View {
        ResultPanel(frame: .open, title: "Out of Moves!", isOpen: isOpen, isCalm: isCalm, stage: stage) { grid in
            ResultRays(grid: grid, middle: CGPoint(x: 312, y: 338), side: 460, foot: 512, isCalm: isCalm)
            // The board's own jewels, in a garland over the ribbon.
            ornament("Amethyst", 44, x: 146, y: 108, grid, lifts: true)
            ornament("Citrine", 62, x: 238, y: 98, grid, lifts: false)
            ornament("Ruby", 74, x: 196, y: 76, grid, lifts: false)
            ornament("StarCrystal", 76, x: 280, y: 74, grid, lifts: true)
            ornament("Emerald", 44, x: 332, y: 106, grid, lifts: false)
            fox("ResultFoxCall", width: 262, height: 234, x: 128, y: 360, grid)
        } content: { grid in
            let unit = grid.unit, price = game.continuePrice
            Text("Add \(GameSession.continueMoves) moves\nto keep playing!").font(StoryFont.price(23 * unit)).foregroundStyle(.white).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
                .shadow(color: Color(red: 0.24, green: 0.02, blue: 0.36), radius: 1, y: 2 * unit).shadow(color: Color(red: 0.24, green: 0.02, blue: 0.36).opacity(0.8), radius: 5 * unit)
                .frame(width: 190 * unit).position(grid.point(318, 243))
            Image("ResultSeal").resizable().frame(width: 124 * unit, height: 118 * unit).shadow(color: Color(red: 0.6, green: 0, blue: 0.4).opacity(0.5), radius: 8, y: 5)
                .scaleEffect(sways ? 1.06 : 0.97).rotationEffect(.degrees(sways ? 3 : -3)).position(grid.point(318, 343)).accessibilityHidden(true)
            RealmButton(title: price.amount.formatted(), art: price.art, width: 284 * unit, identifier: "result.keepPlaying",
                        label: "Keep playing with \(GameSession.continueMoves) more moves for \(price.amount) \(price.name)", action: onKeepPlaying)
                .shadow(color: Color(red: 1, green: 0.80, blue: 0.30).opacity(sways ? 0.7 : 0.2), radius: sways ? 14 : 6).position(grid.point(239, 480))
            close(grid) { withAnimation(isCalm ? nil : .spring(response: 0.42, dampingFraction: 0.72)) { declined = true } }
        } below: { _ in EmptyView() }
    }

    // MARK: Level Failed

    private var levelFailed: some View {
        ResultPanel(frame: .tray, title: "Level Failed!", isOpen: isOpen, isCalm: isCalm, stage: stage) { grid in
            Image("ResultHeart").resizable().frame(width: 150 * grid.unit, height: 105 * grid.unit).shadow(color: Color(red: 1, green: 0.20, blue: 0.40).opacity(sways ? 0.9 : 0.4), radius: sways ? 14 : 7)
                .scaleEffect(sways ? 1.04 : 0.98).position(grid.point(238, 68)).accessibilityHidden(true)
            fox("ResultFoxSad", width: 212, height: 185, x: 230, y: 222, grid)
        } content: { grid in
            let unit = grid.unit
            Text(game.canPlay ? "You couldn't reach\nthe level goals!" : "No lives left").font(StoryFont.price(22 * unit)).foregroundStyle(resultInk).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
                .frame(width: 290 * unit).position(grid.point(239, 344))
            goals(unit).frame(width: 310 * unit, height: 66 * unit).position(grid.point(239, 407))
            retry(grid)
            close(grid, action: onMap)
        } below: { _ in EmptyView() }
    }

    /// The goals that were missed, with the board's own jewels and how many are left.
    private func goals(_ unit: CGFloat) -> some View {
        HStack(spacing: 14 * unit) {
            if game.score < game.targetScore { goal("NodeStar", (game.targetScore - game.score).short, unit) }
            ForEach(game.objectives.filter { $0.remaining > 0 }) { objective in goal(objective.art, "\(objective.remaining)", unit) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(game.objectiveSummary)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityIdentifier("result.objective-gap")
    }

    private func goal(_ art: String, _ count: String, _ unit: CGFloat) -> some View {
        let tile = RoundedRectangle(cornerRadius: 12 * unit, style: .continuous)
        return VStack(spacing: 0) {
            Image(art).resizable().scaledToFit().frame(width: 44 * unit, height: 40 * unit).shadow(color: Color(red: 0.4, green: 0.16, blue: 0.12).opacity(0.45), radius: 3, y: 2)
            Text(count).font(StoryFont.price(19 * unit)).foregroundStyle(resultInk).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(width: 66 * unit, height: 66 * unit)
        .background(tile.fill(Color(red: 1, green: 0.95, blue: 0.88)).overlay(tile.strokeBorder(Color(red: 0.88, green: 0.66, blue: 0.40), lineWidth: 1.6 * unit)))
    }

    // MARK: Try Again

    private var tryAgain: some View {
        ResultPanel(frame: .open, title: "Try Again!", isOpen: isOpen, isCalm: isCalm, stage: stage) { grid in
            ResultRays(grid: grid, middle: CGPoint(x: 110, y: 320), side: 380, foot: 512, isCalm: isCalm)
            ornament("BoosterChest", 128, x: 236, y: 74, grid, lifts: true)
            fox("ResultFoxTip", width: 206, height: 232, x: 112, y: 362, grid)
        } content: { grid in
            VStack(spacing: 11 * grid.unit) {
                hint(game.score < game.targetScore ? "NodeStar" : game.objectives.first { $0.remaining > 0 }?.art ?? "NodeStar", "Reach the level goals", grid.unit)
                hint("IceBlocker", "Clear the blockers", grid.unit)
                hint("LightningGem", "Make special gems", grid.unit)
            }
            .position(grid.point(312, 318))
            .accessibilityElement(children: .combine).accessibilityIdentifier("result.hints")
            retry(grid)
            close(grid, action: onMap)
        } below: { _ in EmptyView() }
    }

    private func hint(_ art: String, _ words: String, _ unit: CGFloat) -> some View {
        let plate = RoundedRectangle(cornerRadius: 17 * unit, style: .continuous)
        return HStack(spacing: 7 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 42 * unit, height: 42 * unit).shadow(color: Color(red: 0.4, green: 0.16, blue: 0.12).opacity(0.45), radius: 3, y: 2)
            Text(words).font(StoryFont.price(19 * unit)).foregroundStyle(resultInk).lineLimit(1).minimumScaleFactor(0.65)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 11 * unit)
        .frame(width: 246 * unit, height: 56 * unit)
        .background(plate.fill(LinearGradient(colors: [Color(red: 1, green: 0.96, blue: 0.90), Color(red: 0.98, green: 0.86, blue: 0.76)], startPoint: .top, endPoint: .bottom)).overlay(plate.strokeBorder(Color(red: 1, green: 0.80, blue: 0.60), lineWidth: 2 * unit)).shadow(color: .black.opacity(0.3), radius: 4, y: 3))
    }

    // MARK: What the panels share

    private func ornament(_ art: String, _ side: CGFloat, x: CGFloat, y: CGFloat, _ grid: PanelGrid, lifts: Bool) -> some View {
        Image(art).resizable().scaledToFit().frame(width: side * grid.unit, height: side * grid.unit).shadow(color: .black.opacity(0.45), radius: 5, y: 4)
            .rotationEffect(.degrees(sways == lifts ? 4 : -4)).position(grid.point(x, y + (sways == lifts ? -3 : 2))).accessibilityHidden(true)
    }

    private func fox(_ art: String, width: CGFloat, height: CGFloat, x: CGFloat, y: CGFloat, _ grid: PanelGrid) -> some View {
        Image(art).resizable().frame(width: width * grid.unit, height: height * grid.unit)
            .shadow(color: Color(red: 0.16, green: 0.02, blue: 0.28).opacity(0.45), radius: 7, y: 5)
            .scaleEffect(x: sways ? 0.995 : 1.005, y: sways ? 1.016 : 0.996, anchor: .bottom)
            .rotationEffect(.degrees(sways ? 1 : -1), anchor: .bottom).position(grid.point(x, y))
            .accessibilityLabel("The fox believes in you")
    }

    private func retry(_ grid: PanelGrid) -> some View {
        let hasLives = game.canPlay
        return ZStack(alignment: .topLeading) {
            ResultRound(art: "ResultHome", label: "Map", identifier: "result.map", side: 100 * grid.unit, action: onMap).position(grid.point(114, 487))
            RealmButton(title: hasLives ? "Retry" : "Get Lives", symbol: hasLives ? "arrow.triangle.2.circlepath" : nil, width: 252 * grid.unit, identifier: "result.continue", label: hasLives ? "Retry level \(game.level)" : "Get lives", action: onContinue).position(grid.point(292, 484))
        }
    }

    private func close(_ grid: PanelGrid, action: @escaping () -> Void) -> some View {
        AssetCloseButton(label: "Close", identifier: "result.close", action: action).position(grid.point(425, 122))
    }
}
