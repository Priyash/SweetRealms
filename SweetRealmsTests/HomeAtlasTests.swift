import GameCore
import SpriteKit
import XCTest
@testable import SweetRealms

@MainActor
final class HomeAtlasTests: XCTestCase {
    private func fresh() -> (GameSession, UserDefaults) {
        let defaults = UserDefaults(suiteName: "HomeAtlasTests.\(UUID().uuidString)")!
        return (GameSession(defaults: defaults), defaults)
    }

    /// The pointer always shows the prize that was paid, wherever the wheel stood before.
    func testTheWheelStopsOnThePrizeItPaid() {
        for slice in LuckyWheel.slices.indices {
            for start in [0.0, 47, 133, 291, 359.5] {
                for nudge in [-1.0, -0.4, 0, 0.7, 1] {
                    let run = WheelRun(from: start, slice: slice, nudge: nudge)
                    XCTAssertEqual(WheelRun.slice(under: run.angle(at: WheelRun.time)), slice)
                    XCTAssertGreaterThan(run.to - run.from, 360 * 5)
                    var last = run.angle(at: 0.35), speed = Double.infinity
                    for tick in 1...300 {
                        let now = run.angle(at: 0.35 + Double(tick) / 60)
                        XCTAssertGreaterThanOrEqual(now, last - 0.0001, "It never turns back.")
                        XCTAssertLessThanOrEqual(now - last, speed + 0.0001, "Friction only slows it.")
                        speed = now - last
                        last = now
                    }
                }
            }
        }
    }

    func testOneFreeSpinADayAndEveryPrizeArrives() {
        for (index, prize) in LuckyWheel.slices.enumerated() {
            let (game, defaults) = fresh(), coins = game.coins, diamonds = game.diamonds
            var before = 0
            if case .booster(let booster) = prize { before = game.stock(of: booster) }
            XCTAssertTrue(game.canSpinWheel)
            XCTAssertEqual(game.spinLuckyWheel(landing: index), index)
            switch prize {
            case .coins(let amount): XCTAssertEqual(game.coins, coins + amount)
            case .diamonds(let amount): XCTAssertEqual(game.diamonds, diamonds + amount)
            case .booster(let booster): XCTAssertEqual(game.stock(of: booster), before + 1)
            case .endless: XCTAssertTrue(game.hasEndlessLives)
            }
            XCTAssertFalse(game.canSpinWheel)
            XCTAssertNil(game.spinLuckyWheel(landing: index), "No second turn today.")
            XCTAssertFalse(GameSession(defaults: defaults).canSpinWheel, "Nor after the app was closed.")
        }
    }

    func testTheSevenDaysTickOffOneByOne() {
        let (game, _) = fresh()
        XCTAssertEqual(game.dailyDaysCollected, 0)
        game.claimDailyReward()
        XCTAssertEqual(game.dailyDaysCollected, 1)
        XCTAssertFalse(game.canClaimDailyReward)
    }

    func testTheFoxLeapsAndComesToRest() {
        var hop = FoxHop(), top: CGFloat = 0
        hop.start()
        for _ in 0..<240 { hop.advance(0.0167); top = max(top, hop.height); XCTAssertGreaterThanOrEqual(hop.height, 0) }
        XCTAssertGreaterThan(top, 24)
        XCTAssertLessThan(top, FoxRig.home.margin, "His ears stay in the picture.")
        XCTAssertTrue(hop.isResting)
        XCTAssertEqual(hop.stretch, 0, accuracy: 0.01)
    }

