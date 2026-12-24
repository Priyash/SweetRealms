import GameCore
import SwiftUI
import UIKit

/// Where everything on the play screen goes. Pure arithmetic on the safe area, so every
/// iPhone from 16 to 18 Pro Max can be checked in a unit test.
///
/// Header, board and dock share the height, with the board in the exact middle between the
/// other two. The dock holds the menu and all nine boosters in two rows; none is ever hidden.
struct PlayLayout: Equatable {
    /// The header painting's own grid; the file may be any size.
    static let headerArt = CGSize(width: 2_304, height: 735)
    static let dockColumns = 5, dockRows = 2
    /// Room for the Surge meter above the board, and the same below it.
    static let smallestGap: CGFloat = 26

    let width: CGFloat, header: CGFloat, tray: CGFloat, stage: CGFloat
    /// Side of the square that holds the board, its outline and the glow around it.
    let board: CGFloat
    /// One place in the dock, and the round button in it: never under the touch minimum.
    let boosterCell: CGFloat, medallion: CGFloat

    init(size: CGSize) {
        let height = max(1, size.height), rows = CGFloat(Self.dockRows), below: CGFloat = 10
        width = max(1, size.width)
        header = min(height * 0.17, (width - 10) * Self.headerArt.height / Self.headerArt.width)
        boosterCell = min(104, (width - GameTheme.edge * 2) / CGFloat(Self.dockColumns))
        let left = height - header - (width - 8) - Self.smallestGap * 2
        tray = min((boosterCell - 7 + below) * rows, max((GameTheme.target + below) * rows, left))
        medallion = max(GameTheme.target, tray / rows - below)
        stage = max(1, height - header - tray)
        board = max(1, min(width - 8, stage - 12))
    }

    var headerWidth: CGFloat { header * Self.headerArt.width / Self.headerArt.height }
    /// Free height above the board, and the same again below it.
    var gap: CGFloat { (stage - board) / 2 }
    /// The board in the safe area, from its top left.
    var boardFrame: CGRect { CGRect(x: (width - board) / 2, y: header + gap, width: board, height: board) }
}

/// Cream and gold: the realm's friend in the ring, the level on its plate, the goals, and the
/// moves on the shield. Positions are measured on the 2304 × 735 art.
struct PlayHeader: View {
    @ObservedObject var game: GameSession
    let layout: PlayLayout
    let realm: AtlasRealm
    let mood: CompanionEmotion
    let moment: Int
    let onHint: () -> Void

    var body: some View {
        let unit = layout.header / PlayLayout.headerArt.height, grid = PageGrid(unit: unit)
        ZStack(alignment: .topLeading) {
            ZStack(alignment: .topLeading) {
                GameArt.bouquet.image.resizable().scaledToFit().frame(width: 620 * unit, height: 465 * unit).position(grid.point(190, 104))
                GameArt.header.image.resizable().themeShadow(GameTheme.panelShadow)
            }
            .flattened(margin: 44)
            .shine(over: .header, every: 9)
            .accessibilityHidden(true)
            movesLeft(unit).position(grid.point(2_071, 366))
            Text("Level \(game.level)")
                .font(StoryFont.display(138 * unit)).foregroundStyle(.white).shadow(color: GameTheme.plum, radius: 0, y: 6 * unit).shadow(color: GameTheme.night.opacity(0.6), radius: 8 * unit, y: 8 * unit).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                .frame(width: 720 * unit)
                .position(grid.point(1_187, 134))
            goals(unit)
                .frame(width: 1_130 * unit, height: 340 * unit)
                .position(grid.point(1_214, 428))
            stars(unit).position(grid.point(1_214, 672))
            portrait(unit).position(grid.point(322, 376))
        }
        .frame(width: layout.headerWidth, height: layout.header)
        .accessibilityElement(children: .contain)
    }

