import SwiftUI

private enum GameUIAtlas {
    static let settingsPanel = CGRect(x: 0, y: 0, width: 768, height: 1536)
    static let gameMenuPanel = CGRect(x: 800, y: 0, width: 768, height: 1536)
    static let banner = CGRect(x: 0, y: 1560, width: 768, height: 192)
    static let row = CGRect(x: 800, y: 1560, width: 680, height: 128)
    static let primaryButton = CGRect(x: 0, y: 1780, width: 768, height: 192)
    static let secondaryButton = CGRect(x: 800, y: 1780, width: 768, height: 192)
    static let toggleOn = CGRect(x: 0, y: 2020, width: 256, height: 128)
    static let toggleOff = CGRect(x: 300, y: 2020, width: 256, height: 128)
    static let sliderTrack = CGRect(x: 600, y: 2052, width: 768, height: 64)
    static let sliderKnob = CGRect(x: 1400, y: 2018, width: 128, height: 128)
    static let tabActive = CGRect(x: 0, y: 2220, width: 320, height: 116)
    static let tabInactive = CGRect(x: 350, y: 2220, width: 320, height: 116)
    static let gear = CGRect(x: 0, y: 2430, width: 256, height: 256)
    static let gameMenu = CGRect(x: 300, y: 2430, width: 256, height: 256)
    static let close = CGRect(x: 600, y: 2430, width: 256, height: 256)
    static let music = CGRect(x: 900, y: 2430, width: 192, height: 192)
    static let effects = CGRect(x: 1110, y: 2430, width: 192, height: 192)
    static let ambience = CGRect(x: 1320, y: 2430, width: 192, height: 192)
    static let haptics = CGRect(x: 1530, y: 2430, width: 192, height: 192)
    static let currencyPill = CGRect(x: 0, y: 2780, width: 256, height: 128)
    static let boosterButton = CGRect(x: 300, y: 2780, width: 192, height: 192)
    static let boosterButtonSelected = CGRect(x: 510, y: 2780, width: 192, height: 192)
    static let footerButton = CGRect(x: 720, y: 2780, width: 192, height: 192)
    static let footerButtonSelected = CGRect(x: 930, y: 2780, width: 192, height: 192)
    static let boosterDock = CGRect(x: 0, y: 3020, width: 1280, height: 320)
}

/// Crops one individually authored vector element from the shared 4K UI atlas.
private struct GameUIAtlasSprite: View {
    let rect: CGRect

    var body: some View {
        GeometryReader { geometry in
            let scale = geometry.size.width / rect.width
            ZStack(alignment: .topLeading) {
                Image("GameUIAssetAtlas")
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 2048 * scale, height: 4096 * scale)
                    .offset(x: -rect.minX * scale, y: -rect.minY * scale)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
            .clipped()
        }
        // The atlas bitmap is decorative. Hide the entire cropped sprite container,
        // not just its Image child, so its 4K source-image bounds cannot become
        // an accessibility frame or an interactive hit target inside parent buttons.
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct AssetCloseButton: View {
    let label: String
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            GameUIAtlasSprite(rect: GameUIAtlas.close)
                .frame(width: 38, height: 38)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }
}

private struct GameMenuPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.965 : 1)
            .brightness(configuration.isPressed ? 0.06 : 0)
            .animation(.spring(response: 0.22, dampingFraction: 0.62), value: configuration.isPressed)
    }
}

private struct MenuActionButton: View {
    enum Style: Equatable { case primary, secondary }

    let title: String
    let iconName: String
    let identifier: String
    let style: Style
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                GameUIAtlasSprite(rect: style == .primary
                    ? GameUIAtlas.primaryButton
                    : GameUIAtlas.secondaryButton)
                HStack(spacing: 12) {
                    Group {
                        if iconName == "__settingsGear" {
                            GameUIAtlasSprite(rect: GameUIAtlas.gear)
                        } else {
                            Image(iconName).resizable().scaledToFit()
                        }
                    }
                    .frame(width: 31, height: 31)
                    .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
                    Text(title.uppercased())
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .tracking(0.9)
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.48), radius: 3, y: 2)
                    Spacer(minLength: 4)
                    Image("StarCrystal")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 22, height: 22)
                }
                .padding(.horizontal, 22)
            }
            .frame(height: 62)
            .contentShape(RoundedRectangle(cornerRadius: 30))
        }
        .buttonStyle(GameMenuPressStyle())
        .accessibilityLabel(title)
        .accessibilityIdentifier(identifier)
    }
}

