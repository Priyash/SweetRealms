import SpriteKit
import SwiftUI

/// Native controls skinned with the approved storybook artwork. Text, state and
/// accessibility always stay in SwiftUI; the images carry no baked-in labels.
enum StoryPalette {
    static let ink = Color(red: 0.30, green: 0.10, blue: 0.28)
    static let inkSoft = Color(red: 0.46, green: 0.27, blue: 0.40)
    static let gold = Color(red: 1, green: 0.82, blue: 0.40)
    static let plum = Color(red: 0.26, green: 0.08, blue: 0.34)
    static let night = Color(red: 0.07, green: 0.03, blue: 0.16)

    static func accent(for realm: AtlasRealm) -> Color {
        switch realm {
        case .emerald: return Color(red: 0.48, green: 0.96, blue: 0.62)
        case .crystal: return Color(red: 0.56, green: 0.86, blue: 1)
        case .celestial: return Color(red: 1, green: 0.80, blue: 0.48)
        case .sapphire: return Color(red: 0.32, green: 0.80, blue: 1)
        case .ember: return Color(red: 1, green: 0.52, blue: 0.24)
        }
    }

    static func plaque(for realm: AtlasRealm) -> [Color] {
        switch realm {
        case .emerald: return [Color(red: 0.06, green: 0.36, blue: 0.20), Color(red: 0.02, green: 0.18, blue: 0.12)]
        case .crystal: return [Color(red: 0.34, green: 0.16, blue: 0.62), Color(red: 0.15, green: 0.07, blue: 0.36)]
        case .celestial: return [Color(red: 0.46, green: 0.20, blue: 0.44), Color(red: 0.22, green: 0.08, blue: 0.30)]
        case .sapphire: return [Color(red: 0.05, green: 0.26, blue: 0.62), Color(red: 0.02, green: 0.10, blue: 0.34)]
        case .ember: return [Color(red: 0.56, green: 0.13, blue: 0.10), Color(red: 0.26, green: 0.04, blue: 0.10)]
        }
    }
}

extension View {
    /// Chunky storybook lettering: bright face, dark rim, soft drop.
    /// The storybook face for the names of places and pages.
    func storyTitle(_ size: CGFloat, color: Color = .white, rim: Color = StoryPalette.plum) -> some View {
        font(StoryFont.title(size))
            .foregroundStyle(color)
            .shadow(color: rim, radius: 0, x: 0, y: size * 0.07)
            .shadow(color: rim, radius: 0, x: size * 0.04, y: 0)
            .shadow(color: rim, radius: 0, x: -size * 0.04, y: 0)
            .shadow(color: rim.opacity(0.8), radius: size * 0.10, x: 0, y: size * 0.08)
    }

    func storyLettering(_ size: CGFloat, color: Color = .white, rim: Color = StoryPalette.plum) -> some View {
        font(StoryFont.title(size * 1.06))
            .foregroundStyle(color)
            .shadow(color: rim, radius: 0, x: 0, y: size * 0.07)
            .shadow(color: rim.opacity(0.85), radius: size * 0.06)
            .shadow(color: .black.opacity(0.35), radius: size * 0.16, y: size * 0.12)
    }
}

/// Buttons squash under the finger and spring back.
struct StoryPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(x: configuration.isPressed && !reduceMotion ? 1.03 : 1,
                         y: configuration.isPressed && !reduceMotion ? 0.92 : 1)
            .brightness(configuration.isPressed ? 0.07 : 0)
            .animation(.spring(response: 0.24, dampingFraction: 0.48), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, isPressed in if isPressed { GameAudioManager.shared.play(.tap) } }
    }
}

struct StoryButton: View {
    enum Style {
        case primary, secondary, amber, tan, ruby

        var art: String {
            switch self {
            case .primary: return "MenuPillGreen"
            case .secondary: return "StoryButtonPurple"
            case .amber: return "MenuPillAmber"
            case .tan: return "MenuPillTan"
            case .ruby: return "MenuPillRuby"
            }
        }

