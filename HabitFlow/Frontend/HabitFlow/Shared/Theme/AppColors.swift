import SwiftUI
import UIKit

enum AppColors {
    static let primary = Color(light: Color(hex: "287D78"), dark: Color(hex: "65B7AE"))
    static let secondary = Color(light: Color(hex: "A8C3A0"), dark: Color(hex: "789A75"))
    static let sageText = Color(light: Color(hex: "5F765B"), dark: Color(hex: "B2D1A7"))
    static let calmBlue = Color(light: Color(hex: "8EB6D8"), dark: Color(hex: "34546E"))
    static let accent = Color(light: Color(hex: "527D9F"), dark: Color(hex: "92C1E2"))
    static let freshGreen = Color(light: Color(hex: "4CAF80"), dark: Color(hex: "69D69A"))
    static let softMint = Color(light: Color(hex: "E6F2EC"), dark: Color(hex: "1B3029"))
    static let offWhite = Color(light: Color(hex: "F7F9F7"), dark: Color(hex: "101B18"))
    static let darkForest = Color(light: Color(hex: "203D36"), dark: Color(hex: "E5F1EB"))
    static let mutedGrey = Color(light: Color(hex: "71827D"), dark: Color(hex: "B2C1BB"))
    static let softRed = Color(light: Color(hex: "D96C6C"), dark: Color(hex: "EF8585"))

    static let background = Color(
        light: Color(hex: "F7F9F7"),
        dark: Color(hex: "101B18")
    )
    static let cardBackground = Color(
        light: .white,
        dark: Color(hex: "1B2A25")
    )
    static let secondaryCardBackground = Color(
        light: Color(hex: "E6F2EC"),
        dark: Color(hex: "243B33")
    )
    static let border = Color(
        light: Color(hex: "DCE7E1"),
        dark: Color(hex: "39534A")
    )
    static let textPrimary = Color(
        light: Color(hex: "203D36"),
        dark: Color(hex: "E5F1EB")
    )
    static let textSecondary = Color(
        light: Color(hex: "71827D"),
        dark: Color(hex: "B2C1BB")
    )

    static let success = Color(
        light: Color(hex: "287D58"),
        dark: Color(hex: "69D69A")
    )
    static let pending = Color(
        light: Color(hex: "5D7668"),
        dark: Color(hex: "A8C3A0")
    )
    static let skipped = Color(
        light: Color(hex: "527D9F"),
        dark: Color(hex: "92C1E2")
    )
    static let error = Color(
        light: Color(hex: "B84F55"),
        dark: Color(hex: "EF8585")
    )

    static func color(for status: HabitStatus) -> Color {
        switch status {
        case .completed: return success
        case .pending: return pending
        case .skipped: return skipped
        }
    }

    static func color(for category: HabitCategory) -> Color {
        switch category {
        case .fitness: return freshGreen
        case .reading: return primary
        case .mindfulness: return sageText
        case .hydration: return accent
        case .study: return primary
        case .productivity: return freshGreen
        case .sleep: return accent
        case .nutrition: return sageText
        case .personal: return accent
        case .other: return mutedGrey
        }
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let red, green, blue: UInt64
        switch cleaned.count {
        case 6:
            (red, green, blue) = (value >> 16, value >> 8 & 0xFF, value & 0xFF)
        default:
            (red, green, blue) = (40, 125, 120)
        }
        self.init(
            .sRGB,
            red: Double(red) / 255,
            green: Double(green) / 255,
            blue: Double(blue) / 255,
            opacity: 1
        )
    }

    init(light: Color, dark: Color) {
        self.init(UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
    }
}
