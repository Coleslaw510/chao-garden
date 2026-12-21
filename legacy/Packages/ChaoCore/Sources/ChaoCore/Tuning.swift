import Foundation

/// Every balance number in one place. Nothing else in the simulation should
/// hard-code a rate, a cost or a threshold — tune the garden from here.
///
/// Time model: the garden runs on **garden hours**. `secondsPerGardenHour`
/// converts real seconds into game time, so a full day/night cycle is
/// `24 * secondsPerGardenHour` real seconds.
public struct Tuning: Codable, Hashable, Sendable {
    // MARK: Clock
    public var secondsPerGardenHour: Double
    /// Hour (0...23) when night begins and Chao start heading to sleep.
    public var nightStartHour: Double
    /// Hour when they wake up.
    public var dayStartHour: Double

    // MARK: Needs (per garden hour)
    public var hungerDecayPerHour: Double
    public var happinessDecayPerHour: Double
    public var energyDecayPerHour: Double
    public var energyRestorePerHour: Double
    public var hungerSeekThreshold: Double
    /// Hunger burns slower while a Chao is asleep.
    public var sleepHungerMultiplier: Double
    public var happinessFloor: Double
    public var sleepEnergyThreshold: Double

    // MARK: Movement (normalized garden units per real second)
    public var walkSpeed: Double
    public var flySpeed: Double
    public var swimSpeed: Double

    // MARK: Lifecycle
    public var eggHatchSeconds: Double
    public var adultAgeHours: Double
    public var adultStatTotal: Int
    public var evolutionStatThreshold: Int

    // MARK: Items
    public var driveGain: Int
    public var animalGainPrimary: Int
    public var animalGainSecondary: Int
    public var fruitHunger: Double
    public var fruitHappiness: Double
    public var petHappiness: Double

    // MARK: Garden economy
    public var fruitRegrowSeconds: Double
    public var maxTreeFruit: Int
    public var startingRings: Int
    public var startingFruits: Int
    public var eggCost: Int
    public var treePositionX: Double
    public var treePositionY: Double

    public init(
        secondsPerGardenHour: Double = 15,
        nightStartHour: Double = 21,
        dayStartHour: Double = 6,
        hungerDecayPerHour: Double = 0.12,
        happinessDecayPerHour: Double = 0.035,
        energyDecayPerHour: Double = 0.06,
        energyRestorePerHour: Double = 0.50,
        hungerSeekThreshold: Double = 0.55,
        sleepHungerMultiplier: Double = 0.20,
        happinessFloor: Double = 0.30,
        sleepEnergyThreshold: Double = 0.85,
        walkSpeed: Double = 0.045,
        flySpeed: Double = 0.055,
        swimSpeed: Double = 0.050,
        eggHatchSeconds: Double = 25,
        adultAgeHours: Double = 60,
        adultStatTotal: Int = 60,
        evolutionStatThreshold: Int = 20,
        driveGain: Int = 3,
        animalGainPrimary: Int = 4,
        animalGainSecondary: Int = 2,
        fruitHunger: Double = 0.40,
        fruitHappiness: Double = 0.05,
        petHappiness: Double = 0.12,
        fruitRegrowSeconds: Double = 18,
        maxTreeFruit: Int = 4,
        startingRings: Int = 500,
        startingFruits: Int = 3,
        eggCost: Int = 200,
        treePositionX: Double = 0.17,
        treePositionY: Double = 0.74
    ) {
        self.secondsPerGardenHour = secondsPerGardenHour
        self.nightStartHour = nightStartHour
        self.dayStartHour = dayStartHour
        self.hungerDecayPerHour = hungerDecayPerHour
        self.happinessDecayPerHour = happinessDecayPerHour
        self.energyDecayPerHour = energyDecayPerHour
        self.energyRestorePerHour = energyRestorePerHour
        self.hungerSeekThreshold = hungerSeekThreshold
        self.sleepHungerMultiplier = sleepHungerMultiplier
        self.happinessFloor = happinessFloor
        self.sleepEnergyThreshold = sleepEnergyThreshold
        self.walkSpeed = walkSpeed
        self.flySpeed = flySpeed
        self.swimSpeed = swimSpeed
        self.eggHatchSeconds = eggHatchSeconds
        self.adultAgeHours = adultAgeHours
        self.adultStatTotal = adultStatTotal
        self.evolutionStatThreshold = evolutionStatThreshold
        self.driveGain = driveGain
        self.animalGainPrimary = animalGainPrimary
        self.animalGainSecondary = animalGainSecondary
        self.fruitHunger = fruitHunger
        self.fruitHappiness = fruitHappiness
        self.petHappiness = petHappiness
        self.fruitRegrowSeconds = fruitRegrowSeconds
        self.maxTreeFruit = maxTreeFruit
        self.startingRings = startingRings
        self.startingFruits = startingFruits
        self.eggCost = eggCost
        self.treePositionX = treePositionX
        self.treePositionY = treePositionY
    }

    public static let `default` = Tuning()

    /// Fast profile used by unit tests and the in-app fast-forward toggle.
    public static let fast = Tuning(
        secondsPerGardenHour: 1,
        eggHatchSeconds: 1,
        adultAgeHours: 4,
        fruitRegrowSeconds: 2
    )

    public var treePosition: Vec2 { Vec2(treePositionX, treePositionY) }
    public var secondsPerDay: Double { secondsPerGardenHour * 24 }

    /// Is `hour` inside the sleeping window? Handles the wrap past midnight.
    public func isNight(hour: Double) -> Bool {
        let h = hour.truncatingRemainder(dividingBy: 24)
        if nightStartHour > dayStartHour {
            return h >= nightStartHour || h < dayStartHour
        }
        return h >= nightStartHour && h < dayStartHour
    }
}
