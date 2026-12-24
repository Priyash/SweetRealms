import GameCore
import SwiftUI
import UIKit

/// Where everything on the play screen goes. Pure arithmetic on the safe area, so every
/// iPhone from 16 to 18 Pro Max can be checked in a unit test.
///
/// Three wooden parts share the height with the board: the header, a crossbeam on top of the
/// board, and the ledge that holds the boosters. The board is always square and in the exact
/// middle between header and ledge. The header is as wide as the board, so their edges line up.
struct PlayLayout: Equatable {
    /// Clear of the system's edge gestures.
    static let edge: CGFloat = 14
    /// Apple's smallest comfortable target.
    static let target: CGFloat = 44
    static let headerArt = CGSize(width: 2_304, height: 726)
    static let beamArt = CGSize(width: 2_256, height: 276)
    static let ledgeArt = CGSize(width: 2_304, height: 760)
    /// Boosters shown side by side before the row slides.
    static let boostersAcross = 5

    let width: CGFloat, header: CGFloat, tray: CGFloat, stage: CGFloat, board: CGFloat, beam: CGFloat

    init(size: CGSize) {
        let height = max(1, size.height)
        width = max(1, size.width)
        tray = min(140, max(88, height * 0.145))
        let headerShare = Self.headerArt.height / Self.headerArt.width, beamShare = Self.beamArt.height / Self.beamArt.width
        // Header, two equal gaps that each hold the beam, and the board.
        let tallest = (height - tray - 24) / (1 + headerShare + beamShare * 2)
        board = max(1, min(width - Self.edge * 2, tallest))
        header = board * headerShare
        beam = board * beamShare
        stage = max(1, height - header - tray)
    }

    /// Free height above the board, and the same again below it.
    var gap: CGFloat { (stage - board) / 2 }
    /// Centre of the beam, measured from the top of the board. It rests just above the frame.
    var beamRise: CGFloat { beam / 2 + min(7, (gap - beam) / 2) }
    var boosterCell: CGFloat { min(104, (width - Self.edge) / CGFloat(Self.boostersAcross)) }
    /// The medallion: as large as the ledge allows, never under the touch minimum.
    var medallion: CGFloat { min(88, max(Self.target, min(boosterCell - 6, tray - 26))) }
    /// The boosters stand on the ledge, with their upper half above it.
    var ledgeTop: CGFloat { 4 + medallion * 0.52 }
}

/// The wooden header: the realm's friend in the ring, the level on its plate, the goals on
/// parchment and the moves on the shield. Positions are measured on the 2304 × 726 art.
struct PlayHeader: View {
    @ObservedObject var game: GameSession
    let layout: PlayLayout
    let realm: AtlasRealm
    let mood: CompanionEmotion
    let moment: Int
    let onHint: () -> Void

    private static let ink = Color(red: 0.36, green: 0.09, blue: 0.16)

    var body: some View {
        let unit = layout.board / PlayLayout.headerArt.width, grid = PageGrid(unit: unit)
        ZStack(alignment: .topLeading) {
            Image("PlayHeader").resizable().shadow(color: .black.opacity(0.4), radius: 7, y: 5).accessibilityHidden(true)
            movesLeft(unit).position(grid.point(2_026, 334))
            Text("Level \(game.level)")
                .storyLettering(108 * unit).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                .frame(width: 640 * unit)
                .position(grid.point(1_163, 138))
            goals(unit)
                .frame(width: 1_130 * unit, height: 340 * unit)
                .position(grid.point(1_190, 432))
            portrait(unit).position(grid.point(309, 312))
        }
        .frame(width: layout.board, height: layout.header)
        .accessibilityElement(children: .contain)
    }

