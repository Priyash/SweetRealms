import SwiftUI
import GameCore

private struct RealmLandmarkMilestone: Identifiable {
    let level: Int
    let title: String
    let symbol: String
    let shortTitle: String
    var id: Int { level }
}

struct CampaignMapView: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var activeDockSheet: AtlasDockDestination?
    let onSelectLevel: (Int) -> Void
    var onOpenShop: () -> Void = {}
    var onOpenCollection: () -> Void = {}

    private var currentLevel: LevelDefinition {
        LevelDesign.definition(for: game.level)
    }

    private let chapters: [(title: String, subtitle: String, tint: Color, deep: Color)] = [
        ("EMERALD ENCHANTMENT", "Restore the heart of the enchanted forest", Color(red: 0.41, green: 0.93, blue: 0.48), Color(red: 0.035, green: 0.29, blue: 0.20)),
        ("CRYSTAL AURORA", "Follow the light across floating crystal islands", Color(red: 0.31, green: 0.78, blue: 1.0), Color(red: 0.10, green: 0.17, blue: 0.43)),
        ("CELESTIAL KINGDOM", "Rise through the clouds to the celestial crown", Color(red: 1.0, green: 0.72, blue: 0.35), Color(red: 0.30, green: 0.12, blue: 0.38))
    ]

    var body: some View {
        ZStack {
            RealmAtlasBackdrop()
            VStack(spacing: 10) {
                mapHeader
                mapIdentityPanel
                realmLegend

                ScrollViewReader { proxy in
                    ScrollView(.vertical) {
                        VStack(spacing: 0) {
                            // Later realms sit above earlier realms; level 1 starts
                            // at the bottom and players climb upward through the map.
                            ForEach(Array(chapters.indices.reversed()), id: \.self) { chapterIndex in
                                let chapter = chapters[chapterIndex]
                                let start = chapterIndex * 10
                                let levels = Array(LevelDesign.campaign[start..<(start + 10)])
                                RealmTrailSection(
                                    chapterNumber: chapterIndex + 1,
                                    title: chapter.title,
                                    subtitle: chapter.subtitle,
                                    tint: chapter.tint,
                                    deepTint: chapter.deep,
                                    startLevel: start + 1,
                                    levels: levels,
                                    highestUnlockedLevel: game.highestUnlockedLevel,
                                    currentLevel: game.level,
                                    levelStars: game.levelStars,
                                    restoredLevel: game.completedCampaignLevels,
                                    onSelect: onSelectLevel
                                )

                                if chapterIndex > 0 {
                                    let previousChapter = chapters[chapterIndex - 1]
                                    RealmTransitionGate(
                                        destinationChapter: chapterIndex + 1,
                                        destinationTitle: chapter.title,
                                        prerequisiteLevel: start,
                                        isUnlocked: game.highestUnlockedLevel >= start + 1,
                                        fromTint: previousChapter.tint,
                                        toTint: chapter.tint
                                    )
                                    .padding(.horizontal, 4)
                                }
                            }

                            HStack(spacing: 8) {
                                Image(systemName: "sparkles")
                                    .foregroundStyle(Color(red: 1, green: 0.82, blue: 0.42))
                                Text("30 LEVELS  ·  3 REALMS  ·  ONE ENCHANTED JOURNEY")
                                    .font(.system(size: 9, weight: .black, design: .rounded))
                                    .tracking(1)
                                    .foregroundStyle(.white.opacity(0.62))
                            }
                            .padding(.vertical, 20)
                        }
                        .padding(.top, 6)
                        .padding(.bottom, 24)
                    }
                    .coordinateSpace(name: "campaignAtlasScroll")
                    .scrollIndicators(.hidden)
                    .accessibilityIdentifier("campaign.map.scroll")
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        AtlasBottomDock(
                            onShop: onOpenShop,
                            onPowerUps: { activeDockSheet = .powerUps },
                            onMap: {
                                let target = "campaign.level.\(min(game.level, 30))"
                                let anchor: UnitPoint = game.level <= 2 ? .bottom : .center
                                if reduceMotion {
                                    proxy.scrollTo(target, anchor: anchor)
                                } else {
                                    withAnimation(.easeInOut(duration: 0.38)) {
                                        proxy.scrollTo(target, anchor: anchor)
                                    }
                                }
                            },
                            onQuests: { activeDockSheet = .quests },
                            onCollection: onOpenCollection
                        )
                        .padding(.horizontal, 8)
                        .padding(.top, 5)
                        .padding(.bottom, 3)
                    }
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                            let target = "campaign.level.\(min(game.level, 30))"
                            if game.level <= 2 {
                                proxy.scrollTo(target, anchor: .bottom)
                            } else if reduceMotion {
                                proxy.scrollTo(target, anchor: .center)
                            } else {
                                withAnimation(.easeInOut(duration: 0.45)) {
                                    proxy.scrollTo(target, anchor: .center)
                                }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .sheet(item: $activeDockSheet) { destination in
            AtlasDockInfoSheet(destination: destination)
                .environmentObject(game)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .preferredColorScheme(.dark)
        .accessibilityIdentifier("campaign.map")
        .onAppear {
            GameAudioManager.shared.startAmbience(named: "atlas_ambience")
        }
        .onDisappear {
            GameAudioManager.shared.startMusic(named: GameAudioManager.shared.trackForCurrentLevel(game.level))
        }
    }

    private var mapHeader: some View {
        VStack(spacing: 12) {
            HStack {
                AssetCloseButton(label: "Close world map", identifier: "campaign.map.close") {
                    dismiss()
                }
                .buttonStyle(AtlasPressButtonStyle())

                Spacer()

                VStack(spacing: 2) {
                    Text("THE REALM ATLAS")
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .tracking(2.1)
                        .foregroundStyle(.white)
                        .accessibilityIdentifier("campaign.map.title")
                    Text("YOUR ENCHANTED JOURNEY")
                        .font(.system(size: 8, weight: .bold, design: .rounded))
                        .tracking(1.8)
                        .foregroundStyle(.white.opacity(0.48))
                }

                Spacer()

                Image("AtlasMapIcon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 38, height: 38)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text("CAMPAIGN DISCOVERY")
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(.white.opacity(0.56))
                    Spacer()
                    Text("\(min(game.highestUnlockedLevel, 30)) / 30 UNLOCKED  ·  \(game.totalCampaignStars) / 90 STARS")
                        .font(.system(size: 8, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color(red: 1, green: 0.84, blue: 0.48))
                }
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.10))
                        Capsule()
                            .fill(LinearGradient(
                                colors: [Color(red: 0.34, green: 0.96, blue: 0.72),
                                         Color(red: 0.48, green: 0.83, blue: 1),
                                         Color(red: 1, green: 0.62, blue: 0.37)],
                                startPoint: .leading,
                                endPoint: .trailing
                            ))
                            .frame(width: proxy.size.width * min(1, Double(game.highestUnlockedLevel) / 30.0))
                            .shadow(color: Color.cyan.opacity(0.35), radius: 7)
                    }
                }
                .frame(height: 7)
            }
            .padding(14)
            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.10), lineWidth: 1))

            Button {
                onSelectLevel(game.level)
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 13)
                            .fill(LinearGradient(
                                colors: [Color(red: 1, green: 0.82, blue: 0.42).opacity(0.30),
                                         Color(red: 0.43, green: 0.25, blue: 0.68).opacity(0.32)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                        Image(systemName: "sparkles")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(Color(red: 1, green: 0.86, blue: 0.54))
                            .shadow(color: .yellow.opacity(0.42), radius: 7)
                    }
                    .frame(width: 46, height: 46)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("YOUR NEXT ADVENTURE")
                            .font(.system(size: 8, weight: .black, design: .rounded))
                            .tracking(1.2)
                            .foregroundStyle(Color(red: 1, green: 0.84, blue: 0.48))
                        Text("LEVEL \(game.level)  ·  \(game.levelTitle)")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text("Continue restoring the realm")
                            .font(.system(size: 9, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.58))
                    }

                    Spacer(minLength: 4)

                    HStack(spacing: 5) {
                        Text("PLAY")
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .tracking(0.8)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 10, weight: .black))
                    }
                    .foregroundStyle(Color(red: 0.16, green: 0.12, blue: 0.25))
                    .padding(.horizontal, 13)
                    .padding(.vertical, 10)
                    .background {
                        Image("PlayButton")
                            .resizable()
                            .scaledToFill()
                    }
                    .frame(width: 96, height: 38)
                    .shadow(color: .green.opacity(0.30), radius: 8, y: 3)
                }
                .padding(11)
                .background(
                    LinearGradient(colors: [.white.opacity(0.10), .white.opacity(0.045)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 18)
                )
                .overlay(RoundedRectangle(cornerRadius: 18)
                    .stroke(Color(red: 1, green: 0.82, blue: 0.42).opacity(0.30), lineWidth: 1))
            }
            .buttonStyle(AtlasPressButtonStyle())
            .accessibilityLabel("Level \(game.level) — Play \(game.levelTitle)")
            .accessibilityIdentifier("campaign.map.playCurrent")
        }
    }
    private var mapIdentityPanel: some View {
        let level = max(1, min(30, game.level))
        let chapter = (level - 1) / 10
        let details = chapters[chapter]
        let restored = min(4, max(0, (game.completedCampaignLevels - chapter * 10) / 2))
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: chapter == 0 ? "leaf.fill" : (chapter == 1 ? "snowflake" : "sun.max.fill"))
                    .font(.system(size: 13, weight: .black))
                    .foregroundStyle(details.tint)
                Text(details.title)
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(.white)
                Spacer()
                Text("ACT \(chapter + 1) · LEVEL \(level)")
                    .font(.system(size: 8, weight: .black, design: .rounded))
                    .foregroundStyle(details.tint)
            }
            Text(details.subtitle)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.62))
            HStack(spacing: 5) {
                ForEach(0..<4, id: \.self) { index in
                    Capsule()
                        .fill(index < restored ? details.tint : .white.opacity(0.12))
                        .frame(height: 5)
                }
                Text("\(restored)/4 LANDMARKS")
                    .font(.system(size: 8, weight: .black, design: .rounded))
                    .foregroundStyle(.white.opacity(0.66))
                    .padding(.leading, 5)
            }
        }
        .padding(14)
        .background(LinearGradient(colors: [details.deep.opacity(0.75), Color.white.opacity(0.055)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(details.tint.opacity(0.28), lineWidth: 1))
    }

    private var realmLegend: some View {
        HStack(spacing: 8) {
            Label("Restored", systemImage: "star.fill")
                .foregroundStyle(Color(red: 1, green: 0.82, blue: 0.42))
            Spacer()
            Label("Current", systemImage: "sparkle")
                .foregroundStyle(Color.cyan)
            Spacer()
            Label("Locked", systemImage: "lock.fill")
                .foregroundStyle(.white.opacity(0.48))
        }
        .font(.system(size: 9, weight: .bold, design: .rounded))
        .padding(.horizontal, 5)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Legend: restored levels, current level, locked levels")
    }

}

