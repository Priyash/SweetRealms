import GameCore
import SwiftUI

// MARK: Power Gems and Power-Ups

/// The gems made on the board and the boosters in the bag, on the owner's two paintings. Each stands on its own
/// stone with its real number. A tap brings it close, with a picture of what it does; boosters can be bought there.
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
    let onGo: (GardenPlace) -> Void

    private var entries: [PowerEntry] { showsBoosters ? PowerEntry.bought : PowerEntry.made }

    var body: some View {
        GardenPage(growth: .crystals, closeIdentifier: "atlas.dock.sheet.close", stage: stage, onGo: onGo) { frame in
            let unit = frame.unit, start: CGFloat = frame.menu - 82 * unit, row: CGFloat = start - 60 * unit
            let head: CGFloat = frame.down(194), pitch: CGFloat = min(192 * unit, (row - 24 * unit - head) / 2), middle: CGFloat = (head + row - 24 * unit) / 2
            Group {
                if showsBoosters { GardenTitle(text: "Power-Ups", plate: "GardenTitlePowers", width: 293, ratio: 407 / 1_172, drop: 5, unit: unit) } else { GardenTitle(text: "Power Gems", plate: "GardenTitleGems", width: 302, ratio: 440 / 1_206, drop: 9, unit: unit) }
            }
            .id(showsBoosters)
            .position(x: frame.middle, y: frame.down(showsBoosters ? 95 : 99))
            GardenBanner(text: showsBoosters ? "Boost Your Adventure!" : "Special Gems with Magical Powers!", unit: unit).position(x: frame.middle, y: frame.down(170))
            GardenShelf(items: entries, width: frame.size.width, pitch: pitch, column: 127 * unit, page: $page) { entry, order in stone(entry, order: order, pitch: pitch, unit: unit) }
                .id(showsBoosters)
                .position(x: frame.middle, y: middle)
            GardenTab(title: "Power-Ups", art: "BoosterRockets", isOn: showsBoosters, width: 124 * unit, unit: unit, identifier: "powers.tab.boosters") { show(boosters: true) }.position(x: frame.middle - 112 * unit, y: row)
            GardenDots(count: GardenShelf<PowerEntry, EmptyView>.pages(entries.count), current: page ?? 0, unit: unit).position(x: frame.middle, y: row)
            GardenTab(title: "Power Gems", art: "PrismaticSurge", isOn: !showsBoosters, width: 124 * unit, unit: unit, identifier: "powers.tab.board") { show(boosters: false) }.position(x: frame.middle + 112 * unit, y: row)
            GardenButton(title: showsBoosters ? "Equip Power-Ups" : "Use in Levels", width: 266 * unit, identifier: "powers.play") { onGo(.play) }.position(x: frame.middle, y: start)
            if let close { closeUp(close, frame: frame, middle: middle) }
            if let note { StallNote(text: note).accessibilityIdentifier("powers.note").position(x: frame.middle, y: start) }
        }
        .task(id: refusals) {
            guard refusals > 0 else { return }
            try? await Task.sleep(for: .seconds(2.2))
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
        withAnimation(.easeOut(duration: 0.18)) { showsBoosters = boosters; page = 0; close = nil }
    }

    private func bring(_ entry: PowerEntry?) {
        GameHaptics.impact(.light)
        withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.72)) { close = entry }
    }

    /// A gem or booster over its stone.
    private func stone(_ entry: PowerEntry, order: Int, pitch: CGFloat, unit: CGFloat) -> some View {
        let scale: CGFloat = min(1.16, pitch / unit / 150), width: CGFloat = min(122, 118 * scale) * unit, height: CGFloat = width * 150 / 280, side: CGFloat = 88 * scale * unit
        let count = entry.booster.map { game.stock(of: $0) } ?? game.timesMade(entry.id)
        let lift: CGFloat = floating == order.isMultiple(of: 2) ? -3 * unit : 2 * unit
        return Button { bring(entry) } label: {
            ZStack {
                Image("GardenPedestal").resizable().frame(width: width, height: height)
                    .overlay {
                        Text(entry.title).font(StoryFont.price(16.2 * scale * unit)).foregroundStyle(Color(red: 0.20, green: 0.06, blue: 0.10)).lineLimit(1).minimumScaleFactor(0.55)
                            .frame(width: width * 0.82).offset(y: height * 0.195)
                    }
                    .offset(y: pitch / 2 - 4 * unit - height / 2)
                Image(entry.art).resizable().scaledToFit().frame(width: side * 1.06, height: side)
                    .saturation(count > 0 ? 1 : 0.55)
                    .shadow(color: .white.opacity(0.9), radius: 1.5).shadow(color: Color(red: 0.69, green: 0.42, blue: 1), radius: 7)
                    .offset(y: pitch / 2 - 4 * unit - height * 0.74 - side * 0.42 + lift)
                CountBadge(text: "x\(count)", width: 42 * scale * unit).offset(x: width * 0.31, y: pitch / 2 - 4 * unit - height * 0.70)
            }
            .frame(width: 124 * unit, height: pitch)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("\(entry.title). \(entry.detail) " + (entry.booster == nil ? "Made \(count) times." : "You own \(count)."))
        .accessibilityIdentifier("powers.\(entry.id)")
    }

    private func closeUp(_ entry: PowerEntry, frame: GardenFrame, middle: CGFloat) -> some View {
        ZStack {
            Color(red: 0.06, green: 0.04, blue: 0.20).opacity(0.62).contentShape(Rectangle()).onTapGesture { bring(nil) }.accessibilityHidden(true)
            GardenSpotlight(art: entry.art, title: entry.title, detail: entry.detail, rule: entry.rule, unit: frame.unit, onClose: { bring(nil) }) {
                if let booster = entry.booster { buyButton(booster, unit: frame.unit) }
            }
            .position(x: frame.middle, y: middle)
        }
        .frame(width: frame.size.width, height: frame.size.height)
        .transition(.opacity)
    }

    private func buyButton(_ booster: Booster, unit: CGFloat) -> some View {
        let cost = game.price(booster.packCost), rim = Color(red: 0.05, green: 0.28, blue: 0.04), width: CGFloat = 200 * unit, height: CGFloat = width * 276 / 1_073
        return Button { buy(booster) } label: {
            HStack(spacing: 5 * unit) {
                StallWords(text: "+\(Booster.packSize)", points: 24 * unit, rim: rim)
                Image(cost.art).resizable().scaledToFit().frame(width: 25 * unit, height: 25 * unit)
                StallWords(text: cost.amount.formatted(), points: 22 * unit, rim: rim)
            }
            .frame(width: width * 0.72, height: max(44, height))
            .frame(width: width)
            .background { Image("GardenButtonPlay").resizable().frame(width: width, height: height) }
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .saturation(game.canAfford(cost) ? 1 : 0.4)
        .accessibilityLabel("Buy \(Booster.packSize) \(booster.title) for \(cost.amount) \(cost.name). You own \(game.stock(of: booster)).")
        .accessibilityIdentifier("powers.buy.\(booster.rawValue)")
    }

    private func buy(_ booster: Booster) {
        guard game.buyPack(of: booster) else {
            let short = booster.packCost - game.coins
            withAnimation { note = short > 0 ? "You need \(short.formatted()) more coins" : "Your bag is full" }
            refusals += 1
            return
        }
        GameHaptics.impact(.medium)
        stage.burst(x: 203, y: 380, gems: 8, coins: 4, scale: 15, power: 0.8)
        withAnimation { note = "+\(Booster.packSize) \(booster.title)" }
        refusals += 1
    }
}

// MARK: Collection

/// One keepsake in the Collection. `isFound` always reflects what the player has done.
struct CollectionEntry: Identifiable {
    let id: String
    let art: String
    let title: String
    let detail: String
    let isFound: Bool
    /// Shows how the piece works, for those that do something.
    var rule: String?
    /// The best stars of the landmark's own level. Only landmarks have them.
    var stars: Int?
    /// A landmark is a picture of its place on the map that fills the frame.
    var isScene: Bool { stars != nil }
}

/// The four tabs of the Collection.
enum CollectionFamily: String, CaseIterable, Identifiable {
    case realms, friends, gems, blockers

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    /// What is kept there, for VoiceOver.
    var contents: String {
        switch self {
        case .realms: return "The landmarks you have restored."
        case .friends: return "The friends you have met."
        case .gems: return "The jewels you have matched and the power gems you have made."
        case .blockers: return "The obstacles and locks you have opened."
        }
    }
    var art: String {
        switch self {
        case .realms: return "RoyalCrown"
        case .friends: return "NavFriends"
        case .gems: return "PrismaticSurge"
        case .blockers: return "NodeLock"
        }
    }
}

/// The twelve landmarks along the road, each shown where it stands on the map.
enum Landmark {
    static let all: [(level: Int, name: String)] = [
        (3, "Heartflowers"), (5, "Crystal Bridge"), (7, "Lanterns"), (10, "Heart-tree Castle"), (13, "Crystal Garden"), (15, "Floating Bridge"),
        (17, "Observatory"), (20, "Crystal Palace"), (23, "Celestial Garden"), (25, "Sun Bridge"), (27, "Temple Lights"), (30, "Celestial Crown")
    ]
}

/// The Collection on the owner's painting: four tabs, gold frames six to a page, and how much has been found.
struct CollectionPage: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 844))
    @State private var family = CollectionFamily.realms
    @State private var page: Int? = 0
    @State private var close: CollectionEntry?
    @State private var floating = false
    let onGo: (GardenPlace) -> Void

    var body: some View {
        GardenPage(growth: .vines, chosen: .collection, closeIdentifier: "collection.close", stage: stage, onGo: onGo) { frame in
            let unit = frame.unit, all = entries(family), count = GardenShelf<CollectionEntry, EmptyView>.pages(all.count)
            let boardTop: CGFloat = frame.down(112), boardFoot: CGFloat = frame.menu - 34 * unit, tabs: CGFloat = frame.down(161)
            let panel: CGFloat = boardFoot - 49 * unit, dots: CGFloat = panel - 54 * unit, head: CGFloat = tabs + 22 * unit
            let pitch: CGFloat = min(182 * unit, (dots - 10 * unit - head) / 2), middle: CGFloat = (head + dots - 10 * unit) / 2
            CollectionBoard(unit: unit).frame(width: 389 * unit, height: boardFoot - boardTop).position(x: frame.middle, y: (boardTop + boardFoot) / 2)
            GardenTitle(text: "Collection", plate: "GardenTitleCollection", width: 266, ratio: 389 / 1_053, drop: 7, unit: unit).position(x: frame.middle, y: frame.down(93))
            ForEach(Array(CollectionFamily.allCases.enumerated()), id: \.element) { index, item in
                tab(item, unit: unit).position(x: frame.middle + (CGFloat(index) - 1.5) * 91.5 * unit, y: tabs)
            }
            GardenShelf(items: all, width: 372 * unit, pitch: pitch, column: 117 * unit, page: $page) { entry, order in tile(entry, order: order, pitch: pitch, unit: unit) }
                .id(family)
                .position(x: frame.middle, y: middle)
            if count > 1 {
                GardenDots(count: count, current: page ?? 0, unit: unit).position(x: frame.middle, y: dots)
                if (page ?? 0) > 0 { GardenArrow(isForward: false, unit: unit) { turn(-1, of: count) }.position(x: frame.middle - 191 * unit, y: middle) }
                if (page ?? 0) < count - 1 { GardenArrow(isForward: true, unit: unit) { turn(1, of: count) }.position(x: frame.middle + 191 * unit, y: middle) }
            }
            progress(unit: unit).position(x: frame.middle, y: panel)
            if let close { closeUp(close, frame: frame, middle: middle) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("collection.gallery")
        .onAppear {
            guard !CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) else { return }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { floating = true }
        }
    }

    private func turn(_ step: Int, of count: Int) {
        withAnimation(.easeInOut(duration: 0.32)) { page = min(count - 1, max(0, (page ?? 0) + step)) }
    }

    private func tab(_ item: CollectionFamily, unit: CGFloat) -> some View {
        let all = entries(item), found = all.filter(\.isFound).count
        return GardenTab(title: item.title, art: item.art, isOn: family == item, width: 88 * unit, unit: unit, identifier: "collection.family.\(item.rawValue)") {
            withAnimation(.easeOut(duration: 0.18)) { family = item; page = 0; close = nil }
        }
        .accessibilityLabel("\(item.title), \(found) of \(all.count) found")
        .accessibilityHint(item.contents)
    }

    /// Everything found, out of everything there is.
    private func progress(unit: CGFloat) -> some View {
        let all = CollectionFamily.allCases.flatMap { entries($0) }, found = all.filter(\.isFound).count
        let shape = RoundedRectangle(cornerRadius: 10 * unit, style: .continuous)
        let paper = LinearGradient(colors: [Color(red: 0.98, green: 0.86, blue: 0.72), Color(red: 0.95, green: 0.77, blue: 0.61)], startPoint: .top, endPoint: .bottom)
        return ZStack {
            shape.fill(paper).overlay(shape.inset(by: 2 * unit).strokeBorder(Color(red: 1, green: 0.95, blue: 0.85), lineWidth: 1.5 * unit)).overlay(shape.strokeBorder(Color(red: 0.84, green: 0.60, blue: 0.35), lineWidth: 2 * unit))
                .shadow(color: Color(red: 0.48, green: 0.23, blue: 0.13).opacity(0.4), radius: 4, y: 3)
            Text("Collection Progress").font(StoryFont.price(17 * unit)).foregroundStyle(Color(red: 0.29, green: 0.08, blue: 0.16)).offset(x: -28 * unit, y: -18 * unit)
            GardenProgress(value: found, total: all.count, width: 188 * unit, height: 28 * unit).offset(x: -40 * unit, y: 12 * unit)
            Image("GardenChest").resizable().scaledToFit().frame(width: 80 * unit).shadow(color: .black.opacity(0.4), radius: 3, y: 3)
                .rotationEffect(.degrees(floating ? 2 : -2), anchor: .bottom).offset(x: 98 * unit, y: -3 * unit)
        }
        .frame(width: 300 * unit, height: 78 * unit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Collection progress, \(found) of \(all.count) found")
        .accessibilityIdentifier("collection.progress")
    }

    // MARK: One frame

    private func bring(_ entry: CollectionEntry?) {
        GameHaptics.impact(.light)
        withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.72)) { close = entry }
    }

    private func tile(_ entry: CollectionEntry, order: Int, pitch: CGFloat, unit: CGFloat) -> some View {
        let isNamed = pitch > 150 * unit, tall: CGFloat = min(134 * unit, pitch - (isNamed ? 26 : 6) * unit), wide: CGFloat = tall * 445 / 518
        return Button {
            bring(entry)
            if entry.isFound { stage.burst(x: 203, y: 300, gems: 7, coins: 0, scale: 14, power: 0.8) }
        } label: {
            VStack(spacing: 2 * unit) {
                CollectionFrame(entry: entry, wide: wide, tall: tall, isPink: order.isMultiple(of: 3), isFloating: floating == order.isMultiple(of: 2))
                if isNamed { StallWords(text: entry.isFound || entry.isScene ? entry.title : "???", points: 14 * unit, rim: Color(red: 0.23, green: 0.08, blue: 0.31)).opacity(entry.isFound ? 1 : 0.8).frame(width: 114 * unit, height: 19 * unit) }
            }
            .frame(width: 116 * unit, height: pitch)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(entry.isFound ? entry.title : "Not found yet")
        .accessibilityValue(entry.isFound ? "Found" : "Locked")
        .accessibilityHint(entry.detail)
        .accessibilityIdentifier("collection.\(entry.id)")
    }

    private func closeUp(_ entry: CollectionEntry, frame: GardenFrame, middle: CGFloat) -> some View {
        ZStack {
            Color(red: 0.06, green: 0.04, blue: 0.20).opacity(0.62).contentShape(Rectangle()).onTapGesture { bring(nil) }.accessibilityHidden(true)
            GardenSpotlight(art: entry.art, title: entry.isFound || entry.isScene ? entry.title : "Not found yet", detail: entry.detail, rule: entry.rule, isKnown: entry.isFound, isScene: entry.isScene, unit: frame.unit, onClose: { bring(nil) }) { EmptyView() }
                .position(x: frame.middle, y: middle)
        }
        .frame(width: frame.size.width, height: frame.size.height)
        .transition(.opacity)
    }

    // MARK: What has been found

    private func entries(_ family: CollectionFamily) -> [CollectionEntry] {
        switch family {
        case .realms:
            return Landmark.all.map { level, name in
                let found = game.completedCampaignLevels >= level
                return CollectionEntry(id: "artifact.\(level)", art: "Landmark\(level)", title: name, detail: found ? "Restored at level \(level)." : "Complete level \(level) to restore this landmark.", isFound: found, stars: game.stars(for: level))
            }
        case .friends:
            return AtlasRealm.allCases.enumerated().map { index, realm in
                let friend = CompanionCharacter.forRealm(realm), first = index * 10 + 1, found = game.highestUnlockedLevel >= first
                return CollectionEntry(id: "companion.\(friend.rawValue)", art: friend.artName, title: friend.name, detail: found ? "Your friend in \(realm.title.capitalized)." : "Reach level \(first) to meet this friend.", isFound: found)
            }
        case .gems:
            let jewels = GemKind.allCases.map { CollectionEntry(id: "jewel.\($0)", art: $0.artName, title: "\($0)".capitalized, detail: "Clear a \($0) on any board.", isFound: game.hasDiscovered("jewel.\($0)")) }
            return jewels + PowerEntry.made.map { CollectionEntry(id: $0.id, art: $0.art, title: $0.title, detail: $0.detail, isFound: game.hasDiscovered($0.id), rule: $0.rule) }
        case .blockers:
            let obstacles = BlockerKind.allCases.map { CollectionEntry(id: "blocker.\($0.rawValue)", art: $0.artName, title: $0.displayName, detail: $0.rule, isFound: game.hasDiscovered("blocker.\($0.rawValue)")) }
            return obstacles + LockKind.allCases.map { CollectionEntry(id: "lock.\($0.rawValue)", art: $0.artName, title: $0.displayName, detail: $0.rule, isFound: game.hasDiscovered("lock.\($0.rawValue)")) }
        }
    }
}

