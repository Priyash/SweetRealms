import GameCore
import SwiftUI

/// Dims the page and brings one card close. Shared by every framed page.
struct CloseUp<Card: View>: View {
    let grid: PanelGrid
    let onClose: () -> Void
    @ViewBuilder let card: () -> Card
    var body: some View {
        ZStack {
            Color(red: 0.06, green: 0.03, blue: 0.18).opacity(0.62).frame(width: grid.size.width * 3, height: grid.size.height * 3).contentShape(Rectangle()).onTapGesture(perform: onClose).accessibilityHidden(true)
            card()
        }
        .position(x: grid.origin.x + grid.size.width / 2, y: grid.origin.y + grid.size.height * 0.53)
        .transition(.opacity)
    }
}

// MARK: Power Gems and Power-Ups

/// The gems made on the board and the boosters in the bag, on the owner's panel. Each stands on its own stone with
/// its real number. A tap brings it close, with a picture of what it does; boosters can be bought there.
struct PowersPage: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 844))
    @State private var showsBoosters = true
    @State private var page: Int? = 0
    @State private var close: PowerEntry?
    @State private var floating = false
    @State private var note: String?
    @State private var refusals = 0
    let onGo: (RealmPlace) -> Void

    private var entries: [PowerEntry] { showsBoosters ? PowerEntry.bought : PowerEntry.made }

    var body: some View {
        PanelPage(skin: .violet, title: showsBoosters ? "Power-Ups" : "Power Gems", chosen: .powers, footerRoom: 44, closeIdentifier: "atlas.dock.sheet.close", stage: stage, onGo: onGo) { grid in
            banner(grid.unit).position(grid.point(566, 366))
            shelf(grid).id(showsBoosters)
            RealmButton(title: showsBoosters ? "Equip" : "Play", width: 740 * grid.unit, identifier: "powers.play", label: showsBoosters ? "Equip power-ups in a level" : "Use power gems in a level") { onGo(.play) }.position(grid.point(566, 1_202 + grid.extra))
            if let close { closeUp(close, grid) }
            if let note { StallNote(text: note).accessibilityIdentifier("powers.note").position(grid.point(566, 1_202 + grid.extra)) }
        } footer: { frame, y in
            let unit = frame.unit
            PanelTab(title: "Power-Ups", art: "BoosterStarWand", isOn: showsBoosters, width: 132 * unit, unit: unit, identifier: "powers.tab.boosters") { show(boosters: true) }.position(x: frame.middle - 112 * unit, y: y)
            PanelDots(count: Paging.pages(entries.count), current: page ?? 0, unit: unit).position(x: frame.middle, y: y)
            PanelTab(title: "Power Gems", art: "SwirlOrb", isOn: !showsBoosters, width: 132 * unit, unit: unit, identifier: "powers.tab.board") { show(boosters: false) }.position(x: frame.middle + 112 * unit, y: y)
        }
        .id(showsBoosters)
        .task(id: refusals) {
            guard refusals > 0 else { return }
            try? await Task.sleep(for: .seconds(ProcessInfo.processInfo.arguments.contains("--uitesting") ? 20 : 2.2))
            withAnimation { note = nil }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("atlas.powerUps.sheet")
        .onAppear {
            guard !CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) else { return }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { floating = true }
        }
    }

    private func show(boosters: Bool) {
        guard boosters != showsBoosters else { return }
        showsBoosters = boosters
        page = 0
        close = nil
    }

    private func bring(_ entry: PowerEntry?) {
        GameHaptics.impact(.light)
        withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.72)) { close = entry }
    }

    private func banner(_ unit: CGFloat) -> some View {
        StallWords(text: showsBoosters ? "Boost Your Adventure!" : "Special Gems with Magical Powers!", points: 47 * unit, rim: Color(red: 0.13, green: 0.02, blue: 0.24))
            .frame(width: 590 * unit, height: 92 * unit)
            .background { Image("PanelBanner").resizable().frame(width: 684 * unit, height: 92 * unit) }
    }

    /// Rows and columns of the painting. A stretched panel gives each row half of what it gained.
    private func shelf(_ grid: PanelGrid) -> some View {
        let unit = grid.unit, pitch: CGFloat = 318 + grid.extra / 2, scale: CGFloat = min(1.14, pitch / 318)
        let size = CGSize(width: 976 * unit, height: pitch * 2 * unit)
        return PanelShelf(items: entries, size: size, place: { index in
            CGPoint(x: (172 + CGFloat(index % 3) * 321.5) * unit, y: (CGFloat(index / 3) + 0.5) * pitch * unit)
        }, page: $page) { entry, order in
            stone(entry, order: order, pitch: pitch, scale: scale, unit: unit)
        }
        .position(grid.point(566, 1_100 + grid.extra - pitch))
    }

    /// A gem or booster over its stone.
    private func stone(_ entry: PowerEntry, order: Int, pitch: CGFloat, scale: CGFloat, unit: CGFloat) -> some View {
        let count = entry.booster.map { game.stock(of: $0) } ?? game.timesMade(entry)
        let foot: CGFloat = pitch / 2 - 44, lift: CGFloat = floating == order.isMultiple(of: 2) ? -7 : 5, side: CGFloat = 228 * scale
        return Button { bring(entry) } label: {
            ZStack {
                Image("PanelPedestal").resizable().frame(width: 270 * unit, height: 70 * unit).shadow(color: Color(red: 0.62, green: 0.34, blue: 1).opacity(0.9), radius: 16 * unit).offset(y: (foot - 64) * unit)
                Image(entry.art).resizable().scaledToFit().frame(width: side * unit, height: side * unit)
                    .saturation(count > 0 ? 1 : 0.6)
                    .shadow(color: Color(red: 0.86, green: 0.52, blue: 1).opacity(0.95), radius: 11 * unit)
                    .offset(y: (foot - 68 - side * 0.44 + lift) * unit)
                Image("PanelLabel").resizable().frame(width: 306 * unit, height: 74 * unit).shadow(color: .black.opacity(0.4), radius: 6 * unit, y: 5 * unit)
                    .overlay { Text(entry.label).font(StoryFont.price(39 * unit)).foregroundStyle(Color(red: 0.20, green: 0.05, blue: 0.10)).lineLimit(1).minimumScaleFactor(0.6).frame(width: 232 * unit) }
                    .offset(y: foot * unit)
                CountBadge(text: "x\(count)", width: 122 * unit).offset(x: 74 * unit, y: (foot - 74) * unit)
            }
            .frame(width: 318 * unit, height: pitch * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("\(entry.title). \(entry.detail) " + (entry.booster == nil ? "Made \(count) times." : "You own \(count)."))
        .accessibilityIdentifier("powers.\(entry.id)")
    }

    private func closeUp(_ entry: PowerEntry, _ grid: PanelGrid) -> some View {
        CloseUp(grid: grid, onClose: { bring(nil) }) {
            PanelSpotlight(art: entry.art, title: entry.title, detail: entry.detail, rule: entry.rule, unit: grid.size.width / 407, onClose: { bring(nil) }) {
                if let booster = entry.booster { buyButton(booster, unit: grid.unit) } else if let helper = StartHelper.allCases.first(where: { $0.entry == entry.id }) { startButton(helper, unit: grid.unit) }
            }
        }
    }

    /// Power gems are made on the board. Three of them can also be bought for the start of a level, on the level card.
    private func startButton(_ helper: StartHelper, unit: CGFloat) -> some View {
        let width: CGFloat = 600 * unit, height: CGFloat = width * 443 / 1_481, rim = Color(red: 0.05, green: 0.28, blue: 0.04)
        return Button { onGo(.play) } label: {
            HStack(spacing: 12 * unit) {
                StallWords(text: "Start", points: 58 * unit, rim: rim)
                Image("CurrencyCoin").resizable().scaledToFit().frame(width: 54 * unit, height: 54 * unit)
                StallWords(text: helper.cost.formatted(), points: 54 * unit, rim: rim)
            }
            .offset(y: height * 0.08)
            .frame(width: width * 0.82, height: max(44, height))
            .frame(width: width)
            .background { Image("PanelButton").resizable().frame(width: width, height: height) }
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Start a level with a \(helper.title) for \(helper.cost) coins. Choose it on the level card.")
        .accessibilityIdentifier("powers.start.\(helper.rawValue)")
    }

    private func buyButton(_ booster: Booster, unit: CGFloat) -> some View {
        let cost = game.price(booster.packCost), rim = Color(red: 0.05, green: 0.28, blue: 0.04), width: CGFloat = 600 * unit, height: CGFloat = width * 443 / 1_481
        return Button { buy(booster) } label: {
            HStack(spacing: 14 * unit) {
                StallWords(text: "+\(Booster.packSize)", points: 62 * unit, rim: rim)
                Image(cost.art).resizable().scaledToFit().frame(width: 66 * unit, height: 66 * unit)
                StallWords(text: cost.amount.formatted(), points: 58 * unit, rim: rim)
            }
            .offset(y: height * 0.08)
            .frame(width: width * 0.72, height: max(44, height))
            .frame(width: width)
            .background { Image("PanelButton").resizable().frame(width: width, height: height) }
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .saturation(game.canAfford(cost) ? 1 : 0.4)
        .accessibilityLabel("Buy \(Booster.packSize) \(booster.title) for \(cost.amount) \(cost.name). You own \(game.stock(of: booster)).")
        .accessibilityIdentifier("powers.buy.\(booster.rawValue)")
    }

    private func buy(_ booster: Booster) {
        let bought = game.buyPack(of: booster), short = booster.packCost - game.coins
        withAnimation { note = bought ? "+\(Booster.packSize) \(booster.title)" : short > 0 ? "You need \(short.formatted()) more coins" : "Your bag is full" }
        refusals += 1
        guard bought else { return }
        GameHaptics.impact(.medium)
        stage.burst(x: 203, y: 380, gems: 8, coins: 4, scale: 15, power: 0.8)
    }
}

// MARK: Collections

/// One keepsake in the Collection. `isFound` always reflects what the player has done.
struct CollectionEntry: Identifiable {
    let id: String
    let art: String
    let title: String
    let detail: String
    let isFound: Bool
    /// Shows how the piece works, for those that do something.
    var rule: String?
    /// A landmark is a picture of its place on the map.
    var isScene = false
    /// How far a badge has come, for those that count.
    var progress: String?
    /// Pieces shown together on the cover of a family.
    var cover: [String] = []
}

/// A family of keepsakes on the Collections page, with the names and pictures of the owner's painting.
enum CollectionFamily: String, CaseIterable, Identifiable {
    case obstacles, gems, powers, artifacts, companions, locks

    var id: String { rawValue }
    var title: String {
        switch self {
        case .obstacles: return "Bloom"
        case .gems: return "Crystals"
        case .powers: return "Elixirs"
        case .artifacts: return "Artifacts"
        case .companions: return "Companions"
        case .locks: return "Relics"
        }
    }
    /// What is really kept there, for VoiceOver.
    var contents: String {
        switch self {
        case .obstacles: return "The obstacles you have cleared."
        case .gems: return "The jewels you have matched."
        case .powers: return "The power gems you have made."
        case .artifacts: return "The landmarks you have restored."
        case .companions: return "The friends you have met."
        case .locks: return "The locks you have opened."
        }
    }
}

/// The twenty landmarks along the road, each shown where it stands on the map.
enum Landmark {
    static let all: [(level: Int, name: String)] = [
        (3, "Heartflowers"), (5, "Crystal Bridge"), (7, "Lanterns"), (10, "Heart-tree Castle"), (13, "Crystal Garden"), (15, "Floating Bridge"),
        (17, "Observatory"), (20, "Crystal Palace"), (23, "Celestial Garden"), (25, "Sun Bridge"), (27, "Temple Lights"), (30, "Celestial Crown"),
        (33, "Coral Garden"), (35, "Pearl Spring"), (37, "Reef Arch"), (40, "Tidal Palace"), (43, "Ember Bridge"), (45, "Great Forge"), (47, "Lava Mill"), (50, "Emberpeak Castle")
    ]
}

/// Cards of any kind on the parchment panel: two rows of three, page by page, and one of them brought close.
struct CardPanelPage: View {
    let title: String
    let cards: [CollectionEntry]
    var chosen: RealmPlace?
    let closeIdentifier: String
    let stage: PageStageScene
    /// Leads back to the page before, if there is one.
    var onBack: (() -> Void)?
    /// Opens a card in its own way. Without it, a tap brings the card close.
    var onOpen: ((CollectionEntry) -> Void)?
    let onGo: (RealmPlace) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page: Int? = 0
    @State private var close: CollectionEntry?
    @State private var floating = false

    var body: some View {
        PanelPage(skin: .parchment, title: title, chosen: chosen, closeIdentifier: closeIdentifier, stage: stage, onGo: onGo) { grid in
            let count = Paging.pages(cards.count), current = page ?? 0
            shelf(grid)
            if count > 1 {
                PanelDots(count: count, current: current, unit: grid.unit * 2.6).position(grid.point(512, 1_336 + grid.extra))
                if current > 0 { PanelArrow(isForward: false, unit: grid.unit * 2.5) { turn(to: current - 1) }.position(grid.point(26, 890 + grid.extra / 2)) }
                if current < count - 1 { PanelArrow(isForward: true, unit: grid.unit * 2.5) { turn(to: current + 1) }.position(grid.point(998, 890 + grid.extra / 2)) }
            }
            if let onBack {
                Button(action: onBack) { Image("GardenPageArrow").resizable().scaledToFit().scaleEffect(x: -1).frame(width: 74 * grid.unit, height: 116 * grid.unit).shadow(color: .black.opacity(0.4), radius: 3, y: 2).frame(width: 44, height: 48).contentShape(Rectangle()) }
                    .buttonStyle(StoryPressStyle()).accessibilityLabel("All collections").accessibilityIdentifier("collection.back").position(grid.point(106, 296))
            }
            if let close { closeUp(close, grid) }
        }
        .onAppear {
            guard !CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) else { return }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { floating = true }
        }
    }

    private func turn(to number: Int) { withAnimation(.easeInOut(duration: 0.32)) { page = number } }

    private func shelf(_ grid: PanelGrid) -> some View {
        let unit = grid.unit, gap: CGFloat = grid.extra / 3, pitch: CGFloat = 422 + gap, tall: CGFloat = pitch + 420 + 20
        return PanelShelf(items: cards, size: CGSize(width: 900 * unit, height: tall * unit), place: { index in
            CGPoint(x: (152 + CGFloat(index % 3) * 298) * unit, y: (220 + CGFloat(index / 3) * pitch) * unit)
        }, page: $page) { entry, order in
            card(entry, order: order, unit: unit)
        }
        .position(grid.point(512, 678 + gap - 220 + tall / 2))
    }

    private func card(_ entry: CollectionEntry, order: Int, unit: CGFloat) -> some View {
        Button {
            if entry.isFound { stage.sparkle(x: 203, y: 300, count: 18) }
            if let onOpen { onOpen(entry) } else { bring(entry) }
        } label: {
            PanelCard(art: entry.art, title: entry.isFound || entry.isScene ? entry.title : "???", pill: entry.progress ?? "", isDone: entry.isFound && (entry.progress.map(Self.isFull) ?? true), isKnown: entry.isFound || entry.progress != nil, isScene: entry.isScene, cover: entry.cover, isFloating: floating == order.isMultiple(of: 2), unit: unit)
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(entry.progress.map { "\(entry.title), \($0.replacingOccurrences(of: "/", with: " of ")) found" } ?? (entry.isFound ? entry.title : "Not found yet"))
        .accessibilityValue(entry.isFound ? "Found" : "Locked")
        .accessibilityHint(entry.detail)
        .accessibilityIdentifier("collection.\(entry.id)")
    }

    /// "12/12" is full.
    static func isFull(_ progress: String) -> Bool {
        let parts = progress.split(separator: "/")
        return parts.count == 2 && parts[0] == parts[1]
    }

    private func bring(_ entry: CollectionEntry?) {
        GameHaptics.impact(.light)
        withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.72)) { close = entry }
    }

    private func closeUp(_ entry: CollectionEntry, _ grid: PanelGrid) -> some View {
        CloseUp(grid: grid, onClose: { bring(nil) }) {
            PanelSpotlight(art: entry.art, title: entry.isFound || entry.isScene || entry.progress != nil ? entry.title : "Not found yet", detail: entry.detail, rule: entry.rule, isKnown: entry.isFound || entry.progress != nil, isScene: entry.isScene, unit: grid.size.width / 407, onClose: { bring(nil) }) { EmptyView() }
        }
    }
}

/// The Collections page: six families, each with what has really been found. A family opens into its pieces.
struct CollectionPage: View {
    @EnvironmentObject private var game: GameSession
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 844))
    @State private var family: CollectionFamily?
    let onGo: (RealmPlace) -> Void

    var body: some View {
        Group {
            if let family {
                CardPanelPage(title: family.title, cards: entries(family), chosen: .collection, closeIdentifier: "collection.close", stage: stage, onBack: { open(nil) }, onGo: onGo)
            } else {
                CardPanelPage(title: "Collections", cards: families, chosen: .collection, closeIdentifier: "collection.close", stage: stage, onOpen: { card in open(CollectionFamily.allCases.first { "family.\($0.rawValue)" == card.id }) }, onGo: onGo)
            }
        }
        .id(family)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("collection.gallery")
    }

    private func open(_ next: CollectionFamily?) {
        GameHaptics.impact(.light)
        withAnimation(.easeOut(duration: 0.2)) { family = next }
    }

    private var families: [CollectionEntry] {
        CollectionFamily.allCases.map { item in
            let all = entries(item), found = all.filter(\.isFound).count
            return CollectionEntry(id: "family.\(item.rawValue)", art: item.cover.last ?? "", title: item.title, detail: item.contents, isFound: true, isScene: item == .artifacts, progress: "\(found)/\(all.count)", cover: item.cover)
        }
    }

    private func entries(_ family: CollectionFamily) -> [CollectionEntry] { family.entries(in: game) }
}

