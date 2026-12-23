import GameCore
import SpriteKit
import SwiftUI

private struct RealmLandmarkMilestone: Identifiable {
    let level: Int
    let title: String
    let symbol: String
    let shortTitle: String
    var id: Int { level }

    static func milestones(for realm: AtlasRealm) -> [RealmLandmarkMilestone] {
        switch realm.rawValue {
        case 1:
            return [
                RealmLandmarkMilestone(level: 3, title: "Heartflowers bloom", symbol: "camera.macro", shortTitle: "Flowers"),
                RealmLandmarkMilestone(level: 5, title: "Crystal bridge restored", symbol: "water.waves", shortTitle: "Bridge"),
                RealmLandmarkMilestone(level: 7, title: "Village lanterns awaken", symbol: "lamp.desk.fill", shortTitle: "Lanterns"),
                RealmLandmarkMilestone(level: 10, title: "Heart-tree castle awakens", symbol: "building.2.fill", shortTitle: "Castle")
            ]
        case 2:
            return [
                RealmLandmarkMilestone(level: 13, title: "Crystal garden illuminates", symbol: "sparkles", shortTitle: "Garden"),
                RealmLandmarkMilestone(level: 15, title: "Floating bridge restored", symbol: "water.waves", shortTitle: "Bridge"),
                RealmLandmarkMilestone(level: 17, title: "Observatory lights awaken", symbol: "telescope", shortTitle: "Observatory"),
                RealmLandmarkMilestone(level: 20, title: "Crystal Palace awakens", symbol: "building.2.fill", shortTitle: "Palace")
            ]
        default:
            return [
                RealmLandmarkMilestone(level: 23, title: "Celestial garden blooms", symbol: "leaf.fill", shortTitle: "Garden"),
                RealmLandmarkMilestone(level: 25, title: "Sun bridge returns", symbol: "sun.max.fill", shortTitle: "Sun bridge"),
                RealmLandmarkMilestone(level: 27, title: "Temple lights awaken", symbol: "building.columns.fill", shortTitle: "Temple"),
                RealmLandmarkMilestone(level: 30, title: "Celestial Crown restored", symbol: "crown.fill", shortTitle: "Crown")
            ]
        }
    }
}

