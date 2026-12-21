import UIKit
import ChaoCore

/// Draws the garden floor: grass, a dirt path, a pond, a fence and bushes.
/// All procedural, so the public repo carries no third-party art.
enum GardenArt {
    private static var cache: [String: UIImage] = [:]

    /// Point on a quadratic Bezier at `t`.
    private static func quadratic(_ a: CGPoint, _ control: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
        let mt = 1 - t
        return CGPoint(
            x: mt * mt * a.x + 2 * mt * t * control.x + t * t * b.x,
            y: mt * mt * a.y + 2 * mt * t * control.y + t * t * b.y
        )
    }

    /// Cached floor bitmap for a view size. Cheap to call from a SwiftUI body.
    static func cachedGround(size: CGSize) -> UIImage {
        guard size.width > 1, size.height > 1 else {
            return UIImage()
        }
        let rounded = CGSize(width: size.width.rounded(), height: size.height.rounded())
        let key = "\(Int(rounded.width))x\(Int(rounded.height))"
        if let hit = cache[key] { return hit }
        let image = groundImage(size: rounded)
        if cache.count > 6 { cache.removeAll() }
        cache[key] = image
        return image
    }

    /// The garden floor as a bitmap. Also used by the art preview screen.
    static func groundImage(size: CGSize) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)

        let image = renderer.image { context in
            let cg = context.cgContext
            let w = size.width, h = size.height

            // Grass gradient, painted over a solid fill so the bitmap is never
            // left with uninitialised pixels if the gradient is skipped.
            Theme.grass.setFill()
            UIBezierPath(rect: CGRect(origin: .zero, size: size)).fill()

            let colors = [Theme.grassLight.cgColor, Theme.grass.cgColor, Theme.grassDark.cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.55, 1]) {
                cg.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 0, y: 0),
                    end: CGPoint(x: 0, y: h),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            }

            var rng = SeededGenerator(seed: 20_240_101)

            // Grass tufts
            for _ in 0..<220 {
                let x = CGFloat.random(in: 0...w, using: &rng)
                let y = CGFloat.random(in: 0...h, using: &rng)
                let length = CGFloat.random(in: 4...11, using: &rng)
                let tint = CGFloat.random(in: 0...1, using: &rng)
                let color = ChaoArt.blend(Theme.grassLight, with: Theme.grassDark, amount: tint)
                color.withAlphaComponent(0.5).setStroke()
                let tuft = UIBezierPath()
                tuft.move(to: CGPoint(x: x, y: y))
                tuft.addQuadCurve(
                    to: CGPoint(x: x + length * 0.4, y: y - length),
                    controlPoint: CGPoint(x: x - length * 0.3, y: y - length * 0.6)
                )
                tuft.lineWidth = 1.6
                tuft.stroke()
            }

            // Dirt path sweeping from the bottom centre up to the tree
            // A quadratic spine stroked in short segments so the path tapers
            // from the bottom edge up to the tree instead of ending in a wall.
            let spineStart = CGPoint(x: w * 0.47, y: h * 1.02)
            let spineControl = CGPoint(x: w * 0.37, y: h * 0.60)
            let spineEnd = CGPoint(x: w * 0.185, y: h * 0.268)
            UIColor(red: 0.82, green: 0.73, blue: 0.55, alpha: 0.62).setStroke()
            let steps = 64
            for step in 0..<steps {
                let t0 = CGFloat(step) / CGFloat(steps)
                let t1 = CGFloat(step + 1) / CGFloat(steps)
                let a = Self.quadratic(spineStart, spineControl, spineEnd, t0)
                let b = Self.quadratic(spineStart, spineControl, spineEnd, t1)
                let segment = UIBezierPath()
                segment.move(to: a)
                segment.addLine(to: b)
                segment.lineWidth = (0.155 - 0.10 * t0) * w
                segment.lineCapStyle = .round
                segment.stroke()
            }

            // A few daisies so the lawn is not just tufts
            var flowerRng = SeededGenerator(seed: 7_310_042)
            for _ in 0..<14 {
                let x = CGFloat.random(in: 0...w, using: &flowerRng)
                let y = CGFloat.random(in: h * 0.22...h, using: &flowerRng)
                let r = CGFloat.random(in: 2.4...4.2, using: &flowerRng)
                let centre = CGPoint(x: x, y: y)
                UIColor.white.withAlphaComponent(0.85).setFill()
                for petal in 0..<5 {
                    let angle = CGFloat(petal) * (.pi * 2 / 5)
                    let petalCentre = CGPoint(x: centre.x + cos(angle) * r, y: centre.y + sin(angle) * r)
                    UIBezierPath(ovalIn: CGRect(x: petalCentre.x - r * 0.75, y: petalCentre.y - r * 0.75,
                                                width: r * 1.5, height: r * 1.5)).fill()
                }
                UIColor(red: 0.98, green: 0.80, blue: 0.28, alpha: 0.95).setFill()
                UIBezierPath(ovalIn: CGRect(x: centre.x - r * 0.6, y: centre.y - r * 0.6,
                                            width: r * 1.2, height: r * 1.2)).fill()
            }

            // Pond, bottom right
            let pondRect = CGRect(x: w * 0.60, y: h * 0.80, width: w * 0.44, height: h * 0.14)
            Theme.pondDeep.withAlphaComponent(0.55).setFill()
            UIBezierPath(ovalIn: pondRect.insetBy(dx: -w * 0.01, dy: -h * 0.006)).fill()
            Theme.pond.setFill()
            UIBezierPath(ovalIn: pondRect).fill()
            UIColor.white.withAlphaComponent(0.35).setStroke()
            let shimmer = UIBezierPath(
                ovalIn: CGRect(x: pondRect.minX + pondRect.width * 0.16, y: pondRect.minY + pondRect.height * 0.24,
                               width: pondRect.width * 0.34, height: pondRect.height * 0.26)
            )
            shimmer.lineWidth = 2
            shimmer.stroke()

            // Fence along the top
            let postColor = UIColor(red: 0.94, green: 0.90, blue: 0.80, alpha: 1)
            let railColor = UIColor(red: 0.88, green: 0.83, blue: 0.71, alpha: 1)
            let fenceTop = h * 0.055
            railColor.setFill()
            UIBezierPath(rect: CGRect(x: 0, y: fenceTop + 8, width: w, height: 7)).fill()
            UIBezierPath(rect: CGRect(x: 0, y: fenceTop + 26, width: w, height: 7)).fill()
            postColor.setFill()
            var x = w * 0.03
            while x < w {
                UIBezierPath(roundedRect: CGRect(x: x, y: fenceTop, width: 9, height: 38), cornerRadius: 3).fill()
                x += w * 0.085
            }

            // Corner bushes
            for corner in [(0.05, 0.92, 0.16), (0.95, 0.90, 0.14), (0.04, 0.34, 0.11)] as [(CGFloat, CGFloat, CGFloat)] {
                let r = corner.2 * w
                Theme.leaf.withAlphaComponent(0.85).setFill()
                UIBezierPath(ovalIn: CGRect(x: corner.0 * w - r / 2, y: corner.1 * h - r / 2, width: r, height: r * 0.8)).fill()
                Theme.leafLight.withAlphaComponent(0.9).setFill()
                UIBezierPath(ovalIn: CGRect(x: corner.0 * w - r / 2 + r * 0.15, y: corner.1 * h - r / 2 - r * 0.05, width: r * 0.6, height: r * 0.5)).fill()
            }
        }

        return image
    }
}
