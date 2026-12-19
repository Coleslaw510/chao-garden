import Foundation

/// The five Chao attributes, as in Sonic Adventure 2.
public enum ChaoStat: String, Codable, CaseIterable, Sendable {
    case swim
    case fly
    case run
    case power
    case stamina

    public var displayName: String {
        switch self {
        case .swim: return "Swim"
        case .fly: return "Fly"
        case .run: return "Run"
        case .power: return "Power"
        case .stamina: return "Stamina"
        }
    }

    /// Fixed order used for tie-breaking when two stats are equal.
    public var sortIndex: Int {
        switch self {
        case .swim: return 0
        case .fly: return 1
        case .run: return 2
        case .power: return 3
        case .stamina: return 4
        }
    }
}

/// Letter grade shown next to a stat bar.
public enum Grade: String, Codable, Sendable, CaseIterable, Comparable {
    case e = "E"
    case d = "D"
    case c = "C"
    case b = "B"
    case a = "A"
    case s = "S"

    public static func forLevel(_ level: Int) -> Grade {
        switch level {
        case ..<10: return .e
        case 10..<20: return .d
        case 20..<35: return .c
        case 35..<50: return .b
        case 50..<75: return .a
        default: return .s
        }
    }

    public var rank: Int {
        switch self {
        case .e: return 0
        case .d: return 1
        case .c: return 2
        case .b: return 3
        case .a: return 4
        case .s: return 5
        }
    }

    public static func < (lhs: Grade, rhs: Grade) -> Bool { lhs.rank < rhs.rank }
}

/// A Chao's five levels. Levels run 1...99 and only ever go up, and only from
/// items (Chaos Drives and small animals) — never from time passing.
public struct ChaoStats: Codable, Hashable, Sendable {
    public static let minLevel = 1
    public static let maxLevel = 99

    public var swim: Int
    public var fly: Int
    public var run: Int
    public var power: Int
    public var stamina: Int

    public init(swim: Int = 1, fly: Int = 1, run: Int = 1, power: Int = 1, stamina: Int = 1) {
        self.swim = Self.clamp(swim)
        self.fly = Self.clamp(fly)
        self.run = Self.clamp(run)
        self.power = Self.clamp(power)
        self.stamina = Self.clamp(stamina)
    }

    public static func clamp(_ level: Int) -> Int {
        min(max(level, minLevel), maxLevel)
    }

    public subscript(stat: ChaoStat) -> Int {
        get {
            switch stat {
            case .swim: return swim
            case .fly: return fly
            case .run: return run
            case .power: return power
            case .stamina: return stamina
            }
        }
        set {
            let value = Self.clamp(newValue)
            switch stat {
            case .swim: swim = value
            case .fly: fly = value
            case .run: run = value
            case .power: power = value
            case .stamina: stamina = value
            }
        }
    }

    public func grade(for stat: ChaoStat) -> Grade { Grade.forLevel(self[stat]) }

    public var total: Int { swim + fly + run + power + stamina }

    /// Highest stat, with a stable tie-break order (swim, fly, run, power, stamina).
    public var dominant: ChaoStat {
        ChaoStat.allCases.max { lhs, rhs in
            let l = self[lhs], r = self[rhs]
            if l == r { return lhs.sortIndex > rhs.sortIndex }
            return l < r
        } ?? .run
    }

    /// Highest non-stamina stat. Stamina is a support stat, so it should not
    /// decide what kind of Chao you get.
    public var dominantTraitStat: ChaoStat {
        let candidates = ChaoStat.allCases.filter { $0 != .stamina }
        return candidates.max { lhs, rhs in
            let l = self[lhs], r = self[rhs]
            if l == r { return lhs.sortIndex > rhs.sortIndex }
            return l < r
        } ?? .run
    }

    public mutating func add(_ amount: Int, to stat: ChaoStat) {
        self[stat] = self[stat] + amount
    }
}
