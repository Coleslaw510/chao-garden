import Foundation

/// Egg → child → adult. Adults can later grow into a second evolution; that
/// tier is modelled but not yet unlocked.
public enum LifeStage: String, Codable, Sendable {
    case egg
    case child
    case adult
}

public enum ChaoAlignment: String, Codable, Sendable, CaseIterable {
    case hero
    case dark
    case neutral

    /// Alignment points run -100 (pure Dark) to +100 (pure Hero).
    public init(points: Int) {
        if points >= 20 {
            self = .hero
        } else if points <= -20 {
            self = .dark
        } else {
            self = .neutral
        }
    }

    public var displayName: String {
        switch self {
        case .hero: return "Hero"
        case .dark: return "Dark"
        case .neutral: return "Neutral"
        }
    }
}

/// Which of the five evolution lines a Chao belongs to.
public enum EvolutionKind: String, Codable, Sendable, CaseIterable {
    case normal
    case swim
    case fly
    case run
    case power

    public var displayName: String {
        switch self {
        case .normal: return "Neutral"
        case .swim: return "Swim"
        case .fly: return "Fly"
        case .run: return "Run"
        case .power: return "Power"
        }
    }

    public var stat: ChaoStat? {
        switch self {
        case .normal: return nil
        case .swim: return .swim
        case .fly: return .fly
        case .run: return .run
        case .power: return .power
        }
    }
}

/// A resolved evolution state: what the Chao looks like right now.
public struct Evolution: Codable, Hashable, Sendable {
    public var kind: EvolutionKind
    public var alignment: ChaoAlignment
    /// 0 = child, 1 = first evolution (adult), 2 = second evolution.
    public var tier: Int

    public init(kind: EvolutionKind = .normal, alignment: ChaoAlignment = .neutral, tier: Int = 0) {
        self.kind = kind
        self.alignment = alignment
        self.tier = tier
    }

    public static let child = Evolution()

    /// Human readable, e.g. "Hero Swim" or "Dark Power".
    public var displayName: String {
        if tier == 0 { return "Child" }
        let prefix = alignment == .neutral ? "" : alignment.displayName + " "
        return prefix + kind.displayName
    }
}

/// What a Chao is doing right now. Drives the sprite animation.
public enum Behavior: String, Codable, Sendable {
    case idle
    case walk
    case forage
    case eat
    case play
    case sleep
    case fly
    case swim

    public var isMoving: Bool {
        switch self {
        case .walk, .forage, .fly, .swim: return true
        case .idle, .eat, .play, .sleep: return false
        }
    }
}

/// Derived mood, used for the face the sprite draws and the status line in the UI.
public enum Mood: String, Codable, Sendable {
    case happy
    case content
    case hungry
    case sleepy
    case lonely
    case grumpy

    public var displayName: String {
        switch self {
        case .happy: return "Happy"
        case .content: return "Content"
        case .hungry: return "Hungry"
        case .sleepy: return "Sleepy"
        case .lonely: return "Lonely"
        case .grumpy: return "Grumpy"
        }
    }
}

/// What the simulation needs to know about the world around one Chao.
public struct ChaoContext: Sendable {
    public var isNight: Bool
    public var world: GardenRect
    public var foodPosition: Vec2?
    public var foodAvailable: Bool

    public init(isNight: Bool, world: GardenRect = .unit, foodPosition: Vec2? = nil, foodAvailable: Bool = false) {
        self.isNight = isNight
        self.world = world
        self.foodPosition = foodPosition
        self.foodAvailable = foodAvailable
    }
}

/// What happened to a Chao during one tick.
public struct ChaoOutcome: Sendable {
    public var wantsFood: Bool = false
    public var evolved: Bool = false
    public var hatched: Bool = false

    public init(wantsFood: Bool = false, evolved: Bool = false, hatched: Bool = false) {
        self.wantsFood = wantsFood
        self.evolved = evolved
        self.hatched = hatched
    }
}