/// The board behind the frames: plum fading to peach, inside a gold rail.
private struct CollectionBoard: View {
    let unit: CGFloat
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 26 * unit, style: .continuous)
        let field = LinearGradient(stops: [.init(color: Color(red: 0.36, green: 0.25, blue: 0.55), location: 0), .init(color: Color(red: 0.54, green: 0.37, blue: 0.61), location: 0.22), .init(color: Color(red: 0.75, green: 0.54, blue: 0.64), location: 0.42), .init(color: Color(red: 0.91, green: 0.72, blue: 0.62), location: 0.72), .init(color: Color(red: 0.94, green: 0.76, blue: 0.63), location: 1)], startPoint: .top, endPoint: .bottom)
        let gold = LinearGradient(colors: [Color(red: 1, green: 0.84, blue: 0.48), Color(red: 0.88, green: 0.62, blue: 0.27), Color(red: 0.96, green: 0.74, blue: 0.38)], startPoint: .topLeading, endPoint: .bottomTrailing)
        ZStack {
            shape.fill(field)
            shape.inset(by: 7 * unit).strokeBorder(Color(red: 0.23, green: 0.10, blue: 0.35).opacity(0.35), lineWidth: 9 * unit).blur(radius: 6 * unit)
            shape.inset(by: 5 * unit).strokeBorder(Color(red: 1, green: 0.90, blue: 0.63), lineWidth: 1.6 * unit)
            shape.strokeBorder(gold, lineWidth: 5 * unit)
        }
            .shadow(color: .black.opacity(0.45), radius: 12, y: 8)
            .accessibilityHidden(true)
    }
}