private struct RealmTrailSection: View {
    let chapterNumber: Int
    let title: String
    let subtitle: String
    let tint: Color
    let deepTint: Color
    let startLevel: Int
    let levels: [LevelDefinition]
    let highestUnlockedLevel: Int
    let currentLevel: Int
    let levelStars: [Int: Int]
    let restoredLevel: Int
    let onSelect: (Int) -> Void

    private let horizontalTrail: [CGFloat] = [0.50, 0.23, 0.50, 0.77, 0.50, 0.20, 0.42, 0.78, 0.58, 0.31]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var ambientPulse = false
    @State private var routeGlowProgress: CGFloat = 0
    @State private var waterFlowProgress: CGFloat = 0
    @State private var scrollRelativeY: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(tint.opacity(0.15)).frame(width: 42, height: 42)
                    Circle().stroke(tint.opacity(0.50), lineWidth: 1).frame(width: 42, height: 42)
                    Image(systemName: chapterSymbol)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(tint)
                        .shadow(color: tint.opacity(0.7), radius: 8)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("ACT \(chapterNumber)  ·  \(chapterRange)")
                        .font(.system(size: 8, weight: .black, design: .rounded))
                        .tracking(1.4)
                        .foregroundStyle(tint)
                    Text(title)
                        .font(.system(.headline, design: .rounded).bold())
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.56))
                }

                Spacer()

                if isRealmUnlocked {
                    Text("\(unlockedCount)/10")
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .foregroundStyle(tint)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(tint.opacity(0.12), in: Capsule())
                        .accessibilityIdentifier("campaign.realm.\(chapterNumber).progress")
                } else {
                    HStack(spacing: 5) {
                        Image("ChainLock")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 13, height: 13)
                        Text("LOCKED")
                            .font(.system(size: 8, weight: .black, design: .rounded))
                            .tracking(0.6)
                    }
                    .foregroundStyle(.white.opacity(0.82))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.34), in: Capsule())
                    .overlay(Capsule().stroke(tint.opacity(0.28), lineWidth: 1))
                    .accessibilityIdentifier("campaign.realm.\(chapterNumber).status")
                    .accessibilityLabel("\(title), locked. Complete level \(startLevel - 1) to unlock.")
                }
            }

            HStack(spacing: 7) {
                ForEach(landmarkMilestones) { milestone in
                    let restored = milestone.level <= restoredLevel
                    VStack(spacing: 3) {
                        Image(systemName: milestone.symbol)
                            .font(.system(size: 11, weight: .black))
                            .foregroundStyle(restored ? Color(red: 1, green: 0.80, blue: 0.34) : .white.opacity(0.25))
                            .frame(width: 28, height: 24)
                            .background(restored ? tint.opacity(0.20) : .white.opacity(0.045),
                                        in: RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8)
                                .stroke(restored ? tint.opacity(0.48) : .white.opacity(0.08), lineWidth: 1))
                        Text(milestone.shortTitle)
                            .font(.system(size: 7, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(restored ? 0.82 : 0.32))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Level \(milestone.level), \(milestone.title), \(restored ? "restored" : "not yet restored")")
                }
                Text("\(restoredCount)/4 LANDMARKS RESTORED")
                    .font(.system(size: 8, weight: .black, design: .rounded))
                    .foregroundStyle(tint)
                    .monospacedDigit()
                    .accessibilityIdentifier("campaign.restoration.chapter.\(chapterNumber)")
            }

            if let nextLandmark = landmarkMilestones.first(where: { $0.level > restoredLevel }) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle().fill(tint.opacity(0.18))
                        Image(systemName: nextLandmark.symbol)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color(red: 1, green: 0.84, blue: 0.48))
                            .shadow(color: Color.yellow.opacity(0.55), radius: 7)
                    }
                    .frame(width: 34, height: 34)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("NEXT DISCOVERY  ·  LEVEL \(nextLandmark.level)")
                            .font(.system(size: 8, weight: .black, design: .rounded))
                            .tracking(1.0)
                            .foregroundStyle(tint)
                        Text(nextLandmark.title)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.92))
                    }
                    Spacer(minLength: 2)
                    Image(systemName: "sparkle")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color(red: 1, green: 0.84, blue: 0.48).opacity(0.85))
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .background(LinearGradient(colors: [tint.opacity(0.13), .white.opacity(0.035)],
                                           startPoint: .leading, endPoint: .trailing),
                            in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(tint.opacity(0.20), lineWidth: 1))
                .accessibilityElement(children: .combine)
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(Color(red: 1, green: 0.84, blue: 0.48))
                    Text("REALM FULLY RESTORED")
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .tracking(1)
                        .foregroundStyle(.white.opacity(0.9))
                }
                .frame(maxWidth: .infinity)
                .padding(9)
                .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 14))
            }

            GeometryReader { geometry in
                let height = CGFloat(levels.count) * 82 + 56
                let restorationGlow = Double(restoredCount) / 4.0
                // Keep the approved four-plane parallax rates, but cap travel so
                // distant off-screen chapters never pull artwork out of its frame.
                let farParallaxOffset = boundedParallaxOffset(factor: 0.14, maximum: 18)
                let midParallaxOffset = boundedParallaxOffset(factor: 0.30, maximum: 34)
                let foregroundParallaxOffset = boundedParallaxOffset(factor: 0.46, maximum: 50)
                let atmosphereParallaxOffset = boundedParallaxOffset(factor: 0.58, maximum: 60)
                let restorationParallaxOffset = boundedParallaxOffset(factor: 0.28, maximum: 24)
                let ambientGlowColor = chapterNumber == 1
                    ? Color(red: 1, green: 0.78, blue: 0.34)
                    : (chapterNumber == 2
                        ? Color(red: 0.50, green: 0.90, blue: 1.0)
                        : Color(red: 1, green: 0.72, blue: 0.48))
                let ambientGlowPoints: [(CGFloat, CGFloat)] = chapterNumber == 1
                    ? [(0.12, 0.19), (0.88, 0.34), (0.18, 0.70), (0.82, 0.80)]
                    : (chapterNumber == 2
                        ? [(0.18, 0.22), (0.82, 0.43), (0.28, 0.72), (0.76, 0.84)]
                        : [(0.22, 0.18), (0.78, 0.30), (0.16, 0.67), (0.84, 0.78)])
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(LinearGradient(
                            colors: [deepTint.opacity(0.78), Color(red: 0.09, green: 0.08, blue: 0.22).opacity(0.94)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))

                    Image(realmFarAsset)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: height, alignment: chapterNumber == 1 ? .leading : .trailing)
                        // A small fixed overscan keeps the panel edges covered as planes drift.
                        .scaleEffect(1.14)
                        .opacity(ambientPulse ? 0.76 : 0.68)
                        .overlay(LinearGradient(
                            colors: [deepTint.opacity(0.12), deepTint.opacity(0.23), deepTint.opacity(0.40)],
                            startPoint: .top, endPoint: .bottom
                        ))
                        .offset(x: reduceMotion ? 0 : (ambientPulse ? 5 : -5),
                                y: reduceMotion ? 0 : farParallaxOffset + (ambientPulse ? -3 : 3))
                        .clipped()
                        .accessibilityHidden(true)

                    Image(realmMidAsset)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: height, alignment: chapterNumber == 1 ? .leading : .trailing)
                        .scaleEffect(1.16)
                        .opacity(ambientPulse ? 0.66 : 0.58)
                        .offset(x: reduceMotion ? 0 : (ambientPulse ? -3 : 3),
                                y: reduceMotion ? 0 : midParallaxOffset + (ambientPulse ? 2 : -2))
                        .clipped()
                        .accessibilityHidden(true)

                    Image(realmForegroundAsset)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: height, alignment: chapterNumber == 1 ? .leading : .trailing)
                        .scaleEffect(1.18)
                        .opacity(ambientPulse ? 0.46 : 0.38)
                        .offset(x: reduceMotion ? 0 : (ambientPulse ? 6 : -6),
                                y: reduceMotion ? 0 : foregroundParallaxOffset + (ambientPulse ? 4 : -4))
                        .clipped()
                        .accessibilityHidden(true)

                    Image(realmAtmosphereAsset)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: height, alignment: chapterNumber == 1 ? .leading : .trailing)
                        .scaleEffect(1.20)
                        .opacity(ambientPulse ? 0.66 : 0.54)
                        .blendMode(.screen)
                        .offset(x: reduceMotion ? 0 : (ambientPulse ? -10 : 10),
                                y: reduceMotion ? 0 : atmosphereParallaxOffset + (ambientPulse ? 7 : -7))
                        .clipped()
                        .accessibilityHidden(true)

                    if restoredCount > 0 {
                        Image(realmRestorationAsset)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geometry.size.width, height: height, alignment: chapterNumber == 1 ? .leading : .trailing)
                            .scaleEffect(1.10)
                            .opacity(min(0.78, 0.18 + Double(restoredCount) * 0.15))
                            .blendMode(.screen)
                            .offset(x: reduceMotion ? 0 : (ambientPulse ? 2 : -2),
                                    y: reduceMotion ? 0 : restorationParallaxOffset)
                            .clipped()
                            .accessibilityHidden(true)
                    }

                    if !isRealmUnlocked {
                        RoundedRectangle(cornerRadius: 24)
                            .fill(Color.black.opacity(0.20))
                            .accessibilityHidden(true)
                            .allowsHitTesting(false)
                    }

                    AtlasWaterfallShimmer(
                        progress: waterFlowProgress,
                        reducedMotion: reduceMotion,
                        realmNumber: chapterNumber
                    )
                        .frame(width: geometry.size.width, height: height)
                        .clipped()
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)

                    AtlasAmbientParticleField(tint: tint, realmNumber: chapterNumber, reducedMotion: reduceMotion)
                        .frame(width: geometry.size.width, height: height)
                        .clipped()

                    // Warm lantern/portal light blooms pulse gently around the scenery.
                    ForEach(0..<ambientGlowPoints.count, id: \.self) { index in
                        Circle()
                            .fill(ambientGlowColor.opacity(ambientPulse ? 0.19 : 0.08))
                            .frame(width: CGFloat(18 + (index % 2) * 8), height: CGFloat(18 + (index % 2) * 8))
                            .blur(radius: 13)
                            .scaleEffect(ambientPulse ? 1.18 : 0.82)
                            .position(
                                x: geometry.size.width * ambientGlowPoints[index].0,
                                y: height * ambientGlowPoints[index].1
                            )
                            .accessibilityHidden(true)
                            .allowsHitTesting(false)
                    }

                    Circle()
                        .fill(tint.opacity(ambientPulse ? 0.16 : 0.08))
                        .frame(width: 205, height: 205)
                        .blur(radius: 38)
                        .offset(x: geometry.size.width * (ambientPulse ? 0.42 : 0.35),
                                y: height * (ambientPulse ? 0.47 : 0.53))
                    Circle()
                        .fill(Color(red: 1, green: 0.62, blue: 0.90).opacity(ambientPulse ? 0.075 : 0.035))
                        .frame(width: 148, height: 148)
                        .blur(radius: 34)
                        .offset(x: geometry.size.width * (ambientPulse ? 0.12 : 0.18),
                                y: height * (ambientPulse ? 0.76 : 0.70))

                    Canvas { context, size in
                        // Layer small realm landmarks behind the route so each act
                        // reads as a place to explore, not a list of buttons.
                        for landmark in 0..<5 {
                            let baseCenterX = CGFloat((landmark * 83 + chapterNumber * 41 + 28) % max(1, Int(size.width)))
                            let depth = CGFloat((landmark % 3) + 1)
                            let centerX = baseCenterX + (reduceMotion ? 0 : (ambientPulse ? 1 : -1) * depth * 2.2)
                            let baseY = CGFloat(116 + landmark * 152)
                            let width = CGFloat(34 + (landmark % 3) * 9)
                            let height = CGFloat(42 + (landmark % 2) * 22)
                            var shape = Path()

                            switch chapterNumber {
                            case 1:
                                // Layered evergreen canopy.
                                shape.move(to: CGPoint(x: centerX, y: baseY - height))
                                shape.addLine(to: CGPoint(x: centerX - width * 0.72, y: baseY - height * 0.42))
                                shape.addLine(to: CGPoint(x: centerX - width * 0.30, y: baseY - height * 0.42))
                                shape.addLine(to: CGPoint(x: centerX - width, y: baseY))
                                shape.addLine(to: CGPoint(x: centerX + width, y: baseY))
                                shape.addLine(to: CGPoint(x: centerX + width * 0.30, y: baseY - height * 0.42))
                                shape.addLine(to: CGPoint(x: centerX + width * 0.72, y: baseY - height * 0.42))
                                shape.closeSubpath()
                            case 2:
                                // Floating crystal island silhouettes.
                                shape.move(to: CGPoint(x: centerX - width, y: baseY))
                                shape.addLine(to: CGPoint(x: centerX - width * 0.18, y: baseY - height))
                                shape.addLine(to: CGPoint(x: centerX + width * 0.12, y: baseY - height * 0.56))
                                shape.addLine(to: CGPoint(x: centerX + width * 0.45, y: baseY - height * 0.82))
                                shape.addLine(to: CGPoint(x: centerX + width, y: baseY))
                                shape.closeSubpath()
                            default:
                                // Celestial palace towers rising above the cloud realm.
                                shape.addRoundedRect(in: CGRect(x: centerX - width, y: baseY - height * 0.72,
                                                                width: width * 2, height: height * 0.72),
                                                     cornerSize: CGSize(width: 4, height: 4))
                                shape.addRect(CGRect(x: centerX - width * 0.92, y: baseY - height,
                                                     width: width * 0.36, height: height * 0.34))
                                shape.addRect(CGRect(x: centerX + width * 0.56, y: baseY - height,
                                                     width: width * 0.36, height: height * 0.34))
                            }

                            context.fill(shape, with: .color(tint.opacity(0.075 + restorationGlow * 0.045)))
                            context.stroke(shape, with: .color(tint.opacity(0.16 + restorationGlow * 0.10)),
                                           style: StrokeStyle(lineWidth: 1.2, lineJoin: .round))
                        }

                        let points = levels.indices.map { index in
                            CGPoint(x: size.width * horizontalTrail[index],
                                     y: size.height - 38 - CGFloat(index) * 82)
                        }
                        var trail = Path()
                        if let first = points.first {
                            trail.move(to: first)
                            for index in 1..<points.count {
                                let previous = points[index - 1]
                                let next = points[index]
                                let midpoint = CGPoint(x: (previous.x + next.x) / 2,
                                                       y: (previous.y + next.y) / 2)
                                trail.addQuadCurve(to: next,
                                                   control: CGPoint(x: midpoint.x + (index.isMultiple(of: 2) ? 14 : -14),
                                                                    y: midpoint.y))
                            }
                        }
                        // A luminous river/aurora ribbon gives each act a distinct
                        // landscape layer beneath the route, without competing with nodes.
                        var realmRibbon = Path()
                        realmRibbon.move(to: CGPoint(x: size.width * 0.08, y: 12))
                        realmRibbon.addCurve(
                            to: CGPoint(x: size.width * 0.91, y: size.height - 8),
                            control1: CGPoint(x: size.width * (chapterNumber == 2 ? 0.92 : 0.18), y: size.height * 0.30),
                            control2: CGPoint(x: size.width * (chapterNumber == 3 ? 0.10 : 0.82), y: size.height * 0.68)
                        )
                        context.stroke(realmRibbon,
                                       with: .color(tint.opacity(0.045 + restorationGlow * 0.035)),
                                       style: StrokeStyle(lineWidth: chapterNumber == 2 ? 28 : 20, lineCap: .round))
                        context.stroke(realmRibbon,
                                       with: .color(tint.opacity(0.12 + restorationGlow * 0.10)),
                                       style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [2, 12]))

                        // The traversed route brightens as the player restores the realm.
                        if unlockedCount > 1 {
                            var completedTrail = Path()
                            completedTrail.move(to: points[0])
                            for index in 1..<min(unlockedCount, points.count) {
                                let previous = points[index - 1]
                                let next = points[index]
                                let midpoint = CGPoint(x: (previous.x + next.x) / 2,
                                                       y: (previous.y + next.y) / 2)
                                completedTrail.addQuadCurve(to: next,
                                    control: CGPoint(x: midpoint.x + (index.isMultiple(of: 2) ? 14 : -14),
                                                     y: midpoint.y))
                            }
                            context.stroke(completedTrail,
                                           with: .color(Color(red: 1, green: 0.82, blue: 0.42).opacity(0.62)),
                                           style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                            context.stroke(completedTrail,
                                           with: .color(.white.opacity(0.52)),
                                           style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [2, 7]))
                        }

                        context.stroke(trail, with: .color(tint.opacity(ambientPulse ? 0.23 : 0.13)),
                                       style: StrokeStyle(lineWidth: ambientPulse ? 19 : 15, lineCap: .round, lineJoin: .round))
                        context.stroke(trail, with: .color(tint.opacity(ambientPulse ? 0.92 : 0.62)),
                                       style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round, dash: [3, 8]))
                        for index in 0..<32 {
                            let x = CGFloat((index * 43 + chapterNumber * 17) % max(1, Int(size.width)))
                            let y = CGFloat((index * 71 + chapterNumber * 29) % max(1, Int(size.height)))
                            let radius: CGFloat = index.isMultiple(of: 7) ? 2.1 : 1.0
                            let star = Path(ellipseIn: CGRect(x: x, y: y, width: radius * 2, height: radius * 2))
                            context.fill(star, with: .color(.white.opacity(index.isMultiple(of: 7) ? 0.52 : 0.20)))
                        }
                    }
                    .clipped()

                    // A small Heartlight spark travels along the unlocked candy trail.
                    if !reduceMotion && unlockedCount > 1 {
                        let stepCount = CGFloat(unlockedCount - 1)
                        let routePosition = routeGlowProgress * stepCount
                        let segment = min(unlockedCount - 2, Int(routePosition))
                        let fraction = routePosition - CGFloat(segment)
                        let start = CGPoint(x: geometry.size.width * horizontalTrail[segment],
                                            y: height - 38 - CGFloat(segment) * 82)
                        let end = CGPoint(x: geometry.size.width * horizontalTrail[segment + 1],
                                          y: height - 38 - CGFloat(segment + 1) * 82)
                        let x = start.x + (end.x - start.x) * fraction
                        let y = start.y + (end.y - start.y) * fraction
                        Circle()
                            .fill(Color.white)
                            .frame(width: 8, height: 8)
                            .shadow(color: tint, radius: 12)
                            .shadow(color: .white, radius: 4)
                            .position(x: x, y: y)
                            .accessibilityHidden(true)
                    }

                    // Realm-specific floating landmarks make the trail feel inhabited.
                    ForEach(0..<5, id: \.self) { landmark in
                        Image(systemName: landmarkDecorationSymbol)
                            .font(.system(size: CGFloat(20 + (landmark % 2) * 7), weight: .light))
                            .foregroundStyle(tint.opacity(0.12 + restorationGlow * 0.13))
                            .shadow(color: tint.opacity(0.24 + restorationGlow * 0.18), radius: 9)
                            .position(
                                x: geometry.size.width * (landmark.isMultiple(of: 2) ? 0.10 : 0.90),
                                y: CGFloat(110 + landmark * 150)
                            )
                            .accessibilityHidden(true)
                    }

                    // Emerald's butterfly spirits drift between blossoms; in the
                    // other realms the same sprites read as tiny Heartlight moths.
                    // They live on the atmosphere plane, never over the level hit targets.
                    ForEach(0..<4, id: \.self) { index in
                        Image("ButterflySparkle")
                            .resizable()
                            .scaledToFit()
                            .frame(width: CGFloat(17 + (index % 2) * 7),
                                   height: CGFloat(17 + (index % 2) * 7))
                            .shadow(color: tint.opacity(0.52), radius: 8)
                            .position(
                                x: geometry.size.width * [0.16, 0.84, 0.28, 0.72][index],
                                y: CGFloat(170 + index * 188)
                            )
                            .offset(
                                x: reduceMotion ? 0 : (ambientPulse ? 9 : -9) * CGFloat(index.isMultiple(of: 2) ? 1 : -1),
                                y: reduceMotion ? 0 : atmosphereParallaxOffset + (ambientPulse ? -7 : 7)
                            )
                            .rotationEffect(.degrees(reduceMotion ? 0 : (ambientPulse ? 8 : -8)))
                            .opacity(ambientPulse ? 0.82 : 0.52)
                            .animation(.easeInOut(duration: 2.7 + Double(index) * 0.32)
                                .repeatForever(autoreverses: true), value: ambientPulse)
                            .accessibilityHidden(true)
                            .allowsHitTesting(false)
                    }

                    ForEach(Array(levels.enumerated()), id: \.offset) { offset, level in
                        let levelNumber = startLevel + offset
                        let unlocked = levelNumber <= highestUnlockedLevel
                        let completed = levelNumber < highestUnlockedLevel
                        let current = levelNumber == currentLevel
                        let earnedStars = levelStars[levelNumber] ?? 0
                        let x = geometry.size.width * horizontalTrail[offset]
                        let y = height - 38 - CGFloat(offset) * 82

                        VStack(spacing: 4) {
                            Button {
                                GameAudioManager.shared.play(.levelSelect)
                                onSelect(levelNumber)
                            } label: {
                                ZStack {
                                    if unlocked {
                                        Image(current ? "StarCrystal" : realmGemAsset)
                                            .resizable()
                                            .scaledToFit()
                                            .padding(current ? 0 : 3)
                                            .shadow(color: tint.opacity(current ? 0.78 : 0.48),
                                                    radius: current ? 16 : 9, y: 4)
                                    } else {
                                        Circle()
                                            .fill(LinearGradient(
                                                colors: [Color(red: 0.23, green: 0.24, blue: 0.36),
                                                         Color(red: 0.09, green: 0.10, blue: 0.20)],
                                                startPoint: .topLeading, endPoint: .bottomTrailing
                                            ))
                                            .overlay(Circle().stroke(.white.opacity(0.25), lineWidth: 1))
                                        Image("ChainLock")
                                            .resizable()
                                            .scaledToFit()
                                            .padding(7)
                                            .opacity(0.78)
                                    }

                                    if unlocked {
                                        Text("\(levelNumber)")
                                            .font(.system(size: current ? 18 : 15, weight: .black, design: .rounded))
                                            .foregroundStyle(.white)
                                            .shadow(color: .black.opacity(0.95), radius: 3, y: 1)
                                            .padding(6)
                                            .background(.black.opacity(0.30), in: Circle())
                                            .overlay(Circle().stroke(.white.opacity(0.38), lineWidth: 0.8))
                                    }

                                    if current {
                                        Circle().stroke(tint.opacity(0.84), lineWidth: 2.2)
                                            .padding(-5)
                                            .shadow(color: tint.opacity(0.95), radius: 13)
                                        Circle().stroke(Color.white.opacity(0.58), lineWidth: 1)
                                            .padding(-10)
                                            .scaleEffect(ambientPulse && !reduceMotion ? 1.10 : 0.96)
                                            .opacity(ambientPulse && !reduceMotion ? 0.28 : 0.62)
                                    }

                                    if levelNumber == 10 || levelNumber == 20 || levelNumber == 30 {
                                        Image("RewardChest")
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 22, height: 22)
                                            .offset(x: 22, y: -22)
                                            .shadow(color: .yellow.opacity(0.7), radius: 6)
                                    }

                                    if completed {
                                        HStack(spacing: 1) {
                                            ForEach(0..<3, id: \.self) { index in
                                                Image("StarReward")
                                                    .resizable()
                                                    .scaledToFit()
                                                    .frame(width: 8, height: 8)
                                                    .opacity(index < earnedStars ? 1 : 0.18)
                                            }
                                        }
                                        .offset(y: 22)
                                    }
                                }
                                .frame(width: current ? 64 : 56, height: current ? 64 : 56)
                                .shadow(color: unlocked ? tint.opacity(current ? 0.54 : 0.25) : .clear,
                                        radius: current ? 15 : 7, y: 3)
                                .scaleEffect(current ? (ambientPulse && !reduceMotion ? 1.075 : 1.035) : (completed && ambientPulse && !reduceMotion ? 1.018 : 1))
                            }
                            .buttonStyle(AtlasPressButtonStyle())
                            .disabled(!unlocked)
                            .accessibilityLabel(unlocked
                                ? "Level \(levelNumber), \(level.name)\(current ? ", current level" : "")\(completed ? ", \(earnedStars) stars" : "")"
                                : "Level \(levelNumber), locked")
                            .accessibilityIdentifier("campaign.level.\(levelNumber)")
                            .id("campaign.level.\(levelNumber)")

                            VStack(spacing: 3) {
                                Text(level.name)
                                    .font(.system(size: 9, weight: current ? .black : .semibold, design: .rounded))
                                    .foregroundStyle(.white.opacity(unlocked ? 0.94 : 0.38))
                                    .lineLimit(1)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(.black.opacity(current ? 0.58 : 0.25), in: Capsule())
                                    .overlay(Capsule().stroke(current ? tint.opacity(0.72) : .white.opacity(0.08), lineWidth: 1))
                                if current {
                                    HStack(spacing: 4) {
                                        Image(systemName: "sparkle")
                                        Text("YOUR NEXT ADVENTURE")
                                    }
                                    .font(.system(size: 7, weight: .black, design: .rounded))
                                    .tracking(0.6)
                                    .foregroundStyle(Color(red: 1, green: 0.86, blue: 0.52))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(Color.black.opacity(0.48), in: Capsule())
                                    .overlay(Capsule().stroke(Color.yellow.opacity(0.22), lineWidth: 1))
                                }
                            }
                        }
                        .position(x: x, y: y + 28)
                        // Small depth offsets make every step on the winding route
                        // float independently like a living candy-world path.
                        .offset(
                            x: reduceMotion ? 0 : (ambientPulse ? 1 : -1) * CGFloat((offset % 3) + 1) * 1.35,
                            y: reduceMotion ? 0 : (ambientPulse ? -1 : 1) * CGFloat((offset % 4) + 1) * 1.15
                        )
                    }
                }
                .frame(height: height)
            }
            .frame(height: CGFloat(levels.count) * 82 + 56)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 10)
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear {
                        scrollRelativeY = proxy.frame(in: .named("campaignAtlasScroll")).minY
                    }
                    .onChange(of: proxy.frame(in: .named("campaignAtlasScroll")).minY) { _, value in
                        scrollRelativeY = value
                    }
            }
        }
        .shadow(color: tint.opacity(0.08 + Double(restoredCount) * 0.025), radius: 14, y: 5)
        .onAppear {
            updateAmbientMotion(for: reduceMotion)
        }
        .onChange(of: reduceMotion) { _, isReduced in
            updateAmbientMotion(for: isReduced)
        }
    }

    private func boundedParallaxOffset(factor: CGFloat, maximum: CGFloat) -> CGFloat {
        guard !reduceMotion else { return 0 }
        return min(max(-scrollRelativeY * factor, -maximum), maximum)
    }

    private func updateAmbientMotion(for isReduced: Bool) {
        guard !isReduced else {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                ambientPulse = false
                routeGlowProgress = 0
                waterFlowProgress = 0
            }
            return
        }

        withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) {
            ambientPulse = true
        }
        withAnimation(.linear(duration: 2.9).repeatForever(autoreverses: false)) {
            waterFlowProgress = 1
        }
        guard unlockedCount > 1 else { return }
        withAnimation(.linear(duration: 8.5).repeatForever(autoreverses: false)) {
            routeGlowProgress = 1
        }
    }

    private var chapterRange: String { "\(startLevel)–\(startLevel + levels.count - 1)" }
    private var isRealmUnlocked: Bool { highestUnlockedLevel >= startLevel }
    private var unlockedCount: Int { levels.indices.filter { startLevel + $0 <= highestUnlockedLevel }.count }
    private var restoredCount: Int { landmarkMilestones.filter { $0.level <= restoredLevel }.count }

    private var landmarkMilestones: [RealmLandmarkMilestone] {
        switch chapterNumber {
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

    private var landmarkDecorationSymbol: String {
        switch chapterNumber {
        case 1: return "leaf.circle"
        case 2: return "snowflake"
        default: return "sparkle"
        }
    }

    private var realmFarAsset: String {
        switch chapterNumber {
        case 1: return "AtlasEmeraldFar"
        case 2: return "AtlasCrystalFar"
        default: return "AtlasCelestialFar"
        }
    }

    private var realmMidAsset: String {
        switch chapterNumber {
        case 1: return "AtlasEmeraldMid"
        case 2: return "AtlasCrystalMid"
        default: return "AtlasCelestialMid"
        }
    }

    private var realmForegroundAsset: String {
        switch chapterNumber {
        case 1: return "AtlasEmeraldForeground"
        case 2: return "AtlasCrystalForeground"
        default: return "AtlasCelestialForeground"
        }
    }

    private var realmAtmosphereAsset: String {
        switch chapterNumber {
        case 1: return "AtlasEmeraldAtmosphere"
        case 2: return "AtlasCrystalAtmosphere"
        default: return "AtlasCelestialAtmosphere"
        }
    }

    private var realmRestorationAsset: String {
        switch chapterNumber {
        case 1: return "EmeraldRestoration"
        case 2: return "CrystalRestoration"
        default: return "CelestialRestoration"
        }
    }

    private var realmGemAsset: String {
        switch chapterNumber {
        case 1: return "Emerald"
        case 2: return "Sapphire"
        default: return "Pearl"
        }
    }

    private var chapterSymbol: String {
        switch chapterNumber {
        case 1: return "leaf.fill"
        case 2: return "sparkles"
        default: return "sun.max.fill"
        }
    }
}

private struct RealmTransitionGate: View {
    let destinationChapter: Int
    let destinationTitle: String
    let prerequisiteLevel: Int
    let isUnlocked: Bool
    let fromTint: Color
    let toTint: Color

    var body: some View {
        HStack(spacing: 10) {
            Rectangle()
                .fill(LinearGradient(colors: [fromTint.opacity(0.08), fromTint.opacity(0.72)], startPoint: .leading, endPoint: .trailing))
                .frame(height: 1)

            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: isUnlocked
                            ? [toTint.opacity(0.42), fromTint.opacity(0.26)]
                            : [Color.black.opacity(0.62), toTint.opacity(0.18)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                Circle()
                    .stroke(isUnlocked ? toTint.opacity(0.70) : .white.opacity(0.26), lineWidth: 1.2)
                if isUnlocked {
                    Image("StarCrystal")
                        .resizable()
                        .scaledToFit()
                        .padding(9)
                        .shadow(color: toTint.opacity(0.85), radius: 8)
                } else {
                    Image("ChainLock")
                        .resizable()
                        .scaledToFit()
                        .padding(10)
                }
            }
            .frame(width: 42, height: 42)

            VStack(spacing: 2) {
                Text(isUnlocked ? "PORTAL OPEN" : "SEALED REALM GATE")
                    .font(.system(size: 8, weight: .black, design: .rounded))
                    .tracking(0.9)
                    .foregroundStyle(isUnlocked ? toTint : .white.opacity(0.82))
                Text(isUnlocked
                     ? "Continue to \(destinationTitle)"
                     : "Complete level \(prerequisiteLevel) to unlock \(destinationTitle)")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.78))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }
            .fixedSize(horizontal: false, vertical: true)

            Rectangle()
                .fill(LinearGradient(colors: [toTint.opacity(0.72), toTint.opacity(0.08)], startPoint: .leading, endPoint: .trailing))
                .frame(height: 1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            LinearGradient(
                colors: [fromTint.opacity(0.16), Color(red: 0.055, green: 0.035, blue: 0.12).opacity(0.90), toTint.opacity(0.16)],
                startPoint: .leading,
                endPoint: .trailing
            ),
            in: RoundedRectangle(cornerRadius: 22)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(isUnlocked ? toTint.opacity(0.45) : .white.opacity(0.18), lineWidth: 1)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            isUnlocked
                ? "Portal open. Continue to \(destinationTitle)."
                : "Sealed realm gate. Complete level \(prerequisiteLevel) to unlock \(destinationTitle)."
        )
        .accessibilityIdentifier("campaign.realm.gate.to.\(destinationChapter)")
    }
}

