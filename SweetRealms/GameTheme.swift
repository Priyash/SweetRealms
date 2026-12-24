#if canImport(CoreText)
import CoreText
#endif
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
    case header = "MagicHeader", bouquet = "MagicBouquet", garden = "MagicGarden", board = "BoardPanel"
    case menu = "MagicGear", boosterDisc = "MagicDisc", countBadge = "MagicBadge", addBadge = "ButtonPlus"
    case surge = "PrismaticSurge", overdrive = "HeartlightOverdrive"
    case star = "WinStar", starEmpty = "WinStarEmpty", check = "CollectCheck", hint = "BoosterWand", coin = "CurrencyCoin"
    case bokeh = "BokehDisc"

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

    /// A band of light that crosses a gold panel now and then.
    func shine(over art: GameArt, every seconds: Double, delay: Double = 0) -> some View { modifier(ShineSweep(art: art, seconds: seconds, delay: delay)) }
}

private struct ShineSweep: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var crossed = false
    let art: GameArt, seconds: Double, delay: Double

    func body(content: Content) -> some View {
        content.overlay {
            if !reduceMotion, !PowerSaving.enabled {
                GeometryReader { geometry in
                    LinearGradient(colors: [.white.opacity(0), .white.opacity(0.55), .white.opacity(0)], startPoint: .leading, endPoint: .trailing)
                        .frame(width: geometry.size.height * 0.8, height: geometry.size.height * 2)
                        .rotationEffect(.degrees(22))
                        .position(x: crossed ? geometry.size.width * 1.25 : -geometry.size.width * 0.25, y: geometry.size.height / 2)
                        .blendMode(.plusLighter)
                }
                .mask { art.image.resizable() }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .onAppear {
                    guard !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
                    withAnimation(.easeInOut(duration: 1.5).delay(seconds - 1.5).repeatForever(autoreverses: false).delay(delay)) { crossed = true }
                }
            }
        }
    }
}
