import SwiftUI

/// What lies at hand on the bar: the Line Blaster, whose horn is always in its ring, and the orb. The Star Bomb floats in the
/// orb until the player takes something else out of the bag, or something else would help more.
struct BoosterShelf: Equatable {
    static let room = 2
    private(set) var boosters: [Booster] = [.rockets, .blast]
    var orb: Booster { boosters[1] }

    /// A booster taken from the bag stays at hand, in the orb.
    mutating func bring(_ booster: Booster) {
        guard !boosters.contains(booster) else { return }
        boosters[1] = booster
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

/// The gold bar with its five living pictures: menu, Line Blaster, the bag, the orb and the treasure chest. The bag slides
/// out a tray with all boosters, sorted by how they are used. The tray never reaches the board.
struct BoosterTray: View {
    @ObservedObject var game: GameSession
    let layout: PlayLayout
    let onUse: (Booster) -> Void
    let onPause: () -> Void
    let onShop: () -> Void
    @State private var shelf = BoosterShelf()
    @State private var isOpen = false
    /// A booster that works at once and would cost coins. The second tap buys it.
    @State private var asked: Booster?
    @State private var stage = MenuBarStage(size: CGSize(width: 440, height: 140))
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// What would help here comes to hand by itself.
    private var laid: BoosterShelf {
        var laid = shelf
        if let suggested = game.suggestedBooster { laid.bring(suggested) }
        return laid
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            if !isOpen {
                bar
                    .frame(width: layout.shelfWidth, height: layout.shelfHeight)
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
        .onChange(of: game.level) { _, _ in
            shelf = BoosterShelf()
            isOpen = false
            asked = nil
        }
        // A move on the board puts the tray away.
        .onChange(of: game.moves) { _, _ in
            if isOpen { close() }
            asked = nil
        }
        .task(id: asked) {
            guard asked != nil else { return }
            try? await Task.sleep(for: .seconds(ProcessInfo.processInfo.arguments.contains("--uitesting") ? 20 : 6))
            guard !Task.isCancelled else { return }
            withAnimation { asked = nil }
        }
    }

    private var bar: some View {
        let orb = laid.orb, unit = layout.medallion / 200
        var chosen: Set<MenuBarArt.Thing> = []
        if game.selectedBooster == .rockets { chosen.insert(.horn) }
        if game.selectedBooster == orb || asked == orb { chosen.insert(.orb) }
        let offered: MenuBarArt.Thing? = game.suggestedBooster.map { $0 == .rockets ? .horn : .orb }
        return ZStack(alignment: .topLeading) {
            MenuBarView(art: .play, stage: stage, chosen: chosen, offered: offered, orbArt: orb == .blast ? "PlayStar" : orb.artName)
            ForEach(Array(MenuBarArt.play.places.enumerated()), id: \.offset) { _, place in
                button(place.thing, orb)
                    .position(x: place.middle.x * unit, y: place.middle.y * unit)
            }
        }
    }

    @ViewBuilder private func button(_ thing: MenuBarArt.Thing, _ orb: Booster) -> some View {
        switch thing {
        case .gear:
            Button(action: onPause) { room }
                .buttonStyle(MenuPressStyle(stage: stage, thing: thing))
                .accessibilityLabel("Open game menu")
                .accessibilityIdentifier("game.menu.open")
        case .horn: BarBooster(game: game, booster: .rockets, thing: thing, stage: stage, side: layout.medallion, room: room) { use(.rockets) }
        case .orb: BarBooster(game: game, booster: orb, thing: thing, stage: stage, side: layout.medallion, room: room) { use(orb) }
        case .bag:
            let waiting = Booster.allCases.filter { !laid.boosters.contains($0) }.reduce(0) { $0 + game.stock(of: $1) }
            Button {
                GameHaptics.impact(.light)
                withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.42, dampingFraction: 0.76)) { isOpen = true }
            } label: { room }
                .buttonStyle(MenuPressStyle(stage: stage, thing: thing))
                .accessibilityLabel("Booster bag")
                .accessibilityValue("\(waiting) more boosters")
                .accessibilityHint("Shows all \(Booster.allCases.count) boosters.")
                .accessibilityIdentifier("booster.bag")
        default:
            Button {
                GameHaptics.impact(.light)
                onShop()
            } label: { room }
                .buttonStyle(MenuPressStyle(stage: stage, thing: thing))
                .accessibilityLabel("Treasure Shop")
                .accessibilityHint("Coins, boosters and lives.")
                .accessibilityIdentifier("game.shop")
        }
    }

    /// Where a finger counts: the whole height of the bar round each ring.
    private var room: some View {
        Color.clear.frame(width: layout.shelfCell, height: max(GameTheme.target, layout.shelfHeight * 0.92)).contentShape(Rectangle())
    }

    /// Says what to do with the booster in hand.
    @ViewBuilder private var aim: some View {
        if let words = aimWords, !isOpen {
            Text(words)
                .font(GameTheme.label(16)).foregroundStyle(GameTheme.cream).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: layout.width - 60).fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 16).frame(height: 32)
                .background(Capsule().fill(GameTheme.plum.opacity(0.92)).overlay(Capsule().stroke(GameTheme.gold, lineWidth: 1.5)))
                .offset(y: -30)
                .transition(.scale.combined(with: .opacity))
                .allowsHitTesting(false)
                .accessibilityIdentifier("booster.aim")
        }
    }

    private var aimWords: String? {
        if let asked { return "\(asked.title) for \(asked.cost.formatted()) coins? Tap it again." }
        guard let booster = game.selectedBooster, booster.needsTarget else { return nil }
        return game.stock(of: booster) > 0 ? "\(booster.detail) Pick a jewel." : "Pick a jewel. It costs \(booster.cost.formatted()) coins."
    }

    /// What is in the bag works at once. What would cost coins is asked about first, so a stray finger spends nothing.
    /// A booster that is aimed has its own second step: the jewel.
    private func use(_ booster: Booster) {
        guard !booster.needsTarget, game.stock(of: booster) == 0, game.canUse(booster), asked != booster else {
            asked = nil
            return onUse(booster)
        }
        withAnimation { asked = booster }
        UIAccessibility.post(notification: .announcement, argument: "\(booster.title) costs \(booster.cost) coins. Tap it again to use it.")
    }

    private func take(_ booster: Booster) {
        // Out of coins and stock leads to the shop; the tray waits for the player to come back.
        if game.canUse(booster) {
            shelf.bring(booster)
            close()
        }
        use(booster)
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
            .accessibilityLabel("Close the booster bag")
            .accessibilityIdentifier("booster.bag.close")
        }
        .frame(width: size.width, height: size.height)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 18).onEnded { if $0.translation.height > 30 { onClose() } })
        .onAppear { hasArrived = true }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("booster.bag.tray")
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

