import GameCore
import SwiftUI

/// The owner's level card: gold, silk and flowers round a violet panel. Its middle stretches, so the name plate, the
/// jewels and the flowers keep their shape at any height. All positions are those of the painting, 1086 across.
struct LevelCardFrame: View {
    static let art = CGSize(width: 1_086, height: 1_448)
    /// The painted frame inside the picture. The part above it belongs to the characters who stand on it.
    static let box = CGRect(x: 35, y: 218, width: 1_013, height: 1_222)
    private static let fine: CGFloat = 1.5
    let unit: CGFloat
    /// How much taller than the painting.
    var more: CGFloat = 0

    var body: some View {
        let box = Self.box, height = box.height + more
        Image("LevelFrame")
            .resizable(capInsets: EdgeInsets(top: 565 * Self.fine, leading: 0, bottom: 300 * Self.fine, trailing: 0))
            .frame(width: box.width * Self.fine, height: height * Self.fine)
            .scaleEffect(unit / Self.fine, anchor: .topLeading)
            .frame(width: box.width * unit, height: height * unit, alignment: .topLeading)
            .shadow(color: .black.opacity(0.5), radius: 18, y: 10)
            .accessibilityHidden(true)
    }
}

/// The big green button of the level card. One short word stands in its middle; a price goes under it, never beside it.
struct LevelPlayButton: View {
    let price: GameSession.Price?
    let unit: CGFloat
    let label: String
    let action: () -> Void

    var body: some View {
        let points: CGFloat = (price == nil ? 92 : 74) * unit, rim = Color(red: 0.03, green: 0.26, blue: 0.05)
        Button(action: action) {
            VStack(spacing: -8 * unit) {
                Text("Play").pageTitle(points, rim: rim).minimumScaleFactor(0.6).offset(y: -points * ButtonWords.drop)
                if let price {
                    HStack(spacing: 8 * unit) {
                        Image(price.art).resizable().scaledToFit().frame(width: 44 * unit, height: 44 * unit)
                        Text(price.amount.formatted()).storyLettering(38 * unit, rim: rim).lineLimit(1)
                    }
                }
            }
            .frame(width: 622 * unit, height: 204 * unit)
            .background { Image("LevelPlay").resizable().accessibilityHidden(true) }
            .contentShape(Capsule())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(label)
        .accessibilityIdentifier("levelStart.play")
    }
}

/// Before the level: its best stars, what to do, and what to take along.
struct LevelStartCard: View {
    @ObservedObject var game: GameSession
    let onPlay: (Set<StartHelper>) -> Void
    let onClose: () -> Void
    @State private var chosen: Set<StartHelper> = []
    @State private var note: String?

    private var realm: AtlasRealm { .containing(level: game.level) }
    private var master: RealmMaster? { game.masterOfLevel }
    private var cast: [CastScene.Place] { Self.cast(in: realm) }
    /// The fox, with one or two friends of the kingdom, if it has any. They stand on the gold of the name plate.
    static func cast(in realm: AtlasRealm) -> [CastScene.Place] {
        let friends = CastMember.friends(of: realm), fox = CastScene.Place(member: .spark, x: 0.5, tall: 0.98, sunk: 0.05)
        switch friends.count {
        case 0: return [fox]
        case 1: return [fox, .init(member: friends[0], x: 0.80, tall: 0.74, turned: true)]
        default: return [fox, .init(member: friends[0], x: 0.215, tall: 0.76), .init(member: friends[1], x: 0.80, tall: 0.74, turned: true)]
        }
    }
    /// Between the goals and the ribbon there is a line the painting does not have: how to win more stars.
    private static let line: CGFloat = 52
    /// Without the ribbon and the power gems the card is shorter.
    private var more: CGFloat { game.canPlantHelpers ? Self.line : Self.line - 352 }
    private var bill: Int { chosen.reduce(0) { $0 + $1.cost } }
    private var billed: GameSession.Price { game.price(bill) }

