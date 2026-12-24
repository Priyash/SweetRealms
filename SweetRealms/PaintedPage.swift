import SwiftUI

/// Saves battery on request: half the frame rate and no drifting particles.
/// It changes how the game is drawn, never how it plays.
enum PowerSaving {
    static let key = "sr.powerSaving"
    static var enabled: Bool { UserDefaults.standard.bool(forKey: key) }
    /// Boards follow the display (120 Hz on Pro iPhones); scenery is calmer.
    static func boardFrameRate(_ saving: Bool) -> Int { saving ? 30 : 120 }
    static func sceneryFrameRate(_ saving: Bool) -> Int { saving ? 30 : 60 }
}

/// Lettering used on the painted menus. Both faces are bundled under the Open Font License.
enum StoryFont {
    static func title(_ size: CGFloat) -> Font { .custom("BreeSerif-Regular", fixedSize: size) }
    static func label(_ size: CGFloat) -> Font { .custom("AlegreyaSans-ExtraBold", fixedSize: size) }
}

/// The approved Settings and Game Menu paintings, with live controls pinned to the
/// painting's own grid. The art is 1080 × 1708 design units; `Canvas` positions are
/// given in those units, so nothing drifts from the picture on any screen size.
struct PaintedPage<Content: View>: View {
    enum Painting {
        case settings, gameMenu, stall, powers, collection

        var art: String {
            switch self {
            case .settings: return "MenuPanelSettings"
            case .gameMenu: return "MenuPanelGame"
            case .stall: return "MenuPanelStall"
            case .powers: return "MenuPanelPowers"
            case .collection: return "MenuPanelCollection"
            }
        }
        /// Each painting keeps its own grid.
        var size: CGSize {
            switch self {
            case .settings, .gameMenu: return CGSize(width: PageGrid.width, height: PageGrid.height)
            case .stall: return CGSize(width: 1_848, height: 2_864)
            case .powers: return CGSize(width: 1_216, height: 1_776)
            case .collection: return CGSize(width: 1_248, height: 1_776)
            }
        }
        var title: CGPoint {
            switch self {
            case .settings: return CGPoint(x: 541, y: 238)
            case .gameMenu: return CGPoint(x: 545, y: 257)
            case .stall: return CGPoint(x: 939, y: 218)
            case .powers: return CGPoint(x: 600, y: 178)
            case .collection: return CGPoint(x: 607, y: 172)
            }
        }
        var titleSize: CGFloat {
            switch self {
            case .settings: return 88
            case .gameMenu: return 92
            case .stall: return 190
            case .powers, .collection: return 92
            }
        }
        var close: CGPoint {
            switch self {
            case .settings: return CGPoint(x: 980, y: 239)
            case .gameMenu: return CGPoint(x: 945, y: 240)
            case .stall: return CGPoint(x: 1_700, y: 214)
            case .powers: return CGPoint(x: 1_118, y: 172)
            case .collection: return CGPoint(x: 1_112, y: 160)
            }
        }
        /// Two paintings have no close jewel of their own.
        var paintsClose: Bool { self != .powers && self != .stall }
        /// Width of the page over the width of the screen; the stall melts into the realm at its sides.
        var spill: CGFloat { self == .stall ? 1.045 : 1 }
        /// Where light gathers: jewel first, then crystals. In 1080-wide units on every painting.
        var lights: [(point: CGPoint, reach: CGFloat, tint: Color)] {
            let violet = Color(red: 0.72, green: 0.36, blue: 1), rose = Color(red: 1, green: 0.36, blue: 0.86), sky = Color(red: 0.42, green: 0.62, blue: 1)
            let gold = Color(red: 1, green: 0.72, blue: 0.30)
            switch self {
            case .settings: return [(CGPoint(x: 537, y: 106), 210, violet), (CGPoint(x: 984, y: 1570), 240, violet), (CGPoint(x: 532, y: 1590), 130, rose)]
            case .gameMenu: return [(CGPoint(x: 540, y: 108), 230, rose), (CGPoint(x: 178, y: 1580), 260, rose), (CGPoint(x: 958, y: 1448), 170, violet), (CGPoint(x: 914, y: 1500), 120, sky)]
            case .stall: return [(CGPoint(x: 540, y: 60), 200, gold), (CGPoint(x: 230, y: 620), 230, rose), (CGPoint(x: 980, y: 1560), 200, violet)]
            case .powers: return [(CGPoint(x: 530, y: 44), 200, gold), (CGPoint(x: 530, y: 1500), 230, violet)]
            case .collection: return [(CGPoint(x: 527, y: 44), 190, gold), (CGPoint(x: 540, y: 1470), 200, gold)]
            }
        }
    }

