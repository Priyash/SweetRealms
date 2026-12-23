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
        }
    }

    static func plaque(for realm: AtlasRealm) -> [Color] {
        switch realm {
        case .emerald: return [Color(red: 0.06, green: 0.36, blue: 0.20), Color(red: 0.02, green: 0.18, blue: 0.12)]
        case .crystal: return [Color(red: 0.34, green: 0.16, blue: 0.62), Color(red: 0.15, green: 0.07, blue: 0.36)]
        case .celestial: return [Color(red: 0.46, green: 0.20, blue: 0.44), Color(red: 0.22, green: 0.08, blue: 0.30)]
        }
    }
}

extension View {
    /// Chunky storybook lettering: bright face, dark rim, soft drop.
    /// Storybook italics for the names of places and pages.
    func storyTitle(_ size: CGFloat, color: Color = .white, rim: Color = StoryPalette.plum) -> some View {
        font(.custom("Georgia-BoldItalic", size: size))
            .foregroundStyle(color)
            .shadow(color: rim, radius: 0, x: 0, y: size * 0.07)
            .shadow(color: rim, radius: 0, x: size * 0.04, y: 0)
            .shadow(color: rim, radius: 0, x: -size * 0.04, y: 0)
            .shadow(color: rim.opacity(0.8), radius: size * 0.10, x: 0, y: size * 0.08)
    }

    func storyLettering(_ size: CGFloat, color: Color = .white, rim: Color = StoryPalette.plum) -> some View {
        font(.system(size: size, weight: .black, design: .rounded))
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
    }
}

struct StoryButton: View {
    enum Style {
        case primary, secondary, amber, tan, ruby

        var art: String {
            switch self {
            case .primary: return "StoryButtonGreen"
            case .secondary: return "StoryButtonPurple"
            case .amber: return "StoryButtonAmber"
            case .tan: return "StoryButtonTan"
            case .ruby: return "StoryButtonRuby"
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
                .padding(.leading, height * 0.62)
                .frame(maxWidth: .infinity)
                .overlay(alignment: .leading) {
                    Image(icon).resizable().scaledToFit().frame(width: height * 0.66, height: height * 0.66)
                        .shadow(color: .black.opacity(0.3), radius: 2, y: 2)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, height * 0.36)
                .frame(height: height)
                .background {
                    Image(style.art).resizable()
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

/// The flowered parchment panel. Content is laid out inside its painted frame.
struct StoryPanel<Content: View>: View {
    let title: String
    let closeLabel: String
    let closeIdentifier: String
    let onClose: () -> Void
    /// A friend who sits on the ribbon.
    var friend: CompanionCharacter?
    var friendMood: CompanionEmotion = .happy
    /// Spoken title, when it differs from the painted one.
    var titleLabel: String?
    var showsClose = true
    @ViewBuilder let content: () -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var presented = false
    @State private var breathing = false

    private static var artRatio: CGFloat { 884.0 / 532.0 }

    var body: some View {
        GeometryReader { geometry in
            let width = min(430, geometry.size.width - 10, (geometry.size.height - 70) / Self.artRatio)
            let height = width * Self.artRatio
            ZStack {
                Image("StoryPanel")
                    .resizable()
                    .frame(width: width, height: height)
                    .shadow(color: .black.opacity(0.45), radius: 20, y: 12)
                    .shadow(color: Color.purple.opacity(breathing ? 0.55 : 0.18), radius: breathing ? 30 : 14)
                    .accessibilityHidden(true)
                Text(title)
                    .storyTitle(width * 0.074)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: width * 0.42)
                    .position(x: width / 2, y: height * 0.133)
                    .accessibilityLabel(titleLabel ?? title)
                content()
                    .frame(width: width * 0.76, height: height * 0.672, alignment: .top)
                    .clipped()
                    .position(x: width / 2, y: height * 0.548)
                if let friend {
                    CompanionView(character: friend, mood: friendMood, canSleep: false)
                        .frame(width: width * 0.30, height: width * 0.30)
                        .position(x: width * 0.235, y: height * 0.026)
                }
                if showsClose {
                    AssetCloseButton(label: closeLabel, identifier: closeIdentifier, action: onClose)
                        .position(x: width * 0.905, y: height * 0.128)
                }
            }
            .frame(width: width, height: height)
            .rotation3DEffect(.degrees(presented || reduceMotion ? 0 : -16), axis: (x: 1, y: 0, z: 0), anchor: .bottom)
            .scaleEffect(presented || reduceMotion ? 1 : 0.72)
            .offset(y: presented || reduceMotion ? 0 : 90)
            .opacity(presented ? 1 : 0)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear {
            withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.46, dampingFraction: 0.68)) { presented = true }
            guard !reduceMotion, !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
            withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) { breathing = true }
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
                Image(isOn ? "KitToggleOn" : "KitToggleOff").resizable().scaledToFit().frame(width: 64)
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
                    Image("CurrencyGem").resizable().scaledToFit().frame(width: 28, height: 28)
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

/// Heart, coin and star counters shown over the world and the board.
struct StoryCurrencyPill: View {
    let icon: String
    let value: String
    var showsPlus = false

    var body: some View {
        HStack(spacing: 4) {
            Text(value)
                .font(.system(size: 14, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .fixedSize()
            if showsPlus { Image("ButtonPlus").resizable().scaledToFit().frame(width: 20, height: 20) }
        }
        .padding(.leading, 26)
        .padding(.trailing, showsPlus ? 4 : 11)
        .frame(height: 27)
        .background {
            Capsule()
                .fill(LinearGradient(colors: [Color(red: 0.33, green: 0.11, blue: 0.35), Color(red: 0.17, green: 0.05, blue: 0.21)],
                                     startPoint: .top, endPoint: .bottom))
                .overlay(Capsule().stroke(LinearGradient(colors: [Color(red: 1, green: 0.92, blue: 0.60), Color(red: 0.83, green: 0.50, blue: 0.14)],
                                                         startPoint: .top, endPoint: .bottom), lineWidth: 2))
                .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
        }
        .overlay(alignment: .leading) {
            Image(icon).resizable().scaledToFit().frame(width: 32, height: 32).offset(x: -9)
                .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
        }
        .padding(.leading, 9)
        .accessibilityElement(children: .ignore)
    }
}
