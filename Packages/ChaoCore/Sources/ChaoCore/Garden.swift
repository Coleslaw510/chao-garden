import Foundation

/// Something the player just did (or something the garden just did). The UI
/// turns these into toasts and the log.
public enum GardenEvent: Equatable, Sendable {
    case hatched(name: String)
    case fed(name: String)
    case foraged(name: String)
    case petted(name: String)
    case statUp(name: String, stat: ChaoStat, amount: Int)
    case evolved(name: String, evolution: Evolution)
    case bought(String)
    case notEnoughRings(needed: Int)
    case outOfStock(String)
    case noSuchChao
    case notice(String)

    public var text: String {
        switch self {
        case .hatched(let name): return "\(name) hatched!"
        case .fed(let name): return "You fed \(name)."
        case .foraged(let name): return "\(name) helped themselves to a fruit."
        case .petted(let name): return "\(name) loved that."
        case .statUp(let name, let stat, let amount): return "\(name): \(stat.displayName) +\(amount)"
        case .evolved(let name, let evolution): return "\(name) evolved into \(evolution.displayName)!"
        case .bought(let what): return "Bought \(what)."
        case .notEnoughRings(let needed): return "You need \(needed) rings for that."
        case .outOfStock(let what): return "No \(what) left."
        case .noSuchChao: return "That Chao is gone."
        case .notice(let text): return text
        }
    }
}

/// The whole garden: the Chao living in it, the pantry, the tree and the clock.
/// A value type — copy it for previews, diff it for tests, encode it to save.
public struct Garden: Codable, Sendable, Equatable {
    public var chao: [Chao]
    public var fruits: Int
    public var treeFruit: Int
    public var treeTimer: Double
    public var rings: Int
    public var drives: DriveInventory
    /// Animal id → count held in the pantry.
    public var animals: [String: Int]
    /// Garden hours elapsed since this garden was created.
    public var time: Double
    /// Most recent messages, newest last. Capped.
    public var log: [String]

    public init(
        chao: [Chao] = [],
        fruits: Int = 0,
        treeFruit: Int = 0,
        treeTimer: Double = 0,
        rings: Int = 0,
        drives: DriveInventory = DriveInventory(),
        animals: [String: Int] = [:],
        time: Double = 0,
        log: [String] = []
    ) {
        self.chao = chao
        self.fruits = fruits
        self.treeFruit = treeFruit
        self.treeTimer = treeTimer
        self.rings = rings
        self.drives = drives
        self.animals = animals
        self.time = time
        self.log = log
    }

    // MARK: - New game

    /// A fresh garden: one egg waiting to hatch, a little fruit, some rings and
    /// a starter drive of each colour so the first session has something to do.
    public static func newGame(tuning: Tuning = .default) -> Garden {
        var rng = SeededGenerator(seed: UInt64(Date().timeIntervalSince1970))
        let starter = Chao(
            name: "Chao",
            hunger: 0.8,
            happiness: 0.7,
            energy: 1,
            position: Vec2(0.5, 0.5),
            target: Vec2(0.5, 0.5),
            palette: ChaoPalette.random(using: &rng)
        )
        return Garden(
            chao: [starter],
            fruits: tuning.startingFruits,
            treeFruit: 2,
            treeTimer: tuning.fruitRegrowSeconds,
            rings: tuning.startingRings,
            drives: DriveInventory(swim: 1, fly: 1, run: 1, power: 1),
            animals: [:],
            time: 8.0,
            log: ["A new egg appeared in the garden."]
        )
    }

    /// Deterministic garden used by UI tests and previews.
    public static func fixture(tuning: Tuning = .default) -> Garden {
        var garden = Garden.newGame(tuning: tuning)
        garden.chao[0].hatchNow()
        garden.chao[0].name = "Chao"
        return garden
    }

    // MARK: - Clock

    /// Current hour of the garden day, 0...24.
    public func hour(tuning: Tuning = .default) -> Double {
        guard tuning.secondsPerGardenHour > 0 else { return 0 }
        return time.truncatingRemainder(dividingBy: 24)
    }

    public func isNight(tuning: Tuning = .default) -> Bool {
        tuning.isNight(hour: hour(tuning: tuning))
    }

    public var dayNumber: Int {
        Int(time / 24) + 1
    }

