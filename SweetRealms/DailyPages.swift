import SpriteKit
import SwiftUI

// MARK: The wheel

/// What a slice of the lucky wheel holds. One turn a day is free and there is no way to buy another.
enum LuckyPrize: Equatable {
    case coins(Int), diamonds(Int), booster(Booster), endless(hours: Int)

    var art: String {
        switch self {
        case .coins(let amount): return amount >= 2_000 ? "NavRewards" : "CurrencyCoin"
        case .diamonds: return "CurrencyDiamond"
        case .booster(let booster): return booster.artName
        case .endless: return "ShopEndlessHeart"
        }
    }
    var amount: String {
        switch self {
        case .coins(let amount): return amount.formatted()
        case .diamonds(let amount): return "\(amount)"
        case .booster: return "×1"
        case .endless(let hours): return "\(hours) h"
        }
    }
    var spoken: String {
        switch self {
        case .coins(let amount): return "\(amount.formatted()) coins"
        case .diamonds(let amount): return "\(amount) diamonds"
        case .booster(let booster): return "one \(booster.title)"
        case .endless(let hours): return hours == 1 ? "endless lives for an hour" : "endless lives for \(hours) hours"
        }
    }
}

enum LuckyWheel {
    /// Clockwise from the top. Every slice is as wide, and as likely, as the next.
    static let slices: [LuckyPrize] = [.coins(500), .booster(.hammer), .diamonds(5), .booster(.blast), .coins(1_000), .endless(hours: 1), .booster(.prism), .coins(2_500)]
    static let angle = 360.0 / Double(slices.count)
}

/// The run of the wheel from the push to the stop: it is thrown, friction slows it, and it stops in the middle third of its slice.
struct WheelRun: Equatable {
    static let time = 5.2
    let from: Double, to: Double

    /// `nudge` from -1 to 1 says where in the slice it stops, so that no two turns look the same.
    init(from: Double, slice: Int, nudge: Double) {
        self.from = from
        let rest = from.truncatingRemainder(dividingBy: 360), aim = -Double(slice) * LuckyWheel.angle + nudge * LuckyWheel.angle * 0.32
        var turn = (aim - rest).truncatingRemainder(dividingBy: 360)
        if turn < 0 { turn += 360 }
        to = from + 360 * 6 + turn
    }

    /// Degrees after `time` seconds. A short lean back, then speed that friction takes away evenly.
    func angle(at time: Double) -> Double {
        let lean = 0.35
        if time < lean { return from - 9 * sin(time / lean * .pi / 2) }
        let share = min(1, (time - lean) / (Self.time - lean)), left = 1 - share
        return from - 9 + (to - from + 9) * (1 - left * left * left)
    }

    /// Which slice lies under the pointer.
    static func slice(under angle: Double) -> Int {
        let count = LuckyWheel.slices.count, turned = Int((-angle / LuckyWheel.angle).rounded()) % count
        return (turned + count) % count
    }
    /// How far the pointer is pushed aside by the pegs between the slices, 0 to 1.
    static func push(at angle: Double) -> Double {
        let phase = ((angle / LuckyWheel.angle + 0.5).truncatingRemainder(dividingBy: 1) + 1).truncatingRemainder(dividingBy: 1)
        return phase < 0.22 ? 1 - phase / 0.22 : 0
    }
}

/// The wheel with its prizes. The picture is drawn for this game at full size; the prizes are the game's own pictures.
struct LuckyWheelView: View {
    let angle: Double
    let side: CGFloat
    var showsPrizes = true

    var body: some View {
        ZStack {
            Image("SpinWheel").resizable().frame(width: side, height: side)
            if showsPrizes {
                ForEach(Array(LuckyWheel.slices.enumerated()), id: \.offset) { index, prize in
                    VStack(spacing: side * 0.004) {
                        StallWords(text: prize.amount, points: side * 0.052, rim: index.isMultiple(of: 2) ? Color(red: 0.20, green: 0.03, blue: 0.27) : Color(red: 0.42, green: 0.17, blue: 0.01))
                        Image(prize.art).resizable().scaledToFit().frame(width: side * 0.125, height: side * 0.125).shadow(color: .black.opacity(0.4), radius: side * 0.008, y: side * 0.006)
                    }
                    .offset(y: -side * 0.285)
                    .rotationEffect(.degrees(Double(index) * LuckyWheel.angle))
                }
            }
            Image("CurrencyDiamond").resizable().scaledToFit().frame(width: side * 0.115, height: side * 0.115).rotationEffect(.degrees(-angle)).shadow(color: Color(red: 1, green: 0.4, blue: 0.9), radius: side * 0.012)
        }
        .rotationEffect(.degrees(angle))
        .frame(width: side, height: side)
    }
}

