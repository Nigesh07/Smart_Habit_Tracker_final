import SwiftUI

struct ProgressRing: View {
    let progress: Double
    var lineWidth: CGFloat = 12
    var size: CGFloat = 104
    var showPercentageLabel: Bool = true
    var tintColor: Color = AppColors.primary
    var trackColor: Color = AppColors.primary.opacity(0.14)
    var labelColor: Color = AppColors.textPrimary
    var detailColor: Color = AppColors.textSecondary

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var clampedProgress: Double {
        min(max(progress, 0), 1)
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(trackColor, lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: clampedProgress)
                .stroke(
                    tintColor,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.45), value: clampedProgress)

            if showPercentageLabel {
                VStack(spacing: 2) {
                    Text("\(Int((clampedProgress * 100).rounded()))%")
                        .font(AppTypography.headline)
                        .foregroundStyle(labelColor)
                    Text("Done")
                        .font(AppTypography.caption)
                        .foregroundStyle(detailColor)
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Daily progress")
        .accessibilityValue("\(Int((clampedProgress * 100).rounded())) percent")
    }
}
