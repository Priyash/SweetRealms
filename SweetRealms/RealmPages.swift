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
        PowerEntry(id: "power.bomb", art: "BoosterBomb", title: "Jewel Bomb", detail: "Match in an L. Explodes a 3 × 3 area."),
        PowerEntry(id: "power.star", art: "StarCrystal", title: "Star Crystal", detail: "Match in a T or plus. Clears a row and a column."),
        PowerEntry(id: "power.prism", art: "RainbowPrism", title: "Rainbow Prism", detail: "Match 5 in a line. Clears one colour."),
        PowerEntry(id: "power.swirl", art: "SwirlOrb", title: "Swirl Orb", detail: "Match 5 with a line crossing it. Clears two colours."),
        PowerEntry(id: "power.heartlight", art: "HeartlightWrappedJewel", title: "Heartlight Jewel", detail: "Match a 2 × 2 square. A wide double blast."),
        PowerEntry(id: "power.butterfly", art: "ButterflyJewel", title: "Butterfly", detail: "Chain 4 cascades. Flies to 3 jewels you need."),
        PowerEntry(id: "reward.prismaticSurge", art: "PrismaticSurge", title: "Prismatic Surge", detail: "Fill the rainbow bar. Plants power-ups."),
        PowerEntry(id: "reward.heartlightOverdrive", art: "HeartlightOverdrive", title: "Overdrive", detail: "Fire 3 power-ups in one turn. Multiplies score.")
    ]
    static let bought: [PowerEntry] = Booster.allCases.map { PowerEntry(id: "booster.\($0.rawValue)", art: $0.artName, title: $0.title, detail: $0.detail) }
}

