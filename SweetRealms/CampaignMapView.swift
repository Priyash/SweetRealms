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
        case 3:
            return [
                RealmLandmarkMilestone(level: 23, title: "Celestial garden blooms", symbol: "leaf.fill", shortTitle: "Garden"),
                RealmLandmarkMilestone(level: 25, title: "Sun bridge returns", symbol: "sun.max.fill", shortTitle: "Sun bridge"),
                RealmLandmarkMilestone(level: 27, title: "Temple lights awaken", symbol: "building.columns.fill", shortTitle: "Temple"),
                RealmLandmarkMilestone(level: 30, title: "Celestial Crown restored", symbol: "crown.fill", shortTitle: "Crown")
            ]
        case 4:
            return [
                RealmLandmarkMilestone(level: 33, title: "Coral garden glows again", symbol: "camera.macro", shortTitle: "Coral"),
                RealmLandmarkMilestone(level: 35, title: "Pearl spring opens", symbol: "drop.fill", shortTitle: "Pearl"),
                RealmLandmarkMilestone(level: 37, title: "Reef arch restored", symbol: "water.waves", shortTitle: "Arch"),
                RealmLandmarkMilestone(level: 40, title: "Tidal Palace awakens", symbol: "building.2.fill", shortTitle: "Palace")
            ]
        default:
            return [
                RealmLandmarkMilestone(level: 43, title: "Ember bridge stands again", symbol: "flame.fill", shortTitle: "Bridge"),
                RealmLandmarkMilestone(level: 45, title: "The great forge burns", symbol: "hammer.fill", shortTitle: "Forge"),
                RealmLandmarkMilestone(level: 47, title: "Lava mill turns", symbol: "gearshape.fill", shortTitle: "Mill"),
                RealmLandmarkMilestone(level: 50, title: "Emberpeak Castle awakens", symbol: "building.2.fill", shortTitle: "Castle")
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
    /// The road is moved by distance, never by looking for a marker: a marker that is not laid out yet sends the map somewhere else.
    @State private var road = ScrollPosition(edge: .bottom)
    /// The friend who is met right now, and the words for it.
    @State private var meeting: CastMember?
    @State private var welcomed: CastMember?
    @State private var enteredRealm: AtlasRealm?
    /// The kingdom the camera is in.
    @State private var shownRealm: AtlasRealm?
    @State private var wantedRealm: AtlasRealm?
    /// Which way the current level lies when it has scrolled out of sight.
    @State private var currentLevelIs: VerticalEdge?
    /// The kingdom whose clouds are about to part. Until then the map still speaks of it as hidden.
    @State private var opening: AtlasRealm?
    @State private var realmTitleTask: Task<Void, Never>?
    @State private var headerHeight: CGFloat = 150
    @State private var scene = AtlasScene(size: CGSize(width: 390, height: 844))
    let onSelectLevel: (Int) -> Void
    var onOpenShop: () -> Void = {}
    var onOpenCollection: () -> Void = {}
    /// Leaves the map for another place.
    var onGo: (RealmPlace) -> Void = { _ in }

    /// Room below the road, so that level 1 can stand clear of the Play button and the menu.
    private var bottomInset: CGFloat { furthest.index > 0 ? 164 : 118 }

    var body: some View {
        GeometryReader { viewport in
            let scale = viewport.size.width / AtlasWorld.width
            // The road runs behind the notch and the home bar, so its window is the whole screen.
            let screen = viewport.size.height + viewport.safeAreaInsets.top + viewport.safeAreaInsets.bottom
            ZStack(alignment: .top) {
                SpriteView(scene: scene, preferredFramesPerSecond: PowerSaving.sceneryFrameRate(savesPower), options: [.ignoresSiblingOrder])
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)

                ScrollView(.vertical) {
                    journeyControls(scale: scale, line: max(12, viewport.safeAreaInsets.top) + headerHeight - 6)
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
                                        trackCurrentLevel(contentTop: value, scale: scale, viewport: screen)
                                    }
                            }
                        }
                }
                .coordinateSpace(name: "campaignAtlasScroll")
                .scrollIndicators(.hidden)
                .defaultScrollAnchor(.bottom)
                .scrollPosition($road)
                .onScrollPhaseChange { _, phase in if phase == .interacting { sense.isPlayersOwn = true } }
                .accessibilityIdentifier("campaign.map.scroll")
                .onChange(of: chosenJourney) { _, _ in showJourney() }
                .onChange(of: wantedRealm) { _, realm in
                    guard let realm else { return }
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 1.0)) { road.scrollTo(y: offset(showing: landing(in: realm), scale: scale, viewport: screen)) }
                    wantedRealm = nil
                }
                .task(id: chosenJourney) {
                    await openAtCurrentLevel(scale: scale, viewport: screen)
                    await meet(scale: scale, viewport: screen)
                }
                .overlay(alignment: .bottom) {
                    VStack(spacing: 4) {
                        if let edge = currentLevelIs {
                            jumpButton(edge) { glide(scale: scale, viewport: screen) }
                                .frame(maxWidth: .infinity, alignment: .trailing)
                                .padding(.trailing, 6)
                                .transition(reduceMotion ? .opacity : .scale(scale: 0.4).combined(with: .opacity))
                        }
                        journeyPicker
                        playButton
                        RealmMenu(prefix: "atlas.dock", chosen: .map, questsReady: game.questsReady) { place in
                            switch place {
                            case .map: glide(scale: scale, viewport: screen)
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

                header
                    .padding(.top, max(12, viewport.safeAreaInsets.top))
                    .padding(.horizontal, 12)
                if let welcomed {
                    FriendWelcome(member: welcomed)
                        .padding(.top, max(12, viewport.safeAreaInsets.top) + headerHeight + 10)
                        .allowsHitTesting(false)
                        .transition(reduceMotion ? .opacity : .scale(scale: 0.5).combined(with: .opacity))
                } else if let enteredRealm {
                    RealmTitle(realm: enteredRealm, key: isOpen(enteredRealm) ? nil : key(to: enteredRealm))
                        .id(enteredRealm)
                        .padding(.top, max(screen * 0.24, max(12, viewport.safeAreaInsets.top) + headerHeight + 10))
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
        withAnimation(.easeOut(duration: 0.25)) { shownRealm = realm }
        // Its name comes with its light, not before.
        guard realm != opening else { return }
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
        scene.onSealed = { realm in
            Task { @MainActor in game.toast = "Win level \(key(to: realm)) to part the clouds" }
        }
        scene.onSleeper = { member in
            Task { @MainActor in
                guard let stars = member.starsToMeet, let realm = member.realm else { return }
                game.toast = "Win \(stars) stars in the \(realm.kingdom) Kingdom to wake \(member.name)"
            }
        }
        scene.onKingdomOpened = { realm in
            Task { @MainActor in welcome(to: realm) }
        }
        meeting = game.friendToMeet
        let isNew = game.highestUnlockedLevel > lastSeenUnlocked && game.highestUnlockedLevel == game.level
        if isNew, let realm = AtlasRealm.allCases.dropFirst().first(where: { $0.levels.lowerBound == place }) {
            opening = realm
            // Whatever happens to the scene, the signs never stay behind.
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(9))
                welcome(to: realm)
            }
        }
        showJourney(celebrating: isNew && Journey.place(of: game.level) > 1 ? Journey.place(of: game.level) : nil)
        lastSeenUnlocked = max(lastSeenUnlocked, game.highestUnlockedLevel)
    }

    /// The clouds part: signs and seals change softly, and the kingdom says its name once it can be seen.
    private func welcome(to realm: AtlasRealm) {
        guard opening == realm else { return }
        withAnimation(.easeInOut(duration: reduceMotion ? 0.2 : 1.2)) { opening = nil }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(reduceMotion ? 0.2 : 1.6))
            enter(realm)
        }
    }

    private var journey: Journey { chosenJourney ?? Journey(level: game.level) }
    private var furthest: Journey { Journey(level: game.highestUnlockedLevel) }
    /// The player's place on the walk on show, or its first level when they are elsewhere.
    private var place: Int { journey == Journey(level: game.level) ? Journey.place(of: game.level) : 1 }

    private func showJourney(celebrating place: Int? = nil) {
        scene.configure(AtlasProgress(currentLevel: journey == Journey(level: game.level) ? self.place : 0, highestUnlocked: journey.reached(by: game.highestUnlockedLevel),
                                      stars: journey.stars(in: game.levelStars), firstNumber: journey.levels.lowerBound,
                                      met: Set(game.friendsMet.filter { $0 != meeting }), quests: Dictionary(uniqueKeysWithValues: zip(CastMember.animals, game.friendQuests).map { ($0, "\($1.progress)/\($1.target)") })),
                        celebrating: place)
    }

    /// A quest is done: the map glides to the friend, the bubble breaks, and the way leads back to the level.
    private func meet(scale: CGFloat, viewport: CGFloat) async {
        guard let friend = meeting, let home = AtlasScene.homes.first(where: { $0.member == friend }) else { return }
        // One wonder at a time: when a kingdom is opening, its clouds part and the fox crosses over first.
        if opening != nil {
            for _ in 0..<40 where opening != nil && !Task.isCancelled { try? await Task.sleep(for: .milliseconds(250)) }
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 300 : 4_500))
        }
        try? await Task.sleep(for: .milliseconds(reduceMotion ? 200 : 1_500))
        guard !Task.isCancelled else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 1.1)) { road.scrollTo(y: offset(showing: home.place.y, scale: scale, viewport: viewport)) }
        try? await Task.sleep(for: .milliseconds(1_250))
        guard !Task.isCancelled else { return }
        scene.free(friend)
        game.greetFriends()
        try? await Task.sleep(for: .milliseconds(800))
        guard !Task.isCancelled else { return }
        GameAudioManager.shared.play(.reward)
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.5, dampingFraction: 0.6)) { welcomed = friend }
        try? await Task.sleep(for: .milliseconds(4_200))
        guard !Task.isCancelled else { return }
        withAnimation(.easeIn(duration: 0.3)) { welcomed = nil }
        glide(scale: scale, viewport: viewport)
        meeting = nil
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
                Image("NodeFrame").resizable().scaledToFit().frame(width: 74)
                Text("\(journey.levels.lowerBound + place - 1)").storyLettering(19).offset(y: -5)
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
    private func glide(scale: CGFloat, viewport: CGFloat) {
        withAnimation(reduceMotion ? nil : .spring(response: 0.75, dampingFraction: 0.86)) { road.scrollTo(y: offset(showing: AtlasWorld.position(of: place).y, scale: scale, viewport: viewport)) }
    }

    /// How far the road has to be scrolled for a height of the world to stand in the middle of the screen.
    private func offset(showing height: CGFloat, scale: CGFloat, viewport: CGFloat) -> CGFloat {
        let end: CGFloat = max(0, AtlasWorld.height * scale + bottomInset - viewport)
        return min(max(0, (AtlasWorld.height - height) * scale - viewport / 2), end)
    }

    /// The map opens at the player's level. On a busy phone the road may not be laid out yet and a request is lost,
    /// so the map looks where it really is and asks again until it has arrived and stays there, or the player takes over.
    private func openAtCurrentLevel(scale: CGFloat, viewport: CGFloat) async {
        sense.isPlayersOwn = false
        let spot = offset(showing: AtlasWorld.position(of: place).y, scale: scale, viewport: viewport)
        var arrivals = 0
        for attempt in 0..<60 {
            guard !Task.isCancelled, !sense.isPlayersOwn else { return }
            // Asking for the same distance twice counts as no change and is ignored, so every request differs by half a point.
            if let top = sense.top, abs(-top - spot) < 6 { arrivals += 1 } else { arrivals = 0; road.scrollTo(y: max(0, spot - CGFloat(attempt % 2) * 0.5)) }
            if arrivals == 3 { return }
            try? await Task.sleep(for: .milliseconds(150))
        }
    }

    // MARK: Transparent controls over the painted world

    private func journeyControls(scale: CGFloat, line: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(1...Journey.length, id: \.self) { place in
                levelButton(journey.levels.lowerBound + place - 1, at: place, scale: scale)
            }
            ForEach(AtlasRealm.allCases, id: \.rawValue) { realm in
                if let geometry = AtlasWorld.realms[realm] {
                    RealmPlaque(realm: realm,
                                restored: RealmLandmarkMilestone.milestones(for: realm).filter { $0.level < journey.reached(by: game.highestUnlockedLevel) || game.highestUnlockedLevel > journey.levels.upperBound }.count,
                                isUnlocked: isOpen(realm), first: journey.levels.lowerBound)
                        .modifier(FadesUnderHeader(line: line))
                        .position(screenPoint(geometry.plaque, scale: scale))
                }
            }
            ForEach(2...AtlasRealm.allCases.count, id: \.self) { destination in
                if let gate = AtlasWorld.gates[destination], let realm = AtlasRealm(rawValue: destination), journey.reached(by: game.highestUnlockedLevel) >= realm.levels.lowerBound - 10 {
                    RealmGateBadge(realm: realm, isUnlocked: isOpen(realm), requirement: key(to: realm))
                        .modifier(FadesUnderHeader(line: line))
                        .position(screenPoint(CGPoint(x: gate.x, y: gate.y + 84), scale: scale))
                }
            }
        }
        .frame(width: AtlasWorld.width * scale, height: AtlasWorld.height * scale)
    }

    private func isOpen(_ realm: AtlasRealm) -> Bool { realm != opening && journey.reached(by: game.highestUnlockedLevel) >= realm.levels.lowerBound }
    /// The level that opens a kingdom, as the player knows its number.
    private func key(to realm: AtlasRealm) -> Int { journey.levels.lowerBound + realm.levels.lowerBound - 2 }
    /// Where a seal leads: into the middle of an open kingdom, and to the gate of a locked one.
    private func landing(in realm: AtlasRealm) -> CGFloat { isOpen(realm) ? AtlasWorld.position(of: realm.levels.lowerBound + 4).y : (AtlasWorld.gates[realm.rawValue]?.y ?? 0) + 40 }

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
            RealmCounts(page: .map, onLives: { onGo(.lives) }, onShop: onOpenShop, onSettings: { onGo(.settings) }).padding(.horizontal, -8)
            HStack(alignment: .top, spacing: 8) {
                AssetCloseButton(label: "Close world map", identifier: "campaign.map.close") { dismiss() }
                // The name and the kingdoms are one block: same edges, same width, on every phone.
                VStack(spacing: 4) {
                    Text("THE REALM ATLAS")
                        .storyLettering(14)
                        .tracking(1)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 22)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background { Image("StoryButtonPurple").resizable().accessibilityHidden(true) }
                        .accessibilityIdentifier("campaign.map.title")
                    KingdomSeals(shown: shownRealm, isOpen: isOpen) { realm in
                        GameHaptics.impact(.light)
                        sense.isPlayersOwn = true
                        wantedRealm = realm
                    }
                }
                .frame(maxWidth: 222)
                .padding(.top, 2)
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 2) {
                    RealmCounter(art: "HomeStar", count: journeyStars, note: "of \(Journey.length * 3)")
                        .fixedSize()
                        .padding(.top, 3)
                        .accessibilityLabel("\(journeyStars) of \(Journey.length * 3) stars")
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
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headerHeight = $0 }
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