// MARK: Achievements

/// The six achievements that Game Center knows, on the same panel, with how far each has come.
struct AchievementsPage: View {
    @EnvironmentObject private var game: GameSession
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 844))
    let onGo: (RealmPlace) -> Void

    var body: some View {
        CardPanelPage(title: "Achievements", cards: Self.cards(levels: game.completedCampaignLevels, stars: game.totalCampaignStars), closeIdentifier: "achievements.close", stage: stage, onGo: onGo)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("achievements.page")
    }

    static func cards(levels: Int, stars: Int) -> [CollectionEntry] {
        func card(_ id: String, _ title: String, _ art: String, _ value: Int, _ goal: Int, _ detail: String) -> CollectionEntry {
            CollectionEntry(id: "badge.\(id)", art: art, title: title, detail: detail, isFound: value >= goal, progress: "\(min(value, goal))/\(goal)")
        }
        return [
            card("first", "First Win", "HomeTrophy", levels, 1, "Win your first level."),
            card("emerald", "Emerald", "Emerald", levels, 10, "Win ten levels and restore the Emerald Kingdom."),
            card("crystal", "Aurora", "Amethyst", levels, 20, "Win twenty levels and restore the Aurora Kingdom."),
            card("celestial", "Celestial", "StarCrystal", levels, 30, "Win thirty levels and restore the Celestial Kingdom."),
            card("sapphire", "Sapphire", "Sapphire", levels, 40, "Win forty levels and restore the Sapphire Reef Kingdom."),
            card("ember", "Emberpeak", "Ruby", levels, 50, "Win fifty levels and restore the Emberpeak Kingdom."),
            card("stars30", "30 Stars", "NodeStar", stars, 30, "Win thirty stars."),
            card("stars90", "90 Stars", "HeartlightOverdrive", stars, 90, "Win ninety stars.")
        ]
    }
}
