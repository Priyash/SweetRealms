import SwiftUI

/// What lies on the shelf under the board: the hammer, always in the same place, and the two
/// boosters that help this level most. Everything else waits in the chest beside them.
struct BoosterShelf: Equatable {
    static let room = 3
    private(set) var boosters: [Booster]

    init(locks: Int, obstacles: Int, collects: Bool, stock: (Booster) -> Int) {
        func worth(_ booster: Booster) -> Int {
            var points = stock(booster) > 0 ? 3 : 0
            switch booster {
            case .hammer: break
            case .rockets: points += 2 + (locks > 0 ? 4 : 0) + (obstacles > 0 ? 2 : 0)
            case .blast: points += 1 + (obstacles > 0 ? 4 : 0) + (locks > 0 ? 1 : 0)
            case .prism: points += 1 + (collects ? 4 : 0)
            case .swarm: points += (obstacles > 0 || locks > 0) ? 2 : 0
            case .wand: points += collects ? 2 : 0
            case .key: points += (locks > 0 ? 3 : 0) + (obstacles > 0 ? 1 : 0)
            case .meteor: points += obstacles > 0 ? 2 : 0
            case .gift, .crate, .shuffle, .potion: break
            }
            return points
        }
        let order = Booster.allCases.filter { $0 != .hammer }
        let best = order.enumerated().sorted { (worth($0.element), -$0.offset) > (worth($1.element), -$1.offset) }.prefix(Self.room - 1).map(\.element)
        boosters = [.hammer] + order.filter(best.contains)
    }

    /// A booster taken from the chest stays at hand, in the last place.
    mutating func bring(_ booster: Booster) {
        guard !boosters.contains(booster) else { return }
        boosters[Self.room - 1] = booster
    }
}

extension Booster {
    /// The two trays of the chest: what is aimed at a jewel, and what works at once.
    static let aimed = allCases.filter(\.needsTarget)
    static let instant = allCases.filter { !$0.needsTarget }

    /// Fits under a round button.
    @MainActor var shortTitle: String {
        switch self {
        case .hammer: return "Hammer"
        case .rockets: return "Blaster"
        case .blast: return "Bomb"
        case .prism: return "Color"
        case .swarm: return "Butterflies"
        case .wand: return "Wand"
        case .gift: return "Gift"
        case .crate: return "+\(GameSession.crateMoves) Moves"
        case .shuffle: return "Shuffle"
        case .key: return "Key"
        case .meteor: return "Meteors"
        case .potion: return "Potion"
        }
    }
}

/// An enchanted wooden shelf with the menu, three boosters and the chest. The chest slides out a
/// tray with all of them, sorted by how they are used. The tray never reaches the board.
struct BoosterTray: View {
    @ObservedObject var game: GameSession
    let layout: PlayLayout
    let onUse: (Booster) -> Void
    let onPause: () -> Void
    @State private var shelf: BoosterShelf?
    @State private var isOpen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var laid: BoosterShelf {
        var shelf = arranged
        if let suggested = game.suggestedBooster { shelf.bring(suggested) }
        return shelf
    }

    private var arranged: BoosterShelf {
        shelf ?? BoosterShelf(locks: game.locksRemaining, obstacles: game.blockersRemaining, collects: game.collectsJewels, stock: game.stock(of:))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            if !isOpen {
                shelfRow
                    .frame(width: layout.width, height: layout.tray)
                    .transition(.opacity)
            } else {
                BoosterChestTray(game: game, layout: layout, onPick: take, onClose: close)
                    .offset(y: layout.dip)
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(width: layout.width, height: layout.tray, alignment: .bottom)
        .overlay(alignment: .top) { aim }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: game.selectedBooster)
        .onAppear { if shelf == nil { shelf = laid } }
        .onChange(of: game.level) { _, _ in
            shelf = nil
            shelf = laid
            isOpen = false
        }
        // A move on the board puts the tray away.
        .onChange(of: game.moves) { _, _ in if isOpen { close() } }
    }

