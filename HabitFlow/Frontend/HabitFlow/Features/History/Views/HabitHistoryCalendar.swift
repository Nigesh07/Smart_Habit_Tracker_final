import SwiftUI

struct HabitHistoryCalendar: View {
    let days: [CalendarDayStatus]

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 7)

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Text("28-Day Calendar")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                Spacer()
                HStack(spacing: AppSpacing.xs) {
                    legendDot(color: AppColors.success, label: "Done")
                    legendDot(color: AppColors.skipped, label: "Skipped")
                    legendDot(color: AppColors.error, label: "Missed")
                }
            }

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(days) { day in
                    VStack(spacing: 2) {
                        Text("\(day.dayNumber)")
                            .font(AppTypography.caption)
                            .foregroundStyle(textColor(for: day))
                            .frame(width: 34, height: 34)
                            .background(backgroundColor(for: day))
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .accessibilityLabel("\(day.dateKey), \(accessibilityStatus(for: day))")
                }
            }
        }
        .habitFlowCard()
    }

    private func backgroundColor(for day: CalendarDayStatus) -> Color {
        if !day.isScheduled {
            return AppColors.secondaryCardBackground.opacity(0.6)
        }
        if day.isMissed {
            return AppColors.error.opacity(0.18)
        }
        switch day.status {
        case .completed:
            return AppColors.success
        case .skipped:
            return AppColors.skipped.opacity(0.3)
        case .pending, .none:
            return AppColors.pending.opacity(0.22)
        }
    }

    private func textColor(for day: CalendarDayStatus) -> Color {
        if day.isScheduled && day.status == .completed {
            return .white
        }
        if day.isMissed {
            return AppColors.error
        }
        return day.isScheduled ? AppColors.textPrimary : AppColors.textSecondary.opacity(0.6)
    }

    private func accessibilityStatus(for day: CalendarDayStatus) -> String {
        if !day.isScheduled { return "Unscheduled" }
        if day.isMissed { return "Missed" }
        return day.status?.displayName ?? "Pending"
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 3) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppColors.textSecondary)
        }
    }
}