        /// A deep tone of the button itself, so white lettering stays readable on every colour.
        var rim: Color {
            switch self {
            case .primary: return Color(red: 0.05, green: 0.30, blue: 0.03)
            case .secondary: return StoryPalette.plum
            case .amber: return Color(red: 0.44, green: 0.17, blue: 0.0)
            case .tan: return Color(red: 0.38, green: 0.16, blue: 0.05)
            case .ruby: return Color(red: 0.36, green: 0.0, blue: 0.08)
            }
        }
    }

    let title: String
    let icon: String
    let identifier: String
    var style: Style = .secondary
    var height: CGFloat = 54
    var label: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .storyLettering(height * 0.35, rim: style.rim)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                // The words stand in the middle of the button, not in what the picture leaves over.
                .padding(.horizontal, height * 0.74)
                .frame(maxWidth: .infinity)
                .overlay(alignment: .leading) {
                    Image(icon).resizable().scaledToFit().frame(width: height * 0.66, height: height * 0.66)
                        .shadow(color: .black.opacity(0.3), radius: 2, y: 2)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, height * 0.36)
                .frame(height: height)
                .background {
                    Group {
                        if style == .secondary { Image(style.art).resizable() } else { PaintedPill(art: style.art) }
                    }
                    .shadow(color: .black.opacity(0.28), radius: 4, y: 3)
                    .accessibilityHidden(true)
                }
            .contentShape(Capsule())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(label ?? title)
        .accessibilityIdentifier(identifier)
    }
}

struct AssetCloseButton: View {
    let label: String
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image("StoryClose")
                .resizable()
                .scaledToFit()
                .frame(width: 44, height: 44)
                .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
                .contentShape(Circle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }
}

/// The same painted frame as Settings, for pages whose content flows.
struct StoryPanel<Content: View>: View {
    let title: String
    let closeLabel: String
    let closeIdentifier: String
    let onClose: () -> Void
    /// Spoken title, when it differs from the painted one.
    var titleLabel: String?
    var showsClose = true
    /// Living light around the leaves, and treasure that leaps from a prize when it is collected.
    var stage: PageStageScene?
    /// Friends who look over the panel; every page has its own number.
    var guests: Int?
    @ViewBuilder let content: () -> Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(PowerSaving.key) private var saving = false

    private static var beds: [MoteField.Bed] {
        [MoteField.Bed(middle: CGPoint(x: 78, y: 330), reach: 110), MoteField.Bed(middle: CGPoint(x: 1_006, y: 340), reach: 100),
         MoteField.Bed(middle: CGPoint(x: 120, y: 1_520), reach: 130), MoteField.Bed(middle: CGPoint(x: 950, y: 1_510), reach: 140)]
    }

