import GameCore
import SwiftUI

struct GameMenuOverlay: View {
    @ObservedObject var game: GameSession
    let realm: String
    let restartCostsLife: Bool
    let onResume: () -> Void
    let onRestart: () -> Void
    let onSettings: () -> Void
    let onOpenAtlas: () -> Void
    let onOpenCollection: () -> Void
    let onOpenShop: () -> Void

    private enum Page { case goals, profile }
    @State private var confirmsRestart = false
    @State private var page: Page?

    var body: some View {
        ZStack {
            StoryOverlayBackdrop(realm: realm)
            StoryPanel(title: "Game Menu", closeLabel: "Close game menu", closeIdentifier: "game.menu.close", onClose: onResume,
                       friend: .forRealm(.containing(level: game.level))) {
                VStack(spacing: 8) {
                    StoryButton(title: "Resume", icon: "MenuPlay", identifier: "game.menu.resume", style: .primary, height: 64, action: onResume)
                    StoryButton(title: "Restart Level", icon: "MenuRestart", identifier: "game.menu.restart", style: .amber, height: 56) {
                        if restartCostsLife { confirmsRestart = true } else { onRestart() }
                    }
                    StoryButton(title: "Level Goals", icon: "MenuGoals", identifier: "game.menu.goals", style: .tan, height: 56) { page = .goals }
                    StoryButton(title: "Settings", icon: "MenuGear", identifier: "game.menu.settings", style: .tan, height: 56, action: onSettings)
                    StoryButton(title: "Quit to Map", icon: "MenuHome", identifier: "game.menu.atlas", style: .ruby, height: 56, action: onOpenAtlas)
                    HStack(spacing: 8) {
                        StoryTile(title: "Profile", icon: "MenuProfile", identifier: "game.menu.profile") { page = .profile }
                        StoryTile(title: "Collection", icon: "NavCollection", identifier: "game.menu.collection", action: onOpenCollection)
                        StoryTile(title: "Shop", icon: "NavShop", identifier: "game.menu.shop", label: "Treasure Shop", action: onOpenShop)
                    }
                    .padding(.top, 3)
                }
                .padding(.top, 10)
            }
            .opacity(page == nil ? 1 : 0)
            .accessibilityHidden(page != nil)
            switch page {
            case .goals: LevelGoalsPanel(game: game) { page = nil }
            case .profile: ProfilePanel(game: game) { page = nil }
            case nil: EmptyView()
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

    var icon: String {
        switch self {
        case .sound: return "KitIconMusic"
        case .game: return "MenuGear"
        case .accessibility: return "MenuAccess"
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
            StoryPanel(title: "Settings", closeLabel: "Close settings", closeIdentifier: "settings.done", onClose: onDismiss,
                       friend: .forRealm(.containing(level: game.level)), friendMood: .idle) {
                VStack(spacing: 8) {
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
                    HStack(spacing: 8) {
                        ForEach(GameSettingsTab.allCases, id: \.self) { tab in
                            StoryTile(title: tab.title, icon: tab.icon, identifier: "settings.tab.\(tab.rawValue)", selected: tab == selectedTab) {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selectedTab = tab }
                            }
                        }
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("settings.screen")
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

/// A small parchment tile with a painted icon, used along the foot of a page.
struct StoryTile: View {
    let title: String
    let icon: String
    let identifier: String
    var label: String?
    var selected = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(icon).resizable().scaledToFit().frame(height: 38).accessibilityHidden(true)
                Text(title)
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundStyle(StoryPalette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background {
                RoundedRectangle(cornerRadius: 16)
                    .fill(LinearGradient(colors: selected ? [Color(red: 1, green: 0.88, blue: 0.52), Color(red: 0.98, green: 0.70, blue: 0.28)]
                                                          : [Color(red: 1, green: 0.90, blue: 0.74), Color(red: 0.98, green: 0.79, blue: 0.56)],
                                         startPoint: .top, endPoint: .bottom))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(StoryPalette.gold, lineWidth: selected ? 3 : 1.5))
                    .shadow(color: Color(red: 0.55, green: 0.30, blue: 0.18).opacity(0.35), radius: 2, y: 3)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(label ?? title)
        .accessibilityIdentifier(identifier)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct StoryProgressBar: View {
    let value: Double
    var tint = [Color(red: 1, green: 0.42, blue: 0.70), Color(red: 1, green: 0.80, blue: 0.34)]

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(StoryPalette.plum.opacity(0.88))
                Capsule().fill(LinearGradient(colors: tint, startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(12, geometry.size.width * min(1, max(0, value))))
                    .padding(2)
                Capsule().stroke(StoryPalette.gold, lineWidth: 2)
            }
        }
        .frame(height: 16)
        .accessibilityHidden(true)
    }
}

/// What is left to do on this board, and how its obstacles behave.
private struct LevelGoalsPanel: View {
    @ObservedObject var game: GameSession
    let onDone: () -> Void

    var body: some View {
        StoryPanel(title: "Level \(game.level)", closeLabel: "Close level goals", closeIdentifier: "level.goals.close", onClose: onDone) {
            VStack(spacing: 9) {
                Text(game.levelTitle).storyTitle(21, color: StoryPalette.ink, rim: .clear).padding(.top, 8)
                goal(art: "NodeStar", title: "Score \(game.targetScore.formatted())", done: game.score, of: game.targetScore)
                ForEach(game.objectives) { objective in
                    let total = objective.name == "obstacles" ? max(objective.remaining, game.definition.blockers.count) : game.definition.collectionTarget
                    goal(art: objective.art, title: objective.name == "obstacles" ? "Clear every obstacle" : "Collect \(total)", done: max(0, total - objective.remaining), of: total)
                }
                ForEach(BlockerKind.allCases.filter(isPresent), id: \.self) { kind in
                    HStack(spacing: 10) {
                        Image(kind.artName).resizable().scaledToFit().frame(width: 38, height: 38).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(kind.displayName).font(.system(size: 15, weight: .heavy, design: .rounded)).foregroundStyle(StoryPalette.ink)
                            Text(kind.rule).font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundStyle(StoryPalette.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(9)
                    .background(StoryRowSurface())
                }
                Spacer(minLength: 0)
                StoryButton(title: "Back", icon: "MenuPlay", identifier: "level.goals.done", style: .primary, height: 52, action: onDone)
            }
        }
    }

    private func isPresent(_ kind: BlockerKind) -> Bool {
        guard !game.definition.blockers.isEmpty else { return false }
        return kind == .ice ? game.definition.blockers.keys.contains { game.definition.blockerKinds[$0] == nil } : game.definition.blockerKinds.values.contains(kind)
    }

    private func goal(art: String, title: String, done: Int, of total: Int) -> some View {
        HStack(spacing: 10) {
            Image(art).resizable().scaledToFit().frame(width: 38, height: 38).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.system(size: 15, weight: .heavy, design: .rounded)).foregroundStyle(StoryPalette.ink)
                StoryProgressBar(value: Double(done) / Double(max(1, total)))
            }
            if done >= total { Image(systemName: "checkmark.circle.fill").font(.system(size: 24)).foregroundStyle(Color(red: 0.20, green: 0.62, blue: 0.12)) }
        }
        .padding(9)
        .background(StoryRowSurface())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(min(done, total)) of \(total)")
    }
}

/// The player's own page. Every number is earned in the game; nothing is invented.
struct ProfilePanel: View {
    @ObservedObject var game: GameSession
    let onDone: () -> Void
    @AppStorage("sr.profile.name") private var name = ""
    @FocusState private var editsName: Bool

    private struct Badge: Identifiable {
        let title: String
        let art: String
        let earned: Bool
        var id: String { title }
    }

    private var badges: [Badge] {
        [Badge(title: "First win", art: "MenuProfile", earned: game.completedCampaignLevels >= 1),
         Badge(title: "Emerald", art: "Emerald", earned: game.completedCampaignLevels >= 10),
         Badge(title: "Aurora", art: "Sapphire", earned: game.completedCampaignLevels >= 20),
         Badge(title: "Celestial", art: "StarCrystal", earned: game.completedCampaignLevels >= 30),
         Badge(title: "30 stars", art: "NodeStar", earned: game.totalCampaignStars >= 30),
         Badge(title: "Royal", art: "HeartlightOverdrive", earned: game.totalCampaignStars >= 90)]
    }

    var body: some View {
        StoryPanel(title: "My Profile", closeLabel: "Close profile", closeIdentifier: "profile.close", onClose: onDone) {
            ScrollView(.vertical) { VStack(spacing: 8) {
                ZStack {
                    Image("KitMedallionSapphire").resizable().scaledToFit().frame(width: 104, height: 104).accessibilityHidden(true)
                    CompanionView(character: .forRealm(.containing(level: game.level)), mood: .happy, canSleep: false)
                        .frame(width: 84, height: 84)
                }
                .padding(.top, 6)
                HStack(spacing: 6) {
                    TextField("Realm Keeper", text: $name)
                        .font(.custom("Georgia-BoldItalic", size: 22))
                        .foregroundStyle(StoryPalette.ink)
                        .multilineTextAlignment(.center)
                        .submitLabel(.done)
                        .focused($editsName)
                        .onChange(of: name) { _, value in if value.count > 18 { name = String(value.prefix(18)) } }
                        .accessibilityLabel("Your name")
                        .accessibilityIdentifier("profile.name")
                    Button { editsName = true } label: { Image(systemName: "pencil.circle.fill").font(.system(size: 26)).foregroundStyle(StoryPalette.plum).frame(width: 44, height: 44) }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Edit your name")
                }
                .frame(height: 36)
                HStack(spacing: 8) {
                    Image("NodeStar").resizable().scaledToFit().frame(width: 34, height: 34)
                    StoryProgressBar(value: Double(game.totalCampaignStars) / 90)
                    Text("\(game.totalCampaignStars)/90").font(.system(size: 14, weight: .heavy, design: .rounded)).foregroundStyle(StoryPalette.ink)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(game.totalCampaignStars) of 90 stars")
                SettingsFactRow(title: "Levels restored", value: "\(game.completedCampaignLevels) of 30", icon: "NavMap")
                SettingsFactRow(title: "Best score", value: game.bestScore.formatted(), icon: "PrismaticSurge")
                HStack(spacing: 6) {
                    SettingsFactRow(title: "Lives", value: "\(game.lives)", icon: "CurrencyHeart")
                    SettingsFactRow(title: "Coins", value: game.coins.formatted(), icon: "CurrencyCoin")
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                    ForEach(badges) { badge in
                        VStack(spacing: 1) {
                            Image(badge.art).resizable().scaledToFit().frame(height: 34)
                                .saturation(badge.earned ? 1 : 0).opacity(badge.earned ? 1 : 0.35)
                            Text(badge.title).font(.system(size: 11, weight: .heavy, design: .rounded)).foregroundStyle(badge.earned ? StoryPalette.ink : StoryPalette.inkSoft)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(StoryRowSurface())
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(badge.title) badge, \(badge.earned ? "earned" : "not earned yet")")
                    }
                }
            }
            .padding(.bottom, 12) }
            .scrollIndicators(.hidden)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("profile")
    }
}
