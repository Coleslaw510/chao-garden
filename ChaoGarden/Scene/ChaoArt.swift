import UIKit
import SpriteKit
import ChaoCore

/// Draws Chao in code.
///
/// Nothing here is traced from SEGA art — these are original placeholder
/// sprites so the repo can be public. The texture lookup is the seam where real
/// artwork drops in later: see `docs/ASSETS.md`.
enum ChaoArt {
    private static var cache: [String: SKTexture] = [:]
    private static var imageCache: [String: UIImage] = [:]

    static func texture(for chao: Chao, size: CGSize) -> SKTexture {
        let key = signature(chao, size)
        if let cached = cache[key] { return cached }
        let texture = SKTexture(image: image(for: chao, size: size))
        texture.filteringMode = .linear
        cache[key] = texture
        return texture
    }

    /// Cached bitmap for SwiftUI avatars.
    static func image(for chao: Chao, size: CGSize) -> UIImage {
        let key = signature(chao, size)
        if let cached = imageCache[key] { return cached }
        let rendered = render(chao, size: size)
        imageCache[key] = rendered
        return rendered
    }

    static func clearCache() {
        cache.removeAll()
        imageCache.removeAll()
    }

    private static func signature(_ chao: Chao, _ size: CGSize) -> String {
        let traits = chao.traits.map(\.rawValue).sorted().joined(separator: ",")
        return [
            chao.palette.rawValue,
            chao.evolution.kind.rawValue,
            chao.evolution.alignment.rawValue,
            chao.stage.rawValue,
            chao.mood.rawValue,
            traits,
            "\(Int(size.width))x\(Int(size.height))"
        ].joined(separator: "|")
    }

    // MARK: - Palette

    static func bodyColor(_ palette: ChaoPalette) -> UIColor {
        switch palette {
        case .sky: return UIColor(red: 0.60, green: 0.82, blue: 0.97, alpha: 1)
        case .mint: return UIColor(red: 0.65, green: 0.90, blue: 0.76, alpha: 1)
        case .peach: return UIColor(red: 0.99, green: 0.79, blue: 0.66, alpha: 1)
        case .lilac: return UIColor(red: 0.80, green: 0.71, blue: 0.97, alpha: 1)
        case .sand: return UIColor(red: 0.95, green: 0.88, blue: 0.66, alpha: 1)
        case .slate: return UIColor(red: 0.62, green: 0.71, blue: 0.80, alpha: 1)
        }
    }

    static func blend(_ a: UIColor, with b: UIColor, amount: CGFloat) -> UIColor {
        var ar: CGFloat = 0, ag: CGFloat = 0, ab: CGFloat = 0, aa: CGFloat = 0
        var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0, ba: CGFloat = 0
        _ = a.getRed(&ar, green: &ag, blue: &ab, alpha: &aa)
        _ = b.getRed(&br, green: &bg, blue: &bb, alpha: &ba)
        let t = min(max(amount, 0), 1)
        return UIColor(
            red: ar + (br - ar) * t,
            green: ag + (bg - ag) * t,
            blue: ab + (bb - ab) * t,
            alpha: aa + (ba - aa) * t
        )
    }

    // MARK: - Render

