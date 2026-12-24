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

/// The approved Collection painting: golden tiles fill as the player meets each thing.
struct CollectionPage: View {
    enum Tab: String, CaseIterable, Identifiable {
        case gems, powers, artifacts
        var id: String { rawValue }
        var title: String { self == .gems ? "Gems" : (self == .powers ? "Power-Ups" : "Artifacts") }
    }

    @EnvironmentObject private var game: GameSession
    @State private var tab: Tab = .gems
    @State private var chosen: String?
    let onClose: () -> Void

    var body: some View {
        let entries = entries(for: tab)
        let selected = entries.first { $0.id == chosen } ?? entries.first { $0.isFound } ?? entries[0]
        ZStack {
            PageBackdrop(level: game.level)
            PaintedPage(painting: .collection, title: "Collection", closeLabel: "Close collection", closeIdentifier: "collection.close", onClose: onClose) { grid in
                ForEach(Array(Tab.allCases.enumerated()), id: \.element) { index, item in
                    PaintedTab(title: item.title, on: "CollectTabOn", off: "CollectTabOff", isOn: tab == item,
                               size: CGSize(width: 318 * grid.unit, height: 142 * grid.unit), lettering: 54 * grid.unit,
                               identifier: "collection.tab.\(item.rawValue)") { tab = item; chosen = nil }
                        .position(grid.point(290 + CGFloat(index) * 336, 388))
                }
                ScrollView(.vertical) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14 * grid.unit), count: 4), spacing: 18 * grid.unit) {
                        ForEach(entries) { entry in tile(entry, isChosen: entry.id == selected.id, unit: grid.unit) }
                    }
                    .padding(.vertical, 10 * grid.unit)
                }
                .scrollIndicators(.hidden)
                .frame(width: 1_010 * grid.unit, height: 790 * grid.unit)
                .position(grid.point(622, 932))
                Text("\(entries.filter(\.isFound).count) of \(entries.count) found")
                    .font(StoryFont.label(42 * grid.unit))
                    .foregroundStyle(StoryPalette.gold)
                    .shadow(color: Color(red: 0.25, green: 0.08, blue: 0.02).opacity(0.8), radius: 1, y: 1)
                    .accessibilityIdentifier("collection.count")
                    .position(grid.point(622, 506))
                caption(selected, unit: grid.unit)
                    .position(grid.point(622, 1_412))
            }
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("collection.gallery")
    }

    private func tile(_ entry: CollectionEntry, isChosen: Bool, unit: CGFloat) -> some View {
        Button { withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { chosen = entry.id } } label: {
            ZStack {
                Image(entry.isFound ? "CollectTile" : "CollectEmpty").resizable()
                if entry.isFound {
                    Image(entry.art).resizable().scaledToFit().padding(30 * unit).shadow(color: Color(red: 0.45, green: 0.20, blue: 0.02).opacity(0.55), radius: 5 * unit, y: 6 * unit)
                    Image("CollectCheck").resizable().frame(width: 66 * unit, height: 66 * unit)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing).offset(x: 8 * unit, y: 6 * unit)
                } else {
                    Image(entry.art).renderingMode(.template).resizable().scaledToFit().padding(38 * unit)
                        .foregroundStyle(Color(red: 0.42, green: 0.24, blue: 0.14).opacity(0.62))
                }
            }
            .frame(height: 244 * unit)
            .scaleEffect(isChosen ? 1.05 : 1)
            .shadow(color: isChosen ? StoryPalette.gold.opacity(0.9) : .clear, radius: 14 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(entry.isFound ? entry.title : "Not found yet")
        .accessibilityValue(entry.isFound ? "Found" : "Locked")
        .accessibilityHint(entry.detail)
        .accessibilityIdentifier("collection.\(entry.id)")
    }

    private func caption(_ entry: CollectionEntry, unit: CGFloat) -> some View {
        VStack(spacing: 4 * unit) {
            Text(entry.isFound ? entry.title : "Not found yet").pageTitle(58 * unit, rim: Color(red: 0.36, green: 0.14, blue: 0.05)).minimumScaleFactor(0.7)
            Text(entry.detail)
                .font(StoryFont.label(42 * unit))
                .foregroundStyle(Color(red: 1, green: 0.95, blue: 0.86))
                .shadow(color: Color(red: 0.25, green: 0.08, blue: 0.02).opacity(0.8), radius: 1, y: 1)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
        .frame(width: 980 * unit, height: 170 * unit)
    }

    private func entries(for tab: Tab) -> [CollectionEntry] {
        switch tab {
        case .gems:
            return GemKind.allCases.map {
                CollectionEntry(id: "jewel.\($0)", art: $0.artName, title: "\($0)".capitalized, detail: "Clear a \($0) on any board.", isFound: game.hasDiscovered("jewel.\($0)"))
            } + LockKind.allCases.map {
                CollectionEntry(id: "lock.\($0.rawValue)", art: $0.artName, title: $0.displayName, detail: $0.rule, isFound: game.hasDiscovered("lock.\($0.rawValue)"))
            } + BlockerKind.allCases.map {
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
        }
    }

    /// One keepsake for each of the twelve restored landmarks.
    private static let artifacts: [(Int, String)] = [
        (3, "BlossomObjective"), (5, "AtlasRune1"), (7, "AtlasLantern"), (10, "KitMedallionRuby"),
        (13, "FXCrystalA"), (15, "AtlasRune2"), (17, "StarReward"), (20, "KitMedallionSapphire"),
        (23, "CurrencyGem"), (25, "AtlasRune3"), (27, "OverdriveEmblem"), (30, "ShopRoyalChest")
    ]
}
