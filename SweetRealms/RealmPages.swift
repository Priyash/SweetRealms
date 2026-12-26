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

/// One thing the player can use or make, as shown on Power Gems, Power-Ups and in the Collection.
struct PowerEntry: Identifiable {
    let id: String
    let art: String
    let title: String
    let detail: String
    /// What to match and what it does, drawn with the board's own jewels. The words are read out by VoiceOver.
    let rule: String
    /// How it is earned, in a word or two.
    var made = ""
    /// The name on a small card. The full name stands in the close-up and is read by VoiceOver.
    var label: String { title.hasPrefix("Heartlight O") ? "Overdrive" : title }
    /// The booster this card sells, if it is one.
    var booster: Booster? { Booster.allCases.first { "booster.\($0.rawValue)" == id } }

    /// Made on the board: the power gems, the two rare rewards, and the two pairs with a name.
    /// The wording follows the rules in `GameEngine`.
    static let made: [PowerEntry] = [
        PowerEntry(id: "power.swirl", art: "SwirlOrb", title: "Rainbow Gem", detail: "Match 5 with a line crossing it. Clears two colours.", rule: "RuleSwirl", made: "5 + line"),
        PowerEntry(id: "power.star", art: "StarCrystal", title: "Star Gem", detail: "Match in a T or plus. Clears a row and a column.", rule: "RuleStar", made: "T or +"),
        PowerEntry(id: "power.row", art: "LightningRow", title: "Row Lightning", detail: "Match 4 across. Clears the whole row.", rule: "RuleRow", made: "4 across"),
        PowerEntry(id: "power.column", art: "LightningColumn", title: "Column Lightning", detail: "Match 4 down. Clears the whole column.", rule: "RuleColumn", made: "4 down"),
        PowerEntry(id: "power.bomb", art: "BoosterBomb", title: "Blast Gem", detail: "Match in an L. Explodes a 3×3 area.", rule: "RuleBomb", made: "L shape"),
        PowerEntry(id: "power.prism", art: "PrismaticSurge", title: "Color Bomb", detail: "Match 5 in a line. Clears one colour.", rule: "RulePrism", made: "5 in a line"),
        PowerEntry(id: "power.heartlight", art: "HeartlightWrappedJewel", title: "Heartlight Gem", detail: "Match a 2×2 square. A wide blast that cracks obstacles twice.", rule: "RuleHeartlight", made: "2 × 2"),
        PowerEntry(id: "power.butterfly", art: "ButterflyJewel", title: "Butterfly", detail: "Chain 4 cascades. Flies to 3 jewels you need.", rule: "RuleButterfly", made: "4 cascades"),
        PowerEntry(id: "reward.prismaticSurge", art: "OverdriveEmblem", title: "Prismatic Surge", detail: "Big matches and cascades fill the rainbow bar. It plants 3, 4, then 5 power gems.", rule: "RuleSurge", made: "Rainbow bar"),
        PowerEntry(id: "reward.heartlightOverdrive", art: "HeartlightOverdrive", title: "Heartlight Overdrive", detail: "Fire 3 power gems in one turn. A heart of light clears the middle of the board, plants power gems and multiplies the score.", rule: "RuleOverdrive", made: "3 in a turn"),
        PowerEntry(id: "combo.crossBlast", art: "ComboCrossBlast", title: "Cross Blast", detail: "Swap a Lightning Gem with a Blast Gem. Clears three rows and three columns.", rule: "RuleCrossBlast", made: "Swap 2"),
        PowerEntry(id: "combo.colorStorm", art: "ComboColorStorm", title: "Color Storm", detail: "Swap a Color Bomb or Rainbow Gem with another one. Clears the whole board.", rule: "RuleColorStorm", made: "Swap 2")
    ]
    /// The boosters, in the order of the owner's painting.
    static let bought: [PowerEntry] = ([.wand, .hammer, .blast, .shuffle, .crate, .rockets, .prism, .swarm, .gift, .key, .meteor, .potion] as [Booster]).map {
        PowerEntry(id: "booster.\($0.rawValue)", art: $0.artName, title: $0.title, detail: $0.detail, rule: "RuleBooster\($0.rawValue.capitalized)")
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
