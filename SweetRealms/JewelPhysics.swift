import CoreGraphics
import Foundation
import GameCore

/// Moves the jewels of one board as a single, continuous simulation.
///
/// Everything is measured in cells: a jewel resting in the bottom row has height 0
/// and the top row has height 7. Each column is a stack of bodies. A jewel holds up
/// whatever sits on it until the instant it is cleared, so columns begin to fall
/// exactly where and when an effect reaches them. The rules decide *what* ends up
/// where; this type only decides how it gets there.
struct JewelPhysics {
    enum Tuning {
        static let gravity: CGFloat = 58
        static let terminalSpeed: CGFloat = 19
        static let bounce: CGFloat = 0.26
        static let quietSpeed: CGFloat = 2.4
        /// A jewel hangs for a moment before following the one below it.
        static let reaction: CGFloat = 0.022
        static let substep: CGFloat = 1 / 240
    }

    struct Body {
        /// `nil` for an obstacle that still holds its column up until it breaks.
        let identity: GemIdentity?
        var segment: Int
        var rest: CGFloat
        var height: CGFloat
        var speed: CGFloat = 0
        var hang: CGFloat = 0
        var isResting = true
        /// Simulation time at which this body is cleared.
        var clearsAt: TimeInterval?
        /// Newcomers appear as they pass below this height.
        var mouth: CGFloat?
        // Springs: squash on landing, sideways push from blasts, and tilt.
        var squash: CGFloat = 0, squashSpeed: CGFloat = 0
        var push = CGPoint.zero, pushSpeed = CGVector(dx: 0, dy: 0)
        var tilt: CGFloat = 0, tiltSpeed: CGFloat = 0

        var isStill: Bool {
            clearsAt == nil && isResting && abs(height - rest) < 0.002 && abs(squash) < 0.004 && abs(squashSpeed) < 0.10
                && hypot(push.x, push.y) < 0.004 && hypot(pushSpeed.dx, pushSpeed.dy) < 0.10
                && abs(tilt) < 0.006 && abs(tiltSpeed) < 0.10
        }
    }

    struct Pose {
        var height: CGFloat, offset: CGPoint, xScale: CGFloat, yScale: CGFloat, rotation: CGFloat, alpha: CGFloat
    }

    enum Event: Equatable {
        case cleared(GemIdentity)
        /// Touched down on wood or on another jewel at `height`.
        case landed(column: Int, height: CGFloat, speed: CGFloat)
    }

    private(set) var columns: [[Body]] = Array(repeating: [], count: GameEngine.size)
    private(set) var clock: TimeInterval = 0
    private var remainder: CGFloat = 0
    private(set) var isActive = false
    /// Columns wait here until the last effect has passed, so a power-up never
    /// flies over jewels that arrived after its strike.
    private var releases = [TimeInterval](repeating: 0, count: GameEngine.size)

    static func height(ofRow row: Int) -> CGFloat { CGFloat(GameEngine.size - 1 - row) }