    /// Four minutes with the fox, fingers included: the net never folds, his feet stay down, and every mood has its turn.
    func testTheHomeFoxPlaysForMinutesWithoutTearing() {
        var actor = FoxActor(seed: 12), air = FoxAir(room: 84), dice = CastDice(3), seen: [FoxAct] = [], thrown = 0, open = 0, frames = 0
        let net = FoxMesh.net(HomeFoxScene.painting), across = FoxMesh.columns + 1, rig = HomeFoxScene.rig
        for tick in 0..<(240 * 30) {
            if tick % 1_010 == 1_009, tick < 5_000 { actor.poke() }
            actor.advance(0.0333)
            if seen.last != actor.act { seen.append(actor.act) }
            for item in actor.news { thrown += item.count; air.toss(item.what, count: item.count, at: item.place, dice: &dice) }
            air.advance(0.0333)
            XCTAssertLessThan(actor.hop.height, HomeFoxScene.margin)
            frames += 1
            if actor.face.left < 0.5 { open += 1 }
            guard tick % 5 == 0 else { continue }
            let bent = net.map { FoxMesh.bend($0, rig, actor.pose) }
            for index in net.indices {
                if index % across > 0 { XCTAssertGreaterThan(bent[index].x, bent[index - 1].x, "\(actor.act) folds sideways") }
                if index >= across { XCTAssertLessThan(bent[index].y, bent[index - across].y, "\(actor.act) folds over") }
            }
        }
        XCTAssertEqual(Set(seen.map { "\($0)" }).count, FoxAct.allCases.count, "\(FoxAct.allCases.filter { !seen.contains($0) })")
        XCTAssertGreaterThan(thrown, 200)
        XCTAssertGreaterThan(Double(open) / Double(frames), 0.70, "Most of the time his eyes are open.")
    }

    func testPetalsStayInTheirRoomAndGiveWay() {
        var dice = CastDice(9), field = PetalFall(count: 16, room: CGRect(x: 0, y: 0, width: 780, height: 1_300)) { dice.roll(0...1) }
        for tick in 0..<3_600 {
            if tick % 200 == 0 { field.blow(from: CGPoint(x: 390, y: 600), power: 420) }
            field.advance(0.0167, wind: CGVector(dx: 30, dy: 0))
            for petal in field.petals { XCTAssertTrue(petal.place.x >= -1 && petal.place.x <= 781 && petal.place.y >= -1 && petal.place.y <= 1_301) }
        }
    }

    func testTheBarOfCountsPoursAndClearsItself() {
        let stage = HudStage(size: CGSize(width: 432, height: 65))
        stage.didMove(to: SKView())
        for _ in 0..<6 { stage.pour(0); stage.pour(1) }
        XCTAssertGreaterThan(stage.alive, 40)
        for _ in 0..<600 { stage.advance(0.0167) }
        XCTAssertLessThan(stage.alive, 12, "Only its own quiet sparks are left.")
    }

    /// On the board nobody touches the jewels, the bar or the edge of the screen, whatever they do.
    func testFriendsStayBetweenTheBoardAndTheBar() {
        for member in CastMember.allCases {
            let figure = CastNode(member, height: 100, seed: 7)
            figure.room = CastMember.boardRoom
            figure.hasWhims = false
            figure.measures = true
            var time = 1.0
            for act in [CastMember.Act.idle, .cheer, .magic, .laugh, .worried, .surprised] {
                figure.feel(act, for: 2.1)
                for _ in 0..<200 { time += 1.0 / 60; figure.tick(time) }
            }
            XCTAssertLessThanOrEqual(figure.reached.maxY, member.reach.up + 0.03, "\(member)")
            XCTAssertLessThanOrEqual(max(-figure.reached.minX, figure.reached.maxX), member.reach.side + 0.03, "\(member)")
            for size in [CGSize(width: 375, height: 647), CGSize(width: 393, height: 759), CGSize(width: 440, height: 863)] {
                let layout = PlayLayout(size: size, below: 34), stand = layout.standing(member), high = stand.tall * stand.frame.height
                XCTAssertLessThanOrEqual(high * (member.reach.up + CastMember.footing), layout.masterFrame.height + 0.5)
                XCTAssertLessThanOrEqual(stand.frame.width, size.width * 0.45)
            }
        }
    }

    /// The quest of a kingdom is its stars. When it is done the animal comes, and the coins are paid once.
    func testAnAnimalJoinsWhenItsKingdomsQuestIsDone() {
        let (game, defaults) = fresh()
        XCTAssertEqual(game.friendsMet, [])
        XCTAssertEqual(game.friendQuests.count, 5)
        game.absorb(PlayerBackup(highestLevel: 3, stars: [1: 3, 2: 1]))
        XCTAssertEqual(game.friendsMet, [.petal])
        XCTAssertEqual(CastMember.met(in: defaults.string(forKey: CastMember.metKey) ?? ""), [.petal])
        XCTAssertEqual(game.friendQuests.first { $0.id == "friend.nova" }?.progress, 4)
        XCTAssertEqual(game.friendToMeet, .petal, "The map introduces the friend once.")
        game.greetFriends()
        XCTAssertNil(game.friendToMeet)
        let coins = game.coins
        XCTAssertTrue(game.claimQuest("friend.petal"))
        XCTAssertEqual(game.coins, coins + GameSession.friendCoins)
        XCTAssertFalse(game.claimQuest("friend.petal"))
        XCTAssertFalse(game.claimQuest("friend.skye"), "Not done yet.")
        game.absorb(PlayerBackup(highestLevel: 31, stars: Dictionary(uniqueKeysWithValues: (1...30).map { ($0, 3) })))
        XCTAssertEqual(game.friendsMet, CastMember.animals)
    }

