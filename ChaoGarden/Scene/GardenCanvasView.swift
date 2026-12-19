import SwiftUI
import UIKit
import Combine
import ChaoCore

/// The garden itself. Drawn with SwiftUI's `Canvas` so the picture is identical
/// on device, in the simulator and in a screenshot: no Metal layer, no node
/// graph, no texture cache to get out of sync.
struct GardenCanvasView: View {
    let store: GardenStore

    @State private var lastTick: Date?
    private let ticker = Timer.publish(every: 1.0 / 30.0, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Image(uiImage: GardenArt.cachedGround(size: geo.size))
                    .resizable()
                    .frame(width: geo.size.width, height: geo.size.height)

                TimelineView(.animation) { timeline in
                    Canvas { context, size in
                        draw(
                            in: context,
                            size: size,
                            time: timeline.date.timeIntervalSinceReferenceDate
                        )
                    }
                }
            }
            .contentShape(Rectangle())
            .gesture(
                SpatialTapGesture().onEnded { value in
                    select(at: value.location, size: geo.size)
                }
            )
        }
        .background(Color(uiColor: Theme.grass))
        .onReceive(ticker) { now in
            let dt = lastTick.map { min(max(now.timeIntervalSince($0), 0), 0.12) } ?? 0
            lastTick = now
            store.tick(dt: dt)
        }
        .accessibilityIdentifier("garden-scene")
    }

    // MARK: - Drawing

    private func draw(in context: GraphicsContext, size: CGSize, time: Double) {
        guard size.width > 1, size.height > 1 else { return }
        var ctx = context
        let garden = store.garden
        let tuning = store.tuning

        drawTree(in: &ctx, size: size, tuning: tuning, fruit: garden.treeFruit)

        for chao in garden.chao {
            drawChao(chao, in: &ctx, size: size, time: time)
        }

        if garden.isNight(tuning: tuning) {
            ctx.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .color(Color(uiColor: Theme.skyNight).opacity(0.42))
            )
        }
    }

    private func drawTree(in ctx: inout GraphicsContext, size: CGSize, tuning: Tuning, fruit: Int) {
        let scale = min(max(size.width / 390, 0.85), 2.2)
        let base = CGPoint(
            x: tuning.treePosition.x * size.width,
            y: (1 - tuning.treePosition.y) * size.height
        )

        let trunkWidth = 16 * scale
        let trunkHeight = 54 * scale
        let trunkRect = CGRect(
            x: base.x - trunkWidth / 2,
            y: base.y - trunkHeight,
            width: trunkWidth,
            height: trunkHeight
        )
        ctx.fill(
            Path(roundedRect: trunkRect, cornerRadius: 5 * scale),
            with: .color(Color(uiColor: Theme.trunk))
        )

        let canopy: [(CGFloat, CGFloat, CGFloat)] = [(0, 74, 40), (-26, 60, 30), (26, 60, 30), (0, 52, 26)]
        for (dx, dy, radius) in canopy {
            let rect = CGRect(
                x: base.x + (dx - radius) * scale,
                y: base.y - (dy + radius) * scale,
                width: 2 * radius * scale,
                height: 2 * radius * scale
            )
            ctx.fill(Path(ellipseIn: rect), with: .color(Color(uiColor: Theme.leaf)))
            let shine = CGRect(
                x: rect.minX + rect.width * 0.18,
                y: rect.minY + rect.height * 0.14,
                width: rect.width * 0.55,
                height: rect.height * 0.5
            )
            ctx.fill(
                Path(ellipseIn: shine),
                with: .color(Color(uiColor: Theme.leafLight).opacity(0.75))
            )
        }

        let spots: [CGPoint] = [CGPoint(x: -22, y: 62), CGPoint(x: 20, y: 68), CGPoint(x: 4, y: 50)]
        for index in 0..<max(0, min(fruit, spots.count)) {
            let radius = 5.5 * scale
            let centre = CGPoint(x: base.x + spots[index].x * scale, y: base.y - spots[index].y * scale)
            ctx.fill(
                Path(ellipseIn: CGRect(x: centre.x - radius, y: centre.y - radius,
                                       width: radius * 2, height: radius * 2)),
                with: .color(Color(red: 0.92, green: 0.35, blue: 0.32))
            )
        }
    }

    private func drawChao(_ chao: Chao, in ctx: inout GraphicsContext, size: CGSize, time: Double) {
        let centre = CGPoint(
            x: chao.position.x * size.width,
            y: (1 - chao.position.y) * size.height
        )
        let isEgg = chao.isEgg
        let stageScale: CGFloat = chao.stage == .adult ? 1.12 : 1.0
        let spriteSize = CGSize(
            width: (isEgg ? 64 : 96) * stageScale,
            height: (isEgg ? 78 : 112) * stageScale
        )

        let shadow = CGRect(
            x: centre.x - spriteSize.width * 0.22,
            y: centre.y + spriteSize.height * 0.40,
            width: spriteSize.width * 0.44,
            height: 13
        )
        ctx.fill(Path(ellipseIn: shadow), with: .color(Color.black.opacity(0.16)))

        let phase = time * 2 + Double(chao.position.x) * 6
        var bob: CGFloat = 0
        var squash: CGFloat = 1
        var rotation: CGFloat = 0
        switch chao.behavior {
        case .idle:
            bob = CGFloat(sin(phase * 1.1)) * 2.5
        case .walk, .forage:
            bob = CGFloat(abs(sin(phase * 3))) * 4
        case .fly:
            bob = CGFloat(sin(phase * 1.2)) * 7
        case .swim:
            squash = 1 + CGFloat(sin(phase * 1.1)) * 0.05
        case .play:
            rotation = CGFloat(sin(phase * 2)) * 0.10
        case .eat:
            squash = 1 + CGFloat(abs(sin(phase * 3.5))) * 0.06
        case .sleep:
            squash = 1 - CGFloat(abs(sin(phase * 0.7))) * 0.07
        }

        var layer = ctx
        layer.translateBy(x: centre.x, y: centre.y + bob)
        if rotation != 0 {
            layer.rotate(by: .radians(Double(rotation)))
        }
        layer.scaleBy(x: chao.facing >= 0 ? 1 : -1, y: squash)
        layer.draw(
            Image(uiImage: ChaoArt.image(for: chao, size: spriteSize)),
            in: CGRect(
                x: -spriteSize.width / 2,
                y: -spriteSize.height / 2,
                width: spriteSize.width,
                height: spriteSize.height
            )
        )

        let name = Text(chao.name)
            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
            .foregroundStyle(Color(white: isEgg ? 0.42 : 0.12))
        ctx.draw(name, at: CGPoint(x: centre.x, y: centre.y + spriteSize.height * 0.52 + 9))

        if chao.behavior == .sleep {
            let z = Text("z")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(Color(white: 0.2))
            ctx.draw(z, at: CGPoint(x: centre.x + spriteSize.width * 0.36,
                                    y: centre.y - spriteSize.height * 0.40 + bob))
        }
    }

    // MARK: - Touch

    private func select(at point: CGPoint, size: CGSize) {
        guard size.width > 1, size.height > 1 else { return }
        var best: (id: UUID, distance: CGFloat)?
        for chao in store.garden.chao {
            let centre = CGPoint(
                x: chao.position.x * size.width,
                y: (1 - chao.position.y) * size.height
            )
            let dx = centre.x - point.x
            let dy = centre.y - point.y
            let distance = (dx * dx + dy * dy).squareRoot()
            guard distance < 90 else { continue }
            if best == nil || distance < best!.distance {
                best = (chao.id, distance)
            }
        }
        if let best {
            store.select(best.id)
        }
    }
}