    var body: some View {
        GeometryReader { geometry in
            let width = max(1, min(560, geometry.size.width - 8, (geometry.size.height - 24) / PageGrid.ratio))
            let grid = PageGrid(unit: width / PageGrid.width)
            ZStack(alignment: .topLeading) {
                if let guests { PanelGuests(turn: guests, width: width) }
                Image(showsClose ? "MenuPanelSettings" : "MenuPanelPlain")
                    .resizable()
                    .frame(width: width, height: width * PageGrid.ratio)
                    .shadow(color: .black.opacity(0.5), radius: 22, y: 14)
                    .accessibilityHidden(true)
                Text(title)
                    .pageTitle(76 * grid.unit)
                    .minimumScaleFactor(0.6)
                    .frame(width: 470 * grid.unit)
                    .position(grid.point(541, 240))
                    .accessibilityLabel(titleLabel ?? title)
                content()
                    .frame(width: 806 * grid.unit, height: 1_096 * grid.unit, alignment: .top)
                    .clipped()
                    .position(grid.point(533, 936))
                if showsClose {
                    // The close jewel is part of the painting; this is its touch area.
                    Button(action: onClose) { Color.clear.contentShape(Circle()) }
                        .buttonStyle(.plain)
                        .frame(width: max(48, 132 * grid.unit), height: max(48, 132 * grid.unit))
                        .accessibilityLabel(closeLabel)
                        .accessibilityIdentifier(closeIdentifier)
                        .position(grid.point(980, 239))
                }
                if let stage {
                    SpriteView(scene: stage, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(saving), options: [.allowsTransparency, .ignoresSiblingOrder])
                        .frame(width: width, height: width * PageGrid.ratio).allowsHitTesting(false).accessibilityHidden(true)
                        .onAppear {
                            stage.scaleMode = .resizeFill
                            stage.isCalm = CalmPreference.isCalm(reduceMotion: reduceMotion, saving: saving)
                            stage.bushes = Self.beds
                            stage.glints = [CGPoint(x: 541, y: 96), CGPoint(x: 541, y: 1_610), CGPoint(x: 1_000, y: 1_420)]
                            stage.fit(CGSize(width: width, height: width * PageGrid.ratio), unit: grid.unit, width: PageGrid.width, height: PageGrid.height, shelf: 1_560, origin: .zero)
                        }
                        .onChange(of: width) { _, width in
                            stage.fit(CGSize(width: width, height: width * PageGrid.ratio), unit: width / PageGrid.width, width: PageGrid.width, height: PageGrid.height, shelf: 1_560, origin: .zero)
                        }
                }
            }
            .coordinateSpace(name: PrizeStage.space)
            .environment(\.prizeStage, stage.map { PrizeStage(scene: $0, unit: grid.unit) })
            .frame(width: width, height: width * PageGrid.ratio)
            .modifier(PageArrival())
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct StoryToggleRow: View {
    let title: String
    let icon: String
    @Binding var isOn: Bool
    let identifier: String

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.6)) { isOn.toggle() }
        } label: {
            HStack(spacing: 10) {
                Image(icon).resizable().scaledToFit().frame(width: 34, height: 34)
                Text(title)
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(StoryPalette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 4)
                Image(isOn ? "MenuToggleOn" : "MenuToggleOff").resizable().scaledToFit().frame(width: 64)
            }
            .padding(.horizontal, 11)
            .frame(height: 50)
            .background(StoryRowSurface())
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title)
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityIdentifier(identifier)
    }
}

struct StoryRowSurface: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 15)
            .fill(LinearGradient(colors: [Color(red: 1, green: 0.93, blue: 0.83), Color(red: 1, green: 0.88, blue: 0.74)],
                                 startPoint: .top, endPoint: .bottom))
            .overlay(RoundedRectangle(cornerRadius: 15).stroke(Color(red: 0.93, green: 0.74, blue: 0.56).opacity(0.75), lineWidth: 1))
            .shadow(color: Color(red: 0.55, green: 0.30, blue: 0.18).opacity(0.22), radius: 2, y: 2)
    }
}

struct StorySlider: View {
    let title: String
    let icon: String
    @Binding var value: Double
    let identifier: String

    var body: some View {
        HStack(spacing: 9) {
            Image(icon).resizable().scaledToFit().frame(width: 24, height: 24)
            GeometryReader { geometry in
                let travel = max(1, geometry.size.width - 26)
                ZStack(alignment: .leading) {
                    Capsule().fill(StoryPalette.plum.opacity(0.85)).frame(height: 13)
                        .overlay(Capsule().stroke(StoryPalette.gold, lineWidth: 1.5))
                    Capsule()
                        .fill(LinearGradient(colors: [Color(red: 0.55, green: 0.86, blue: 0.24), Color(red: 0.18, green: 0.62, blue: 0.10)],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: 13 + travel * value, height: 8)
                        .padding(.leading, 3)
                    Image("CurrencyDiamond").resizable().scaledToFit().frame(width: 28, height: 28)
                        .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
                        .offset(x: travel * value)
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { gesture in
                    value = min(1, max(0, Double((gesture.location.x - 13) / travel)))
                })
            }
            Text("\(Int((value * 100).rounded()))%")
                .font(.system(size: 11, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(StoryPalette.inkSoft)
                .frame(width: 38, alignment: .trailing)
        }
        .frame(height: 34)
        .padding(.horizontal, 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title) volume")
        .accessibilityValue("\(Int(value * 100)) percent")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(1, value + 0.05)
            case .decrement: value = max(0, value - 0.05)
            @unknown default: break
            }
        }
        .accessibilityIdentifier(identifier)
    }
}

/// The counter of the shop painting, for the whole game: a jewel on a plum bar with a gold rim, and
/// a green plus where more can be had. It hops when its number changes, and light runs over the jewel.
struct RealmCounter: View {
    let art: String
    let count: Int
    /// Said more quietly beside the number: the wait for the next life, or what the number is out of.
    var note: String?
    var showsPlus = false
    var showsCount = true
    /// Lives carry their number inside the heart, as the owner painted them.
    var isInside = false

