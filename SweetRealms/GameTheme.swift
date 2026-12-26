#if canImport(CoreText)
import CoreText
#endif
import GameCore
import SwiftUI
import UIKit

/// The look of the play screen in one place: colours, corners, shadows, lettering and art names.
/// To change a picture, replace the file of the same name in Assets.xcassets.
enum GameTheme {
    // MARK: Colours

    static let ink = Color(red: 0.36, green: 0.09, blue: 0.16)
    static let cream = Color(red: 1, green: 0.95, blue: 0.86)
    static let gold = Color(red: 1, green: 0.82, blue: 0.40)
    static let plum = Color(red: 0.26, green: 0.08, blue: 0.34)
    static let night = Color(red: 0.07, green: 0.03, blue: 0.16)
    static let alarm = Color(red: 0.86, green: 0.10, blue: 0.16)

    static let surge: [Color] = [Color(red: 0.98, green: 0.36, blue: 0.62), Color(red: 1, green: 0.80, blue: 0.32), Color(red: 0.36, green: 0.90, blue: 0.62), Color(red: 0.38, green: 0.70, blue: 1)]
    static let overdrive: [Color] = [Color(red: 1, green: 0.42, blue: 0.70), Color(red: 1, green: 0.84, blue: 0.38)]

    // MARK: Shape

    /// Clear of the system's edge gestures.
    static let edge: CGFloat = 14
    /// Apple's smallest comfortable target.
    static let target: CGFloat = 44

    struct Shadow { let color: Color, radius: CGFloat, y: CGFloat }
    static let panelShadow = Shadow(color: Color(red: 0.12, green: 0.02, blue: 0.24).opacity(0.50), radius: 9, y: 6)
    static let badgeShadow = Shadow(color: .black.opacity(0.40), radius: 3, y: 2)

    // MARK: Lettering

    static func title(_ size: CGFloat) -> Font { StoryFont.title(size) }
    static func label(_ size: CGFloat) -> Font { StoryFont.label(size) }
    /// The label face with figures of one height and one width, so a count never jumps.
    static func figures(_ size: CGFloat) -> Font {
        #if canImport(CoreText)
        if let base = UIFont(name: "AlegreyaSans-ExtraBold", size: size) {
            let features: [[UIFontDescriptor.FeatureKey: Int]] = [[.type: kNumberCaseType, .selector: kUpperCaseNumbersSelector],
                                                                  [.type: kNumberSpacingType, .selector: kMonospacedNumbersSelector]]
            return Font(UIFont(descriptor: base.fontDescriptor.addingAttributes([.featureSettings: features]), size: size))
        }
        #endif
        return StoryFont.label(size)
    }

    // MARK: Motion

    static let press = Animation.spring(response: 0.3, dampingFraction: 0.5)
    static let count = Animation.spring(response: 0.35, dampingFraction: 0.5)
}

/// Every picture the play screen draws.
enum GameArt: String, CaseIterable {
    case header = "MagicHeader", bouquet = "MagicBouquet", gardenLeft = "MagicGardenLeft", gardenRight = "MagicGardenRight", board = "BoardPanel"
    case menu = "MagicGear", boosterDisc = "MagicDisc", countBadge = "MagicBadge", addBadge = "ButtonPlus"
    case shelf = "BoosterShelf", shelfGlow = "BoosterShelfGlow", chest = "BoosterChest", chestTray = "BoosterTray", chestTrayGlow = "BoosterTrayGlow", close = "StoryClose"
    case surge = "OverdriveEmblem", overdrive = "HeartlightOverdrive"
    case star = "WinStar", starEmpty = "WinStarEmpty", check = "CollectCheck", hint = "BoosterStarWand", coin = "CurrencyCoin"
    case bokeh = "BokehDisc"

    /// The panel behind the jewels, one for every outline a level can have.
    static func board(_ shape: BoardShape) -> String {
        shape == .square ? GameArt.board.rawValue : GameArt.board.rawValue + shape.rawValue.prefix(1).uppercased() + String(shape.rawValue.dropFirst())
    }

    @MainActor var image: Image { Image(rawValue) }
    /// The realm's painting, out of focus, behind the whole screen.
    static func backdrop(_ realm: AtlasRealm) -> String { "Dream" + realm.artName }
}

extension View {
    /// White numbers with a firm ink outline, readable on cream and on any jewel.
    func inked(_ size: CGFloat) -> some View {
        let edge = size * 0.045
        return font(GameTheme.title(size))
            .foregroundStyle(.white)
            .shadow(color: GameTheme.ink, radius: 0, x: edge, y: edge)
            .shadow(color: GameTheme.ink, radius: 0, x: -edge, y: -edge)
            .shadow(color: GameTheme.ink, radius: 0, x: edge, y: -edge)
            .shadow(color: GameTheme.ink, radius: 0, x: -edge, y: edge)
            .shadow(color: GameTheme.ink.opacity(0.45), radius: size * 0.06, y: size * 0.07)
    }

    func themeShadow(_ shadow: GameTheme.Shadow) -> some View { self.shadow(color: shadow.color, radius: shadow.radius, y: shadow.y) }

    /// Draws the view, shadows included, into one picture that is kept until it changes. Without
    /// this every blurred shadow is worked out again on each frame that moves behind it.
    func flattened(margin: CGFloat = 16) -> some View { padding(margin).drawingGroup().padding(-margin) }

    /// A band of light that crosses a gold panel now and then.
    func shine(over art: GameArt, every seconds: Double, delay: Double = 0) -> some View { modifier(ShineSweep(art: art, seconds: seconds, delay: delay)) }
}

private struct ShineSweep: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The band only exists while it crosses; between sweeps it costs nothing.
    @State private var isCrossing = false
    let art: GameArt, seconds: Double, delay: Double

    func body(content: Content) -> some View {
        content
            .overlay { if isCrossing { ShineBand(art: art) } }
            .task {
                guard !reduceMotion, !PowerSaving.enabled, !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
                try? await Task.sleep(for: .seconds(delay))
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(max(1, seconds - ShineBand.duration)))
                    isCrossing = true
                    try? await Task.sleep(for: .seconds(ShineBand.duration))
                    isCrossing = false
                }
            }
    }
}

private struct ShineBand: View {
    static let duration = 1.5
    let art: GameArt
    @State private var crossed = false

    var body: some View {
        GeometryReader { geometry in
            LinearGradient(colors: [.white.opacity(0), .white.opacity(0.55), .white.opacity(0)], startPoint: .leading, endPoint: .trailing)
                .frame(width: geometry.size.height * 0.8, height: geometry.size.height * 2)
                .rotationEffect(.degrees(22))
                .position(x: crossed ? geometry.size.width * 1.25 : -geometry.size.width * 0.25, y: geometry.size.height / 2)
        }
        .mask { art.image.resizable() }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { withAnimation(.easeInOut(duration: Self.duration)) { crossed = true } }
    }
}
