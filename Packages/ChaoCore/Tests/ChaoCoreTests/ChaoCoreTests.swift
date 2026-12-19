import XCTest
@testable import ChaoCore

final class StatsTests: XCTestCase {
    func testSubscriptClampsToValidRange() {
        var stats = ChaoStats()
        stats[.swim] = 500
        XCTAssertEqual(stats.swim, ChaoStats.maxLevel)
        stats[.power] = -20
        XCTAssertEqual(stats.power, ChaoStats.minLevel)
    }

    func testTotalAndDominant() {
        let stats = ChaoStats(swim: 5, fly: 12, run: 30, power: 12, stamina: 3)
        XCTAssertEqual(stats.total, 62)
        XCTAssertEqual(stats.dominant, .run)
        XCTAssertEqual(stats.dominantTraitStat, .run)
    }

    func testDominantTieBreaksDeterministically() {
        let a = ChaoStats(swim: 10, fly: 10, run: 10, power: 10, stamina: 10)
        XCTAssertEqual(a.dominant, .swim)
        let b = ChaoStats(swim: 4, fly: 4, run: 20, power: 20, stamina: 4)
        XCTAssertEqual(b.dominant, .run)
    }

    func testStaminaNeverDecidesTraitType() {
        let stats = ChaoStats(swim: 3, fly: 3, run: 3, power: 3, stamina: 90)
        XCTAssertEqual(stats.dominant, .stamina)
        XCTAssertEqual(stats.dominantTraitStat, .swim)
        XCTAssertEqual(Evolution.kind(for: stats, threshold: 20), .normal)
    }

    func testGradeThresholds() {
        XCTAssertEqual(Grade.forLevel(1), .e)
        XCTAssertEqual(Grade.forLevel(9), .e)
        XCTAssertEqual(Grade.forLevel(10), .d)
        XCTAssertEqual(Grade.forLevel(20), .c)
        XCTAssertEqual(Grade.forLevel(35), .b)
        XCTAssertEqual(Grade.forLevel(50), .a)
        XCTAssertEqual(Grade.forLevel(99), .s)
        XCTAssertTrue(Grade.a > Grade.b)
    }
}

final class EvolutionTests: XCTestCase {
    func testKindFollowsDominantStat() {
        XCTAssertEqual(Evolution.kind(for: ChaoStats(swim: 40), threshold: 20), .swim)
        XCTAssertEqual(Evolution.kind(for: ChaoStats(fly: 40), threshold: 20), .fly)
        XCTAssertEqual(Evolution.kind(for: ChaoStats(run: 40), threshold: 20), .run)
        XCTAssertEqual(Evolution.kind(for: ChaoStats(power: 40), threshold: 20), .power)
    }

    func testKindIsNormalBelowThreshold() {
        XCTAssertEqual(Evolution.kind(for: ChaoStats(run: 19), threshold: 20), .normal)
    }

    func testAlignmentBuckets() {
        XCTAssertEqual(ChaoAlignment(points: 0), .neutral)
        XCTAssertEqual(ChaoAlignment(points: 19), .neutral)
        XCTAssertEqual(ChaoAlignment(points: 20), .hero)
        XCTAssertEqual(ChaoAlignment(points: -20), .dark)
        XCTAssertEqual(ChaoAlignment(points: 100), .hero)
    }

    func testChildBecomesAdultOnlyWhenOldAndStrongEnough() {
        var tuning = Tuning.default
        tuning.adultAgeHours = 10
        tuning.adultStatTotal = 30

        var young = Chao(name: "Young", stats: ChaoStats(run: 20), stage: .child, age: 5)
        XCTAssertFalse(young.checkEvolution(tuning: tuning))
        XCTAssertEqual(young.stage, .child)

        var weak = Chao(name: "Weak", stats: ChaoStats(), stage: .child, age: 20)
        XCTAssertFalse(weak.checkEvolution(tuning: tuning))

        var ready = Chao(name: "Ready", stats: ChaoStats(run: 20, stamina: 15), stage: .child, age: 20)
        XCTAssertTrue(ready.checkEvolution(tuning: tuning))
        XCTAssertEqual(ready.stage, .adult)
        XCTAssertEqual(ready.evolution.kind, .run)
        XCTAssertEqual(ready.evolution.tier, 1)
    }