    /// The one number a player checks without looking away from the board.
    private func movesLeft(_ unit: CGFloat) -> some View {
        let isShort = game.moves <= 5 && game.status == .playing
        return VStack(spacing: -44 * unit) {
            Text("Moves").font(GameTheme.label(106 * unit)).foregroundStyle(GameTheme.ink)
            Text("\(game.moves)")
                .font(GameTheme.figures(262 * unit))
                .foregroundStyle(isShort ? GameTheme.alarm : GameTheme.ink)
                .monospacedDigit()
                .contentTransition(.numericText(countsDown: true))
                .scaleEffect(isShort ? 1.08 : 1)
                .animation(GameTheme.count, value: game.moves)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(game.moves) MOVES")
        .accessibilityIdentifier("game.moves")
    }

    /// The realm's friend looks out of the ring; asking it shows a move.
    private func portrait(_ unit: CGFloat) -> some View {
        Button(action: onHint) {
            CompanionView(character: .forRealm(realm), mood: mood, moment: moment, canSleep: false, frameRate: PowerSaving.backdropFrameRate)
                .frame(width: 580 * unit, height: 600 * unit)
                .allowsHitTesting(false)
                .mask(alignment: .bottom) {
                    // Ears and wings may leave the ring at the top, never the feet at the bottom.
                    UnevenRoundedRectangle(cornerRadii: RectangleCornerRadii(bottomLeading: 276 * unit, bottomTrailing: 276 * unit)).frame(width: 580 * unit, height: 600 * unit)
                }
                .overlay(alignment: .bottomTrailing) {
                    GameArt.hint.image.resizable().scaledToFit().padding(22 * unit)
                        .background { GameArt.countBadge.image.resizable() }
                        .frame(width: 170 * unit, height: 170 * unit)
                        .offset(x: 18 * unit, y: 44 * unit)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Show a move hint")
        .accessibilityHint("\(CompanionCharacter.forRealm(realm).name) points out a move.")
        .accessibilityIdentifier("game.hint")
    }

    private func goals(_ unit: CGFloat) -> some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            goal("NodeStar", left: max(0, game.targetScore - game.score), label: "\(max(0, game.targetScore - game.score)) points to go", unit: unit)
            Spacer(minLength: 0)
            ForEach(game.objectives) { objective in
                goal(objective.art, left: objective.remaining, label: "\(objective.remaining) \(objective.name) to go", unit: unit)
                Spacer(minLength: 0)
            }
        }
    }

    private func goal(_ art: String, left: Int, label: String, unit: CGFloat) -> some View {
        VStack(spacing: -6 * unit) {
            Image(art).resizable().scaledToFit().frame(width: 214 * unit, height: 214 * unit).themeShadow(GameTheme.badgeShadow).flattened(margin: 8)
            ZStack {
                if left == 0 {
                    GameArt.check.image.resizable().scaledToFit().frame(width: 106 * unit, height: 106 * unit).transition(AnyTransition.scale.combined(with: .opacity))
                } else {
                    Text(left >= 10_000 ? "\(left / 1_000)k" : "\(left)")
                        .font(GameTheme.figures(128 * unit)).monospacedDigit().foregroundStyle(GameTheme.ink).lineLimit(1).fixedSize()
                        .contentTransition(.numericText(countsDown: true))
                }
            }
            .frame(height: 122 * unit)
        }
        .animation(GameTheme.count, value: left)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    /// Stars at this pace, set into the lower rim.
    private func stars(_ unit: CGFloat) -> some View {
        HStack(spacing: 2 * unit) {
            ForEach(0..<3, id: \.self) { index in
                let isLit = index < game.projectedStars
                (isLit ? GameArt.star : GameArt.starEmpty).image.resizable().scaledToFit()
                    .frame(width: 128 * unit, height: 128 * unit)
                    .themeShadow(GameTheme.badgeShadow)
                    .flattened(margin: 8)
                    .scaleEffect(isLit ? 1.06 : 0.84)
                    .animation(.spring(response: 0.4, dampingFraction: 0.45), value: game.projectedStars)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Score \(game.score) of \(game.targetScore). \(game.projectedStars) stars at this pace.")
    }
}

/// Prismatic Surge charge, or the Overdrive multiplier while it lasts. Slim, so the picture
/// between header and board stays open.
struct SurgeMeter: View {
    @ObservedObject var game: GameSession
    /// True while a rare reward is on screen.
    let isCelebrating: Bool

    var body: some View {
        let overdrive = game.engine.overdriveMovesRemaining > 0
        let share = overdrive ? Double(game.engine.overdriveMovesRemaining) / Double(RareMatchRules.overdriveDuration) : game.surgeProgress
        HStack(spacing: -6) {
            (overdrive ? GameArt.overdrive : GameArt.surge).image.resizable().scaledToFit().frame(width: 32, height: 32)
                .themeShadow(GameTheme.badgeShadow)
                .flattened(margin: 8)
                .scaleEffect(isCelebrating ? 1.2 : 1)
                .animation(GameTheme.count, value: isCelebrating)
                .zIndex(1)
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(GameTheme.night.opacity(0.80))
                    Capsule()
                        .fill(LinearGradient(colors: overdrive ? GameTheme.overdrive : GameTheme.surge, startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(12, geometry.size.width * min(1, max(0, share))))
                        .padding(2.5)
                        .animation(.spring(response: 0.6, dampingFraction: 0.72), value: share)
                    Capsule().stroke(GameTheme.gold, lineWidth: 1.8)
                }
            }
            .frame(height: 15)
            if overdrive { Text("×\(game.engine.overdriveMultiplier)").inked(22).monospacedDigit().flattened(margin: 4).padding(.leading, 12) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(overdrive
            ? "Heartlight Overdrive, score times \(game.engine.overdriveMultiplier), \(game.engine.overdriveMovesRemaining) moves left"
            : "Prismatic Surge \(Int(game.surgeProgress * 100)) percent charged")
        .accessibilityIdentifier("game.surge")
    }
}

/// The menu and all nine boosters, two rows of five above the Home Indicator.
struct BoosterTray: View {
    @ObservedObject var game: GameSession
    let layout: PlayLayout
    let onUse: (Booster) -> Void
    let onPause: () -> Void

    var body: some View {
        let first = PlayLayout.dockColumns - 1
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                menu.frame(width: layout.boosterCell)
                ForEach(Booster.allCases.prefix(first)) { button($0).frame(width: layout.boosterCell) }
            }
            .frame(maxHeight: .infinity)
            HStack(spacing: 0) {
                ForEach(Booster.allCases.dropFirst(first)) { button($0).frame(width: layout.boosterCell) }
            }
            .frame(maxHeight: .infinity)
        }
        .frame(width: layout.width, height: layout.tray)
        .overlay(alignment: .top) {
            if let booster = game.selectedBooster, booster.needsTarget {
                Text("\(booster.detail) Pick a jewel.")
                    .font(GameTheme.label(16)).foregroundStyle(GameTheme.cream)
                    .padding(.horizontal, 16).frame(height: 32)
                    .background(Capsule().fill(GameTheme.plum.opacity(0.92)).overlay(Capsule().stroke(GameTheme.gold, lineWidth: 1.5)))
                    .offset(y: -30)
                    .transition(.scale.combined(with: .opacity))
                    .allowsHitTesting(false)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: game.selectedBooster)
    }

    private var menu: some View {
        Button(action: onPause) {
            GameArt.menu.image.resizable().scaledToFit().frame(width: layout.medallion, height: layout.medallion)
                .themeShadow(GameTheme.panelShadow)
                .flattened()
                .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Open game menu")
        .accessibilityIdentifier("game.menu.open")
    }

    private func button(_ booster: Booster) -> some View {
        let selected = booster == game.selectedBooster, owned = game.stock(of: booster), side = layout.medallion, badge = side * 0.36
        return Button {
            GameHaptics.impact(.light)
            onUse(booster)
        } label: {
            ZStack {
                if selected {
                    Circle().stroke(GameTheme.gold, lineWidth: 4)
                        .shadow(color: GameTheme.gold, radius: 10)
                        .shadow(color: Color(red: 1, green: 0.55, blue: 0.85), radius: 18)
                }
                GameArt.boosterDisc.image.resizable()
                Image(booster.artName).resizable().scaledToFit().padding(side * 0.155).shadow(color: GameTheme.night.opacity(0.55), radius: 4, y: 3)
            }
            .saturation(game.canUse(booster) ? 1 : 0.35)
            .frame(width: side, height: side)
            .themeShadow(GameTheme.panelShadow)
            .overlay(alignment: .bottomTrailing) {
                if owned > 0 {
                    Text("\(owned)").font(GameTheme.figures(badge * (owned > 9 ? 0.52 : 0.70))).foregroundStyle(.white).shadow(color: GameTheme.ink.opacity(0.7), radius: 1, y: 1).monospacedDigit()
                        .frame(width: badge, height: badge).background { GameArt.countBadge.image.resizable() }.offset(x: 4, y: 3)
                } else {
                    GameArt.addBadge.image.resizable().frame(width: badge, height: badge).offset(x: 4, y: 3)
                }
            }
            // What a tap will cost is always in sight when none are left.
            .overlay(alignment: .bottomLeading) {
                if owned == 0 {
                    HStack(spacing: 2) {
                        GameArt.coin.image.resizable().scaledToFit().frame(width: 13, height: 13)
                        Text("\(booster.cost)").font(GameTheme.figures(13)).monospacedDigit().foregroundStyle(.white)
                    }
                    .padding(.horizontal, 6).frame(height: 19)
                    .background(Capsule().fill(GameTheme.plum.opacity(0.94)).overlay(Capsule().stroke(GameTheme.gold.opacity(0.8), lineWidth: 1)))
                    .offset(x: -2, y: 5)
                }
            }
            .flattened(margin: 30)
            .scaleEffect(selected ? 1.08 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .animation(GameTheme.press, value: selected)
        .accessibilityLabel("\(booster.title) booster")
        .accessibilityValue(owned > 0 ? "\(owned) owned" : "\(booster.cost) coins")
        .accessibilityHint(booster.needsTarget ? "\(booster.detail) Then choose a jewel on the board." : booster.detail)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("booster.\(booster.rawValue)")
    }
}
