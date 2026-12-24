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

/// The realm's friend on the left, the level and its goals on parchment in the middle, moves on
/// the shield at the right. Nothing else: lives and coins belong to Home. Positions are measured
/// on the 2304 × 690 art.
struct LevelHUD: View {
    @ObservedObject var game: GameSession
    let realm: AtlasRealm
    let mood: CompanionEmotion
    let moment: Int
    let onHint: () -> Void

    static let art = CGSize(width: 2_304, height: 690)
    private static let ink = Color(red: 0.36, green: 0.09, blue: 0.16)

    var body: some View {
        GeometryReader { geometry in
            let unit = geometry.size.width / Self.art.width, grid = PageGrid(unit: unit)
            ZStack(alignment: .topLeading) {
                Image("LevelHUD").resizable().shadow(color: .black.opacity(0.4), radius: 7, y: 5).accessibilityHidden(true)
                movesLeft(unit).position(grid.point(2_026, 312))
                Text("Level \(game.level)")
                    .storyLettering(108 * unit).lineLimit(1).minimumScaleFactor(0.6)
                    .frame(width: 640 * unit)
                    .position(grid.point(1_163, 112))
                goals(unit)
                    .frame(width: 1_180 * unit, height: 340 * unit)
                    .position(grid.point(1_186, 402))
                starRow(unit).position(grid.point(1_186, 634))
                portrait(unit).position(grid.point(309, 296))
            }
        }
        .aspectRatio(Self.art.width / Self.art.height, contentMode: .fit)
        .accessibilityElement(children: .contain)
    }