    func testEvolutionDisplayNames() {
        XCTAssertEqual(Evolution(kind: .swim, alignment: .hero, tier: 1).displayName, "Hero Swim")
        XCTAssertEqual(Evolution(kind: .power, alignment: .neutral, tier: 1).displayName, "Power")
        XCTAssertEqual(Evolution.child.displayName, "Child")
    }
}

final class SimulationTests: XCTestCase {
    private func makeChao(hatched: Bool = true) -> Chao {
        var chao = Chao(name: "Test", stage: hatched ? .child : .egg, age: 1)
        if hatched { chao.hatchNow() }
        return chao
    }

    func testEggHatchesAfterHatchSeconds() {
        var tuning = Tuning.default
        tuning.eggHatchSeconds = 10
        var rng = SeededGenerator(seed: 1)
        var chao = Chao(name: "Egg", stage: .egg)

        let context = ChaoContext(isNight: false)
        for _ in 0..<20 {
            _ = chao.tick(dt: 0.5, tuning: tuning, context: context, rng: &rng)
        }
        XCTAssertEqual(chao.stage, .child)
        XCTAssertEqual(chao.hatchProgress, 1, accuracy: 0.001)
    }

    func testHungerDecaysOverGardenTime() {
        var tuning = Tuning.default
        tuning.secondsPerGardenHour = 1
        var rng = SeededGenerator(seed: 2)
        var chao = makeChao()
        chao.hunger = 1
        let start = chao.hunger
        let context = ChaoContext(isNight: false)

        for _ in 0..<100 { // 100 real seconds == 100 garden hours
            _ = chao.tick(dt: 1, tuning: tuning, context: context, rng: &rng)
        }
        XCTAssertLessThan(chao.hunger, start)
        XCTAssertGreaterThanOrEqual(chao.hunger, 0)
    }

    func testChaoSleepsAtNight() {
        var tuning = Tuning.default
        var rng = SeededGenerator(seed: 3)
        var chao = makeChao()
        chao.energy = 0.5
        let context = ChaoContext(isNight: true)

        _ = chao.tick(dt: 0.5, tuning: tuning, context: context, rng: &rng)
        XCTAssertEqual(chao.behavior, .sleep)
    }

    func testSleepRestoresEnergy() {
        var tuning = Tuning.default
        var rng = SeededGenerator(seed: 4)
        var chao = makeChao()
        chao.energy = 0.2
        chao.behavior = .sleep
        let context = ChaoContext(isNight: true)

        for _ in 0..<50 {
            _ = chao.tick(dt: 1, tuning: tuning, context: context, rng: &rng)
        }
        XCTAssertGreaterThan(chao.energy, 0.2)
    }

    func testMovementStaysInsideGardenBounds() {
        var tuning = Tuning.default
        var rng = SeededGenerator(seed: 5)
        var chao = makeChao()
        chao.position = Vec2(0.5, 0.5)
        chao.target = Vec2(5, 5) // deliberately far outside
        chao.behavior = .walk
        chao.behaviorTimer = 60
        let context = ChaoContext(isNight: false, world: .unit)

        for _ in 0..<200 {
            _ = chao.tick(dt: 1.0 / 60.0, tuning: tuning, context: context, rng: &rng)
            XCTAssertTrue(GardenRect.unit.contains(chao.position), "Chao escaped at \(chao.position)")
        }
    }