struct GameMenuOverlay: View {
    let realm: String
    let onResume: () -> Void
    let onSettings: () -> Void
    let onOpenAtlas: () -> Void
    let onOpenCollection: () -> Void
    let onOpenShop: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var panelPresented = false
    @State private var glowPulse = false

    var body: some View {
        GeometryReader { geometry in
            let panelWidth = min(480, max(300, min(geometry.size.width - 20, (geometry.size.height - 12) * 0.5)))
            let panelHeight = min(panelWidth * 2, geometry.size.height - 12)

            ZStack {
                FantasyBackdrop(realm: realm)
                Color(red: 0.035, green: 0.018, blue: 0.09).opacity(0.54)
                AtlasAmbientParticleField(tint: Color(red: 0.88, green: 0.46, blue: 1),
                                          realmNumber: 4, reducedMotion: reduceMotion)
                    .opacity(0.82)

                ZStack {
                    GameUIAtlasSprite(rect: GameUIAtlas.gameMenuPanel)
                    VStack(spacing: 8) {
                        HStack {
                            Spacer()
                            AssetCloseButton(label: "Close game menu",
                                             identifier: "game.menu.close",
                                             action: onResume)
                        }

                        GameUIAtlasSprite(rect: GameUIAtlas.banner)
                            .overlay {
                                Text("GAME MENU")
                                    .font(.system(size: 20, weight: .black, design: .rounded))
                                    .tracking(1.3)
                                    .foregroundStyle(.white)
                                    .shadow(color: .black.opacity(0.55), radius: 3, y: 2)
                            }
                            .frame(height: 64)

                        Text("YOUR ADVENTURE AWAITS")
                            .font(.system(size: 9, weight: .black, design: .rounded))
                            .tracking(1.8)
                            .foregroundStyle(Color(red: 0.58, green: 0.30, blue: 0.74))

                        VStack(spacing: 8) {
                            MenuActionButton(title: "Resume", iconName: "StarCrystal",
                                             identifier: "game.menu.resume", style: .primary, action: onResume)
                            MenuActionButton(title: "Settings", iconName: "__settingsGear",
                                             identifier: "game.menu.settings", style: .secondary, action: onSettings)
                            MenuActionButton(title: "Realm Atlas", iconName: "EmeraldFar",
                                             identifier: "game.menu.atlas", style: .secondary, action: onOpenAtlas)
                            MenuActionButton(title: "Collection", iconName: "RainbowPrism",
                                             identifier: "game.menu.collection", style: .secondary, action: onOpenCollection)
                            MenuActionButton(title: "Treasure Shop", iconName: "RewardChest",
                                             identifier: "game.menu.shop", style: .secondary, action: onOpenShop)
                        }
                        Spacer(minLength: 8)
                    }
                    .padding(.horizontal, panelWidth * 0.12)
                    .padding(.top, panelHeight * 0.045)
                    .padding(.bottom, panelHeight * 0.055)
                }
                .frame(width: panelWidth, height: panelHeight)
                .scaleEffect(panelPresented ? 1 : 0.92)
                .opacity(panelPresented ? 1 : 0)
                .shadow(color: Color.purple.opacity(glowPulse ? 0.42 : 0.18),
                        radius: glowPulse ? 28 : 14, y: 8)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .onAppear {
                withAnimation(.spring(response: 0.52, dampingFraction: 0.78)) {
                    panelPresented = true
                }
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
                    glowPulse = true
                }
            }
            .onChange(of: reduceMotion) { _, reduced in
                if reduced { glowPulse = false }
                else {
                    withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
                        glowPulse = true
                    }
                }
            }
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
        .accessibilityIdentifier("game.menu")
    }
}

private enum GameSettingsTab: String, CaseIterable {
    case sound, game, accessibility

    var title: String {
        switch self {
        case .sound: "SOUND"
        case .game: "GAME"
        case .accessibility: "ACCESS"
        }
    }
}

struct GameSettingsOverlay: View {
    @ObservedObject private var audioManager = GameAudioManager.shared
    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var consentManager: ConsentManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled

    let game: GameSession
    let onDismiss: () -> Void

    @State private var selectedTab: GameSettingsTab = .sound
    @State private var panelPresented = false
    @State private var glowPulse = false

    private var musicVolume: Binding<Double> {
        Binding(get: { Double(audioManager.musicVolume) },
                set: { audioManager.musicVolume = Float($0) })
    }
    private var effectsVolume: Binding<Double> {
        Binding(get: { Double(audioManager.effectsVolume) },
                set: { audioManager.effectsVolume = Float($0) })
    }
    private var ambienceVolume: Binding<Double> {
        Binding(get: { Double(audioManager.ambienceVolume) },
                set: { audioManager.ambienceVolume = Float($0) })
    }

