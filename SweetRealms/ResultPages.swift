import GameCore
import SpriteKit
import SwiftUI

/// One of the owner's four result paintings, clean of words, prizes and fox. Every place is in the painting's own units.
struct ResultFrame {
    let art: String
    let size: CGSize
    let title: CGPoint
    let button: (art: String, place: CGPoint, size: CGSize)
    let round: (art: String, place: CGPoint, side: CGFloat)?
    let close: (place: CGPoint, side: CGFloat)
    let glints: [CGPoint]
    let flowers: [(CGPoint, CGFloat)]

    var skin: PanelSkin { PanelSkin(art: art, size: size, title: title, titleSize: 40, titleRise: 18, close: close.place, stretch: 240...280, most: 0, glints: glints, flowers: flowers) }

    static let won = ResultFrame(art: "ResultFrame", size: CGSize(width: 474, height: 545), title: CGPoint(x: 239, y: 141),
                                 button: ("ResultPill", CGPoint(x: 279, y: 485), CGSize(width: 254, height: 82)), round: ("ResultReplay", CGPoint(x: 102, y: 488), 96), close: (CGPoint(x: 441, y: 26), 52),
                                 glints: [CGPoint(x: 83, y: 251), CGPoint(x: 116, y: 226), CGPoint(x: 95, y: 277), CGPoint(x: 318, y: 207), CGPoint(x: 357, y: 234), CGPoint(x: 384, y: 267), CGPoint(x: 125, y: 285), CGPoint(x: 350, y: 285)],
                                 flowers: [(CGPoint(x: 72, y: 92), 52), (CGPoint(x: 400, y: 96), 52), (CGPoint(x: 46, y: 430), 66), (CGPoint(x: 424, y: 420), 66), (CGPoint(x: 118, y: 306), 40), (CGPoint(x: 360, y: 306), 40)])
    static let tray = ResultFrame(art: "ResultFrameTray", size: CGSize(width: 492, height: 519), title: CGPoint(x: 248, y: 127),
                                  button: ("ResultPillTray", CGPoint(x: 300.5, y: 463.5), CGSize(width: 245, height: 81)), round: ("ResultHomeTray", CGPoint(x: 120, y: 462.5), 96), close: (CGPoint(x: 434.5, y: 85), 64),
                                  glints: [CGPoint(x: 90, y: 275), CGPoint(x: 400, y: 262), CGPoint(x: 249, y: 40)],
                                  flowers: [(CGPoint(x: 92, y: 76), 54), (CGPoint(x: 400, y: 56), 40), (CGPoint(x: 46, y: 440), 66), (CGPoint(x: 446, y: 440), 66)])
    static let open = ResultFrame(art: "ResultFrameOpen", size: CGSize(width: 481, height: 473), title: CGPoint(x: 247, y: 129),
                                  button: ("ResultPillOpen", CGPoint(x: 248.5, y: 410.5), CGSize(width: 257, height: 87)), round: nil, close: (CGPoint(x: 427, y: 84.6), 65),
                                  glints: [CGPoint(x: 305, y: 180), CGPoint(x: 205, y: 178), CGPoint(x: 398, y: 340), CGPoint(x: 400, y: 280)],
                                  flowers: [(CGPoint(x: 74, y: 62), 54), (CGPoint(x: 384, y: 58), 40), (CGPoint(x: 58, y: 420), 66), (CGPoint(x: 420, y: 420), 66)])
    static let rows = ResultFrame(art: "ResultFrameRows", size: CGSize(width: 508, height: 473), title: CGPoint(x: 258, y: 120),
                                  button: ("ResultPillRows", CGPoint(x: 305.5, y: 409), CGSize(width: 249, height: 86)), round: ("ResultHomeRows", CGPoint(x: 133.5, y: 413.5), 97), close: (CGPoint(x: 456.8, y: 88.5), 65),
                                  glints: [CGPoint(x: 67, y: 180), CGPoint(x: 171, y: 197), CGPoint(x: 258, y: 60)],
                                  flowers: [(CGPoint(x: 92, y: 66), 54), (CGPoint(x: 404, y: 62), 44), (CGPoint(x: 58, y: 416), 66), (CGPoint(x: 460, y: 420), 60)])
}