    /// From the small iPhone SE to the largest: nothing on Home lies on its neighbour.
    func testNothingOnHomeTouchesItsNeighbourOnAnyPhone() {
        let phones: [(CGSize, CGFloat, CGFloat)] = [(CGSize(width: 375, height: 667), 20, 0), (CGSize(width: 375, height: 812), 50, 34), (CGSize(width: 390, height: 844), 47, 34), (CGSize(width: 393, height: 852), 59, 34),
                                                    (CGSize(width: 402, height: 874), 62, 34), (CGSize(width: 420, height: 912), 68, 34), (CGSize(width: 430, height: 932), 59, 34), (CGSize(width: 440, height: 956), 62, 34)]
        for (size, top, bottom) in phones {
            let frame = GardenFrame(size: size, top: top, bottom: bottom), plan = HomePlan(frame), hud = frame.hud + HudArt.height(for: frame.hudWidth) / 2
            let left = (0..<3).map { plan.place($0, isLeft: true) }, right = (0..<4).map { plan.place($0, isLeft: false) }
            for column in [left, right] { for (a, b) in zip(column, column.dropFirst()) { XCTAssertLessThanOrEqual(a.maxY, b.minY + 1, "\(size)") } }
            XCTAssertLessThanOrEqual(plan.avatar.maxY, left[0].minY + 6, "\(size) avatar")
            XCTAssertGreaterThanOrEqual(right[0].minY, hud - 2, "\(size) bar")
            XCTAssertLessThanOrEqual(left[2].maxY, plan.foxBody.minY + 14, "\(size) fox")
            XCTAssertLessThanOrEqual(plan.logo.maxX, right[0].minX + 12, "\(size) name")
            XCTAssertFalse(plan.flag.insetBy(dx: 2, dy: plan.flag.height * 0.09).intersects(right[3]), "\(size) flag")
            XCTAssertLessThan(plan.flag.maxY, plan.play.minY, "\(size) flag and button")
            XCTAssertLessThan(right[3].maxY, plan.play.minY, "\(size) places and button")
            XCTAssertLessThanOrEqual(plan.play.maxY + plan.row, frame.menuTop, "\(size) menu")
        }
    }

    /// On the map a friend sleeps in its bubble; the finished quest breaks it, and nothing is left behind.
    func testABubbleOnTheMapBreaksAndTheFriendIsFree() {
        @MainActor func count(_ node: SKNode) -> Int { 1 + node.children.reduce(0) { $0 + count($1) } }
        let scene = AtlasScene(size: CGSize(width: 440, height: 956))
        scene.configure(AtlasProgress(currentLevel: 22, highestUnlocked: 22, met: [.petal, .nova], quests: [.skye: "9/9", .pip: "0/6", .hoot: "0/15"]))
        scene.didMove(to: SKView())
        XCTAssertEqual(scene.sleepers, [.skye, .pip, .hoot])
        let before = count(scene)
        scene.free(.skye)
        scene.free(.petal)
        for tick in 0..<240 { scene.update(1 + Double(tick) / 60) }
        XCTAssertEqual(scene.sleepers, [.pip, .hoot])
        // The air over the map fills with its own stars and bubbles meanwhile; nothing else may be left.
        XCTAssertLessThan(count(scene), before + 40 + AtlasAir.most(.full) + 60)
    }

    func testTheFoxHasTheResultAndCollectionPagesToHimself() {
        for level in 1...90 { for turn in 0..<4 { XCTAssertFalse(CastMember.company(at: level, turn: turn, count: 3, met: CastMember.animals).contains(.spark)) } }
    }