/// The carved sign of a kingdom. Name, levels and landmarks are live text on the empty board.
private struct RealmPlaque: View {
    let realm: AtlasRealm
    let restored: Int
    let isUnlocked: Bool
    var first = 1
    static let width: CGFloat = 170
    /// How high the carving is and where the middle of its board lies, as shares of its width.
    private var shape: (height: CGFloat, middle: CGFloat) {
        switch realm {
        case .emerald: return (312 / 476, 0.392)
        case .crystal: return (369 / 470, 0.440)
        case .celestial: return (285 / 492, 0.316)
        case .sapphire: return (375 / 510, 0.475)
        case .ember: return (369 / 510, 0.452)
        }
    }

    var body: some View {
        if isUnlocked { board } else { hidden }
    }

    /// Nobody knows yet what the kingdom is called.
    private var hidden: some View {
        Image("SignHidden").resizable().frame(width: 176, height: 176 * 386 / 520)
            .overlay {
                VStack(spacing: 1) {
                    Text("????").storyLettering(17)
                    Text("Next Kingdom").storyLettering(12)
                    Text("Unlocks at Level \(first + realm.levels.lowerBound - 1)")
                        .font(StoryFont.label(11))
                        .foregroundStyle(Color(red: 1, green: 0.90, blue: 0.62))
                        .accessibilityIdentifier("campaign.hidden.chapter.\(realm.rawValue)")
                }
                .offset(y: 11)
            }
            .shadow(color: Color(red: 0.55, green: 0.25, blue: 0.95).opacity(0.7), radius: 12)
            .allowsHitTesting(false)
    }

