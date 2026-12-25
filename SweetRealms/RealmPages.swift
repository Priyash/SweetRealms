import GameCore
import SwiftUI

/// Backdrop shared by the painted pages: the realm at dusk with drifting light.
struct PageBackdrop: View {
    let level: Int
    var dim = 0.62
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            FantasyBackdrop(realm: "World" + AtlasRealm.containing(level: level).artName)
            StoryPalette.night.opacity(dim)
            AtlasAmbientParticleField(tint: Color(red: 1, green: 0.80, blue: 0.46), realmNumber: 4,
                                      reducedMotion: reduceMotion || ProcessInfo.processInfo.arguments.contains("--uitesting"))
        }
        .ignoresSafeArea()
    }
}

/// A painted tab. The chosen one is lit.
struct PaintedTab: View {
    let title: String
    let on: String
    let off: String
    let isOn: Bool
    let size: CGSize
    let lettering: CGFloat
    let identifier: String
    var darkWhenOn = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Image(isOn ? on : off).resizable()
                if isOn && darkWhenOn {
                    Text(title).pageLabel(lettering)
                } else {
                    Text(title).pageTitle(lettering * 0.94)
                }
            }
            .frame(width: size.width, height: size.height)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }
}

/// One thing the player can use or make, as shown on the Power-Ups page.
struct PowerEntry: Identifiable {
    let id: String
    let art: String
    let title: String
    let detail: String
    /// What to match and what it does, drawn with the board's own jewels. The words are read out by VoiceOver.
    let rule: String

    /// Made on the board. The wording follows the rules in `GameEngine`.
    static let made: [PowerEntry] = [
        PowerEntry(id: "power.row", art: "RocketHorizontal", title: "Row Rocket", detail: "Match 4 in a row. Clears the whole row.", rule: "RuleRow"),
        PowerEntry(id: "power.column", art: "RocketVertical", title: "Column Rocket", detail: "Match 4 in a column. Clears the whole column.", rule: "RuleColumn"),
        PowerEntry(id: "power.bomb", art: "BoosterBomb", title: "Jewel Bomb", detail: "Match in an L. Explodes a 3×3 area.", rule: "RuleBomb"),
        PowerEntry(id: "power.star", art: "StarCrystal", title: "Star Crystal", detail: "Match in a T or plus. Clears a row and a column.", rule: "RuleStar"),
        PowerEntry(id: "power.prism", art: "PrismaticSurge", title: "Rainbow Prism", detail: "Match 5 in a line. Clears one colour.", rule: "RulePrism"),
        PowerEntry(id: "power.swirl", art: "SwirlOrb", title: "Swirl Orb", detail: "Match 5 with a line crossing it. Clears two colours.", rule: "RuleSwirl"),
        PowerEntry(id: "power.heartlight", art: "HeartlightWrappedJewel", title: "Heartlight Jewel", detail: "Match a 2×2 square. A wide double blast.", rule: "RuleHeartlight"),
        PowerEntry(id: "power.butterfly", art: "ButterflyJewel", title: "Butterfly", detail: "Chain 4 cascades. Flies to 3 jewels you need.", rule: "RuleButterfly"),
        PowerEntry(id: "reward.prismaticSurge", art: "OverdriveEmblem", title: "Prismatic Surge", detail: "Fill the rainbow bar. Plants power-ups.", rule: "RuleSurge"),
        PowerEntry(id: "reward.heartlightOverdrive", art: "HeartlightOverdrive", title: "Overdrive", detail: "Fire 3 power-ups in one turn. Multiplies score.", rule: "RuleOverdrive")
    ]
    static let bought: [PowerEntry] = Booster.allCases.map { PowerEntry(id: "booster.\($0.rawValue)", art: $0.artName, title: $0.title, detail: $0.detail, rule: "RuleBooster\($0.rawValue.capitalized)") }
}

