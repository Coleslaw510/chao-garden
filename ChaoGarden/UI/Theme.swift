import SwiftUI
import UIKit
import ChaoCore

/// One place for the garden's palette so the scene and the UI never drift apart.
enum Theme {
    // Sky and ground
    static let sky = UIColor(red: 0.62, green: 0.85, blue: 0.95, alpha: 1)
    static let skyNight = UIColor(red: 0.09, green: 0.12, blue: 0.26, alpha: 1)
    static let grass = UIColor(red: 0.55, green: 0.80, blue: 0.45, alpha: 1)
    static let grassDark = UIColor(red: 0.42, green: 0.70, blue: 0.36, alpha: 1)
    static let grassLight = UIColor(red: 0.68, green: 0.87, blue: 0.53, alpha: 1)
    static let pond = UIColor(red: 0.35, green: 0.72, blue: 0.90, alpha: 1)
    static let pondDeep = UIColor(red: 0.22, green: 0.58, blue: 0.80, alpha: 1)
    static let trunk = UIColor(red: 0.48, green: 0.34, blue: 0.22, alpha: 1)
    static let leaf = UIColor(red: 0.28, green: 0.62, blue: 0.34, alpha: 1)
    static let leafLight = UIColor(red: 0.42, green: 0.75, blue: 0.42, alpha: 1)

    // UI
    static let ink = Color(red: 0.11, green: 0.16, blue: 0.20)
    static let inkSoft = Color(red: 0.35, green: 0.42, blue: 0.46)
    static let card = Color.white.opacity(0.92)
    static let accent = Color(red: 0.29, green: 0.68, blue: 0.35)
    static let ringGold = Color(red: 0.98, green: 0.78, blue: 0.24)
    static let driveSwim = Color(red: 0.97, green: 0.84, blue: 0.28)   // yellow
    static let driveFly = Color(red: 0.62, green: 0.45, blue: 0.90)    // purple
    static let driveRun = Color(red: 0.36, green: 0.78, blue: 0.40)    // green
    static let drivePower = Color(red: 0.90, green: 0.33, blue: 0.30)  // red

    static func driveColor(_ kind: DriveKind) -> Color {
        switch kind {
        case .swim: return driveSwim
        case .fly: return driveFly
        case .run: return driveRun
        case .power: return drivePower
        }
    }

    static func driveUIColor(_ kind: DriveKind) -> UIColor {
        UIColor(driveColor(kind))
    }

    static func statColor(_ stat: ChaoStat) -> Color {
        switch stat {
        case .swim: return Color(red: 0.30, green: 0.66, blue: 0.92)
        case .fly: return Color(red: 0.62, green: 0.45, blue: 0.90)
        case .run: return Color(red: 0.36, green: 0.78, blue: 0.40)
        case .power: return Color(red: 0.90, green: 0.40, blue: 0.30)
        case .stamina: return Color(red: 0.96, green: 0.68, blue: 0.26)
        }
    }

    static func alignmentColor(forShift shift: Int) -> Color {
        if shift > 0 { return alignmentColor(.hero) }
        if shift < 0 { return alignmentColor(.dark) }
        return alignmentColor(.neutral)
    }

    static func alignmentColor(_ alignment: ChaoAlignment) -> Color {
        switch alignment {
        case .hero: return Color(red: 0.95, green: 0.72, blue: 0.20)
        case .dark: return Color(red: 0.45, green: 0.30, blue: 0.60)
        case .neutral: return Color(red: 0.40, green: 0.62, blue: 0.70)
        }
    }

    static func moodEmoji(_ mood: Mood) -> String {
        switch mood {
        case .happy: return "😊"
        case .content: return "🙂"
        case .hungry: return "🍎"
        case .sleepy: return "😴"
        case .lonely: return "🥺"
        case .grumpy: return "😤"
        }
    }
}
