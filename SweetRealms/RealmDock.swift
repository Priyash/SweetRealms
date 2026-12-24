import SwiftUI

/// The bottom menu on Home and on the map: a wooden bar with a gold rim, four places on
/// purple name plates and the map in its gold wreath, larger than the rest.
struct RealmDock: View {
    /// "home" or "atlas.dock"; keeps the two docks apart for tests and VoiceOver.
    let prefix: String
    /// Rewards waiting on the quest scroll.
    var questsReady = 0
    let onShop: () -> Void
    let onPowerUps: () -> Void
    let onMap: () -> Void
    let onQuests: () -> Void
    let onCollection: () -> Void

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            place("Shop", art: "NavShop", id: "shop", action: onShop)
            place("Power-ups", art: "NavPowerUps", id: "powerUps", action: onPowerUps)
            map
            place("Quests", art: "NavQuests", id: "quests", action: onQuests)
                .overlay(alignment: .topTrailing) {
                    if questsReady > 0 {
                        Text("!").storyLettering(17).frame(width: 24, height: 24)
                            .background(Circle().fill(Color(red: 0.90, green: 0.10, blue: 0.20)).overlay(Circle().stroke(StoryPalette.gold, lineWidth: 2)))
                            .shadow(color: .black.opacity(0.4), radius: 2, y: 1)
                            .offset(x: -4, y: -2)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
            place("Collection", art: "NavCollection", id: "collection", action: onCollection)
        }
        .padding(.horizontal, 12)
        .frame(height: 96, alignment: .bottom)
        .background(alignment: .bottom) {
            Image("StoryDock").resizable().frame(height: 80).shadow(color: .black.opacity(0.5), radius: 9, y: 5).accessibilityHidden(true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(prefix == "home" ? "home.dock" : "campaign.map.dock")
    }

    private func plate(_ title: String, size: CGFloat) -> some View {
        Text(title).storyLettering(size).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 7)
            .frame(maxWidth: .infinity).frame(height: 23)
            .background { Image("DockPlate").resizable().accessibilityHidden(true) }
    }

    private func place(_ title: String, art: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: -7) {
                Image(art).resizable().scaledToFit().frame(height: 54).shadow(color: .black.opacity(0.45), radius: 3, y: 2)
                plate(title, size: 10.5)
            }
            .padding(.horizontal, 1)
            .padding(.bottom, 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .frame(maxWidth: .infinity)
        .accessibilityLabel(prefix == "home" ? title : title.uppercased())
        .accessibilityValue(id == "quests" && questsReady > 0 ? "\(questsReady) rewards ready" : "")
        .accessibilityIdentifier("\(prefix).\(id)")
    }

    private var map: some View {
        Button(action: onMap) {
            ZStack(alignment: .bottom) {
                Image("DockMapMedallion").resizable().scaledToFit().frame(width: 118)
                Image("NavMap").resizable().scaledToFit().frame(width: 70).padding(.bottom, 20).shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                plate("Map", size: 14.5).frame(width: 74).scaleEffect(1.08).padding(.bottom, 1)
            }
            .shadow(color: StoryPalette.gold.opacity(0.55), radius: 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .frame(width: 106)
        .padding(.bottom, 4)
        .accessibilityLabel(prefix == "home" ? "Realm map" : "MAP")
        .accessibilityIdentifier("\(prefix).map")
    }
}