    /// Starts one wave. `clears` gives the delay before each cell empties;
    /// `openings` lists obstacles that break and the delay before they do.
    mutating func begin(before: [[Gem?]], after: [[Gem?]], blockers: Set<GridPoint>,
                        clears: [GridPoint: TimeInterval], openings: [GridPoint: TimeInterval] = [:], holds: [Int: TimeInterval] = [:]) {
        releases = (0..<GameEngine.size).map { clock + (holds[$0] ?? 0) }
        var known: [GemIdentity: Body] = [:]
        for body in columns.joined() { if let identity = body.identity, body.clearsAt == nil { known[identity] = body } }
        let size = GameEngine.size
        for column in 0..<size {
            var segments = [Int](repeating: 0, count: size), mouths: [Int: CGFloat] = [:], segment = 0
            for row in 0..<size {
                if blockers.contains(GridPoint(row: row, column: column)) { segment += 1; segments[row] = -1; continue }
                segments[row] = segment
                mouths[segment] = max(mouths[segment] ?? -1, Self.height(ofRow: row))
            }
            var goal: [GemIdentity: Int] = [:]
            for row in 0..<size { if let gem = after[row][column] { goal[gem.id] = row } }

            var stack: [Body] = [], placed = Set<GemIdentity>()
            for row in (0..<size).reversed() {
                let point = GridPoint(row: row, column: column), here = Self.height(ofRow: row)
                if let delay = openings[point] {
                    stack.append(Body(identity: nil, segment: segments[row], rest: here, height: here, clearsAt: clock + delay))
                }
                guard let gem = before[row][column] else { continue }
                if blockers.contains(point) {
                    // A held jewel stays in place and carries the column above it.
                    var body = known[gem.id] ?? Body(identity: gem.id, segment: -1 - row, rest: here, height: here)
                    body.segment = -1 - row
                    body.rest = here
                    body.height = here
                    body.speed = 0
                    body.isResting = true
                    body.mouth = nil
                    placed.insert(gem.id)
                    stack.append(body)
                    continue
                }
                var body = known[gem.id] ?? Body(identity: gem.id, segment: segments[row], rest: here, height: here)
                if abs(body.rest - here) > 0.01 { body.height = here; body.speed = 0; body.isResting = true }
                body.segment = segments[row]
                body.mouth = nil
                placed.insert(gem.id)
                if let delay = clears[point] {
                    body.clearsAt = clock + delay
                    body.rest = here
                } else {
                    body.rest = goal[gem.id].map(Self.height(ofRow:)) ?? here
                }
                stack.append(body)
            }
            // New jewels queue above the opening they fall through.
            var newcomers: [Int: [Body]] = [:]
            for row in (0..<size).reversed() {
                guard let gem = after[row][column], !placed.contains(gem.id) else { continue }
                let lane = segments[row], mouth = mouths[lane] ?? 7
                let order = CGFloat(newcomers[lane]?.count ?? 0)
                newcomers[lane, default: []].append(Body(identity: gem.id, segment: lane, rest: Self.height(ofRow: row),
                                                        height: mouth + 1 + order, mouth: mouth))
            }
            for (lane, bodies) in newcomers {
                let index = (stack.lastIndex { $0.segment == lane }).map { $0 + 1 }
                    ?? (stack.firstIndex { $0.segment >= 0 && $0.segment < lane } ?? stack.count)
                stack.insert(contentsOf: bodies, at: index)
            }
            columns[column] = stack
        }
        isActive = true
    }

    /// Drops all motion; the next wave starts from resting jewels.
    mutating func reset() {
        columns = Array(repeating: [], count: GameEngine.size)
        remainder = 0
        isActive = false
    }

    /// Advances the simulation in fixed steps, so it behaves the same at any frame rate.
    mutating func advance(_ elapsed: TimeInterval) -> [Event] {
        guard isActive else { return [] }
        var events: [Event] = []
        remainder += CGFloat(min(max(0, elapsed), 1 / 15))
        while remainder >= Tuning.substep {
            remainder -= Tuning.substep
            clock += TimeInterval(Tuning.substep)
            for column in columns.indices { stepColumn(column, Tuning.substep, &events) }
        }
        if columns.allSatisfy({ $0.allSatisfy(\.isStill) }) { isActive = false }
        return events
    }

    private mutating func stepColumn(_ column: Int, _ h: CGFloat, _ events: inout [Event]) {
        var index = 0
        while index < columns[column].count {
            if let time = columns[column][index].clearsAt, clock >= time {
                if let identity = columns[column][index].identity { events.append(.cleared(identity)) }
                columns[column].remove(at: index)
                continue
            }
            var body = columns[column][index]
            if body.clearsAt == nil {
                var floor = body.rest, floorSpeed: CGFloat = 0
                if index > 0 {
                    let below = columns[column][index - 1]
                    if below.segment == body.segment, below.height + 1 > floor { floor = below.height + 1; floorSpeed = below.speed }
                }
                let isHeld = clock < releases[column]
                if body.isResting, isHeld {
                    body.speed = 0
                } else if body.isResting, body.height > floor + 0.001 {
                    body.isResting = false
                    body.hang = Tuning.reaction * (0.8 + 0.4 * CGFloat((column * 5 + index * 3) % 7) / 6)
                }
                if body.isResting {
                    if !isHeld { body.height = floor }
                    body.speed = 0
                } else if body.hang > 0 {
                    body.hang -= h
                } else {
                    body.speed = max(-Tuning.terminalSpeed, body.speed - Tuning.gravity * h)
                    body.height += body.speed * h
                    if body.height <= floor {
                        body.height = floor
                        let impact = floorSpeed - body.speed
                        if impact > 0 {
                            if impact > Tuning.quietSpeed {
                                body.squashSpeed += impact * 0.62
                                body.tiltSpeed += impact * 0.05 * (column.isMultiple(of: 2) ? 1 : -1)
                                if floor == body.rest {
                                    body.speed = impact * Tuning.bounce
                                    if impact > 5 { events.append(.landed(column: column, height: floor, speed: impact)) }
                                } else {
                                    // Caught by a jewel that is still moving: it takes the blow and
                                    // stops rising, so a stack always loses energy.
                                    body.speed = min(0, floorSpeed)
                                    columns[column][index - 1].speed = min(0, floorSpeed)
                                    columns[column][index - 1].squashSpeed += impact * 0.25
                                }
                            } else {
                                body.speed = min(0, floorSpeed)
                                body.isResting = floor == body.rest
                            }
                        }
                    }
                }
            }
            Self.spring(&body.squash, &body.squashSpeed, stiffness: 1500, damping: 23, h)
            Self.spring(&body.push.x, &body.pushSpeed.dx, stiffness: 620, damping: 15, h)
            Self.spring(&body.push.y, &body.pushSpeed.dy, stiffness: 620, damping: 15, h)
            Self.spring(&body.tilt, &body.tiltSpeed, stiffness: 520, damping: 12, h)
            columns[column][index] = body
            index += 1
        }
    }