struct LuckySpinPage: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 618))
    @State private var run: WheelRun?
    @State private var began = Date.distantPast
    @State private var rest = 0.0
    @State private var won: LuckyPrize?
    @State private var blinks = false
    let onClose: () -> Void

    private var isCalm: Bool { CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) }

    var body: some View {
        ZStack {
            PageBackdrop(level: game.level)
            StoryPanel(title: "Lucky Spin", closeLabel: "Close lucky spin", closeIdentifier: "spin.close", onClose: onClose, stage: stage) {
                GeometryReader { room in
                    let side = min(room.size.width * 0.99, room.size.height * 0.72)
                    VStack(spacing: 0) {
                        wheel(side).frame(width: room.size.width, height: side * 1.05)
                        words(room.size.width).frame(maxHeight: .infinity)
                        button(room.size.width * 0.66)
                    }
                    .frame(width: room.size.width, height: room.size.height)
                }
            }
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("spin.sheet")
        .onAppear { if !isCalm { withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) { blinks = true } } }
    }

    private func wheel(_ side: CGFloat) -> some View {
        TimelineView(.animation(paused: run == nil)) { timeline in
            let angle = run?.angle(at: timeline.date.timeIntervalSince(began)) ?? rest
            ZStack(alignment: .top) {
                ZStack {
                    Circle().fill(RadialGradient(colors: [Color(red: 1, green: 0.85, blue: 0.45).opacity(0.9), .clear], center: .center, startRadius: side * 0.38, endRadius: side * 0.56)).frame(width: side * 1.12, height: side * 1.12).opacity(blinks || run != nil ? 0.95 : 0.55)
                    LuckyWheelView(angle: angle, side: side)
                    ForEach(0..<16, id: \.self) { lamp in
                        Circle().fill(.white).frame(width: side * 0.030, height: side * 0.030).shadow(color: Color(red: 1, green: 0.82, blue: 0.35), radius: side * 0.016)
                            .opacity(lamp.isMultiple(of: 2) == blinks ? 0.95 : 0.12)
                            .offset(y: -side * 0.4575).rotationEffect(.degrees(Double(lamp) * 22.5 + 11.25 + angle))
                    }
                }
                .frame(width: side, height: side).offset(y: side * 0.05)
                Image("SpinPointer").resizable().frame(width: side * 0.115, height: side * 0.138).shadow(color: .black.opacity(0.45), radius: 4, y: 3)
                    .rotationEffect(.degrees(run == nil ? 0 : -26 * WheelRun.push(at: angle)), anchor: UnitPoint(x: 0.5, y: 0.3))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("A wheel with eight prizes: " + LuckyWheel.slices.map(\.spoken).joined(separator: ", "))
    }

    @ViewBuilder private func words(_ width: CGFloat) -> some View {
        if let won {
            Text("You won \(won.spoken)!").storyLettering(20).multilineTextAlignment(.center).minimumScaleFactor(0.6).accessibilityIdentifier("spin.won").transition(.scale.combined(with: .opacity))
        } else {
            Text(run != nil ? "Good luck!" : game.canSpinWheel ? "One free spin every day. Each prize is equally likely." : "Your next free spin comes tomorrow.")
                .font(.system(size: 14, weight: .bold, design: .rounded)).foregroundStyle(StoryPalette.inkSoft).multilineTextAlignment(.center).padding(.horizontal, 12)
        }
    }

    private func button(_ width: CGFloat) -> some View {
        let isReady = game.canSpinWheel && run == nil
        return RealmButton(title: run != nil ? "…" : isReady ? "Spin" : "Tomorrow", width: width, identifier: "spin.go", label: isReady ? "Spin the wheel" : "The next free spin comes tomorrow", action: spin)
            .modifier(Gleam(rest: 2.2, delay: 0.6, isOn: isReady && !isCalm)).saturation(isReady ? 1 : 0.25).opacity(isReady ? 1 : 0.8).disabled(!isReady)
    }

    /// The prize is the player's from the first moment, whatever happens to the app; the wheel only shows it.
    private func spin() {
        guard run == nil, let slice = game.spinLuckyWheel() else { return }
        let next = WheelRun(from: rest, slice: slice, nudge: Double.random(in: -1...1)), prize = LuckyWheel.slices[slice]
        withAnimation { won = nil }
        GameHaptics.impact(.medium)
        GameAudioManager.shared.play(.swirl)
        guard !isCalm else { return finish(next, prize) }
        began = Date()
        run = next
        Task { @MainActor in
            var last = WheelRun.slice(under: next.angle(at: 0) + LuckyWheel.angle / 2)
            while true {
                let time = Date().timeIntervalSince(began)
                if time >= WheelRun.time + 0.15 { break }
                // Every peg that passes the pointer clicks.
                let now = WheelRun.slice(under: next.angle(at: time) + LuckyWheel.angle / 2)
                if now != last { last = now; GameAudioManager.shared.play(.tap); GameHaptics.impact(.light) }
                try? await Task.sleep(for: .milliseconds(16))
            }
            finish(next, prize)
        }
    }

    private func finish(_ next: WheelRun, _ prize: LuckyPrize) {
        rest = next.to.truncatingRemainder(dividingBy: 360)
        run = nil
        GameHaptics.impact(.heavy)
        GameAudioManager.shared.play(.reward)
        if case .coins(let amount) = prize { stage.burst(x: 541, y: 760, gems: 4, coins: amount > 900 ? 26 : 16, scale: 40, power: 1.2) } else { stage.burst(x: 541, y: 760, gems: 22, coins: 4, scale: 40, power: 1.2) }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { won = prize }
    }
}

// MARK: Seven days

struct DailyRewardPage: View {
    @EnvironmentObject private var game: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = PageStageScene(size: CGSize(width: 390, height: 618))
    @State private var beckons = false
    let onClose: () -> Void

    private var isCalm: Bool { CalmPreference.isCalm(reduceMotion: reduceMotion, saving: PowerSaving.enabled) }

    var body: some View {
        ZStack {
            PageBackdrop(level: game.level)
            StoryPanel(title: "Daily Reward", closeLabel: "Close daily reward", closeIdentifier: "daily.close", onClose: onClose, stage: stage) {
                GeometryReader { room in
                    let gap: CGFloat = 7, wide = (room.size.width - gap * 3) / 4, tall = min(wide * 1.9, (room.size.height * 0.72 - gap) / 2)
                    VStack(spacing: 0) {
                        VStack(spacing: gap) {
                            HStack(spacing: gap) { ForEach(1...4, id: \.self) { card($0, wide, tall) } }
                            HStack(spacing: gap) { card(5, wide, tall); card(6, wide, tall); card(7, wide * 2 + gap, tall) }
                        }
                        Text(game.canClaimDailyReward ? "A treasure waits every day. A day you miss changes nothing." : "Come back tomorrow for day \(game.dailyTreasureDay).")
                            .font(.system(size: 14, weight: .bold, design: .rounded)).foregroundStyle(StoryPalette.inkSoft).multilineTextAlignment(.center).frame(maxHeight: .infinity)
                        if !game.canClaimDailyReward { ReminderSwitch().padding(.bottom, 6) }
                        RealmButton(title: game.canClaimDailyReward ? "Claim" : "Tomorrow", width: room.size.width * 0.66, identifier: "daily.claim", label: game.canClaimDailyReward ? "Claim the treasure of day \(game.dailyTreasureDay)" : "The next treasure comes tomorrow", action: claim)
                            .modifier(Gleam(rest: 2.2, delay: 0.6, isOn: game.canClaimDailyReward && !isCalm)).saturation(game.canClaimDailyReward ? 1 : 0.25).disabled(!game.canClaimDailyReward)
                    }
                    .frame(width: room.size.width, height: room.size.height)
                }
            }
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("daily.sheet")
        .onAppear { if !isCalm { withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { beckons = true } } }
    }

    private func claim() {
        guard game.canClaimDailyReward else { return }
        let day = game.dailyTreasureDay, row: CGFloat = day < 5 ? 560 : 900, x: CGFloat = day < 5 ? 230 + CGFloat(day - 1) * 205 : day == 7 ? 740 : 230 + CGFloat(day - 5) * 205
        stage.burst(x: x, y: row, gems: day == 7 ? 22 : 8, coins: 20, scale: 38, power: 1.1)
        GameHaptics.impact(.heavy)
        withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) { game.claimDailyReward() }
    }

    private func card(_ day: Int, _ width: CGFloat, _ height: CGFloat) -> some View {
        let isDone = day <= game.dailyDaysCollected, isToday = game.canClaimDailyReward && day == game.dailyTreasureDay, isLast = day == 7
        let gold = LinearGradient(colors: [Color(red: 1, green: 0.88, blue: 0.48), Color(red: 0.91, green: 0.58, blue: 0.16)], startPoint: .top, endPoint: .bottom), shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let coins = DailyTreasure.coins[day - 1] * (game.isPremium ? 2 : 1), head = min(26, height * 0.23)
        return VStack(spacing: 0) {
            StallWords(text: "Day \(day)", points: head * 0.62).frame(maxWidth: .infinity).frame(height: head)
                .background(LinearGradient(colors: isToday ? [Color(red: 0.36, green: 0.78, blue: 0.20), Color(red: 0.12, green: 0.50, blue: 0.06)] : [Color(red: 0.58, green: 0.24, blue: 0.74), Color(red: 0.34, green: 0.07, blue: 0.48)], startPoint: .top, endPoint: .bottom))
            Spacer(minLength: 0)
            Image(isLast ? "NavRewards" : day.isMultiple(of: 2) ? "ShopCoinHeap" : "CurrencyCoin").resizable().scaledToFit().frame(width: min(width * 0.72, height * 0.52), height: height * 0.40)
                .shadow(color: .black.opacity(0.3), radius: 3, y: 2).rotationEffect(.degrees(isToday ? (beckons ? 5 : -5) : 0))
            Text(coins.formatted()).font(StoryFont.price(isLast ? 18 : 15)).foregroundStyle(StoryPalette.ink).lineLimit(1).minimumScaleFactor(0.6)
            if isLast {
                HStack(spacing: 5) {
                    Image("CurrencyDiamond").resizable().scaledToFit().frame(width: 17, height: 17)
                    Text("\(DailyTreasure.finalDiamonds)").font(StoryFont.price(14)).foregroundStyle(StoryPalette.ink)
                    Image("HomeGift").resizable().scaledToFit().frame(width: 19, height: 19)
                    Text("boosters").font(.system(size: 12, weight: .bold, design: .rounded)).foregroundStyle(StoryPalette.inkSoft)
                }
            }
            Spacer(minLength: 0)
        }
        .frame(width: width, height: height)
        .background(LinearGradient(colors: [Color(red: 1, green: 0.96, blue: 0.86), Color(red: 1, green: 0.86, blue: 0.66)], startPoint: .top, endPoint: .bottom))
        .clipShape(shape)
        .overlay { shape.strokeBorder(gold, lineWidth: isToday ? 3 : 2) }
        .saturation(isDone ? 0.75 : 1)
        .overlay { if isDone { Image("CollectCheck").resizable().scaledToFit().frame(width: min(width, height) * 0.58).transition(.scale(scale: 2.2).combined(with: .opacity)) } }
        .shadow(color: isToday ? Color(red: 1, green: 0.78, blue: 0.24).opacity(beckons ? 1 : 0.4) : .black.opacity(0.22), radius: isToday ? 9 : 3, y: isToday ? 0 : 2)
        .scaleEffect(isToday && beckons ? 1.03 : 1)
        .modifier(DealtIn(order: day))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Day \(day): \(coins) coins" + (isLast ? ", \(DailyTreasure.finalDiamonds) diamonds and a pack of boosters" : "") + (isDone ? ", collected" : isToday ? ", ready" : ""))
        .accessibilityIdentifier("daily.day.\(day)")
    }
}
