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
    @State private var sparkIdlePhase = false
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
    @State private var scene = GameScene(size: CGSize(width: 360, height: 360))

    var body: some View {
        GeometryReader { viewport in
            let compactHeight = viewport.size.height < 760
            let horizontalInset = max(12, min(24, viewport.safeAreaInsets.leading + 8))
            let boardLimit = min(viewport.size.width - horizontalInset * 2,
                                 viewport.size.height * (compactHeight ? 0.46 : 0.54))
            ZStack {
                FantasyBackdrop(realm: activeRealmBackgroundAsset, useGameplayAssets: true)
                ScrollView(.vertical) {
                    VStack(spacing: compactHeight ? 8 : 12) {
                        header
                        levelCard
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
                        onResume: resumeFromGameMenu,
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
            .sheet(isPresented: $showingCampaignMap) {
                CampaignMapView(
                    onSelectLevel: { selectedLevel in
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
                scene.drawBoard()
                isShowingResult = game.status != .playing
                GameAudioManager.shared.startMusic(named: GameAudioManager.shared.trackForCurrentLevel(game.level))
                if launchArguments.contains("--uitesting-first-launch") {
                    tutorialCompleted = false
                    showingTutorial = true
                } else if launchArguments.contains("--uitesting-complete-tutorial") {
                    tutorialCompleted = true
                    showingTutorial = false
                } else if !tutorialCompleted {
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

    private var activeRealmBackgroundAsset: String {
        switch game.level {
        case 1...10: "RealmPreviewEmerald"
        case 11...20: "RealmPreviewCrystal"
        default: "RealmPreviewCelestial"
        }
    }

    private var activeRealmAccent: Color {
        switch game.level {
        case 1...10: Color(red: 0.48, green: 0.96, blue: 0.68)
        case 11...20: Color(red: 0.48, green: 0.84, blue: 1.0)
        default: Color(red: 1.0, green: 0.76, blue: 0.48)
        }
    }

    private var header: some View {
        HStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 13)
                    .fill(LinearGradient(colors: [Color(red: 0.48, green: 0.20, blue: 0.72), Color(red: 0.20, green: 0.12, blue: 0.42)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 38, height: 38)
                RoundedRectangle(cornerRadius: 13)
                    .stroke(LinearGradient(colors: [Color.yellow.opacity(0.85), .white.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
                    .frame(width: 38, height: 38)
                Image("StarCrystal")
                    .resizable()
                    .scaledToFit()
                    .padding(5)
                    .shadow(color: .pink.opacity(0.65), radius: 7)
            }
            GameTitleRibbon()
            Spacer()
            currencyPill(symbol: "heart.fill", value: "\(game.lives)")
            Button { showingShop = true } label: {
                currencyPill(symbol: "circle.hexagongrid.fill", value: "\(game.coins)")
            }
            .buttonStyle(.plain)

            // Constrain the Button itself as well as its label: SwiftUI may
            // otherwise expand a Button to the full ScrollView row proposal.
            .fixedSize(horizontal: true, vertical: true)
            // A fixed control footprint prevents a decorative atlas crop from
            // inheriting the ScrollView row's full-width accessibility bounds.
            .frame(width: 76, height: 38)
            .accessibilityRepresentation {
                Button("Coins, \(game.coins)") { showingShop = true }
                    .accessibilityIdentifier("currency.coins")
            }
            GameMenuOpenButton(action: presentGameMenu)
        }
    }

    private func currencyPill(symbol: String, value: String) -> some View {
        HStack(spacing: 5) {
            Image(symbol == "heart.fill" ? "HeartCurrency" : "CoinCurrency")
                .resizable()
                .scaledToFit()
                .frame(width: 18, height: 18)
            Text(value)
                .font(.system(size: 11, weight: .black, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        // Keep the label at its intrinsic size before drawing the atlas skin.
        // Without this, the sprite's GeometryReader receives the ScrollView's
        // unbounded proposal and expands the Button's accessibility frame over
        // neighbouring header controls.
        .fixedSize(horizontal: true, vertical: true)
        .contentShape(Capsule())
        .background {
            // Draw only the 256×128 currency sprite into a bounded canvas.
            // GameUIAtlasSprite uses an oversized image inside GeometryReader;
            // inside a Button label that oversized child can leak into the AX
            // frame even when visually clipped. Canvas keeps this decoration
            // inside the 64×32 pill without changing the approved atlas art.
            Canvas { context, size in
                let scale = size.width / 256
                let atlas = context.resolve(Image("GameUIAssetAtlas"))
                context.draw(
                    atlas,
                    in: CGRect(x: 0, y: -2780 * scale,
                               width: 2048 * scale, height: 4096 * scale)
                )
            }
            .frame(width: 64, height: 32)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }

    private var levelCard: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                Image("Spark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 42, height: 42)
                    .offset(y: reduceMotion ? 0 : (sparkIdlePhase ? -3 : 3))
                    .scaleEffect(reduceMotion ? 1 : (sparkIdlePhase ? 1.025 : 0.985))
                    .shadow(color: Color.purple.opacity(0.42), radius: 9, y: 3)
                    .accessibilityLabel("Spark, your Heartlight companion")
                VStack(alignment: .leading, spacing: 2) {
                    Text(game.regionTitle).font(.system(size: 9, weight: .heavy, design: .rounded)).tracking(1.2).foregroundStyle(activeRealmAccent).lineLimit(1).minimumScaleFactor(0.78)
                    Text("Level \(game.level) · \(game.levelTitle)").font(.system(.title3, design: .rounded).bold()).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.72)
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 2) {
                    Text("MOVES")
                        .lineLimit(1).font(.system(size: 9, weight: .heavy, design: .rounded)).tracking(1.5).foregroundStyle(.white.opacity(0.6))
                    Text("\(game.moves)").font(.system(size: 25, weight: .black, design: .rounded)).foregroundStyle(.white)
                }
            }
            HStack(spacing: 10) {
                Image(systemName: "star.fill").foregroundStyle(Color(red: 1, green: 0.79, blue: 0.26))
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.black.opacity(0.32))
                        Capsule().fill(LinearGradient(colors: [activeRealmAccent, Color(red: 1, green: 0.82, blue: 0.48)], startPoint: .leading, endPoint: .trailing)).frame(width: geo.size.width * game.progress)
                    }
                }.frame(height: 10)
                Text("\(game.score)").font(.system(.caption, design: .rounded).bold()).monospacedDigit().foregroundStyle(.white)
            }
            HStack(spacing: 7) {
                Image(systemName: "sparkle")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(Color(red: 1, green: 0.82, blue: 0.43))
                Text(game.objectiveSummary)
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.82))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                Text("SPARK'S QUEST")
                    .font(.system(size: 7, weight: .black, design: .rounded))
                    .tracking(0.5)
                    .foregroundStyle(activeRealmAccent.opacity(0.92))
            }
        }
        .padding(14)
        .background(LinearGradient(colors: [Color(red: 0.34, green: 0.20, blue: 0.54), Color(red: 0.12, green: 0.09, blue: 0.31)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(LinearGradient(colors: [activeRealmAccent.opacity(0.65), Color.yellow.opacity(0.28), .white.opacity(0.08)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
        .shadow(color: activeRealmAccent.opacity(0.16), radius: 16, y: 7)
    }

    private var exposesVoiceOverControls: Bool {
        voiceOverEnabled || ProcessInfo.processInfo.arguments.contains("--uitesting-voiceover")
    }

    private var board: some View {
        GeometryReader { geo in
            ZStack {
                SpriteView(scene: scene, options: [.ignoresSiblingOrder])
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
            .overlay(RoundedRectangle(cornerRadius: 25).stroke(.white.opacity(0.2), lineWidth: 1))
            .shadow(color: .black.opacity(0.28), radius: 16, y: 8)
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
        HStack(spacing: 9) {
            ForEach(Booster.allCases) { booster in
                Button {
                    if booster == .hammer { game.select(.hammer) }
                    else { game.select(booster); scene.drawBoard() }
                } label: {
                    VStack(spacing: 5) {
                        Image(booster == .hammer ? "MagicHammer" : (booster == .prism ? "PrismaticSurge" : "ShuffleSwirl"))
                            .resizable()
                            .scaledToFit()
                            .padding(7)
                            .shadow(color: .purple.opacity(0.38), radius: 6, y: 2)
                            .frame(width: 48, height: 48)
                            .background {
                                GameBoosterButtonSurface(selected: booster == game.selectedBooster)
                                    .accessibilityHidden(true)
                                    .allowsHitTesting(false)
                            }
                        Text(booster.title).font(.system(size: 10, weight: .bold, design: .rounded)).foregroundStyle(.white)
                        Text("\(booster.cost) coins").font(.system(size: 8, weight: .medium, design: .rounded)).foregroundStyle(.white.opacity(0.55))
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityRepresentation {
                    Button {
                        if booster == .hammer { game.select(.hammer) }
                        else { game.select(booster); scene.drawBoard() }
                    } label: {
                        Text("\(booster.title) booster")
                    }
                    .accessibilityValue("\(booster.cost) coins")
                    .accessibilityHint(booster == .hammer ? "Choose a jewel on the board to use the hammer." : "Activate the \(booster.title.lowercased()) booster.")
                    .accessibilityIdentifier("booster.\(booster.rawValue)")
                }
            }
        }
        .padding(10)
        .background { GameBoosterDockSurface() }
        .shadow(color: .purple.opacity(0.24), radius: 12, y: 5)
    }

    private var footer: some View {
        HStack(spacing: 9) {
            Button { showingShop = true } label: {
                HStack(spacing: 7) {
                    Image("RewardChest")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 34, height: 34)
                    Text("TREASURE SHOP")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .tracking(0.55)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background {
                    GamePrimaryActionSurface()
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
                .shadow(color: .orange.opacity(0.32), radius: 8, y: 3)
                .foregroundStyle(.white)
                .contentShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)

            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .clipped()
            .accessibilityLabel("TREASURE SHOP")

            Button { showingCampaignMap = true } label: {
                ZStack {
                    GameFooterButtonSurface(selected: false)
                        .accessibilityHidden(true)
                    Image(activeRealmMapPreviewAsset)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 35, height: 35)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .accessibilityHidden(true)
                }
                .frame(width: 48, height: 48)
                .shadow(color: .cyan.opacity(0.25), radius: 8, y: 3)
                .contentShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .accessibilityRepresentation {
                Button("Open campaign world map") { showingCampaignMap = true }
                    .accessibilityIdentifier("campaign.map.open")
            }

            Button { showingCollection = true } label: {
                ZStack {
                    GameFooterButtonSurface(selected: false)
                        .accessibilityHidden(true)
                    Image("RainbowPrism")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 36, height: 36)
                        .accessibilityHidden(true)
                }
                .frame(width: 48, height: 48)
                .shadow(color: .purple.opacity(0.28), radius: 8, y: 3)
                .contentShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .accessibilityRepresentation {
                Button("Open jewel collection") { showingCollection = true }
                    .accessibilityIdentifier("collection.open")
            }

            Button {
                if let move = game.hint() { scene.showHint(move) }
                else { scene.drawBoard() }
            } label: {
                ZStack {
                    GameFooterButtonSurface(selected: false)
                        .accessibilityHidden(true)
                    Image("StarCrystal")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 36, height: 36)
                        .accessibilityHidden(true)
                }
                .frame(width: 48, height: 48)
                .contentShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .accessibilityRepresentation {
                Button("Show a move hint") {
                    if let move = game.hint() { scene.showHint(move) }
                    else { scene.drawBoard() }
                }
                .accessibilityIdentifier("game.hint")
            }

            Button { game.claimDailyReward() } label: {
                ZStack {
                    GameFooterButtonSurface(selected: game.canClaimDailyReward)
                        .accessibilityHidden(true)
                    Image("RewardChest")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 36, height: 36)
                        .accessibilityHidden(true)
                }
                .frame(width: 48, height: 48)
                .contentShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .accessibilityRepresentation {
                Button("Claim daily reward") { game.claimDailyReward() }
                    .accessibilityIdentifier("daily.reward.claim")
            }
        }
    }

    private var activeRealmMapPreviewAsset: String {
        switch game.level {
        case 1...10: return "RealmPreviewEmerald"
        case 11...20: return "RealmPreviewCrystal"
        default: return "RealmPreviewCelestial"
        }
    }

    private var resultOverlay: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.055, green: 0.025, blue: 0.15).opacity(0.96),
                                    Color(red: 0.12, green: 0.045, blue: 0.25).opacity(0.97)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            VStack(spacing: 14) {
                ZStack {
                    Circle().fill(Color.yellow.opacity(0.12)).frame(width: 92, height: 92)
                    Circle().stroke(Color.yellow.opacity(0.28), lineWidth: 1).frame(width: 92, height: 92)
                    Image(game.status == .won ? "SparkJoyful" : "SparkEncouraging")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 78, height: 78)
                        .shadow(color: .yellow.opacity(0.34), radius: 14)
                        .accessibilityLabel("Spark celebrates your adventure")
                }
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
                    if game.status == .won { game.nextLevel() }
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

    private func presentSettingsFromGameMenu() {
        showingGameMenu = false
        returnsToGameMenuAfterSettings = true
        showingSettings = true
    }

    private func dismissGameSettings() {
        showingSettings = false
        if returnsToGameMenuAfterSettings {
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
        case 1...10: "EmeraldEnchantment"
        case 11...20: "CrystalAurora"
        default: "CelestialKingdom"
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
                        Image("SparkCurious")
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
    private let specials = ["HeartlightWrappedJewel", "PrismaticSurge", "HeartlightOverdrive", "RainbowPrism", "StarCrystal", "MagicBomb", "RocketHorizontal", "RocketVertical"]
    private let blockers = ["IceBlocker", "ChainLock", "MossStone", "HoneyBlock", "ThornVine", "BlossomObjective", "GiftChest"]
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
            HStack(spacing: 12) {
                expressionBadge("SparkJoyful", "Joyful")
                expressionBadge("SparkHeartEyes", "Heart-eyes")
                expressionBadge("SparkSleepy", "Sleepy")
                expressionBadge("SparkCurious", "Curious")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(LinearGradient(colors: [Color(red: 0.30, green: 0.12, blue: 0.48), Color(red: 0.10, green: 0.06, blue: 0.25)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.yellow.opacity(0.28), lineWidth: 1))
    }

    private func expressionBadge(_ asset: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Image(asset).resizable().scaledToFit().frame(width: 52, height: 52)
                .shadow(color: .pink.opacity(0.28), radius: 5, y: 2)
            Text(label).font(.system(size: 8, weight: .bold, design: .rounded)).foregroundStyle(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var worldsGrid: some View {
        VStack(spacing: 12) {
            worldCard("RealmPreviewEmerald", title: "Emerald Enchantment", subtitle: "Levels 1–10", accent: Color(red: 0.35, green: 0.95, blue: 0.60))
            worldCard("RealmPreviewCrystal", title: "Crystal Aurora", subtitle: "Levels 11–20", accent: Color(red: 0.40, green: 0.85, blue: 1))
            worldCard("RealmPreviewCelestial", title: "Celestial Kingdom", subtitle: "Levels 21–30", accent: Color(red: 1, green: 0.77, blue: 0.42))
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

struct FantasyBackdrop: View {
    let realm: String
    var useGameplayAssets: Bool = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var parallaxPhase = false

    private var realmPrefix: String {
        let prefix: String
        if realm.localizedCaseInsensitiveContains("Crystal") { prefix = "Crystal" }
        else if realm.localizedCaseInsensitiveContains("Celestial") { prefix = "Celestial" }
        else { prefix = "Emerald" }
        return useGameplayAssets ? "Gameplay" + prefix : prefix
    }

    private var isUITesting: Bool {
        ProcessInfo.processInfo.arguments.contains("--uitesting")
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.025, green: 0.035, blue: 0.13),
                        Color(red: 0.11, green: 0.045, blue: 0.23),
                        Color(red: 0.045, green: 0.08, blue: 0.17)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                // Realms are built as separate planes so the game world reads as
                // a place, not a low-opacity wallpaper behind a purple wash.
                Image("\(realmPrefix)Far")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .opacity(0.96)
                    .offset(x: reduceMotion || isUITesting ? 0 : (parallaxPhase ? -5 : 5),
                            y: reduceMotion || isUITesting ? 0 : (parallaxPhase ? -3 : 3))
                    .accessibilityHidden(true)

                Image("\(realmPrefix)Mid")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .opacity(0.88)
                    .offset(x: reduceMotion || isUITesting ? 0 : (parallaxPhase ? 7 : -7),
                            y: reduceMotion || isUITesting ? 0 : (parallaxPhase ? 3 : -3))
                    .accessibilityHidden(true)

                Image("\(realmPrefix)Foreground")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .opacity(0.84)
                    .offset(x: reduceMotion || isUITesting ? 0 : (parallaxPhase ? -9 : 9),
                            y: reduceMotion || isUITesting ? 0 : (parallaxPhase ? 5 : -5))
                    .accessibilityHidden(true)

                Image("\(realmPrefix)Atmosphere")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .blendMode(.screen)
                    .opacity(0.70)
                    .accessibilityHidden(true)

                // A gentle lower-edge shade protects HUD text without burying
                // the realm artwork in a full-screen dark overlay.
                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.03), location: 0),
                        .init(color: .clear, location: 0.42),
                        .init(color: Color(red: 0.045, green: 0.025, blue: 0.15).opacity(0.36), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .accessibilityHidden(true)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
            .ignoresSafeArea()
        }
        .onAppear {
            // Continuous ambience is part of the shipped presentation, but
            // XCTest needs a quiescent scene to synthesize reliable taps.
            guard !reduceMotion && !isUITesting else { return }
            withAnimation(.easeInOut(duration: 18).repeatForever(autoreverses: true)) {
                parallaxPhase = true
            }
        }
    }
}

struct ShopView: View {
    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var game: GameSession
    @EnvironmentObject private var consentManager: ConsentManager
    @Environment(\.dismiss) private var dismiss
    @StateObject private var rewardedAds = RewardedAdAdapter()
    private let coinPacks: [(String, String, String, Int)] = [
        ("Pocket of Stardust", "A little sparkle for your journey", "coins.small", 500),
        ("Chest of Crystals", "For the bold jewel keeper", "coins.medium", 1400),
        ("Royal Treasure Vault", "The grandest stash of all", "coins.large", 3500)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                FantasyBackdrop(realm: game.level <= 10 ? "EmeraldEnchantment" : (game.level <= 20 ? "CrystalAurora" : "CelestialKingdom"))
                VStack(spacing: 0) {
                    HStack {
                        Text("TREASURE SHOP")
                            .font(.system(size: 16, weight: .black, design: .rounded))
                            .tracking(1.4)
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.5), radius: 3, y: 2)
                        Spacer()
                        AssetCloseButton(label: "Done", identifier: "shop.done") { dismiss() }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    ScrollView {
                    VStack(spacing: 16) {
                        premiumCard
                        VStack(alignment: .leading, spacing: 10) {
                            Text("COIN TREASURES").font(.system(size: 11, weight: .black, design: .rounded)).tracking(2).foregroundStyle(.white.opacity(0.65))
                            ForEach(coinPacks.indices, id: \.self) { index in
                                let pack = coinPacks[index]
                                let product = store.products.first { $0.id.hasSuffix(pack.2) }
                                HStack(spacing: 12) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 15)
                                            .fill(LinearGradient(
                                                colors: [Color(red: 0.36, green: 0.20, blue: 0.58),
                                                         Color(red: 0.12, green: 0.08, blue: 0.30)],
                                                startPoint: .topLeading, endPoint: .bottomTrailing
                                            ))
                                        RoundedRectangle(cornerRadius: 15)
                                            .stroke(Color(red: 1, green: 0.83, blue: 0.43).opacity(0.64), lineWidth: 1)
                                        Image(index == 0 ? "CoinCurrency" : (index == 1 ? "RewardChest" : "StarCrystal"))
                                            .resizable()
                                            .scaledToFit()
                                            .padding(5)
                                            .shadow(color: .yellow.opacity(0.34), radius: 7, y: 2)
                                    }
                                    .frame(width: 58, height: 58)

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(pack.0)
                                            .font(.system(.headline, design: .rounded).bold())
                                            .foregroundStyle(.white)
                                        Text(pack.1)
                                            .font(.caption)
                                            .foregroundStyle(.white.opacity(0.64))
                                        HStack(spacing: 4) {
                                            Image("CoinCurrency")
                                                .resizable()
                                                .scaledToFit()
                                                .frame(width: 13, height: 13)
                                            Text("\(pack.3) COINS")
                                                .font(.system(size: 10, weight: .black, design: .rounded))
                                                .foregroundStyle(Color(red: 1, green: 0.84, blue: 0.48))
                                        }
                                    }
                                    Spacer(minLength: 4)
                                    Button {
                                        if let product { Task { await store.purchase(product) } }
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image("CoinCurrency")
                                                .resizable()
                                                .scaledToFit()
                                                .frame(width: 16, height: 16)
                                            Text(product?.displayPrice ?? "Unavailable")
                                                .font(.system(size: 11, weight: .black, design: .rounded))
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.78)
                                        }
                                        .padding(.horizontal, 11)
                                        .frame(minHeight: 42)
                                        .background(LinearGradient(
                                            colors: [Color(red: 0.83, green: 1, blue: 0.56),
                                                     Color(red: 0.24, green: 0.83, blue: 0.36)],
                                            startPoint: .top, endPoint: .bottom
                                        ), in: RoundedRectangle(cornerRadius: 13))
                                        .overlay(RoundedRectangle(cornerRadius: 13)
                                            .stroke(Color(red: 1, green: 0.97, blue: 0.72), lineWidth: 1.2))
                                        .shadow(color: .green.opacity(0.22), radius: 7, y: 3)
                                        .foregroundStyle(Color(red: 0.08, green: 0.22, blue: 0.12))
                                    }
                                    .disabled(product == nil)
                                    .accessibilityLabel("Buy \(pack.0), \(product?.displayPrice ?? "Unavailable")")
                                }
                                .padding(12)
                                .background(LinearGradient(
                                    colors: [Color(red: 0.22, green: 0.13, blue: 0.40),
                                             Color(red: 0.09, green: 0.07, blue: 0.23)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing
                                ), in: RoundedRectangle(cornerRadius: 18))
                                .overlay(RoundedRectangle(cornerRadius: 18)
                                    .stroke(Color(red: 1, green: 0.82, blue: 0.42).opacity(0.20), lineWidth: 1))
                            }
                        }
                        lifeRefillCard
                        VStack(spacing: 5) {
                            Button { rewardedAds.showRewardedAd { Task { @MainActor in game.grantRewardedLife() } } } label: {
                                HStack(spacing: 10) {
                                    Image("RewardChest")
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 28, height: 28)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("WATCH & EARN")
                                            .font(.system(size: 10, weight: .black, design: .rounded))
                                            .tracking(0.8)
                                        Text("1 extra life")
                                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                                            .foregroundStyle(.white.opacity(0.66))
                                    }
                                    Spacer()
                                    Image("HeartCurrency")
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 24, height: 24)
                                }
                                .padding(.horizontal, 14)
                                .frame(maxWidth: .infinity, minHeight: 54)
                                .background(LinearGradient(
                                    colors: [Color(red: 0.34, green: 0.18, blue: 0.55),
                                             Color(red: 0.13, green: 0.09, blue: 0.31)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing
                                ), in: RoundedRectangle(cornerRadius: 15))
                                .overlay(RoundedRectangle(cornerRadius: 15)
                                    .stroke(Color(red: 1, green: 0.82, blue: 0.42).opacity(0.26), lineWidth: 1))
                                .foregroundStyle(.white)
                            }
                            .disabled(!rewardedAds.isReady())
                            .accessibilityIdentifier("shop.rewardedLife")
                            Text("Development uses Google test ads. Replace test IDs before release.").font(.caption2).foregroundStyle(.white.opacity(0.5))
                        }
                        Button("Restore purchases") { Task { await store.restore() } }.font(.footnote.bold()).foregroundStyle(.white.opacity(0.8))
                        Text("Purchases are processed securely by Apple. Prices and availability are supplied by the App Store.").font(.caption2).foregroundStyle(.white.opacity(0.45)).multilineTextAlignment(.center)
                    }.padding(18)
                    }
                }
            }
            .task { await store.loadProducts() }
            .onChange(of: consentManager.canRequestAds, initial: true) { _, canRequestAds in
                guard canRequestAds else { return }
                Task { await rewardedAds.startIfConsentAllowsAds() }
            }
            .alert("Shop", isPresented: Binding(get: { store.message != nil }, set: { if !$0 { store.message = nil } })) {
                Button("OK") { store.message = nil }
            } message: { Text(store.message ?? "") }
        }.accessibilityElement(children: .contain).accessibilityIdentifier("shop.sheet").preferredColorScheme(.dark)
    }

    private var lifeRefillCard: some View {
        let product = store.products.first { $0.id.hasSuffix("lives.pack") }
        return HStack(spacing: 12) {
            Image("HeartCurrency")
                .resizable()
                .scaledToFit()
                .padding(5)
                .frame(width: 52, height: 52)
                .background(LinearGradient(
                    colors: [Color(red: 0.40, green: 0.15, blue: 0.40),
                             Color(red: 0.14, green: 0.07, blue: 0.26)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ), in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.pink.opacity(0.46), lineWidth: 1))
            VStack(alignment: .leading, spacing: 3) {
                Text("Life Elixir").font(.headline).foregroundStyle(.white)
                Text("Restore up to five lives").font(.caption).foregroundStyle(.white.opacity(0.65))
            }
            Spacer(minLength: 4)
            Button {
                if let product { Task { await store.purchase(product) } }
            } label: {
                HStack(spacing: 4) {
                    Image("HeartCurrency").resizable().scaledToFit().frame(width: 15, height: 15)
                    Text(product?.displayPrice ?? "Unavailable")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .padding(.horizontal, 10)
                .frame(minHeight: 42)
                .background(LinearGradient(
                    colors: [Color(red: 1, green: 0.57, blue: 0.77),
                             Color(red: 0.83, green: 0.19, blue: 0.50)],
                    startPoint: .top, endPoint: .bottom
                ), in: RoundedRectangle(cornerRadius: 13))
                .overlay(RoundedRectangle(cornerRadius: 13).stroke(.white.opacity(0.65), lineWidth: 1))
                .foregroundStyle(.white)
            }
            .disabled(product == nil)
            .accessibilityLabel("Buy Life Elixir, \(product?.displayPrice ?? "Unavailable")")
        }.padding(12).background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
    }

    private var premiumCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack { Label("ROYAL PASS", systemImage: "crown.fill").font(.system(size: 11, weight: .black, design: .rounded)).tracking(1).foregroundStyle(Color.yellow); Spacer(); Text("PREMIUM").font(.system(size: 9, weight: .black)).padding(6).background(Color.yellow.opacity(0.2), in: Capsule()).foregroundStyle(.yellow) }
            Text("A more magical adventure").font(.system(.title2, design: .rounded).bold()).foregroundStyle(.white)
            Text("A higher life cap, daily treasure bonuses and a little extra sparkle.").font(.caption).foregroundStyle(.white.opacity(0.7))
            ForEach(store.products.filter { $0.id.contains("premium") }) { product in
                Button { Task { await store.purchase(product) } } label: {
                    HStack { Text(product.displayName.isEmpty ? "Royal Pass" : product.displayName); Spacer(); Text(product.displayPrice) }
                        .font(.system(.subheadline, design: .rounded).bold()).padding(12).background(Color.purple.opacity(0.65), in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(.white)
                }
            }
            if store.isPremium { Label("Royal Pass active", systemImage: "checkmark.seal.fill").foregroundStyle(.green) }
        }.padding(16).background(LinearGradient(colors: [Color(red: 0.39, green: 0.22, blue: 0.66), Color(red: 0.17, green: 0.14, blue: 0.4)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.2), lineWidth: 1))
    }
}
