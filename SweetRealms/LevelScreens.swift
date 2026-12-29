import GameCore
import SwiftUI

/// The violet card with gold filigree corners. Only its middle stretches, so the
/// corners and the name plate keep their shape at any height.
struct LevelCardFrame: View {
    static let art = CGSize(width: 1_420, height: 1_690)
    let unit: CGFloat
    var height: CGFloat = 1_690

    var body: some View {
        Image("LevelCard")
            .resizable(capInsets: EdgeInsets(top: 560, leading: 0, bottom: 520, trailing: 0))
            .frame(width: Self.art.width, height: height)
            .scaleEffect(unit, anchor: .topLeading)
            .frame(width: Self.art.width * unit, height: height * unit, alignment: .topLeading)
            .shadow(color: .black.opacity(0.5), radius: 20, y: 12)
            .accessibilityHidden(true)
    }
}

/// The green pill from the level cards.
struct LeafButton: View {
    let title: String
    var icon: String?
    let width: CGFloat
    let identifier: String
    var label: String?
    let action: () -> Void

    var body: some View {
        let height = width * 0.313
        Button(action: action) {
            HStack(spacing: height * 0.10) {
                if let icon { Image(icon).resizable().scaledToFit().frame(width: height * 0.44, height: height * 0.44) }
                Text(title).pageTitle(height * 0.38, rim: Color(red: 0.03, green: 0.26, blue: 0.05)).lineLimit(1).minimumScaleFactor(0.5)
            }
            .padding(.horizontal, width * 0.12)
            .frame(width: width, height: height)
            .background { Image("ButtonLeaf").resizable().accessibilityHidden(true) }
            .frame(minHeight: 44)
            .contentShape(Capsule())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(label ?? title)
        .accessibilityIdentifier(identifier)
    }
}

/// Before the level: its best stars, what to do, and what to take along.
struct LevelStartCard: View {
    @ObservedObject var game: GameSession
    let onPlay: (Set<StartHelper>) -> Void
    let onClose: () -> Void
    @State private var chosen: Set<StartHelper> = []
    @State private var note: String?

    private static let headroom: CGFloat = 330
    private var realm: AtlasRealm { .containing(level: game.level) }
    private var master: RealmMaster? { game.masterOfLevel }
    private var cast: [CastScene.Place] { Self.cast(in: realm) }
    /// The fox, with one or two friends of the kingdom, if it has any.
    static func cast(in realm: AtlasRealm) -> [CastScene.Place] {
        let friends = CastMember.friends(of: realm)
        guard !friends.isEmpty else { return [.init(member: .spark, x: 0.5, tall: 0.96)] }
        return [.init(member: .spark, x: 0.5, tall: 0.96)] + (friends.count > 1 ? [.init(member: friends[0], x: 0.17, tall: 0.62, sunk: -0.34), .init(member: friends[1], x: 0.83, tall: 0.62, sunk: -0.34, turned: true)] : [.init(member: friends[0], x: 0.83, tall: 0.66, sunk: -0.30, turned: true)])
    }
    private var bill: Int { chosen.reduce(0) { $0 + $1.cost } }
    private var billed: GameSession.Price { game.price(bill) }

