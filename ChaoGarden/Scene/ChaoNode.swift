import SpriteKit
import UIKit
import ChaoCore

/// One Chao on screen: shadow, sprite, name tag and a sleep bubble.
final class ChaoNode: SKNode {
    private let shadow: SKShapeNode
    private let flip = SKNode()
    private let sprite = SKSpriteNode()
    private let nameLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let sleepLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")

    private var signature = ""
    private var currentBehavior: Behavior?

    init(chao: Chao) {
        shadow = SKShapeNode(ellipseOf: CGSize(width: 46, height: 14))
        super.init()

        shadow.fillColor = UIColor.black.withAlphaComponent(0.16)
        shadow.strokeColor = .clear
        addChild(shadow)

        addChild(flip)
        flip.addChild(sprite)

        nameLabel.fontSize = 13
        nameLabel.fontColor = UIColor(white: 0.12, alpha: 0.9)
        nameLabel.verticalAlignmentMode = .center
        nameLabel.horizontalAlignmentMode = .center
        addChild(nameLabel)

        sleepLabel.text = "z"
        sleepLabel.fontSize = 18
        sleepLabel.fontColor = UIColor(white: 0.15, alpha: 0.85)
        sleepLabel.verticalAlignmentMode = .center
        sleepLabel.isHidden = true
        addChild(sleepLabel)

        isUserInteractionEnabled = false
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func update(with chao: Chao, sceneSize: CGSize) {
        guard sceneSize.width > 1, sceneSize.height > 1 else { return }
        position = CGPoint(x: chao.position.x * sceneSize.width, y: chao.position.y * sceneSize.height)
        zPosition = 100 + chao.position.y * 200

        let egg = chao.isEgg
        let scale: CGFloat = chao.stage == .adult ? 1.12 : 1.0
        let size = CGSize(
            width: (egg ? 64 : 96) * scale,
            height: (egg ? 78 : 112) * scale
        )

        let traits = chao.traits.map(\.rawValue).sorted().joined(separator: ",")
        let newSignature = [
            chao.palette.rawValue,
            chao.evolution.kind.rawValue,
            chao.evolution.alignment.rawValue,
            chao.stage.rawValue,
            chao.mood.rawValue,
            traits
        ].joined(separator: "|")

        if newSignature != signature {
            signature = newSignature
            sprite.texture = ChaoArt.texture(for: chao, size: size)
            sprite.size = size
            pop()
        }

        shadow.position = CGPoint(x: 0, y: -size.height * 0.46)
        shadow.xScale = egg ? 0.85 : 1
        shadow.yScale = egg ? 0.9 : 1

        nameLabel.text = chao.name
        nameLabel.position = CGPoint(x: 0, y: -size.height * 0.60)
        nameLabel.alpha = egg ? 0.7 : 1

        sleepLabel.position = CGPoint(x: size.width * 0.34, y: size.height * 0.40)
        sleepLabel.isHidden = chao.behavior != .sleep

        flip.xScale = chao.facing >= 0 ? 1 : -1

        animate(behavior: chao.behavior)
    }

    /// Squash-and-stretch when the sprite changes (hatch, evolution, mood).
    private func pop() {
        flip.removeAction(forKey: "pop")
        flip.yScale = 0.86
        flip.run(.scaleY(to: 1.0, duration: 0.22), withKey: "pop")
    }

    private func animate(behavior: Behavior) {
        guard currentBehavior != behavior else { return }
        currentBehavior = behavior

        sprite.removeAllActions()
        sprite.position = .zero
        sprite.setScale(1)
        sprite.zRotation = 0

        switch behavior {
        case .walk, .forage:
            sprite.run(.repeatForever(.sequence([
                .moveBy(x: 0, y: 4, duration: 0.16),
                .moveBy(x: 0, y: -4, duration: 0.16)
            ])))
        case .fly:
            sprite.run(.repeatForever(.sequence([
                .moveBy(x: 0, y: 7, duration: 0.42),
                .moveBy(x: 0, y: -7, duration: 0.42)
            ])))
        case .swim:
            sprite.run(.repeatForever(.sequence([
                .scaleY(to: 0.95, duration: 0.55),
                .scaleY(to: 1.0, duration: 0.55)
            ])))
        case .play:
            sprite.run(.repeatForever(.sequence([
                .rotate(byAngle: 0.10, duration: 0.22),
                .rotate(byAngle: -0.20, duration: 0.44),
                .rotate(byAngle: 0.10, duration: 0.22)
            ])))
        case .eat:
            sprite.run(.repeatForever(.sequence([
                .scale(to: 1.06, duration: 0.14),
                .scale(to: 1.0, duration: 0.14)
            ])))
        case .sleep:
            sprite.run(.repeatForever(.sequence([
                .scaleY(to: 0.93, duration: 0.9),
                .scaleY(to: 1.0, duration: 0.9)
            ])))
        case .idle:
            sprite.run(.repeatForever(.sequence([
                .moveBy(x: 0, y: 2.5, duration: 0.9),
                .moveBy(x: 0, y: -2.5, duration: 0.9)
            ])))
        }
    }
}
