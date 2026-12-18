import SwiftUI

enum AppTheme {
    static let primaryGradient = LinearGradient(
        colors: [AppColors.primary, AppColors.primary.opacity(0.88)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let cardShadowColor = Color.black.opacity(0.045)
    static let cardShadowRadius: CGFloat = 14
    static let cardShadowY: CGFloat = 5
}

struct HabitFlowCardModifier: ViewModifier {
    var padding: CGFloat = AppSpacing.md

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(AppColors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cornerRadiusMedium, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: AppSpacing.cornerRadiusMedium, style: .continuous)
                    .stroke(AppColors.border.opacity(0.8), lineWidth: 1)
            )
            .shadow(color: AppTheme.cardShadowColor, radius: AppTheme.cardShadowRadius, x: 0, y: AppTheme.cardShadowY)
    }
}

struct HabitFlowPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

extension View {
    func habitFlowCard(padding: CGFloat = AppSpacing.md) -> some View {
        modifier(HabitFlowCardModifier(padding: padding))
    }
}
