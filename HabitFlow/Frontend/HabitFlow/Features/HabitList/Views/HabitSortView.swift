import SwiftUI

struct HabitSortView: View {
    @Binding var sortOption: HabitSortOption

    var body: some View {
        Menu {
            ForEach(HabitSortOption.allCases) { option in
                Button {
                    sortOption = option
                } label: {
                    if sortOption == option {
                        Label(option.displayName, systemImage: "checkmark")
                    } else {
                        Text(option.displayName)
                    }
                }
            }
        } label: {
            Label("Sort", systemImage: "arrow.up.arrow.down")
                .font(AppTypography.subheadline)
                .foregroundStyle(AppColors.primary)
        }
        .accessibilityLabel("Sort habits")
    }
}