    private func movesLeft(_ unit: CGFloat) -> some View {
        let isShort = game.moves <= 5 && game.status == .playing
        return VStack(spacing: -26 * unit) {
            Text("Moves").font(StoryFont.title(92 * unit)).foregroundStyle(Self.ink)
            Text("\(game.moves)")
                .font(StoryFont.title(226 * unit))
                .foregroundStyle(isShort ? Color(red: 0.86, green: 0.10, blue: 0.16) : Self.ink)
                .monospacedDigit()
                .contentTransition(.numericText(countsDown: true))
                .scaleEffect(isShort ? 1.10 : 1)
                .animation(.spring(response: 0.3, dampingFraction: 0.5), value: game.moves)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(game.moves) MOVES")
        .accessibilityIdentifier("game.moves")
    }

    private func starRow(_ unit: CGFloat) -> some View {
        HStack(spacing: 4 * unit) {
            ForEach(0..<3, id: \.self) { index in
                let isLit = index < game.projectedStars
                Image(isLit ? "WinStar" : "WinStarEmpty").resizable().scaledToFit()
                    .frame(width: 104 * unit, height: 104 * unit)
                    .scaleEffect(isLit ? 1.08 : 0.88)
                    .animation(.spring(response: 0.4, dampingFraction: 0.45), value: game.projectedStars)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(game.projectedStars) stars at this score")
    }

    /// The realm's friend looks out of the ring; asking it shows a move.
    private func portrait(_ unit: CGFloat) -> some View {
        Button(action: onHint) {
            CompanionView(character: .forRealm(realm), mood: mood, moment: moment, canSleep: false)
                .frame(width: 580 * unit, height: 600 * unit)
                .allowsHitTesting(false)
                .mask(alignment: .bottom) {
                    // Ears and wings may leave the ring at the top, never the feet at the bottom.
                    UnevenRoundedRectangle(cornerRadii: RectangleCornerRadii(bottomLeading: 266 * unit, bottomTrailing: 266 * unit)).frame(width: 532 * unit, height: 600 * unit)
                }
                .overlay(alignment: .bottomTrailing) {
                    Image("BoosterWand").resizable().scaledToFit().padding(20 * unit)
                        .background { Image("CountBadge").resizable() }
                        .frame(width: 178 * unit, height: 178 * unit)
                        .offset(x: -6 * unit, y: 20 * unit)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Show a move hint")
        .accessibilityHint("\(CompanionCharacter.forRealm(realm).name) points out a move.")
        .accessibilityIdentifier("game.hint")
    }

    private func goals(_ unit: CGFloat) -> some View {
        HStack(spacing: 34 * unit) {
            goal("NodeStar", left: max(0, game.targetScore - game.score), label: "\(max(0, game.targetScore - game.score)) points to go", unit: unit)
            ForEach(game.objectives) { objective in
                goal(objective.art, left: objective.remaining, label: "\(objective.remaining) \(objective.name) to go", unit: unit)
            }
        }
    }

    private func goal(_ art: String, left: Int, label: String, unit: CGFloat) -> some View {
        VStack(spacing: -30 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 212 * unit, height: 212 * unit).shadow(color: .black.opacity(0.45), radius: 3, y: 2)
            if left == 0 {
                Image("CollectCheck").resizable().scaledToFit().frame(width: 104 * unit, height: 104 * unit).transition(AnyTransition.scale.combined(with: .opacity))
            } else {
                Text(left >= 10_000 ? "\(left / 1_000)k" : "\(left)").font(StoryFont.title(112 * unit)).foregroundStyle(Self.ink).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                    .contentTransition(.numericText(countsDown: true))
            }
        }
        .frame(maxWidth: 300 * unit)
        .animation(.spring(response: 0.35, dampingFraction: 0.5), value: left)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }
}

/// The menu gear and the round boosters under the board, each with its count at the lower right.
struct BoosterRail: View {
    @ObservedObject var game: GameSession
    let onUse: (Booster) -> Void
    let onPause: () -> Void

    var body: some View {
        GeometryReader { geometry in
            let side = min(76, (geometry.size.width - 62) / 5)
            HStack(spacing: 6) {
                Button(action: onPause) {
                    Image("ButtonGear").resizable().scaledToFit().frame(width: 54, height: 54)
                        .shadow(color: .black.opacity(0.4), radius: 4, y: 3)
                        .contentShape(Rectangle())
                }
                .buttonStyle(StoryPressStyle())
                .accessibilityLabel("Open game menu")
                .accessibilityIdentifier("game.menu.open")
                ScrollView(.horizontal) {
                    HStack(spacing: 0) { ForEach(Booster.allCases) { button($0, side: side) } }.padding(.vertical, 8)
                }
                .scrollIndicators(.hidden)
                .mask {
                    // The row fades where it runs on, which shows there is more to slide to.
                    HStack(spacing: 0) { Rectangle(); LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing).frame(width: 14) }
                }
            }
        }
        .frame(height: 84)
        .overlay(alignment: .top) {
            if let booster = game.selectedBooster, booster.needsTarget {
                Text("\(booster.detail) Pick a jewel.")
                    .storyLettering(13, color: StoryPalette.gold)
                    .padding(.horizontal, 14).frame(height: 28)
                    .background(Capsule().fill(StoryPalette.plum).overlay(Capsule().stroke(StoryPalette.gold, lineWidth: 1.5)))
                    .offset(y: -20)
                    .transition(.scale.combined(with: .opacity))
                    .allowsHitTesting(false)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: game.selectedBooster)
    }

    private func button(_ booster: Booster, side: CGFloat) -> some View {
        let selected = booster == game.selectedBooster, owned = game.stock(of: booster)
        return Button { onUse(booster) } label: {
            ZStack {
                Image("BoosterRing").resizable()
                Image(booster.artName).resizable().scaledToFit().padding(side * 0.17).shadow(color: .black.opacity(0.4), radius: 3, y: 2)
            }
            .saturation(game.canUse(booster) ? 1 : 0.25)
            .frame(width: side - 4, height: side - 4)
            .shadow(color: selected ? StoryPalette.gold : .black.opacity(0.35), radius: selected ? 13 : 4, y: selected ? 0 : 3)
            .overlay(alignment: .bottomTrailing) {
                if owned > 0 {
                    Text("\(owned)").storyLettering(owned > 9 ? 12 : 14.5).frame(width: 26, height: 26).background { Image("CountBadge").resizable() }.offset(x: 2, y: 5)
                } else {
                    HStack(spacing: 1) {
                        Image("CurrencyCoin").resizable().scaledToFit().frame(width: 12, height: 12)
                        Text("\(booster.cost)").storyLettering(11)
                    }
                    .padding(.horizontal, 5).frame(height: 18)
                    .background(Capsule().fill(StoryPalette.plum).overlay(Capsule().stroke(StoryPalette.gold, lineWidth: 1.5)))
                    .offset(x: 1, y: 6)
                }
            }
            .scaleEffect(selected ? 1.10 : 1)
            .frame(width: side)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: selected)
        .accessibilityLabel("\(booster.title) booster")
        .accessibilityValue(owned > 0 ? "\(owned) owned" : "\(booster.cost) coins")
        .accessibilityHint(booster.needsTarget ? "\(booster.detail) Then choose a jewel on the board." : booster.detail)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("booster.\(booster.rawValue)")
    }
}

/// Before the level: its best stars, what to do, and what to take along.
struct LevelStartCard: View {
    @ObservedObject var game: GameSession
    let onPlay: (Set<StartHelper>) -> Void
    let onClose: () -> Void
    @State private var chosen: Set<StartHelper> = []

    private static let headroom: CGFloat = 330
    private var realm: AtlasRealm { .containing(level: game.level) }
    private var bill: Int { chosen.reduce(0) { $0 + $1.cost } }

    var body: some View {
        ZStack {
            StoryPalette.night.opacity(0.66).ignoresSafeArea()
            GeometryReader { geometry in
                let total = LevelCardFrame.art.height + Self.headroom + 60
                let unit = min(520 / LevelCardFrame.art.width, (geometry.size.width - 8) / LevelCardFrame.art.width, (geometry.size.height - 16) / total)
                let grid = PageGrid(unit: unit), top = Self.headroom
                ZStack(alignment: .topLeading) {
                    PageHalo(lights: [(point: CGPoint(x: 540, y: 300), reach: 330, tint: StoryPalette.accent(for: realm))], unit: LevelCardFrame.art.width * unit / 1_080).opacity(0.7)
                    CompanionView(character: .forRealm(realm), mood: .happy)
                        .frame(width: 520 * unit, height: 450 * unit).position(grid.point(710, 232))
                    LevelCardFrame(unit: unit).offset(y: top * unit)
                    Text("Level \(game.level)").pageTitle(96 * unit).position(grid.point(710, top + 126))
                        .accessibilityAddTraits(.isHeader)
                    HStack(spacing: 10 * unit) {
                        ForEach(0..<3, id: \.self) { index in
                            Image(index < game.stars(for: game.level) ? "WinStar" : "WinStarEmpty").resizable().scaledToFit()
                                .frame(width: (index == 1 ? 290 : 236) * unit, height: (index == 1 ? 290 : 236) * unit)
                                .offset(y: (index == 1 ? -16 : 12) * unit)
                        }
                    }
                    .accessibilityElement(children: .ignore).accessibilityLabel("Best: \(game.stars(for: game.level)) of 3 stars")
                    .position(grid.point(710, top + 356))
                    HStack(spacing: 44 * unit) {
                        goal("NodeStar", game.targetScore.formatted(), unit: unit)
                        ForEach(game.objectives) { goal($0.art, "\($0.remaining)", unit: unit) }
                    }
                    .accessibilityElement(children: .ignore).accessibilityLabel(game.objectiveSummary).accessibilityIdentifier("levelStart.goals")
                    .position(grid.point(710, top + 590))
                    if game.canPlantHelpers {
                        Text("Select Boosters").pageTitle(78 * unit).position(grid.point(710, top + 780))
                        HStack(spacing: 48 * unit) { ForEach(StartHelper.allCases) { helper($0, unit: unit) } }
                            .position(grid.point(710, top + 1_010))
                    }
                    LeafButton(title: bill > 0 ? "Play · \(bill)" : "Play", icon: bill > 0 ? "CurrencyCoin" : nil, width: 860 * unit, identifier: "levelStart.play",
                               label: bill > 0 ? "Play, boosters cost \(bill) coins" : "Play level") { onPlay(chosen) }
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

    private func goal(_ art: String, _ amount: String, unit: CGFloat) -> some View {
        VStack(spacing: -18 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 150 * unit, height: 150 * unit).shadow(color: .black.opacity(0.4), radius: 3, y: 2)
            Text(amount).storyLettering(64 * unit)
        }
    }

    private func helper(_ helper: StartHelper, unit: CGFloat) -> some View {
        let isOn = chosen.contains(helper), affordable = isOn || game.coins >= bill + helper.cost
        return Button {
            guard affordable else { return }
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
                    Image("CurrencyCoin").resizable().scaledToFit().frame(width: 58 * unit, height: 58 * unit)
                    Text("\(helper.cost)").storyLettering(58 * unit, color: StoryPalette.gold)
                }
            }
            .saturation(affordable ? 1 : 0.2)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("\(helper.title), \(helper.cost) coins")
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("levelStart.helper.\(helper.rawValue)")
    }
}
