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

    /// Made on the board. The wording follows the rules in `GameEngine`.
    static let made: [PowerEntry] = [
        PowerEntry(id: "power.row", art: "RocketHorizontal", title: "Row Rocket", detail: "Match 4 in a row. Clears the whole row."),
        PowerEntry(id: "power.column", art: "RocketVertical", title: "Column Rocket", detail: "Match 4 in a column. Clears the whole column."),
        PowerEntry(id: "power.bomb", art: "BoosterBomb", title: "Jewel Bomb", detail: "Match in an L. Explodes a 3×3 area."),
        PowerEntry(id: "power.star", art: "StarCrystal", title: "Star Crystal", detail: "Match in a T or plus. Clears a row and a column."),
        PowerEntry(id: "power.prism", art: "PrismaticSurge", title: "Rainbow Prism", detail: "Match 5 in a line. Clears one colour."),
        PowerEntry(id: "power.swirl", art: "SwirlOrb", title: "Swirl Orb", detail: "Match 5 with a line crossing it. Clears two colours."),
        PowerEntry(id: "power.heartlight", art: "HeartlightWrappedJewel", title: "Heartlight Jewel", detail: "Match a 2×2 square. A wide double blast."),
        PowerEntry(id: "power.butterfly", art: "ButterflyJewel", title: "Butterfly", detail: "Chain 4 cascades. Flies to 3 jewels you need."),
        PowerEntry(id: "reward.prismaticSurge", art: "OverdriveEmblem", title: "Prismatic Surge", detail: "Fill the rainbow bar. Plants power-ups."),
        PowerEntry(id: "reward.heartlightOverdrive", art: "HeartlightOverdrive", title: "Overdrive", detail: "Fire 3 power-ups in one turn. Multiplies score.")
    ]
    static let bought: [PowerEntry] = Booster.allCases.map { PowerEntry(id: "booster.\($0.rawValue)", art: $0.artName, title: $0.title, detail: $0.detail) }
}

/// Every power gem and booster with its real rule, on the page of the Collections painting.
struct PowersPage: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 760))
    @State private var showsBoosters = false
    @State private var breathing = false
    let onClose: () -> Void

    var body: some View {
        ZStack {
            PageBackdrop(level: game.level)
            ParchmentPage(title: "Power-Ups", emblem: "StarCrystal", closeLabel: "Close panel", closeIdentifier: "atlas.dock.sheet.close", stage: stage, onClose: onClose) { grid in
                tab("On the Board", isOn: !showsBoosters, id: "powers.tab.board", unit: grid.unit) { showsBoosters = false }.position(grid.point(292, 446))
                tab("Boosters", isOn: showsBoosters, id: "powers.tab.boosters", unit: grid.unit) { showsBoosters = true }.position(grid.point(692, 446))
                ScrollView(.vertical) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16 * grid.unit), GridItem(.flexible())], spacing: 18 * grid.unit) {
                        ForEach(showsBoosters ? PowerEntry.bought : PowerEntry.made) { entry in card(entry, unit: grid.unit) }
                    }
                    .padding(.vertical, 8 * grid.unit)
                }
                .scrollIndicators(.visible)
                .scrollIndicatorsFlash(onAppear: true)
                .mask { ScrollFade(edge: 12 * grid.unit) }
                .frame(width: 812 * grid.unit, height: 800 * grid.unit)
                .position(grid.point(492, 916))
            }
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("atlas.powerUps.sheet")
        .onAppear {
            stage.glints = [CGPoint(x: 290, y: 640), CGPoint(x: 700, y: 640), CGPoint(x: 290, y: 1_060), CGPoint(x: 700, y: 1_060)]
            guard !reduceMotion, !PowerSaving.enabled, !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { breathing = true }
        }
    }

    private func tab(_ title: String, isOn: Bool, id: String, unit: CGFloat, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.18)) { action() }
            GameHaptics.impact(.light)
        } label: {
            CardPill(text: title, size: CGSize(width: 384 * unit, height: 92 * unit), lettering: 48 * unit, isLit: isOn).frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    private func card(_ entry: PowerEntry, unit: CGFloat) -> some View {
        let booster = Booster.allCases.first { "booster.\($0.rawValue)" == entry.id }
        let owned = booster.map { game.stock(of: $0) } ?? 0
        return ZStack(alignment: .topLeading) {
            Image("CollectionTile").resizable().shadow(color: Color(red: 0.40, green: 0.16, blue: 0.08).opacity(0.45), radius: 5, y: 4)
            Image("FXRays").resizable().frame(width: 330 * unit, height: 330 * unit).blendMode(.plusLighter).opacity(0.6).rotationEffect(.degrees(breathing ? 14 : -14)).position(x: 199 * unit, y: 114 * unit)
            Image(entry.art).resizable().scaledToFit().frame(width: 200 * unit, height: 186 * unit)
                .shadow(color: Color(red: 0.45, green: 0.14, blue: 0.40).opacity(0.6), radius: 6, y: 5)
                .offset(y: (breathing ? -5 : 5) * unit).position(x: 199 * unit, y: 116 * unit)
            Text(entry.title).cardLabel(45 * unit).frame(width: 350 * unit).position(x: 199 * unit, y: 234 * unit)
            Text(entry.detail).font(StoryFont.label(32 * unit)).foregroundStyle(Color(red: 0.36, green: 0.16, blue: 0.20))
                .multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.8)
                .frame(width: 362 * unit, height: 104 * unit, alignment: .top).position(x: 199 * unit, y: 312 * unit)
            if booster != nil {
                CardPill(text: "×\(owned)", size: CGSize(width: 104 * unit, height: 56 * unit), lettering: 40 * unit, isLit: owned > 0).position(x: 322 * unit, y: 56 * unit)
            }
        }
        .frame(width: 398 * unit, height: 384 * unit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(entry.title). \(entry.detail)" + (owned > 0 ? " You own \(owned)." : ""))
    }
}