    var body: some View {
        ZStack {
            StoryPalette.night.opacity(0.66).ignoresSafeArea()
            GeometryReader { geometry in
                let art = LevelCardFrame.art, total = art.height + more
                let unit = max(0.001, min(540 / art.width, (geometry.size.width - 4) / art.width, (geometry.size.height - 16) / total))
                let grid = PageGrid(unit: unit), below = Self.line
                ZStack(alignment: .topLeading) {
                    PageHalo(lights: [(point: CGPoint(x: 540, y: 190), reach: 330, tint: StoryPalette.accent(for: realm))], unit: unit).opacity(0.7)
                    if let master {
                        CastView(master.member, base: game.stars(for: game.level) > 0 ? .cheer : .idle, tall: 1.18, sunk: 0.10, arrives: true, room: 0.5)
                            .frame(width: 700 * unit, height: 300 * unit).position(grid.point(543, 148))
                    } else {
                        CastView(cast, arrives: true, plenty: 14, room: 0.5).frame(width: 1_000 * unit, height: 300 * unit).position(grid.point(543, 148))
                    }
                    LevelCardFrame(unit: unit, more: more).offset(x: LevelCardFrame.box.minX * unit, y: LevelCardFrame.box.minY * unit)
                    Text("Level \(game.level)").pageTitle((master == nil ? 84 : 62) * unit).minimumScaleFactor(0.6).frame(width: 400 * unit).position(grid.point(541, master == nil ? 354 : 336))
                        .accessibilityAddTraits(.isHeader)
                    if let master {
                        Text("Master \(master.name)").storyLettering(34 * unit, color: StoryPalette.gold).lineLimit(1).minimumScaleFactor(0.6).frame(width: 400 * unit).position(grid.point(541, 383)).accessibilityIdentifier("levelStart.master")
                    }
                    stars(unit).position(grid.point(543, 526))
                    goals(unit).position(grid.point(543, 684))
                    Text(note ?? (game.stars(for: game.level) == 3 ? game.best(for: game.level).map { "Best \($0.formatted())" } ?? "" : game.starGoalText))
                        .font(StoryFont.label(37 * unit)).foregroundStyle(note == nil ? Color(red: 0.93, green: 0.84, blue: 1) : StoryPalette.gold).shadow(color: .black.opacity(0.6), radius: 1, y: 1)
                        .lineLimit(1).minimumScaleFactor(0.7).frame(width: 720 * unit)
                        .position(grid.point(543, 790)).accessibilityIdentifier("levelStart.stars")
                    if game.canPlantHelpers {
                        ribbon(unit).position(grid.point(543, 816 + below))
                        HStack(spacing: 22 * unit) { ForEach(StartHelper.allCases) { helper($0, unit: unit) } }
                            .position(grid.point(543, 996 + below))
                    }
                    LevelPlayButton(price: bill > 0 ? billed : nil, unit: unit, label: bill > 0 ? "Play, power gems cost \(billed.amount) \(billed.name)" : "Play level") { onPlay(chosen) }
                        .position(grid.point(541, 1_242 + more))
                    AssetCloseButton(label: "Close level card", identifier: "levelStart.close", action: onClose)
                        .position(grid.point(957, 387))
                }
                .frame(width: art.width * unit, height: total * unit)
                .modifier(PageArrival())
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("level.start")
    }

    private func stars(_ unit: CGFloat) -> some View {
        HStack(spacing: 14 * unit) {
            ForEach(0..<3, id: \.self) { index in
                Image(index < game.stars(for: game.level) ? "WinStar" : "WinStarEmpty").resizable().scaledToFit()
                    .frame(width: (index == 1 ? 166 : 150) * unit, height: (index == 1 ? 166 : 150) * unit).offset(y: (index == 1 ? -10 : 0) * unit)
                    .shadow(color: .black.opacity(0.35), radius: 3, y: 2)
            }
        }
        .accessibilityElement(children: .ignore).accessibilityLabel("Best: \(game.stars(for: game.level)) of 3 stars")
    }

    /// What the level asks for and what it brings, side by side with a spark of light between them.
    private func goals(_ unit: CGFloat) -> some View {
        let artifact = game.artifactOfLevel, gift = game.giftOfLevel
        let count = 1 + game.objectives.count + (artifact == nil ? 0 : 1) + (gift == nil ? 0 : 1), cell = min(214, 760 / CGFloat(count)), size = min(1, cell / 170)
        return HStack(spacing: 0) {
            goal("NodeStar", game.targetScore.formatted(), cell: cell, size: size, unit: unit)
            ForEach(game.objectives) { item in
                divider(unit)
                goal(item.art, "\(item.remaining)", cell: cell, size: size, unit: unit)
            }
            // An artifact is won here: its landmark stands on the map from now on.
            if let artifact {
                divider(unit)
                VStack(spacing: 6 * unit) {
                    QuestPicture(art: artifact.art, isScene: true, side: 104 * size * unit).frame(height: 112 * unit)
                    amount("Artifact", 34 * size, unit)
                }
                .frame(width: cell * unit)
            }
            if let gift {
                divider(unit)
                goal(gift.booster.artName, "×\(gift.count)", cell: cell, size: size, unit: unit)
            }
        }
        .accessibilityElement(children: .ignore).accessibilityLabel(game.objectiveSummary + (game.artifactOfLevel.map { " Winning restores the \($0.name)." } ?? "") + (game.giftOfLevel.map { " \(master?.name ?? "") gives \($0.spoken)." } ?? "")).accessibilityIdentifier("levelStart.goals")
    }

    private func divider(_ unit: CGFloat) -> some View {
        Capsule().fill(LinearGradient(colors: [.clear, Color(red: 0.98, green: 0.62, blue: 0.86), .clear], startPoint: .top, endPoint: .bottom)).frame(width: max(1, 3 * unit), height: 92 * unit).frame(width: 0)
    }

    private func amount(_ text: String, _ size: CGFloat, _ unit: CGFloat) -> some View {
        Text(text).storyLettering(size * unit).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6).frame(height: 50 * unit)
    }

    private func goal(_ art: String, _ text: String, cell: CGFloat, size: CGFloat, unit: CGFloat) -> some View {
        VStack(spacing: 6 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 124 * size * unit, height: 112 * size * unit).frame(height: 112 * unit).shadow(color: .black.opacity(0.4), radius: 3, y: 2)
            amount(text, 48 * size, unit)
        }
        .frame(width: cell * unit)
    }