    @AppStorage(PowerSaving.key) private var savesPower = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hops = false
    @State private var gleams = false

    private static let side: CGFloat = 38

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            if showsCount && !isInside { number }
            if let note { Text(note).font(StoryFont.price(isInside ? 16 : 13)).foregroundStyle(isInside ? .white : Color(red: 1, green: 0.86, blue: 0.62)).monospacedDigit() }
        }
        .lineLimit(1)
        .fixedSize()
        .shadow(color: .black.opacity(0.5), radius: 1, y: 1)
        .padding(.leading, 23)
        .padding(.trailing, showsPlus ? 25 : 13)
        .frame(height: 31)
        .background { bar }
        .overlay(alignment: .trailing) {
            if showsPlus { Image("ShopPlus").resizable().scaledToFit().frame(width: 27, height: 27).shadow(color: .black.opacity(0.35), radius: 2, y: 1).offset(x: 3) }
        }
        .overlay(alignment: .leading) { jewel.offset(x: -Self.side / 2) }
        .padding(.leading, Self.side / 2)
        .padding(.trailing, showsPlus ? 3 : 0)
        .frame(height: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .onChange(of: count) { _, _ in
            guard !reduceMotion else { return }
            withAnimation(.spring(response: 0.18, dampingFraction: 0.5)) { hops = true }
            withAnimation(.spring(response: 0.42, dampingFraction: 0.45).delay(0.16)) { hops = false }
        }
        .onAppear {
            guard !reduceMotion, !savesPower, !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
            withAnimation(.easeInOut(duration: 0.9).delay(3.6).repeatForever(autoreverses: false)) { gleams = true }
        }
    }

    private var number: some View {
        Text(count.short).font(StoryFont.price(19)).foregroundStyle(.white).monospacedDigit()
            .contentTransition(.numericText(countsDown: false))
            .animation(.easeOut(duration: 0.3), value: count)
    }

    private var jewel: some View {
        Image(art).resizable().scaledToFit().frame(width: Self.side, height: Self.side)
            .overlay {
                LinearGradient(colors: [.clear, .white.opacity(0.75), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: 14, height: 60)
                    .rotationEffect(.degrees(24))
                    .offset(x: gleams ? 38 : -38)
                    .frame(width: Self.side, height: Self.side)
                    .mask { Image(art).resizable().scaledToFit() }
                    .allowsHitTesting(false)
            }
            .overlay { if isInside && showsCount { number.shadow(color: Color(red: 0.42, green: 0, blue: 0.04), radius: 1, y: 1).offset(y: -1) } }
            .scaleEffect(hops ? 1.24 : 1)
            .shadow(color: .black.opacity(0.42), radius: 3, y: 2)
    }

    private var bar: some View {
        let gold = LinearGradient(colors: [Color(red: 1, green: 0.90, blue: 0.62), Color(red: 0.96, green: 0.70, blue: 0.34)], startPoint: .top, endPoint: .bottom)
        let plum = LinearGradient(colors: [Color(red: 0.36, green: 0.09, blue: 0.38), Color(red: 0.25, green: 0.05, blue: 0.29)], startPoint: .top, endPoint: .bottom)
        return Capsule().fill(gold).overlay { Capsule().inset(by: 2.4).fill(plum) }.shadow(color: .black.opacity(0.4), radius: 3, y: 2)
    }
}