/// One keepsake in the Collection. `isFound` always reflects what the player has done.
struct CollectionEntry: Identifiable {
    let id: String
    let art: String
    let title: String
    let detail: String
    let isFound: Bool
}

/// A family of keepsakes on the Collections page.
enum CollectionFamily: String, CaseIterable, Identifiable {
    case gems, powers, locks, obstacles, artifacts, companions

    var id: String { rawValue }
    var title: String { self == .powers ? "Power Gems" : rawValue.capitalized }
    var art: String {
        switch self {
        case .gems: return "CollectionCrystals"
        case .powers: return "PrismaticSurge"
        case .locks: return "LockIce"
        case .obstacles: return "StoneBlossom"
        case .artifacts: return "CollectionStar"
        case .companions: return "NavFriends"
        }
    }
}

/// The approved Collections picture: six families on parchment, each with what has really been
/// found. A family opens into its pieces; a piece already found answers with treasure.
struct CollectionPage: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 760))
    @State private var family: CollectionFamily?
    @State private var chosen: String?
    @State private var breathing = false
    let onClose: () -> Void

    var body: some View {
        ZStack {
            PageBackdrop(level: game.level)
            ParchmentPage(title: family?.title ?? "Collections", emblem: family?.art, closeLabel: "Close collection", closeIdentifier: "collection.close", stage: stage, onClose: onClose) { grid in
                if let family { pieces(of: family, grid: grid) } else { families(grid) }
            }
            .id(family)
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("collection.gallery")
        .onAppear {
            stage.glints = CollectionFamily.allCases.indices.map { CGPoint(x: 180 + CGFloat($0 % 3) * 276, y: 560 + CGFloat($0 / 3) * 431) }
            guard !CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) else { return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { breathing = true }
        }
    }

    // MARK: Families

    /// Where the painting has its six cards.
    private static func place(_ index: Int) -> CGPoint { CGPoint(x: 217 + CGFloat(index % 3) * 275, y: 654 + CGFloat(index / 3) * 431) }

    private func families(_ grid: PageGrid) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(CollectionFamily.allCases.enumerated()), id: \.element) { index, item in
                familyCard(item, order: index, unit: grid.unit).modifier(DealtIn(order: index))
                    .position(grid.point(Self.place(index).x, Self.place(index).y))
            }
            let all = CollectionFamily.allCases.flatMap(entries)
            Text("\(all.filter(\.isFound).count) of \(all.count) found").cardLabel(46 * grid.unit)
                .accessibilityIdentifier("collection.count").position(grid.point(492, 1_352))
        }
    }

    private func familyCard(_ item: CollectionFamily, order: Int, unit: CGFloat) -> some View {
        let all = entries(item), found = all.filter(\.isFound).count
        return Button {
            stage.burst(x: Self.place(order).x, y: Self.place(order).y - 60, gems: 7, coins: 0, scale: 29, power: 0.8)
            GameHaptics.impact(.light)
            withAnimation(.easeOut(duration: 0.2)) { family = item; chosen = nil }
        } label: {
            ZStack(alignment: .topLeading) {
                Image("CollectionCard").resizable().shadow(color: Color(red: 0.40, green: 0.16, blue: 0.08).opacity(0.45), radius: 5, y: 4)
                Image("FXRays").resizable().frame(width: 290 * unit, height: 290 * unit).blendMode(.plusLighter).opacity(0.5).rotationEffect(.degrees(breathing ? 16 : -16)).position(x: 131 * unit, y: 142 * unit)
                Image(item.art).resizable().scaledToFit().frame(width: 208 * unit, height: 208 * unit)
                    .shadow(color: Color(red: 0.45, green: 0.14, blue: 0.40).opacity(0.5), radius: 5, y: 4)
                    .offset(y: (breathing == order.isMultiple(of: 2) ? -6 : 6) * unit).position(x: 131 * unit, y: 142 * unit)
                Text(item.title).cardLabel(45 * unit).frame(width: 236 * unit).position(x: 131 * unit, y: 288 * unit)
                CardPill(text: "\(found)/\(all.count)", size: CGSize(width: 194 * unit, height: 66 * unit), lettering: 42 * unit, isWhole: found == all.count).position(x: 131 * unit, y: 356 * unit)
            }
            .frame(width: 262 * unit, height: 418 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("\(item.title), \(found) of \(all.count) found")
        .accessibilityIdentifier("collection.family.\(item.rawValue)")
    }

    // MARK: One family

    private func pieces(of family: CollectionFamily, grid: PageGrid) -> some View {
        let all = entries(family), selected = all.first { $0.id == chosen } ?? all.first { $0.isFound } ?? all[0], unit = grid.unit
        let columns = Array(repeating: GridItem(.flexible(), spacing: 12 * unit), count: 3)
        return ZStack(alignment: .topLeading) {
            ScrollView(.vertical) {
                LazyVGrid(columns: columns, spacing: 14 * unit) {
                    ForEach(Array(all.enumerated()), id: \.element.id) { index, entry in tile(entry, order: index, isChosen: entry.id == selected.id, unit: unit).modifier(DealtIn(order: min(index, 8))) }
                }
                .padding(.vertical, 14 * unit).padding(.horizontal, 8 * unit)
            }
            .scrollIndicators(.visible)
            .scrollIndicatorsFlash(onAppear: true)
            .mask { ScrollFade(edge: 34 * unit) }
            .frame(width: 826 * unit, height: 744 * unit)
            .position(grid.point(492, 800))
            VStack(spacing: 0) {
                Text(selected.isFound ? selected.title : "Not found yet").cardLabel(50 * unit)
                Text(selected.detail).font(StoryFont.label(36 * unit)).foregroundStyle(Color(red: 0.36, green: 0.16, blue: 0.20)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.75)
            }
            .frame(width: 760 * unit, height: 132 * unit).position(grid.point(492, 1_244))
            Button { withAnimation(.easeOut(duration: 0.2)) { self.family = nil; chosen = nil } } label: {
                CardPill(text: "All collections", size: CGSize(width: 360 * unit, height: 88 * unit), lettering: 44 * unit).frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(StoryPressStyle())
            .accessibilityIdentifier("collection.back")
            .position(grid.point(492, 1_364))
        }
    }

    private func tile(_ entry: CollectionEntry, order: Int, isChosen: Bool, unit: CGFloat) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { chosen = entry.id }
            GameHaptics.impact(.light)
            if entry.isFound { stage.burst(x: 217 + CGFloat(order % 3) * 275, y: 600 + CGFloat(min(order / 3, 1)) * 350, gems: 6, coins: 0, scale: 27, power: 0.75) }
        } label: {
            tileFace(entry, isChosen: isChosen, unit: unit)
                .frame(width: 256 * unit, height: 334 * unit)
                .scaleEffect(isChosen ? 1.03 : 1)
                .shadow(color: isChosen ? Color(red: 0.72, green: 0.20, blue: 0.80).opacity(0.85) : Color(red: 0.40, green: 0.16, blue: 0.08).opacity(0.4), radius: isChosen ? 7 : 4, y: isChosen ? 0 : 3)
                .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(entry.isFound ? entry.title : "Not found yet")
        .accessibilityValue(entry.isFound ? "Found" : "Locked")
        .accessibilityHint(entry.detail)
        .accessibilityIdentifier("collection.\(entry.id)")
    }

    /// A small version of the painting's card: the piece, its name and whether it has been found.
    private func tileFace(_ entry: CollectionEntry, isChosen: Bool, unit: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Image("CollectionCard").resizable().saturation(entry.isFound ? 1 : 0.55)
            if entry.isFound {
                Image("FXRays").resizable().frame(width: 260 * unit, height: 260 * unit).blendMode(.plusLighter).opacity(0.5).rotationEffect(.degrees(breathing ? 14 : -14)).position(x: 128 * unit, y: 112 * unit)
                Image(entry.art).resizable().scaledToFit().frame(width: 186 * unit, height: 168 * unit).shadow(color: Color(red: 0.45, green: 0.14, blue: 0.40).opacity(0.55), radius: 5, y: 4)
                    .offset(y: isChosen && breathing ? -8 * unit : 0).position(x: 128 * unit, y: 112 * unit)
            } else {
                Image(entry.art).renderingMode(.template).resizable().scaledToFit().frame(width: 164 * unit, height: 164 * unit)
                    .foregroundStyle(Color(red: 0.42, green: 0.24, blue: 0.14).opacity(0.5)).position(x: 128 * unit, y: 112 * unit)
            }
            Text(entry.isFound ? entry.title : "?").cardLabel(34 * unit, lines: 2).multilineTextAlignment(.center).frame(width: 226 * unit, height: 74 * unit).position(x: 128 * unit, y: 234 * unit)
            CardPill(text: entry.isFound ? "Found" : "To find", size: CGSize(width: 170 * unit, height: 54 * unit), lettering: 34 * unit, isWhole: entry.isFound, isLit: entry.isFound).position(x: 128 * unit, y: 292 * unit)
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
            return PowerEntry.made.map { CollectionEntry(id: $0.id, art: $0.art, title: $0.title, detail: $0.detail, isFound: game.hasDiscovered($0.id)) }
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