private struct RealmAtlasBackdrop: View {
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.025, green: 0.03, blue: 0.12),
                        Color(red: 0.10, green: 0.045, blue: 0.21),
                        Color(red: 0.035, green: 0.075, blue: 0.16)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                RadialGradient(
                    colors: [Color(red: 0.37, green: 0.22, blue: 0.65).opacity(0.24), .clear],
                    center: .top,
                    startRadius: 20,
                    endRadius: geometry.size.width * 1.2
                )
                .accessibilityHidden(true)
                Canvas { context, size in
                    for index in 0..<120 {
                        let x = CGFloat((index * 127 + 31) % max(1, Int(size.width)))
                        let y = CGFloat((index * 193 + 17) % max(1, Int(size.height)))
                        let radius: CGFloat = index.isMultiple(of: 13) ? 2.2 : (index.isMultiple(of: 5) ? 1.4 : 0.8)
                        let star = Path(ellipseIn: CGRect(x: x, y: y, width: radius * 2, height: radius * 2))
                        context.fill(star, with: .color(.white.opacity(index.isMultiple(of: 13) ? 0.68 : 0.22)))
                        if index.isMultiple(of: 17) {
                            var glint = Path()
                            glint.move(to: CGPoint(x: x - 4, y: y + radius))
                            glint.addLine(to: CGPoint(x: x + 4, y: y + radius))
                            glint.move(to: CGPoint(x: x, y: y - 3))
                            glint.addLine(to: CGPoint(x: x, y: y + 5))
                            context.stroke(
                                glint,
                                with: .color(Color(red: 1, green: 0.86, blue: 0.56).opacity(0.52)),
                                lineWidth: 0.8
                            )
                        }
                    }
                }
                .accessibilityHidden(true)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .ignoresSafeArea()
        }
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
        HStack(alignment: .center, spacing: 0) {
            dockButton("SHOP", iconColumn: 0, iconRow: 0, id: "atlas.dock.shop", selected: false, action: onShop)
            dockButton("POWER-UPS", iconColumn: 1, iconRow: 0, id: "atlas.dock.powerUps", selected: false, action: onPowerUps)
            dockButton("MAP", iconColumn: 2, iconRow: 0, id: "atlas.dock.map", selected: true, action: onMap)
            dockButton("QUESTS", iconColumn: 0, iconRow: 1, id: "atlas.dock.quests", selected: false, action: onQuests)
            dockButton("COLLECTION", iconColumn: 1, iconRow: 1, id: "atlas.dock.collection", selected: false, action: onCollection)
        }
        .padding(.horizontal, 14)
        .frame(height: 94)
        .background {
            GeometryReader { geometry in
                Image("AtlasWoodDock")
                    .resizable()
                    .interpolation(.high)
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .accessibilityHidden(true)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color.black.opacity(0.42), radius: 10, y: 5)
        .accessibilityIdentifier("campaign.map.dock")
    }

    private func dockButton(
        _ title: String,
        iconColumn: Int,
        iconRow: Int,
        id: String,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 0) {
                AtlasNavigationIconSprite(column: iconColumn, row: iconRow)
                    .padding(selected ? 2 : 5)
                    .frame(width: selected ? 68 : 50, height: selected ? 64 : 50)
                    .shadow(
                        color: selected ? Color.purple.opacity(0.58) : .black.opacity(0.34),
                        radius: selected ? 9 : 3,
                        y: 2
                    )
                    .frame(maxHeight: .infinity, alignment: .bottom)

                Text(title)
                    .font(.system(size: selected ? 11.5 : 9.8, weight: .black, design: .rounded))
                    .tracking(selected ? 0.55 : 0.3)
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)
                    .foregroundStyle(Color(red: 1, green: 0.94, blue: 0.78))
                    .shadow(color: .black.opacity(0.96), radius: 2, y: 1)
                    .padding(.top, selected ? 0 : 2)
                    .padding(.bottom, 7)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(AtlasPressButtonStyle())
        .accessibilityRepresentation {
            Button(title, action: action)
                .accessibilityIdentifier(id)
        }
    }
}