    let painting: Painting
    let title: String
    let closeLabel: String
    let closeIdentifier: String
    let onClose: () -> Void
    @ViewBuilder let content: (PageGrid) -> Content

    var body: some View {
        GeometryReader { geometry in
            let size = painting.size, ratio = size.height / size.width
            let width = min(560, geometry.size.width * painting.spill - 8, (geometry.size.height - 24) / ratio)
            let grid = PageGrid(unit: width / size.width), glow = width / PageGrid.width
            ZStack(alignment: .topLeading) {
                PageHalo(lights: painting.lights, unit: glow)
                Image(painting.art)
                    .resizable()
                    .frame(width: width, height: width * ratio)
                    .shadow(color: .black.opacity(0.5), radius: 22, y: 14)
                    .accessibilityHidden(true)
                Text(title)
                    .pageTitle(painting.titleSize * grid.unit)
                    .accessibilityAddTraits(.isHeader)
                    .position(grid.point(painting.title.x, painting.title.y))
                content(grid)
                // The close jewel is part of the painting; this is its touch area.
                Button(action: onClose) {
                    ZStack {
                        Color.clear
                        if !painting.paintsClose { Image("StoryClose").resizable().scaledToFit().frame(width: 104 * size.width / 1_216 * grid.unit) }
                    }
                    .contentShape(Circle())
                }
                    .buttonStyle(.plain)
                    .frame(width: max(48, 132 * glow), height: max(48, 132 * glow))
                    .accessibilityLabel(closeLabel)
                    .accessibilityIdentifier(closeIdentifier)
                    .position(grid.point(painting.close.x, painting.close.y))
                PageEnchantment(lights: painting.lights, unit: glow)
                    .frame(width: width, height: width * ratio)
            }
            .frame(width: width, height: width * ratio)
            .modifier(PageArrival())
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// Converts the painting's design units to points.
struct PageGrid {
    static let width: CGFloat = 1_080
    static let height: CGFloat = 1_708
    static var ratio: CGFloat { height / width }
    let unit: CGFloat
    func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * unit, y: y * unit) }
}

/// Pages swing up out of the board and settle with a little weight.
struct PageArrival: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var arrived = false

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(arrived || reduceMotion ? 0 : -18), axis: (x: 1, y: 0, z: 0), anchor: .bottom)
            .scaleEffect(arrived || reduceMotion ? 1 : 0.70)
            .offset(y: arrived || reduceMotion ? 0 : 100)
            .opacity(arrived ? 1 : 0)
            .onAppear {
                withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.48, dampingFraction: 0.66)) { arrived = true }
            }
    }
}

struct CalmPreference {
    static func isCalm(reduceMotion: Bool, saving: Bool) -> Bool {
        reduceMotion || saving || ProcessInfo.processInfo.arguments.contains("--uitesting")
    }
}

/// Soft light behind the page, breathing with its jewels.
struct PageHalo: View {
    let lights: [(point: CGPoint, reach: CGFloat, tint: Color)]
    let unit: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(PowerSaving.key) private var saving = false
    @State private var turning = false
    @State private var breathing = false

    var body: some View {
        ZStack(alignment: .topLeading) {
            Image("FXRays").resizable()
                .frame(width: 1_500 * unit, height: 1_500 * unit)
                .rotationEffect(.degrees(turning ? 360 : 0))
                .blendMode(.plusLighter)
                .opacity(0.38)
                .position(x: lights[0].point.x * unit, y: lights[0].point.y * unit)
            ForEach(lights.indices, id: \.self) { index in
                Circle()
                    .fill(RadialGradient(colors: [lights[index].tint.opacity(0.85), lights[index].tint.opacity(0)], center: .center,
                                         startRadius: 0, endRadius: lights[index].reach * unit * 1.5))
                    .frame(width: lights[index].reach * 3 * unit, height: lights[index].reach * 3 * unit)
                    .scaleEffect(breathing ? 1.12 : 0.88)
                    .opacity(breathing ? 1 : 0.6)
                    .position(x: lights[index].point.x * unit, y: lights[index].point.y * unit)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            guard !CalmPreference.isCalm(reduceMotion: reduceMotion, saving: saving) else { return }
            withAnimation(.linear(duration: 70).repeatForever(autoreverses: false)) { turning = true }
            withAnimation(.easeInOut(duration: 2.3).repeatForever(autoreverses: true)) { breathing = true }
        }
    }
}

/// Fairy dust rising around the page and glints that wink on its jewels. Every speck
/// is a pure function of time, so the effect holds no state and pauses for free.
struct PageEnchantment: View {
    let lights: [(point: CGPoint, reach: CGFloat, tint: Color)]
    let unit: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(PowerSaving.key) private var saving = false

