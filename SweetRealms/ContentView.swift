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
    @AppStorage("sr.tutorial.completed") private var tutorialCompleted = false
    @State private var showingTutorial = false
    @State private var showingHome = !ProcessInfo.processInfo.arguments.contains("--uitesting")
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
                    VStack(spacing: compactHeight ? 6 : 9) {
                        header
                        levelCard
                        surgeMeter
                        board
                            .frame(maxWidth: max(220, boardLimit))
                            .frame(maxWidth: .infinity)
                        boosterBar
                        footer
                    }
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, horizontalInset)
                    .padding(.top, 8)
                    .padding(.bottom, 10)
                }
                .scrollIndicators(.hidden)
                // Vertical swaps must reach the board, not the scroll view.
                .scrollBounceBehavior(.basedOnSize)
                if isShowingResult { resultOverlay }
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
                        realm: activeRealmBackgroundAsset,
                        restartCostsLife: game.restartCostsLife,
                        onResume: resumeFromGameMenu,
                        onRestart: restartFromGameMenu,
                        onSettings: presentSettingsFromGameMenu,
                        onOpenAtlas: openAtlasFromGameMenu,
                        onOpenCollection: openCollectionFromGameMenu,
                        onOpenShop: openShopFromGameMenu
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
                        onPlay: leaveHome,
                        onAtlas: { showingCampaignMap = true },
                        onCollection: { showingCollection = true },
                        onShop: { showingShop = true },
                        onSettings: { settingsOpenedFromHome = true; showingSettings = true }
                    )
                    .environmentObject(game)
                    .transition(.asymmetric(insertion: .opacity, removal: .scale(scale: 1.25).combined(with: .opacity)))
                    .zIndex(15)
                }
                if let toast = game.toast {
                    VStack { Spacer(); Text(toast).font(.system(.subheadline, design: .rounded).bold()).padding(.horizontal, 18).padding(.vertical, 12).background(.ultraThinMaterial, in: Capsule()).padding(.bottom, 96) }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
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
                GameAudioManager.shared.resumeCurrentMusic()
            }) {
                ShopView()
                    .environmentObject(store)
                    .environmentObject(game)
                    .environmentObject(consentManager)
            }
            .sheet(isPresented: $showingCollection, onDismiss: {
                GameAudioManager.shared.resumeCurrentMusic()
            }) {
                CollectionGalleryView()
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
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
            .sheet(isPresented: $showingLevelStart) {
                LevelStartExperience {
                    GameAudioManager.shared.play(.levelLaunch)
                    game.coachLevelStart()
                    showingLevelStart = false
                    scene.recoverToAuthoritativeState()
                }
                .environmentObject(game)
                .presentationDetents([.large])
                .presentationDragIndicator(.hidden)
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
            .onChange(of: showingHome) { _, home in if !home { game.coachLevelStart() } }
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

    private var header: some View {
        HStack(spacing: 8) {
            Text("SWEET REALMS")
                .storyLettering(15, color: StoryPalette.gold)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 2)
            StoryCurrencyPill(icon: "CurrencyHeart", value: "\(game.lives)")
                .accessibilityLabel("\(game.lives) lives")
            Button { showingShop = true } label: {
                StoryCurrencyPill(icon: "CurrencyCoin", value: "\(game.coins)", showsPlus: true)
            }
            .buttonStyle(StoryPressStyle())
            .fixedSize()
            .accessibilityLabel("Coins, \(game.coins)")
            .accessibilityIdentifier("currency.coins")
            GameMenuOpenButton(action: presentGameMenu)
        }
    }

    /// Text and counters laid out over the painted plaque. Fractions are measured
    /// on the 489 × 206 artwork.
    private var levelCard: some View {
        GeometryReader { geometry in
            let width = geometry.size.width, height = geometry.size.height
            ZStack {
                Image("StoryHUD").resizable().shadow(color: .black.opacity(0.35), radius: 7, y: 5).accessibilityHidden(true)
                Text("Level \(game.level)")
                    .storyLettering(width * 0.040, rim: Color(red: 0.45, green: 0.02, blue: 0.12))
                    .position(x: width * 0.499, y: height * 0.452)
                VStack(spacing: -2) {
                    Text("MOVES").storyLettering(width * 0.030)
                    Text("\(game.moves)")
                        .storyLettering(width * 0.092, color: game.moves <= 5 ? Color(red: 1, green: 0.72, blue: 0.40) : .white)
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: game.moves)
                }
                .position(x: width * 0.1145, y: height * 0.665)
                objectives(width: width)
                    .frame(width: width * 0.44, height: height * 0.32)
                    .position(x: width * 0.4785, y: height * 0.735)
                ForEach(0..<3, id: \.self) { index in
                    Image("NodeStarEmpty").resizable().scaledToFit()
                        .frame(width: width * 0.074)
                        .opacity(index < game.projectedStars ? 0 : 1)
                        .position(x: width * [0.785, 0.867, 0.951][index], y: height * 0.570)
                        .animation(.easeOut(duration: 0.3), value: game.projectedStars)
                        .accessibilityHidden(true)
                }
                Text("\(game.score)")
                    .storyLettering(width * 0.040)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.easeOut(duration: 0.4), value: game.score)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: width * 0.20)
                    .position(x: width * 0.866, y: height * 0.755)
            }
        }
        .aspectRatio(489.0 / 206.0, contentMode: .fit)
        .overlay(alignment: .topLeading) { companionCorner }
        .accessibilityElement(children: .contain)
    }

    /// The realm's friend sits on the status panel, reacts to play and gives tips.
    private var companionCorner: some View {
        HStack(alignment: .bottom, spacing: -6) {
            CompanionView(character: .forRealm(activeRealm), mood: companionMood, moment: companionMoment, canSleep: false)
                .frame(width: 92, height: 92)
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
                    .frame(maxWidth: 250, alignment: .leading)
                }
                .buttonStyle(.plain)
                .padding(.bottom, 26)
                .transition(reduceMotion ? .opacity : .scale(scale: 0.4, anchor: .bottomLeading).combined(with: .opacity))
                .accessibilityIdentifier("game.coach")
                .accessibilityHint("Double tap to dismiss this tip.")
            }
        }
        .offset(x: -4, y: -34)
        .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.4, dampingFraction: 0.65), value: game.coachTip)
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

    private func objectives(width: CGFloat) -> some View {
        HStack(spacing: width * 0.022) {
            VStack(spacing: 0) {
                Image("NodeStar").resizable().scaledToFit().frame(width: width * 0.075)
                Text(game.score >= game.targetScore ? "Done" : "\(max(0, game.targetScore - game.score))")
                    .font(.system(size: width * 0.030, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(StoryPalette.ink)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(max(0, game.targetScore - game.score)) points to go")
            ForEach(game.objectives) { objective in
                VStack(spacing: 0) {
                    Image(objective.art).resizable().scaledToFit().frame(width: width * 0.085, height: width * 0.085)
                    Text(objective.remaining == 0 ? "Done" : "\(objective.remaining)")
                        .font(.system(size: width * 0.036, weight: .black, design: .rounded).monospacedDigit())
                        .foregroundStyle(StoryPalette.ink)
                        .contentTransition(.numericText(countsDown: true))
                }
                .scaleEffect(objective.remaining == 0 ? 0.9 : 1)
                .animation(.spring(response: 0.35, dampingFraction: 0.5), value: objective.remaining)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(objective.remaining) \(objective.name) to go")
            }
        }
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
                SpriteView(scene: scene, preferredFramesPerSecond: 60, options: [.ignoresSiblingOrder, .allowsTransparency])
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
            parts.append("crystal lock, \(hitPoints) hits remaining")
        }
        if voiceOverSelection == point {
            parts.append("selected")
        }
        return parts.joined(separator: ", ")
    }

    private func handleVoiceOverBoardTap(_ point: GridPoint) {
        if game.selectedBooster == .hammer {
            voiceOverSelection = nil
            if !scene.performAccessibleBooster(.hammer, at: point, session: game) {
                UIAccessibility.post(notification: .announcement, argument: "Hammer cannot be used on that cell.")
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

    private var boosterBar: some View {
        HStack(spacing: 6) {
            ForEach(Booster.allCases) { booster in
                let selected = booster == game.selectedBooster
                let affordable = game.coins >= booster.cost
                Button { activate(booster) } label: {
                    VStack(spacing: -4) {
                        ZStack {
                            Image("KitMedallionSapphire").resizable().scaledToFit()
                                .saturation(affordable ? 1 : 0.3)
                            Image(booster == .hammer ? "MagicMallet" : (booster == .prism ? "PrismaticSurge" : "SwirlOrb"))
                                .resizable().scaledToFit().padding(13)
                                .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                        }
                        .frame(width: 66, height: 66)
                        .shadow(color: selected ? StoryPalette.gold : .black.opacity(0.35), radius: selected ? 13 : 5, y: selected ? 0 : 3)
                        .scaleEffect(selected ? 1.12 : 1)
                        HStack(spacing: 2) {
                            Image("CurrencyCoin").resizable().scaledToFit().frame(width: 13, height: 13)
                            Text("\(booster.cost)").storyLettering(12)
                        }
                        .padding(.horizontal, 8)
                        .frame(height: 19)
                        .background(Capsule().fill(StoryPalette.plum).overlay(Capsule().stroke(StoryPalette.gold, lineWidth: 1.5)))
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(StoryPressStyle())
                .animation(.spring(response: 0.3, dampingFraction: 0.5), value: selected)
                .accessibilityLabel("\(booster.title) booster")
                .accessibilityValue("\(booster.cost) coins")
                .accessibilityHint(booster == .hammer ? "Choose a jewel on the board to use the hammer." : "Activate the \(booster.title.lowercased()) booster.")
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("booster.\(booster.rawValue)")
            }
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 5)
        .background {
            Image("BoosterDock").resizable().shadow(color: .black.opacity(0.4), radius: 6, y: 4).accessibilityHidden(true)
        }
    }

    private func activate(_ booster: Booster) {
        guard !scene.isTurnAnimating else { return }
        if booster == .hammer { game.select(.hammer) } else { scene.performBoardBooster(booster, session: game) }
    }

    private var footer: some View {
        HStack(spacing: 7) {
            Button { showingShop = true } label: {
                HStack(spacing: 6) {
                    Image("NavShop").resizable().scaledToFit().frame(width: 32, height: 32)
                    Text("Shop").storyLettering(15).lineLimit(1)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background { Image("StoryButtonPurple").resizable().accessibilityHidden(true) }
                .contentShape(Capsule())
            }
            .buttonStyle(StoryPressStyle())
            .accessibilityLabel("TREASURE SHOP")

            footerButton("KitMedallionAtlas", label: "Open campaign world map", id: "campaign.map.open") { showingCampaignMap = true }
            footerButton("NavCollection", label: "Open jewel collection", id: "collection.open") { showingCollection = true }
            footerButton("BoosterWand", label: "Show a move hint", id: "game.hint") {
                if let move = game.hint() { scene.showHint(move) } else { scene.drawBoard() }
            }
            footerButton("NavRewards", label: "Claim daily reward", id: "daily.reward.claim", dimmed: !game.canClaimDailyReward) { game.claimDailyReward() }
        }
    }

    private func footerButton(_ art: String, label: String, id: String, dimmed: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(art).resizable().scaledToFit().padding(2)
                .frame(width: 50, height: 50)
                .saturation(dimmed ? 0.35 : 1)
                .shadow(color: .black.opacity(0.4), radius: 4, y: 2)
                .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }

    private var resultOverlay: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.055, green: 0.025, blue: 0.15).opacity(0.96),
                                    Color(red: 0.12, green: 0.045, blue: 0.25).opacity(0.97)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            VStack(spacing: 14) {
                CompanionView(character: .forRealm(activeRealm), mood: game.status == .won ? .cheer : .worried, canSleep: false)
                    .frame(width: 150, height: 150)
                    .background { Circle().fill(Color.yellow.opacity(0.14)).blur(radius: 14) }
                Text(game.status == .won ? "REALM RESTORED!" : "ONE MORE TRY")
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                if game.status == .won {
                    HStack(spacing: 10) {
                        ForEach(0..<3, id: \.self) { index in
                            Image("StarReward")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 34, height: 34)
                                .opacity(index < game.lastVictoryStars ? 1 : 0.22)
                                .shadow(color: index < game.lastVictoryStars ? .yellow.opacity(0.55) : .clear, radius: 8)
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(game.lastVictoryStars) out of 3 stars earned")
                    .accessibilityIdentifier("result.stars")
                    Text(game.victoryMilestoneTitle ?? "A new path through the realm has opened")
                        .font(.system(.subheadline, design: .rounded).bold())
                        .foregroundStyle(Color(red: 0.62, green: 0.96, blue: 0.83))
                        .multilineTextAlignment(.center)
                        .accessibilityIdentifier("result.milestone")
                    Text("+\(game.victoryRewardCoins) COINS")
                        .font(.system(.headline, design: .rounded).weight(.black))
                        .foregroundStyle(Color(red: 1, green: 0.82, blue: 0.38))
                        .accessibilityIdentifier("result.reward")
                    ShareLink(item: "I restored \(game.levelTitle) in Sweet Realms and earned \(game.lastVictoryStars) stars!") {
                        Label("Share victory", systemImage: "square.and.arrow.up")
                            .font(.system(.subheadline, design: .rounded).bold())
                            .foregroundStyle(.white.opacity(0.88))
                            .padding(.vertical, 4)
                    }
                } else {
                    Text(game.lives > 0 ? "Your next great match is waiting." : "You are out of lives. Visit the Treasure Shop to continue.")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                    Text(game.objectiveSummary)
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(.white.opacity(0.66))
                        .multilineTextAlignment(.center)
                        .accessibilityIdentifier("result.objective-gap")
                }
                Button {
                    isShowingResult = false
                    if game.status == .won {
                        game.nextLevel()
                        // The atlas lights the road and flies Spark to the new level.
                        if game.level <= 30, !ProcessInfo.processInfo.arguments.contains("--uitesting") { showingCampaignMap = true }
                    }
                    else if game.lives > 0 { game.retry() }
                    else { showingShop = true }
                    scene.drawBoard()
                } label: {
                    ZStack {
                        Image("ContinueButton")
                            .resizable()
                            .scaledToFill()
                            .frame(height: 56)
                        Text(game.status == .won ? "NEXT LEVEL" : (game.lives > 0 ? "PLAY AGAIN" : "RESTORE LIVES"))
                            .font(.system(.headline, design: .rounded).bold())
                            .foregroundStyle(.white)
                            .shadow(color: .purple.opacity(0.75), radius: 3, y: 1)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                }
            }
            .padding(26)
            .background(LinearGradient(colors: [Color(red: 0.22, green: 0.13, blue: 0.42), Color(red: 0.10, green: 0.075, blue: 0.24)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).stroke(LinearGradient(colors: [Color.yellow.opacity(0.55), .white.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
            .shadow(color: .purple.opacity(0.45), radius: 26, y: 12)
            .padding(30)
        }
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

    private func leaveHome() {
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            showingCampaignMap = true
        }
    }

    private func openCollectionFromGameMenu() {
        showingGameMenu = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            showingCollection = true
        }
    }

    private func openShopFromGameMenu() {
        showingGameMenu = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            showingShop = true
        }
    }
}

private struct LevelStartExperience: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sparkPulse = false
    let onPlay: () -> Void

    private var realmAccent: Color {
        switch game.level {
        case 1...10: Color(red: 0.42, green: 0.96, blue: 0.61)
        case 11...20: Color(red: 0.42, green: 0.86, blue: 1)
        default: Color(red: 1, green: 0.76, blue: 0.46)
        }
    }

    private var realmName: String {
        switch game.level {
        case 1...10: "EMERALD ENCHANTMENT"
        case 11...20: "CRYSTAL AURORA"
        default: "CELESTIAL KINGDOM"
        }
    }

    private var realmImage: String {
        switch game.level {
        case 1...10: "WorldPreviewEmerald"
        case 11...20: "WorldPreviewCrystal"
        default: "WorldPreviewCelestial"
        }
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.035, green: 0.025, blue: 0.15),
                                    Color(red: 0.16, green: 0.055, blue: 0.30),
                                    Color(red: 0.045, green: 0.07, blue: 0.19)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("YOUR NEXT CHALLENGE")
                                .font(.system(size: 9, weight: .black, design: .rounded))
                                .tracking(1.4)
                                .foregroundStyle(realmAccent)
                            Text("LEVEL \(game.level)")
                                .font(.system(size: 25, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        Spacer()
                        Image("Spark")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 76, height: 76)
                            .offset(y: reduceMotion ? 0 : (sparkPulse ? -4 : 4))
                    }
                    .padding(.top, 24)

                    ZStack(alignment: .bottomLeading) {
                        Image(realmImage)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 190)
                            .clipped()
                        LinearGradient(colors: [.clear, Color.black.opacity(0.78)],
                                       startPoint: .center, endPoint: .bottom)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(realmName)
                                .font(.system(size: 9, weight: .black, design: .rounded))
                                .tracking(1.2)
                                .foregroundStyle(realmAccent)
                            Text(game.levelTitle)
                                .font(.system(size: 20, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        .padding(14)
                    }
                    .frame(height: 190)
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(realmAccent.opacity(0.36), lineWidth: 1))
                    .shadow(color: realmAccent.opacity(0.14), radius: 18, y: 8)

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("REALM OBJECTIVES")
                                .font(.system(size: 10, weight: .black, design: .rounded))
                                .tracking(1.1)
                                .foregroundStyle(Color(red: 1, green: 0.84, blue: 0.49))
                            Spacer()
                            Text("READY")
                                .font(.system(size: 8, weight: .black, design: .rounded))
                                .foregroundStyle(realmAccent)
                        }
                        HStack(spacing: 10) {
                            Image(systemName: "target")
                                .font(.system(size: 17, weight: .black))
                                .foregroundStyle(realmAccent)
                                .frame(width: 38, height: 38)
                                .background(realmAccent.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
                            Text(game.objectiveSummary)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Divider().overlay(.white.opacity(0.12))
                        HStack(spacing: 10) {
                            boosterPreview("HeartlightWrappedJewel", "WRAPPED")
                            boosterPreview("PrismaticSurge", "PRISMATIC")
                            boosterPreview("HeartlightOverdrive", "OVERDRIVE")
                        }
                    }
                    .padding(16)
                    .background(LinearGradient(colors: [Color(red: 0.24, green: 0.13, blue: 0.43), Color(red: 0.09, green: 0.07, blue: 0.24)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.yellow.opacity(0.23), lineWidth: 1))

                    Button(action: onPlay) {
                        ZStack {
                            Image("PlayButton")
                                .resizable()
                                .scaledToFill()
                            Text("PLAY LEVEL")
                                .font(.system(size: 17, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                                .shadow(color: .green.opacity(0.55), radius: 3, y: 1)
                        }
                        .frame(height: 66)
                        .frame(maxWidth: 300)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("levelStart.play")
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 18)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
        .accessibilityIdentifier("level.start")
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.3).repeatForever(autoreverses: true)) {
                sparkPulse = true
            }
        }
    }

    private func boosterPreview(_ asset: String, _ title: String) -> some View {
        VStack(spacing: 5) {
            Image(asset).resizable().scaledToFit().frame(width: 46, height: 46)
                .padding(5)
                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
            Text(title)
                .font(.system(size: 7, weight: .black, design: .rounded))
                .foregroundStyle(.white.opacity(0.68))
        }
        .frame(maxWidth: .infinity)
    }
}

private struct CollectionGalleryView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab = "Gems"
    @State private var sparkFloats = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let tabs = ["Gems", "Specials", "Companion", "Worlds", "UI"]
    private let gems = ["Ruby", "Sapphire", "Emerald", "Citrine", "Amethyst", "Pearl"]
    private let specials = ["HeartlightWrappedJewel", "PrismaticSurge", "HeartlightOverdrive", "RainbowPrism", "StarCrystal", "BoosterBomb", "RocketHorizontal", "RocketVertical"]
    private let blockers = ["IceBlocker", "ChainBlocker", "MossBlocker", "HoneyBlocker", "ThornBlocker", "BlossomObjective", "GiftChest"]
    private let uiAssets = ["PlayButton", "ContinueButton", "StarReward", "HeartCurrency", "CoinCurrency", "CrystalCurrency", "RewardChest"]

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.035, green: 0.025, blue: 0.14),
                                    Color(red: 0.15, green: 0.055, blue: 0.28),
                                    Color(red: 0.055, green: 0.07, blue: 0.20)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("THE HEARTLIGHT CODEX")
                                .font(.system(size: 16, weight: .black, design: .rounded))
                                .tracking(1.1)
                                .foregroundStyle(.white)
                            Text("Treasures, companions and wonders of the realms")
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.62))
                        }
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 12, weight: .black))
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(.white.opacity(0.12), in: Circle())
                        }
                        .accessibilityLabel("Close collection")
                    }
                    .padding(.top, 22)

                    HStack(spacing: 5) {
                        ForEach(tabs, id: \.self) { tab in
                            Button { withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) { selectedTab = tab } } label: {
                                Text(tab.uppercased())
                                    .font(.system(size: 9, weight: .black, design: .rounded))
                                    .tracking(0.4)
                                    .foregroundStyle(selectedTab == tab ? Color(red: 0.20, green: 0.08, blue: 0.30) : .white.opacity(0.76))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background {
                                        Capsule().fill(selectedTab == tab
                                            ? LinearGradient(colors: [Color(red: 1, green: 0.88, blue: 0.50), Color(red: 1, green: 0.65, blue: 0.30)], startPoint: .top, endPoint: .bottom)
                                            : LinearGradient(colors: [.white.opacity(0.10), .white.opacity(0.04)], startPoint: .top, endPoint: .bottom))
                                    }
                                    .overlay(Capsule().stroke(selectedTab == tab ? Color.white.opacity(0.8) : .white.opacity(0.12), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("collection.tab.\(tab.lowercased())")
                        }
                    }

                    if selectedTab == "Gems" {
                        galleryGrid(names: gems, title: { $0 }, description: { _ in "Heartlight crystal" })
                    } else if selectedTab == "Specials" {
                        galleryGrid(names: specials + blockers, title: { assetTitle($0) }, description: { specials.contains($0) ? "Special piece" : "Realm obstacle" })
                    } else if selectedTab == "Companion" {
                        companionCard
                    } else if selectedTab == "Worlds" {
                        worldsGrid
                    } else {
                        galleryGrid(names: uiAssets, title: { assetTitle($0) }, description: { _ in "Interface component" })
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
        .accessibilityIdentifier("collection.gallery")
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) {
                sparkFloats = true
            }
        }
    }

    private func galleryGrid(names: [String], title: @escaping (String) -> String, description: @escaping (String) -> String) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(names, id: \.self) { name in
                VStack(spacing: 6) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 17)
                            .fill(LinearGradient(colors: [Color(red: 0.27, green: 0.12, blue: 0.43), Color(red: 0.09, green: 0.07, blue: 0.24)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        RoundedRectangle(cornerRadius: 17)
                            .stroke(LinearGradient(colors: [Color.yellow.opacity(0.45), .white.opacity(0.10)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
                        Image(name)
                            .resizable()
                            .scaledToFit()
                            .padding(7)
                            .shadow(color: .purple.opacity(0.4), radius: 8, y: 3)
                    }
                    .frame(height: 100)
                    Text(title(name))
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(description(name))
                        .font(.system(size: 8, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(12)
        .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 20))
    }

    private var companionCard: some View {
        VStack(spacing: 10) {
            Image("Spark")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 230)
                .offset(y: reduceMotion ? 0 : (sparkFloats ? -7 : 5))
                .scaleEffect(reduceMotion ? 1 : (sparkFloats ? 1.015 : 0.99))
                .shadow(color: Color.purple.opacity(0.45), radius: 20, y: 8)
            Text("SPARK")
                .font(.system(size: 20, weight: .black, design: .rounded))
                .foregroundStyle(Color(red: 1, green: 0.88, blue: 0.52))
            Text("Your Heartlight companion")
                .font(.system(.subheadline, design: .rounded).bold())
                .foregroundStyle(.white)
            Text("A curious little guardian who celebrates every restored landmark and every brilliant match.")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.68))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 18)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(LinearGradient(colors: [Color(red: 0.30, green: 0.12, blue: 0.48), Color(red: 0.10, green: 0.06, blue: 0.25)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.yellow.opacity(0.28), lineWidth: 1))
    }

    private var worldsGrid: some View {
        VStack(spacing: 12) {
            worldCard("WorldPreviewEmerald", title: "Emerald Enchantment", subtitle: "Levels 1–10", accent: Color(red: 0.35, green: 0.95, blue: 0.60))
            worldCard("WorldPreviewCrystal", title: "Crystal Aurora", subtitle: "Levels 11–20", accent: Color(red: 0.40, green: 0.85, blue: 1))
            worldCard("WorldPreviewCelestial", title: "Celestial Kingdom", subtitle: "Levels 21–30", accent: Color(red: 1, green: 0.77, blue: 0.42))
        }
    }

    private func worldCard(_ image: String, title: String, subtitle: String, accent: Color) -> some View {
        HStack(spacing: 12) {
            Image(image).resizable().scaledToFill().frame(width: 122, height: 92).clipped().clipShape(RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.system(size: 12, weight: .black, design: .rounded)).foregroundStyle(.white)
                Text(subtitle).font(.system(size: 9, weight: .bold, design: .rounded)).foregroundStyle(accent)
                Text("A distinct living realm").font(.system(size: 8, weight: .medium, design: .rounded)).foregroundStyle(.white.opacity(0.58))
            }
            Spacer()
            Image(systemName: "sparkles").foregroundStyle(accent)
        }
        .padding(9)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(accent.opacity(0.25), lineWidth: 1))
    }

    private func assetTitle(_ raw: String) -> String {
        raw.replacingOccurrences(of: "([a-z])([A-Z])", with: "$1 $2", options: .regularExpression)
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