    func testForagingConsumesFruitFromPantry() {
        var tuning = Tuning.default
        tuning.secondsPerGardenHour = 1
        var rng = SeededGenerator(seed: 6)
        var garden = Garden.newGame(tuning: tuning)
        garden.chao[0].hatchNow()
        garden.chao[0].hunger = 0.1
        garden.chao[0].position = tuning.treePosition
        garden.chao[0].behavior = .forage
        garden.chao[0].target = tuning.treePosition
        garden.fruits = 3
        garden.treeFruit = 0

        var fed = false
        for _ in 0..<600 where !fed {
            let events = garden.tick(dt: 1.0 / 30.0, tuning: tuning, rng: &rng)
            fed = events.contains { if case .foraged = $0 { return true } else { return false } }
        }
        XCTAssertTrue(fed, "Chao never ate despite being hungry next to food")
        XCTAssertLessThan(garden.fruits, 3)
    }

    func testEvolutionEventIsReportedByGarden() {
        var tuning = Tuning.default
        tuning.secondsPerGardenHour = 1
        tuning.adultAgeHours = 1
        tuning.adultStatTotal = 20
        var rng = SeededGenerator(seed: 7)
        var garden = Garden.newGame(tuning: tuning)
        garden.chao[0].hatchNow()
        garden.chao[0].stats = ChaoStats(fly: 30, stamina: 5)
        garden.chao[0].age = 2

        let events = garden.tick(dt: 1, tuning: tuning, rng: &rng)
        let evolved = events.contains { if case .evolved = $0 { return true } else { return false } }
        XCTAssertTrue(evolved)
        XCTAssertEqual(garden.chao[0].stage, .adult)
        XCTAssertEqual(garden.chao[0].evolution.kind, .fly)
    }

    func testDayNightCycle() {
        var tuning = Tuning.default
        tuning.secondsPerGardenHour = 10
        var garden = Garden.newGame(tuning: tuning)
        garden.time = 12
        XCTAssertFalse(garden.isNight(tuning: tuning))
        garden.time = 23
        XCTAssertTrue(garden.isNight(tuning: tuning))
        garden.time = 3
        XCTAssertTrue(garden.isNight(tuning: tuning))
        garden.time = 7
        XCTAssertFalse(garden.isNight(tuning: tuning))
    }

    func testClockString() {
        var garden = Garden.newGame()
        garden.time = 7.5
        XCTAssertEqual(garden.clockString(), "07:30")
    }
}

final class GardenActionTests: XCTestCase {
    private func gardenWithHatchedChao() -> Garden {
        var garden = Garden.newGame()
        garden.chao[0].hatchNow()
        return garden
    }

    func testFeedFruitConsumesOneAndRaisesHunger() {
        var garden = gardenWithHatchedChao()
        garden.fruits = 2
        garden.chao[0].hunger = 0.2
        let before = garden.chao[0].hunger

        let event = garden.feedFruit(to: garden.chao[0].id)
        XCTAssertEqual(event, .fed(name: garden.chao[0].name))
        XCTAssertEqual(garden.fruits, 1)
        XCTAssertGreaterThan(garden.chao[0].hunger, before)
    }

    func testFeedFruitWithEmptyPantryReportsOutOfStock() {
        var garden = gardenWithHatchedChao()
        garden.fruits = 0
        let event = garden.feedFruit(to: garden.chao[0].id)
        XCTAssertEqual(event, .outOfStock("fruit"))
    }

    func testGiveDriveConsumesInventoryAndRaisesStat() {
        var garden = gardenWithHatchedChao()
        let before = garden.chao[0].stats[.fly]
        let event = garden.giveDrive(.fly, to: garden.chao[0].id)

        XCTAssertEqual(event, .statUp(name: garden.chao[0].name, stat: .fly, amount: Tuning.default.driveGain))
        XCTAssertEqual(garden.chao[0].stats[.fly], before + Tuning.default.driveGain)
        XCTAssertEqual(garden.drives[.fly], 0)
    }

    func testGiveAnimalShiftsAlignmentAndAddsTrait() {
        var garden = gardenWithHatchedChao()
        let bat = AnimalKind.find("bat")!
        garden.animals[bat.id] = 1

        _ = garden.giveAnimal(bat, to: garden.chao[0].id)
        XCTAssertEqual(garden.chao[0].alignmentPoints, -1)
        XCTAssertTrue(garden.chao[0].traits.contains(.wings))
        XCTAssertEqual(garden.animals[bat.id], 0)
    }