    private static func spring(_ value: inout CGFloat, _ speed: inout CGFloat, stiffness: CGFloat, damping: CGFloat, _ h: CGFloat) {
        speed += (-stiffness * value - damping * speed) * h
        value += speed * h
    }

    /// A shock wave shoves nearby jewels outward; their springs pull them back.
    /// `center` is (column, height) in cells.
    mutating func shove(from center: CGPoint, radius: CGFloat, strength: CGFloat) {
        for column in columns.indices {
            for index in columns[column].indices {
                let dx = CGFloat(column) - center.x, dy = columns[column][index].height - center.y
                let distance = hypot(dx, dy)
                guard distance < radius else { continue }
                let force = strength * (1 - distance / radius), reach = max(0.35, distance)
                columns[column][index].pushSpeed.dx += dx / reach * force
                columns[column][index].pushSpeed.dy += dy / reach * force
                columns[column][index].tiltSpeed += (dx >= 0 ? -1 : 1) * force * 0.35
            }
        }
        isActive = true
    }

    /// A steady pull towards something that gathers its power, with a turn to it: the jewels lean in, swing round and are
    /// let go. Their springs hold them. Negative `pull` presses them away.
    mutating func draw(towards center: CGPoint, radius: CGFloat, pull: CGFloat, swirl: CGFloat, over elapsed: TimeInterval) {
        let dt = CGFloat(min(max(0, elapsed), 1 / 15))
        for column in columns.indices {
            for index in columns[column].indices where columns[column][index].isResting && columns[column][index].segment >= 0 {
                let dx = CGFloat(column) - center.x, dy = columns[column][index].height - center.y, distance = hypot(dx, dy)
                guard distance < radius else { continue }
                let share = (1 - distance / radius) * min(1, distance / 0.9), reach = max(0.35, distance)
                columns[column][index].pushSpeed.dx += (-dx * pull + dy * swirl) / reach * share * dt
                columns[column][index].pushSpeed.dy += (-dy * pull - dx * swirl) / reach * share * dt
                columns[column][index].tiltSpeed -= (swirl * 0.8 + (dx >= 0 ? -1 : 1) * pull * 0.3) * share * dt
            }
        }
        isActive = true
    }

    /// Takes over a board that has not moved yet, so that forces can reach its jewels.
    mutating func seat(_ board: [[Gem?]], held: Set<GridPoint>) {
        guard columns.allSatisfy(\.isEmpty) else { return }
        begin(before: board, after: board, blockers: held, clears: [:])
    }

    /// Gives one jewel a jelly-like jolt, used when a power-up is born in place.
    mutating func jolt(_ identity: GemIdentity, squash: CGFloat) {
        for column in columns.indices {
            for index in columns[column].indices where columns[column][index].identity == identity {
                columns[column][index].squashSpeed += squash
                isActive = true
            }
        }
    }

    /// True once every jewel has arrived; small springs may still be ringing.
    var hasSettled: Bool {
        columns.allSatisfy { stack in
            stack.allSatisfy { $0.clearsAt == nil && abs($0.height - $0.rest) < 0.05 && abs($0.speed) < 3.2 }
        }
    }

    static func pose(of body: Body) -> Pose {
        let stretch = body.isResting ? 0 : min(0.12, abs(body.speed) / Tuning.terminalSpeed * 0.12)
        let squash = min(0.34, max(-0.26, body.squash))
        var alpha: CGFloat = 1
        if let mouth = body.mouth { alpha = min(1, max(0, (mouth + 0.72 - body.height) / 0.42)) }
        return Pose(height: body.height, offset: body.push, xScale: 1 + squash * 0.85 - stretch * 0.6,
                    yScale: 1 - squash + stretch, rotation: min(0.5, max(-0.5, body.tilt)), alpha: alpha)
    }
}
