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
    /// The booster this card sells, if it is one.
    var booster: Booster? { Booster.allCases.first { "booster.\($0.rawValue)" == id } }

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

/// Every power gem and booster on the painted page. A picture on each card shows what it does; a tap brings
/// the card close. Boosters can be bought on the spot, three at a time, for the shop's price.
struct PowersPage: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 760))
    @State private var showsBoosters = false
    @State private var page: Int? = 0
    @State private var close: PowerEntry?
    @State private var floating = false
    @State private var bagged: Booster?
    @State private var note: String?
    @State private var refusals = 0
    let onClose: () -> Void

    var body: some View {
        GalleryPage(title: "Power-Ups", emblem: "RocketVertical", closeLabel: "Close panel", closeIdentifier: "atlas.dock.sheet.close", stage: stage, onClose: onClose) { grid, extra in
            let shelf = GalleryShelf(extra: extra), entries = showsBoosters ? PowerEntry.bought : PowerEntry.made
            GalleryPages(items: entries, grid: grid, shelf: shelf, page: $page) { entry, order in
                if let booster = entry.booster { boosterCard(entry, booster, order: order, shelf: shelf, unit: grid.unit) } else { boardCard(entry, order: order, shelf: shelf, unit: grid.unit) }
            }
            .id(showsBoosters)
            tab("Board", art: "PrismaticSurge", isOn: !showsBoosters, id: "powers.tab.board", unit: grid.unit) { showsBoosters = false }.position(grid.point(282, shelf.foot + 16))
            GalleryDots(count: (entries.count + 5) / 6, current: page ?? 0, unit: grid.unit).position(grid.point(508, shelf.foot + 16))
            tab("Boosters", art: "BoosterRockets", isOn: showsBoosters, id: "powers.tab.boosters", unit: grid.unit) { showsBoosters = true }.position(grid.point(736, shelf.foot + 16))
            if let close {
                GallerySpotlight(art: close.art, title: close.title, detail: close.detail, rule: close.rule, unit: grid.unit) { bring(nil) }.position(grid.point(509, shelf.middle))
            }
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
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { floating = true }
        }
    }

    private func bring(_ entry: PowerEntry?) {
        GameHaptics.impact(.light)
        withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.72)) { close = entry }
    }

    private func tab(_ title: String, art: String, isOn: Bool, id: String, unit: CGFloat, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.18)) { action(); page = 0; close = nil }
            GameHaptics.impact(.light)
        } label: {
            HStack(spacing: 4 * unit) {
                Image(art).resizable().scaledToFit().frame(width: 92 * unit, height: 92 * unit).scaleEffect(isOn ? 1.12 : 0.95)
                StallWords(text: title, points: 46 * unit)
            }
            .frame(width: 290 * unit, height: 92 * unit)
            .background { Image(isOn ? "GalleryTabOn" : "GalleryTab").resizable().frame(width: 314 * unit, height: 108 * unit).shadow(color: .black.opacity(0.35), radius: 3, y: 3) }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    private func boardCard(_ entry: PowerEntry, order: Int, shelf: GalleryShelf, unit: CGFloat) -> some View {
        Button { bring(entry) } label: {
            GalleryCard(art: entry.art, title: entry.title, size: shelf.card, unit: unit, isFloating: floating == order.isMultiple(of: 2), footing: 134) {
                RulePicture(name: entry.rule, width: 242 * unit)
            }
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("\(entry.title). \(entry.detail)")
        .accessibilityIdentifier("powers.\(entry.id)")
    }

    private func boosterCard(_ entry: PowerEntry, _ booster: Booster, order: Int, shelf: GalleryShelf, unit: CGFloat) -> some View {
        let owned = game.stock(of: booster), cost = game.price(booster.packCost)
        return Button { bring(entry) } label: {
            GalleryCard(art: entry.art, title: entry.title, size: shelf.card, unit: unit, isFloating: floating == order.isMultiple(of: 2)) { Color.clear.frame(width: 1, height: 1) }
                .overlay(alignment: .topLeading) { StallWords(text: "+\(Booster.packSize)", points: 56 * unit).fixedSize().offset(x: 20 * unit, y: 14 * unit) }
                .overlay(alignment: .topTrailing) {
                    StallWords(text: "\(owned)", points: 42 * unit).frame(width: 66 * unit, height: 66 * unit)
                        .background { Image("GalleryBadge").resizable().frame(width: 86 * unit, height: 86 * unit) }
                        .saturation(owned > 0 ? 1 : 0.25).offset(x: 2 * unit, y: -4 * unit)
                }
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("\(entry.title). \(entry.detail) You own \(owned).")
        .accessibilityIdentifier("powers.\(entry.id)")
        .overlay(alignment: .bottom) {
            Button { buy(booster) } label: {
                GalleryPill(unit: unit, isLit: game.canAfford(cost)) {
                    Image(cost.art).resizable().scaledToFit().frame(width: 44 * unit, height: 44 * unit)
                    StallWords(text: cost.amount.formatted(), points: 40 * unit, rim: Color(red: 0.07, green: 0.29, blue: 0.04))
                }
                .frame(width: 220 * unit, height: max(44, 96 * unit)).contentShape(Rectangle())
            }
            .buttonStyle(StoryPressStyle())
            .padding(.bottom, 62 * unit - max(44, 96 * unit) / 2)
            .accessibilityLabel("Buy \(Booster.packSize) \(entry.title) for \(cost.amount) \(cost.name). You own \(owned).")
            .accessibilityIdentifier("powers.buy.\(booster.rawValue)")
        }
        .scaleEffect(bagged == booster ? 1.07 : 1)
    }

    private func buy(_ booster: Booster) {
        guard game.buyPack(of: booster) else {
            let short = booster.packCost - game.coins
            withAnimation { note = short > 0 ? "You need \(short.formatted()) more coins" : "Your bag is full" }
            refusals += 1
            return
        }
        GameHaptics.impact(.medium)
        stage.sparkle(x: 509, y: 900, count: 26)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.45)) { bagged = booster }
        Task { try? await Task.sleep(for: .milliseconds(420)); withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { bagged = nil } }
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
    case obstacles, gems, powers, artifacts, companions, locks

    var id: String { rawValue }
    var title: String { self == .powers ? "Power Gems" : rawValue.capitalized }
    /// The painting's own pieces, where it has one for the family.
    var art: String {
        switch self {
        case .obstacles: return "GalleryBloom"
        case .gems: return "GalleryCrystals"
        case .powers: return "PrismaticSurge"
        case .artifacts: return "GalleryStar"
        case .companions: return "GalleryButterfly"
        case .locks: return "LockIce"
        }
    }
}

/// The Collections page, as the owner painted it: six families, each with what has really been found.
/// A family opens into its pieces, six to a page, and a tap brings one close.
struct CollectionPage: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 760))
    @State private var family: CollectionFamily?
    @State private var page: Int? = 0
    @State private var close: CollectionEntry?
    @State private var floating = false
    let onClose: () -> Void

    var body: some View {
        GalleryPage(title: family?.title ?? "Collections", emblem: family?.art ?? "GalleryStar", closeLabel: "Close collection", closeIdentifier: "collection.close", stage: stage, onClose: onClose) { grid, extra in
            let shelf = GalleryShelf(extra: extra)
            if let family { pieces(of: family, grid: grid, shelf: shelf) } else { families(grid, shelf) }
        }
        .id(family)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("collection.gallery")
        .onAppear {
            guard !CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) else { return }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { floating = true }
        }
    }

    // MARK: Families

    private func families(_ grid: PageGrid, _ shelf: GalleryShelf) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(CollectionFamily.allCases.enumerated()), id: \.element) { index, item in
                familyCard(item, order: index, shelf: shelf, unit: grid.unit).modifier(DealtIn(order: index))
                    .position(grid.point(shelf.place(index).x, shelf.place(index).y))
            }
        }
    }

    private func familyCard(_ item: CollectionFamily, order: Int, shelf: GalleryShelf, unit: CGFloat) -> some View {
        let all = entries(item), found = all.filter(\.isFound).count, place = shelf.place(order)
        return Button {
            stage.burst(x: place.x, y: place.y - 60, gems: 7, coins: 0, scale: 29, power: 0.8)
            GameHaptics.impact(.light)
            withAnimation(.easeOut(duration: 0.2)) { family = item; page = 0; close = nil }
        } label: {
            GalleryCard(art: item.art, title: item.title, size: shelf.card, unit: unit, isFloating: floating == order.isMultiple(of: 2)) {
                GalleryPill(unit: unit) {
                    StallWords(text: "\(found)/\(all.count)", points: 44 * unit, rim: Color(red: 0.07, green: 0.29, blue: 0.04))
                    if found == all.count { Image(systemName: "checkmark").font(.system(size: 30 * unit, weight: .black)).foregroundStyle(Color.white) }
                }
            }
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("\(item.title), \(found) of \(all.count) found")
        .accessibilityIdentifier("collection.family.\(item.rawValue)")
    }

    // MARK: One family

    private func pieces(of family: CollectionFamily, grid: PageGrid, shelf: GalleryShelf) -> some View {
        let all = entries(family), unit = grid.unit, count = (all.count + 5) / 6, touch: CGFloat = max(44, 146 * unit)
        return ZStack(alignment: .topLeading) {
            GalleryPages(items: all, grid: grid, shelf: shelf, page: $page) { entry, order in tile(entry, order: order, shelf: shelf, unit: unit) }
            if count > 1 { GalleryDots(count: count, current: page ?? 0, unit: unit).position(grid.point(509, shelf.foot + 10)) }
            Button { withAnimation(.easeOut(duration: 0.2)) { self.family = nil; close = nil } } label: {
                Image("GalleryBack").resizable().scaledToFit().frame(width: 146 * unit, height: 146 * unit).shadow(color: .black.opacity(0.4), radius: 4, y: 3).frame(width: touch, height: touch).contentShape(Circle())
            }
            .buttonStyle(StoryPressStyle())
            .accessibilityLabel("All collections")
            .accessibilityIdentifier("collection.back")
            .position(grid.point(112, 296))
            if let close {
                GallerySpotlight(art: close.art, title: close.isFound ? close.title : "Not found yet", detail: close.detail, rule: close.rule, isKnown: close.isFound, unit: unit) { bring(nil) }
                    .position(grid.point(509, shelf.middle))
            }
        }
    }

    private func bring(_ entry: CollectionEntry?) {
        GameHaptics.impact(.light)
        withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.72)) { close = entry }
    }

    private func tile(_ entry: CollectionEntry, order: Int, shelf: GalleryShelf, unit: CGFloat) -> some View {
        Button {
            bring(entry)
            if entry.isFound { stage.burst(x: 509, y: shelf.middle - 200, gems: 8, coins: 0, scale: 30, power: 0.8) }
        } label: {
            GalleryCard(art: entry.art, title: entry.isFound ? entry.title : "", size: shelf.card, unit: unit, isKnown: entry.isFound, isFloating: floating == order.isMultiple(of: 2)) {
                GalleryPill(unit: unit, isLit: entry.isFound) {
                    if entry.isFound { Image(systemName: "checkmark").font(.system(size: 42 * unit, weight: .black)).foregroundStyle(Color.white).shadow(color: Color(red: 0.07, green: 0.29, blue: 0.04), radius: 1, y: 1) } else { Image("NodeLock").resizable().scaledToFit().frame(width: 66 * unit, height: 66 * unit) }
                }
            }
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
        (3, "GalleryBloom"), (5, "CurrencyDiamond"), (7, "AtlasLantern"), (10, "KitMedallionRuby"),
        (13, "GalleryCrystals"), (15, "NavMap"), (17, "GalleryStar"), (20, "NavCastle"),
        (23, "GalleryButterfly"), (25, "HomeStar"), (27, "GalleryElixir"), (30, "GalleryCrown")
    ]
}
