import SwiftUI

/// The one bottom menu of the game: the owner's wooden bar with its flowers, gold rim and heart, holding the
/// owner's five pictures. Home, the map and every page use it; `prefix` keeps them apart for VoiceOver and tests.
struct RealmMenu: View {
    let prefix: String
    /// The page that is open now. Its place is lit.
    var chosen: RealmPlace?
    /// Rewards waiting on the quest scroll.
    var questsReady = 0
    let onGo: (RealmPlace) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(PowerSaving.key) private var savesPower = false
    @State private var glows = false

    /// Height for its width. Everything is placed on a drawing 2118 units wide.
    static let ratio: CGFloat = 488.0 / 2_118
    static func width(in screen: CGFloat) -> CGFloat { min(screen - 8, 520) }

    var body: some View {
        Color.clear
            .aspectRatio(1 / Self.ratio, contentMode: .fit)
            .overlay { GeometryReader { geometry in drawing(geometry.size.width / 2_118) } }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(prefix == "atlas.dock" ? "campaign.map.dock" : prefix == "home" ? "home.dock" : "realm.menu")
            .onAppear {
                guard !CalmPreference.isCalm(reduceMotion: reduceMotion, saving: savesPower) else { return }
                withAnimation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true)) { glows = true }
            }
    }

    private func drawing(_ unit: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Image("MenuBar").resizable().frame(width: 2_118 * unit, height: 488 * unit)
                .shadow(color: .black.opacity(0.45), radius: 6, y: 4).accessibilityHidden(true)
            place("Shop", art: "NavShop", id: "shop", to: .shop, at: 277, unit)
            place("Power-ups", art: "NavPowerUps", id: "powerUps", to: .powers, at: 622, unit)
            place("Quests", art: "NavQuests", id: "quests", to: .quests, at: 1_484, unit, badge: questsReady > 0)
                .accessibilityValue(questsReady > 0 ? "\(questsReady) rewards ready" : "")
            place("Collection", art: "NavCollection", id: "collection", to: .collection, at: 1_836, unit)
            map(unit)
        }
    }

    private func place(_ title: String, art: String, id: String, to place: RealmPlace, at x: CGFloat, _ unit: CGFloat, badge: Bool = false) -> some View {
        let isOn = chosen == place, side: CGFloat = (isOn ? 232 : 214) * unit
        return Button { go(place) } label: {
            ZStack {
                if isOn { Circle().fill(RadialGradient(colors: [Color(red: 1, green: 0.84, blue: 0.42).opacity(0.85), .clear], center: .center, startRadius: 0, endRadius: 150 * unit)).frame(width: 300 * unit, height: 300 * unit).offset(y: -44 * unit) }
                Image(art).resizable().scaledToFit().frame(width: side, height: side)
                    .shadow(color: .black.opacity(0.5), radius: 9 * unit, y: 8 * unit)
                    .overlay(alignment: .topTrailing) { if badge { alert(unit) } }
                    .modifier(Bob(lift: 7 * unit, tilt: 2, pace: 1.5 + Double(x) / 2_118, isOn: prefix == "home" && !CalmPreference.isCalm(reduceMotion: reduceMotion, saving: savesPower)))
                    .offset(y: -52 * unit)
                Image("MenuPlate").resizable().frame(width: 316 * unit, height: 116 * unit).shadow(color: .black.opacity(0.4), radius: 6 * unit, y: 5 * unit).offset(y: 88 * unit)
                word(title, size: 58, color: isOn ? Color(red: 1, green: 0.88, blue: 0.50) : .white, unit).frame(width: 264 * unit).offset(y: 86 * unit)
            }
            .frame(width: 338 * unit, height: 380 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("\(prefix).\(id)")
        .position(x: x * unit, y: 262 * unit)
    }

    private func map(_ unit: CGFloat) -> some View {
        Button { go(.map) } label: {
            ZStack {
                Image("NavMap").resizable().scaledToFit().frame(width: 300 * unit)
                    .shadow(color: Color(red: 1, green: 0.80, blue: 0.34).opacity(glows ? 0.9 : 0.3), radius: (glows ? 34 : 14) * unit)
                    .shadow(color: .black.opacity(0.45), radius: 10 * unit, y: 9 * unit)
                    .offset(y: (glows ? -74 : -66) * unit)
                word("Map", size: 74, color: .white, unit).offset(y: 104 * unit)
            }
            .frame(width: 440 * unit, height: 488 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Realm map")
        .accessibilityIdentifier("\(prefix).map")
        .position(x: 1_058 * unit, y: 244 * unit)
    }

    private func go(_ place: RealmPlace) {
        GameHaptics.impact(.light)
        onGo(place)
    }

    private func word(_ text: String, size: CGFloat, color: Color, _ unit: CGFloat) -> some View {
        Text(text).font(StoryFont.price(size * unit)).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.7)
            .shadow(color: Color(red: 0.18, green: 0, blue: 0.24), radius: 0, y: 3 * unit).shadow(color: .black.opacity(0.7), radius: 4 * unit, y: 2 * unit)
    }

    private func alert(_ unit: CGFloat) -> some View {
        Text("!").font(StoryFont.price(66 * unit)).foregroundStyle(.white).frame(width: 84 * unit, height: 84 * unit)
            .background(Circle().fill(LinearGradient(colors: [Color(red: 1, green: 0.30, blue: 0.28), Color(red: 0.76, green: 0.02, blue: 0.08)], startPoint: .top, endPoint: .bottom)).overlay(Circle().strokeBorder(Color(red: 1, green: 0.80, blue: 0.34), lineWidth: 9 * unit)))
            .offset(x: 26 * unit, y: -16 * unit)
            .accessibilityHidden(true)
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