/// A single Chao. A value type so the whole garden is trivially testable,
/// snapshot-able and Codable.
public struct Chao: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var stats: ChaoStats
    /// -100...100. Positive is Hero, negative is Dark.
    public var alignmentPoints: Int
    public var stage: LifeStage
    /// Age in garden hours.
    public var age: Double
    /// 0 = starving, 1 = full.
    public var hunger: Double
    /// 0...1.
    public var happiness: Double
    /// 0...1.
    public var energy: Double
    /// Normalized 0...1 garden coordinates.
    public var position: Vec2
    /// -1 facing left, +1 facing right.
    public var facing: Double
    public var behavior: Behavior
    /// Seconds remaining in the current behavior.
    public var behaviorTimer: Double
    public var target: Vec2
    public var evolution: Evolution
    public var traits: [AnimalTrait]
    public var palette: ChaoPalette
    /// 0...1 hatch progress for eggs.
    public var hatchProgress: Double

    public init(
        id: UUID = UUID(),
        name: String = "Chao",
        stats: ChaoStats = ChaoStats(),
        alignmentPoints: Int = 0,
        stage: LifeStage = .egg,
        age: Double = 0,
        hunger: Double = 0.8,
        happiness: Double = 0.7,
        energy: Double = 1.0,
        position: Vec2 = Vec2(0.5, 0.45),
        facing: Double = 1,
        behavior: Behavior = .idle,
        behaviorTimer: Double = 0,
        target: Vec2 = Vec2(0.5, 0.45),
        evolution: Evolution = .child,
        traits: [AnimalTrait] = [],
        palette: ChaoPalette = .sky,
        hatchProgress: Double = 0
    ) {
        self.id = id
        self.name = name
        self.stats = stats
        self.alignmentPoints = alignmentPoints
        self.stage = stage
        self.age = age
        self.hunger = hunger
        self.happiness = happiness
        self.energy = energy
        self.position = position
        self.facing = facing
        self.behavior = behavior
        self.behaviorTimer = behaviorTimer
        self.target = target
        self.evolution = evolution
        self.traits = traits
        self.palette = palette
        self.hatchProgress = hatchProgress
    }

    // MARK: - Derived

    public var isEgg: Bool { stage == .egg }

    public var alignment: ChaoAlignment { ChaoAlignment(points: alignmentPoints) }

    public var mood: Mood {
        if isEgg { return .content }
        if hunger < 0.25 { return .hungry }
        if energy < 0.3 { return .sleepy }
        if happiness < 0.3 { return .lonely }
        if happiness > 0.75 && hunger > 0.5 { return .happy }
        if happiness < 0.45 { return .grumpy }
        return .content
    }

    /// Combined stat total, handy for sorting rosters and gating evolution.
    public var powerScore: Int { stats.total }

    // MARK: - Simulation

    /// Advances needs, behaviour and movement by `dt` real seconds.
    public mutating func tick<R: RandomNumberGenerator>(
        dt: Double,
        tuning: Tuning,
        context: ChaoContext,
        rng: inout R
    ) -> ChaoOutcome {
        var outcome = ChaoOutcome()
        guard dt > 0 else { return outcome }

        let hours = dt / tuning.secondsPerGardenHour
        age += hours

        if stage == .egg {
            hatchProgress = min(1, hatchProgress + dt / tuning.eggHatchSeconds)
            if hatchProgress >= 1 {
                stage = .child
                evolution = Evolution(kind: .normal, alignment: alignment, tier: 0)
                behavior = .idle
                behaviorTimer = 1.2
                outcome.hatched = true
            }
            return outcome
        }

        advanceNeeds(hours: hours, tuning: tuning)
        chooseBehavior(dt: dt, tuning: tuning, context: context, rng: &rng)
        move(dt: dt, tuning: tuning, world: context.world)

        if behavior == .forage, context.foodAvailable, let food = context.foodPosition,
           position.distance(to: food) < 0.06 {
            outcome.wantsFood = true
        }

        if behavior == .eat && behaviorTimer <= 0 {
            behavior = .idle
            behaviorTimer = 1.5
        }

        if checkEvolution(tuning: tuning) {
            outcome.evolved = true
        }

        return outcome
    }

    public mutating func advanceNeeds(hours: Double, tuning: Tuning) {
        let hungerRate = behavior == .sleep
            ? tuning.hungerDecayPerHour * tuning.sleepHungerMultiplier
            : tuning.hungerDecayPerHour
        hunger = max(0, hunger - hungerRate * hours)

        // Happiness drifts down to a comfortable floor. It only bottoms out when
        // the Chao is actually starving, so a garden left alone is calm, not sad.
        let floor = hunger <= 0.001 ? 0.0 : tuning.happinessFloor
        if happiness > floor {
            happiness = max(floor, happiness - tuning.happinessDecayPerHour * hours)
        }

        if behavior == .sleep {
            energy = min(1, energy + tuning.energyRestorePerHour * hours)
        } else {
            energy = max(0, energy - tuning.energyDecayPerHour * hours)
        }

        // A starving Chao loses a little happiness on top of the normal decay.
        if hunger <= 0.001 {
            happiness = max(0, happiness - 0.05 * hours)
        }
    }

    /// Picks a new behaviour when the current one expires.
    private mutating func chooseBehavior<R: RandomNumberGenerator>(
        dt: Double,
        tuning: Tuning,
        context: ChaoContext,
        rng: inout R
    ) {
        behaviorTimer -= dt

        if context.isNight && energy < 0.85 && behavior != .sleep {
            enter(.sleep, seconds: 6)
            return
        }

        if behavior == .sleep {
            if !context.isNight && energy > 0.6 {
                enter(.idle, seconds: 1.5)
            }
            return
        }

        if behaviorTimer > 0 { return }

        // Hungry Chao go looking for the fruit tree.
        if hunger < tuning.hungerSeekThreshold, context.foodAvailable, context.foodPosition != nil {
            behavior = .forage
            behaviorTimer = 14
            target = context.foodPosition ?? target
            return
        }

        let roll = Double.random(in: 0...1, using: &rng)
        if roll < 0.42 {
            behavior = .walk
            behaviorTimer = Double.random(in: 2.5...6, using: &rng)
            target = context.world.randomPoint(using: &rng)
        } else if roll < 0.62 {
            behavior = .idle
            behaviorTimer = Double.random(in: 1.5...4, using: &rng)
        } else if roll < 0.78 {
            behavior = .play
            behaviorTimer = Double.random(in: 1.5...3, using: &rng)
        } else if roll < 0.9 {
            behavior = .fly
            behaviorTimer = Double.random(in: 2...4.5, using: &rng)
            target = context.world.randomPoint(using: &rng)
        } else {
            behavior = .swim
            behaviorTimer = Double.random(in: 2...4.5, using: &rng)
            target = context.world.randomPoint(using: &rng)
        }

        if !context.world.contains(target) {
            target = context.world.randomPoint(using: &rng)
        }
    }

    private mutating func enter(_ next: Behavior, seconds: Double) {
        behavior = next
        behaviorTimer = seconds
    }

    /// Movement is expressed in normalized garden units per real second.
    public mutating func move(dt: Double, tuning: Tuning, world: GardenRect) {
        guard behavior.isMoving else { return }
        let speed = speed(for: behavior, tuning: tuning) * dt
        let before = position
        position = world.clamp(position.step(toward: target, by: speed))
        let dx = position.x - before.x
        if abs(dx) > 0.000_05 { facing = dx > 0 ? 1 : -1 }
    }

    public func speed(for behavior: Behavior, tuning: Tuning) -> Double {
        // Run level makes walking faster; fly/swim are a touch quicker but capped.
        let boost = 1 + Double(stats.run) / 220.0
        switch behavior {
        case .walk, .forage: return tuning.walkSpeed * boost
        case .fly: return tuning.flySpeed * boost
        case .swim: return tuning.swimSpeed * boost
        default: return 0
        }
    }

    // MARK: - Evolution

    /// Returns true when this call promoted the Chao to its adult form.
    public mutating func checkEvolution(tuning: Tuning) -> Bool {
        guard stage == .child else { return false }
        guard age >= tuning.adultAgeHours else { return false }
        guard stats.total >= tuning.adultStatTotal else { return false }

        stage = .adult
        let kind = Evolution.kind(for: stats, threshold: tuning.evolutionStatThreshold)
        evolution = Evolution(kind: kind, alignment: alignment, tier: 1)
        happiness = min(1, happiness + 0.15)
        return true
    }

    // MARK: - Player actions

    public mutating func feedFruit(tuning: Tuning) {
        hunger = min(1, hunger + tuning.fruitHunger)
        happiness = min(1, happiness + tuning.fruitHappiness)
        // Fruit gives a tiny stamina nudge in SA2; keep that flavour.
        stats.add(1, to: .stamina)
        behavior = .eat
        behaviorTimer = 1.6
    }

    public mutating func pet(tuning: Tuning = .default) {
        happiness = min(1, happiness + tuning.petHappiness)
        energy = min(1, energy + 0.02)
        if behavior != .sleep {
            behavior = .play
            behaviorTimer = 1.8
        }
    }

    public mutating func applyDrive(_ kind: DriveKind, tuning: Tuning) {
        stats.add(tuning.driveGain, to: kind.stat)
        energy = min(1, energy + 0.08)
        happiness = min(1, happiness + 0.04)
        behavior = .play
        behaviorTimer = 1.4
    }

    public mutating func applyAnimal(_ animal: AnimalKind, tuning: Tuning) {
        stats.add(tuning.animalGainPrimary, to: animal.primary)
        stats.add(tuning.animalGainSecondary, to: animal.secondary)
        alignmentPoints = min(100, max(-100, alignmentPoints + animal.alignmentShift))
        if animal.trait != .none, !traits.contains(animal.trait) {
            traits.append(animal.trait)
        }
        energy = min(1, energy + 0.1)
        happiness = min(1, happiness + 0.06)
        behavior = .eat
        behaviorTimer = 1.8
    }

    public mutating func hatchNow() {
        guard stage == .egg else { return }
        hatchProgress = 1
        stage = .child
        evolution = Evolution(kind: .normal, alignment: alignment, tier: 0)
        behavior = .idle
        behaviorTimer = 1.2
    }
}

public extension Evolution {
    /// Dominant non-stamina stat above `threshold` decides the evolution line.
    static func kind(for stats: ChaoStats, threshold: Int) -> EvolutionKind {
        let stat = stats.dominantTraitStat
        guard stats[stat] >= threshold else { return .normal }
        switch stat {
        case .swim: return .swim
        case .fly: return .fly
        case .run: return .run
        case .power: return .power
        case .stamina: return .normal
        }
    }
}
