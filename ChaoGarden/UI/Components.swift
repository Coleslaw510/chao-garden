import SwiftUI
import UIKit
import ChaoCore

/// Small rounded status pill used in the HUD.
struct Chip: View {
    let icon: String
    let text: String
    var tint: Color = .white

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
            Text(text)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .monospacedDigit()
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.white.opacity(0.88)))
        .overlay(Capsule().strokeBorder(tint.opacity(0.55), lineWidth: 1.5))
    }
}

/// Horizontal progress bar with a rounded cap.
struct Bar: View {
    let value: Double
    var color: Color
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.ink.opacity(0.10))
                Capsule()
                    .fill(color)
                    .frame(width: max(0, min(1, value)) * proxy.size.width)
            }
        }
        .frame(height: height)
    }
}

/// One Chao in the bottom roster strip.
struct ChaoChip: View {
    let chao: Chao
    let isSelected: Bool

    private var subtitle: String {
        if chao.isEgg { return "Egg" }
        return "\(chao.evolution.displayName) · \(Theme.moodEmoji(chao.mood))"
    }

    var body: some View {
        HStack(spacing: 7) {
            Image(uiImage: ChaoArt.image(for: chao, size: CGSize(width: 52, height: 62)))
                .resizable()
                .scaledToFit()
                .frame(width: 30, height: 36)

            VStack(alignment: .leading, spacing: 0) {
                Text(chao.name)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 9.5, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.inkSoft)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(
            Capsule().fill(isSelected ? Color.white : Color.white.opacity(0.72))
        )
        .overlay(
            Capsule().strokeBorder(isSelected ? Theme.accent : Color.black.opacity(0.06), lineWidth: isSelected ? 2 : 1)
        )
    }
}

/// Transient message shown after an action.
struct ToastView: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
            .foregroundStyle(Theme.ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(Capsule().fill(Color.white.opacity(0.96)))
            .overlay(Capsule().strokeBorder(Color.black.opacity(0.06), lineWidth: 1))
            .shadow(color: .black.opacity(0.14), radius: 10, y: 4)
            .padding(.horizontal, 24)
    }
}

/// Rounded label used for alignment / stage badges.
struct Badge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .heavy, design: .rounded))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(0.14)))
    }
}

/// Section heading inside sheets.
struct SectionTitle: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .heavy, design: .rounded))
            .foregroundStyle(Theme.inkSoft)
            .tracking(0.8)
    }
}