    private var board: some View {
        Image("Sign\(realm.artName)").resizable().frame(width: Self.width, height: Self.width * shape.height)
            .overlay {
                VStack(spacing: -1) {
                    Text(realm.title.capitalized)
                        .storyLettering(11.5)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("Levels \(first + realm.levels.lowerBound - 1)–\(first + realm.levels.upperBound - 1)")
                        .font(StoryFont.label(11.5))
                        .foregroundStyle(Color(red: 1, green: 0.90, blue: 0.62))
                    Text("\(restored)/4 LANDMARKS RESTORED")
                        .font(StoryFont.label(7))
                        .foregroundStyle(.white.opacity(0.9))
                        .accessibilityIdentifier("campaign.restoration.chapter.\(realm.rawValue)")
                }
                .frame(width: Self.width * 0.62)
                .fixedSize(horizontal: false, vertical: true)
                .offset(y: Self.width * (shape.middle - shape.height / 2))
            }
            .shadow(color: .black.opacity(0.42), radius: 6, y: 4)
            .allowsHitTesting(false)
    }
}

/// Five small seals under the title: a tap leads to the kingdom, and the one on screen shines.
private struct KingdomSeals: View {
    let shown: AtlasRealm?
    let isOpen: (AtlasRealm) -> Bool
    let go: (AtlasRealm) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AtlasRealm.allCases, id: \.rawValue) { realm in
                let isHere = realm == shown
                Button { go(realm) } label: {
                    Image(isOpen(realm) ? realm.gem : "NodeLock")
                        .resizable().scaledToFit()
                        .frame(width: isHere ? 27 : 21, height: isHere ? 27 : 21)
                        .shadow(color: StoryPalette.accent(for: realm).opacity(isHere ? 0.95 : 0), radius: 6)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(StoryPressStyle())
                .accessibilityLabel(isOpen(realm) ? "Go to the \(realm.kingdom) Kingdom" : "Hidden kingdom, locked")
                .accessibilityAddTraits(isHere ? .isSelected : [])
                .accessibilityIdentifier("atlas.kingdom.\(realm.rawValue)")
            }
        }
        .padding(.horizontal, 14)
        .background { Image("StoryButtonPurple").resizable().frame(height: 42).accessibilityHidden(true) }
    }
}

