import SwiftUI

/// Friends of the kingdom the player is in, on every screen that has room for them. Spark is at home everywhere; the others
/// appear only in their own kingdom, and a Realm Master once he or she has been beaten.
extension CastMember {
    /// Who may be met at this level, in turns: every page asks with its own number and gets its own company.
    static func company(at level: Int, turn: Int, count: Int) -> [CastMember] {
        let level = max(1, level), masters: [CastMember] = [.oak, .frost, .sol].filter { level >= $0.joins }
        let pool = friends(of: .containing(level: level)) + [.spark] + masters.suffix(1)
        return (0..<min(count, pool.count)).map { pool[($0 + max(0, turn)) % pool.count] }
    }

    /// How tall it stands beside the others.
    var stature: CGFloat {
        switch self {
        case .oak: return 1.12
        case .frost, .sol: return 1.05
        case .spark, .wizard: return 1
        default: return 0.92
        }
    }
}

/// Two friends who look over the shoulders of a painted panel. They stand behind it, so nothing on it is covered.
struct PanelGuests: View {
    let turn: Int
    /// Width of the panel, and how far below its upper edge its shoulders begin, as a share of the width.
    let width: CGFloat
    var shoulder: CGFloat = 0.232
    @AppStorage("sr.level") private var level = 1

    var body: some View {
        let friends = CastMember.company(at: level, turn: turn, count: 2), high = width * 0.235
        CastView(friends.enumerated().map { index, friend in .init(member: friend, x: index == 0 ? 0.155 : 0.82, tall: 0.94 * friend.stature, turned: index == 1) }, arrives: true, plenty: 10, room: 0.4, frameRate: PowerSaving.backdropFrameRate)
            .frame(width: width, height: high)
            .position(x: width / 2, y: width * shoulder - high / 2)
            .accessibilityHidden(true)
    }
}

/// Friends in front of a page's garden, standing on the bottom menu.
struct GardenGuests: View {
    let turn: Int
    let frame: GardenFrame
    var tall: CGFloat = 82
    /// Only the left one, high beside the title, where the lower edge is taken.
    var isHigh = false
    @AppStorage("sr.level") private var level = 1

    var body: some View {
        let friends = CastMember.company(at: level, turn: turn, count: isHigh ? 1 : 2), high = tall * frame.unit, wide = min(frame.size.width, 560)
        CastView(friends.enumerated().map { index, friend in .init(member: friend, x: index == 0 ? 0.115 : 0.885, tall: 0.94 * friend.stature, turned: index == 1) }, arrives: true, answers: false, plenty: 10, room: 0.4, frameRate: PowerSaving.backdropFrameRate)
            .frame(width: wide, height: high)
            .position(x: frame.middle, y: isHigh ? frame.top + 150 * frame.unit : frame.menuTop + 10 * frame.unit - high / 2)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Everybody who lives here comes to a win, and to a loss: they cheer or worry under the result panel.
struct ResultCrowd: View {
    let hasWon: Bool
    let level: Int
    /// The free strip under the panel.
    let room: CGRect

    var body: some View {
        let friends = CastMember.company(at: level, turn: 0, count: 4).filter { $0 != .spark }, high = min(room.height, 150), count = friends.count
        if high >= 52 {
            CastView(friends.enumerated().map { index, friend in .init(member: friend, x: count == 1 ? 0.5 : 0.22 + 0.56 * CGFloat(index) / CGFloat(count - 1), tall: 0.84 * friend.stature, turned: CGFloat(index) > CGFloat(count - 1) / 2) },
                     base: hasWon ? .cheer : .worried, arrives: true, plenty: hasWon ? 24 : 6, room: 0.5)
                .frame(width: min(room.width, 480), height: high)
                .position(x: room.midX, y: room.maxY - high / 2)
                .accessibilityHidden(true)
        }
    }
}