/// The approved Power-Ups painting: glowing pieces, two across, with their real rules.
struct PowersPage: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsBoosters = false
    @State private var breathing = false
    let onClose: () -> Void

    var body: some View {
        ZStack {
            PageBackdrop(level: game.level)
            PaintedPage(painting: .powers, title: "Power-Ups", closeLabel: "Close panel", closeIdentifier: "atlas.dock.sheet.close", onClose: onClose) { grid in
                HStack(spacing: 24 * grid.unit) {
                    PaintedTab(title: "On the Board", on: "ShopTabOn", off: "ShopTabOff", isOn: !showsBoosters, size: CGSize(width: 410 * grid.unit, height: 118 * grid.unit),
                               lettering: 50 * grid.unit, identifier: "powers.tab.board") { showsBoosters = false }
                    PaintedTab(title: "Boosters", on: "ShopTabOn", off: "ShopTabOff", isOn: showsBoosters, size: CGSize(width: 410 * grid.unit, height: 118 * grid.unit),
                               lettering: 50 * grid.unit, identifier: "powers.tab.boosters") { showsBoosters = true }
                }
                .position(grid.point(600, 372))
                ScrollView(.vertical) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10 * grid.unit), GridItem(.flexible())], spacing: 26 * grid.unit) {
                        ForEach(showsBoosters ? PowerEntry.bought : PowerEntry.made) { entry in card(entry, unit: grid.unit) }
                    }
                    .padding(.vertical, 18 * grid.unit)
                }
                .scrollIndicators(.hidden)
                .frame(width: 980 * grid.unit, height: 1_040 * grid.unit)
                .position(grid.point(600, 965))
            }
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("atlas.powerUps.sheet")
        .onAppear {
            guard !reduceMotion, !PowerSaving.enabled, !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { breathing = true }
        }
    }

    private func card(_ entry: PowerEntry, unit: CGFloat) -> some View {
        let owned = Booster.allCases.first { "booster.\($0.rawValue)" == entry.id }.map { game.stock(of: $0) } ?? 0
        return VStack(spacing: 6 * unit) {
            ZStack {
                Image("FXGlow").resizable().frame(width: 400 * unit, height: 400 * unit)
                    .blendMode(.plusLighter).opacity(breathing ? 0.85 : 0.5).scaleEffect(breathing ? 1.06 : 0.92)
                Image(entry.art).resizable().scaledToFit().frame(width: 268 * unit, height: 268 * unit)
                    .shadow(color: Color(red: 0.78, green: 0.42, blue: 1), radius: 12 * unit)
                    .offset(y: breathing ? -5 * unit : 5 * unit)
                    .overlay(alignment: .bottomTrailing) {
                        if owned > 0 { Text("×\(owned)").storyLettering(46 * unit, color: StoryPalette.gold) }
                    }
            }
            .frame(width: 300 * unit, height: 292 * unit)
            Text(entry.title).pageTitle(56 * unit).minimumScaleFactor(0.7)
            Text(entry.detail)
                .font(StoryFont.label(43 * unit))
                .foregroundStyle(Color(red: 0.95, green: 0.92, blue: 1))
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .minimumScaleFactor(0.8)
                .frame(width: 440 * unit, height: 138 * unit, alignment: .top)
        }
        .frame(maxWidth: .infinity)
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
        case .gems: return "TurnRuby00"
        case .powers: return "PrismaticSurge"
        case .locks: return "LockIce"
        case .obstacles: return "StoneBlossom"
        case .artifacts: return "AtlasLantern"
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
            ParchmentPage(title: family?.title ?? "Collections", emblem: "NavCollection", closeLabel: "Close collection", closeIdentifier: "collection.close", stage: stage, onClose: onClose) { grid in
                if let family { pieces(of: family, grid: grid) } else { families(grid) }
            }
            .id(family)
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("collection.gallery")
        .onAppear {
            stage.glints = CollectionFamily.allCases.indices.map { CGPoint(x: 210 + CGFloat($0 % 3) * 348, y: 720 + CGFloat($0 / 3) * 590) }
            guard !CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) else { return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { breathing = true }
        }
    }

    // MARK: Families

    private func families(_ grid: PageGrid) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(CollectionFamily.allCases.enumerated()), id: \.element) { index, item in
                familyCard(item, order: index, unit: grid.unit).modifier(DealtIn(order: index))
                    .position(grid.point(272 + CGFloat(index % 3) * 348, 810 + CGFloat(index / 3) * 590))
            }
            let all = CollectionFamily.allCases.flatMap(entries)
            Text("\(all.filter(\.isFound).count) of \(all.count) found").pageLabel(58 * grid.unit)
                .accessibilityIdentifier("collection.count").position(grid.point(620, 1_752))
        }
    }

    private func familyCard(_ item: CollectionFamily, order: Int, unit: CGFloat) -> some View {
        let all = entries(item), found = all.filter(\.isFound).count, isWhole = found == all.count
        return Button {
            stage.burst(x: 272 + CGFloat(order % 3) * 348, y: 740 + CGFloat(order / 3) * 590, gems: 7, coins: 0, scale: 36, power: 0.8)
            GameHaptics.impact(.light)
            withAnimation(.easeOut(duration: 0.2)) { family = item; chosen = nil }
        } label: {
            ZStack(alignment: .topLeading) {
                Image("PageItemCard").resizable().shadow(color: Color(red: 0.35, green: 0.12, blue: 0.10).opacity(0.45), radius: 6, y: 5)
                Image("FXRays").resizable().frame(width: 340 * unit, height: 340 * unit).blendMode(.plusLighter).opacity(0.5).rotationEffect(.degrees(breathing ? 16 : -16)).position(x: 164 * unit, y: 186 * unit)
                Image(item.art).resizable().scaledToFit().frame(width: 238 * unit, height: 230 * unit)
                    .shadow(color: Color(red: 0.45, green: 0.14, blue: 0.40).opacity(0.55), radius: 6, y: 5)
                    .offset(y: (breathing == order.isMultiple(of: 2) ? -8 : 8) * unit).position(x: 164 * unit, y: 184 * unit)
                Text(item.title).pageLabel(56 * unit).minimumScaleFactor(0.6).frame(width: 290 * unit).position(x: 164 * unit, y: 352 * unit)
                HStack(spacing: 8 * unit) {
                    Text("\(found)/\(all.count)").storyLettering(48 * unit, rim: Color(red: 0.10, green: 0.34, blue: 0.05)).monospacedDigit()
                    if isWhole { Image(systemName: "checkmark").font(.system(size: 34 * unit, weight: .black)).foregroundStyle(.white) }
                }
                .frame(width: 232 * unit, height: 80 * unit).background { PaintedPill(art: "MenuPillGreen") }
                .position(x: 164 * unit, y: 450 * unit)
            }
            .frame(width: 328 * unit, height: 532 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("\(item.title), \(found) of \(all.count) found")
        .accessibilityIdentifier("collection.family.\(item.rawValue)")
    }

    // MARK: One family

    private func pieces(of family: CollectionFamily, grid: PageGrid) -> some View {
        let all = entries(family), selected = all.first { $0.id == chosen } ?? all.first { $0.isFound } ?? all[0], unit = grid.unit
        return ZStack(alignment: .topLeading) {
            ScrollView(.vertical) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 18 * unit), count: 3), spacing: 22 * unit) {
                    ForEach(Array(all.enumerated()), id: \.element.id) { index, entry in tile(entry, order: index, isChosen: entry.id == selected.id, unit: unit).modifier(DealtIn(order: min(index, 8))) }
                }
                .padding(.vertical, 16 * unit).padding(.horizontal, 10 * unit)
            }
            .scrollIndicators(.hidden)
            .frame(width: 1_030 * unit, height: 900 * unit)
            .position(grid.point(620, 966))
            VStack(spacing: 2 * unit) {
                Text(selected.isFound ? selected.title : "Not found yet").pageLabel(66 * unit).minimumScaleFactor(0.7)
                Text(selected.detail).font(StoryFont.label(46 * unit)).foregroundStyle(StoryPalette.inkSoft).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.75)
            }
            .frame(width: 960 * unit, height: 190 * unit).position(grid.point(620, 1_530))
            Button { withAnimation(.easeOut(duration: 0.2)) { self.family = nil; chosen = nil } } label: {
                Text("All collections").storyLettering(50 * unit).frame(width: 470 * unit, height: 112 * unit).background { Image("DockPlate").resizable() }.frame(minHeight: 44).contentShape(Capsule())
            }
            .buttonStyle(StoryPressStyle())
            .accessibilityIdentifier("collection.back")
            .position(grid.point(620, 1_700))
        }
    }

    private func tile(_ entry: CollectionEntry, order: Int, isChosen: Bool, unit: CGFloat) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { chosen = entry.id }
            GameHaptics.impact(.light)
            if entry.isFound { stage.burst(x: 280 + CGFloat(order % 3) * 340, y: 660 + CGFloat(order / 3) * 318, gems: 6, coins: 0, scale: 34, power: 0.75) }
        } label: {
            ZStack {
                Image("PageItemCard").resizable().saturation(entry.isFound ? 1 : 0.35).opacity(entry.isFound ? 1 : 0.8)
                if entry.isFound {
                    Image(entry.art).resizable().scaledToFit().padding(42 * unit).shadow(color: Color(red: 0.45, green: 0.20, blue: 0.02).opacity(0.55), radius: 5 * unit, y: 6 * unit)
                        .offset(y: isChosen && breathing ? -8 * unit : 0)
                    Image("CollectCheck").resizable().frame(width: 74 * unit, height: 74 * unit)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing).offset(x: 4 * unit, y: 4 * unit)
                } else {
                    Image(entry.art).renderingMode(.template).resizable().scaledToFit().padding(56 * unit)
                        .foregroundStyle(Color(red: 0.42, green: 0.24, blue: 0.14).opacity(0.55))
                }
            }
            .frame(height: 296 * unit)
            .scaleEffect(isChosen ? 1.05 : 1)
            .shadow(color: isChosen ? Color(red: 0.72, green: 0.20, blue: 0.80).opacity(0.8) : .clear, radius: 16 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(entry.isFound ? entry.title : "Not found yet")
        .accessibilityValue(entry.isFound ? "Found" : "Locked")
        .accessibilityHint(entry.detail)
        .accessibilityIdentifier("collection.\(entry.id)")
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
        (3, "BlossomObjective"), (5, "AtlasRune1"), (7, "AtlasLantern"), (10, "KitMedallionRuby"),
        (13, "FXCrystalA"), (15, "AtlasRune2"), (17, "StarReward"), (20, "KitMedallionSapphire"),
        (23, "CurrencyGem"), (25, "AtlasRune3"), (27, "OverdriveEmblem"), (30, "ShopRoyal")
    ]
}
