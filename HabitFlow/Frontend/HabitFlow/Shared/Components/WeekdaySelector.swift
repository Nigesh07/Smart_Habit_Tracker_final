import SwiftUI

struct WeekdaySelector: View {
    @Binding var selectedWeekdays: [Int]
    var isDisabled: Bool = false

    private let weekdays = [1, 2, 3, 4, 5, 6, 7]

    var body: some View {
        HStack(spacing: AppSpacing.xs) {
            ForEach(weekdays, id: \.self) { day in
                let isSelected = selectedWeekdays.contains(day)

                Button {
                    toggle(day)
                } label: {
                    Text(DateHelper.singleLetterWeekday(day))
                        .font(AppTypography.subheadline)
                        .foregroundStyle(isSelected ? .white : AppColors.textPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                        .background(isSelected ? AppColors.primary : AppColors.secondaryCardBackground)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(isDisabled)
                .accessibilityLabel(DateHelper.shortWeekdayLabel(day))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    private func toggle(_ day: Int) {
        if let index = selectedWeekdays.firstIndex(of: day) {
            selectedWeekdays.remove(at: index)
        } else {
            selectedWeekdays.append(day)
            selectedWeekdays.sort()
        }
    }
}