/// A gold frame with its picture, stars for a landmark, a green mark for the rest, or a lock.
private struct CollectionFrame: View {
    let entry: CollectionEntry
    let wide: CGFloat
    let tall: CGFloat
    let isPink: Bool
    let isFloating: Bool

    var body: some View {
        let inside = CGSize(width: wide * 0.91, height: tall * 0.875), shape = RoundedRectangle(cornerRadius: wide * 0.2, style: .continuous)
        let night = RadialGradient(colors: [Color(red: 0.32, green: 0.50, blue: 0.96), Color(red: 0.12, green: 0.19, blue: 0.56), Color(red: 0.07, green: 0.09, blue: 0.33)], center: UnitPoint(x: 0.5, y: 0.45), startRadius: 0, endRadius: tall * 0.62)
        let shade = LinearGradient(stops: [.init(color: Color(red: 0.04, green: 0.02, blue: 0.18).opacity(0.30), location: 0), .init(color: .clear, location: 0.2), .init(color: .clear, location: 0.62), .init(color: Color(red: 0.04, green: 0.02, blue: 0.18).opacity(0.66), location: 1)], startPoint: .top, endPoint: .bottom)
        ZStack {
            Group {
                if entry.isScene { Image(entry.art).resizable().scaledToFill().frame(width: inside.width, height: inside.height).saturation(entry.isFound ? 1 : 0).brightness(entry.isFound ? 0 : -0.38) } else { night }
            }
            .frame(width: inside.width, height: inside.height)
            .overlay { shade }
            .clipShape(shape)
            .offset(y: tall * 0.043)
            if !entry.isScene { piece }
            if !entry.isFound { Image("NodeLock").resizable().scaledToFit().frame(width: wide * 0.30, height: tall * 0.28).shadow(color: .black.opacity(0.5), radius: 3, y: 2).offset(y: tall * 0.02) }
            Image(isPink ? "GardenFramePink" : "GardenFrameBlue").resizable().frame(width: wide, height: tall).shadow(color: .black.opacity(0.42), radius: 4, y: 4)
            mark.offset(y: tall * 0.365)
        }
        .frame(width: wide, height: tall)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var piece: some View {
        let side: CGFloat = wide * 0.70
        if entry.isFound {
            Image(entry.art).resizable().scaledToFit().frame(width: side, height: side).shadow(color: Color(red: 0.72, green: 0.80, blue: 1).opacity(0.8), radius: 6).shadow(color: .black.opacity(0.5), radius: 3, y: 4).offset(y: isFloating ? -2 : 2)
        } else {
            Image(entry.art).renderingMode(.template).resizable().scaledToFit().frame(width: side, height: side).foregroundStyle(Color(red: 0.03, green: 0.05, blue: 0.20).opacity(0.65))
        }
    }

    @ViewBuilder private var mark: some View {
        if let stars = entry.stars {
            HStack(spacing: -wide * 0.012) {
                ForEach(0..<3, id: \.self) { star in
                    Image("HomeStar").resizable().scaledToFit().frame(width: wide * 0.20, height: wide * 0.20).saturation(star < stars ? 1 : 0).brightness(star < stars ? 0 : -0.18)
                        .shadow(color: .black.opacity(0.5), radius: 1, y: 1).offset(y: star == 1 ? -wide * 0.018 : 0)
                }
            }
        } else if entry.isFound {
            Image("CollectCheck").resizable().scaledToFit().frame(width: wide * 0.25, height: wide * 0.25).shadow(color: .black.opacity(0.4), radius: 2, y: 1)
        }
    }
}
