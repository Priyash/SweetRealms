import SwiftUI

/// The bottom menu on Home: a mahogany bar in a thick gold rim, with the map in its own crest.
/// Everything is placed on one 1000-point drawing, so it keeps its shape on every iPhone.
/// The map screen keeps its own `RealmDock`.
struct HomeDock: View {
    /// Rewards waiting on the quest scroll.
    var questsReady = 0
    let onShop: () -> Void
    let onPowerUps: () -> Void
    let onMap: () -> Void
    let onQuests: () -> Void
    let onCollection: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(PowerSaving.key) private var savesPower = false
    @State private var glows = false

    static let art = CGSize(width: 1_000, height: 268)

    var body: some View {
        Color.clear
            .aspectRatio(Self.art.width / Self.art.height, contentMode: .fit)
            .overlay { GeometryReader { geometry in drawing(geometry.size.width / Self.art.width) } }
            .frame(maxWidth: 470)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("home.dock")
            .onAppear {
                guard !reduceMotion, !savesPower, !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
                withAnimation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true)) { glows = true }
            }
    }

    private func drawing(_ unit: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Image("HomeDockBar").resizable().frame(width: 1_004 * unit, height: 220 * unit)
                .shadow(color: .black.opacity(0.5), radius: 8, y: 5)
                .position(x: 500 * unit, y: 166 * unit)
                .accessibilityHidden(true)
            place("Shop", art: "NavShop", id: "shop", at: 126, unit: unit, action: onShop)
            place("Power-ups", art: "NavPowerUps", id: "powerUps", at: 287, unit: unit, action: onPowerUps)
            place("Quests", art: "NavQuests", id: "quests", at: 713, unit: unit, badge: questsReady > 0, action: onQuests)
                .accessibilityValue(questsReady > 0 ? "\(questsReady) rewards ready" : "")
            place("Collection", art: "NavCollection", id: "collection", at: 874, unit: unit, action: onCollection)
            map(unit)
        }
    }

    private func place(_ title: String, art: String, id: String, at x: CGFloat, unit: CGFloat, badge: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Image(art).resizable().scaledToFit().frame(width: 140 * unit, height: 140 * unit)
                    .shadow(color: .black.opacity(0.5), radius: 7 * unit, y: 6 * unit)
                    .overlay(alignment: .topTrailing) { if badge { alert(unit) } }
                    .position(x: 80 * unit, y: 72 * unit)
                Image("HomeDockPlate").resizable().frame(width: 158 * unit, height: 57 * unit)
                    .shadow(color: .black.opacity(0.45), radius: 5 * unit, y: 4 * unit)
                    .position(x: 80 * unit, y: 153 * unit)
                word(title, 29.5, unit).frame(width: 134 * unit).position(x: 80 * unit, y: 152 * unit)
            }
            .frame(width: 160 * unit, height: 196 * unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title)
        .accessibilityIdentifier("home.\(id)")
        .position(x: x * unit, y: 156 * unit)
    }

    private func map(_ unit: CGFloat) -> some View {
        Button(action: onMap) {
            ZStack {
                Image("HomeDockCrest").resizable().frame(width: 290 * unit, height: 280 * unit)
                    .shadow(color: StoryPalette.gold.opacity(glows ? 0.95 : 0.40), radius: (glows ? 26 : 13) * unit)
                    .shadow(color: .black.opacity(0.45), radius: 9 * unit, y: 8 * unit)
                    .position(x: 145 * unit, y: 136 * unit)
                Image("NavMap").resizable().scaledToFit().frame(width: 176 * unit)
                    .shadow(color: .black.opacity(0.5), radius: 9 * unit, y: 7 * unit)
                    .offset(y: (glows ? -3 : 2) * unit)
                    .position(x: 145 * unit, y: 106 * unit)
                Image("HomeDockPlateMap").resizable().frame(width: 176 * unit, height: 71 * unit)
                    .shadow(color: .black.opacity(0.5), radius: 6 * unit, y: 5 * unit)
                    .position(x: 145 * unit, y: 214 * unit)
                word("Map", 41, unit).position(x: 145 * unit, y: 212 * unit)
            }
            .frame(width: 290 * unit, height: 268 * unit)
            .contentShape(Rectangle().inset(by: 12 * unit))
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Realm map")
        .accessibilityIdentifier("home.map")
        .position(x: 500 * unit, y: 134 * unit)
    }

    private func word(_ text: String, _ size: CGFloat, _ unit: CGFloat) -> some View {
        Text(text)
            .font(StoryFont.label(size * unit))
            .foregroundStyle(Color(red: 1, green: 0.98, blue: 0.94))
            .lineLimit(1).minimumScaleFactor(0.7)
            .shadow(color: Color(red: 0.12, green: 0, blue: 0.20), radius: 0, y: 1.6 * unit)
            .shadow(color: .black.opacity(0.6), radius: 3 * unit, y: 2 * unit)
    }

    private func alert(_ unit: CGFloat) -> some View {
        Text("!").font(StoryFont.title(40 * unit)).foregroundStyle(.white)
            .frame(width: 48 * unit, height: 48 * unit)
            .background {
                Circle().fill(LinearGradient(colors: [Color(red: 1, green: 0.32, blue: 0.30), Color(red: 0.78, green: 0.03, blue: 0.10)], startPoint: .top, endPoint: .bottom))
                    .overlay(Circle().strokeBorder(LinearGradient(colors: [Color(red: 1, green: 0.90, blue: 0.52), Color(red: 0.86, green: 0.50, blue: 0.12)], startPoint: .top, endPoint: .bottom), lineWidth: 5 * unit))
            }
            .shadow(color: .black.opacity(0.5), radius: 4 * unit, y: 3 * unit)
            .scaleEffect(glows ? 1.10 : 1)
            .offset(x: 12 * unit, y: -3 * unit)
            .accessibilityHidden(true)
    }
}