    static func render(_ chao: Chao, size: CGSize) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 2
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { context in
            let rect = CGRect(origin: .zero, size: size)
            if chao.isEgg {
                drawEgg(rect: rect, palette: chao.palette, hatch: chao.hatchProgress)
            } else {
                drawChao(rect: rect, chao: chao)
            }
        }
    }

    private static func drawEgg(rect: CGRect, palette: ChaoPalette, hatch: Double) {
        let w = rect.width, h = rect.height
        let base = bodyColor(palette)
        let light = blend(base, with: .white, amount: 0.55)
        let shade = blend(base, with: .black, amount: 0.18)

        let egg = CGRect(x: rect.minX + 0.13 * w, y: rect.minY + 0.08 * h, width: 0.74 * w, height: 0.82 * h)

        shade.setFill()
        UIBezierPath(ovalIn: egg.offsetBy(dx: 0, dy: h * 0.02)).fill()
        base.setFill()
        UIBezierPath(ovalIn: egg).fill()

        light.setFill()
        UIBezierPath(ovalIn: CGRect(
            x: egg.minX + 0.14 * egg.width,
            y: egg.minY + 0.10 * egg.height,
            width: 0.26 * egg.width,
            height: 0.34 * egg.height
        )).fill()

        shade.setFill()
        for spot in [(0.64, 0.52, 0.11), (0.42, 0.70, 0.08), (0.58, 0.80, 0.06)] {
            let d = spot.2 * egg.width
            UIBezierPath(ovalIn: CGRect(
                x: egg.minX + spot.0 * egg.width - d / 2,
                y: egg.minY + spot.1 * egg.height - d / 2,
                width: d,
                height: d * 0.85
            )).fill()
        }

        // A crack appears as the egg gets close to hatching.
        guard hatch > 0.55 else { return }
        let crack = UIBezierPath()
        let startY = egg.minY + 0.30 * egg.height
        crack.move(to: CGPoint(x: egg.minX + 0.18 * egg.width, y: startY))
        let points: [(CGFloat, CGFloat)] = [(0.36, 0.24), (0.50, 0.34), (0.64, 0.26), (0.80, 0.36)]
        for point in points {
            crack.addLine(to: CGPoint(x: egg.minX + point.0 * egg.width, y: egg.minY + point.1 * egg.height))
        }
        blend(base, with: .black, amount: 0.45).setStroke()
        crack.lineWidth = max(1.5, w * 0.02)
        crack.lineJoinStyle = .round
        crack.stroke()
    }

    private static func drawChao(rect: CGRect, chao: Chao) {
        let w = rect.width, h = rect.height

        func box(_ cx: CGFloat, _ cy: CGFloat, _ rw: CGFloat, _ rh: CGFloat) -> CGRect {
            CGRect(x: rect.minX + (cx - rw / 2) * w, y: rect.minY + (cy - rh / 2) * h, width: rw * w, height: rh * h)
        }
        func oval(_ cx: CGFloat, _ cy: CGFloat, _ rw: CGFloat, _ rh: CGFloat, _ color: UIColor) {
            color.setFill()
            UIBezierPath(ovalIn: box(cx, cy, rw, rh)).fill()
        }

        let base = bodyColor(chao.palette)
        var body = base
        switch chao.evolution.alignment {
        case .hero: body = blend(base, with: .white, amount: 0.30)
        case .dark: body = blend(base, with: UIColor(red: 0.14, green: 0.09, blue: 0.22, alpha: 1), amount: 0.48)
        case .neutral: break
        }
        let shade = blend(body, with: .black, amount: 0.25)
        let light = blend(body, with: .white, amount: 0.42)
        let eyeWhite = UIColor.white
        let pupil = chao.evolution.alignment == .dark
            ? UIColor(red: 0.85, green: 0.20, blue: 0.22, alpha: 1)
            : UIColor(red: 0.16, green: 0.18, blue: 0.24, alpha: 1)

        let isFly = chao.evolution.kind == .fly || chao.traits.contains(.wings)
        let isSwim = chao.evolution.kind == .swim || chao.traits.contains(.fins)

        if isFly {
            drawWing(rect: rect, color: light, side: -1)
            drawWing(rect: rect, color: light, side: 1)
        }
        if isSwim {
            drawFin(rect: rect, color: light, side: -1)
            drawFin(rect: rect, color: light, side: 1)
        }

        // Feet and arms sit behind the body.
        oval(0.37, 0.945, 0.19, 0.085, shade)
        oval(0.63, 0.945, 0.19, 0.085, shade)
        oval(0.19, 0.71, 0.15, 0.11, shade)
        oval(0.81, 0.71, 0.15, 0.11, shade)

        // Body
        oval(0.5, 0.705, 0.60, 0.56, body)
        oval(0.5, 0.745, 0.36, 0.32, light)

        // Head
        oval(0.5, 0.375, 0.53, 0.46, body)
        oval(0.40, 0.30, 0.16, 0.10, light)

        // Ears / horns
        if chao.traits.contains(.ears) {
            oval(0.37, 0.14, 0.09, 0.24, body)
            oval(0.63, 0.14, 0.09, 0.24, body)
        }
        if chao.evolution.kind == .power || chao.traits.contains(.horns) {
            drawHorn(rect: rect, cx: 0.39, color: blend(body, with: .white, amount: 0.5))
            drawHorn(rect: rect, cx: 0.61, color: blend(body, with: .white, amount: 0.5))
        }

        // Floating ball on a stalk — the Chao silhouette cue.
        shade.setStroke()
        let stalk = UIBezierPath()
        stalk.move(to: CGPoint(x: rect.minX + 0.5 * w, y: rect.minY + 0.17 * h))
        stalk.addLine(to: CGPoint(x: rect.minX + 0.5 * w, y: rect.minY + 0.10 * h))
        stalk.lineWidth = max(1.5, w * 0.022)
        stalk.lineCapStyle = .round
        stalk.stroke()
        oval(0.5, 0.07, 0.11, 0.10, light)

        if chao.evolution.alignment == .hero {
            UIColor(red: 0.99, green: 0.82, blue: 0.30, alpha: 0.95).setStroke()
            let halo = UIBezierPath(ovalIn: box(0.5, 0.005, 0.26, 0.07))
            halo.lineWidth = max(1.5, w * 0.022)
            halo.stroke()
        }

        // Eyes
        let sleepy = chao.mood == .sleepy
        if sleepy {
            shade.setStroke()
            for cx in [0.42, 0.58] as [CGFloat] {
                let lash = UIBezierPath()
                lash.move(to: CGPoint(x: rect.minX + (cx - 0.05) * w, y: rect.minY + 0.385 * h))
                lash.addQuadCurve(
                    to: CGPoint(x: rect.minX + (cx + 0.05) * w, y: rect.minY + 0.385 * h),
                    controlPoint: CGPoint(x: rect.minX + cx * w, y: rect.minY + 0.405 * h)
                )
                lash.lineWidth = max(1.6, w * 0.022)
                lash.lineCapStyle = .round
                lash.stroke()
            }
        } else {
            oval(0.42, 0.375, 0.115, 0.135, eyeWhite)
            oval(0.58, 0.375, 0.115, 0.135, eyeWhite)
            oval(0.425, 0.385, 0.055, 0.065, pupil)
            oval(0.585, 0.385, 0.055, 0.065, pupil)
            UIColor.white.setFill()
            UIBezierPath(ovalIn: box(0.405, 0.355, 0.022, 0.026)).fill()
            UIBezierPath(ovalIn: box(0.565, 0.355, 0.022, 0.026)).fill()
        }

        // Mouth
        shade.setStroke()
        let mouthCenter = CGPoint(x: rect.minX + 0.5 * w, y: rect.minY + 0.455 * h)
        switch chao.mood {
        case .happy:
            let smile = UIBezierPath(
                arcCenter: mouthCenter,
                radius: w * 0.062,
                startAngle: 0.12 * .pi,
                endAngle: 0.88 * .pi,
                clockwise: true
            )
            smile.lineWidth = max(1.6, w * 0.022)
            smile.lineCapStyle = .round
            smile.stroke()
        case .hungry, .grumpy:
            let flat = UIBezierPath()
            flat.move(to: CGPoint(x: mouthCenter.x - w * 0.05, y: mouthCenter.y))
            flat.addLine(to: CGPoint(x: mouthCenter.x + w * 0.05, y: mouthCenter.y))
            flat.lineWidth = max(1.6, w * 0.022)
            flat.lineCapStyle = .round
            flat.stroke()
        case .lonely:
            let frown = UIBezierPath(
                arcCenter: CGPoint(x: mouthCenter.x, y: mouthCenter.y + h * 0.03),
                radius: w * 0.05,
                startAngle: 1.15 * .pi,
                endAngle: 1.85 * .pi,
                clockwise: true
            )
            frown.lineWidth = max(1.6, w * 0.022)
            frown.lineCapStyle = .round
            frown.stroke()
        case .content, .sleepy:
            let small = UIBezierPath(
                arcCenter: mouthCenter,
                radius: w * 0.045,
                startAngle: 0.2 * .pi,
                endAngle: 0.8 * .pi,
                clockwise: true
            )
            small.lineWidth = max(1.4, w * 0.02)
            small.lineCapStyle = .round
            small.stroke()
        }
    }

    private static func drawWing(rect: CGRect, color: UIColor, side: CGFloat) {
        let w = rect.width, h = rect.height
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + (0.5 + side * x) * w, y: rect.minY + y * h)
        }
        let path = UIBezierPath()
        path.move(to: point(0.20, 0.62))
        path.addQuadCurve(to: point(0.46, 0.44), controlPoint: point(0.38, 0.34))
        path.addQuadCurve(to: point(0.20, 0.62), controlPoint: point(0.34, 0.72))
        color.setFill()
        path.fill()
    }

    private static func drawFin(rect: CGRect, color: UIColor, side: CGFloat) {
        let w = rect.width, h = rect.height
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + (0.5 + side * x) * w, y: rect.minY + y * h)
        }
        let path = UIBezierPath()
        path.move(to: point(0.26, 0.66))
        path.addLine(to: point(0.48, 0.58))
        path.addLine(to: point(0.26, 0.80))
        path.close()
        color.setFill()
        path.fill()
    }

    private static func drawHorn(rect: CGRect, cx: CGFloat, color: UIColor) {
        let w = rect.width, h = rect.height
        let path = UIBezierPath()
        path.move(to: CGPoint(x: rect.minX + (cx - 0.05) * w, y: rect.minY + 0.20 * h))
        path.addLine(to: CGPoint(x: rect.minX + cx * w, y: rect.minY + 0.05 * h))
        path.addLine(to: CGPoint(x: rect.minX + (cx + 0.05) * w, y: rect.minY + 0.20 * h))
        path.close()
        color.setFill()
        path.fill()
    }
}