    /// SpriteKit divides nets again by itself and overruns its own buffer with it, so everything that bends must say no to that.
    func testBendingPicturesAreNeverDividedAgain() {
        @MainActor func check(_ node: SKNode, _ name: String) -> Int {
            var count = 0
            if let sprite = node as? SKSpriteNode, sprite.warpGeometry != nil { let levels = sprite.subdivisionLevels; XCTAssertEqual(levels, 0, name); count = 1 }
            return node.children.reduce(count) { $0 + check($1, name) }
        }
        let fox = HomeFoxScene(size: CGSize(width: 436, height: 412)), view = SKView()
        fox.didMove(to: view)
        fox.show(unit: 0.9)
        for step in 0..<60 { fox.update(Double(step) / 30) }
        XCTAssertGreaterThan(check(fox, "Home fox"), 0)
    }

    // MARK: Level stations and the living map (28 December)

    /// A crown means a boss, a gem means a milestone, and neither says anything about stars.
    func testLevelMarksComeFromTheLevelsThemselves() {
        for level in 1...150 {
            let plan = LevelDesign.config(for: level), mark = LevelMark.of(level)
            XCTAssertEqual(mark == .boss, plan.role == .boss, "level \(level)")
            if mark == .milestone { XCTAssertTrue(plan.introduces != nil || level.isMultiple(of: 10), "level \(level)") }
        }
        for level in [10, 20, 30, 40, 50, 90, 150] { XCTAssertEqual(LevelMark.of(level), .boss) }
        XCTAssertNil(LevelMark.of(1))
        XCTAssertNil(LevelMark.of(24))
    }

    func testStationsShowOnlyStarsThatWereWon() {
        let scene = AtlasScene(size: CGSize(width: 440, height: 956)), view = SKView()
        scene.didMove(to: view)
        scene.configure(AtlasProgress(currentLevel: 5, highestUnlocked: 5, stars: [1: 3, 2: 1, 3: 2]))
        XCTAssertEqual((1...6).map { scene.starsShown(on: $0) }, [3, 1, 2, 0, 0, 0])
        scene.configure(AtlasProgress(currentLevel: 5, highestUnlocked: 6, stars: [1: 3, 2: 3, 3: 2, 5: 1]))
        XCTAssertEqual((1...6).map { scene.starsShown(on: $0) }, [3, 3, 2, 0, 1, 0], "earlier results stay")
    }

    func testAHotOrSavingPhoneGetsACalmerMap() {
        XCTAssertEqual(SceneryDetail.fitting(motion: false, saving: false, lowPower: false, isHot: false), .still)
        XCTAssertEqual(SceneryDetail.fitting(motion: true, saving: false, lowPower: false, isHot: false), .full)
        for load in [(true, false, false), (false, true, false), (false, false, true)] { XCTAssertEqual(SceneryDetail.fitting(motion: true, saving: load.0, lowPower: load.1, isHot: load.2), .light) }
        let world = SKNode(), life = AtlasLife()
        var counts: [Int] = []
        for detail in [SceneryDetail.still, .light, .full] {
            world.removeAllChildren()
            life.build(on: world, reached: 50, detail: detail)
            counts.append(life.count)
        }
        XCTAssertEqual(counts, counts.sorted())
        XCTAssertEqual(counts[0], AtlasLandmark.all.count, "nothing travels while the map rests")
    }

    func testNothingOnTheMapMovesInStep() {
        for kind in 0..<12 {
            let paces = AtlasLandmark.all.indices.map { AtlasLandmark.pace($0, kind, from: 1, to: 2) }.sorted()
            for (left, right) in zip(paces, paces.dropFirst()) { XCTAssertGreaterThan(right - left, 0.004) }
        }
        XCTAssertEqual(Set(SkyVoyage.all.map(\.crossing)).count, SkyVoyage.all.count)
    }

    /// Landmarks may never lie over a level: its number and its stars are always readable.
    func testLandmarksLeaveTheLevelsFree() {
        for mark in AtlasLandmark.all {
            let art = RealmArt.texture(mark.art).size(), tall = mark.width * art.height / art.width
            let piece = CGRect(x: mark.foot.x - mark.width * 0.4, y: mark.foot.y, width: mark.width * 0.8, height: tall * 0.96)
            for level in 1...30 {
                let place = AtlasWorld.position(of: level), size = AtlasWorld.nodeSize(of: level), station = CGRect(x: place.x - size * 0.60, y: place.y - size * 0.47, width: size * 1.2, height: size * 0.94)
                XCTAssertFalse(piece.intersects(station), "\(mark.art) and level \(level)")
            }
        }
    }