/// The living world map.
///
/// `AtlasScene` draws everything the player sees. This view lays transparent,
/// fully accessible controls over it inside a native scroll view, so scrolling
/// physics, VoiceOver, Dynamic hit testing and UI automation stay system-provided.
struct CampaignMapView: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(PowerSaving.key) private var savesPower = false
    @AppStorage("sr.atlas.lastSeenUnlocked") private var lastSeenUnlocked = 1
    @State private var activeDockSheet: AtlasDockDestination?
    @State private var enteredRealm: AtlasRealm?
    /// Which way the current level lies when it has scrolled out of sight.
    @State private var currentLevelIs: VerticalEdge?
    @State private var realmTitleTask: Task<Void, Never>?
    @State private var scene = AtlasScene(size: CGSize(width: 390, height: 844))
    let onSelectLevel: (Int) -> Void
    var onOpenShop: () -> Void = {}
    var onOpenCollection: () -> Void = {}

    private let bottomInset: CGFloat = 34

    var body: some View {
        GeometryReader { viewport in
            let scale = viewport.size.width / AtlasWorld.width
            ZStack(alignment: .top) {
                SpriteView(scene: scene, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(savesPower), options: [.ignoresSiblingOrder])
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)

                ScrollViewReader { proxy in
                    ScrollView(.vertical) {
                        journeyControls(scale: scale)
                            .background {
                                // Scenery taps sit under the level buttons, so they never steal one.
                                Color.clear.contentShape(Rectangle())
                                    .onTapGesture(coordinateSpace: .named("campaignAtlasScroll")) { scene.touch(atViewPoint: $0) }
                                    .accessibilityHidden(true)
                            }
                            .padding(.bottom, bottomInset)
                            .background {
                                GeometryReader { content in
                                    let top = content.frame(in: .named("campaignAtlasScroll")).minY
                                    Color.clear
                                        .onAppear { scene.scroll(contentTop: top) }
                                        .onChange(of: top) { _, value in
                                            scene.scroll(contentTop: value)
                                            trackCurrentLevel(contentTop: value, scale: scale, viewport: viewport.size.height)
                                        }
                                }
                            }
                    }
                    .coordinateSpace(name: "campaignAtlasScroll")
                    .scrollIndicators(.hidden)
                    .defaultScrollAnchor(.bottom)
                    .accessibilityIdentifier("campaign.map.scroll")
                    .onAppear { focusCurrentLevel(proxy, animated: false) }
                    .overlay(alignment: .bottom) {
                        VStack(spacing: 4) {
                            if let edge = currentLevelIs {
                                jumpButton(edge) { focusCurrentLevel(proxy, animated: !reduceMotion) }
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                                    .padding(.trailing, 6)
                                    .transition(reduceMotion ? .opacity : .scale(scale: 0.4).combined(with: .opacity))
                            }
                            playButton
                            AtlasBottomDock(
                                onShop: onOpenShop,
                                onPowerUps: { activeDockSheet = .powerUps },
                                onMap: { focusCurrentLevel(proxy, animated: !reduceMotion) },
                                onQuests: { activeDockSheet = .quests },
                                onCollection: onOpenCollection
                            )
                        }
                        .padding(.horizontal, 8)
                        .padding(.bottom, max(8, viewport.safeAreaInsets.bottom - 8))
                    }
                }

                header
                    .padding(.top, max(12, viewport.safeAreaInsets.top))
                    .padding(.horizontal, 12)
                if let enteredRealm {
                    RealmTitle(realm: enteredRealm)
                        .id(enteredRealm)
                        .padding(.top, viewport.size.height * 0.24)
                        .allowsHitTesting(false)
                        .transition(reduceMotion ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
                }
            }
            .ignoresSafeArea()
        }
        .sheet(item: $activeDockSheet) { destination in
            AtlasDockInfoSheet(destination: destination)
                .environmentObject(game)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("campaign.map")
        .onAppear(perform: prepareScene)
        .onDisappear {
            GameAudioManager.shared.startMusic(named: GameAudioManager.shared.trackForCurrentLevel(game.level))
        }
    }

    /// Music, ambience and a title follow the traveller into each realm.
    private func enter(_ realm: AtlasRealm) {
        let isArrival = realmTitleTask == nil
        GameAudioManager.shared.startMusic(named: GameAudioManager.shared.trackForCurrentLevel(realm.levels.lowerBound))
        realmTitleTask?.cancel()
        if !isArrival {
            GameAudioManager.shared.play(.chapterTransition)
            GameHaptics.impact(.medium)
        }
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.5, dampingFraction: 0.62)) { enteredRealm = realm }
        realmTitleTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.2))
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.35)) { enteredRealm = nil }
        }
    }

    private func prepareScene() {
        scene.onRealmEntered = { realm in
            // Defer: SpriteKit reports this from inside its own frame update.
            Task { @MainActor in enter(realm) }
        }
        scene.onMilestone = {
            GameAudioManager.shared.play(.restoration)
            GameHaptics.impact(.heavy)
        }
        let unlocked = min(30, game.highestUnlockedLevel)
        let isNew = unlocked > lastSeenUnlocked && unlocked == min(30, game.level)
        scene.configure(AtlasProgress(currentLevel: min(30, game.level), highestUnlocked: unlocked, stars: game.levelStars),
                        celebrating: isNew ? unlocked : nil)
        lastSeenUnlocked = unlocked
    }

    private func trackCurrentLevel(contentTop: CGFloat, scale: CGFloat, viewport: CGFloat) {
        let y = contentTop + (AtlasWorld.height - AtlasWorld.position(of: min(30, game.level)).y) * scale
        let edge: VerticalEdge? = y < 110 ? .top : (y > viewport - 150 ? .bottom : nil)
        guard edge != currentLevelIs else { return }
        withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.38, dampingFraction: 0.6)) { currentLevelIs = edge }
    }

    /// Glides back to the player's own medallion from anywhere in the atlas.
    private func jumpButton(_ edge: VerticalEdge, action: @escaping () -> Void) -> some View {
        Button {
            GameHaptics.impact(.light)
            action()
        } label: {
            ZStack {
                Image("NodeCurrent").resizable().scaledToFit().frame(width: 70)
                Text("\(min(30, game.level))").storyLettering(20).offset(y: -5)
                Image(systemName: edge == .top ? "chevron.up" : "chevron.down")
                    .font(.system(size: 15, weight: .black))
                    .foregroundStyle(StoryPalette.gold)
                    .shadow(color: .black.opacity(0.6), radius: 1, y: 1)
                    .offset(y: edge == .top ? -40 : 34)
            }
            .frame(width: 74, height: 88)
            .shadow(color: .black.opacity(0.45), radius: 6, y: 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Jump to current level \(min(30, game.level))")
        .accessibilityIdentifier("atlas.jumpToCurrent")
    }

    private func focusCurrentLevel(_ proxy: ScrollViewProxy, animated: Bool) {
        let level = min(game.level, 30)
        let target = "campaign.level.\(level)"
        let anchor: UnitPoint = level <= 2 ? .bottom : .center
        DispatchQueue.main.asyncAfter(deadline: .now() + (animated ? 0 : 0.05)) {
            if animated {
                withAnimation(.spring(response: 0.75, dampingFraction: 0.86)) { proxy.scrollTo(target, anchor: anchor) }
            } else {
                proxy.scrollTo(target, anchor: anchor)
            }
        }
    }

    // MARK: Transparent controls over the painted world

    private func journeyControls(scale: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(1...30, id: \.self) { level in
                levelButton(level, scale: scale)
            }
            ForEach(AtlasRealm.allCases, id: \.rawValue) { realm in
                if let geometry = AtlasWorld.realms[realm] {
                    RealmPlaque(realm: realm,
                                restored: RealmLandmarkMilestone.milestones(for: realm).filter { $0.level <= game.completedCampaignLevels }.count,
                                isUnlocked: game.highestUnlockedLevel >= realm.levels.lowerBound)
                        .position(screenPoint(geometry.plaque, scale: scale))
                }
            }
            ForEach([2, 3], id: \.self) { destination in
                if let gate = AtlasWorld.gates[destination], let realm = AtlasRealm(rawValue: destination) {
                    RealmGateBadge(realm: realm, isUnlocked: game.highestUnlockedLevel >= realm.levels.lowerBound)
                        .position(screenPoint(gate, scale: scale))
                }
            }
        }
        .frame(width: AtlasWorld.width * scale, height: AtlasWorld.height * scale)
    }

    private func screenPoint(_ point: CGPoint, scale: CGFloat) -> CGPoint {
        CGPoint(x: point.x * scale, y: (AtlasWorld.height - point.y) * scale)
    }

    private func levelButton(_ level: Int, scale: CGFloat) -> some View {
        let definition = LevelDesign.definition(for: level)
        let unlocked = level <= game.highestUnlockedLevel
        let current = level == game.level
        let side = max(46, AtlasWorld.nodeSize(of: level) * scale)
        let stars = game.stars(for: level)
        let details = (current ? ", current level" : "") + (stars > 0 ? ", \(stars) stars" : "")
        return Button {
            GameAudioManager.shared.play(.levelSelect)
            GameHaptics.impact(.medium)
            scene.acknowledgeSelection(of: level)
            DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0 : 0.22)) { onSelectLevel(level) }
        } label: {
            Color.clear.frame(width: side, height: side).contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
        .accessibilityLabel(unlocked ? "Level \(level), \(definition.name)\(details)" : "Level \(level), locked")
        .accessibilityIdentifier("campaign.level.\(level)")
        .id("campaign.level.\(level)")
        .position(screenPoint(AtlasWorld.position(of: level), scale: scale))
    }

    // MARK: Heads-up display

    private var header: some View {
        VStack(spacing: 7) {
            HStack(spacing: 8) {
                AssetCloseButton(label: "Close world map", identifier: "campaign.map.close") { dismiss() }
                Spacer(minLength: 0)
                StoryCurrencyPill(icon: "CurrencyHeart", value: "\(game.lives)")
                    .accessibilityLabel("\(game.lives) lives")
                Button(action: onOpenShop) { StoryCurrencyPill(icon: "CurrencyCoin", value: "\(game.coins)", showsPlus: true) }
                    .buttonStyle(StoryPressStyle())
                    .accessibilityLabel("\(game.coins) coins. Open shop")
                StoryCurrencyPill(icon: "NodeStar", value: "\(game.totalCampaignStars)/90")
                    .accessibilityLabel("\(game.totalCampaignStars) of 90 stars")
            }
            HStack(alignment: .top) {
                Text("THE REALM ATLAS")
                    .storyLettering(14)
                    .tracking(1)
                    .padding(.horizontal, 26)
                    .padding(.vertical, 8)
                    .background { Image("StoryButtonPurple").resizable().accessibilityHidden(true) }
                    .accessibilityIdentifier("campaign.map.title")
                Spacer()
                if game.canClaimDailyReward {
                    Button { game.claimDailyReward() } label: {
                        VStack(spacing: -3) {
                            Image("NavRewards").resizable().scaledToFit().frame(width: 46, height: 46)
                            Text("Daily").storyLettering(11)
                        }
                    }
                    .buttonStyle(StoryPressStyle())
                    .accessibilityLabel("Claim daily treasure")
                    .accessibilityIdentifier("atlas.daily")
                }
            }
        }
        .background(alignment: .top) {
            LinearGradient(colors: [StoryPalette.night.opacity(0.62), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 150)
                .padding(.horizontal, -12)
                .padding(.top, -70)
                .allowsHitTesting(false)
        }
    }

    private var playButton: some View {
        Button {
            GameAudioManager.shared.play(.levelLaunch)
            onSelectLevel(game.level)
        } label: {
            HStack(spacing: 9) {
                Image(systemName: "play.fill")
                    .font(.system(size: 17, weight: .black))
                    .foregroundStyle(StoryPalette.gold)
                    .shadow(color: .black.opacity(0.4), radius: 1, y: 1)
                VStack(spacing: -2) {
                    Text("Level \(game.level)").storyLettering(17, rim: Color(red: 0.03, green: 0.26, blue: 0.05))
                    Text(game.levelTitle)
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white.opacity(0.94))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .padding(.horizontal, 28)
            .frame(width: 208, height: 60)
            .background { PaintedPill(art: "MenuPillGreen") }
            .contentShape(Capsule())
            .shadow(color: .black.opacity(0.4), radius: 8, y: 5)
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Level \(game.level) — Play \(game.levelTitle)")
        .accessibilityIdentifier("campaign.map.playCurrent")
    }
}

private struct RealmPlaque: View {
    let realm: AtlasRealm
    let restored: Int
    let isUnlocked: Bool

    var body: some View {
        VStack(spacing: 2) {
            Text(realm.title.capitalized)
                .storyLettering(13)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text("Levels \(realm.levels.lowerBound)–\(realm.levels.upperBound)")
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .foregroundStyle(StoryPalette.accent(for: realm))
            HStack(spacing: 3) {
                ForEach(0..<4, id: \.self) { index in
                    Image(index < restored ? "NodeStar" : "NodeStarEmpty").resizable().scaledToFit().frame(width: 13, height: 13)
                }
            }
            .accessibilityHidden(true)
            Text("\(restored)/4 LANDMARKS RESTORED")
                .font(.system(size: 7.5, weight: .black, design: .rounded))
                .foregroundStyle(.white.opacity(0.86))
                .accessibilityIdentifier("campaign.restoration.chapter.\(realm.rawValue)")
        }
        .frame(width: 122)
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background {
            RoundedRectangle(cornerRadius: 17)
                .fill(LinearGradient(colors: StoryPalette.plaque(for: realm), startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 17).stroke(LinearGradient(
                    colors: [Color(red: 1, green: 0.93, blue: 0.62), Color(red: 0.86, green: 0.53, blue: 0.16), Color(red: 1, green: 0.86, blue: 0.44)],
                    startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 3))
                .shadow(color: .black.opacity(0.45), radius: 7, y: 5)
        }
        .overlay(alignment: .top) {
            Image(realm == .emerald ? "Emerald" : (realm == .crystal ? "CurrencyGem" : "Pearl"))
                .resizable().scaledToFit().frame(width: 30, height: 30).offset(y: -20)
                .accessibilityHidden(true)
        }
        .saturation(isUnlocked ? 1 : 0.55)
        .allowsHitTesting(false)
    }
}

private struct RealmGateBadge: View {
    let realm: AtlasRealm
    let isUnlocked: Bool

    private var requirement: Int { realm.levels.lowerBound - 1 }

    var body: some View {
        HStack(spacing: 7) {
            Image(isUnlocked ? "StarCrystal" : "ChainLock").resizable().scaledToFit().frame(width: 24, height: 24)
            Text(isUnlocked ? "Portal open" : "Clear level \(requirement)").storyLettering(12)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background {
            Capsule()
                .fill(LinearGradient(colors: StoryPalette.plaque(for: realm), startPoint: .top, endPoint: .bottom).opacity(0.94))
                .overlay(Capsule().stroke(StoryPalette.gold.opacity(isUnlocked ? 1 : 0.6), lineWidth: 2))
                .shadow(color: StoryPalette.accent(for: realm).opacity(isUnlocked ? 0.8 : 0.2), radius: 10)
        }
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isUnlocked
            ? "Portal open. Continue to \(realm.title)."
            : "Sealed realm gate. Complete level \(requirement) to unlock \(realm.title).")
        .accessibilityIdentifier("campaign.realm.gate.to.\(realm.rawValue)")
    }
}

private enum AtlasDockDestination: String, Identifiable, Equatable {
    case powerUps
    case quests
    var id: String { rawValue }
}

private struct AtlasBottomDock: View {
    let onShop: () -> Void
    let onPowerUps: () -> Void
    let onMap: () -> Void
    let onQuests: () -> Void
    let onCollection: () -> Void

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            dockButton("SHOP", art: "NavShop", id: "atlas.dock.shop", action: onShop)
            dockButton("POWER-UPS", art: "NavPowerUps", id: "atlas.dock.powerUps", action: onPowerUps)
            mapButton
            dockButton("QUESTS", art: "NavQuests", id: "atlas.dock.quests", action: onQuests)
            dockButton("COLLECTION", art: "NavCollection", id: "atlas.dock.collection", action: onCollection)
        }
        .padding(.horizontal, 12)
        .frame(height: 78)
        .background {
            Image("StoryDock").resizable().shadow(color: .black.opacity(0.5), radius: 9, y: 5).accessibilityHidden(true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("campaign.map.dock")
    }

    private var mapButton: some View {
        Button(action: onMap) {
            Image("DockMapMedallion").resizable().scaledToFit().frame(width: 104)
                .overlay(alignment: .bottom) { Text("Map").storyLettering(13).padding(.bottom, 7) }
                .shadow(color: StoryPalette.gold.opacity(0.6), radius: 10)
                .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .frame(width: 100)
        .accessibilityLabel("MAP")
        .accessibilityIdentifier("atlas.dock.map")
    }

    private func dockButton(_ title: String, art: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Image(art).resizable().scaledToFit().frame(height: 48)
                    .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                Text(title.capitalized)
                    .storyLettering(10.5)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(title)
        .accessibilityIdentifier(id)
    }
}

private struct AtlasDockInfoSheet: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.dismiss) private var dismiss
    let destination: AtlasDockDestination

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.14, green: 0.07, blue: 0.25), Color(red: 0.035, green: 0.025, blue: 0.11)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(destination == .powerUps ? "POWER-UPS" : "SPARK'S QUEST")
                            .accessibilityIdentifier(destination == .powerUps ? "atlas.powerUps.sheet" : "atlas.quests.sheet")
                            .font(.system(size: 16, weight: .black, design: .rounded))
                            .tracking(1)
                            .foregroundStyle(Color(red: 1, green: 0.86, blue: 0.51))
                        Text(destination == .powerUps ? "Helpful magic for your next match" : "Your current realm objective")
                            .font(.system(size: 10, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.68))
                    }
                    Spacer()
                    AssetCloseButton(label: "Close panel", identifier: "atlas.dock.sheet.close") {
                        dismiss()
                    }
                    .buttonStyle(StoryPressStyle())
                }
                .padding(12)
                .background {
                    Image("StoryButtonPurple").resizable().accessibilityHidden(true).allowsHitTesting(false)
                }

                if destination == .powerUps {
                    ScrollView { VStack(spacing: 10) {
                        powerUpRow("Magic Hammer", asset: "MagicMallet", detail: "Break a chosen blocker or jewel.")
                        powerUpRow("Rainbow Prism", asset: "PrismaticSurge", detail: "Clear a colour from the board.")
                        powerUpRow("Shuffle", asset: "SwirlOrb", detail: "Rearrange the board when you need a new plan.")
                        powerUpRow("Heartlight Jewel", asset: "HeartlightWrappedJewel", detail: "Complete a 2×2 square to earn a wide blast.")
                        powerUpRow("Prismatic Surge", asset: "PrismaticSurge", detail: "Big matches and cascades fill the meter and plant power-ups.")
                        powerUpRow("Heartlight Overdrive", asset: "HeartlightOverdrive", detail: "Chain three power-ups to multiply your score.")
                    } }
                    .scrollIndicators(.hidden)
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("LEVEL \(game.level) · \(game.levelTitle)")
                            .font(.system(size: 13, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        Text(game.objectiveSummary)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.84))
                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                Capsule().fill(.white.opacity(0.13))
                                Capsule()
                                    .fill(LinearGradient(colors: [Color(red: 0.38, green: 0.95, blue: 0.60), Color(red: 1, green: 0.79, blue: 0.35)], startPoint: .leading, endPoint: .trailing))
                                    .frame(width: geometry.size.width * game.progress)
                            }
                        }
                        .frame(height: 9)
                        Text("Complete this challenge to earn stars and restore the next realm landmark.")
                            .font(.system(size: 10, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.64))
                    }
                    .padding(14)
                    .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(red: 1, green: 0.82, blue: 0.43).opacity(0.22), lineWidth: 1))
                }
                if destination == .quests { DailyChallengeList() }
                Spacer(minLength: 0)
            }
            .padding(16)
        }
        .preferredColorScheme(.dark)
    }

    private func powerUpRow(_ title: String, asset: String, detail: String) -> some View {
        HStack(spacing: 12) {
            Image(asset)
                .resizable()
                .scaledToFit()
                .frame(width: 48, height: 48)
                .padding(7)
                .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 13))
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.65))
            }
            Spacer()
        }
        .padding(10)
        .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).stroke(Color.white.opacity(0.08), lineWidth: 1))
    }
}

