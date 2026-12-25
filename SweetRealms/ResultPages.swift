import GameCore
import SpriteKit
import SwiftUI

/// The one result panel: a gold frame with bushes and crystals, a ribbon, a plate and a tray. Winning and losing fill
/// it with their own fox, words and buttons. Light gathers in the bushes and obeys `MoteField`.
struct ResultPanel<Top: View, Fox: View, Plate: View, Tray: View, Buttons: View, Below: View>: View {
    let title: String
    let spoken: String
    let isOpen: Bool
    let isCalm: Bool
    let stage: PageStageScene
    @ViewBuilder let top: (PanelGrid) -> Top
    @ViewBuilder let fox: (PanelGrid) -> Fox
    @ViewBuilder let plate: (CGFloat) -> Plate
    @ViewBuilder let tray: (CGFloat) -> Tray
    @ViewBuilder let buttons: (PanelGrid) -> Buttons
    /// What stands under the panel, and the room it needs, in page units.
    let belowRoom: CGFloat
    @ViewBuilder let below: (CGFloat) -> Below

    @EnvironmentObject private var game: GameSession
    @AppStorage(PowerSaving.key) private var saving = false

    var body: some View {
        GeometryReader { geometry in
            let frame = GardenFrame(size: geometry.size, top: 0, bottom: 0), unit = frame.unit
            let grid = PanelGrid(.result, in: frame, top: 48, foot: geometry.size.height - (belowRoom + 8) * unit)
            ZStack(alignment: .topLeading) {
                Image(PanelSkin.result.art).resizable().frame(width: grid.size.width, height: grid.size.height)
                    .shadow(color: .black.opacity(0.5), radius: 16, y: 9).position(x: frame.middle, y: grid.origin.y + grid.size.height / 2).accessibilityHidden(true)
                fox(grid)
                plate(grid.unit).position(grid.point(214, 335))
                tray(grid.unit).frame(width: 310 * grid.unit, height: 66 * grid.unit).position(grid.point(238, 409))
                Image("ResultRibbon").resizable().frame(width: 386 * grid.unit, height: 116 * grid.unit).shadow(color: .black.opacity(0.35), radius: 5, y: 4)
                    .scaleEffect(x: isOpen || isCalm ? 1 : 0.15).position(grid.point(239, 164)).accessibilityHidden(true)
                ArcLettering(text: title, size: 40 * grid.unit, rise: 17 * grid.unit, isShown: isOpen, isCalm: isCalm)
                    .accessibilityLabel(spoken).accessibilityAddTraits([.isHeader, .isStaticText]).position(grid.point(239, 142))
                top(grid)
                buttons(grid)
                below(unit).position(x: frame.middle, y: min(geometry.size.height - belowRoom * unit / 2, grid.origin.y + grid.size.height + (belowRoom / 2 + 10) * unit))
                SpriteView(scene: stage, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(saving), options: [.allowsTransparency, .ignoresSiblingOrder])
                    .frame(width: geometry.size.width, height: geometry.size.height).allowsHitTesting(false).accessibilityHidden(true)
            }
            .onAppear { fit(frame, grid) }
            .onChange(of: geometry.size) { _, _ in fit(frame, grid) }
        }
    }

    private func fit(_ frame: GardenFrame, _ grid: PanelGrid) {
        stage.scaleMode = .resizeFill
        stage.isCalm = isCalm
        stage.bushes = PanelSkin.result.flowers.map { MoteField.Bed(middle: $0.0, reach: $0.1) }
        stage.glints = PanelSkin.result.glints
        stage.fit(frame.size, unit: grid.unit, width: PanelSkin.result.size.width, height: (frame.size.height - grid.origin.y) / grid.unit, shelf: 540, origin: grid.origin)
    }
}

extension PanelSkin {
    static let result = PanelSkin(art: "ResultFrame", size: CGSize(width: 470, height: 545), title: CGPoint(x: 239, y: 142), titleSize: 40, titleRise: 17, close: .zero, stretch: 240...280, most: 0,
                                  glints: [CGPoint(x: 128, y: 285), CGPoint(x: 350, y: 285), CGPoint(x: 418, y: 440)],
                                  flowers: [(CGPoint(x: 70, y: 92), 44), (CGPoint(x: 408, y: 92), 44), (CGPoint(x: 44, y: 425), 56), (CGPoint(x: 432, y: 420), 56), (CGPoint(x: 126, y: 312), 30), (CGPoint(x: 352, y: 312), 30)])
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
    /// One, two or three stars: thinking, laughing, cheering.
    private var fox: (art: String, x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
        switch game.lastVictoryStars {
        case 3: return ("ResultFoxCheer", 238, 238, 250, 184)
        case 2: return ("ResultFoxThree", 226, 232, 204, 158)
        default: return ("ResultFoxOne", 222, 239, 202, 145)
        }
    }

