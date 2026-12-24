import GameCore
import SwiftUI
import SpriteKit
import StoreKit
import UIKit

struct ContentView: View {
    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var consentManager: ConsentManager
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var audioManager = GameAudioManager.shared
    @State private var voiceOverSelection: GridPoint?
    @State private var isRunningUITestTurn = false
    @State private var isShowingResult = false
    @State private var rareReward: RareReward?
    @State private var sparkIdlePhase = false
    @State private var companionMood: CompanionEmotion = .idle
    @State private var companionMoment = 0
    @StateObject private var game = GameSession()
    @State private var showingShop = false
    @State private var showingGameMenu = false
    @State private var showingSettings = false
    @State private var returnsToGameMenuAfterSettings = false
    @State private var showingCampaignMap = false
    @State private var showingLevelStart = false
    @State private var showingCollection = false
    @State private var showingPowers = false
    @State private var showingQuests = false
    @State private var showingEvents = false
    @State private var showingInbox = false
    @State private var shopTab: ShopView.Tab = .featured
    @AppStorage("sr.tutorial.completed") private var tutorialCompleted = false
    @State private var showingTutorial = false
    @AppStorage(PowerSaving.key) private var savesPower = false
    @State private var showingHome = !ProcessInfo.processInfo.arguments.contains("--uitesting") ||
        !Set(ProcessInfo.processInfo.arguments).isDisjoint(with: ["--uitesting-home", "--uitesting-campaign-progress"])
    @State private var settingsOpenedFromHome = false
    @State private var scene = GameScene(size: CGSize(width: 360, height: 360))

