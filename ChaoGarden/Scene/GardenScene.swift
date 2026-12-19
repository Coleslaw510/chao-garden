import SpriteKit
import UIKit
import ChaoCore

/// The garden itself. Owns nothing about game rules: it ticks the store and
/// mirrors the Chao it finds there.
final class GardenScene: SKScene {
    weak var store: GardenStore?

    private var ground: SKSpriteNode?
    private var nightOverlay: SKSpriteNode?
    private var tree: SKNode?
    private var chaoNodes: [UUID: ChaoNode] = [:]
    private var lastUpdateTime: TimeInterval = 0
    private var wasNight = false
    private var lastTreeFruit = -1

    override func didMove(to view: SKView) {
        anchorPoint = .zero
        scaleMode = .resizeFill
        backgroundColor = Theme.grass
        rebuild()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard size.width > 1, size.height > 1 else { return }
        rebuild()
    }

    // MARK: - Layout

    private func rebuild() {
        guard size.width > 1, size.height > 1 else { return }

        ground?.removeFromParent()
        let texture = GardenArt.groundTexture(size: size)
        let sprite = SKSpriteNode(texture: texture, size: size)
        sprite.anchorPoint = .zero
        sprite.position = .zero
        sprite.zPosition = -100
        addChild(sprite)
        ground = sprite

        rebuildTree(fruitCount: store?.garden.treeFruit ?? 2)

        nightOverlay?.removeFromParent()
        let overlay = SKSpriteNode(color: Theme.skyNight, size: size)
        overlay.anchorPoint = .zero
        overlay.position = .zero
        overlay.zPosition = 900
        overlay.alpha = wasNight ? 0.45 : 0
        overlay.isUserInteractionEnabled = false
        addChild(overlay)
        nightOverlay = overlay
    }

    private func rebuildTree(fruitCount: Int) {
        lastTreeFruit = fruitCount
        let position = tree?.position ?? CGPoint(
            x: (store?.tuning.treePosition.x ?? 0.17) * size.width,
            y: (store?.tuning.treePosition.y ?? 0.74) * size.height
        )
        tree?.removeFromParent()

        let node = GardenArt.treeNode(fruitCount: fruitCount, scale: max(0.8, size.width / 390))
        node.position = position
        node.zPosition = 90
        addChild(node)
        tree = node
    }

    // MARK: - Frame

    override func update(_ currentTime: TimeInterval) {
        guard let store else { return }

        let dt: Double
        if lastUpdateTime == 0 {
            dt = 0
        } else {
            dt = min(max(currentTime - lastUpdateTime, 0), 0.1)
        }
        lastUpdateTime = currentTime

        store.tick(dt: dt)
        sync(garden: store.garden, tuning: store.tuning)
    }

    private func sync(garden: Garden, tuning: Tuning) {
        let alive = Set(garden.chao.map(\.id))
        for (id, node) in chaoNodes where !alive.contains(id) {
            node.removeFromParent()
            chaoNodes.removeValue(forKey: id)
        }

        for chao in garden.chao {
            let node: ChaoNode
            if let existing = chaoNodes[chao.id] {
                node = existing
            } else {
                node = ChaoNode(chao: chao)
                addChild(node)
                chaoNodes[chao.id] = node
            }
            node.update(with: chao, sceneSize: size)
        }

        if garden.treeFruit != lastTreeFruit {
            rebuildTree(fruitCount: garden.treeFruit)
        }

        let night = garden.isNight(tuning: tuning)
        if night != wasNight {
            wasNight = night
            nightOverlay?.run(.fadeAlpha(to: night ? 0.45 : 0.0, duration: 2.0))
        }
    }

    // MARK: - Touch

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let store else { return }
        let point = touch.location(in: self)

        var best: (id: UUID, distance: CGFloat)?
        for (id, node) in chaoNodes {
            let dx = node.position.x - point.x
            let dy = node.position.y - point.y
            let distance = (dx * dx + dy * dy).squareRoot()
            guard distance < 85 else { continue }
            if best == nil || distance < best!.distance {
                best = (id, distance)
            }
        }

        if let best {
            store.select(best.id)
        }
    }
}