/// The one result panel. Winning and losing fill it with their own fox, words and buttons. Light gathers in the
/// bushes and obeys `MoteField`.
struct ResultPanel<Behind: View, Content: View, Below: View>: View {
    let frame: ResultFrame
    let title: String
    var spoken: String?
    let isOpen: Bool
    let isCalm: Bool
    let stage: PageStageScene
    /// What stands under the panel, and the room it needs, in page units.
    var belowRoom: CGFloat = 20
    /// Ornaments and the fox: over the wall, under the words.
    @ViewBuilder let behind: (PanelGrid) -> Behind
    @ViewBuilder let content: (PanelGrid) -> Content
    @ViewBuilder let below: (CGFloat) -> Below

    @AppStorage(PowerSaving.key) private var saving = false

    var body: some View {
        GeometryReader { geometry in
            let page = GardenFrame(size: geometry.size, top: 0, bottom: 0), unit = page.unit
            let grid = PanelGrid(frame.skin, in: page, top: 48, foot: geometry.size.height - (belowRoom + 8) * unit)
            ZStack(alignment: .topLeading) {
                Image(frame.art).resizable().frame(width: grid.size.width, height: grid.size.height)
                    .shadow(color: .black.opacity(0.5), radius: 16, y: 9).position(x: page.middle, y: grid.origin.y + grid.size.height / 2).accessibilityHidden(true)
                behind(grid)
                ArcLettering(text: title, size: 40 * grid.unit, rise: 18 * grid.unit, isShown: isOpen, isCalm: isCalm)
                    .accessibilityLabel(spoken ?? title).accessibilityAddTraits([.isHeader, .isStaticText]).position(grid.point(frame.title.x, frame.title.y))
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
        stage.bushes = frame.flowers.map { MoteField.Bed(middle: $0.0, reach: $0.1) }
        stage.glints = frame.glints
        stage.fit(page.size, unit: grid.unit, width: frame.size.width, height: (page.size.height - grid.origin.y) / grid.unit, shelf: frame.size.height - 5, origin: grid.origin)
    }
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

/// The painting's own buttons, pressed in place. Words stand in the middle of the green, not of the gold round it.
private struct ResultButtons: View {
    let frame: ResultFrame
    let grid: PanelGrid
    let title: String
    var symbol: String?
    var art: String?
    let label: String
    let identifier: String
    var glows = false
    let action: () -> Void
    var round: (label: String, identifier: String, action: () -> Void)?

    var body: some View {
        let unit = grid.unit, width = frame.button.size.width * unit, height = frame.button.size.height * unit
        ZStack(alignment: .topLeading) {
            if let round, let place = frame.round {
                Button(action: round.action) { Image(place.art).resizable().frame(width: place.side * unit, height: place.side * unit).contentShape(Circle()) }
                    .buttonStyle(StoryPressStyle()).accessibilityLabel(round.label).accessibilityIdentifier(round.identifier).position(grid.point(place.place.x, place.place.y))
            }
            Button(action: action) {
                ButtonWords(title: title, points: height * 0.42, symbol: symbol, art: art).frame(width: width * 0.80, height: height).offset(y: -height * 0.030)
                    .frame(width: width, height: height)
                    .background { Image(frame.button.art).resizable().accessibilityHidden(true) }
                    .contentShape(Capsule())
            }
            .buttonStyle(StoryPressStyle()).accessibilityLabel(label).accessibilityIdentifier(identifier)
            .shadow(color: Color(red: 1, green: 0.80, blue: 0.30).opacity(glows ? 0.75 : 0), radius: glows ? 13 : 4)
            .position(grid.point(frame.button.place.x, frame.button.place.y))
        }
    }
}

/// The panel's own red close jewel.
private struct ResultClose: View {
    let frame: ResultFrame
    let grid: PanelGrid
    let action: () -> Void
    var body: some View {
        let side = frame.close.side * grid.unit
        Button(action: action) { Image("ResultClose").resizable().frame(width: side, height: side).frame(minWidth: 44, minHeight: 44).contentShape(Circle()) }
            .buttonStyle(StoryPressStyle()).accessibilityLabel("Close").accessibilityIdentifier("result.close").position(grid.point(frame.close.place.x, frame.close.place.y))
    }
}

/// One goal of the level: the board's own picture on a cream tile. Winning ticks it off, losing says how much is left.
private struct ResultGoal: View {
    let art: String
    var isScene = false
    let count: String
    let isDone: Bool
    let unit: CGFloat

    var body: some View {
        let tile = RoundedRectangle(cornerRadius: 12 * unit, style: .continuous)
        VStack(spacing: 0) {
            if isScene {
                QuestPicture(art: art, isScene: true, side: 38 * unit).frame(height: 40 * unit)
            } else {
                Image(art).resizable().scaledToFit().frame(width: 44 * unit, height: 40 * unit).shadow(color: Color(red: 0.4, green: 0.16, blue: 0.12).opacity(0.45), radius: 3, y: 2)
            }
            Text(count).font(StoryFont.price(19 * unit)).padding(.horizontal, 3 * unit).foregroundStyle(resultInk).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(width: 66 * unit, height: 66 * unit)
        .background(tile.fill(Color(red: 1, green: 0.95, blue: 0.88)).overlay(tile.strokeBorder(Color(red: 0.88, green: 0.66, blue: 0.40), lineWidth: 1.6 * unit)))
        .overlay(alignment: .topTrailing) {
            if isDone {
                ZStack {
                    Circle().fill(LinearGradient(colors: [Color(red: 0.45, green: 0.86, blue: 0.22), Color(red: 0.06, green: 0.52, blue: 0.08)], startPoint: .top, endPoint: .bottom))
                    Circle().strokeBorder(Color(red: 1, green: 0.80, blue: 0.34), lineWidth: 2 * unit)
                    Image(systemName: "checkmark").font(.system(size: 13 * unit, weight: .black)).foregroundStyle(.white)
                }
                .frame(width: 26 * unit, height: 26 * unit).shadow(color: .black.opacity(0.35), radius: 2, y: 1).offset(x: 8 * unit, y: -8 * unit)
                .transition(.scale(scale: 0.2).combined(with: .opacity))
            }
        }
    }
}

private let resultInk = Color(red: 0.33, green: 0.05, blue: 0.14)

/// Level Complete: the stars land one by one, each with a shower of the board's own jewels; the fox leaps up behind
/// the score; then the goals of the level are ticked off.
struct VictoryPage: View {
    @ObservedObject var game: GameSession
    let onContinue: () -> Void
    let onReplay: () -> Void
    let onMap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 393, height: 760))
    @State private var starsShown = 0
    @State private var starStage = StarStage(size: CGSize(width: 393, height: 760))
    /// The panel gives a little under every star that lands.
    @State private var thump: CGFloat = 0
    @State private var isOpen = false
    @State private var isUp = false
    @State private var countedScore = 0
    @State private var goalsShown = 0
    /// A landmark won at this level comes up large, is admired, and settles into its tile.
    private enum Unveiling { case hidden, shown, kept }
    @State private var unveiling = Unveiling.hidden
    @State private var sways = false
    @State private var turning = false

    private var isCalm: Bool { reduceMotion || ProcessInfo.processInfo.arguments.contains("--uitesting") }
    private var realm: AtlasRealm { .containing(level: game.level) }
    /// Three, two or one star: laughing with a raised fist, cheering, and dreaming of more.
    private var fox: (rig: FoxRig, place: CGPoint) {
        switch game.lastVictoryStars {
        case 3: return (.three, CGPoint(x: 212.5, y: 220.3))
        case 2: return (.two, CGPoint(x: 230, y: 222.8))
        default: return (.one, CGPoint(x: 217.5, y: 222.5))
        }
    }

    var body: some View {
        ZStack {
            backdrop
            ResultPanel(frame: .won, title: "Level Complete!", spoken: "REALM RESTORED!", isOpen: isOpen, isCalm: isCalm, stage: stage, belowRoom: note == nil ? 20 : 46) { grid in
                friend(grid)
                Image("ResultPlate").resizable().frame(width: 220 * grid.unit, height: 90 * grid.unit).position(grid.point(240, 331)).accessibilityHidden(true)
            } content: { grid in
                score(grid.unit).position(grid.point(240, 328))
                goals(grid.unit).frame(width: 310 * grid.unit, height: 66 * grid.unit).position(grid.point(239, 408))
                stars(grid)
                if let artifact = wonArtifact, unveiling == .shown { unveiled(artifact, grid).transition(.asymmetric(insertion: .scale(scale: 0.05).combined(with: .opacity), removal: .scale(scale: 0.18, anchor: UnitPoint(x: 0.72, y: 0.75)).combined(with: .opacity))) }
                ResultButtons(frame: .won, grid: grid, title: "Next Level", label: "NEXT LEVEL", identifier: "result.continue", glows: sways, action: onContinue, round: ("Replay level", "result.replay", onReplay))
                ResultClose(frame: .won, grid: grid, action: onMap)
            } below: { unit in if let note { ribbon(note.words, id: note.id, unit) } }
                .offset(y: thump)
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

    /// Grey stars are part of the painting; the golden ones fly in and cover them.
    private func stars(_ grid: PanelGrid) -> some View {
        GeometryReader { geometry in
            if isCalm {
                ForEach(0..<min(3, starsShown), id: \.self) { index in
                    let slot = StarSlot.all[index]
                    Image(slot.art).resizable().frame(width: slot.side * grid.unit, height: slot.side * grid.unit).scaleEffect(x: slot.isTurned ? -1 : 1).position(grid.point(slot.place.x, slot.place.y))
                }
            } else {
                SpriteView(scene: starStage, preferredFramesPerSecond: 60, options: [.allowsTransparency, .ignoresSiblingOrder])
                    .onAppear { starStage.fit(geometry.size, unit: grid.unit, origin: grid.origin) }
                    .onChange(of: geometry.size) { _, size in starStage.fit(size, unit: grid.unit, origin: grid.origin) }
            }
        }
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(game.lastVictoryStars) out of 3 stars earned")
        .accessibilityIdentifier("result.stars")
    }

    private func friend(_ grid: PanelGrid) -> some View {
        let isHere = isUp || isCalm
        return LivingFox(rig: fox.rig, unit: grid.unit, isCalm: isCalm)
            .scaleEffect(x: 1, y: isHere ? 1 : 0.1, anchor: .bottom).opacity(isHere ? 1 : 0)
            .position(grid.point(fox.place.x, fox.place.y))
    }

    private var wonArtifact: (art: String, name: String)? { game.victoryMilestoneTitle != nil && game.objectives.count < 3 ? game.artifactOfLevel : nil }

    /// The landmark in its golden frame, with light turning behind it.
    private func unveiled(_ artifact: (art: String, name: String), _ grid: PanelGrid) -> some View {
        let unit = grid.unit, side: CGFloat = 210 * unit
        return ZStack {
            Image("FXGlow").resizable().frame(width: side * 2.1, height: side * 2.1).blendMode(.plusLighter)
            Image("FXRays").resizable().frame(width: side * 2.0, height: side * 2.0).colorMultiply(Color(red: 1, green: 0.84, blue: 0.44)).blendMode(.plusLighter).rotationEffect(.degrees(turning ? 360 : 0))
            QuestPicture(art: artifact.art, isScene: true, side: side).shadow(color: Color(red: 1, green: 0.80, blue: 0.30), radius: 16)
            Text(artifact.name).pageTitle(30 * unit).minimumScaleFactor(0.6).frame(width: side * 1.5).offset(y: side * 0.64)
        }
        .position(grid.point(239, 250)).allowsHitTesting(false).accessibilityHidden(true)
    }

    private func score(_ unit: CGFloat) -> some View {
        VStack(spacing: -3 * unit) {
            Text("Level \(game.level) Score").font(StoryFont.price(17 * unit)).foregroundStyle(resultInk)
            Text(countedScore.formatted()).font(StoryFont.price(34 * unit)).foregroundStyle(resultInk).monospacedDigit().contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(width: 164 * unit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Score \(game.score)")
    }

    /// Everything the level asked for, with the board's own jewels. All of it is done, or this page would not be here.
    private func goals(_ unit: CGFloat) -> some View {
        HStack(spacing: 14 * unit) {
            ResultGoal(art: "NodeStar", count: game.targetScore.short, isDone: goalsShown > 0, unit: unit)
            ForEach(Array(game.objectives.enumerated()), id: \.offset) { index, objective in
                ResultGoal(art: objective.art, count: "\(game.total(of: objective))", isDone: goalsShown > index + 1, unit: unit)
            }
            if let artifact = wonArtifact, unveiling == .kept || isCalm {
                ResultGoal(art: artifact.art, isScene: true, count: "Artifact", isDone: true, unit: unit)
                    .transition(.scale(scale: 0.2).combined(with: .opacity))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Every goal reached")
        .accessibilityAddTraits(.isStaticText)
        .accessibilityIdentifier("result.goals")
    }

    /// A restored landmark or a new best, under the panel.
    private var note: (words: String, id: String)? {
        if let milestone = game.victoryMilestoneTitle { return (milestone, "result.milestone") }
        return game.victoryNote.map { ($0, "result.note") }
    }

    private func ribbon(_ text: String, id: String, _ unit: CGFloat) -> some View {
        StallWords(text: text, points: 18 * unit).padding(.horizontal, 16 * unit).frame(height: 32 * unit)
            .background(Capsule().fill(Color(red: 0.20, green: 0.05, blue: 0.36).opacity(0.88)).overlay(Capsule().strokeBorder(Color(red: 0.95, green: 0.72, blue: 0.34), lineWidth: 2 * unit)))
            .accessibilityElement(children: .ignore).accessibilityLabel(text).accessibilityAddTraits(.isStaticText).accessibilityIdentifier(id)
    }

    // MARK: The celebration

    private func celebrate() async {
        let earned = game.lastVictoryStars
        guard !isCalm else {
            isOpen = true
            isUp = true
            starsShown = earned
            countedScore = game.score
            goalsShown = game.objectives.count + 1
            return
        }
        withAnimation(.linear(duration: 60).repeatForever(autoreverses: false)) { turning = true }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { isOpen = true }
        try? await Task.sleep(for: .milliseconds(420))
        withAnimation(.spring(response: 0.52, dampingFraction: 0.5)) { isUp = true }
        try? await Task.sleep(for: .milliseconds(260))
        for index in 0..<max(1, earned) {
            starStage.launch(index)
            // The star is heard and felt when it lands, not when it leaves.
            try? await Task.sleep(for: .milliseconds(Int(StarFlight.time * 1_000)))
            guard !Task.isCancelled else { return }
            starsShown = index + 1
            withAnimation(.easeOut(duration: 0.34)) { countedScore = game.score * (index + 1) / max(1, earned) }
            let slot = StarSlot.all[index].place
            stage.burst(x: slot.x, y: slot.y, gems: 9 + index * 3, coins: 0, scale: 15, power: 0.95)
            GameAudioManager.shared.play(.starAward)
            GameHaptics.impact(.heavy)
            withAnimation(.linear(duration: 0.05)) { thump = 5 }
            try? await Task.sleep(for: .milliseconds(55))
            withAnimation(.spring(response: 0.26, dampingFraction: 0.36)) { thump = 0 }
            try? await Task.sleep(for: .milliseconds(90))
        }
        if earned == 3 {
            try? await Task.sleep(for: .milliseconds(320))
            starStage.applaud()
        }
        for step in 1...(game.objectives.count + 1) {
            try? await Task.sleep(for: .milliseconds(190))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.26, dampingFraction: 0.5)) { goalsShown = step }
            GameHaptics.impact(.light)
        }
        if wonArtifact != nil {
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.55, dampingFraction: 0.58)) { unveiling = .shown }
            stage.burst(x: 239, y: 250, gems: 14, coins: 0, scale: 15, power: 1.1)
            GameAudioManager.shared.play(.reward)
            GameHaptics.impact(.heavy)
            try? await Task.sleep(for: .milliseconds(1_500))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.42, dampingFraction: 0.70)) { unveiling = .kept }
            try? await Task.sleep(for: .milliseconds(260))
            stage.sparkle(x: 330, y: 408, count: 20)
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
            // The board's own jewels, in a garland over the ribbon.
            ornament("Amethyst", 46, x: 158, y: 68, grid, lifts: true)
            ornament("Ruby", 76, x: 209, y: 37, grid, lifts: false)
            ornament("StarCrystal", 76, x: 284, y: 35, grid, lifts: true)
            ornament("Citrine", 60, x: 246, y: 72, grid, lifts: false)
            ornament("Emerald", 46, x: 334, y: 68, grid, lifts: false)
            Image("ResultBandOpen").resizable().frame(width: 312 * grid.unit, height: 55 * grid.unit).position(grid.point(245, 112.5)).accessibilityHidden(true)
            LivingFox(rig: .call, unit: grid.unit, isCalm: isCalm).position(grid.point(134.5, 297.5))
        } content: { grid in
            let unit = grid.unit, price = game.continuePrice
            Text("Add \(GameSession.continueMoves) moves to keep playing!").font(StoryFont.price(20 * unit)).foregroundStyle(resultInk).lineLimit(1).minimumScaleFactor(0.7)
                .frame(width: 232 * unit).position(grid.point(322, 220))
            Image("ResultSeal").resizable().frame(width: 124 * unit, height: 118 * unit).shadow(color: Color(red: 0.6, green: 0, blue: 0.4).opacity(0.5), radius: 8, y: 5)
                .scaleEffect(sways ? 1.06 : 0.99).rotationEffect(.degrees(sways ? 3 : -3)).position(grid.point(323, 296)).accessibilityHidden(true)
            ResultButtons(frame: .open, grid: grid, title: price.amount.formatted(), art: price.art, label: "Keep playing with \(GameSession.continueMoves) more moves for \(price.amount) \(price.name)", identifier: "result.keepPlaying", glows: sways, action: onKeepPlaying)
            ResultClose(frame: .open, grid: grid) { withAnimation(isCalm ? nil : .spring(response: 0.42, dampingFraction: 0.72)) { declined = true } }
        } below: { _ in EmptyView() }
    }

    // MARK: Level Failed

    private var levelFailed: some View {
        ResultPanel(frame: .tray, title: "Level Failed!", isOpen: isOpen, isCalm: isCalm, stage: stage) { grid in
            Image("ResultHeart").resizable().frame(width: 150 * grid.unit, height: 92 * grid.unit).shadow(color: Color(red: 1, green: 0.20, blue: 0.40).opacity(sways ? 0.9 : 0.2), radius: sways ? 14 : 5)
                .scaleEffect(sways ? 1.05 : 1, anchor: .bottom).position(grid.point(249, 51)).accessibilityHidden(true)
            LivingFox(rig: .sad, unit: grid.unit, isCalm: isCalm).position(grid.point(249, 232.5))
        } content: { grid in
            let unit = grid.unit
            Text(game.canPlay ? "You couldn't reach\nthe level goals!" : "No lives left").font(StoryFont.price(20 * unit)).foregroundStyle(resultInk).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
                .frame(width: 290 * unit).position(grid.point(247, 337))
            goals(unit * 0.88).frame(width: 310 * unit, height: 60 * unit).position(grid.point(249, 393))
            retry(.tray, grid)
            ResultClose(frame: .tray, grid: grid, action: onMap)
        } below: { _ in EmptyView() }
    }

    /// The goals that were missed, with the board's own jewels and how many are left.
    private func goals(_ unit: CGFloat) -> some View {
        HStack(spacing: 14 * unit) {
            if game.score < game.targetScore { ResultGoal(art: "NodeStar", count: (game.targetScore - game.score).short, isDone: false, unit: unit) }
            ForEach(game.objectives.filter { $0.remaining > 0 }) { objective in ResultGoal(art: objective.art, count: "\(objective.remaining)", isDone: false, unit: unit) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(game.objectiveSummary)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityIdentifier("result.objective-gap")
    }

    // MARK: Try Again

    private var tryAgain: some View {
        ResultPanel(frame: .rows, title: "Try Again!", isOpen: isOpen, isCalm: isCalm, stage: stage) { grid in
            ornament("BoosterChest", 128, x: 252, y: 42, grid, lifts: true)
            Image("ResultBandRows").resizable().frame(width: 292 * grid.unit, height: 50 * grid.unit).position(grid.point(260, 102)).accessibilityHidden(true)
            LivingFox(rig: .tip, unit: grid.unit, isCalm: isCalm).position(grid.point(105, 300))
        } content: { grid in
            Group {
                hint(game.score < game.targetScore ? "NodeStar" : game.objectives.first { $0.remaining > 0 }?.art ?? "NodeStar", "Reach the level goals", 204.6, grid)
                hint("IceBlocker", "Clear the blockers", 263.6, grid)
                hint("LightningGem", "Make special gems", 321.6, grid)
            }
            retry(.rows, grid)
            ResultClose(frame: .rows, grid: grid, action: onMap)
        } below: { _ in EmptyView() }
        .accessibilityElement(children: .contain).accessibilityIdentifier("result.hints")
    }

    /// One of the three cream rows of the painting.
    private func hint(_ art: String, _ words: String, _ y: CGFloat, _ grid: PanelGrid) -> some View {
        let unit = grid.unit
        return HStack(spacing: 9 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 44 * unit, height: 44 * unit).shadow(color: Color(red: 0.4, green: 0.16, blue: 0.12).opacity(0.45), radius: 3, y: 2)
            Text(words).font(StoryFont.price(20 * unit)).foregroundStyle(resultInk).lineLimit(1).minimumScaleFactor(0.65)
            Spacer(minLength: 0)
        }
        .padding(.leading, 16 * unit).padding(.trailing, 10 * unit)
        .frame(width: 268 * unit, height: 54 * unit).position(grid.point(324, y))
        .accessibilityElement(children: .combine)
    }

    // MARK: What the panels share

    private func ornament(_ art: String, _ side: CGFloat, x: CGFloat, y: CGFloat, _ grid: PanelGrid, lifts: Bool) -> some View {
        Image(art).resizable().scaledToFit().frame(width: side * grid.unit, height: side * grid.unit).shadow(color: .black.opacity(0.45), radius: 5, y: 4)
            .rotationEffect(.degrees(sways == lifts ? 4 : -4)).position(grid.point(x, y + (sways == lifts ? -3 : 2))).accessibilityHidden(true)
    }

    private func retry(_ frame: ResultFrame, _ grid: PanelGrid) -> some View {
        let hasLives = game.canPlay
        return ResultButtons(frame: frame, grid: grid, title: hasLives ? "Retry" : "Get Lives", symbol: hasLives ? "arrow.triangle.2.circlepath" : nil, label: hasLives ? "Retry level \(game.level)" : "Get lives", identifier: "result.continue", action: onContinue, round: ("Map", "result.map", onMap))
    }
}
