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