private struct AtlasNavigationIconSprite: View {
    let column: Int
    let row: Int

    var body: some View {
        GeometryReader { geometry in
            Image("AtlasNavigationIcons")
                .resizable()
                .interpolation(.high)
                .frame(width: geometry.size.width * 3, height: geometry.size.height * 3)
                .offset(
                    x: -CGFloat(column) * geometry.size.width,
                    y: -CGFloat(row) * geometry.size.height
                )
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

private struct AtlasPressButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? (reduceMotion ? 1.025 : 1.065) : 1)
            .brightness(configuration.isPressed ? 0.035 : 0)
            .shadow(
                color: .black.opacity(configuration.isPressed ? 0.10 : 0.20),
                radius: configuration.isPressed ? 2 : 5,
                y: configuration.isPressed ? 1 : 3
            )
            .animation(
                reduceMotion
                    ? .easeOut(duration: 0.08)
                    : .spring(response: 0.20, dampingFraction: 0.58),
                value: configuration.isPressed
            )
    }
}

private struct AtlasWaterfallShimmer: View {
    let progress: CGFloat
    let reducedMotion: Bool
    let realmNumber: Int

    var body: some View {
        Canvas { context, size in
            let anchors: [(CGFloat, CGFloat, CGFloat)] = {
                switch realmNumber {
                case 1: // Emerald waterfalls and turquoise pools.
                    return [(0.18, 0.24, 0.16), (0.78, 0.36, 0.18), (0.29, 0.58, 0.14), (0.86, 0.70, 0.16), (0.57, 0.82, 0.10)]
                case 2: // Crystal falls beneath floating islands and bridges.
                    return [(0.22, 0.30, 0.17), (0.72, 0.43, 0.16), (0.38, 0.60, 0.13), (0.84, 0.75, 0.13), (0.58, 0.86, 0.09)]
                default: // Celestial cascades spilling from cloud temples.
                    return [(0.26, 0.20, 0.14), (0.80, 0.38, 0.15), (0.18, 0.59, 0.13), (0.68, 0.72, 0.15), (0.46, 0.84, 0.10)]
                }
            }()
            for (index, anchor) in anchors.enumerated() {
                let phase = reducedMotion ? 0.42 : (progress + CGFloat(index) * 0.21).truncatingRemainder(dividingBy: 1)
                let x = size.width * anchor.0
                let y = size.height * (anchor.1 + phase * anchor.2)
                let length = size.height * 0.085
                var streak = Path()
                streak.move(to: CGPoint(x: x, y: y))
                streak.addCurve(
                    to: CGPoint(x: x + 3, y: y + length),
                    control1: CGPoint(x: x - 5, y: y + length * 0.32),
                    control2: CGPoint(x: x + 8, y: y + length * 0.68)
                )
                context.stroke(
                    streak,
                    with: .color(Color(red: 0.72, green: 0.96, blue: 1.0).opacity(reducedMotion ? 0.10 : 0.22)),
                    style: StrokeStyle(lineWidth: index.isMultiple(of: 2) ? 2.0 : 1.2, lineCap: .round)
                )
            }

            // Small, restrained life details make each realm feel inhabited
            // without replacing or competing with the approved environment art.
            for index in 0..<3 {
                let phase = (progress + CGFloat(index) * 0.34) * .pi * 2
                let x = size.width * (0.22 + CGFloat(index) * 0.27) + sin(phase) * size.width * 0.035
                let y = size.height * (0.28 + CGFloat(index % 2) * 0.25) + cos(phase * 0.72) * size.height * 0.035
                let wingBeat = reducedMotion ? 0.72 : 0.42 + abs(sin(phase * 2.1)) * 0.48
                let wingWidth = size.width * 0.009
                let wingHeight = size.width * 0.014
                let wingColor: Color = chapterNumber == 1
                    ? Color(red: 1.0, green: 0.56, blue: 0.78)
                    : (chapterNumber == 2
                        ? Color(red: 0.58, green: 0.91, blue: 1.0)
                        : Color(red: 1.0, green: 0.82, blue: 0.55))

                let leftWing = Path(ellipseIn: CGRect(
                    x: x - wingWidth * wingBeat,
                    y: y - wingHeight * 0.5,
                    width: wingWidth * wingBeat,
                    height: wingHeight
                ))
                let rightWing = Path(ellipseIn: CGRect(
                    x: x,
                    y: y - wingHeight * 0.5,
                    width: wingWidth * wingBeat,
                    height: wingHeight
                ))
                context.fill(leftWing, with: .color(wingColor.opacity(reducedMotion ? 0.30 : 0.62)))
                context.fill(rightWing, with: .color(wingColor.opacity(reducedMotion ? 0.30 : 0.62)))
                var body = Path()
                body.move(to: CGPoint(x: x, y: y - wingHeight * 0.42))
                body.addLine(to: CGPoint(x: x, y: y + wingHeight * 0.42))
                context.stroke(body, with: .color(.white.opacity(0.78)), lineWidth: 1.1)
            }

            // Warm lantern-like motes in Emerald; cool crystal/celestial glints
            // elsewhere. Motion follows the existing water loop and respects Reduce Motion.
            let moteColor: Color = chapterNumber == 1
                ? Color(red: 1.0, green: 0.78, blue: 0.36)
                : (chapterNumber == 2
                    ? Color(red: 0.54, green: 0.91, blue: 1.0)
                    : Color(red: 1.0, green: 0.84, blue: 0.62))
            for index in 0..<8 {
                let phase = reducedMotion ? 0.35 : (progress + CGFloat(index) * 0.125).truncatingRemainder(dividingBy: 1)
                let x = size.width * (0.10 + CGFloat((index * 37) % 80) / 100)
                let y = size.height * (0.16 + CGFloat((index * 23) % 68) / 100) + sin(phase * .pi * 2) * size.height * 0.008
                let radius = index.isMultiple(of: 3) ? 2.2 : 1.25
                let mote = Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
                context.fill(mote, with: .color(moteColor.opacity(reducedMotion ? 0.22 : 0.35 + 0.35 * abs(sin(phase * .pi * 2)))))
            }
        }
        .blendMode(.screen)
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
                    .buttonStyle(AtlasPressButtonStyle())
                }
                .padding(12)
                .background {
                    AtlasUIAssetSprite(rect: AtlasUIAssetRects.banner)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }

                if destination == .powerUps {
                    VStack(spacing: 10) {
                        powerUpRow("Magic Hammer", asset: "MagicHammer", detail: "Break a chosen blocker or jewel.")
                        powerUpRow("Rainbow Prism", asset: "RainbowPrism", detail: "Clear a colour from the board.")
                        powerUpRow("Shuffle", asset: "ShuffleSwirl", detail: "Rearrange the board when you need a new plan.")
                    }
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


private enum AtlasUIAssetRects {
    // Atlas-local copies of the approved GameUIAssetAtlas crops. Keep the
    // menu/settings atlas implementation file-private and unchanged.
    static let banner = CGRect(x: 0, y: 1560, width: 768, height: 192)
    static let footerButton = CGRect(x: 720, y: 2780, width: 192, height: 192)
    static let footerButtonSelected = CGRect(x: 930, y: 2780, width: 192, height: 192)
}

private struct AtlasUIAssetSprite: View {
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
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