    var body: some View {
        ZStack {
            StoryPalette.night.opacity(0.66).ignoresSafeArea()
            GeometryReader { geometry in
                let total = LevelCardFrame.art.height + Self.headroom + 60
                let unit = max(0.001, min(520 / LevelCardFrame.art.width, (geometry.size.width - 8) / LevelCardFrame.art.width, (geometry.size.height - 16) / total))
                let grid = PageGrid(unit: unit), top = Self.headroom
                ZStack(alignment: .topLeading) {
                    PageHalo(lights: [(point: CGPoint(x: 540, y: 300), reach: 330, tint: StoryPalette.accent(for: realm))], unit: LevelCardFrame.art.width * unit / 1_080).opacity(0.7)
                    if let master {
                        CastView(master.member, base: game.stars(for: game.level) > 0 ? .cheer : .idle, tall: 1.22, sunk: 0.16, arrives: true, room: 0.6)
                            .frame(width: 760 * unit, height: 560 * unit).position(grid.point(710, 148))
                    } else {
                        // Spark in the middle, and whoever lives here at his side.
                        CastView(cast, arrives: true, plenty: 14, room: 0.6).frame(width: 1_060 * unit, height: 460 * unit).position(grid.point(710, 218))
                    }
                    LevelCardFrame(unit: unit).offset(y: top * unit)
                    Text("Level \(game.level)").pageTitle((master == nil ? 96 : 82) * unit).position(grid.point(710, top + (master == nil ? 126 : 104)))
                        .accessibilityAddTraits(.isHeader)
                    if let master {
                        Text("Realm Master \(master.name)").storyLettering(42 * unit, color: StoryPalette.gold).position(grid.point(710, top + 170)).accessibilityIdentifier("levelStart.master")
                    }
                    HStack(spacing: 34 * unit) {
                        ForEach(0..<3, id: \.self) { index in
                            Image(index < game.stars(for: game.level) ? "WinStar" : "WinStarEmpty").resizable().scaledToFit()
                                .frame(width: (index == 1 ? 236 : 194) * unit, height: (index == 1 ? 236 : 194) * unit)
                                .offset(y: (index == 1 ? -16 : 12) * unit)
                        }
                    }
                    .accessibilityElement(children: .ignore).accessibilityLabel("Best: \(game.stars(for: game.level)) of 3 stars")
                    .position(grid.point(710, top + 356))
                    HStack(spacing: 44 * unit) {
                        goal("NodeStar", game.targetScore.formatted(), unit: unit)
                        ForEach(game.objectives) { goal($0.art, "\($0.remaining)", unit: unit) }
                        // An artifact is won here: its landmark stands on the map from now on.
                        if let artifact = game.artifactOfLevel {
                            VStack(spacing: -18 * unit) {
                                QuestPicture(art: artifact.art, isScene: true, side: 150 * unit)
                                Text("Artifact").storyLettering(48 * unit).padding(.top, 12 * unit)
                            }
                        }
                        if let gift = game.giftOfLevel { goal(gift.booster.artName, "Gift ×\(gift.count)", unit: unit, size: 48) }
                    }
                    .accessibilityElement(children: .ignore).accessibilityLabel(game.objectiveSummary + (game.artifactOfLevel.map { " Winning restores the \($0.name)." } ?? "") + (game.giftOfLevel.map { " \(master?.name ?? "") gives \($0.spoken)." } ?? "")).accessibilityIdentifier("levelStart.goals")
                    .position(grid.point(710, top + 590))
                    Text(note ?? (game.stars(for: game.level) == 3 ? game.best(for: game.level).map { "Best \($0.formatted())" } ?? "" : game.starGoalText))
                        .pageLabel(44 * unit).lineLimit(1).minimumScaleFactor(0.7).frame(width: 1_100 * unit)
                        .position(grid.point(710, top + 700)).accessibilityIdentifier("levelStart.stars")
                    if game.canPlantHelpers {
                        // A winning streak is worth the headline: how long it is, and what it brings next.
                        if let streak = game.streakLine {
                            Text(streak).storyLettering(62 * unit, color: StoryPalette.gold).lineLimit(1).minimumScaleFactor(0.7).frame(width: 1_120 * unit).position(grid.point(710, top + 780)).accessibilityIdentifier("levelStart.streak")
                        } else {
                            Text("Select Boosters").pageTitle(78 * unit).position(grid.point(710, top + 780))
                        }
                        HStack(spacing: 48 * unit) { ForEach(StartHelper.allCases) { helper($0, unit: unit) } }
                            .position(grid.point(710, top + 1_010))
                    }
                    LeafButton(title: bill > 0 ? "Play · \(billed.amount.formatted())" : "Play", icon: bill > 0 ? billed.art : nil, width: 860 * unit, identifier: "levelStart.play",
                               label: bill > 0 ? "Play, power gems cost \(billed.amount) \(billed.name)" : "Play level") { onPlay(chosen) }
                        .position(grid.point(710, top + 1_356))
                    AssetCloseButton(label: "Close level card", identifier: "levelStart.close", action: onClose)
                        .position(grid.point(1_296, top + 176))
                }
                .frame(width: LevelCardFrame.art.width * unit, height: total * unit)
                .modifier(PageArrival())
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("level.start")
    }

    private func goal(_ art: String, _ amount: String, unit: CGFloat, size: CGFloat = 64) -> some View {
        VStack(spacing: -18 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 150 * unit, height: 150 * unit).shadow(color: .black.opacity(0.4), radius: 3, y: 2)
            Text(amount).storyLettering(size * unit)
        }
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
            VStack(spacing: 6 * unit) {
                ZStack {
                    Image("BoosterRing").resizable()
                    Image(helper.artName).resizable().scaledToFit().padding(52 * unit)
                }
                .frame(width: 300 * unit, height: 300 * unit)
                .shadow(color: isOn ? StoryPalette.gold : .black.opacity(0.4), radius: isOn ? 14 : 4)
                .overlay(alignment: .bottomTrailing) {
                    Group {
                        if isOn { Image("CollectCheck").resizable().scaledToFit() } else { Text("+").storyLettering(78 * unit).offset(y: -4 * unit) }
                    }
                    .frame(width: 104 * unit, height: 104 * unit)
                    .background { if !isOn { Image("CountBadge").resizable() } }
                }
                .scaleEffect(isOn ? 1.06 : 1)
                HStack(spacing: 6 * unit) {
                    if !isGift { Image("CurrencyCoin").resizable().scaledToFit().frame(width: 58 * unit, height: 58 * unit) }
                    Text(isGift ? "Gift" : helper.cost.formatted()).storyLettering(58 * unit, color: StoryPalette.gold)
                }
            }
            .saturation(affordable ? 1 : 0.2)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(isGift ? "\(helper.title), a gift for your winning streak" : "\(helper.title), \(helper.cost) coins")
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("levelStart.helper.\(helper.rawValue)")
    }
}