    var body: some View {
        if !CalmPreference.isCalm(reduceMotion: reduceMotion, saving: saving) {
            TimelineView(.animation(minimumInterval: 1 / 30)) { timeline in
                Canvas { context, size in
                    let time = timeline.date.timeIntervalSinceReferenceDate
                    context.blendMode = .plusLighter
                    let spark = context.resolve(Image("FXSpark")), glow = context.resolve(Image("FXGlow"))
                    for index in 0..<34 {
                        let speck = PageDust.speck(index, at: time)
                        // Dust keeps to the frame, so it never sits on a word.
                        let edge = speck.x < 0.5 ? speck.x * 0.30 : 1 - (1 - speck.x) * 0.30
                        let side = (14 + 26 * speck.size) * unit
                        context.opacity = speck.light
                        context.draw(index.isMultiple(of: 3) ? glow : spark,
                                     in: CGRect(x: edge * size.width - side / 2, y: speck.y * size.height - side / 2, width: side, height: side))
                    }
                    for (index, light) in lights.enumerated() {
                        for wink in 0..<3 {
                            let phase = (time * 0.55 + Double(index) * 0.37 + Double(wink) / 3).truncatingRemainder(dividingBy: 1)
                            let bright = pow(max(0, sin(phase * .pi)), 6), angle = Double(wink) * 2.4 + floor(time * 0.55 + Double(index) * 0.37 + Double(wink) / 3) * 1.7
                            let spread = Double(light.reach) * 0.26
                            let side = 86 * unit * CGFloat(bright)
                            guard side > 1 else { continue }
                            context.opacity = bright
                            context.draw(spark, in: CGRect(x: (light.point.x + CGFloat(cos(angle) * spread)) * unit - side / 2,
                                                           y: (light.point.y + CGFloat(sin(angle) * spread)) * unit - side / 2, width: side, height: side))
                        }
                    }
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

enum PageDust {
    struct Speck { var x: CGFloat, y: CGFloat, size: CGFloat, light: Double }

    /// Specks rise on their own thermals: slow, swaying, brightest halfway up.
    static func speck(_ index: Int, at time: TimeInterval) -> Speck {
        func scatter(_ salt: Double) -> Double { let v = sin(Double(index) * 12.9898 + salt * 78.233) * 43_758.5453; return v - floor(v) }
        let life = 6 + scatter(1) * 7, progress = (time / life + scatter(2)).truncatingRemainder(dividingBy: 1)
        let sway = sin(time * (0.6 + scatter(3)) + scatter(4) * 6.28) * 0.05
        let twinkle = 0.65 + 0.35 * sin(time * (3 + scatter(5) * 5) + scatter(6) * 6.28)
        return Speck(x: CGFloat(min(1, max(0, scatter(7) + sway))), y: CGFloat(1.04 - progress * 1.08), size: CGFloat(scatter(8)),
                     light: sin(progress * .pi) * twinkle * 0.9)
    }
}

extension View {
    /// Ribbon lettering: ivory face, plum edge, soft drop.
    func pageTitle(_ size: CGFloat, rim: Color = Color(red: 0.40, green: 0.05, blue: 0.52)) -> some View {
        font(StoryFont.title(size))
            .foregroundStyle(Color(red: 1, green: 0.99, blue: 0.96))
            .lineLimit(1)
            .shadow(color: rim, radius: 0, x: size * 0.022, y: size * 0.022)
            .shadow(color: rim, radius: 0, x: size * 0.016, y: size * 0.045)
            .shadow(color: Color(red: 0.16, green: 0, blue: 0.24).opacity(0.7), radius: size * 0.08, y: size * 0.07)
    }

    func pageLabel(_ size: CGFloat) -> some View {
        font(StoryFont.label(size))
            .foregroundStyle(Color(red: 0.37, green: 0.04, blue: 0.20))
            .lineLimit(1)
            .shadow(color: .white.opacity(0.55), radius: 0, y: size * 0.03)
    }
}

/// One painted button of the Game Menu. The icon belongs to the painting; the words are live.
struct PaintedMenuButton: View {
    let title: String
    let art: String
    let identifier: String
    let rim: Color
    let center: CGFloat
    let height: CGFloat
    let wordsAt: CGFloat
    var size: CGFloat = 59
    let grid: PageGrid
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Image(art).resizable()
                    .shadow(color: Color(red: 0.42, green: 0.20, blue: 0.06).opacity(0.45), radius: 5 * grid.unit, y: 7 * grid.unit)
                    .accessibilityHidden(true)
                Text(title)
                    .pageTitle(size * grid.unit, rim: rim)
                    .offset(x: (wordsAt - 541) * grid.unit, y: -7 * grid.unit)
            }
            .frame(width: 664 * grid.unit, height: height * grid.unit)
            .contentShape(Capsule())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title)
        .accessibilityIdentifier(identifier)
        .position(grid.point(541, center))
    }
}

/// One Settings row: painted card, icon and switch.
struct PaintedToggleRow: View {
    let title: String
    let icon: String
    let iconWidth: CGFloat
    let center: CGFloat
    let height: CGFloat
    @Binding var isOn: Bool
    let identifier: String
    let grid: PageGrid

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.30, dampingFraction: 0.58)) { isOn.toggle() }
        } label: {
            ZStack(alignment: .topLeading) {
                Image("MenuRowCard").resizable()
                Image(icon).resizable().scaledToFit().frame(width: iconWidth * grid.unit)
                    .position(x: 84 * grid.unit, y: height / 2 * grid.unit)
                Text(title).pageLabel(51 * grid.unit)
                    .fixedSize()
                    .frame(width: 420 * grid.unit, alignment: .leading)
                    .position(x: (167 + 210) * grid.unit, y: (height / 2 - 1) * grid.unit)
                ZStack {
                    Image("MenuToggleOff").resizable().scaledToFit().opacity(isOn ? 0 : 1)
                    Image("MenuToggleOn").resizable().scaledToFit().opacity(isOn ? 1 : 0)
                }
                .frame(width: 213 * grid.unit)
                .position(x: 704 * grid.unit, y: height / 2 * grid.unit)
            }
            .frame(width: 840 * grid.unit, height: height * grid.unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title)
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityIdentifier(identifier)
        .position(grid.point(533, center))
    }
}