    var body: some View {
        ZStack {
            backdrop
            ResultPanel(title: "Level Complete!", spoken: "REALM RESTORED!", isOpen: isOpen, isCalm: isCalm, stage: stage, top: stars, fox: friend, plate: score, tray: rewards, buttons: buttons, belowRoom: 104, below: below)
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
            // Laughing or thinking he sits behind the plate; cheering he leaps over it.
            .overlay { if game.lastVictoryStars < 3 { Image("ResultPlate").resizable().frame(width: 218 * unit, height: 85.75 * unit).position(grid.point(238.75, 332.1)).accessibilityHidden(true) } }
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

/// Out of Moves: what is still to go, five more moves for the shop's price, or the level again.
struct DefeatPage: View {
    @ObservedObject var game: GameSession
    let onContinue: () -> Void
    let onKeepPlaying: () -> Void
    let onMap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 393, height: 760))
    @State private var isOpen = false
    @State private var sways = false

    private var isCalm: Bool { CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) }

    var body: some View {
        ZStack {
            StoryPalette.night.opacity(0.78).ignoresSafeArea()
            ResultPanel(title: "Out of Moves!", spoken: "ONE MORE TRY", isOpen: isOpen, isCalm: isCalm, stage: stage, top: heart, fox: friend, plate: words, tray: goals, buttons: buttons, belowRoom: 100, below: keepPlaying)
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

    private func heart(_ grid: PanelGrid) -> some View {
        Image("ResultHeart").resizable().frame(width: 128 * grid.unit, height: 90 * grid.unit).shadow(color: Color(red: 1, green: 0.20, blue: 0.40).opacity(sways ? 0.9 : 0.4), radius: sways ? 14 : 7)
            .scaleEffect(sways ? 1.04 : 0.98).position(grid.point(238, 62)).accessibilityHidden(true)
    }

    private func friend(_ grid: PanelGrid) -> some View {
        Image("ResultFoxSad").resizable().frame(width: 212 * grid.unit, height: 185 * grid.unit)
            .rotationEffect(.degrees(sways ? 1 : -1), anchor: .bottom).position(grid.point(228, 231))
            .accessibilityLabel("The fox believes in you")
    }

    private func words(_ unit: CGFloat) -> some View {
        Text(game.canPlay ? "Still to go" : "No lives left").font(StoryFont.price(23 * unit)).foregroundStyle(resultInk).lineLimit(1).minimumScaleFactor(0.7).frame(width: 160 * unit).offset(x: 30 * unit, y: 10 * unit)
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

    private func buttons(_ grid: PanelGrid) -> some View {
        let unit = grid.unit, hasLives = game.canPlay
        return ZStack(alignment: .topLeading) {
            ResultRound(art: "ResultHome", label: "Map", identifier: "result.map", side: 96 * unit, action: onMap).position(grid.point(112, 490))
            RealmButton(title: hasLives ? "Try Again" : "Get Lives", width: 262 * unit, identifier: "result.continue", label: hasLives ? "PLAY AGAIN" : "RESTORE LIVES", action: onContinue).position(grid.point(290, 486))
        }
    }

    private func keepPlaying(_ unit: CGFloat) -> some View {
        let price = game.continuePrice, rim = Color(red: 0.05, green: 0.28, blue: 0.04), width: CGFloat = 286 * unit, height: CGFloat = width * 443 / 1_481
        return Button(action: onKeepPlaying) {
            HStack(spacing: 7 * unit) {
                Image("BoosterCrate").resizable().scaledToFit().frame(width: 34 * unit, height: 34 * unit).shadow(color: .black.opacity(0.35), radius: 2, y: 2)
                StallWords(text: "+\(GameSession.continueMoves) Moves", points: 22 * unit, rim: rim)
                Image(price.art).resizable().scaledToFit().frame(width: 25 * unit, height: 25 * unit)
                StallWords(text: price.amount.formatted(), points: 21 * unit, rim: rim)
            }
            .offset(y: height * 0.08)
            .frame(width: width * 0.76, height: height)
            .frame(width: width)
            .background { Image("PanelButton").resizable().frame(width: width, height: height) }
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .saturation(game.canContinue ? 1 : 0.15)
        .disabled(!game.canContinue)
        .accessibilityLabel("Keep playing with \(GameSession.continueMoves) more moves for \(price.amount) \(price.name)")
        .accessibilityIdentifier("result.keepPlaying")
    }
}
