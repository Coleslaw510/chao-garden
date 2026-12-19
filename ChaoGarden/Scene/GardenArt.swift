import UIKit
import SpriteKit
import ChaoCore

/// Draws the garden floor: grass, a dirt path, a pond, a fence and a fruit tree.
/// All procedural, so the public repo carries no third-party art.
enum GardenArt {
    static func groundTexture(size: CGSize) -> SKTexture {
        let texture = SKTexture(image: groundImage(size: size))
        texture.filteringMode = .linear
        return texture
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
            let rect = CGRect(origin: .zero, size: size)

            // Grass gradient
            let colors = [Theme.grassLight.cgColor, Theme.grass.cgColor, Theme.grassDark.cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.55, 1]) {
                cg.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: h), options: [])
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

            // Dirt path sweeping from the bottom centre to the tree
            let path = UIBezierPath()
            path.move(to: CGPoint(x: w * 0.30, y: h))
            path.addCurve(
                to: CGPoint(x: w * 0.20, y: h * 0.72),
                controlPoint1: CGPoint(x: w * 0.34, y: h * 0.88),
                controlPoint2: CGPoint(x: w * 0.26, y: h * 0.80)
            )
            path.addLine(to: CGPoint(x: w * 0.34, y: h * 0.70))
            path.addCurve(
                to: CGPoint(x: w * 0.52, y: h),
                controlPoint1: CGPoint(x: w * 0.44, y: h * 0.80),
                controlPoint2: CGPoint(x: w * 0.50, y: h * 0.90)
            )
            path.close()
            UIColor(red: 0.82, green: 0.73, blue: 0.55, alpha: 0.75).setFill()
            path.fill()

            // Pond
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
            for corner in [(0.05, 0.90, 0.16), (0.95, 0.88, 0.14), (0.04, 0.30, 0.11)] as [(CGFloat, CGFloat, CGFloat)] {
                let r = corner.2 * w
                Theme.leaf.withAlphaComponent(0.85).setFill()
                UIBezierPath(ovalIn: CGRect(x: corner.0 * w - r / 2, y: corner.1 * h - r / 2, width: r, height: r * 0.8)).fill()
                Theme.leafLight.withAlphaComponent(0.9).setFill()
                UIBezierPath(ovalIn: CGRect(x: corner.0 * w - r / 2 + r * 0.15, y: corner.1 * h - r / 2 - r * 0.05, width: r * 0.6, height: r * 0.5)).fill()
            }

            _ = rect
        }

        return image
    }

    /// A little fruit tree with fruit hanging on it.
    static func treeNode(fruitCount: Int, scale: CGFloat) -> SKNode {
        let node = SKNode()

        let trunk = SKShapeNode(rectOf: CGSize(width: 16 * scale, height: 54 * scale), cornerRadius: 5 * scale)
        trunk.fillColor = Theme.trunk
        trunk.strokeColor = ChaoArt.blend(Theme.trunk, with: .black, amount: 0.25)
        trunk.lineWidth = 1
        trunk.position = CGPoint(x: 0, y: 24 * scale)
        node.addChild(trunk)

        let canopyPositions: [(CGFloat, CGFloat, CGFloat)] = [
            (0, 74, 40), (-26, 60, 30), (26, 60, 30), (0, 52, 26)
        ]
        for canopy in canopyPositions {
            let blob = SKShapeNode(circleOfRadius: canopy.2 * scale)
            blob.fillColor = Theme.leaf
            blob.strokeColor = ChaoArt.blend(Theme.leaf, with: .black, amount: 0.15)
            blob.lineWidth = 1.5
            blob.position = CGPoint(x: canopy.0 * scale, y: canopy.1 * scale)
            node.addChild(blob)

            let shine = SKShapeNode(circleOfRadius: canopy.2 * scale * 0.55)
            shine.fillColor = Theme.leafLight
            shine.strokeColor = .clear
            shine.position = CGPoint(x: canopy.0 * scale - canopy.2 * scale * 0.2, y: canopy.1 * scale + canopy.2 * scale * 0.25)
            shine.alpha = 0.75
            node.addChild(shine)
        }

        for index in 0..<max(0, min(fruitCount, 3)) {
            let fruit = SKShapeNode(circleOfRadius: 5.5 * scale)
            fruit.fillColor = UIColor(red: 0.92, green: 0.35, blue: 0.32, alpha: 1)
            fruit.strokeColor = UIColor(red: 0.72, green: 0.20, blue: 0.20, alpha: 1)
            fruit.lineWidth = 1
            let spots: [CGPoint] = [
                CGPoint(x: -22, y: 62), CGPoint(x: 20, y: 68), CGPoint(x: 4, y: 50)
            ]
            fruit.position = CGPoint(x: spots[index].x * scale, y: spots[index].y * scale)
            node.addChild(fruit)
        }

        return node
    }
}