    private var shelfRow: some View {
        ZStack {
            GameArt.shelf.image.resizable().frame(width: layout.width, height: layout.shelfHeight).accessibilityHidden(true)
            BreathingLight(art: .shelfGlow).frame(width: layout.width, height: layout.shelfHeight)
            HStack(spacing: 0) {
                Button(action: onPause) {
                    GameArt.menu.image.resizable().scaledToFit().frame(width: layout.menuSide, height: layout.menuSide)
                        .themeShadow(GameTheme.panelShadow)
                        .flattened()
                        .contentShape(Rectangle())
                }
                .buttonStyle(StoryPressStyle())
                .accessibilityLabel("Open game menu")
                .accessibilityIdentifier("game.menu.open")
                .frame(width: layout.shelfCell * PlayLayout.menuShare)
                ForEach(laid.boosters) { booster in
                    BoosterButton(game: game, booster: booster, side: layout.medallion) { onUse(booster) }
                        .frame(width: layout.shelfCell)
                        .transition(.scale(scale: 0.3).combined(with: .opacity))
                }
                chest.frame(width: layout.shelfCell)
            }
        }
    }

    private var chest: some View {
        let side = layout.medallion, badge = side * 0.36
        let waiting = Booster.allCases.filter { !laid.boosters.contains($0) }.reduce(0) { $0 + game.stock(of: $1) }
        return Button {
            GameHaptics.impact(.light)
            withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.42, dampingFraction: 0.76)) { isOpen = true }
        } label: {
            ZStack {
                GameArt.boosterDisc.image.resizable()
                GameArt.chest.image.resizable().scaledToFit().padding(side * 0.15).shadow(color: GameTheme.night.opacity(0.55), radius: 4, y: 3)
            }
            .frame(width: side, height: side)
            .themeShadow(GameTheme.panelShadow)
            .overlay(alignment: .bottomTrailing) {
                if waiting > 0 {
                    Text("\(waiting)").font(GameTheme.figures(badge * (waiting > 9 ? 0.52 : 0.70))).foregroundStyle(.white).shadow(color: GameTheme.ink.opacity(0.7), radius: 1, y: 1).monospacedDigit()
                        .frame(width: badge, height: badge).background { GameArt.countBadge.image.resizable() }.offset(x: 4, y: 3)
                }
            }
            .flattened(margin: 30)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Booster chest")
        .accessibilityValue("\(waiting) more boosters")
        .accessibilityHint("Shows all \(Booster.allCases.count) boosters.")
        .accessibilityIdentifier("booster.chest")
    }

    /// Says what to do with the booster in hand.
    @ViewBuilder private var aim: some View {
        if let booster = game.selectedBooster, booster.needsTarget, !isOpen {
            Text("\(booster.detail) Pick a jewel.")
                .font(GameTheme.label(16)).foregroundStyle(GameTheme.cream)
                .padding(.horizontal, 16).frame(height: 32)
                .background(Capsule().fill(GameTheme.plum.opacity(0.92)).overlay(Capsule().stroke(GameTheme.gold, lineWidth: 1.5)))
                .offset(y: -30)
                .transition(.scale.combined(with: .opacity))
                .allowsHitTesting(false)
        }
    }

    private func take(_ booster: Booster) {
        // Out of coins and stock leads to the shop; the tray waits for the player to come back.
        if game.canUse(booster) {
            var next = laid
            next.bring(booster)
            shelf = next
            close()
        }
        onUse(booster)
    }

    private func close() {
        withAnimation(reduceMotion ? .easeOut(duration: 0.12) : .spring(response: 0.34, dampingFraction: 0.86)) { isOpen = false }
    }
}

