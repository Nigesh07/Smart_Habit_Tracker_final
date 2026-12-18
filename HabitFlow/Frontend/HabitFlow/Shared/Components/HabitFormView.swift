import SwiftUI

struct HabitFormView: View {
    @Binding var form: HabitFormModel
    let isEditing: Bool
    var validationError: String?

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                CustomTextField(
                    title: "Habit Title",
                    placeholder: "e.g., Morning Run, Read 20 Pages",
                    text: $form.title,
                    systemImage: "sparkles",
                    keyboardType: .asciiCapable
                )

                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    Text("Category")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: AppSpacing.xs)], spacing: AppSpacing.xs) {
                        ForEach(HabitCategory.allCases) { category in
                            let isSelected = form.category == category
                            Button {
                                form.category = category
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: category.systemImage)
                                        .font(.caption)
                                    Text(category.displayName)
                                        .font(AppTypography.caption)
                                        .lineLimit(1)
                                }
                                .foregroundStyle(isSelected ? .white : AppColors.textPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, AppSpacing.xs)
                                .padding(.horizontal, AppSpacing.xs)
                                .background(isSelected ? AppColors.primary : AppColors.secondaryCardBackground)
                                .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cornerRadiusSmall, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .habitFlowCard()

            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Text("Schedule & Frequency")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)

                Picker("Frequency", selection: $form.frequency) {
                    ForEach(HabitFrequency.allCases) { frequency in
                        Text(frequency.displayName).tag(frequency)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: form.frequency) { _, newFreq in
                    if newFreq != .custom {
                        form.selectedWeekdays = newFreq.defaultWeekdays
                    } else if form.selectedWeekdays.isEmpty {
                        form.selectedWeekdays = HabitFrequency.custom.defaultWeekdays
                    }
                }

                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    Text(form.frequency == .custom ? "Select Weekdays" : "Scheduled Days")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)

                    WeekdaySelector(
                        selectedWeekdays: $form.selectedWeekdays,
                        isDisabled: form.frequency != .custom
                    )
                }

                if !isEditing {
                    DatePicker(
                        "Start Date",
                        selection: $form.startDate,
                        displayedComponents: .date
                    )
                    .font(AppTypography.subheadline)
                    .tint(AppColors.primary)
                }
            }
            .habitFlowCard()

            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Toggle(isOn: $form.reminderEnabled) {
                    Label("Daily Reminder", systemImage: "bell.badge.fill")
                        .font(AppTypography.headline)
                        .foregroundStyle(AppColors.textPrimary)
                }
                .tint(AppColors.primary)

                if form.reminderEnabled {
                    DatePicker(
                        "Reminder Time",
                        selection: $form.reminderTime,
                        displayedComponents: .hourAndMinute
                    )
                    .font(AppTypography.subheadline)
                    .tint(AppColors.primary)
                }
            }
            .habitFlowCard()

            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text("Motivational Notes")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)

                TextField(
                    "Why does this habit matter to you?",
                    text: $form.notes,
                    axis: .vertical
                )
                .lineLimit(3...6)
                .keyboardType(.asciiCapable)
                .autocorrectionDisabled()
                .font(AppTypography.body)
                .padding(AppSpacing.sm)
                .background(AppColors.secondaryCardBackground)
                .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cornerRadiusSmall, style: .continuous))
            }
            .habitFlowCard()

            if let validationError, !validationError.isEmpty {
                Text(validationError)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.error)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, AppSpacing.xs)
            }
        }
    }
}
