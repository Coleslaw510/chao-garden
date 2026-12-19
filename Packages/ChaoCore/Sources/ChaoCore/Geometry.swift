import Foundation

/// A 2D point/vector in garden space.
///
/// Chao positions are stored **normalized** (0...1 on both axes) rather than in
/// points so a saved garden looks the same on every device and survives rotation.
public struct Vec2: Codable, Hashable, Sendable {
    public var x: Double
    public var y: Double

    public init(_ x: Double, _ y: Double) {
        self.x = x
        self.y = y
    }

    public static let zero = Vec2(0, 0)

    public static func + (a: Vec2, b: Vec2) -> Vec2 { Vec2(a.x + b.x, a.y + b.y) }
    public static func - (a: Vec2, b: Vec2) -> Vec2 { Vec2(a.x - b.x, a.y - b.y) }
    public static func * (a: Vec2, s: Double) -> Vec2 { Vec2(a.x * s, a.y * s) }
    public static func / (a: Vec2, s: Double) -> Vec2 { s == 0 ? .zero : Vec2(a.x / s, a.y / s) }

    public var length: Double { (x * x + y * y).squareRoot() }

    public var normalized: Vec2 {
        let l = length
        return l > 0.000_001 ? Vec2(x / l, y / l) : .zero
    }

    public func distance(to other: Vec2) -> Double { (self - other).length }

    /// Moves from `self` toward `target` by at most `step`, never overshooting.
    public func step(toward target: Vec2, by step: Double) -> Vec2 {
        let delta = target - self
        let d = delta.length
        guard d > 0.000_001, step > 0 else { return self }
        if d <= step { return target }
        return self + delta.normalized * step
    }
}

/// An axis-aligned rectangle in normalized garden space.
public struct GardenRect: Codable, Hashable, Sendable {
    public var minX: Double
    public var maxX: Double
    public var minY: Double
    public var maxY: Double

    public init(minX: Double, maxX: Double, minY: Double, maxY: Double) {
        self.minX = minX
        self.maxX = maxX
        self.minY = minY
        self.maxY = maxY
    }

    /// The walkable area. The margins keep Chao off the HUD and the screen edges.
    public static let unit = GardenRect(minX: 0.08, maxX: 0.92, minY: 0.14, maxY: 0.84)

    public var center: Vec2 { Vec2((minX + maxX) / 2, (minY + maxY) / 2) }
    public var width: Double { maxX - minX }
    public var height: Double { maxY - minY }

    public func clamp(_ p: Vec2) -> Vec2 {
        Vec2(min(max(p.x, minX), maxX), min(max(p.y, minY), maxY))
    }

    public func contains(_ p: Vec2) -> Bool {
        p.x >= minX && p.x <= maxX && p.y >= minY && p.y <= maxY
    }

    public func randomPoint<R: RandomNumberGenerator>(using rng: inout R) -> Vec2 {
        Vec2(
            minX + Double.random(in: 0...1, using: &rng) * width,
            minY + Double.random(in: 0...1, using: &rng) * height
        )
    }
}

/// SplitMix64. Deterministic RNG so simulation tests are reproducible.
public struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    public init(seed: UInt64 = 0x9E37_79B9_7F4A_7C15) {
        state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
