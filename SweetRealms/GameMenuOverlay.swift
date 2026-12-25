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

    @State private var confirmsRestart = false
    @State private var showsGoals = false

    var body: some View {
        ZStack {
            StoryOverlayBackdrop(realm: realm)
            PaintedPage(painting: .gameMenu, title: "Game Menu", closeLabel: "Close game menu", closeIdentifier: "game.menu.close", onClose: onResume) { grid in
                PaintedMenuButton(title: "Resume", art: "MenuResume", identifier: "game.menu.resume", rim: Color(red: 0.05, green: 0.29, blue: 0.02),
                                  center: 545, height: 181, wordsAt: 598, size: 64, grid: grid, action: onResume)
                PaintedMenuButton(title: "Restart Level", art: "MenuRestartLevel", identifier: "game.menu.restart", rim: Color(red: 0.60, green: 0.29, blue: 0),
                                  center: 754, height: 170, wordsAt: 606, grid: grid) {
                    if restartCostsLife { confirmsRestart = true } else { onRestart() }
                }
                PaintedMenuButton(title: "Level Goals", art: "MenuLevelGoals", identifier: "game.menu.goals", rim: Color(red: 0.54, green: 0.29, blue: 0.07),
                                  center: 959, height: 165, wordsAt: 616, grid: grid) { showsGoals = true }
                PaintedMenuButton(title: "Sound & Settings", art: "MenuSoundSettings", identifier: "game.menu.settings", rim: Color(red: 0.54, green: 0.29, blue: 0.07),
                                  center: 1_161, height: 165, wordsAt: 625, size: 53, grid: grid, action: onSettings)
                PaintedMenuButton(title: "Quit to Map", art: "MenuQuit", identifier: "game.menu.atlas", rim: Color(red: 0.48, green: 0.02, blue: 0.09),
                                  center: 1_365, height: 166, wordsAt: 616, grid: grid, action: onOpenAtlas)
            }
            .opacity(showsGoals ? 0 : 1)
            .accessibilityHidden(showsGoals)
            if showsGoals { LevelGoalsPanel(game: game) { showsGoals = false } }
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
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

private enum GameSettingsPage {
    case language, accessibility, help
}

struct GameSettingsOverlay: View {
    @ObservedObject private var audioManager = GameAudioManager.shared
    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var consentManager: ConsentManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.openURL) private var openURL

    @ObservedObject var game: GameSession
    let onDismiss: () -> Void

    @AppStorage(PowerSaving.key) private var savesPower = false
    @State private var page: GameSettingsPage?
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
            PaintedPage(painting: .settings, title: "Settings", closeLabel: "Close settings", closeIdentifier: "settings.done", onClose: onDismiss) { grid in
                PaintedToggleRow(title: "Music", icon: "MenuRowMusic", iconWidth: 88, center: 468.5, height: 143,
                                 isOn: $audioManager.musicEnabled, identifier: "settings.audio.music", grid: grid)
                PaintedToggleRow(title: "Sound Effects", icon: "MenuRowSound", iconWidth: 102, center: 616.5, height: 137,
                                 isOn: $audioManager.effectsEnabled, identifier: "settings.audio.effects", grid: grid)
                PaintedToggleRow(title: "Realm Ambience", icon: "MenuRowAmbience", iconWidth: 96, center: 766, height: 144,
                                 isOn: $audioManager.ambienceEnabled, identifier: "settings.audio.ambience", grid: grid)
                PaintedToggleRow(title: "Vibration", icon: "MenuRowVibration", iconWidth: 112, center: 941, height: 134,
                                 isOn: Binding(get: { hapticsEnabled }, set: { hapticsEnabled = $0; GameHaptics.enabled = $0; GameHaptics.impact(.medium) }),
                                 identifier: "settings.audio.haptics", grid: grid)
                PaintedToggleRow(title: "Power Saving", icon: "MenuRowBattery", iconWidth: 104, center: 1_080, height: 136,
                                 isOn: $savesPower, identifier: "settings.powerSaving", grid: grid)
                PaintedTile(title: "Language", icon: "MenuTileLanguage", center: 228, identifier: "settings.tile.language", grid: grid) { page = .language }
                PaintedTile(title: "Accessibility", icon: "MenuTileAccess", center: 532, identifier: "settings.tile.accessibility", grid: grid) { page = .accessibility }
                PaintedTile(title: "Help & Support", icon: "MenuTileHelp", center: 840, identifier: "settings.tile.help", grid: grid) { page = .help }
            }
            .opacity(page == nil ? 1 : 0)
            .accessibilityHidden(page != nil)
            if let page { subpage(page) }
        }
        .alert("Purchases", isPresented: Binding(get: { store.message != nil }, set: { if !$0 { store.message = nil } })) {
            Button("OK") { store.message = nil }
        } message: { Text(store.message ?? "") }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("settings.screen")
    }

    private func subpage(_ page: GameSettingsPage) -> some View {
        let title: String
        switch page {
        case .language: title = "Language"
        case .accessibility: title = "Accessibility"
        case .help: title = "Help"
        }
        return StoryPanel(title: title, closeLabel: "Back to settings", closeIdentifier: "settings.page.close", onClose: { self.page = nil }) {
            ScrollView(.vertical) {
                VStack(spacing: 7) {
                    switch page {
                    case .language: languagePage
                    case .accessibility: accessibilityPage
                    case .help: helpPage
                    }
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 2)
            }
            .scrollIndicators(.hidden)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("settings.content")
        }
    }

    @ViewBuilder private var languagePage: some View {
        SettingsFactRow(title: "English", value: "In use", icon: "MenuTileLanguage", detail: "Every word, label and spoken description.")
        footnote("Sweet Realms speaks English for now. Dates and numbers follow the region set in iOS.")
        StoryButton(title: "Open iOS Settings", icon: "MenuGear", identifier: "settings.openSystem", style: .tan, height: 50, action: openSystemSettings)
    }

    @ViewBuilder private var accessibilityPage: some View {
        SettingsFactRow(title: "VoiceOver", value: voiceOverEnabled ? "On" : "Supported", icon: "KitIconEffects",
                        detail: "Gem cells and gameplay actions have spoken labels.")
        SettingsFactRow(title: "Reduce Motion", value: reduceMotion ? "On" : "Off", icon: "IconHaptics",
                        detail: "The realms rest still when iOS asks for less motion.")
        SettingsFactRow(title: "Gem Recognition", value: "Shape + colour", icon: "Sapphire",
                        detail: "Every gem has its own silhouette as well as its colour.")
        VStack(spacing: 0) {
            Text("Sound levels").pageLabel(17).padding(.top, 7)
            StorySlider(title: "Music", icon: "MenuRowMusic", value: musicVolume, identifier: "settings.volume.music")
            StorySlider(title: "Effects", icon: "MenuRowSound", value: effectsVolume, identifier: "settings.volume.effects")
            StorySlider(title: "Ambience", icon: "MenuRowAmbience", value: ambienceVolume, identifier: "settings.volume.ambience")
        }
        .background(StoryRowSurface())
        StoryButton(title: "Open iOS Settings", icon: "MenuGear", identifier: "settings.openSystem", style: .tan, height: 50, action: openSystemSettings)
    }

    @ViewBuilder private var helpPage: some View {
        SettingsFactRow(title: "Lightning Gem", value: "Match 4", icon: "LightningGem", detail: "Four in a line. It clears the whole row or column.")
        SettingsFactRow(title: "Blast Gem", value: "L", icon: "BoosterBomb", detail: "Lines that cross. It clears everything around it.")
        SettingsFactRow(title: "Wrapped Gem", value: "Square", icon: "HeartlightWrappedJewel", detail: "Four in a square. It shatters a wide circle and cracks obstacles twice.")
        SettingsFactRow(title: "Color Bomb", value: "Match 5", icon: "PrismaticSurge", detail: "Five in a line. Swap it to clear one colour, or to give that colour another power-up's magic.")
        StoryButton(title: "Restore Purchases", icon: "NavShop", identifier: "settings.restorePurchases", style: .amber, height: 50) {
            Task { await store.restore() }
        }
        if consentManager.isPrivacyOptionsRequired {
            StoryButton(title: "Privacy Options", icon: "KitIconHelp", identifier: "privacy.options.open", style: .tan, height: 50) {
                Task { await consentManager.presentPrivacyOptionsForm() }
            }
        }
        if let link = LegalLinks.support {
            StoryButton(title: "Get Support", icon: "KitIconHelp", identifier: "settings.support", style: .tan, height: 50) { openURL(link) }
        }
        if let link = LegalLinks.privacy {
            StoryButton(title: "Privacy Policy", icon: "KitIconHelp", identifier: "settings.privacy", style: .tan, height: 50) { openURL(link) }
        }
        if let link = LegalLinks.terms {
            StoryButton(title: "Terms of Use", icon: "KitIconHelp", identifier: "settings.terms", style: .tan, height: 50) { openURL(link) }
        }
        footnote("Your progress, coins and preferences are stored on this device.")
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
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
                Text(title).pageLabel(18)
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

struct StoryProgressBar: View {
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
            VStack(spacing: 7) {
                ScrollView(.vertical) { VStack(spacing: 7) {
                Text(game.levelTitle).storyTitle(21, color: StoryPalette.ink, rim: .clear).padding(.top, 2)
                goal(art: "NodeStar", title: "Score \(game.targetScore.formatted())", done: game.score, of: game.targetScore)
                ForEach(game.objectives) { objective in
                    let total = total(of: objective)
                    goal(art: objective.art, title: objective.name == "obstacles" ? "Clear every obstacle" : (objective.name == "held jewels" ? "Free every held jewel" : "Collect \(total)"),
                         done: max(0, total - objective.remaining), of: total)
                }
                ForEach(BlockerKind.allCases.filter(isPresent), id: \.self) { kind in rule(art: kind.artName, title: kind.displayName, detail: kind.rule) }
                ForEach(LockKind.allCases.filter { kind in game.definition.locks.values.contains { $0.kind == kind } }, id: \.self) { kind in
                    rule(art: kind.artName, title: kind.displayName, detail: kind.rule)
                }
                }
                .padding(.horizontal, 2) }
                .scrollIndicators(.hidden)
                StoryButton(title: "Back", icon: "MenuPlay", identifier: "level.goals.done", style: .primary, height: 52, action: onDone)
            }
        }
    }

    private func total(of objective: LevelObjective) -> Int {
        switch objective.name {
        case "obstacles": return max(objective.remaining, game.definition.blockers.count)
        case "held jewels": return max(objective.remaining, game.definition.locks.count)
        default: return game.definition.collectionTarget
        }
    }

    private func rule(art: String, title: String, detail: String) -> some View {
        HStack(spacing: 10) {
            Image(art).resizable().scaledToFit().frame(width: 38, height: 38).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).pageLabel(18)
                Text(detail).font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundStyle(StoryPalette.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(9)
        .background(StoryRowSurface())
    }

    private func isPresent(_ kind: BlockerKind) -> Bool {
        guard !game.definition.blockers.isEmpty else { return false }
        return kind == .ice ? game.definition.blockers.keys.contains { game.definition.blockerKinds[$0] == nil } : game.definition.blockerKinds.values.contains(kind)
    }

    private func goal(art: String, title: String, done: Int, of total: Int) -> some View {
        HStack(spacing: 10) {
            Image(art).resizable().scaledToFit().frame(width: 38, height: 38).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(title).pageLabel(18)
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
    @EnvironmentObject private var gameCenter: GameCenter
    @EnvironmentObject private var cloud: CloudSave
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
                        .font(StoryFont.title(23))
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
                    StoryProgressBar(value: Double(game.totalCampaignStars) / Double(GameSession.campaignStars))
                    Text("\(game.totalCampaignStars)/\(GameSession.campaignStars)").font(.system(size: 14, weight: .heavy, design: .rounded)).foregroundStyle(StoryPalette.ink)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(game.totalCampaignStars) of \(GameSession.campaignStars) stars")
                SettingsFactRow(title: "Levels restored", value: "\(game.completedCampaignLevels) of \(GameSession.campaignLength)", icon: "NavCastle")
                SettingsFactRow(title: "Star chest", value: "\(StarChest.every - StarChest.missing(stars: game.totalStars))/\(StarChest.every)", icon: "ShopTabGift",
                                detail: "Every \(StarChest.every) stars fill a chest with coins and boosters.")
                SettingsFactRow(title: "Wins in a row", value: "\(game.winStreak)", icon: "BoosterRockets",
                                detail: "Three, six and nine in a row leave gifts on your next board.")
                SettingsFactRow(title: "Best score", value: game.bestScore.formatted(), icon: "PrismaticSurge")
                HStack(spacing: 6) {
                    SettingsFactRow(title: "Diamonds", value: game.diamonds.formatted(), icon: "CurrencyDiamond")
                    SettingsFactRow(title: "Coins", value: game.coins.formatted(), icon: "CurrencyCoin")
                }
                if gameCenter.isSignedIn {
                    StoryButton(title: "Leaderboards", icon: "WinStar", identifier: "profile.leaderboards", style: .secondary, height: 50) { gameCenter.showLeaderboards() }
                    SettingsFactRow(title: "Game Center", value: gameCenter.playerName, icon: "NavFriends")
                } else {
                    SettingsFactRow(title: "Game Center", value: "Off", icon: "NavFriends", detail: "Sign in under Settings, Game Center on your iPhone to join the leaderboards. The game works without it.")
                }
                SettingsFactRow(title: "Saved progress", value: cloud.isAvailable ? "iCloud" : "This iPhone", icon: "NavMap",
                                detail: cloud.isAvailable ? "Your progress follows you to a new iPhone." : "Turn on iCloud to keep your progress when you change phones.")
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