/// Every power gem and booster, in the shop's stall. A picture shows how each is made and what it does,
/// and boosters can be bought on the spot, three at a time, for the shop's price.
struct PowersPage: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 760))
    @State private var showsBoosters = false
    @State private var breathing = false
    @State private var bagged: Booster?
    @State private var note: String?
    @State private var refusals = 0
    let onClose: () -> Void

    var body: some View {
        StallPage(title: "Power-Ups", closeLabel: "Close panel", closeIdentifier: "atlas.dock.sheet.close", stage: stage,
                  glints: [CGPoint(x: 460, y: 1_120), CGPoint(x: 1_340, y: 1_120), CGPoint(x: 460, y: 1_900), CGPoint(x: 1_340, y: 1_900)], onClose: onClose) { grid, extra in
            tab("On the Board", art: "PrismaticSurge", isOn: !showsBoosters, id: "powers.tab.board", unit: grid.unit) { showsBoosters = false }.position(grid.point(712, 786))
            tab("Boosters", art: "ShopTabRockets", isOn: showsBoosters, id: "powers.tab.boosters", unit: grid.unit) { showsBoosters = true }.position(grid.point(1_156, 786))
            shelf(grid, height: 1_920 + extra)
        }
        .overlay(alignment: .bottom) { if let note { StallNote(text: note).accessibilityIdentifier("powers.note") } }
        .task(id: refusals) {
            guard refusals > 0 else { return }
            try? await Task.sleep(for: .seconds(2.2))
            withAnimation { note = nil }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("atlas.powerUps.sheet")
        .onAppear {
            guard !reduceMotion, !PowerSaving.enabled, !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { breathing = true }
        }
    }

    private func shelf(_ grid: PageGrid, height: CGFloat) -> some View {
        let unit = grid.unit, columns = [GridItem(.fixed(822 * unit), spacing: 40 * unit), GridItem(.fixed(822 * unit))]
        return ScrollView(.vertical) {
            LazyVGrid(columns: columns, spacing: 40 * unit) {
                if showsBoosters {
                    ForEach(Array(zip(PowerEntry.bought, Booster.allCases)), id: \.0.id) { entry, booster in boosterCard(entry, booster, unit: unit) }
                } else {
                    ForEach(PowerEntry.made) { entry in card(entry, height: 760, owned: nil, unit: unit).accessibilityElement(children: .ignore).accessibilityLabel("\(entry.title). \(entry.detail)") }
                }
            }
            .padding(.vertical, 30 * unit)
        }
        .scrollIndicators(.visible)
        .scrollIndicatorsFlash(onAppear: true)
        .id(showsBoosters)
        .mask { ScrollFade(edge: 30 * unit) }
        .frame(width: 1_760 * unit, height: height * unit)
        .position(grid.point(934, 934 + height / 2))
    }

    private func tab(_ title: String, art: String, isOn: Bool, id: String, unit: CGFloat, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.18)) { action() }
            GameHaptics.impact(.light)
        } label: {
            ZStack {
                Image(isOn ? "ShopTabCellOn" : "ShopTabCell").resizable()
                Image(art).resizable().scaledToFit().frame(width: 164 * unit, height: 160 * unit).scaleEffect(isOn ? (breathing ? 1.10 : 1.02) : 1).offset(y: -36 * unit)
                StallWords(text: title, points: 62 * unit).padding(.horizontal, 20 * unit).offset(y: 72 * unit)
            }
            .frame(width: 420 * unit, height: 271 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    private func boosterCard(_ entry: PowerEntry, _ booster: Booster, unit: CGFloat) -> some View {
        let cost = game.price(booster.packCost), affordable = game.canAfford(cost), owned = game.stock(of: booster)
        return Button {
            guard game.buyPack(of: booster) else {
                let short = booster.packCost - game.coins
                withAnimation { note = short > 0 ? "You need \(short.formatted()) more coins" : "Your bag is full" }
                refusals += 1
                return
            }
            GameHaptics.impact(.medium)
            stage.sparkle(x: 934, y: 1_800, count: 26)
            withAnimation(.spring(response: 0.3, dampingFraction: 0.45)) { bagged = booster }
            Task { try? await Task.sleep(for: .milliseconds(420)); withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { bagged = nil } }
        } label: {
            card(entry, height: 930, owned: owned, unit: unit)
                .overlay(alignment: .bottom) {
                    HStack(spacing: 16 * unit) {
                        StallWords(text: "+\(Booster.packSize)", points: 84 * unit, rim: Color(red: 0.07, green: 0.29, blue: 0.04))
                        Image(cost.art).resizable().scaledToFit().frame(width: 88 * unit, height: 88 * unit)
                        StallWords(text: cost.amount.formatted(), points: 84 * unit, rim: Color(red: 0.07, green: 0.29, blue: 0.04))
                    }
                    .frame(width: 600 * unit, height: 150 * unit)
                    .background { Image("ShopPillWide").resizable().shadow(color: .black.opacity(0.35), radius: 3, y: 2) }
                    .saturation(affordable ? 1 : 0.35)
                    .padding(.bottom, 42 * unit)
                }
                .scaleEffect(bagged == booster ? 1.05 : 1)
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("\(entry.title). \(entry.detail) You own \(owned). Buy \(Booster.packSize) for \(cost.amount) \(cost.name).")
        .accessibilityIdentifier("powers.buy.\(booster.rawValue)")
    }

    /// The piece itself, its name, and its rule as a picture.
    private func card(_ entry: PowerEntry, height: CGFloat, owned: Int?, unit: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            CreamCard(width: 822, height: height, unit: unit)
            Image("FXRays").resizable().frame(width: 500 * unit, height: 500 * unit).blendMode(.plusLighter).opacity(0.65).rotationEffect(.degrees(breathing ? 14 : -14)).position(x: 206 * unit, y: 186 * unit)
            Image(entry.art).resizable().scaledToFit().frame(width: 290 * unit, height: 284 * unit)
                .shadow(color: Color(red: 0.30, green: 0.02, blue: 0.40).opacity(0.55), radius: 5, y: 4)
                .offset(y: (breathing ? -8 : 8) * unit).position(x: 206 * unit, y: 186 * unit)
            VStack(alignment: .leading, spacing: 12 * unit) {
                Text(entry.title).cardLabel(82 * unit, lines: 2).multilineTextAlignment(.leading)
                if let owned { CardPill(text: "×\(owned)", size: CGSize(width: 210 * unit, height: 96 * unit), lettering: 70 * unit, isLit: owned > 0) }
            }
            .frame(width: 410 * unit, height: 300 * unit, alignment: .leading).position(x: 585 * unit, y: 186 * unit)
            RulePicture(name: entry.rule, width: 770 * unit).position(x: 411 * unit, y: 540 * unit)
        }
        .frame(width: 822 * unit, height: height * unit)
        .contentShape(Rectangle())
    }
}

/// How a piece is made and what it does, drawn with the board's own jewels.
struct RulePicture: View {
    let name: String
    let width: CGFloat

    var body: some View {
        let height: CGFloat = width * 475 / 1_008
        return Image(name).resizable().frame(width: width, height: height).shadow(color: Color(red: 0.30, green: 0.08, blue: 0.12).opacity(0.45), radius: 3, y: 3)
            .overlay {
                // A number is never painted: the crate's comes from the rule itself.
                if name == "RuleBoosterCrate" { StallWords(text: "+\(GameSession.crateMoves)", points: width * 0.20).fixedSize().offset(x: width * 0.264, y: height * 0.20) }
            }
            .accessibilityHidden(true)
    }
}

/// White lettering of the shop's tabs and pills.
struct StallWords: View {
    let text: String
    let points: CGFloat
    var rim = Color(red: 0.20, green: 0.03, blue: 0.27)
    var body: some View {
        let edge: CGFloat = points * 0.045, near: CGFloat = points * 0.05, far: CGFloat = points * 0.10
        return Text(text).font(StoryFont.price(points)).foregroundStyle(Color.white).lineLimit(1).minimumScaleFactor(0.6)
            .shadow(color: rim, radius: 0, y: edge).shadow(color: rim, radius: near).shadow(color: rim, radius: far, y: edge)
    }
}

/// A short remark at the foot of a stall.
struct StallNote: View {
    let text: String
    var body: some View {
        Text(text).storyLettering(16, color: StoryPalette.gold).padding(.horizontal, 20).frame(height: 40)
            .background { Image("DockPlate").resizable() }
            .transition(AnyTransition.move(edge: .bottom).combined(with: .opacity))
    }
}

/// One keepsake in the Collection. `isFound` always reflects what the player has done.
struct CollectionEntry: Identifiable {
    let id: String
    let art: String
    let title: String
    let detail: String
    let isFound: Bool
    /// Shows how the piece works, for those that do something.
    var rule: String?
}

/// A family of keepsakes on the Collections page.
enum CollectionFamily: String, CaseIterable, Identifiable {
    case gems, powers, locks, obstacles, artifacts, companions

    var id: String { rawValue }
    var title: String { self == .powers ? "Power Gems" : rawValue.capitalized }
    var art: String {
        switch self {
        case .gems: return "Ruby"
        case .powers: return "PrismaticSurge"
        case .locks: return "LockIce"
        case .obstacles: return "StoneBlossom"
        case .artifacts: return "RoyalCrown"
        case .companions: return "NavFriends"
        }
    }
}

/// The Collections page, in the shop's stall: six families, each with what has really been found.
/// A family opens into its pieces; the chosen one is shown large, with a picture of what it does.
struct CollectionPage: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 760))
    @State private var family: CollectionFamily?
    @State private var chosen: String?
    @State private var breathing = false
    let onClose: () -> Void

    var body: some View {
        StallPage(title: family?.title ?? "Collections", closeLabel: "Close collection", closeIdentifier: "collection.close", stage: stage,
                  glints: CollectionFamily.allCases.indices.map { CGPoint(x: 272 + CGFloat($0 % 3) * 571, y: 1_620 + CGFloat($0 / 3) * 860) }, onClose: onClose) { grid, extra in
            if let family { pieces(of: family, grid: grid, extra: extra) } else { families(grid, Shelves(extra: extra)) }
        }
        .id(family)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("collection.gallery")
        .onAppear {
            guard !CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) else { return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { breathing = true }
        }
    }

    /// The gold frame of the shop's offer, lower, for what matters most on the page.
    private func banner(_ unit: CGFloat, height: CGFloat = 640) -> some View {
        Image("StallBanner").resizable().frame(width: 1_744 * unit, height: height * unit).shadow(color: Color(red: 1, green: 0.72, blue: 0.35).opacity(0.45), radius: 6).accessibilityHidden(true)
    }

    private func hero(_ art: String, isFound: Bool = true, side: CGFloat, unit: CGFloat) -> some View {
        ZStack {
            Image("FXRays").resizable().frame(width: side * 1.7 * unit, height: side * 1.7 * unit).blendMode(.plusLighter).opacity(0.7).rotationEffect(.degrees(breathing ? 14 : -14))
            if isFound {
                Image(art).resizable().scaledToFit().frame(width: side * unit, height: side * unit).shadow(color: .black.opacity(0.45), radius: 8, y: 6).offset(y: (breathing ? -9 : 9) * unit)
            } else {
                Image(art).renderingMode(.template).resizable().scaledToFit().frame(width: side * unit, height: side * unit).foregroundStyle(Color(red: 0.16, green: 0.04, blue: 0.30).opacity(0.75))
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: Families

    /// How the banner and the two rows of cards share the room a taller screen gives.
    private struct Shelves {
        let banner: CGFloat
        let card: CGFloat
        init(extra: CGFloat) {
            let more: CGFloat = min(150, extra * 0.24)
            banner = 640 + more
            card = 730 + min(260, (extra - more) / 2)
        }
        var bannerY: CGFloat { 668 + banner / 2 }
        func place(_ index: Int) -> CGPoint {
            let row = CGFloat(index / 3), column = CGFloat(index % 3)
            return CGPoint(x: 363 + column * 571, y: 668 + banner + 42 + card / 2 + row * (card + 32))
        }
    }

    private func families(_ grid: PageGrid, _ shelves: Shelves) -> some View {
        let all = CollectionFamily.allCases.flatMap(entries), found = all.filter(\.isFound).count, unit = grid.unit
        return ZStack(alignment: .topLeading) {
            banner(unit, height: shelves.banner).position(grid.point(934, shelves.bannerY))
            hero("NavCollection", side: shelves.banner - 190, unit: unit).position(grid.point(400, shelves.bannerY))
            VStack(spacing: 40 * unit) {
                StallWords(text: "\(found) of \(all.count) found", points: 130 * unit).accessibilityIdentifier("collection.count")
                StoryProgressBar(value: Double(found) / Double(max(1, all.count))).frame(width: 820 * unit)
            }
            .frame(width: 960 * unit).position(grid.point(1_190, shelves.bannerY))
            ForEach(Array(CollectionFamily.allCases.enumerated()), id: \.element) { index, item in
                familyCard(item, order: index, at: shelves.place(index), height: shelves.card, unit: unit).modifier(DealtIn(order: index))
                    .position(grid.point(shelves.place(index).x, shelves.place(index).y))
            }
        }
    }

    private func familyCard(_ item: CollectionFamily, order: Int, at place: CGPoint, height: CGFloat, unit: CGFloat) -> some View {
        let all = entries(item), found = all.filter(\.isFound).count
        let room: CGFloat = height - 290, side: CGFloat = min(450, room - 50), middle: CGFloat = room / 2 + 24
        return Button {
            stage.burst(x: place.x, y: place.y - 120, gems: 7, coins: 0, scale: 50, power: 0.8)
            GameHaptics.impact(.light)
            withAnimation(.easeOut(duration: 0.2)) { family = item; chosen = nil }
        } label: {
            ZStack(alignment: .topLeading) {
                CreamCard(width: 540, height: height, unit: unit)
                Image("FXRays").resizable().frame(width: 580 * unit, height: 580 * unit).blendMode(.plusLighter).opacity(0.65).rotationEffect(.degrees(breathing ? 16 : -16)).position(x: 270 * unit, y: middle * unit)
                Image(item.art).resizable().scaledToFit().frame(width: side * unit, height: side * unit)
                    .shadow(color: Color(red: 0.30, green: 0.02, blue: 0.40).opacity(0.5), radius: 5, y: 5)
                    .offset(y: (breathing == order.isMultiple(of: 2) ? -9 : 9) * unit).position(x: 270 * unit, y: middle * unit)
                Text(item.title).cardLabel(82 * unit).frame(width: 490 * unit).position(x: 270 * unit, y: (height - 230) * unit)
                CardPill(text: "\(found)/\(all.count)", size: CGSize(width: 400 * unit, height: 138 * unit), lettering: 88 * unit, isWhole: found == all.count).position(x: 270 * unit, y: (height - 108) * unit)
            }
            .frame(width: 540 * unit, height: height * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("\(item.title), \(found) of \(all.count) found")
        .accessibilityIdentifier("collection.family.\(item.rawValue)")
    }

    // MARK: One family

    private func pieces(of family: CollectionFamily, grid: PageGrid, extra: CGFloat) -> some View {
        let all = entries(family), selected = all.first { $0.id == chosen } ?? all.first { $0.isFound } ?? all[0], unit = grid.unit
        let columns = Array(repeating: GridItem(.fixed(540 * unit), spacing: 31 * unit), count: 3)
        return ZStack(alignment: .topLeading) {
            banner(unit).position(grid.point(934, 988))
            chosenPiece(selected, unit: unit).position(grid.point(934, 988))
            ScrollView(.vertical) {
                LazyVGrid(columns: columns, spacing: 34 * unit) {
                    ForEach(Array(all.enumerated()), id: \.element.id) { index, entry in tile(entry, order: index, isChosen: entry.id == selected.id, unit: unit).modifier(DealtIn(order: min(index, 8))) }
                }
                .padding(.vertical, 34 * unit)
            }
            .scrollIndicators(.visible)
            .scrollIndicatorsFlash(onAppear: true)
            .mask { ScrollFade(edge: 34 * unit) }
            .frame(width: 1_780 * unit, height: (1_540 + extra) * unit)
            .position(grid.point(934, 2_094 + extra / 2))
            Button { withAnimation(.easeOut(duration: 0.2)) { self.family = nil; chosen = nil } } label: {
                CardPill(text: "All collections", size: CGSize(width: 760 * unit, height: 170 * unit), lettering: 92 * unit).frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(StoryPressStyle())
            .accessibilityIdentifier("collection.back")
            .position(grid.point(934, 2_975 + extra))
        }
    }

    /// The piece in the gold frame. Its rule is a picture where there is something to show, and a line of words elsewhere.
    @ViewBuilder private func chosenPiece(_ entry: CollectionEntry, unit: CGFloat) -> some View {
        let name = entry.isFound ? entry.title : "Not found yet"
        if let rule = entry.rule {
            ZStack(alignment: .topLeading) {
                hero(entry.art, isFound: entry.isFound, side: 330, unit: unit).position(x: 345 * unit, y: 262 * unit)
                StallWords(text: name, points: 84 * unit).frame(width: 450 * unit).position(x: 345 * unit, y: 508 * unit)
                RulePicture(name: rule, width: 1_040 * unit).position(x: 1_146 * unit, y: 320 * unit)
            }
            .frame(width: 1_744 * unit, height: 640 * unit)
            .accessibilityElement(children: .ignore).accessibilityLabel("\(name). \(entry.detail)")
        } else {
            ZStack(alignment: .topLeading) {
                hero(entry.art, isFound: entry.isFound, side: 420, unit: unit).position(x: 370 * unit, y: 320 * unit)
                VStack(alignment: .leading, spacing: 18 * unit) {
                    PaintedHeadline(text: name, points: (name.count > 14 ? 1_500 / CGFloat(name.count) + 8 : 118) * unit, rim: Color(red: 0.32, green: 0.07, blue: 0.50))
                    Text(entry.detail).font(StoryFont.price(68 * unit)).foregroundStyle(Color.white).lineLimit(3).minimumScaleFactor(0.7).shadow(color: Color(red: 0.32, green: 0.07, blue: 0.50), radius: 2, y: 1)
                }
                .frame(width: 960 * unit, height: 520 * unit, alignment: .leading).position(x: 1_160 * unit, y: 320 * unit)
            }
            .frame(width: 1_744 * unit, height: 640 * unit)
            .accessibilityElement(children: .ignore).accessibilityLabel("\(name). \(entry.detail)")
        }
    }

    private func tile(_ entry: CollectionEntry, order: Int, isChosen: Bool, unit: CGFloat) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { chosen = entry.id }
            GameHaptics.impact(.light)
            if entry.isFound { stage.burst(x: 406, y: 940, gems: 6, coins: 0, scale: 46, power: 0.75) }
        } label: {
            tileFace(entry, unit: unit)
                .frame(width: 540 * unit, height: 600 * unit)
                .overlay { if isChosen { RoundedRectangle(cornerRadius: 88 * unit, style: .continuous).strokeBorder(Color(red: 1, green: 0.78, blue: 0.30), lineWidth: 14 * unit) } }
                .scaleEffect(isChosen ? 1.02 : 1)
                .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(entry.isFound ? entry.title : "Not found yet")
        .accessibilityValue(entry.isFound ? "Found" : "Locked")
        .accessibilityHint(entry.detail)
        .accessibilityIdentifier("collection.\(entry.id)")
    }

    private func tileFace(_ entry: CollectionEntry, unit: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            CreamCard(width: 540, height: 600, unit: unit).saturation(entry.isFound ? 1 : 0.45)
            if entry.isFound {
                Image("FXRays").resizable().frame(width: 520 * unit, height: 520 * unit).blendMode(.plusLighter).opacity(0.6).rotationEffect(.degrees(breathing ? 14 : -14)).position(x: 270 * unit, y: 238 * unit)
                Image(entry.art).resizable().scaledToFit().frame(width: 360 * unit, height: 340 * unit).shadow(color: Color(red: 0.30, green: 0.02, blue: 0.40).opacity(0.5), radius: 5, y: 4).position(x: 270 * unit, y: 238 * unit)
                Image("CollectCheck").resizable().scaledToFit().frame(width: 120 * unit, height: 120 * unit).position(x: 462 * unit, y: 84 * unit)
                Text(entry.title).cardLabel(66 * unit, lines: 2).multilineTextAlignment(.center).frame(width: 490 * unit, height: 146 * unit).position(x: 270 * unit, y: 498 * unit)
            } else {
                Image(entry.art).renderingMode(.template).resizable().scaledToFit().frame(width: 330 * unit, height: 310 * unit)
                    .foregroundStyle(Color(red: 0.42, green: 0.24, blue: 0.20).opacity(0.45)).position(x: 270 * unit, y: 246 * unit)
                Image("NodeLock").resizable().scaledToFit().frame(width: 170 * unit, height: 170 * unit).position(x: 270 * unit, y: 486 * unit)
            }
        }
    }

    private func entries(_ family: CollectionFamily) -> [CollectionEntry] {
        switch family {
        case .gems:
            return GemKind.allCases.map {
                CollectionEntry(id: "jewel.\($0)", art: $0.artName, title: "\($0)".capitalized, detail: "Clear a \($0) on any board.", isFound: game.hasDiscovered("jewel.\($0)"))
            }
        case .locks:
            return LockKind.allCases.map {
                CollectionEntry(id: "lock.\($0.rawValue)", art: $0.artName, title: $0.displayName, detail: $0.rule, isFound: game.hasDiscovered("lock.\($0.rawValue)"))
            }
        case .obstacles:
            return BlockerKind.allCases.map {
                CollectionEntry(id: "blocker.\($0.rawValue)", art: $0.artName, title: $0.displayName, detail: $0.rule, isFound: game.hasDiscovered("blocker.\($0.rawValue)"))
            }
        case .powers:
            return PowerEntry.made.map { CollectionEntry(id: $0.id, art: $0.art, title: $0.title, detail: $0.detail, isFound: game.hasDiscovered($0.id), rule: $0.rule) }
        case .artifacts:
            return Self.artifacts.map { level, art in
                let found = game.completedCampaignLevels >= level
                return CollectionEntry(id: "artifact.\(level)", art: art, title: GameSession.restorationMilestones[level] ?? "",
                                       detail: found ? "Restored at level \(level)." : "Complete level \(level) to restore this landmark.", isFound: found)
            }
        case .companions:
            return AtlasRealm.allCases.enumerated().map { index, realm in
                let friend = CompanionCharacter.forRealm(realm), first = index * 10 + 1, found = game.highestUnlockedLevel >= first
                return CollectionEntry(id: "companion.\(friend.rawValue)", art: friend.artName, title: friend.name,
                                       detail: found ? "Your friend in \(realm.title.capitalized)." : "Reach level \(first) to meet this friend.", isFound: found)
            }
        }
    }

    /// One keepsake for each of the twelve restored landmarks.
    private static let artifacts: [(Int, String)] = [
        (3, "CollectionBloom"), (5, "CurrencyDiamond"), (7, "AtlasLantern"), (10, "KitMedallionRuby"),
        (13, "CollectionCrystals"), (15, "NavMap"), (17, "CollectionStar"), (20, "NavCastle"),
        (23, "CollectionButterfly"), (25, "HomeStar"), (27, "CollectionElixir"), (30, "RoyalCrown")
    ]
}