    var body: some View {
        GeometryReader { viewport in
            let compactHeight = viewport.size.height < 760
            let horizontalInset = max(12, min(24, viewport.safeAreaInsets.leading + 8))
            let boardLimit = min(viewport.size.width - horizontalInset * 2,
                                 viewport.size.height * (compactHeight ? 0.46 : 0.54))
            ZStack {
                if !showingHome { RealmStage(realm: activeRealm) }
                LinearGradient(colors: [StoryPalette.night.opacity(0.30), StoryPalette.night.opacity(0.12), StoryPalette.night.opacity(0.46)],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                ScrollView(.vertical) {
                    VStack(spacing: compactHeight ? 6 : 10) {
                        LevelHUD(game: game, realm: activeRealm, mood: companionMood, moment: companionMoment, onHint: showHint)
                            .overlay(alignment: .bottomTrailing) { companionTip }
                            .zIndex(2)
                        Spacer(minLength: 0)
                        surgeMeter
                        board
                            .frame(maxWidth: max(220, boardLimit))
                            .frame(maxWidth: .infinity)
                        BoosterRail(game: game, onUse: activate, onPause: presentGameMenu)
                            .padding(.top, 4)
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: 560, minHeight: viewport.size.height - 18)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, horizontalInset)
                    .padding(.top, 8)
                    .padding(.bottom, 10)
                }
                .scrollIndicators(.hidden)
                // Vertical swaps must reach the board, not the scroll view.
                .scrollBounceBehavior(.basedOnSize)
                if isShowingResult {
                    ResultPage(game: game, onContinue: continueFromResult, onKeepPlaying: keepPlaying, onReplay: replayFromResult, onMap: openMapFromResult)
                        .id(game.status.rawValue)
                        .transition(.opacity)
                }
                #if DEBUG
                if isRunningUITestTurn {
                    Text("Animation running")
                        .font(.system(size: 1, weight: .regular))
                        .frame(width: 1, height: 1)
                        .opacity(0.08)
                        .accessibilityHidden(false)
                        .accessibilityIdentifier("uitest.animation.running")
                }
                #endif
                if showingTutorial {
                    TutorialOverlay {
                        withAnimation(.easeOut(duration: 0.2)) {
                            showingTutorial = false
                            tutorialCompleted = true
                        }
                    }
                    .transition(.opacity)
                    .zIndex(10)
                }
                if showingGameMenu {
                    GameMenuOverlay(
                        game: game,
                        realm: activeRealmBackgroundAsset,
                        restartCostsLife: game.restartCostsLife,
                        onResume: resumeFromGameMenu,
                        onRestart: restartFromGameMenu,
                        onSettings: presentSettingsFromGameMenu,
                        onOpenAtlas: openAtlasFromGameMenu
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black.opacity(0.001))
                    .contentShape(Rectangle())
                    .transition(.opacity)
                    .zIndex(20)
                }
                if showingSettings {
                    GameSettingsOverlay(game: game, onDismiss: dismissGameSettings)
                        .environmentObject(store)
                        .environmentObject(consentManager)
                        .transition(.opacity)
                        .zIndex(21)
                }
                if showingHome {
                    HomeScreen(
                        onPlay: playFromHome,
                        onStartFresh: startFreshFromHome,
                        onAtlas: { showingCampaignMap = true },
                        onCollection: { showingCollection = true },
                        onShop: { showingShop = true },
                        onLives: { shopTab = .lives; showingShop = true },
                        onSettings: { settingsOpenedFromHome = true; showingSettings = true },
                        onPowers: { showingPowers = true },
                        onQuests: { showingQuests = true },
                        onEvents: { showingEvents = true },
                        onInbox: { showingInbox = true }
                    )
                    .environmentObject(game)
                    .transition(.asymmetric(insertion: .opacity, removal: .scale(scale: 1.25).combined(with: .opacity)))
                    .zIndex(15)
                }
                if showingLevelStart {
                    LevelStartCard(game: game, onPlay: beginLevel, onClose: { closeLevelStart() })
                        .id(game.level)
                        .transition(.opacity)
                        .zIndex(12)
                }
                if let toast = game.toast {
                    VStack { Spacer(); Text(toast).font(.system(.subheadline, design: .rounded).bold()).padding(.horizontal, 18).padding(.vertical, 12).background(.ultraThinMaterial, in: Capsule()).padding(.bottom, 96) }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .allowsHitTesting(false)
                        .zIndex(30)
                        .task { try? await Task.sleep(for: .seconds(1.7)); game.toast = nil }
                }
            }
            .overlay(alignment: .bottomTrailing) {
                #if DEBUG
                if exposesUITestTurnTrigger {
                    Button(action: triggerUITestTurn) {
                        Color.clear
                            .frame(width: 48, height: 48)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Start deterministic test turn")
                    .accessibilityIdentifier("uitest.triggerTurn")
                    .padding(6)
                }
                #endif
            }
            .sheet(isPresented: $showingShop, onDismiss: {
                shopTab = .featured
                GameAudioManager.shared.resumeCurrentMusic()
            }) {
                ShopView(opensAt: shopTab)
                    .environmentObject(store)
                    .environmentObject(game)
                    .environmentObject(consentManager)
            }
            .sheet(isPresented: $showingCollection, onDismiss: {
                GameAudioManager.shared.resumeCurrentMusic()
            }) {
                CollectionPage { showingCollection = false }
                    .environmentObject(game)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showingPowers) {
                PowersPage { showingPowers = false }
                    .environmentObject(game)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showingQuests) {
                AtlasDockInfoSheet().environmentObject(game)
            }
            .sheet(isPresented: $showingEvents) {
                RealmEventsPage { showingEvents = false }.environmentObject(game)
                    .presentationDetents([.large]).presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showingInbox) {
                RealmInboxPage { showingInbox = false }.environmentObject(game)
                    .presentationDetents([.large]).presentationDragIndicator(.visible)
            }
            .fullScreenCover(isPresented: $showingCampaignMap) {
                CampaignMapView(
                    onSelectLevel: { selectedLevel in
                        showingHome = false
                        game.selectLevel(selectedLevel)
                        scene.recoverToAuthoritativeState()
                        showingCampaignMap = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            showingLevelStart = true
                        }
                    },
                    onOpenShop: {
                        showingCampaignMap = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            showingShop = true
                        }
                    },
                    onOpenCollection: {
                        showingCampaignMap = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            showingCollection = true
                        }
                    }
                )
                .environmentObject(game)
            }
            .onAppear {
                // XCTest's launch/tap synchronization waits for the app to become
                // quiescent. A perpetual ambient animation can keep the first cold
                // launch non-idle and prevent UI automation from reaching controls.
                // Keep the production idle animation, but suppress it in UI tests.
                let launchArguments = ProcessInfo.processInfo.arguments
                let isUITesting = launchArguments.contains("--uitesting")
                if !reduceMotion && !isUITesting {
                    withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
                        sparkIdlePhase = true
                    }
                }
                scene.session = game
                scene.scaleMode = .resizeFill
                scene.onTurnAnimationStarted = {
                    let arguments = ProcessInfo.processInfo.arguments
                    if arguments.contains("--uitesting-trigger-turn") ||
                        arguments.contains("--uitesting-win-after-turn") {
                        self.isRunningUITestTurn = true
                    }
                }
                scene.onTurnAnimationSettled = {
                    self.isRunningUITestTurn = false
                    if game.status != .playing { self.isShowingResult = true }
                }
                game.setPremium(store.isPremium)
                #if DEBUG
                let testArguments = ProcessInfo.processInfo.arguments
                if testArguments.contains("--uitesting-campaign-progress") {
                    game.configureCampaignProgressForUITesting()
                }
                if testArguments.contains("--uitesting-trigger-turn") {
                    game.configurePlayableTurnForUITesting(levelNumber: 1)
                }
                if testArguments.contains("--uitesting-win-after-turn") {
                    game.configureReadyToWinForUITesting(levelNumber: 1)
                }
                if testArguments.contains("--uitesting-win-milestone") {
                    game.configureTerminalStateForUITesting(.won, levelNumber: 10)
                } else if testArguments.contains("--uitesting-win") {
                    game.configureTerminalStateForUITesting(.won)
                } else if testArguments.contains("--uitesting-loss") {
                    game.configureTerminalStateForUITesting(.lost)
                }
                #endif
                scene.onRareReward = { reward in
                    rareReward = reward
                }
                scene.drawBoard()
                isShowingResult = game.status != .playing
                GameAudioManager.shared.startMusic(named: GameAudioManager.shared.trackForCurrentLevel(game.level))
                if launchArguments.contains("--uitesting-first-launch") {
                    tutorialCompleted = false
                    showingTutorial = true
                } else if launchArguments.contains("--uitesting-complete-tutorial") {
                    tutorialCompleted = true
                    showingTutorial = false
                } else if !tutorialCompleted && !showingHome {
                    showingTutorial = true
                }
            }
            .onChange(of: scenePhase) { _, phase in
                switch phase {
                case .active:
                    voiceOverSelection = nil
                    scene.recoverToAuthoritativeState()
                    GameAudioManager.shared.resumeCurrentMusic()
                case .inactive, .background:
                    voiceOverSelection = nil
                    scene.pauseForInterruption()
                    GameAudioManager.shared.pauseMusic()
                @unknown default:
                    voiceOverSelection = nil
                    scene.pauseForInterruption()
                }
            }
            .onChange(of: game.status) { _, status in
                // GameSession commits the terminal status before SpriteKit has
                // finished presenting the ordered turn events. Keep the result
                // overlay hidden until GameScene reports that the turn settled.
                isShowingResult = status != .playing && !scene.isTurnAnimating
            }
            .onChange(of: game.moves) { _, _ in react(to: game.lastTurn) }
            .onChange(of: showingHome) { _, home in if !home && !showingLevelStart { game.coachLevelStart() } }
            .onChange(of: game.level) { _, level in
                GameAudioManager.shared.startMusic(named: GameAudioManager.shared.trackForCurrentLevel(level))
            }
            .onChange(of: store.isPremium) { _, active in game.setPremium(active) }
            .onChange(of: store.pendingGrants, initial: true) { _, grants in
                for grant in grants {
                    game.applyPurchaseGrant(
                        transactionID: grant.transactionID,
                        coins: grant.coins,
                        lives: grant.lives
                    )
                    store.consumeGrant(transactionID: grant.transactionID)
                }
            }
        }
    }

    #if DEBUG
    private var exposesUITestTurnTrigger: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        return arguments.contains("--uitesting") &&
            (arguments.contains("--uitesting-trigger-turn") ||
             arguments.contains("--uitesting-win-after-turn"))
    }

    private func triggerUITestTurn() {
        guard !scene.isTurnAnimating, game.status == .playing else { return }
        // The seeded UI-test board can occasionally have no legal move after
        // initialization. Ask the session to recover it, then redraw before
        // resolving the deterministic swap against SpriteKit nodes.
        guard let move = game.hint() ?? game.hint() else { return }
        scene.drawBoard(animateGems: false)
        _ = scene.performAccessibleSwap(from: move.0, to: move.1, session: game)
    }
    #endif

    private var activeRealm: AtlasRealm { .containing(level: game.level) }
    private var activeRealmBackgroundAsset: String { "World" + activeRealm.artName }

    private var activeRealmAccent: Color { StoryPalette.accent(for: activeRealm) }

    /// What the friend in the ring has to say, in the space between the panel and the board.
    @ViewBuilder private var companionTip: some View {
        ZStack(alignment: .topTrailing) {
            if let tip = game.coachTip {
                Button(action: game.dismissCoachTip) {
                    HStack(spacing: 6) {
                        if let art = tip.art { Image(art).resizable().scaledToFit().frame(width: 30, height: 30) }
                        Text(tip.text)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(StoryPalette.ink)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8)
                    .background(StoryRowSurface())
                    .frame(maxWidth: 270, alignment: .trailing)
                }
                .buttonStyle(.plain)
                .transition(reduceMotion ? .opacity : .scale(scale: 0.4, anchor: .topTrailing).combined(with: .opacity))
                .accessibilityIdentifier("game.coach")
                .accessibilityHint("Double tap to dismiss this tip.")
            }
        }
        .frame(height: 0, alignment: .top)
        .offset(y: 4)
        .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.4, dampingFraction: 0.65), value: game.coachTip)
    }

    private func showHint() {
        if let move = game.hint() { scene.showHint(move) } else { scene.drawBoard() }
        companionMood = .happy
        companionMoment += 1
    }

    private func react(to result: TurnResult?) {
        guard let result, result.isValid else { return }
        if !result.rareRewards.isEmpty { companionMood = result.rareRewards.contains { $0.kind == .heartlightJewel } && result.rareRewards.count == 1 ? .surprised : .cheer }
        else if result.cascades >= 3 || result.powerChain > 0 { companionMood = .cheer }
        else if game.moves <= 5 && game.status == .playing { companionMood = .worried }
        else if result.createdPower != .none || result.cleared.count >= 4 { companionMood = .happy }
        else { return }
        companionMoment += 1
    }

    /// Shows Prismatic Surge charge, or the active Overdrive multiplier.
    private var surgeMeter: some View {
        let overdrive = game.engine.overdriveMovesRemaining > 0
        return HStack(spacing: 7) {
            Image(overdrive ? "HeartlightOverdrive" : "PrismaticSurge")
                .resizable().scaledToFit().frame(width: 30, height: 30)
                .scaleEffect(rareReward == nil ? 1 : 1.12)
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(red: 0.15, green: 0.05, blue: 0.24).opacity(0.92))
                    Capsule()
                        .fill(LinearGradient(
                            colors: overdrive
                                ? [Color(red: 1, green: 0.42, blue: 0.70), Color(red: 1, green: 0.84, blue: 0.38)]
                                : [Color(red: 0.98, green: 0.36, blue: 0.62), Color(red: 1, green: 0.80, blue: 0.32), Color(red: 0.36, green: 0.90, blue: 0.62), Color(red: 0.38, green: 0.70, blue: 1)],
                            startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(12, geometry.size.width * (overdrive
                            ? CGFloat(game.engine.overdriveMovesRemaining) / CGFloat(RareMatchRules.overdriveDuration)
                            : game.surgeProgress)))
                        .padding(2)
                        .animation(.spring(response: 0.6, dampingFraction: 0.72), value: game.surgeProgress)
                    Capsule().stroke(StoryPalette.gold, lineWidth: 2)
                }
            }
            .frame(height: 17)
            Text(overdrive ? "×\(game.engine.overdriveMultiplier)" : "SURGE")
                .storyLettering(overdrive ? 19 : 11, color: overdrive ? StoryPalette.gold : .white)
                .frame(width: 48)
        }
        .padding(.horizontal, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(overdrive
            ? "Heartlight Overdrive, score times \(game.engine.overdriveMultiplier), \(game.engine.overdriveMovesRemaining) moves left"
            : "Prismatic Surge \(Int(game.surgeProgress * 100)) percent charged")
        .accessibilityIdentifier("game.surge")
    }

    private var exposesVoiceOverControls: Bool {
        voiceOverEnabled || ProcessInfo.processInfo.arguments.contains("--uitesting-voiceover")
    }

    private var board: some View {
        GeometryReader { geo in
            ZStack {
                SpriteView(scene: scene, preferredFramesPerSecond: PowerSaving.boardFrameRate(savesPower), options: [.ignoresSiblingOrder, .allowsTransparency])
                    .frame(width: geo.size.width, height: geo.size.width)
                    // In the UI-test accessibility mode, the transparent SwiftUI
                    // grid owns board interaction; SpriteKit must not swallow taps.
                    .allowsHitTesting(!exposesVoiceOverControls)
                    .accessibilityHidden(exposesVoiceOverControls)

                if exposesVoiceOverControls {
                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: GameEngine.size),
                        spacing: 0
                    ) {
                        ForEach(0..<(GameEngine.size * GameEngine.size), id: \.self) { index in
                            let row = index / GameEngine.size
                            let column = index % GameEngine.size
                            let point = GridPoint(row: row, column: column)
                            Button {
                                handleVoiceOverBoardTap(point)
                            } label: {
                                Color.clear
                                    .contentShape(Rectangle())
                                    .frame(maxWidth: .infinity)
                                    .aspectRatio(1, contentMode: .fit)
                            }
                            .accessibilityLabel(voiceOverLabel(for: point))
                            .accessibilityValue(voiceOverSelection == point ? "Selected" : "Not selected")
                            .accessibilityAddTraits(voiceOverSelection == point ? .isSelected : [])
                            .accessibilityHint(voiceOverSelection == point
                                ? "Selected. Choose an adjacent jewel to swap."
                                : "Double tap to select this cell.")
                            .accessibilityIdentifier("game.cell.\(row).\(column)")
                            .accessibilityAction(.default) {
                                handleVoiceOverBoardTap(point)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Eight by eight jewel board")
                }
            }
            .frame(width: geo.size.width, height: geo.size.width)
            .clipShape(RoundedRectangle(cornerRadius: 25))
            .accessibilityElement(children: exposesVoiceOverControls ? .contain : .ignore)
            .accessibilityLabel("Match-three game board")
            .accessibilityHint(exposesVoiceOverControls
                ? "An eight by eight grid. Select a jewel, then an adjacent jewel to swap."
                : "An eight by eight grid. Select a jewel and an adjacent jewel to swap.")
            .accessibilityIdentifier("game.board")
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func voiceOverLabel(for point: GridPoint) -> String {
        var parts = ["Row \(point.row + 1), column \(point.column + 1)"]
        if let gem = game.engine.board[point.row][point.column] {
            parts.append("\(String(describing: gem.kind)) gem")
            if gem.power != .none {
                parts.append("\(String(describing: gem.power)) power")
            }
        } else {
            parts.append("empty cell")
        }
        if let hitPoints = game.engine.blockers[point] {
            let kind = game.engine.blockerKinds[point] ?? .ice
            parts.append("\(kind.displayName), \(hitPoints) \(hitPoints == 1 ? "hit" : "hits") remaining")
        }
        if let lock = game.engine.locks[point] {
            parts.append("\(lock.kind.displayName), held by \(lock.layers) \(lock.layers == 1 ? "layer" : "layers")")
        }
        if voiceOverSelection == point {
            parts.append("selected")
        }
        return parts.joined(separator: ", ")
    }

    private func handleVoiceOverBoardTap(_ point: GridPoint) {
        if let booster = game.selectedBooster, booster.needsTarget {
            voiceOverSelection = nil
            if !scene.performAccessibleBooster(booster, at: point, session: game) {
                UIAccessibility.post(notification: .announcement, argument: "\(booster.title) cannot be used on that cell.")
            }
            return
        }

        guard let selected = voiceOverSelection else {
            voiceOverSelection = point
            UIAccessibility.post(
                notification: .announcement,
                argument: "Selected row \(point.row + 1), column \(point.column + 1). Choose an adjacent jewel."
            )
            return
        }
        if selected == point {
            voiceOverSelection = nil
            UIAccessibility.post(notification: .announcement, argument: "Selection cleared.")
            return
        }

        let adjacent = abs(selected.row - point.row) + abs(selected.column - point.column) == 1
        guard adjacent else {
            voiceOverSelection = point
            UIAccessibility.post(
                notification: .announcement,
                argument: "Selection moved to row \(point.row + 1), column \(point.column + 1). Choose an adjacent jewel."
            )
            return
        }

        // Finish the synchronous session/scene transition before publishing
        // the cleared selection. This ensures the accessibility values are
        // refreshed after a valid or rejected swap, not folded into the
        // intermediate board-state update.
        let didSwap = scene.performAccessibleSwap(from: selected, to: point, session: game)
        voiceOverSelection = nil
        if didSwap {
            UIAccessibility.post(notification: .announcement, argument: "Swap made.")
        } else {
            UIAccessibility.post(notification: .announcement, argument: "That swap does not make a match.")
        }
    }

    private func activate(_ booster: Booster) {
        guard !scene.isTurnAnimating else { return }
        // Out of coins and stock: go straight to the shelf that sells them.
        guard game.canUse(booster) else { shopTab = .boosters; showingShop = true; return }
        if booster.needsTarget { game.select(booster) } else { scene.performBoardBooster(booster, session: game) }
    }

    private func keepPlaying() {
        guard game.continueLevel() else { return }
        withAnimation(.easeOut(duration: 0.25)) { isShowingResult = false }
        companionMood = .cheer
        companionMoment += 1
        scene.drawBoard(animateGems: false)
    }

    private func replayFromResult() {
        isShowingResult = false
        game.replay()
        scene.drawBoard()
        showingLevelStart = true
    }

    private func openMapFromResult() {
        isShowingResult = false
        if game.status == .won { game.nextLevel() } else if game.lives > 0 { game.retry() } else { returnHome(); return }
        scene.drawBoard()
        showingCampaignMap = true
    }

    private func returnHome() {
        scene.pauseForInterruption()
        withAnimation(.easeOut(duration: 0.3)) { showingHome = true }
    }

    private func continueFromResult() {
        isShowingResult = false
        if game.status == .won {
            game.nextLevel()
            // The atlas lights the road and flies Spark to the new level.
            if game.level <= 30, !ProcessInfo.processInfo.arguments.contains("--uitesting") { showingCampaignMap = true } else { showingLevelStart = true }
        } else if game.lives > 0 {
            game.retry()
            game.coachLevelStart()
        } else {
            shopTab = .lives
            showingShop = true
        }
        scene.drawBoard()
    }

    private func presentGameMenu() {
        // Publish the SwiftUI overlay before pausing SpriteKit. This keeps the
        // menu transition responsive even when a turn is being interrupted.
        withAnimation(.easeOut(duration: 0.18)) {
            showingGameMenu = true
        }
        GameAudioManager.shared.pauseMusic()
        scene.pauseForInterruption()
    }

    private func resumeFromGameMenu() {
        showingGameMenu = false
        scene.recoverToAuthoritativeState()
        GameAudioManager.shared.resumeCurrentMusic()
    }

    private func restartFromGameMenu() {
        game.restartLevel()
        resumeFromGameMenu()
    }

    /// Carries on with a board already begun; a new one opens with its level card.
    private func playFromHome() {
        let isNew = !game.hasLevelInProgress && game.status == .playing
        leaveHome()
        if isNew && tutorialCompleted { withAnimation(.easeOut(duration: 0.25)) { showingLevelStart = true } }
    }

    private func startFreshFromHome() {
        let before = game.moves
        game.restartLevel()
        // On the last life the session refuses and says why.
        guard !game.restartCostsLife, game.moves >= before else { return }
        scene.drawBoard()
        playFromHome()
    }

    private func beginLevel(with helpers: Set<StartHelper>) {
        GameAudioManager.shared.play(.levelLaunch)
        withAnimation(.easeOut(duration: 0.22)) { showingLevelStart = false }
        scene.recoverToAuthoritativeState()
        game.coachLevelStart()
        scene.performStartHelpers(helpers, session: game)
    }

    private func closeLevelStart() {
        withAnimation(.easeOut(duration: 0.22)) { showingLevelStart = false }
        returnHome()
    }

    private func leaveHome() {
        scene.recoverToAuthoritativeState()
        isShowingResult = game.status != .playing
        GameAudioManager.shared.play(.levelLaunch)
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .easeIn(duration: 0.36)) { showingHome = false }
        if !tutorialCompleted { showingTutorial = true }
    }

    private func presentSettingsFromGameMenu() {
        showingGameMenu = false
        returnsToGameMenuAfterSettings = true
        showingSettings = true
    }

    private func dismissGameSettings() {
        showingSettings = false
        if settingsOpenedFromHome {
            settingsOpenedFromHome = false
        } else if returnsToGameMenuAfterSettings {
            returnsToGameMenuAfterSettings = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                showingGameMenu = true
            }
        } else {
            scene.recoverToAuthoritativeState()
            GameAudioManager.shared.resumeCurrentMusic()
        }
    }

    private func openAtlasFromGameMenu() {
        showingGameMenu = false
        // Home waits behind the map, so closing the map never drops back into a board that was left.
        returnHome()
        GameAudioManager.shared.resumeCurrentMusic()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            showingCampaignMap = true
        }
    }
}

/// A still view of a realm for menus and sheets, where a second live scene would
/// cost frame time without being noticed.
struct FantasyBackdrop: View {
    let realm: String

    private var artName: String {
        if realm.localizedCaseInsensitiveContains("Crystal") { return "Crystal" }
        if realm.localizedCaseInsensitiveContains("Celestial") { return "Celestial" }
        return "Emerald"
    }

    var body: some View {
        GeometryReader { geometry in
            Image("WorldPreview\(artName)")
                .resizable()
                .scaledToFill()
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