/// One of the three golden tiles at the foot of Settings.
struct PaintedTile: View {
    let title: String
    let icon: String
    let center: CGFloat
    let identifier: String
    let grid: PageGrid
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Image("MenuTile").resizable()
                    .shadow(color: Color(red: 0.55, green: 0.33, blue: 0.14).opacity(0.4), radius: 4 * grid.unit, y: 5 * grid.unit)
                Image(icon).resizable().scaledToFit().frame(width: 114 * grid.unit).offset(y: -35 * grid.unit)
                Text(title).pageLabel(39 * grid.unit)
                    .minimumScaleFactor(0.8)
                    .frame(width: 252 * grid.unit)
                    .offset(y: 55 * grid.unit)
            }
            .frame(width: 272 * grid.unit, height: 245 * grid.unit)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title)
        .accessibilityIdentifier(identifier)
        .position(grid.point(center, 1_317))
    }
}

/// A painted pill at any width: round ends keep their shape, only the middle stretches.
struct PaintedPill: View {
    let art: String

    var body: some View {
        GeometryReader { geometry in
            let height = geometry.size.height, width = geometry.size.width, natural = height * 3.9
            let cap = min(width / 2, height * 0.7), middle = max(0, width - cap * 2)
            ZStack(alignment: .leading) {
                Image(art).resizable().frame(width: max(natural, middle * 3), height: height)
                    .frame(width: middle + 2, height: height).clipped().offset(x: cap - 1)
                Image(art).resizable().frame(width: natural, height: height)
                    .frame(width: cap, height: height, alignment: .leading).clipped()
                Image(art).resizable().frame(width: natural, height: height)
                    .frame(width: cap, height: height, alignment: .trailing).clipped().offset(x: width - cap)
            }
        }
        .accessibilityHidden(true)
    }
}

/// The ornate gold-framed buttons of the Home painting, with live words.
struct OrnateButton: View {
    enum Style { case play, purple }

    let title: String
    var subtitle: String?
    var icon: String?
    var style: Style = .purple
    let width: CGFloat
    let identifier: String
    var label: String?
    let action: () -> Void

    var body: some View {
        let height = width * (style == .play ? 220.0 / 703 : 156.0 / 521)
        let rim = style == .play ? Color(red: 0.03, green: 0.26, blue: 0.05) : Color(red: 0.25, green: 0.03, blue: 0.36)
        Button(action: action) {
            HStack(spacing: height * 0.12) {
                if let icon { Image(icon).resizable().scaledToFit().frame(width: height * 0.52, height: height * 0.52).shadow(color: .black.opacity(0.4), radius: 2, y: 2) }
                VStack(spacing: -height * 0.03) {
                    Text(title).pageTitle(height * (subtitle == nil ? 0.33 : 0.31), rim: rim).minimumScaleFactor(0.55)
                    if let subtitle { Text(subtitle).pageTitle(height * 0.185, rim: rim).minimumScaleFactor(0.6) }
                }
            }
            .padding(.horizontal, width * 0.13)
            .frame(width: width, height: height)
            .background { Image(style == .play ? "HomePlay" : "HomeButton").resizable().accessibilityHidden(true) }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(label ?? title)
        .accessibilityIdentifier(identifier)
    }
}
