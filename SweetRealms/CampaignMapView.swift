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
    @State private var showingPowers = false
    /// The walk on show; nil follows the player.
    @State private var chosenJourney: Journey?
    /// Where the road's top edge is now, and whether the player has moved it. The map checks both when it opens.
    /// A plain object, so that scrolling never redraws the page.
    @State private var sense = RoadSense()
    private static let markerID = "atlas.current.level"
    @State private var enteredRealm: AtlasRealm?
    /// Which way the current level lies when it has scrolled out of sight.
    @State private var currentLevelIs: VerticalEdge?
    @State private var realmTitleTask: Task<Void, Never>?
    @State private var scene = AtlasScene(size: CGSize(width: 390, height: 844))
    let onSelectLevel: (Int) -> Void
    var onOpenShop: () -> Void = {}
    var onOpenCollection: () -> Void = {}
    /// Leaves the map for another place.
    var onGo: (RealmPlace) -> Void = { _ in }

    private let bottomInset: CGFloat = 34

    var body: some View {
        GeometryReader { viewport in
            let scale = viewport.size.width / AtlasWorld.width
            ZStack(alignment: .top) {
                SpriteView(scene: scene, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(savesPower), options: [.ignoresSiblingOrder])
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)

                ScrollViewReader { road in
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
                                        .onAppear {
                                            scene.scroll(contentTop: top)
                                            sense.top = top
                                        }
                                        .onChange(of: top) { _, value in
                                            sense.top = value
                                            scene.scroll(contentTop: value)
                                            trackCurrentLevel(contentTop: value, scale: scale, viewport: viewport.size.height)
                                        }
                                }
                            }
                    }
                    .coordinateSpace(name: "campaignAtlasScroll")
                    .scrollIndicators(.hidden)
                    .defaultScrollAnchor(.bottom)
                    .onScrollPhaseChange { _, phase in if phase == .interacting { sense.isPlayersOwn = true } }
                    .accessibilityIdentifier("campaign.map.scroll")
                    .onChange(of: chosenJourney) { _, _ in showJourney() }
                    .task(id: chosenJourney) { await openAtCurrentLevel(road, scale: scale, viewport: viewport.size.height) }
                    .overlay(alignment: .bottom) {
                        VStack(spacing: 4) {
                            if let edge = currentLevelIs {
                                jumpButton(edge) { glide(road) }
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                                    .padding(.trailing, 6)
                                    .transition(reduceMotion ? .opacity : .scale(scale: 0.4).combined(with: .opacity))
                            }
                            journeyPicker
                            playButton
                            RealmMenu(prefix: "atlas.dock", chosen: .map, questsReady: game.claimableChallengeCount) { place in
                                switch place {
                                case .map: glide(road)
                                case .shop: onOpenShop()
                                case .collection: onOpenCollection()
                                case .powers: showingPowers = true
                                case .quests: activeDockSheet = .quests
                                default: onGo(place)
                                }
                            }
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
        .sheet(item: $activeDockSheet) { _ in
            AtlasDockInfoSheet().realmMenu(chosen: .quests, questsReady: 0) { place in
                activeDockSheet = nil
                guard place != .map else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { onGo(place) }
            }
                .environmentObject(game)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $showingPowers) {
            PowersPage { place in
                showingPowers = false
                guard place != .map else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { onGo(place) }
            }
            .environmentObject(game)
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("campaign.map")
        .onAppear(perform: prepareScene)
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
        let isNew = game.highestUnlockedLevel > lastSeenUnlocked && game.highestUnlockedLevel == game.level
        showJourney(celebrating: isNew && Journey.place(of: game.level) > 1 ? Journey.place(of: game.level) : nil)
        lastSeenUnlocked = max(lastSeenUnlocked, game.highestUnlockedLevel)
    }

    private var journey: Journey { chosenJourney ?? Journey(level: game.level) }
    private var furthest: Journey { Journey(level: game.highestUnlockedLevel) }
    /// The player's place on the walk on show, or its first level when they are elsewhere.
    private var place: Int { journey == Journey(level: game.level) ? Journey.place(of: game.level) : 1 }

    private func showJourney(celebrating place: Int? = nil) {
        scene.configure(AtlasProgress(currentLevel: journey == Journey(level: game.level) ? self.place : 0, highestUnlocked: journey.reached(by: game.highestUnlockedLevel),
                                      stars: journey.stars(in: game.levelStars), firstNumber: journey.levels.lowerBound),
                        celebrating: place)
    }

    private func trackCurrentLevel(contentTop: CGFloat, scale: CGFloat, viewport: CGFloat) {
        let y = contentTop + (AtlasWorld.height - AtlasWorld.position(of: place).y) * scale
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
                Text("\(journey.levels.lowerBound + place - 1)").storyLettering(20).offset(y: -5)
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
        .accessibilityLabel("Jump to level \(journey.levels.lowerBound + place - 1)")
        .accessibilityIdentifier("atlas.jumpToCurrent")
    }

    /// Brings the player's medallion to the middle of the screen, or as near as the ends of the road allow.
    private func glide(_ road: ScrollViewProxy) {
        withAnimation(reduceMotion ? nil : .spring(response: 0.75, dampingFraction: 0.86)) { road.scrollTo(Self.markerID, anchor: .center) }
    }

    /// The map opens at the player's level. On a busy phone the road may not be laid out yet and a request is lost,
    /// so the map looks where it really is and asks again until it has arrived or the player takes over.
    private func openAtCurrentLevel(_ road: ScrollViewProxy, scale: CGFloat, viewport: CGFloat) async {
        sense.isPlayersOwn = false
        let middle: CGFloat = (AtlasWorld.height - AtlasWorld.position(of: place).y) * scale
        let end: CGFloat = max(0, AtlasWorld.height * scale + bottomInset - viewport)
        let spot: CGFloat = min(max(0, middle - viewport / 2), end)
        for _ in 0..<40 {
            guard !Task.isCancelled, !sense.isPlayersOwn else { return }
            if let top = sense.top, abs(-top - spot) < 6 { return }
            road.scrollTo(Self.markerID, anchor: .center)
            try? await Task.sleep(for: .milliseconds(200))
        }
    }

    // MARK: Transparent controls over the painted world

    private func journeyControls(scale: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            // A real place in the layout for the scroll view to find; the buttons only float over it.
            VStack(spacing: 0) {
                Color.clear.frame(width: 1, height: max(0, (AtlasWorld.height - AtlasWorld.position(of: place).y) * scale - 0.5))
                Color.clear.frame(width: 1, height: 1).id(Self.markerID)
            }
            .allowsHitTesting(false).accessibilityHidden(true)
            ForEach(1...Journey.length, id: \.self) { place in
                levelButton(journey.levels.lowerBound + place - 1, at: place, scale: scale)
            }
            ForEach(AtlasRealm.allCases, id: \.rawValue) { realm in
                if let geometry = AtlasWorld.realms[realm] {
                    RealmPlaque(realm: realm,
                                restored: RealmLandmarkMilestone.milestones(for: realm).filter { $0.level < journey.reached(by: game.highestUnlockedLevel) || game.highestUnlockedLevel > journey.levels.upperBound }.count,
                                isUnlocked: journey.reached(by: game.highestUnlockedLevel) >= realm.levels.lowerBound, first: journey.levels.lowerBound)
                        .position(screenPoint(geometry.plaque, scale: scale))
                }
            }
            ForEach([2, 3], id: \.self) { destination in
                if let gate = AtlasWorld.gates[destination], let realm = AtlasRealm(rawValue: destination) {
                    RealmGateBadge(realm: realm, isUnlocked: journey.reached(by: game.highestUnlockedLevel) >= realm.levels.lowerBound)
                        .position(screenPoint(gate, scale: scale))
                }
            }
        }
        .frame(width: AtlasWorld.width * scale, height: AtlasWorld.height * scale)
    }

    private func screenPoint(_ point: CGPoint, scale: CGFloat) -> CGPoint {
        CGPoint(x: point.x * scale, y: (AtlasWorld.height - point.y) * scale)
    }

    private func levelButton(_ level: Int, at place: Int, scale: CGFloat) -> some View {
        let definition = LevelDesign.definition(for: level)
        let unlocked = level <= game.highestUnlockedLevel
        let current = level == game.level
        let side = max(46, AtlasWorld.nodeSize(of: place) * scale)
        let stars = game.stars(for: level)
        let details = (current ? ", current level" : "") + (stars > 0 ? ", \(stars) stars" : "")
        return Button {
            GameAudioManager.shared.play(.levelSelect)
            GameHaptics.impact(.medium)
            scene.acknowledgeSelection(of: place)
            DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0 : 0.22)) { onSelectLevel(level) }
        } label: {
            Color.clear.frame(width: side, height: side).contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
        .accessibilityLabel(unlocked ? "Level \(level), \(definition.name)\(details)" : "Level \(level), locked")
        .accessibilityIdentifier("campaign.level.\(level)")
        .position(screenPoint(AtlasWorld.position(of: place), scale: scale))
    }

    // MARK: Heads-up display

    private var header: some View {
        VStack(spacing: 7) {
            HStack(spacing: 5) {
                AssetCloseButton(label: "Close world map", identifier: "campaign.map.close") { dismiss() }
                Spacer(minLength: 0)
                RealmCounter(art: game.hasEndlessLives ? "ShopEndlessHeart" : "CurrencyHeart", count: game.lives, note: game.hasEndlessLives ? game.endlessSeconds.countdown : game.lives >= game.maxLives ? "Full" : "left",
                             showsCount: !game.hasEndlessLives, isInside: true)
                    .accessibilityLabel("\(game.lives) lives")
                Button(action: onOpenShop) { RealmCounter(art: "CurrencyCoin", count: game.coins, showsPlus: true) }
                    .buttonStyle(StoryPressStyle())
                    .accessibilityLabel("\(game.coins) coins. Open shop")
                Button(action: onOpenShop) { RealmCounter(art: "CurrencyDiamond", count: game.diamonds, showsPlus: true) }
                    .buttonStyle(StoryPressStyle())
                    .accessibilityLabel("\(game.diamonds) diamonds. Open shop")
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
                RealmCounter(art: "HomeStar", count: journeyStars, note: "of 90").padding(.top, -4)
                    .accessibilityLabel("\(journeyStars) of 90 stars")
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

    private var journeyStars: Int { journey.stars(in: game.levelStars).values.reduce(0, +) }

    /// From the second walk on, the player can look back at the earlier ones.
    @ViewBuilder private var journeyPicker: some View {
        if furthest.index > 0 {
            HStack(spacing: 4) {
                step("chevron.left", to: journey.index - 1, label: "Earlier journey")
                VStack(spacing: -1) {
                    Text(journey.title).storyLettering(14).lineLimit(1)
                    Text("Levels \(journey.levels.lowerBound)–\(journey.levels.upperBound)").font(.system(size: 10, weight: .heavy, design: .rounded)).foregroundStyle(.white.opacity(0.9))
                }
                .frame(width: 112)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("atlas.journey")
                step("chevron.right", to: journey.index + 1, label: "Later journey")
            }
            .frame(height: 44)
            .background { Image("StoryButtonPurple").resizable().accessibilityHidden(true) }
        }
    }

    private func step(_ symbol: String, to index: Int, label: String) -> some View {
        let isOpen = (0...furthest.index).contains(index)
        return Button { chosenJourney = Journey(index: index) } label: {
            Image(systemName: symbol).font(.system(size: 16, weight: .black)).foregroundStyle(StoryPalette.gold).frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle()).disabled(!isOpen).opacity(isOpen ? 1 : 0.25)
        .accessibilityLabel(label)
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
    var first = 1

    var body: some View {
        VStack(spacing: 2) {
            Text(realm.title.capitalized)
                .storyLettering(13)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text("Levels \(first + realm.levels.lowerBound - 1)–\(first + realm.levels.upperBound - 1)")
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
            Image(realm == .emerald ? "Emerald" : (realm == .crystal ? "Sapphire" : "Pearl"))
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
    case quests
    var id: String { rawValue }
}

/// Today's goals, on the painted page.
struct AtlasDockInfoSheet: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            PageBackdrop(level: game.level)
            StoryPanel(title: "Quests", closeLabel: "Close panel", closeIdentifier: "atlas.dock.sheet.close", onClose: { dismiss() }) {
                ScrollView(.vertical) {
                    VStack(alignment: .leading, spacing: 10) {
                        VStack(alignment: .leading, spacing: 7) {
                            Text("Level \(game.level) · \(game.levelTitle)").pageLabel(19).minimumScaleFactor(0.7)
                                .accessibilityIdentifier("atlas.quests.sheet")
                            Text(game.objectiveSummary).font(.system(size: 13, weight: .bold, design: .rounded)).foregroundStyle(StoryPalette.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                            StoryProgressBar(value: game.progress)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(StoryRowSurface())
                        DailyChallengeList()
                    }
                    .padding(2)
                }
                .scrollIndicators(.hidden)
            }
        }
        .preferredColorScheme(.dark)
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
                            Text(challenge.claimed ? "Done" : challenge.rewardCoins.formatted()).storyLettering(14)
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
        case .powers: return "LightningGem"
        case .blockers: return "IceBlocker"
        case .cascades: return "StarCrystal"
        case .surges: return "PrismaticSurge"
        case .wins: return "NodeStar"
        }
    }
}

/// Where the road's top edge is, and whether the player has taken hold of it.
@MainActor
private final class RoadSense {
    var top: CGFloat?
    var isPlayersOwn = false
}
