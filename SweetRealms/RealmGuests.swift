import SwiftUI

/// Friends of the kingdom the player is in, on the pages that have room for them, and a Realm Master once he or she has been beaten.
extension CastMember {
    /// Who may be met at this level, in turns: every page asks with its own number and gets its own company. Only friends the
    /// player has made come. The fox is not among them: he has Home, the collection and the win and loss pages to himself.
    static func company(at level: Int, turn: Int, count: Int, met: [CastMember]) -> [CastMember] {
        let level = max(1, level), masters: [CastMember] = [.oak, .frost, .sol, .reef, .ember].filter { level >= $0.joins }
        let kingdom = friends(of: .containing(level: level)).filter { met.contains($0) }, others = animals.filter { met.contains($0) && !kingdom.contains($0) }
        let pool = kingdom + masters.suffix(1) + others.suffix(max(0, 3 - kingdom.count))
        return (0..<min(count, pool.count)).map { pool[($0 + max(0, turn)) % pool.count] }
    }

    /// How far it reaches in its widest act with little room to jump, in its own heights: to either side, and up from its feet.
    /// Measured on the living figure; `CastTests` measures it again.
    var reach: (side: CGFloat, up: CGFloat) {
        switch self {
        case .spark: return (0.75, 1.22)
        case .wizard: return (0.96, 1.23)
        case .oak: return (0.75, 1.17)
        case .frost: return (0.64, 1.17)
        case .sol: return (0.71, 1.16)
        case .petal: return (0.70, 1.16)
        case .nova: return (0.66, 1.21)
        case .skye: return (0.97, 1.37)
        case .pip: return (1.12, 1.38)
        case .hoot: return (1.09, 1.35)
        case .reef: return (0.6, 1.3)
        case .ember: return (1.4, 1.66)
        }
    }
    /// A small step above the ground it stands on, in heights, and how much of a leap it is allowed on the board.
    static let footing: CGFloat = 0.05, boardRoom: CGFloat = 0.2

    /// How tall it stands beside the others.
    var stature: CGFloat {
        switch self {
        case .oak: return 1.12
        case .frost, .sol, .reef: return 1.05
        case .ember: return 0.86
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
    @AppStorage(CastMember.metKey) private var met = ""

    var body: some View {
        let friends = CastMember.company(at: level, turn: turn, count: 2, met: CastMember.met(in: met)), high = width * 0.235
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
    @AppStorage(CastMember.metKey) private var met = ""

    var body: some View {
        let friends = CastMember.company(at: level, turn: turn, count: isHigh ? 1 : 2, met: CastMember.met(in: met)), high = tall * frame.unit, wide = min(frame.size.width, 560)
        CastView(friends.enumerated().map { index, friend in .init(member: friend, x: index == 0 ? 0.115 : 0.885, tall: 0.94 * friend.stature, turned: index == 1) }, arrives: true, answers: false, plenty: 10, room: 0.4, frameRate: PowerSaving.backdropFrameRate)
            .frame(width: wide, height: high)
            .position(x: frame.middle, y: isHigh ? frame.top + 150 * frame.unit : frame.menuTop + 10 * frame.unit - high / 2)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
