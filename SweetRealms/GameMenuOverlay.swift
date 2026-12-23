import SwiftUI

struct GameMenuOverlay: View {
    let realm: String
    let restartCostsLife: Bool
    let onResume: () -> Void
    let onRestart: () -> Void
    let onSettings: () -> Void
    let onOpenAtlas: () -> Void
    let onOpenCollection: () -> Void
    let onOpenShop: () -> Void

    @State private var confirmsRestart = false

    var body: some View {
        ZStack {
            StoryOverlayBackdrop(realm: realm)
            StoryPanel(title: "Game Menu", closeLabel: "Close game menu",
                       closeIdentifier: "game.menu.close", onClose: onResume) {
                VStack(spacing: 7) {
                    StoryButton(title: "Resume", icon: "StarCrystal", identifier: "game.menu.resume",
                                style: .primary, height: 60, action: onResume)
                    StoryButton(title: "Restart Level", icon: "SwirlOrb", identifier: "game.menu.restart") {
                        if restartCostsLife { confirmsRestart = true } else { onRestart() }
                    }
                    StoryButton(title: "Settings", icon: "ButtonGear", identifier: "game.menu.settings", action: onSettings)
                    StoryButton(title: "Realm Atlas", icon: "NavMap", identifier: "game.menu.atlas", action: onOpenAtlas)
                    StoryButton(title: "Collection", icon: "NavCollection", identifier: "game.menu.collection", action: onOpenCollection)
                    StoryButton(title: "Treasure Shop", icon: "NavShop", identifier: "game.menu.shop", action: onOpenShop)
                }
                .padding(.top, 4)
            }
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("game.menu")
        .confirmationDialog("Restart this level?", isPresented: $confirmsRestart, titleVisibility: .visible) {
            Button("Restart and lose 1 life", role: .destructive, action: onRestart)
            Button("Keep playing", role: .cancel) {}
        }
    }
}

private struct StoryOverlayBackdrop: View {
    let realm: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            FantasyBackdrop(realm: realm)
            LinearGradient(colors: [StoryPalette.night.opacity(0.50), StoryPalette.night.opacity(0.74)], startPoint: .top, endPoint: .bottom)
            AtlasAmbientParticleField(tint: Color(red: 1, green: 0.80, blue: 0.46), realmNumber: 4,
                                      reducedMotion: reduceMotion || ProcessInfo.processInfo.arguments.contains("--uitesting"))
        }
        .ignoresSafeArea()
    }
}

private enum GameSettingsTab: String, CaseIterable {
    case sound, game, accessibility

    var title: String {
        switch self {
        case .sound: return "Sound"
        case .game: return "Game"
        case .accessibility: return "Access"
        }
    }
}

struct GameSettingsOverlay: View {
    @ObservedObject private var audioManager = GameAudioManager.shared
    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var consentManager: ConsentManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled

    @ObservedObject var game: GameSession
    let onDismiss: () -> Void

    @State private var selectedTab: GameSettingsTab = .sound
    @State private var hapticsEnabled = GameHaptics.enabled

    private var musicVolume: Binding<Double> {
        Binding(get: { Double(audioManager.musicVolume) }, set: { audioManager.musicVolume = Float($0); audioManager.objectWillChange.send() })
    }
    private var effectsVolume: Binding<Double> {
        Binding(get: { Double(audioManager.effectsVolume) }, set: { audioManager.effectsVolume = Float($0); audioManager.objectWillChange.send() })
    }
    private var ambienceVolume: Binding<Double> {
        Binding(get: { Double(audioManager.ambienceVolume) }, set: { audioManager.ambienceVolume = Float($0); audioManager.objectWillChange.send() })
    }

