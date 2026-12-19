import Foundation

/// Chaos Drives. In SA2 the colour tells you the stat: yellow raises Swim,
/// purple raises Fly, green raises Run, red raises Power.
public enum DriveKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case swim
    case fly
    case run
    case power

    public var id: String { rawValue }

    public var stat: ChaoStat {
        switch self {
        case .swim: return .swim
        case .fly: return .fly
        case .run: return .run
        case .power: return .power
        }
    }

    public var colorName: String {
        switch self {
        case .swim: return "Yellow"
        case .fly: return "Purple"
        case .run: return "Green"
        case .power: return "Red"
        }
    }

    public var displayName: String { "\(colorName) Drive" }

    public var ringCost: Int {
        switch self {
        case .swim, .fly: return 40
        case .run, .power: return 40
        }
    }
}

/// How many of each Chaos Drive you are holding.
public struct DriveInventory: Codable, Hashable, Sendable {
    public var swim: Int
    public var fly: Int
    public var run: Int
    public var power: Int

    public init(swim: Int = 0, fly: Int = 0, run: Int = 0, power: Int = 0) {
        self.swim = swim
        self.fly = fly
        self.run = run
        self.power = power
    }

    public subscript(kind: DriveKind) -> Int {
        get {
            switch kind {
            case .swim: return swim
            case .fly: return fly
            case .run: return run
            case .power: return power
            }
        }
        set {
            let value = max(0, newValue)
            switch kind {
            case .swim: swim = value
            case .fly: fly = value
            case .run: run = value
            case .power: power = value
            }
        }
    }

    public var total: Int { swim + fly + run + power }
}

/// Cosmetic body traits a Chao picks up from the animals it eats. These drive
/// the small accessories drawn on the sprite, and they are the hook where real
/// animal-part meshes get swapped in later.
public enum AnimalTrait: String, Codable, CaseIterable, Sendable {
    case none
    case speed        // cheetah legs
    case wings        // bird wings
    case fins         // seal flippers
    case horns        // dragon horns
    case ears         // rabbit ears
    case tail         // lizard tail
    case fur          // bear ruff

    public var displayName: String {
        switch self {
        case .none: return "None"
        case .speed: return "Speed Legs"
        case .wings: return "Wings"
        case .fins: return "Flippers"
        case .horns: return "Horns"
        case .ears: return "Long Ears"
        case .tail: return "Tail"
        case .fur: return "Ruff"
        }
    }
}

/// A small animal. Eating one raises two stats and nudges alignment, exactly
/// like the animals dropped by enemies in SA2 stages.
public struct AnimalKind: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let primary: ChaoStat
    public let secondary: ChaoStat
    /// Positive shifts toward Hero, negative toward Dark.
    public let alignmentShift: Int
    public let trait: AnimalTrait
    public let ringCost: Int

    public init(
        id: String,
        name: String,
        primary: ChaoStat,
        secondary: ChaoStat,
        alignmentShift: Int,
        trait: AnimalTrait,
        ringCost: Int
    ) {
        self.id = id
        self.name = name
        self.primary = primary
        self.secondary = secondary
        self.alignmentShift = alignmentShift
        self.trait = trait
        self.ringCost = ringCost
    }

    /// The starting shop. Deliberately small and easy to extend — the whole
    /// catalogue is data, so adding animals never touches simulation code.
    public static let catalog: [AnimalKind] = [
        AnimalKind(id: "cheetah", name: "Cheetah", primary: .run, secondary: .stamina,
                   alignmentShift: 1, trait: .speed, ringCost: 120),
        AnimalKind(id: "penguin", name: "Penguin", primary: .swim, secondary: .stamina,
                   alignmentShift: 1, trait: .fins, ringCost: 120),
        AnimalKind(id: "parrot", name: "Parrot", primary: .fly, secondary: .stamina,
                   alignmentShift: 1, trait: .wings, ringCost: 120),
        AnimalKind(id: "gorilla", name: "Gorilla", primary: .power, secondary: .stamina,
                   alignmentShift: 1, trait: .fur, ringCost: 120),
        AnimalKind(id: "rabbit", name: "Rabbit", primary: .run, secondary: .fly,
                   alignmentShift: 1, trait: .ears, ringCost: 140),
        AnimalKind(id: "bat", name: "Bat", primary: .fly, secondary: .run,
                   alignmentShift: -1, trait: .wings, ringCost: 140),
        AnimalKind(id: "shark", name: "Shark", primary: .swim, secondary: .power,
                   alignmentShift: -1, trait: .fins, ringCost: 160),
        AnimalKind(id: "dragon", name: "Dragon", primary: .power, secondary: .fly,
                   alignmentShift: -1, trait: .horns, ringCost: 180),
        AnimalKind(id: "lizard", name: "Lizard", primary: .run, secondary: .power,
                   alignmentShift: -1, trait: .tail, ringCost: 140),
        AnimalKind(id: "bear", name: "Bear", primary: .power, secondary: .stamina,
                   alignmentShift: 0, trait: .fur, ringCost: 110)
    ]

    public static func find(_ id: String) -> AnimalKind? {
        catalog.first { $0.id == id }
    }
}

/// Body colours. Cosmetic only in v1; feeding themes will tint these later.
public enum ChaoPalette: String, Codable, CaseIterable, Sendable {
    case sky
    case mint
    case peach
    case lilac
    case sand
    case slate

    public var displayName: String {
        switch self {
        case .sky: return "Sky"
        case .mint: return "Mint"
        case .peach: return "Peach"
        case .lilac: return "Lilac"
        case .sand: return "Sand"
        case .slate: return "Slate"
        }
    }

    public static func random<R: RandomNumberGenerator>(using rng: inout R) -> ChaoPalette {
        allCases.randomElement(using: &rng) ?? .sky
    }
}