    /// "07:30" style clock string.
    public func clockString(tuning: Tuning = .default) -> String {
        let h = hour(tuning: tuning)
        let hours = Int(h)
        let minutes = Int((h - Double(hours)) * 60)
        return String(format: "%02d:%02d", hours, minutes)
    }

    // MARK: - Lookup

    public func chao(with id: UUID) -> Chao? {
        chao.first { $0.id == id }
    }

    public func index(of id: UUID) -> Int? {
        chao.firstIndex { $0.id == id }
    }

    public var hatchedCount: Int { chao.filter { !$0.isEgg }.count }
    public var eggCount: Int { chao.filter(\.isEgg).count }

    // MARK: - Tick

    /// Advances the whole garden by `dt` real seconds.
    @discardableResult
    public mutating func tick<R: RandomNumberGenerator>(
        dt: Double,
        tuning: Tuning = .default,
        rng: inout R
    ) -> [GardenEvent] {
        guard dt > 0 else { return [] }
        var events: [GardenEvent] = []

        time += dt / tuning.secondsPerGardenHour
        let night = isNight(tuning: tuning)

        // Fruit tree slowly ripens new fruit.
        if treeFruit < tuning.maxTreeFruit {
            treeTimer -= dt
            if treeTimer <= 0 {
                treeFruit += 1
                treeTimer = tuning.fruitRegrowSeconds
            }
        } else {
            treeTimer = tuning.fruitRegrowSeconds
        }

        for index in chao.indices {
            // Recomputed per Chao: an earlier Chao may have eaten the last fruit.
            let foodAvailable = fruits > 0 || treeFruit > 0
            let context = ChaoContext(
                isNight: night,
                world: .unit,
                foodPosition: tuning.treePosition,
                foodAvailable: foodAvailable
            )
            let outcome = chao[index].tick(dt: dt, tuning: tuning, context: context, rng: &rng)

            if outcome.hatched {
                events.append(.hatched(name: chao[index].name))
            }
            if outcome.evolved {
                events.append(.evolved(name: chao[index].name, evolution: chao[index].evolution))
            }
            if outcome.wantsFood {
                if fruits > 0 {
                    fruits -= 1
                    chao[index].feedFruit(tuning: tuning)
                    events.append(.foraged(name: chao[index].name))
                } else if treeFruit > 0 {
                    treeFruit -= 1
                    chao[index].feedFruit(tuning: tuning)
                    events.append(.foraged(name: chao[index].name))
                }
            }
        }

        appendLog(events)
        return events
    }

    // MARK: - Player actions

    @discardableResult
    public mutating func hatch(_ id: UUID) -> GardenEvent {
        guard let index = index(of: id) else { return .noSuchChao }
        guard chao[index].isEgg else { return .notice("\(chao[index].name) is already hatched.") }
        chao[index].hatchNow()
        let event = GardenEvent.hatched(name: chao[index].name)
        appendLog([event])
        return event
    }

    @discardableResult
    public mutating func feedFruit(to id: UUID, tuning: Tuning = .default) -> GardenEvent {
        guard let index = index(of: id) else { return .noSuchChao }
        guard chao[index].isEgg == false else { return .notice("Eggs do not eat.") }
        guard fruits > 0 else { return .outOfStock("fruit") }
        fruits -= 1
        chao[index].feedFruit(tuning: tuning)
        let event = GardenEvent.fed(name: chao[index].name)
        appendLog([event])
        return event
    }

    @discardableResult
    public mutating func giveDrive(_ kind: DriveKind, to id: UUID, tuning: Tuning = .default) -> GardenEvent {
        guard let index = index(of: id) else { return .noSuchChao }
        guard chao[index].isEgg == false else { return .notice("Eggs do not eat.") }
        guard drives[kind] > 0 else { return .outOfStock(kind.displayName) }
        drives[kind] -= 1
        chao[index].applyDrive(kind, tuning: tuning)
        let event = GardenEvent.statUp(name: chao[index].name, stat: kind.stat, amount: tuning.driveGain)
        appendLog([event])
        return event
    }