    var body: some View {
        ZStack {
            StoryOverlayBackdrop(realm: "World" + AtlasRealm.containing(level: game.level).artName)
            StoryPanel(title: "Settings", closeLabel: "Close settings", closeIdentifier: "settings.done", onClose: onDismiss) {
                VStack(spacing: 8) {
                    HStack(spacing: 5) {
                        ForEach(GameSettingsTab.allCases, id: \.self) { tab in tabButton(tab) }
                    }
                    ScrollView(.vertical) {
                        VStack(spacing: 6) {
                            switch selectedTab {
                            case .sound: soundPage
                            case .game: gamePage
                            case .accessibility: accessibilityPage
                            }
                        }
                        .padding(.vertical, 3)
                        .padding(.horizontal, 2)
                    }
                    .scrollIndicators(.hidden)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("settings.content")
                }
            }
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("settings.screen")
    }

    private func tabButton(_ tab: GameSettingsTab) -> some View {
        let selected = tab == selectedTab
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selectedTab = tab }
        } label: {
            Text(tab.title)
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundStyle(selected ? .white : StoryPalette.inkSoft)
                .frame(maxWidth: .infinity)
                .frame(height: 34)
                .background {
                    if selected {
                        Image("StoryButtonPurple").resizable().accessibilityHidden(true)
                    } else {
                        Capsule().fill(Color(red: 0.95, green: 0.78, blue: 0.62).opacity(0.65))
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(tab.title)
        .accessibilityIdentifier("settings.tab.\(tab.rawValue)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    @ViewBuilder private var soundPage: some View {
        StoryToggleRow(title: "Music", icon: "KitIconMusic", isOn: $audioManager.musicEnabled, identifier: "settings.audio.music")
        StoryToggleRow(title: "Sound Effects", icon: "KitIconEffects", isOn: $audioManager.effectsEnabled, identifier: "settings.audio.effects")
        StoryToggleRow(title: "Realm Ambience", icon: "KitIconAmbience", isOn: $audioManager.ambienceEnabled, identifier: "settings.audio.ambience")
        StoryToggleRow(title: "Haptic Feedback", icon: "IconHaptics",
                       isOn: Binding(get: { hapticsEnabled }, set: { hapticsEnabled = $0; GameHaptics.enabled = $0; GameHaptics.impact(.medium) }),
                       identifier: "settings.audio.haptics")
        StorySlider(title: "Music", icon: "KitIconMusic", value: musicVolume, identifier: "settings.volume.music")
        StorySlider(title: "Effects", icon: "KitIconEffects", value: effectsVolume, identifier: "settings.volume.effects")
        StorySlider(title: "Ambience", icon: "KitIconAmbience", value: ambienceVolume, identifier: "settings.volume.ambience")
    }

    @ViewBuilder private var gamePage: some View {
        SettingsFactRow(title: "Current level", value: "\(game.level)", icon: "NavMap")
        SettingsFactRow(title: "Best score", value: "\(game.bestScore)", icon: "NodeStar")
        SettingsFactRow(title: "Levels unlocked", value: "\(min(30, game.highestUnlockedLevel)) / 30", icon: "NavRewards")
        StoryButton(title: "Restore Purchases", icon: "NavShop", identifier: "settings.restorePurchases", height: 48) {
            Task { await store.restore() }
        }
        if consentManager.isPrivacyOptionsRequired {
            StoryButton(title: "Privacy Options", icon: "KitIconHelp", identifier: "privacy.options.open", height: 48) {
                Task { await consentManager.presentPrivacyOptionsForm() }
            }
        }
        footnote("Your campaign progress and audio preferences are stored on this device.")
    }

    @ViewBuilder private var accessibilityPage: some View {
        SettingsFactRow(title: "VoiceOver", value: voiceOverEnabled ? "On" : "Supported", icon: "KitIconEffects",
                        detail: "Gem cells and gameplay actions have spoken labels.")
        SettingsFactRow(title: "Reduce Motion", value: reduceMotion ? "On" : "Off", icon: "IconHaptics",
                        detail: "The realms rest still when iOS asks for less motion.")
        SettingsFactRow(title: "Gem Recognition", value: "Shape + colour", icon: "Sapphire",
                        detail: "Every gem has its own silhouette as well as its colour.")
        footnote("Change these in iOS Settings. Sweet Realms adapts automatically.")
    }

    private func footnote(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .foregroundStyle(StoryPalette.inkSoft)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 8)
            .padding(.top, 4)
    }
}

private struct SettingsFactRow: View {
    let title: String
    let value: String
    let icon: String
    var detail: String?

    var body: some View {
        HStack(spacing: 10) {
            Image(icon).resizable().scaledToFit().frame(width: 34, height: 34).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15, weight: .heavy, design: .rounded)).foregroundStyle(StoryPalette.ink)
                if let detail {
                    Text(detail)
                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(StoryPalette.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 4)
            Text(value)
                .font(.system(size: 14, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(Color(red: 0.55, green: 0.13, blue: 0.62))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .background(StoryRowSurface())
    }
}

struct GameMenuOpenButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image("ButtonGear").resizable().scaledToFit().frame(width: 44, height: 44)
                .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
                .contentShape(Circle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Open game menu")
        .accessibilityIdentifier("game.menu.open")
    }
}
