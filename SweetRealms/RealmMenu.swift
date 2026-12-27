import SwiftUI

/// The one bottom menu outside the board: the owner's wooden bar with its flowers, gold rim and heart, and his five living
/// pictures. Home, the map and every page use it; `prefix` keeps them apart for VoiceOver and tests.
struct RealmMenu: View {
    let prefix: String
    /// The page that is open now. Its place is lit.
    var chosen: RealmPlace?
    /// Rewards waiting on the quest page.
    var questsReady = 0
    let onGo: (RealmPlace) -> Void
    @State private var stage = MenuBarStage(size: CGSize(width: 420, height: 130))

    /// Height for its width. Everything is placed on the picture itself.
    static let ratio: CGFloat = MenuBarArt.home.ratio
    static func width(in screen: CGFloat) -> CGFloat { min(screen - 8, 520) }

    var body: some View {
        Color.clear
            .aspectRatio(1 / Self.ratio, contentMode: .fit)
            .overlay { GeometryReader { geometry in drawing(geometry.size.width / MenuBarArt.home.size.width) } }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(prefix == "atlas.dock" ? "campaign.map.dock" : prefix == "home" ? "home.dock" : "realm.menu")
    }

    private struct Entry { let thing: MenuBarArt.Thing, title: String, spoken: String, id: String, place: RealmPlace }
    private static let entries = [Entry(thing: .shop, title: "Shop", spoken: "Shop", id: "shop", place: .shop), Entry(thing: .potion, title: "Power-ups", spoken: "Power-ups", id: "powerUps", place: .powers),
                                  Entry(thing: .map, title: "Map", spoken: "Realm map", id: "map", place: .map), Entry(thing: .quests, title: "Quests", spoken: "Quests", id: "quests", place: .quests),
                                  Entry(thing: .book, title: "Collection", spoken: "Collection", id: "collection", place: .collection)]

    private func drawing(_ unit: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            MenuBarView(art: .home, stage: stage, chosen: Set(Self.entries.filter { $0.place == chosen }.map(\.thing)), hasAlert: questsReady > 0)
                .shadow(color: .black.opacity(0.45), radius: 6, y: 4)
            ForEach(Self.entries, id: \.id) { entry in button(entry, unit) }
        }
    }

    private func button(_ entry: Entry, _ unit: CGFloat) -> some View {
        let place = MenuBarArt.home.places.first { $0.thing == entry.thing }!, isMap = entry.thing == .map, isOn = chosen == entry.place
        let width: CGFloat = isMap ? 440 : 338, high: CGFloat = isMap ? 470 : 380, middle: CGFloat = isMap ? 240 : 258
        return Button { go(entry.place) } label: {
            word(entry.title, size: isMap ? 78 : 58, color: isOn ? Color(red: 1, green: 0.88, blue: 0.50) : .white, unit)
                .frame(width: (isMap ? 300 : 268) * unit)
                .offset(y: ((isMap ? 341 : 346) - middle) * unit)
                .frame(width: width * unit, height: high * unit)
                .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle(stage: stage, thing: entry.thing))
        .accessibilityLabel(entry.spoken)
        .accessibilityValue(entry.place == .quests && questsReady > 0 ? "\(questsReady) rewards ready" : "")
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("\(prefix).\(entry.id)")
        .position(x: place.middle.x * unit, y: middle * unit)
    }

    private func go(_ place: RealmPlace) {
        GameHaptics.impact(.light)
        onGo(place)
    }

    private func word(_ text: String, size: CGFloat, color: Color, _ unit: CGFloat) -> some View {
        Text(text).font(StoryFont.price(size * unit)).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.7)
            .shadow(color: Color(red: 0.18, green: 0, blue: 0.24), radius: 0, y: 3 * unit).shadow(color: .black.opacity(0.7), radius: 4 * unit, y: 2 * unit)
    }
}

extension View {
    /// Puts the menu under a page that has its own layout.
    func realmMenu(chosen: RealmPlace, questsReady: Int, onGo: @escaping (RealmPlace) -> Void) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            RealmMenu(prefix: "menu", chosen: chosen, questsReady: questsReady, onGo: onGo).frame(maxWidth: 520).padding(.horizontal, 4)
        }
    }
}