    /// A winning streak is worth the ribbon: how long it is, and what it brings next.
    private func ribbon(_ unit: CGFloat) -> some View {
        Text(game.streakLine ?? "Select Boosters").pageTitle(40 * unit).minimumScaleFactor(0.6)
            .frame(width: 540 * unit).offset(y: -10 * unit)
            .frame(width: 795 * unit, height: 108 * unit)
            .background { Image("LevelRibbon").resizable().accessibilityHidden(true) }
            .accessibilityIdentifier(game.streakLine == nil ? "levelStart.boosters" : "levelStart.streak")
    }

    private func helper(_ helper: StartHelper, unit: CGFloat) -> some View {
        // What the winning streak has already put on the board costs nothing and is ticked.
        let isGift = game.streakGifts.contains(helper), isOn = isGift || chosen.contains(helper), affordable = isOn || game.canAfford(game.price(bill + helper.cost))
        return Button {
            guard !isGift else { return }
            guard affordable else {
                GameHaptics.impact(.light)
                note = "You need \((bill + helper.cost - game.coins).formatted()) more coins for the \(helper.title)."
                return
            }
            note = nil
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { if isOn { chosen.remove(helper) } else { chosen.insert(helper) } }
            GameHaptics.impact(.light)
        } label: {
            VStack(spacing: 4 * unit) {
                ZStack {
                    Image("LevelRing").resizable()
                    // The disc lies a little under the middle: the jewel on the rim takes the room above it.
                    Image(helper.artName).resizable().scaledToFit().frame(width: 134 * unit, height: 134 * unit).shadow(color: .black.opacity(0.35), radius: 3, y: 2).offset(y: 8 * unit)
                }
                .frame(width: 225 * unit, height: 235 * unit)
                .shadow(color: isOn ? StoryPalette.gold : .black.opacity(0.3), radius: isOn ? 11 : 3)
                .overlay {
                    Image(isOn ? "LevelCheck" : "LevelAdd").resizable().frame(width: 84 * unit, height: 84 * unit).offset(x: 64 * unit, y: 72 * unit)
                }
                Group {
                    if isGift {
                        amount("Gift", 38, unit).frame(width: 202 * unit, height: 66 * unit).background { Image("LevelTag").resizable() }
                    } else {
                        HStack(spacing: 8 * unit) {
                            Image("CurrencyCoin").resizable().scaledToFit().frame(width: 46 * unit, height: 46 * unit)
                            amount(helper.cost.formatted(), 40, unit)
                        }
                    }
                }
                .frame(height: 66 * unit)
            }
            .frame(width: 226 * unit)
            .saturation(affordable ? 1 : 0.2)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(isGift ? "\(helper.title), a gift for your winning streak" : "\(helper.title), \(helper.cost) coins")
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("levelStart.helper.\(helper.rawValue)")
    }
}