    func testRemindersAreFewAndNeverAtNight() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Kolkata"))
        for hour in 0..<24 {
            let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: hour, minute: 20)))
            let notes = ReminderNote.plan(at: now, missingHearts: 5, secondsToNextHeart: 900, hasEndlessLives: false, treasureIsWaiting: false, calendar: calendar)
            XCTAssertEqual(notes.count, 2)
            for note in notes {
                XCTAssertGreaterThan(note.date, now)
                XCTAssertTrue((9..<21).contains(calendar.component(.hour, from: note.date)), "\(note.date)")
            }
        }
        XCTAssertEqual(ReminderNote.plan(at: .now, missingHearts: 0, secondsToNextHeart: 0, hasEndlessLives: false, treasureIsWaiting: true).map(\.id), [ReminderNote.treasure])
        XCTAssertEqual(ReminderNote.plan(at: .now, missingHearts: 4, secondsToNextHeart: 0, hasEndlessLives: true, treasureIsWaiting: true).map(\.id), [ReminderNote.treasure])
    }

    /// The map's own physics: springs that settle, a hop that comes down again, and air that keeps to its rules.
    func testSpringsSettleAtEveryFrameRate() {
        for pace in [24.0, 60, 120] {
            var spring = MeshBody.bush.spring
            spring.speed = 3
            var most: CGFloat = 0
            for _ in 0..<Int(pace * 6) { spring.move(CGFloat(1 / pace), towards: 0); most = max(most, abs(spring.place)) }
            XCTAssertGreaterThan(most, 0.15)
            XCTAssertLessThan(most, 0.45)
            XCTAssertEqual(spring.place, 0, accuracy: 0.004, "\(pace) frames a second")
        }
    }

    func testNetsStayWholeAndNeverStandStill() {
        for body in [MeshBody.beast, .bush, .lily, .jelly, .ray, .bird, .whale, .branch(fromRight: true), .curtain] {
            let cells = body.cells
            var last: [CGPoint] = []
            for frame in 0..<240 {
                let pose = MeshPose(clock: CGFloat(frame) / 30, seed: 0.37, bend: 0.2, squash: -0.1, alarm: 0.5)
                let points = (0...cells.rows).flatMap { row in (0...cells.columns).map { pose.place(CGPoint(x: CGFloat($0) / CGFloat(cells.columns), y: CGFloat(row) / CGFloat(cells.rows)), of: body) } }
                for row in 0...cells.rows { for column in 0..<cells.columns { XCTAssertLessThan(points[row * (cells.columns + 1) + column].x, points[row * (cells.columns + 1) + column + 1].x, "\(body) folds over itself") } }
                XCTAssertTrue(points.allSatisfy { $0.x > -0.8 && $0.x < 1.8 && $0.y > -0.6 && $0.y < 1.6 }, "\(body)")
                if !last.isEmpty {
                    let steps = zip(points, last).map { hypot($0.x - $1.x, $0.y - $1.y) }
                    XCTAssertGreaterThan(steps.max() ?? 0, 0.000_01, "\(body) stands still")
                    XCTAssertLessThan(steps.max() ?? 1, 0.09, "\(body) jumps")
                }
                last = points
            }
        }
    }

    func testAirFollowsItsRules() {
        let still = CGVector(dx: 0, dy: 0), stone = AtlasMote.Stone(place: CGPoint(x: 100, y: 100), reach: 40)
        func fly(_ kind: AtlasMote.Kind, from place: CGPoint, stones: [AtlasMote.Stone] = [], seconds: Int = 4, watch: (AtlasMote) -> Void = { _ in }) -> AtlasMote {
            var mote = AtlasMote(kind: kind, place: place, speed: still, size: 10, life: 60)
            for _ in 0..<(seconds * 60) { mote.move(1 / 60, wind: still, stones: stones); watch(mote) }
            return mote
        }
        XCTAssertLessThan(fly(.snow, from: CGPoint(x: 0, y: 300)).place.y, 240, "Snow falls.")
        XCTAssertGreaterThan(fly(.bubble, from: CGPoint(x: 0, y: 0)).place.y, 60, "Bubbles rise.")
        XCTAssertGreaterThan(fly(.ember, from: CGPoint(x: 0, y: 0)).place.y, 80, "Sparks rise with the heat.")
        var lay = false
        _ = fly(.snow, from: CGPoint(x: 100, y: 190), stones: [stone], seconds: 8) { mote in
            lay = lay || mote.rests > 0
            XCTAssertGreaterThan(hypot(mote.place.x - 100, (mote.place.y - 100) * 1.35), 33, "Nothing flies through a station.")
        }
        XCTAssertTrue(lay, "Snow lies on a station for a moment.")
        var cinder = AtlasMote(kind: .cinder, place: .zero, speed: CGVector(dx: 20, dy: 120), size: 6, life: 9)
        cinder.ground = -5
        var bounced = false
        for _ in 0..<240 { let before = cinder.speed.dy; cinder.move(1 / 60, wind: still, stones: []); if before < 0, cinder.speed.dy > 0 { bounced = true } }
        XCTAssertTrue(bounced)
        XCTAssertGreaterThanOrEqual(cinder.place.y, -5.001)
    }

    func testAJellyfishSwimsNearItsHome() {
        for start in Swimmer.all {
            var swimmer = start, shut: CGFloat = 0, low: CGFloat = 0, high: CGFloat = 0
            for frame in 0..<3_600 {
                let next = MeshPose.pulse(CGFloat(frame) / 60, 0.2)
                swimmer.move(1 / 60, shut: next, before: shut, wind: CGVector(dx: 12, dy: 0))
                shut = next
                low = min(low, swimmer.place.y - start.home.y)
                high = max(high, swimmer.place.y - start.home.y)
                XCTAssertLessThan(hypot(swimmer.place.x - start.home.x, swimmer.place.y - start.home.y), start.roam * 1.6)
            }
            XCTAssertGreaterThan(high - low, 3, "It really swims.")
        }
    }

    func testThePlayersAirIsFullButNeverCrowded() {
        let air = AtlasAir(seed: 5), world = SKNode()
        for detail in [SceneryDetail.still, .light, .full] {
            air.build(on: world, detail: detail)
            for _ in 0..<600 { air.live(1 / 60, over: 2_720...3_540, travel: 0, stones: [], realm: { _ in .ember }, isAwake: { _ in true }) }
            XCTAssertLessThanOrEqual(air.count, AtlasAir.most(detail) + 60)
            XCTAssertGreaterThanOrEqual(air.count, AtlasAir.most(detail) * 3 / 4)
        }
    }

    /// Five kingdoms, one above the other, each with its ten levels, its sign and its gate.
    func testFiveKingdomsStandOnOneRoad() {
        XCTAssertEqual(AtlasRealm.allCases.count * 10, Journey.length)
        for (below, above) in zip(AtlasRealm.allCases, AtlasRealm.allCases.dropFirst()) {
            XCTAssertLessThan(AtlasWorld.realms[below]!.base, AtlasWorld.realms[above]!.base)
            let gate = AtlasWorld.gates[above.rawValue]!
            XCTAssertGreaterThan(gate.y, AtlasWorld.position(of: below.levels.upperBound).y)
            XCTAssertLessThan(gate.y, AtlasWorld.position(of: above.levels.lowerBound).y)
        }
        XCTAssertGreaterThan(AtlasWorld.height, AtlasWorld.realms[.ember]!.landTop)
    }

    /// Every road between two kingdoms starts at the last level below, leads over its bridge and through its portal, and ends at the first level above.
    func testRoadsBetweenKingdomsLeadFromStationToStation() {
        for realm in AtlasRealm.allCases.dropFirst() {
            guard let plan = CrossingPlan.into(realm) else { XCTFail("No road into \(realm)"); continue }
            let path = CrossingPath(AtlasWorld.smooth(plan.points, segments: 10)), first = AtlasWorld.position(of: realm.levels.lowerBound - 1), last = AtlasWorld.position(of: realm.levels.lowerBound)
            XCTAssertLessThan(hypot(path.at(0).place.x - first.x, path.at(0).place.y - first.y), 1)
            XCTAssertLessThan(hypot(path.at(1).place.x - last.x, path.at(1).place.y - last.y), 1)
            for step in 0...100 {
                let (place, along) = path.at(CGFloat(step) / 100)
                XCTAssertTrue((8...(AtlasWorld.width - 8)).contains(place.x), "The road into \(realm) leaves the screen")
                XCTAssertEqual(hypot(along.dx, along.dy), 1, accuracy: 0.01)
            }
            let gate = path.at(path.share(near: plan.portal.foot)).place
            XCTAssertLessThan(hypot(gate.x - plan.portal.foot.x, gate.y - plan.portal.foot.y), 40)
        }
    }

    func testChainsHoldAndFall() {
        var rope = ChainRope(from: CGPoint(x: -40, y: 40), to: .zero, links: 6)
        for _ in 0..<600 { rope.move(1 / 60) }
        XCTAssertEqual(rope.points[0].x, -40, accuracy: 0.5)
        for (a, b) in zip(rope.points, rope.points.dropFirst()) { XCTAssertLessThan(hypot(a.x - b.x, a.y - b.y), rope.link * 1.12, "A chain does not stretch.") }
        rope.held.removeAll()
        for _ in 0..<60 { rope.move(1 / 60) }
        XCTAssertLessThan(rope.points.map(\.y).max() ?? 0, -40, "Let go, it falls.")
    }

    /// What has not been reached is locked and hidden: no level, no friend and no name of it is on the map.
    @MainActor func testKingdomsAheadAreHiddenUntilTheyAreOpened() {
        let scene = AtlasScene(size: CGSize(width: 440, height: 956)), view = SKView()
        scene.didMove(to: view)
        for (highest, hidden) in [(1, 4), (10, 4), (11, 3), (30, 2), (41, 0), (50, 0)] {
            scene.configure(AtlasProgress(currentLevel: highest, highestUnlocked: highest))
            XCTAssertEqual(scene.sealed.count, hidden, "level \(highest)")
            for realm in AtlasRealm.allCases.dropFirst() {
                let isOpen = highest >= realm.levels.lowerBound
                XCTAssertEqual(scene.isBridgeOpen(into: realm), isOpen)
                XCTAssertEqual(scene.hasStation(for: realm.levels.lowerBound), isOpen)
            }
        }
    }

    func testEveryKingdomHasACastForItsLevelCard() {
        for realm in AtlasRealm.allCases { XCTAssertEqual(LevelStartCard.cast(in: realm).first?.member, .spark) }
    }

    /// A kingdom about to open is already painted, unseen, behind its clouds. When the lock breaks nothing is drawn anew; it only fades in.
    func testAKingdomOpensWithoutAJump() {
        let scene = AtlasScene(size: CGSize(width: 440, height: 956))
        scene.scroll(contentTop: 478 - (AtlasWorld.height - 1_420))
        scene.configure(AtlasProgress(currentLevel: 20, highestUnlocked: 20, stars: [19: 2]))
        scene.didMove(to: SKView())
        XCTAssertEqual(scene.lands.map(\.isSeen), [true, true])
        var opened: AtlasRealm?
        scene.onKingdomOpened = { opened = $0 }
        scene.configure(AtlasProgress(currentLevel: 21, highestUnlocked: 21, stars: [19: 2, 20: 3]), celebrating: 21)
        let before = scene.lands
        XCTAssertEqual(before.map(\.isSeen), [true, true, false], "the clouds still lie over the new kingdom")
        XCTAssertTrue(scene.sealed.contains(.celestial))
        XCTAssertNil(opened)
        scene.partTheClouds(over: .celestial)
        XCTAssertEqual(opened, .celestial)
        XCTAssertEqual(scene.lands.map(\.piece), before.map(\.piece), "nothing is drawn anew")
        XCTAssertEqual(scene.lands.map(\.isSeen), [true, true, true])
        XCTAssertFalse(scene.sealed.contains(.celestial))
        XCTAssertTrue(scene.sealed.contains(.sapphire))
        scene.partTheClouds(over: .celestial)
        XCTAssertEqual(scene.lands.count, 3)
    }

    /// Signs scroll with the display, up to 120 times a second; the painting keeps up while it moves and rests at 60 afterwards.
    func testTheMapHurriesOnlyWhileItMoves() {
        let scene = AtlasScene(size: CGSize(width: 440, height: 956)), view = SKView()
        scene.configure(AtlasProgress(currentLevel: 5, highestUnlocked: 5))
        view.presentScene(scene)
        scene.didMove(to: view)
        scene.update(10)
        scene.scroll(contentTop: -900)
        XCTAssertEqual(view.preferredFramesPerSecond, PowerSaving.boardFrameRate(PowerSaving.enabled))
        scene.update(10.3)
        XCTAssertEqual(view.preferredFramesPerSecond, PowerSaving.boardFrameRate(PowerSaving.enabled))
        scene.update(11)
        XCTAssertEqual(view.preferredFramesPerSecond, PowerSaving.sceneryFrameRate(PowerSaving.enabled))
    }
}
