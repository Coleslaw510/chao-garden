import XCTest
@testable import ChaoCore

private func fixed(_ value: Double) -> String {
    String(format: "%.2f", value)
}

private func padded(_ text: String, _ width: Int) -> String {
    text.count >= width ? text : text + String(repeating: " ", count: width - text.count)
}

/// Long-running checks: does a garden actually hold together over days?
/// These also print a trace, which is how the balance numbers were tuned.
final class TrajectoryTests: XCTestCase {
    private let dt = 1.0 / 30.0
    /// Runs `days` of garden time, asserting the invariants that must never break.
    @discardableResult
    private func run(
        _ garden: inout Garden,
        days: Double,
        tuning: Tuning,
        rng: inout SeededGenerator,
        every: ((Garden) -> Void)? = nil
    ) -> Int {
        let ticks = Int(days * 24 * tuning.secondsPerGardenHour / dt)
        for tick in 0..<ticks {
            garden.tick(dt: dt, tuning: tuning, rng: &rng)

            // Checking every tick would dominate the runtime; every 10th is plenty.
            if tick % 10 == 0 {
                for chao in garden.chao {
                    XCTAssertTrue(chao.hunger >= 0 && chao.hunger <= 1, "hunger out of range: \(chao.hunger)")
                    XCTAssertTrue(chao.happiness >= 0 && chao.happiness <= 1, "happiness out of range")
                    XCTAssertTrue(chao.energy >= 0 && chao.energy <= 1, "energy out of range")
                    XCTAssertTrue(GardenRect.unit.contains(chao.position), "chao left the garden")
                    XCTAssertFalse(chao.name.isEmpty)
                }
                XCTAssertGreaterThanOrEqual(garden.fruits, 0)
                XCTAssertGreaterThanOrEqual(garden.treeFruit, 0)
            }

            every?(garden)
        }
        return ticks
    }

    func testThreeDaysOfUnattendedLife() {
        let tuning = Tuning.default
        var garden = Garden.newGame(tuning: tuning)
        var rng = SeededGenerator(seed: 2024)
        garden.chao[0].hatchNow()

        var sleptAtNight = false
        var sawForage = false
        var trace: [String] = []
        var lastLoggedSlot = -1

        run(&garden, days: 3, tuning: tuning, rng: &rng) { g in
            let chao = g.chao[0]
            let hour = Int(g.hour(tuning: tuning))
            if g.isNight(tuning: tuning) && chao.behavior == .sleep { sleptAtNight = true }
            if chao.behavior == .forage { sawForage = true }
            let slot = (g.dayNumber - 1) * 4 + hour / 6
            if slot != lastLoggedSlot {
                lastLoggedSlot = slot
                trace.append(
                    "day \(g.dayNumber) \(hour)h  \(padded(chao.behavior.rawValue, 7))"
                    + "  fullness \(fixed(chao.hunger))  happy \(fixed(chao.happiness))"
                    + "  energy \(fixed(chao.energy))  \(chao.stage.rawValue)"
                )
            }
        }

        print("--- three days unattended ---")
        trace.forEach { print($0) }

        XCTAssertTrue(sleptAtNight, "Chao never slept at night")
        XCTAssertTrue(sawForage, "Hungry Chao never went looking for food")
        XCTAssertGreaterThan(garden.chao[0].age, 70, "Age should have advanced past two days")
    }

    func testFedChaoEvolvesIntoItsDominantLine() {
        let tuning = Tuning.default
        var garden = Garden.newGame(tuning: tuning)
        var rng = SeededGenerator(seed: 7)
        let id = garden.chao[0].id
        garden.chao[0].hatchNow()
        garden.drives.fly = 200

        var elapsed = 0.0
        var nextFeedAt = 0.0
        var evolvedEvent: GardenEvent?

        while elapsed < 2400, evolvedEvent == nil {
            let events = garden.tick(dt: dt, tuning: tuning, rng: &rng)
            evolvedEvent = events.first { event in
                if case .evolved = event { return true }
                return false
            }
            if elapsed >= nextFeedAt {
                _ = garden.giveDrive(.fly, to: id)
                nextFeedAt += 3
            }
            elapsed += dt
        }

        let chao = garden.chao[0]
        print("form: \(chao.evolution.displayName)  age: \(Int(chao.age))h  fly: \(chao.stats.fly)  total: \(chao.stats.total)")
        if let evolvedEvent { print(evolvedEvent.text) }

        XCTAssertEqual(chao.stage, .adult, "A fed, old-enough Chao should have evolved")
        XCTAssertEqual(chao.evolution.kind, .fly)
        XCTAssertEqual(chao.evolution.tier, 1)
    }

    func testNeglectedGardenGetsHungryButSurvives() {
        var tuning = Tuning.default
        tuning.maxTreeFruit = 0
        tuning.fruitRegrowSeconds = 100_000
        var garden = Garden.newGame(tuning: tuning)
        var rng = SeededGenerator(seed: 99)
        garden.chao[0].hatchNow()
        garden.fruits = 0
        garden.treeFruit = 0

        run(&garden, days: 1, tuning: tuning, rng: &rng)

        let chao = garden.chao[0]
        print("after a day with no food: fullness \(fixed(chao.hunger)), mood \(chao.mood.rawValue)")
        XCTAssertLessThan(chao.hunger, 0.6)
        XCTAssertTrue(chao.mood == .hungry || chao.mood == .lonely || chao.mood == .grumpy)
    }

    func testFruitTreeRipensOnItsOwn() {
        var tuning = Tuning.default
        tuning.fruitRegrowSeconds = 5
        var garden = Garden.newGame(tuning: tuning)
        var rng = SeededGenerator(seed: 3)
        garden.chao[0].hatchNow()
        garden.treeFruit = 0
        garden.fruits = 0
        garden.chao[0].hunger = 1

        for _ in 0..<Int(6.0 / dt) {
            garden.tick(dt: dt, tuning: tuning, rng: &rng)
        }
        XCTAssertGreaterThan(garden.treeFruit, 0, "Tree should ripen fruit over time")
    }
}