/// A booster on the bar itself. The living picture lies under it; this is the touch, the count and the price.
private struct BarBooster<Room: View>: View {
    @ObservedObject var game: GameSession
    let booster: Booster
    let thing: MenuBarArt.Thing
    let stage: MenuBarStage
    let side: CGFloat
    let room: Room
    let onUse: () -> Void

    var body: some View {
        let owned = game.stock(of: booster), badge = side * 0.40, isSelected = booster == game.selectedBooster
        Button {
            GameHaptics.impact(.light)
            onUse()
        } label: {
            room
                .overlay {
                    ZStack {
                        if owned > 0 {
                            Text(owned > 99 ? "99+" : "\(owned)").font(GameTheme.figures(badge * (owned > 99 ? 0.38 : owned > 9 ? 0.50 : 0.66))).foregroundStyle(.white).shadow(color: GameTheme.ink.opacity(0.7), radius: 1, y: 1).monospacedDigit()
                                .contentTransition(.numericText())
                                .frame(width: badge, height: badge).background { Image("PlayBadge").resizable() }
                                .offset(x: side * 0.32, y: -side * 0.42)
                        } else {
                            GameArt.addBadge.image.resizable().frame(width: badge, height: badge).offset(x: side * 0.32, y: -side * 0.42)
                            HStack(spacing: 2) {
                                GameArt.coin.image.resizable().scaledToFit().frame(width: 13, height: 13)
                                Text(booster.cost.formatted()).font(GameTheme.figures(13)).monospacedDigit().foregroundStyle(.white)
                            }
                            .padding(.horizontal, 6).frame(height: 19)
                            .background(Capsule().fill(GameTheme.plum.opacity(0.94)).overlay(Capsule().stroke(GameTheme.gold.opacity(0.8), lineWidth: 1)))
                            .offset(y: side * 0.50)
                        }
                    }
                    .animation(GameTheme.count, value: owned)
                }
        }
        .buttonStyle(MenuPressStyle(stage: stage, thing: thing))
        .accessibilityLabel("\(booster.title) booster")
        .accessibilityValue(owned > 0 ? "\(owned) owned" : "\(booster.cost) coins")
        .accessibilityHint((booster == game.suggestedBooster ? "Would help here. " : "") + (booster.needsTarget ? "\(booster.detail) Then choose a jewel on the board." : booster.detail))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("booster.\(booster.rawValue)")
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
                    Text(owned > 99 ? "99+" : "\(owned)").font(GameTheme.figures(badge * (owned > 99 ? 0.40 : owned > 9 ? 0.52 : 0.70))).foregroundStyle(.white).shadow(color: GameTheme.ink.opacity(0.7), radius: 1, y: 1).monospacedDigit()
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