/// The open tray. Positions are measured on the 440 × 250 painting.
private struct BoosterChestTray: View {
    @ObservedObject var game: GameSession
    let layout: PlayLayout
    let onPick: (Booster) -> Void
    let onClose: () -> Void
    @State private var hasArrived = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let size = layout.chestTray, across = size.width / PlayLayout.chestArt.width, down = size.height / PlayLayout.chestArt.height
        ZStack(alignment: .topLeading) {
            GameArt.chestTray.image.resizable().accessibilityHidden(true)
            BreathingLight(art: .chestTrayGlow)
            title("Aim at a jewel", down).position(x: size.width / 2, y: 16 * down)
            title("Works at once", down).position(x: size.width / 2, y: 135 * down)
            row(Booster.aimed, first: 0, down).frame(width: 384 * across).position(x: size.width / 2, y: 74 * down)
            row(Booster.instant, first: Booster.aimed.count, down).frame(width: 384 * across).position(x: size.width / 2, y: 187 * down)
            Button(action: onClose) {
                GameArt.close.image.resizable().scaledToFit().frame(width: 34, height: 34).themeShadow(GameTheme.badgeShadow).flattened(margin: 8)
                    .frame(width: GameTheme.target, height: GameTheme.target).contentShape(Rectangle())
            }
            .buttonStyle(StoryPressStyle())
            .position(x: size.width - 24, y: 22 * down)
            .accessibilityLabel("Close the booster chest")
            .accessibilityIdentifier("booster.chest.close")
        }
        .frame(width: size.width, height: size.height)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 18).onEnded { if $0.translation.height > 30 { onClose() } })
        .onAppear { hasArrived = true }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("booster.chest.tray")
    }

    private func title(_ text: String, _ unit: CGFloat) -> some View {
        Text(text).font(GameTheme.label(15 * unit)).foregroundStyle(.white).shadow(color: GameTheme.plum, radius: 0, y: 1).lineLimit(1)
    }

    private func row(_ boosters: [Booster], first: Int, _ unit: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(boosters.enumerated()), id: \.element) { index, booster in
                VStack(spacing: 3 * unit) {
                    BoosterButton(game: game, booster: booster, side: layout.chestMedallion(among: boosters.count)) { onPick(booster) }
                    Text(booster.shortTitle).font(GameTheme.label(13.5 * unit)).foregroundStyle(GameTheme.cream).shadow(color: GameTheme.night, radius: 2, y: 1).lineLimit(1).minimumScaleFactor(0.7).accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity)
                .scaleEffect(hasArrived || reduceMotion ? 1 : 0.3)
                .animation(.spring(response: 0.36, dampingFraction: 0.58).delay(0.05 + Double(first + index) * 0.028), value: hasArrived)
            }
        }
    }
}

/// One booster in its gold ring, with what is left of it or what it costs.
struct BoosterButton: View {
    @ObservedObject var game: GameSession
    let booster: Booster
    let side: CGFloat
    let onUse: () -> Void

    var body: some View {
        let selected = booster == game.selectedBooster, owned = game.stock(of: booster), badge = side * 0.36
        return Button {
            GameHaptics.impact(.light)
            onUse()
        } label: {
            ZStack {
                if !selected, booster == game.suggestedBooster { BreathingHalo() }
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
                        Text(booster.cost.formatted()).font(GameTheme.figures(13)).monospacedDigit().foregroundStyle(.white)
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
        .accessibilityHint((booster == game.suggestedBooster ? "Would help here. " : "") + (booster.needsTarget ? "\(booster.detail) Then choose a jewel on the board." : booster.detail))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("booster.\(booster.rawValue)")
    }
}

/// A quiet light behind the booster that would help here.
private struct BreathingHalo: View {
    @State private var isWide = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Circle().fill(GameTheme.gold.opacity(0.55)).blur(radius: 7)
            .scaleEffect(isWide ? 1.20 : 1.04)
            .accessibilityHidden(true)
            .onAppear {
                guard !reduceMotion, !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { isWide = true }
            }
    }
}

/// Light in the grain that slowly swells and fades.
private struct BreathingLight: View {
    let art: GameArt
    @State private var isBright = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        art.image.resizable()
            .opacity(isBright ? 0.95 : 0.40)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear {
                guard !reduceMotion, !PowerSaving.enabled, !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
                withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) { isBright = true }
            }
    }
}