    func testBuyDriveDeductsRings() {
        var garden = Garden.newGame()
        let rings = garden.rings
        let event = garden.buyDrive(.swim)
        XCTAssertEqual(event, .bought("Yellow Drive"))
        XCTAssertEqual(garden.rings, rings - DriveKind.swim.ringCost)
        XCTAssertEqual(garden.drives[.swim], 2)
    }

    func testBuyDriveWithoutRingsFails() {
        var garden = Garden.newGame()
        garden.rings = 0
        XCTAssertEqual(garden.buyDrive(.power), .notEnoughRings(needed: DriveKind.power.ringCost))
    }

    func testAdoptEggAddsChaoAndCharges() {
        var garden = Garden.newGame()
        var rng = SeededGenerator(seed: 9)
        let rings = garden.rings
        let count = garden.chao.count

        let event = garden.adoptEgg(tuning: .default, rng: &rng)
        XCTAssertEqual(event, .notice("A new egg is waiting."))
        XCTAssertEqual(garden.chao.count, count + 1)
        XCTAssertEqual(garden.rings, rings - Tuning.default.eggCost)
    }

    func testGardenCapacityIsEight() {
        var garden = Garden.newGame()
        var rng = SeededGenerator(seed: 10)
        garden.rings = 100_000
        for _ in 0..<20 { _ = garden.adoptEgg(tuning: .default, rng: &rng) }
        XCTAssertEqual(garden.chao.count, 8)
    }

    func testRenameTrimsAndCaps() {
        var garden = gardenWithHatchedChao()
        let id = garden.chao[0].id
        _ = garden.rename(id, to: "   Sir Reginald Fluffington   ")
        XCTAssertEqual(garden.chao[0].name, "Sir Reginald F")
        XCTAssertLessThanOrEqual(garden.chao[0].name.count, 14)
    }

    func testReleaseRemovesChao() {
        var garden = gardenWithHatchedChao()
        let id = garden.chao[0].id
        _ = garden.release(id)
        XCTAssertTrue(garden.chao.isEmpty)
    }
}

final class PersistenceTests: XCTestCase {
    func testRoundTripPreservesGarden() throws {
        var garden = Garden.newGame()
        garden.chao[0].hatchNow()
        garden.chao[0].stats = ChaoStats(swim: 12, fly: 3, run: 44, power: 8, stamina: 21)
        garden.chao[0].traits = [.wings, .fins]
        garden.rings = 1234
        garden.drives = DriveInventory(swim: 2, fly: 1, run: 0, power: 5)
        garden.animals = ["cheetah": 2]
        garden.time = 33.25

        let data = try SaveCodec.encode(garden, now: Date(timeIntervalSince1970: 0))
        let restored = try SaveCodec.decode(data)
        XCTAssertEqual(restored, garden)
    }

    func testRejectsFutureVersion() throws {
        var garden = Garden.newGame()
        garden.rings = 5
        let payload: [String: Any] = [
            "version": SaveCodec.currentVersion + 1,
            "savedAt": "2026-01-01T00:00:00Z",
            "garden": [:]
        ]
        let data = try JSONSerialization.data(withJSONObject: payload)
        XCTAssertThrowsError(try SaveCodec.decode(data)) { error in
            XCTAssertEqual(error as? SaveError, .unsupportedVersion(SaveCodec.currentVersion + 1))
        }
    }

    func testRejectsGarbage() {
        let data = Data("not a garden".utf8)
        XCTAssertThrowsError(try SaveCodec.decode(data)) { error in
            XCTAssertEqual(error as? SaveError, .corrupted)
        }
    }

    func testFileRoundTrip() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("chao-garden-test-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }

        var garden = Garden.newGame()
        garden.rings = 77

        try SaveCodec.write(garden, to: url)
        let loaded = try SaveCodec.read(from: url)
        XCTAssertEqual(loaded?.rings, 77)

        let missing = try SaveCodec.read(from: url.appendingPathExtension("nope"))
        XCTAssertNil(missing)
    }
}