    var body: some View {
        GeometryReader { geometry in
            let panelWidth = min(480, max(300, min(geometry.size.width - 20, (geometry.size.height - 12) * 0.5)))
            let panelHeight = min(panelWidth * 2, geometry.size.height - 12)

            ZStack {
                FantasyBackdrop(realm: realmForLevel(game.level))
                Color(red: 0.025, green: 0.012, blue: 0.075).opacity(0.56)
                AtlasAmbientParticleField(tint: Color(red: 0.88, green: 0.46, blue: 1),
                                          realmNumber: 5, reducedMotion: reduceMotion)
                    .opacity(0.78)

                ZStack {
                    GameUIAtlasSprite(rect: GameUIAtlas.settingsPanel)
                    VStack(spacing: 9) {
                        HStack {
                            Spacer()
                            AssetCloseButton(label: "Close settings",
                                             identifier: "settings.done",
                                             action: onDismiss)
                        }

                        GameUIAtlasSprite(rect: GameUIAtlas.banner)
                            .overlay {
                                Text("SETTINGS")
                                    .font(.system(size: 20, weight: .black, design: .rounded))
                                    .tracking(1.5)
                                    .foregroundStyle(.white)
                                    .shadow(color: .black.opacity(0.55), radius: 3, y: 2)
                            }
                            .frame(height: 62)

                        HStack(spacing: 5) {
                            ForEach(GameSettingsTab.allCases, id: \.self) { tab in
                                settingsTabButton(tab, width: (panelWidth * 0.73) / 3)
                            }
                        }
                        .padding(.top, 1)

                        ScrollView(.vertical) {
                            Group {
                                switch selectedTab {
                                case .sound: soundPage
                                case .game: gamePage
                                case .accessibility: accessibilityPage
                                }
                            }
                            .padding(.bottom, 8)
                        }
                        .scrollIndicators(.hidden)
                        .accessibilityIdentifier("settings.content")
                    }
                    .padding(.horizontal, panelWidth * 0.12)
                    .padding(.top, panelHeight * 0.055)
                    .padding(.bottom, panelHeight * 0.065)
                }
                .frame(width: panelWidth, height: panelHeight)
                .scaleEffect(panelPresented ? 1 : 0.94)
                .opacity(panelPresented ? 1 : 0)
                .shadow(color: Color.purple.opacity(glowPulse ? 0.38 : 0.16),
                        radius: glowPulse ? 24 : 12, y: 7)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .onAppear {
                withAnimation(.spring(response: 0.48, dampingFraction: 0.80)) {
                    panelPresented = true
                }
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 3.0).repeatForever(autoreverses: true)) {
                    glowPulse = true
                }
            }
            .onChange(of: reduceMotion) { _, reduced in
                if reduced { glowPulse = false }
                else {
                    withAnimation(.easeInOut(duration: 3.0).repeatForever(autoreverses: true)) {
                        glowPulse = true
                    }
                }
            }
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
        .accessibilityIdentifier("settings.screen")
    }

    private func settingsTabButton(_ tab: GameSettingsTab, width: CGFloat) -> some View {
        let selected = selectedTab == tab
        return Button {
            withAnimation(.easeInOut(duration: 0.16)) { selectedTab = tab }
        } label: {
            GameUIAtlasSprite(rect: selected ? GameUIAtlas.tabActive : GameUIAtlas.tabInactive)
                .overlay {
                    Text(tab.title)
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .tracking(0.5)
                        .foregroundStyle(selected ? .white : Color(red: 0.34, green: 0.18, blue: 0.42))
                }
                .frame(width: width, height: width * 0.3625)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title.capitalized)
        .accessibilityIdentifier("settings.tab.\(tab.rawValue)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var soundPage: some View {
        VStack(spacing: 8) {
            audioToggle("Music", icon: GameUIAtlas.music, binding: $audioManager.musicEnabled,
                        identifier: "settings.audio.music")
            audioToggle("Sound Effects", icon: GameUIAtlas.effects, binding: $audioManager.effectsEnabled,
                        identifier: "settings.audio.effects")
            audioToggle("Realm Ambience", icon: GameUIAtlas.ambience, binding: $audioManager.ambienceEnabled,
                        identifier: "settings.audio.ambience")
            audioToggle("Haptic Feedback", icon: GameUIAtlas.haptics,
                        binding: Binding(get: { GameHaptics.enabled }, set: { GameHaptics.enabled = $0 }),
                        identifier: "settings.audio.haptics")

            Text("VOLUME")
                .font(.system(size: 9, weight: .black, design: .rounded))
                .tracking(1.6)
                .foregroundStyle(Color(red: 0.52, green: 0.27, blue: 0.61))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 8)
                .padding(.top, 4)

            JewelSlider(title: "Music", icon: GameUIAtlas.music, value: musicVolume,
                        identifier: "settings.volume.music")
            JewelSlider(title: "Effects", icon: GameUIAtlas.effects, value: effectsVolume,
                        identifier: "settings.volume.effects")
            JewelSlider(title: "Ambience", icon: GameUIAtlas.ambience, value: ambienceVolume,
                        identifier: "settings.volume.ambience")
        }
    }