/// Signs fade out before they reach the bars at the top, so nothing ever peeks out between them. Each fades by itself: a mask over the
/// whole road would have to be drawn anew in every frame.
private struct FadesUnderHeader: ViewModifier {
    let line: CGFloat

    func body(content: Content) -> some View {
        content.visualEffect { [line] sign, place in
            // Never quite nothing: what has no opacity at all is lost to VoiceOver.
            let below: CGFloat = place.frame(in: .global).minY - line, share: CGFloat = min(1, max(0, below / 34))
            return sign.opacity(0.02 + 0.98 * Double(share))
        }
    }
}

private struct RealmGateBadge: View {
    let realm: AtlasRealm
    let isUnlocked: Bool
    /// The level that opens the gate.
    let requirement: Int

    var body: some View {
        HStack(spacing: 7) {
            Image("GateLock").resizable().scaledToFit().frame(width: 24, height: 24)
            Text("Win level \(requirement) to open").storyLettering(12)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background {
            Capsule()
                .fill(LinearGradient(colors: StoryPalette.plaque(for: realm), startPoint: .top, endPoint: .bottom).opacity(0.94))
                .overlay(Capsule().stroke(StoryPalette.gold.opacity(0.6), lineWidth: 2))
                .shadow(color: StoryPalette.accent(for: realm).opacity(0.2), radius: 10)
        }
        // An open portal speaks for itself.
        .opacity(isUnlocked ? 0 : 1)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isUnlocked
            ? "Portal open. Continue to \(realm.title)."
            : "Sealed portal. Win level \(requirement) to open the next kingdom.")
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
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 618))
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            PageBackdrop(level: game.level)
            StoryPanel(title: "Quests", closeLabel: "Close panel", closeIdentifier: "atlas.dock.sheet.close", onClose: { dismiss() }, stage: stage, guests: 2) {
                GildedScroll {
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
                        QuestList()
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

/// The words for a new friend, over the map.
private struct FriendWelcome: View {
    let member: CastMember

    var body: some View {
        VStack(spacing: 3) {
            Text("A new friend!").storyLettering(17, color: StoryPalette.gold)
            Text(member.name).storyLettering(38)
            Text("\(member.name) plays beside your board now").storyLettering(15).multilineTextAlignment(.center).minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 38)
        .padding(.vertical, 16)
        .background { Image("StoryButtonPurple").resizable().shadow(color: StoryPalette.accent(for: member.realm ?? .emerald).opacity(0.95), radius: 26) }
        .padding(.horizontal, 26)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("atlas.friend.welcome")
    }
}

/// The name of the realm, drawn like a storybook chapter as the player crosses into it.
private struct RealmTitle: View {
    let realm: AtlasRealm
    /// The level that opens it, while it is locked.
    var key: Int?

    var body: some View {
        VStack(spacing: 2) {
            Text(key.map { "Locked until you win level \($0)" } ?? "Entering World \(realm.rawValue)")
                .storyLettering(17, color: StoryPalette.gold)
            Text(key == nil ? realm.title.capitalized : "A Hidden Kingdom")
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

/// Where the road's top edge is, and whether the player has taken hold of it.
@MainActor
private final class RoadSense {
    var top: CGFloat?
    var isPlayersOwn = false
}