/// The name of the realm, drawn like a storybook chapter as the player crosses into it.
private struct RealmTitle: View {
    let realm: AtlasRealm

    var body: some View {
        VStack(spacing: 2) {
            Text("Entering World \(realm.rawValue)")
                .storyLettering(17, color: StoryPalette.gold)
            Text(realm.title.capitalized)
                .storyLettering(34)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
        }
        .padding(.horizontal, 34)
        .padding(.vertical, 14)
        .background { Image("StoryButtonPurple").resizable().shadow(color: StoryPalette.accent(for: realm).opacity(0.9), radius: 24) }
        .padding(.horizontal, 30)
        .accessibilityHidden(true)
    }
}

private struct DailyChallengeList: View {
    @EnvironmentObject private var game: GameSession

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("Today's challenges").storyLettering(19)
            ForEach(game.dailyChallenges) { challenge in
                HStack(spacing: 11) {
                    Image(art(for: challenge.goal)).resizable().scaledToFit().frame(width: 40, height: 40).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(challenge.title).font(.system(size: 15, weight: .heavy, design: .rounded)).foregroundStyle(StoryPalette.ink)
                        ProgressView(value: Double(challenge.progress), total: Double(challenge.target))
                            .tint(Color(red: 0.28, green: 0.70, blue: 0.16))
                        Text("\(challenge.progress) of \(challenge.target)").font(.system(size: 12, weight: .bold, design: .rounded)).foregroundStyle(StoryPalette.ink.opacity(0.8))
                    }
                    Button { game.claimChallenge(challenge.id) } label: {
                        HStack(spacing: 3) {
                            if challenge.claimed { Image(systemName: "checkmark") } else { Image("CurrencyCoin").resizable().scaledToFit().frame(width: 18, height: 18) }
                            Text(challenge.claimed ? "Done" : "\(challenge.rewardCoins)").storyLettering(14)
                        }
                        .frame(width: 82, height: 44)
                        .background { PaintedPill(art: "MenuPillGreen").saturation(challenge.isComplete && !challenge.claimed ? 1 : 0.15) }
                    }
                    .buttonStyle(StoryPressStyle())
                    .disabled(!challenge.isComplete || challenge.claimed)
                    .accessibilityLabel(challenge.claimed ? "\(challenge.title), claimed" : "Claim \(challenge.rewardCoins) coins for \(challenge.title)")
                    .accessibilityIdentifier("daily.challenge.\(challenge.id)")
                }
                .padding(10)
                .background(StoryRowSurface())
            }
        }
        .onAppear { game.refreshDailyChallenges() }
    }

    private func art(for goal: DailyChallenge.Goal) -> String {
        switch goal {
        case .jewels: return "Ruby"
        case .powers: return "RocketVertical"
        case .blockers: return "IceBlocker"
        case .cascades: return "StarCrystal"
        case .surges: return "PrismaticSurge"
        case .wins: return "NodeStar"
        }
    }
}