    private func audioToggle(_ title: String, icon: CGRect, binding: Binding<Bool>, identifier: String) -> some View {
        AssetToggleButton(title: title, icon: icon, binding: binding, identifier: identifier)
    }

    private var gamePage: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                SettingsStatCard(title: "CURRENT LEVEL", value: "\(game.level)", icon: "StarCrystal")
                SettingsStatCard(title: "BEST SCORE", value: "\(game.bestScore)", icon: "RewardChest")
            }
            SettingsStatCard(title: "LEVELS UNLOCKED", value: "\(game.highestUnlockedLevel) / 30",
                             icon: "EmeraldFar")
            MenuActionButton(title: "Restore Purchases", iconName: "RewardChest",
                             identifier: "settings.restorePurchases", style: .secondary) {
                Task { await store.restore() }
            }
            if consentManager.isPrivacyOptionsRequired {
                MenuActionButton(title: "Privacy Options", iconName: "__settingsGear",
                                 identifier: "privacy.options.open", style: .secondary) {
                    Task { await consentManager.presentPrivacyOptionsForm() }
                }
            }
            Text("Your campaign progress and audio preferences are stored on this device.")
                .font(.system(size: 9, weight: .medium, design: .rounded))
                .foregroundStyle(Color(red: 0.40, green: 0.28, blue: 0.35))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 10)
        }
    }

    private var accessibilityPage: some View {
        VStack(spacing: 9) {
            SettingsInfoRow(title: "VoiceOver", value: voiceOverEnabled ? "ENABLED" : "SUPPORTED",
                            detail: "Gem cells and gameplay actions expose spoken labels.",
                            icon: GameUIAtlas.haptics)
            SettingsInfoRow(title: "Reduce Motion", value: reduceMotion ? "ON" : "OFF",
                            detail: "SweetRealms follows the motion preference set in iOS.",
                            icon: GameUIAtlas.ambience)
            SettingsInfoRow(title: "Gem Recognition", value: "SHAPE + COLOUR",
                            detail: "Each gem family has a distinct silhouette as well as its colour.",
                            icon: GameUIAtlas.music)
            Text("System accessibility preferences are managed in iOS Settings. SweetRealms adapts its board feedback and animation to those preferences.")
                .font(.system(size: 9, weight: .medium, design: .rounded))
                .foregroundStyle(Color(red: 0.40, green: 0.28, blue: 0.35))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 10)
        }
    }

    private func realmForLevel(_ level: Int) -> String {
        switch level {
        case 1...10: "EmeraldEnchantment"
        case 11...20: "CrystalAurora"
        default: "CelestialKingdom"
        }
    }
}

private struct AssetToggleButton: View {
    let title: String
    let icon: CGRect
    @Binding var binding: Bool
    let identifier: String

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.22, dampingFraction: 0.72)) {
                binding.toggle()
            }
        } label: {
            HStack(spacing: 8) {
                HStack(spacing: 9) {
                    GameUIAtlasSprite(rect: icon).frame(width: 34, height: 34)
                    Text(title)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 0.26, green: 0.13, blue: 0.31))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 6)
                GameUIAtlasSprite(rect: binding
                                  ? GameUIAtlas.toggleOn : GameUIAtlas.toggleOff)
                    .frame(width: 60, height: 30)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 11)
            .background { GameUIAtlasSprite(rect: GameUIAtlas.row) }
            .frame(height: 55)
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(binding ? "On" : "Off")
        .accessibilityIdentifier(identifier)
    }
}