    /// The one number a player checks without looking away from the board.
    private func movesLeft(_ unit: CGFloat) -> some View {
        let isShort = game.moves <= 5 && game.status == .playing
        return VStack(spacing: -16 * unit) {
            Text("Moves").font(StoryFont.title(88 * unit)).foregroundStyle(Self.ink)
            Text("\(game.moves)")
                .font(StoryFont.title(224 * unit))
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

    /// The realm's friend looks out of the ring; asking it shows a move.
    private func portrait(_ unit: CGFloat) -> some View {
        Button(action: onHint) {
            CompanionView(character: .forRealm(realm), mood: mood, moment: moment, canSleep: false)
                .frame(width: 540 * unit, height: 560 * unit)
                .allowsHitTesting(false)
                .mask(alignment: .bottom) {
                    // Ears and wings may leave the ring at the top, never the feet at the bottom.
                    UnevenRoundedRectangle(cornerRadii: RectangleCornerRadii(bottomLeading: 270 * unit, bottomTrailing: 270 * unit)).frame(width: 540 * unit, height: 560 * unit)
                }
                .overlay(alignment: .bottomTrailing) {
                    Image("BoosterWand").resizable().scaledToFit().padding(20 * unit)
                        .background { Image("CountBadge").resizable() }
                        .frame(width: 172 * unit, height: 172 * unit)
                        .offset(x: 0, y: 40 * unit)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Show a move hint")
        .accessibilityHint("\(CompanionCharacter.forRealm(realm).name) points out a move.")
        .accessibilityIdentifier("game.hint")
    }

    private func goals(_ unit: CGFloat) -> some View {
        HStack(spacing: 24 * unit) {
            goal("NodeStar", left: max(0, game.targetScore - game.score), label: "\(max(0, game.targetScore - game.score)) points to go", unit: unit)
            ForEach(game.objectives) { objective in
                goal(objective.art, left: objective.remaining, label: "\(objective.remaining) \(objective.name) to go", unit: unit)
            }
        }
    }

    private func goal(_ art: String, left: Int, label: String, unit: CGFloat) -> some View {
        VStack(spacing: -24 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 208 * unit, height: 208 * unit).shadow(color: .black.opacity(0.45), radius: 3, y: 2)
            ZStack {
                if left == 0 {
                    Image("CollectCheck").resizable().scaledToFit().frame(width: 108 * unit, height: 108 * unit).transition(AnyTransition.scale.combined(with: .opacity))
                } else {
                    Text(left >= 10_000 ? "\(left / 1_000)k" : "\(left)").font(StoryFont.title(112 * unit)).foregroundStyle(Self.ink).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                        .contentTransition(.numericText(countsDown: true))
                }
            }
            .frame(height: 132 * unit)
        }
        .frame(maxWidth: 290 * unit)
        .opacity(left == 0 ? 0.85 : 1)
        .animation(.spring(response: 0.35, dampingFraction: 0.5), value: left)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }
}

/// The timber on top of the board: score and stars, the Surge charge, and the menu.
/// Secondary information, so it stays small and dark. Measured on the 2256 × 276 art.
struct PlayBeam: View {
    @ObservedObject var game: GameSession
    let layout: PlayLayout
    /// Grows while a rare reward is on screen.
    let isCelebrating: Bool
    let onPause: () -> Void

    var body: some View {
        let unit = layout.board / PlayLayout.beamArt.width, grid = PageGrid(unit: unit)
        ZStack(alignment: .topLeading) {
            Image("PlayBeam").resizable().shadow(color: .black.opacity(0.4), radius: 5, y: 4).accessibilityHidden(true)
            score(unit).frame(width: 752 * unit, height: 164 * unit).position(grid.point(490, 138))
            surge(unit).frame(width: 850 * unit, height: 164 * unit).position(grid.point(1_395, 138))
            Button(action: onPause) {
                Image("ButtonGear").resizable().scaledToFit().frame(width: 210 * unit, height: 210 * unit)
                    .frame(minWidth: PlayLayout.target, minHeight: PlayLayout.target)
                    .contentShape(Rectangle())
            }
            .buttonStyle(StoryPressStyle())
            .accessibilityLabel("Open game menu")
            .accessibilityIdentifier("game.menu.open")
            .position(grid.point(2_061, 138))
        }
        .frame(width: layout.board, height: layout.beam)
        .accessibilityElement(children: .contain)
    }

    private func bar(_ share: Double, colors: [Color], unit: CGFloat) -> some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(StoryPalette.night.opacity(0.9))
                Capsule().fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(geometry.size.height, geometry.size.width * min(1, max(0, share))))
                    .animation(.spring(response: 0.5, dampingFraction: 0.75), value: share)
            }
        }
    }

    private func score(_ unit: CGFloat) -> some View {
        HStack(spacing: 14 * unit) {
            VStack(alignment: .leading, spacing: 4 * unit) {
                Text("\(game.score)")
                    .font(StoryFont.title(88 * unit)).monospacedDigit().foregroundStyle(.white.opacity(0.95))
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
                    .animation(.easeOut(duration: 0.3), value: game.score)
                    .frame(height: 92 * unit)
                bar(Double(game.score) / Double(max(1, game.targetScore)), colors: [Color(red: 1, green: 0.62, blue: 0.18), Color(red: 1, green: 0.90, blue: 0.48)], unit: unit)
                    .frame(height: 34 * unit)
            }
            HStack(spacing: 0) {
                ForEach(0..<3, id: \.self) { index in
                    let isLit = index < game.projectedStars
                    Image(isLit ? "WinStar" : "WinStarEmpty").resizable().scaledToFit()
                        .frame(width: 116 * unit, height: 116 * unit)
                        .scaleEffect(isLit ? 1.05 : 0.86)
                        .animation(.spring(response: 0.4, dampingFraction: 0.45), value: game.projectedStars)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Score \(game.score) of \(game.targetScore). \(game.projectedStars) stars at this pace.")
    }

    /// Prismatic Surge charge, or the Overdrive multiplier while it lasts.
    private func surge(_ unit: CGFloat) -> some View {
        let overdrive = game.engine.overdriveMovesRemaining > 0
        let share = overdrive ? Double(game.engine.overdriveMovesRemaining) / Double(RareMatchRules.overdriveDuration) : Double(game.surgeProgress)
        return HStack(spacing: 14 * unit) {
            Image(overdrive ? "HeartlightOverdrive" : "PrismaticSurge")
                .resizable().scaledToFit().frame(width: 196 * unit, height: 196 * unit)
                .scaleEffect(isCelebrating ? 1.12 : 1)
                .animation(.spring(response: 0.35, dampingFraction: 0.5), value: isCelebrating)
            bar(share, colors: overdrive
                ? [Color(red: 1, green: 0.42, blue: 0.70), Color(red: 1, green: 0.84, blue: 0.38)]
                : [Color(red: 0.98, green: 0.36, blue: 0.62), Color(red: 1, green: 0.80, blue: 0.32), Color(red: 0.36, green: 0.90, blue: 0.62), Color(red: 0.38, green: 0.70, blue: 1)], unit: unit)
                .frame(height: 70 * unit)
            if overdrive {
                Text("×\(game.engine.overdriveMultiplier)").storyLettering(112 * unit, color: StoryPalette.gold).monospacedDigit()
            }
        }
        .padding(.trailing, 20 * unit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(overdrive
            ? "Heartlight Overdrive, score times \(game.engine.overdriveMultiplier), \(game.engine.overdriveMovesRemaining) moves left"
            : "Prismatic Surge \(Int(game.surgeProgress * 100)) percent charged")
        .accessibilityIdentifier("game.surge")
    }
}

/// Boosters in one even row, standing on the wooden ledge above the Home Indicator.
struct BoosterTray: View {
    @ObservedObject var game: GameSession
    let layout: PlayLayout
    let onUse: (Booster) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 0) {
                ForEach(Booster.allCases) { booster in
                    button(booster).frame(width: layout.boosterCell)
                }
            }
            .padding(.horizontal, PlayLayout.edge / 2)
            .padding(.top, 4)
            .frame(height: layout.tray, alignment: .top)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .mask {
            // The row fades where it runs on, which shows there is more to slide to.
            HStack(spacing: 0) { Rectangle(); LinearGradient(colors: [.black, .black.opacity(0.2)], startPoint: .leading, endPoint: .trailing).frame(width: 12) }
        }
        .frame(width: layout.width, height: layout.tray)
        .background(alignment: .top) {
            // The ledge runs on under the Home Indicator; the boosters do not.
            Image("PlayLedge").resizable()
                .frame(width: layout.width * 1.02, height: layout.width * 1.02 * PlayLayout.ledgeArt.height / PlayLayout.ledgeArt.width)
                .shadow(color: .black.opacity(0.45), radius: 9, y: -2)
                .offset(y: layout.ledgeTop)
                .accessibilityHidden(true)
        }
        .overlay(alignment: .top) {
            if let booster = game.selectedBooster, booster.needsTarget {
                Text("\(booster.detail) Pick a jewel.")
                    .storyLettering(13, color: StoryPalette.gold)
                    .padding(.horizontal, 14).frame(height: 30)
                    .background(Capsule().fill(StoryPalette.plum).overlay(Capsule().stroke(StoryPalette.gold, lineWidth: 1.5)))
                    .offset(y: -34)
                    .transition(.scale.combined(with: .opacity))
                    .allowsHitTesting(false)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: game.selectedBooster)
    }

    private func button(_ booster: Booster) -> some View {
        let selected = booster == game.selectedBooster, owned = game.stock(of: booster), side = layout.medallion
        return Button {
            GameHaptics.impact(.light)
            onUse(booster)
        } label: {
            VStack(spacing: 3) {
                ZStack {
                    if selected {
                        Circle().stroke(StoryPalette.gold, lineWidth: 4)
                            .shadow(color: StoryPalette.gold, radius: 9)
                            .shadow(color: Color(red: 1, green: 0.55, blue: 0.85), radius: 16)
                    }
                    Image("BoosterRing").resizable()
                    Image(booster.artName).resizable().scaledToFit().padding(side * 0.17).shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                }
                .saturation(game.canUse(booster) ? 1 : 0.35)
                .frame(width: side, height: side)
                .shadow(color: .black.opacity(0.45), radius: 5, y: 5)
                .overlay(alignment: .bottomTrailing) {
                    if owned > 0 {
                        Text("\(owned)").storyLettering(owned > 9 ? 12 : 14).monospacedDigit()
                            .frame(width: 27, height: 27).background { Image("CountBadge").resizable() }.offset(x: 3, y: 3)
                    } else {
                        Image("ButtonPlus").resizable().frame(width: 27, height: 27).offset(x: 3, y: 3)
                    }
                }
                // What a tap will cost is always in sight when none are left.
                HStack(spacing: 2) {
                    if owned == 0 {
                        Image("CurrencyCoin").resizable().scaledToFit().frame(width: 12, height: 12)
                        Text("\(booster.cost)").font(StoryFont.label(12)).monospacedDigit().foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.8), radius: 1, y: 1)
                    }
                }
                .frame(height: 13)
            }
            .scaleEffect(selected ? 1.06 : 1)
            .frame(minWidth: PlayLayout.target, minHeight: PlayLayout.target)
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