    @discardableResult
    public mutating func giveAnimal(_ animal: AnimalKind, to id: UUID, tuning: Tuning = .default) -> GardenEvent {
        guard let index = index(of: id) else { return .noSuchChao }
        guard chao[index].isEgg == false else { return .notice("Eggs do not eat.") }
        guard (animals[animal.id] ?? 0) > 0 else { return .outOfStock(animal.name) }
        animals[animal.id] = (animals[animal.id] ?? 1) - 1
        chao[index].applyAnimal(animal, tuning: tuning)
        let event = GardenEvent.statUp(name: chao[index].name, stat: animal.primary, amount: tuning.animalGainPrimary)
        appendLog([event])
        return event
    }

    @discardableResult
    public mutating func pet(_ id: UUID, tuning: Tuning = .default) -> GardenEvent {
        guard let index = index(of: id) else { return .noSuchChao }
        chao[index].pet(tuning: tuning)
        let event = GardenEvent.petted(name: chao[index].name)
        appendLog([event])
        return event
    }

    /// Picks one fruit off the tree into the pantry.
    @discardableResult
    public mutating func pickFruit() -> GardenEvent {
        guard treeFruit > 0 else { return .outOfStock("fruit on the tree") }
        treeFruit -= 1
        fruits += 1
        let event = GardenEvent.notice("Picked a fruit.")
        appendLog([event])
        return event
    }

    @discardableResult
    public mutating func buyDrive(_ kind: DriveKind) -> GardenEvent {
        guard rings >= kind.ringCost else { return .notEnoughRings(needed: kind.ringCost) }
        rings -= kind.ringCost
        drives[kind] += 1
        let event = GardenEvent.bought(kind.displayName)
        appendLog([event])
        return event
    }

    @discardableResult
    public mutating func buyAnimal(_ animal: AnimalKind) -> GardenEvent {
        guard rings >= animal.ringCost else { return .notEnoughRings(needed: animal.ringCost) }
        rings -= animal.ringCost
        animals[animal.id] = (animals[animal.id] ?? 0) + 1
        let event = GardenEvent.bought(animal.name)
        appendLog([event])
        return event
    }

    /// Buys a new egg. Names are generated so the roster stays readable.
    @discardableResult
    public mutating func adoptEgg(tuning: Tuning = .default, rng: inout some RandomNumberGenerator) -> GardenEvent {
        guard rings >= tuning.eggCost else { return .notEnoughRings(needed: tuning.eggCost) }
        guard chao.count < 8 else { return .notice("The garden is full (8 Chao).") }
        rings -= tuning.eggCost
        let egg = Chao(
            name: Garden.nextName(existing: chao.map(\.name)),
            hunger: 0.9,
            happiness: 0.7,
            energy: 1,
            position: Vec2(0.5, 0.35),
            target: Vec2(0.5, 0.35),
            palette: ChaoPalette.random(using: &rng)
        )
        chao.append(egg)
        let event = GardenEvent.notice("A new egg is waiting.")
        appendLog([event])
        return event
    }

    @discardableResult
    public mutating func rename(_ id: UUID, to newName: String) -> GardenEvent {
        guard let index = index(of: id) else { return .noSuchChao }
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .notice("Name cannot be empty.") }
        chao[index].name = String(trimmed.prefix(14))
        return .notice("Renamed to \(chao[index].name).")
    }

    @discardableResult
    public mutating func release(_ id: UUID) -> GardenEvent {
        guard let index = index(of: id) else { return .noSuchChao }
        let name = chao[index].name
        chao.remove(at: index)
        let event = GardenEvent.notice("\(name) went to live in the wild.")
        appendLog([event])
        return event
    }

    // MARK: - Log

    private mutating func appendLog(_ events: [GardenEvent]) {
        guard !events.isEmpty else { return }
        log.append(contentsOf: events.map(\.text))
        if log.count > 40 {
            log.removeFirst(log.count - 40)
        }
    }

    public var latestMessage: String? { log.last }

    // MARK: - Names

    static let namePool = [
        "Chao", "Pip", "Momo", "Bao", "Nimbus", "Tofu", "Sprout", "Mochi",
        "Pebble", "Wisp", "Clover", "Juno", "Miso", "Taro", "Bramble", "Dew"
    ]

    static func nextName(existing: [String]) -> String {
        for name in namePool where !existing.contains(name) {
            return name
        }
        return "Chao \(existing.count + 1)"
    }
}