private struct JewelSlider: View {
    let title: String
    let icon: CGRect
    @Binding var value: Double
    let identifier: String

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 7) {
                GameUIAtlasSprite(rect: icon).frame(width: 23, height: 23)
                Text(title)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(red: 0.31, green: 0.16, blue: 0.36))
                Spacer()
                Text("\(Int(value * 100))%")
                    .font(.system(size: 9, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(Color(red: 0.45, green: 0.21, blue: 0.56))
            }
            GeometryReader { geometry in
                let travel = max(0, geometry.size.width - 28)
                ZStack(alignment: .leading) {
                    GameUIAtlasSprite(rect: GameUIAtlas.sliderTrack).frame(height: 16)
                    Capsule()
                        .fill(LinearGradient(colors: [Color(red: 0.17, green: 0.84, blue: 0.76),
                                                      Color(red: 0.51, green: 0.33, blue: 0.90)],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(0, travel * value), height: 7)
                        .padding(.leading, 8)
                    GameUIAtlasSprite(rect: GameUIAtlas.sliderKnob)
                        .frame(width: 28, height: 28)
                        .offset(x: travel * value)
                }
                .frame(height: 30)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { gesture in
                    guard travel > 0 else { return }
                    value = min(1, max(0, (gesture.location.x - 14) / travel))
                })
            }
            .frame(height: 30)
        }
        .padding(.horizontal, 10)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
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

private struct SettingsStatCard: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        GameUIAtlasSprite(rect: GameUIAtlas.row)
            .overlay {
                HStack(spacing: 7) {
                    Image(icon).resizable().scaledToFit().frame(width: 28, height: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 7, weight: .black, design: .rounded))
                            .tracking(0.6)
                            .foregroundStyle(Color(red: 0.51, green: 0.32, blue: 0.42))
                        Text(value)
                            .font(.system(size: 15, weight: .black, design: .rounded).monospacedDigit())
                            .foregroundStyle(Color(red: 0.27, green: 0.12, blue: 0.35))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10)
            }
            .frame(height: 62)
    }
}

private struct SettingsInfoRow: View {
    let title: String
    let value: String
    let detail: String
    let icon: CGRect

    var body: some View {
        GameUIAtlasSprite(rect: GameUIAtlas.row)
            .overlay {
                HStack(spacing: 9) {
                    GameUIAtlasSprite(rect: icon).frame(width: 34, height: 34)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(title)
                                .font(.system(size: 11, weight: .black, design: .rounded))
                                .foregroundStyle(Color(red: 0.26, green: 0.13, blue: 0.31))
                            Spacer()
                            Text(value)
                                .font(.system(size: 8, weight: .black, design: .rounded))
                                .foregroundStyle(Color(red: 0.24, green: 0.55, blue: 0.27))
                        }
                        Text(detail)
                            .font(.system(size: 8, weight: .medium, design: .rounded))
                            .foregroundStyle(Color(red: 0.43, green: 0.31, blue: 0.39))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, 10)
            }
            .frame(minHeight: 62)
    }
}

struct GameMenuOpenButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            GameUIAtlasSprite(rect: GameUIAtlas.gameMenu)
                .frame(width: 42, height: 42)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open game menu")
        .accessibilityIdentifier("game.menu.open")
        .accessibilityAction(.default, action)
    }
}

struct GameTitleRibbon: View {
    var body: some View {
        GameUIAtlasSprite(rect: GameUIAtlas.banner)
            .overlay {
                Text("SWEET REALMS")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.48), radius: 3, y: 2)
            }
            .frame(width: 128, height: 38)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Sweet Realms")
    }
}

struct GameCurrencyPillSurface: View {
    var body: some View {
        // A background GeometryReader otherwise inherits the header's wide
        // proposal and expands the coin button's hit frame across the row.
        // Keep the decorative sprite bounded to the currency pill itself.
        GameUIAtlasSprite(rect: GameUIAtlas.currencyPill)
            .frame(width: 64, height: 32)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

struct GamePrimaryActionSurface: View {
    var body: some View { GameUIAtlasSprite(rect: GameUIAtlas.primaryButton) }
}

struct GameBoosterButtonSurface: View {
    let selected: Bool
    var body: some View {
        GameUIAtlasSprite(rect: selected ? GameUIAtlas.boosterButtonSelected : GameUIAtlas.boosterButton)
    }
}

struct GameFooterButtonSurface: View {
    let selected: Bool
    var body: some View {
        GameUIAtlasSprite(rect: selected ? GameUIAtlas.footerButtonSelected : GameUIAtlas.footerButton)
    }
}

struct GameBoosterDockSurface: View {
    var body: some View { GameUIAtlasSprite(rect: GameUIAtlas.boosterDock) }
}
